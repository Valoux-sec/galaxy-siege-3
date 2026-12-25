class_name LevelManager
extends RefCounted
## Chargement des 128 niveaux depuis `Data/levels.json`.
##
## `GameplayScene.xyToSeed` et `xyToLevelNum` sont reproduits tels quels :
##   seed   = x * 17 + y * 1825 + 266226
##   niveau = x
## Les paramètres de largeur, hauteur, seuil, corridor, bornes et récompense
## viennent du JSON extrait de l'APK. Aucun niveau n'est codé en dur.

const DATA_PATH := "res://Data/levels.json"
const MAX_LEVEL := 127
const CELL := 50

var data: Dictionary = {}
var loaded := false
var error := ""
var terrain: TerrainGenerator = null
var current: Dictionary = {}
var level_cache: Dictionary = {}
const FARM_WIDTH := 18
## Niveau ouvert : une fenêtre initiale de 60 cases, prolongée de 30 cases à
## chaque approche du sommet. La montée n'a pas de fin.
const FARM_HEIGHT := 60
## Rangées ajoutées au sommet quand le vaisseau remonte vers la limite.
const FARM_REBASE_ROWS := 30
## Sous cette distance du sommet, le monde est prolongé et décalé vers le bas.
const FARM_REBASE_Y := 1500.0
## Graine des amas de roche décoratifs, distincte de celle du directeur.
const FARM_ROCK_SEED := 0x0FA11E
## Nombre d'extensions déjà faites : sert de graine aux nouvelles rangées.
var farm_rebases := 0


func load_data() -> bool:
	if loaded:
		return true
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		error = "levels.json illisible"
		return false
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		error = "levels.json invalide ligne %d : %s" % [json.get_error_line(), json.get_error_message()]
		return false
	if typeof(json.data) != TYPE_DICTIONARY:
		error = "levels.json : racine inattendue"
		return false
	data = json.data
	if int(data.get("count", 0)) != 128:
		error = "128 niveaux attendus, %s trouvés" % str(data.get("count"))
		return false
	loaded = true
	return true


func is_valid_level(level_x: int) -> bool:
	return level_x >= 0 and level_x <= MAX_LEVEL


func load_level(level_x: int, level_y: int = 0) -> Dictionary:
	if not load_data():
		return {}
	if not is_valid_level(level_x):
		error = "niveau hors limites : %d" % level_x
		return {}
	var cache_key := "%d:%d" % [level_x, level_y]
	if level_cache.has(cache_key):
		current = (level_cache[cache_key] as Dictionary).duplicate(true)
		terrain = _terrain_from_summary(current["terrain"])
		return current

	var seed_value := level_x * 17 + level_y * 1825 + int(_dict(data.get("seed", {})).get("shift", 266226))
	var level_terrain := TerrainGenerator.new()
	level_terrain.generate(level_x, seed_value)
	var width := level_terrain.width
	var height := level_terrain.height
	var bounds_inset := int(_dict(data.get("bounds", {})).get("inset", 12))
	var ship_start := Vector2(width * 25, height * CELL)
	var lair := Vector2(
		width * 25,
		float(_dict(data.get("lair", {})).get("y", 825)))
	var reward := ProgressRules.level_reward(seed_value, level_x)
	var rewards := _dict(data.get("rewards", {}))
	var balance_overrides := _dict(_dict(data.get("balance", {})).get("overrides", {}))
	var balance_override := _dict(balance_overrides.get(str(level_x), {}))
	var definition := {
		"x": level_x,
		"y": level_y,
		"number": level_x,
		"seed": seed_value,
		"width": width,
		"height": height,
		"worldSize": [width * CELL, height * CELL],
		"bounds": {
			"left": bounds_inset,
			"right": width * CELL - bounds_inset,
			"up": bounds_inset,
			"down": height * CELL - bounds_inset,
		},
		"shipStart": [ship_start.x, ship_start.y],
		"lair": [lair.x, lair.y],
		"rewardCrystals": reward,
		"guaranteedContainers": maxi(0, int(rewards.get("guaranteedContainers", 1))),
		"containerChance": clampf(float(rewards.get("containerChance", 0.28)), 0.0, 1.0),
		"balanceOverride": balance_override.duplicate(true),
		"terrain": level_terrain.summary(),
	}
	level_cache[cache_key] = definition.duplicate(true)
	current = definition
	terrain = level_terrain
	error = ""
	return current


