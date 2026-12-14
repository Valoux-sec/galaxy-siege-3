class_name PlanetDetails
extends RefCounted
## Fiche de planète de `PlanetDetails.as`, construite sans interface.
##
## Reproduit `PlanetDetails.onShow` :
##   SEED  = GameplayScene.xyToSeed(lX, lY)
##   LEVEL = GameplayScene.xyToLevelNum(lX, lY) = lX
##   Galaxy.generate(lX, lY, true) -> nom, présence et réglages des aliens
##   Galaxy.generateName -> pilotes et ingénieurs (après les tirages du nom)
##
## Aucun nœud n'est créé ici : l'écran peut être testé et rendu séparément.

const ENEMY_CONFIG := preload("res://scripts/game/enemy_level_config.gd")
const ENEMY_DATABASE := preload("res://scripts/game/enemy_database.gd")
const CREW := preload("res://scripts/game/crew_generation.gd")
## Ordre de `descAlien` dans PlanetDetails.as.
const ENEMY_ORDER := [
	{"key": "small", "label": "ALIEN_S"},
	{"key": "middle", "label": "ALIEN_M"},
	{"key": "big", "label": "ALIEN_B"},
]


static func build(state: ShipState, level_x: int, level_y: int) -> Dictionary:
	var seed_value := MapModel.level_seed(level_x, level_y)
	var name_state := MapModel.generate_name_with_state(seed_value)
	var details := {
		"ok": true,
		"error": "",
		"level": level_x,
		"levelY": level_y,
		"seed": seed_value,
		"seedHex": "%x" % (seed_value & 0xFFFFFFFF),
		"name": str(name_state["name"]),
		"danger": level_x,
		"video": "mov_%x.avi" % (seed_value & 0xFFFFFFFF),
		"enemies": [],
		"presence": {},
		"pilots": 0,
		"engineers": 0,
		"planetFrame": _planet_frame(state, level_x, level_y, seed_value),
	}
	# Galaxy.generate initialise toujours la petite taille, puis les deux
	# autres seulement si elles sont présentes. `with_appearances = false`
	# garde les formules sans composer les textures 8x.
	var config := ENEMY_CONFIG.new()
	var database := ENEMY_DATABASE.new()
	var level_data := {
		"number": level_x,
		"x": level_x,
		"y": level_y,
		"seed": seed_value,
		"width": 18,
		"height": 42,
		"lair": [0.0, 825.0],
	}
	if not config.configure(level_data, database, false):
		details["ok"] = false
		details["error"] = config.error
		return details
	details["presence"] = config.presence.duplicate()
	for entry_value in ENEMY_ORDER:
		var entry: Dictionary = entry_value
		var key := str(entry["key"])
		if not bool(config.presence.get(key, false)):
			continue
		var settings := config.settings_for(key)
		var role_key := "MELE"
		if bool(settings.get("isShoot", false)):
			role_key = "SHOOTER"
		elif bool(settings.get("isCamicadze", false)):
			role_key = "KAMIKADZE"
		details["enemies"].append({
			"size": key,
			"labelKey": str(entry["label"]),
			"label": DataStore.get_text(str(entry["label"]), "default"),
			"hp": int(settings.get("hp", 0)),
			"damage": int(settings.get("damage", 0)),
			"roleKey": role_key,
			"role": DataStore.get_text(role_key, "default"),
		})
	var saved: Variant = null
	if state != null:
		saved = state.saved_level_resources(level_x, level_y)
	var crew := CREW.counts(state, level_x, seed_value, saved)
	details["pilots"] = int(crew["pilots"])
	details["engineers"] = int(crew["engineers"])
	return details


static func _planet_frame(state: ShipState, level_x: int, level_y: int,
		seed_value: int) -> int:
	## MapScene.addPlanet / LevelSelector.init : image de la planète sur la
	## carte. Une planète terminée garde la frame 0, comme la carte.
	if state != null and state.is_level_completed(level_x, level_y):
		return 0
	var frame_rng: AS3Random = MapModel.generate_name_with_state(seed_value)["rng"]
	return 7 - mini(6, int((float(level_x) / 126.0 + frame_rng.rnd() * 0.3) * 5.0))
