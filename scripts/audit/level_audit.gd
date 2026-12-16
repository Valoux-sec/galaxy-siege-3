class_name LevelAudit
extends RefCounted
## Audit reproductible des 128 niveaux, sans rendu ni entrée humaine.
##
## Chaque niveau est chargé par le même LevelManager/GameController que le jeu.
## L'audit vérifie le terrain, le corridor, la configuration ennemie, les vagues,
## la base, les ressources, la récompense et une victoire par projectile réel.
## Il ne prétend pas remplacer un parcours joueur complet : le vaisseau reste
## à son point de départ et un projectile de test détruit le cœur activé, sans
## combat joué à la main. La colonne `projectileVictory` conserve cette
## distinction.

const LEVEL_COUNT := 128
const CELL := 50

var catalog: ModuleCatalog
var state: ShipState
var rows: Array = []
var failures: Array = []


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		return {
			"ok": false,
			"version": App.VERSION,
			"error": "catalogue de modules indisponible",
			"levels": [],
			"failures": ["catalogue de modules indisponible"],
		}
	state = ShipState.create_demo(catalog)
	for level_x in range(LEVEL_COUNT):
		var row := _audit_level(level_x)
		rows.append(row)
		if not bool(row.get("ok", false)):
			failures.append({
				"level": level_x,
				"failedChecks": row.get("failedChecks", []),
			})
	return {
		"ok": failures.is_empty(),
		"version": App.VERSION,
		"checks": LEVEL_COUNT * 11,
		"levelsAudited": rows.size(),
		"levelsOk": rows.size() - failures.size(),
		"failures": failures,
		"notes": [
			"La victoire utilise la collision d'un projectile de test sur le cœur activé ; ce n'est pas un parcours manuel complet.",
			"La connectivité du corridor est vérifiée par recherche en largeur sur les cellules de terrain ouvertes.",
			"Les vagues sont validées par leur configuration déterministe, pas par une session de combat de 128 niveaux.",
			"La difficulté réelle et les timings restent à comparer à une vidéo originale absente.",
		],
		"levels": rows,
	}