func load_farm(seed_value: int) -> Dictionary:
	## Niveau ouvert de la Faille : pas de cadre, pas de plafond. Seule la
	## rangée du bas de la fenêtre initiale reste solide. Des amas de roche
	## espacés, uniquement sur les côtés, laissent toujours le centre libre :
	## la montée ne peut pas être bouchée. Le terrain est construit ici, pas
	## généré depuis un niveau, puis prolongé par `extend_farm_top`.
	if not load_data():
		return {}
	farm_rebases = 0
	var arena := TerrainGenerator.new()
	arena.level = 0
	arena.seed = seed_value
	arena.width = FARM_WIDTH
	arena.height = FARM_HEIGHT
	arena.octaves = 5
	arena.noise_seed = seed_value
	arena.ground.clear()
	arena.tiles.clear()
	for x in range(FARM_WIDTH):
		arena.ground.append([])
		arena.tiles.append([])
		arena.ground[x].resize(FARM_HEIGHT)
		arena.tiles[x].resize(FARM_HEIGHT)
		arena.ground[x].fill(0)
		arena.tiles[x].fill(255)
	# Sol d'entrée : une seule rangée pleine en bas. Aucun mur latéral et aucun
	# plafond : le vaisseau peut monter sans rencontrer de boîte.
	for x in range(FARM_WIDTH):
		arena.ground[x][FARM_HEIGHT - 1] = 1
		arena.tiles[x][FARM_HEIGHT - 1] = 0
	var solid_cells := FARM_WIDTH
	# Amas décoratifs : 2-3 cases de large, 1-2 de haut, posés par un flux
	# dédié. Ils restent sur les côtés et espacés de 9 à 16 rangées ; les
	# colonnes 7 à 11 restent toujours libres.
	var rocks := AS3Random.new(seed_value ^ FARM_ROCK_SEED)
	var row := FARM_HEIGHT - 9
	while row > 12:
		var right := (rocks.g() & 1) != 0
		var rock_width := 2 + int(rocks.g() % 2)
		var rock_height := 1 + int(rocks.g() % 2)
		# Gauche : colonnes 2 à 6 au plus. Droite : colonnes 12 à 16 au
		# moins. Les colonnes 7 à 11 restent toujours libres.
		var x := 2 + int(rocks.g() % 3)
		if right:
			x = 12 + int(rocks.g() % 3)
		for dx in range(rock_width):
			for dy in range(rock_height):
				var cx := clampi(x + dx, 0, FARM_WIDTH - 1)
				var cy := clampi(row - dy, 0, FARM_HEIGHT - 1)
				if arena.ground[cx][cy] == 0:
					arena.ground[cx][cy] = 1
					# Variante 0 = intérieur plein de l'atlas de terrain.
					arena.tiles[cx][cy] = 0
					solid_cells += 1
		row -= 9 + int(rocks.g() % 8)
	arena.solid_cells = solid_cells
	# En cadrage large, seul le sol se prolonge dans les marges latérales :
	# la Faille garde ses côtés ouverts, sans mur latéral.
	arena.floor_extension = true
	var world_size := arena.world_size()
	current = {
		"farm": true,
		"x": -1,
		"y": 0,
		"number": 0,
		"seed": seed_value,
		"width": FARM_WIDTH,
		"height": FARM_HEIGHT,
		"worldSize": [world_size.x, world_size.y],
		"bounds": {
			"left": 12,
			"right": world_size.x - 12,
			"up": 12,
			"down": world_size.y - 12,
		},
		"shipStart": [world_size.x / 2.0, (FARM_HEIGHT - 2) * CELL],
		# Aucun objectif réel : la cible est gardée très loin pour que les
		# systèmes de ciblage n'aient jamais à la considérer comme active.
		"lair": [world_size.x / 2.0, -100000.0],
		"rewardCrystals": 0,
		"guaranteedContainers": 0,
		"containerChance": 0.0,
		"terrain": arena.summary(),
	}
	terrain = arena
	error = ""
	return current


