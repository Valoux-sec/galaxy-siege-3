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
const FARM_HEIGHT := 20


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
		"terrain": level_terrain.summary(),
	}
	level_cache[cache_key] = definition.duplicate(true)
	current = definition
	terrain = level_terrain
	error = ""
	return current


func load_farm(seed_value: int) -> Dictionary:
	## Arène séparée, volontairement plus petite qu'une planète : un cadre de
	## roche et quatre piliers dessinent la Faille, sans objectif ni base alien.
	## Le terrain est construit ici, pas généré depuis un niveau de campagne.
	if not load_data():
		return {}
	var arena := TerrainGenerator.new()
	arena.level = 0
	arena.seed = seed_value
	arena.width = FARM_WIDTH
	arena.height = FARM_HEIGHT
	arena.octaves = 5
	arena.noise_seed = seed_value
	arena.ground.clear()
	arena.tiles.clear()
	var rock_cells: Dictionary = {}
	for x in range(FARM_WIDTH):
		arena.ground.append([])
		arena.tiles.append([])
		arena.ground[x].resize(FARM_HEIGHT)
		arena.tiles[x].resize(FARM_HEIGHT)
		for y in range(FARM_HEIGHT):
			arena.ground[x][y] = 0
			arena.tiles[x][y] = 255
	# Bordure pleine : le vaisseau reste dans l'arène et le rendu montre une
	# paroi continue plutôt qu'une carte de planète répétée.
	for x in range(FARM_WIDTH):
		rock_cells[Vector2i(x, 0)] = true
		rock_cells[Vector2i(x, FARM_HEIGHT - 1)] = true
	for y in range(FARM_HEIGHT):
		rock_cells[Vector2i(0, y)] = true
		rock_cells[Vector2i(FARM_WIDTH - 1, y)] = true
	# Quatre blocs de couverture, symétriques et toujours à l'écart du centre
	# de spawn. Leur présence casse les lignes de tir sans fermer l'arène.
	for origin in [Vector2i(4, 5), Vector2i(12, 5), Vector2i(4, 12), Vector2i(12, 12)]:
		for dx in range(2):
			for dy in range(2):
				rock_cells[origin + Vector2i(dx, dy)] = true
	for cell in rock_cells:
		var x := (cell as Vector2i).x
		var y := (cell as Vector2i).y
		arena.ground[x][y] = 1
		# Variante 0 = intérieur plein de l'atlas de terrain.
		arena.tiles[x][y] = 0
	arena.solid_cells = rock_cells.size()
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
		"shipStart": [world_size.x / 2.0, (FARM_HEIGHT - 1) * CELL],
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


func _terrain_from_summary(summary: Dictionary) -> TerrainGenerator:
	# Le cache ne conserve que les métadonnées ; on régénère le terrain
	# déterministe pour les appels successifs (les tests comparent les deux).
	var result := TerrainGenerator.new()
	result.generate(int(summary.get("level", 0)), int(summary.get("seed", 0)))
	return result


func bounds_rect() -> Rect2:
	var value := _dict(current.get("bounds", {}))
	return Rect2(
		float(value.get("left", 12)), float(value.get("up", 12)),
		float(value.get("right", 0)) - float(value.get("left", 12)),
		float(value.get("down", 0)) - float(value.get("up", 12)))


func ship_start(ship_height: float) -> Vector2:
	var start := current.get("shipStart", [0.0, 0.0]) as Array
	return Vector2(float(start[0]), float(start[1]) - ship_height)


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


func all_level_summaries() -> Array:
	var result: Array = []
	for level_x in range(128):
		var info := load_level(level_x)
		result.append({
			"level": level_x,
			"seed": int(info.get("seed", 0)),
			"width": int(info.get("width", 0)),
			"height": int(info.get("height", 0)),
			"reward": int(info.get("rewardCrystals", 0)),
		})
	return result


func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
