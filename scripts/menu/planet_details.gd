class_name PlanetDetails
extends RefCounted
## Fiche de planète de `PlanetDetails.as`, construite sans interface.
##
## Reproduit `PlanetDetails.onShow` :
##   SEED  = GameplayScene.xyToSeed(lX, lY)
##   LEVEL = GameplayScene.xyToLevelNum(lX, lY) = lX
##   Galaxy.generate(lX, lY, true) -> nom, présence, réglages et corps des aliens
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
	# La frame et l'équipage repartent chacun de l'état après le nom, comme
	# les deux Random indépendants de Galaxy.generate.
	var frame_rng: AS3Random = name_state["rng"].clone()
	var details := {
		"ok": true,
		"error": "",
		"level": level_x,
		"levelY": level_y,
		"seed": seed_value,
		"name": str(name_state["name"]),
		"danger": level_x,
		"video": "mov_%x.avi" % (seed_value & 0xFFFFFFFF),
		"enemies": [],
		"presence": {},
		"pilots": 0,
		"engineers": 0,
		"planetFrame": MapModel.planet_frame(state, level_x, level_y, frame_rng),
	}
	# Galaxy.generate initialise toujours la petite taille, puis les deux
	# autres seulement si elles sont présentes. `configure_details` produit
	# les apparences d'archive (`isGrayScale`) sans vagues ni base alien.
	var config := ENEMY_CONFIG.new()
	var database := ENEMY_DATABASE.new()
	# La fiche ne construit ni vagues ni base alien : seuls le numéro, l'axe Y
	# et la graine entrent dans la configuration. Les dimensions du terrain
	# n'ont aucun effet ici et ne doivent pas être recopiées.
	var level_data := {
		"number": level_x,
		"y": level_y,
		"seed": seed_value,
	}
	if not config.configure_details(level_data, database):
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
			"appearance": config.appearance_for(key),
		})
	var saved: Variant = null
	if state != null:
		saved = state.saved_level_resources(level_x, level_y)
	var crew_rng: AS3Random = name_state["rng"].clone()
	var crew := CREW.counts(state, level_x, seed_value, saved, crew_rng)
	details["pilots"] = int(crew["pilots"])
	details["engineers"] = int(crew["engineers"])
	return details