func extend_farm_top(rows: int) -> float:
	## Ajoute des rangées ouvertes au sommet de la Faille et renvoie le décalage
	## vertical à appliquer aux entités. Les nouvelles rangées n'ont ni mur ni
	## sol : seules les colonnes 7 à 11 restent toujours libres.
	if terrain == null or not bool(current.get("farm", false)) or rows <= 0:
		return 0.0
	var arena := terrain
	farm_rebases += 1
	var rng := AS3Random.new(int(current.get("seed", 0)) ^ FARM_ROCK_SEED
		^ (farm_rebases * 7919))
	var new_ground: Array = []
	var new_tiles: Array = []
	for x in range(arena.width):
		var column: Array = []
		column.resize(rows)
		column.fill(0)
		new_ground.append(column)
		var tile_column: Array = []
		tile_column.resize(rows)
		tile_column.fill(255)
		new_tiles.append(tile_column)
	var solid_added := 0
	var row := rows - 2
	while row > 1:
		var right := (rng.g() & 1) != 0
		var rock_width := 2 + int(rng.g() % 2)
		var rock_height := 1 + int(rng.g() % 2)
		var x := 2 + int(rng.g() % 3)
		if right:
			x = 12 + int(rng.g() % 3)
		for dx in range(rock_width):
			for dy in range(rock_height):
				var cx := clampi(x + dx, 0, arena.width - 1)
				var cy := clampi(row - dy, 0, rows - 1)
				if new_ground[cx][cy] == 0:
					new_ground[cx][cy] = 1
					new_tiles[cx][cy] = 0
					solid_added += 1
		row -= 6 + int(rng.g() % 7)
	for x in range(arena.width):
		arena.ground[x] = new_ground[x] + arena.ground[x]
		arena.tiles[x] = new_tiles[x] + arena.tiles[x]
	arena.height += rows
	arena.solid_cells += solid_added
	# La grille de variantes en cache dans la vue devient obsolète.
	arena.render_revision += 1
	var delta := float(rows * CELL)
	current["height"] = arena.height
	var world := arena.world_size()
	current["worldSize"] = [world.x, world.y]
	var bounds: Dictionary = current.get("bounds", {})
	bounds["down"] = world.y - 12
	current["bounds"] = bounds
	var summary: Dictionary = current.get("terrain", {})
	summary["height"] = arena.height
	summary["worldSize"] = [world.x, world.y]
	summary["solidCells"] = arena.solid_cells
	current["terrain"] = summary
	return delta


func _terrain_from_summary(summary: Dictionary) -> TerrainGenerator:
	# Le cache ne conserve que les métadonnées ; on régénère le terrain
	# déterministe pour les appels successifs (les tests comparent les deux).
	var result := TerrainGenerator.new()
	result.generate(int(summary.get("level", 0)), int(summary.get("seed", 0)))
	return result




func ship_start(ship_height: float) -> Vector2:
	var start := current.get("shipStart", [0.0, 0.0]) as Array
	# Le bas de la carte dépasse la limite de caméra de 12 px. Conserver
	# aussi la place de la flamme, sans déplacer les départs déjà en retrait.
	var bounds: Dictionary = current.get("bounds", {})
	var bottom := float(bounds.get("down", INF)) - 24.0
	return Vector2(float(start[0]), minf(float(start[1]), bottom) - ship_height)


func lair_position() -> Vector2:
	var value := current.get("lair", [0.0, 0.0]) as Array
	return Vector2(float(value[0]), float(value[1]))


func reward_crystals() -> int:
	return int(current.get("rewardCrystals", 0))


func summary() -> Dictionary:
	return {
		"count": int(data.get("count", 0)),
		"loaded": loaded,
		"error": error,
		"current": current.duplicate(true),
	}




func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