func _audit_level(level_x: int) -> Dictionary:
	var row := {
		"level": level_x,
		"seed": 0,
		"width": 0,
		"height": 0,
		"reward": 0,
		"solidCells": 0,
		"terrainFingerprint": 0,
		"startOpen": false,
		"lairOpen": false,
		"corridorConnected": false,
		"presence": {},
		"waveCount": 0,
		"plannedEnemies": 0,
		"initialSpies": 0,
		"bossParts": 0,
		"bossSideParts": 0,
		"beamCount": 0,
		"rayCount": 0,
		"resourceCount": 0,
		"load": false,
		"configuration": false,
		"enemiesConfigured": false,
		"wavesConfigured": false,
		"bossConfigured": false,
		"resourcesPresent": false,
		"projectileVictory": false,
		"simulatedVictory": false,
		"rewardMatched": false,
		"ok": false,
		"failedChecks": [],
	}
	var failed: Array = row["failedChecks"]
	var controller := GameController.new()
	var setup_ok := controller.setup(state, level_x, 0, true)
	row["load"] = setup_ok
	if not setup_ok:
		failed.append("chargement")
		row["ok"] = false
		_release_controller(controller)
		return row

	var info := controller.level.current
	var terrain := controller.level.terrain
	row["seed"] = int(info.get("seed", 0))
	row["width"] = int(info.get("width", 0))
	row["height"] = int(info.get("height", 0))
	row["reward"] = int(info.get("rewardCrystals", 0))
	row["solidCells"] = terrain.solid_cells
	row["terrainFingerprint"] = terrain.fingerprint()
	var start := controller.level.ship_start(controller.ship.height)
	var lair := controller.level.lair_position()
	var start_cell := Vector2i(int(start.x / CELL), int(start.y / CELL))
	var lair_cell := Vector2i(int(lair.x / CELL), int(lair.y / CELL))
	row["startOpen"] = not terrain.is_ground_cell(start_cell.x, start_cell.y)
	row["lairOpen"] = not terrain.is_ground_cell(lair_cell.x, lair_cell.y)
	row["corridorConnected"] = _path_open(terrain, start_cell, lair_cell)
	row["configuration"] = int(controller.enemies.config.level_number) == level_x
	var config := controller.enemies.config
	row["presence"] = config.presence.duplicate()
	row["waveCount"] = config.waves.size()
	var planned := 0
	for wave in config.waves:
		var entry := wave as Dictionary
		planned += int(entry.get("big", 0)) + int(entry.get("middle", 0))
		planned += int(entry.get("small", 0))
	planned += int(config.global_wave.get("big", 0))
	planned += int(config.global_wave.get("middle", 0))
	planned += int(config.global_wave.get("small", 0))
	row["plannedEnemies"] = planned
	row["initialSpies"] = controller.enemies.spies.size()
	row["bossParts"] = (config.boss.get("parts", []) as Array).size()
	row["bossSideParts"] = (config.boss.get("sideParts", []) as Array).size()
	row["beamCount"] = int(config.boss.get("beamCount", 0))
	row["rayCount"] = int(config.boss.get("rayCount", 0))
	row["resourceCount"] = controller.environment.resources.size()
	row["enemiesConfigured"] = controller.enemies.config.error.is_empty()
	# Galaxy.generate autorise les trois tailles à être désactivées : on exige
	# au moins une vague, pas un nombre minimal d'ennemis planifiés. Ne pas
	# transformer cette spécificité AS3 en échec.
	row["wavesConfigured"] = config.waves.size() > 0
	row["bossConfigured"] = config.boss.has("heart") and int(config.boss.get("heartHp", 0)) > 0
	row["resourcesPresent"] = controller.environment.resources.size() > 0
	if not bool(row["configuration"]):
		failed.append("configuration")
	if not bool(row["enemiesConfigured"]):
		failed.append("ennemis")
	if not bool(row["wavesConfigured"]):
		failed.append("vagues")
	if not bool(row["bossConfigured"]):
		failed.append("boss")
	if not bool(row["resourcesPresent"]):
		failed.append("ressources")
	if not bool(row["startOpen"]) or not bool(row["lairOpen"]):
		failed.append("zones ouvertes")
	if not bool(row["corridorConnected"]):
		failed.append("corridor")

	# Victoire par projectile : même chemin de collision qu'un tir réel, sans
	# attendre un combat complet. Le cœur doit d'abord être activé, puis tomber
	# à zéro sous l'impact. Le vaisseau reste au point de départ fixé par
	# setup(), hors de portée de la base activée : le test valide la
	# destruction du cœur, pas la survie au contact du boss.
	controller.debug_activate_objective()
	controller.projectiles.clear()
	controller.projectiles.spawn_test_bullet(lair + Vector2(-30, 0), 0.0,
		999, 0, controller.objective)
	for _frame in range(12):
		if controller.state.is_playing():
			controller.step()
	row["projectileVictory"] = controller.state.phase == GameState.Phase.WON \
		and controller.state.objective_destroyed
	row["simulatedVictory"] = bool(row["projectileVictory"])
	row["rewardMatched"] = controller.state.reward_crystals == int(row["reward"]) \
		and int(row["reward"]) > 0
	if not bool(row["projectileVictory"]):
		failed.append("victoire")
	if not bool(row["rewardMatched"]):
		failed.append("récompense")
	row["ok"] = failed.is_empty()
	_release_controller(controller)
	return row


func _release_controller(controller: GameController) -> void:
	# L'audit crée 128 contrôleurs RefCounted : appeler le même nettoyage que
	# GameScreen pour ne pas conserver les modules/tourelles jusqu'à la sortie.
	# Aucun écran ne monte le Effects de ces contrôleurs : le libérer ici, sinon
	# chaque niveau laisse un CanvasItem et un ObjectDB jusqu'à la fin du process.
	var detached_effects := controller.effects
	controller.cleanup()
	if detached_effects != null and not detached_effects.is_inside_tree():
		detached_effects.free()


func _path_open(terrain: TerrainGenerator, start: Vector2i, goal: Vector2i) -> bool:
	if terrain.is_ground_cell(start.x, start.y) or terrain.is_ground_cell(goal.x, goal.y):
		return false
	var queue: Array = [start]
	var seen := {}
	seen[start] = true
	var head := 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == goal:
			return true
		for delta in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var next: Vector2i = cell + delta
			if seen.has(next):
				continue
			if terrain.is_ground_cell(next.x, next.y):
				continue
			seen[next] = true
			queue.append(next)
	return false
