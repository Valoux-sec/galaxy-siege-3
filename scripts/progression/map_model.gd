class_name MapModel
extends RefCounted
## Reconstruction déterministe de MapScene.rebuildMap / addPlanet.
##
## La carte complète (128 niveaux × 5 lignes) est générée une seule fois.
## Le défilement est continu sur toute la largeur (0 à 127 * X_STEP).
## Chaque niveau X possède une étoile centrale (`isMid`) ; les autres branches
## sont des leurres ou des décorations. Les liens et les positions viennent de
## MapScene.setXY / LevelSelector.init.

const X_STEP := 210.0
const Y_STEP := 120.0
const CENTER := Vector2(410, 240)
const TOTAL_LEVELS := 128
const VISIBLE_ROWS := 2
const MAP_WIDTH := TOTAL_LEVELS * X_STEP  # 26880.0

## Tables de noms par langue active : la carte et les noms de planètes ne
## restent plus figés sur la langue lue à la première génération.
static var _name_data_by_language: Dictionary = {}
## Dernier modèle construit et signature de l'état qui l'a produit : revenir
## sur la carte sans progression ni changement de planète réutilise le modèle
## au lieu de régénérer 640 cellules, noms et liens (~30 ms mesurés).
static var _cached_signature := ""
static var _cached_model: Dictionary = {}


static func _state_signature(state) -> String:
	if state == null:
		return "null"
	var keys: Array = state.completed_levels.keys()
	keys.sort()
	var key_text := PackedStringArray()
	for key in keys:
		key_text.append(str(key))
	return "%s|%d|%s|%s" % [str(state.current_level),
		int(state.max_completed_level), str(DataStore.active_language),
		"|".join(key_text)]


static func build(state) -> Dictionary:
	## Génère la carte complète (128 colonnes × 5 lignes) en une fois.
	## Appelé une seule fois à l'ouverture de l'écran ; le résultat est gardé
	## tant que l'état déterminant (planète courante, progression) ne change pas.
	var signature := _state_signature(state)
	if signature == _cached_signature and not _cached_model.is_empty():
		return _cached_model
	var nodes: Array = []
	var decorations: Array = []
	var links: Array = []
	
	# Générer tous les nœuds (128 niveaux × 5 lignes = 640 positions)
	for level_x in range(TOTAL_LEVELS):
		var center_row := level_center_y(level_x)
		
		for level_y in range(-VISIBLE_ROWS, VISIBLE_ROWS + 1):
			var result := _build_cell(state, level_x, level_y, level_x, center_row)
			if result.has("node"):
				nodes.append(result["node"])
			elif result.has("decoration"):
				decorations.append(result["decoration"])
	
	# Générer les liens entre nœuds adjacents
	for index in range(nodes.size() - 1, -1, -1):
		var node: Dictionary = nodes[index]
		for other_index in range(index - 1, -1, -1):
			var other: Dictionary = nodes[other_index]
			if not is_way_present(node, other):
				continue
			var ax := float(node["x"])
			var ay := float(node["y"])
			var bx := float(other["x"])
			var by := float(other["y"])
			var length := Vector2(bx - ax, by - ay).length()
			var scale_a := float(node["planetScale"])
			var scale_b := float(other["planetScale"])
			links.append({
				"from": node["key"],
				"to": other["key"],
				"x": (ax + bx) / 2.0,
				"y": (ay + by) / 2.0,
				"rotation": atan2(by - ay, bx - ax),
				"scaleX": maxf(0.05, (length - 50.0 * scale_a - 50.0 * scale_b) / 64.0),
			})
	
	var result := {
		"nodes": nodes,
		"decorations": decorations,
		"links": links,
		"mapWidth": MAP_WIDTH,
	}
	_cached_signature = signature
	_cached_model = result
	return result


static func is_way_present(first: Dictionary, second: Dictionary) -> bool:
	if int(first["level"]) == int(second["level"]):
		return absi(int(first["yLevel"]) - int(second["yLevel"])) == 1
	if bool(first["isMid"]) and bool(second["isMid"]):
		return absi(int(first["level"]) - int(second["level"])) == 1
	return false


static func node_key(level_x: int, level_y: int) -> String:
	return "%d:%d" % [level_x, level_y]


static func level_center_y(level_x: int) -> int:
	## Rangée de la planète réelle du niveau X (`Data/levels.json > yBand`).
	## Les autres rangées de la colonne sont des leurres ou des décors.
	if level_x <= 0:
		return 0
	var rng_col := AS3Random.new(level_x * 17 + 266226)
	return (rng_col.hash(level_x) * 3) % 5 - 2


static func level_seed(level_x: int, level_y: int) -> int:
	## GameplayScene.xyToSeed : même graine pour la carte, le niveau et la fiche.
	return level_x * 17 + level_y * 1825 + 266226


static func planet_frame(state, level_x: int, level_y: int,
		name_rng: AS3Random) -> int:
	## MapScene.addPlanet / LevelSelector.init : frame de la planète, tirée
	## après le nom. Une planète terminée garde la frame 0.
	if state != null and state.is_level_completed(level_x, level_y):
		return 0
	return 7 - mini(6, int((float(level_x) / 126.0 + name_rng.rnd() * 0.3) * 5.0))


static func _build_cell(state, level_x: int, level_y: int, col_index: int, center_row: int) -> Dictionary:
	var rng := AS3Random.new(0)
	var is_mid := center_row == level_y
	rng.set_seed(level_x * 3 + level_y * 2375)
	var decoration := false
	if level_x < 0 or level_x >= TOTAL_LEVELS or absi(level_y - center_row) > 1:
		decoration = true
	elif not is_mid:
		if level_x < 2:
			decoration = true
		else:
			decoration = (rng.g() & 0xFF) < 100
	var placed := _position_and_rng(level_x, level_y, col_index)
	var position: Vector2 = placed["position"]
	var position_rng: AS3Random = placed["rng"]
	if decoration:
		if (rng.g() & 3) == 0:
			return {"decoration": {
				"x": position.x,
				"y": position.y,
				"scale": 0.5 + position_rng.rnd() * 0.7,
				"frame": position_rng.g() & 1,
				"rotation": position_rng.rnd() - 0.5,
			}}
		return {}
	var seed_value := level_seed(level_x, level_y)
	var init_rng := AS3Random.new(seed_value)
	var visual_scale := 1.0 - init_rng.rnd() * 0.5
	var completed: bool = state.is_level_completed(level_x, level_y) if state != null else false
	var available: bool = ProgressRules.is_level_available(state, level_x, level_y) if state != null else false
	var name_result := generate_name_with_state(seed_value)
	var frame_rng: AS3Random = name_result["rng"]
	var frame := planet_frame(state, level_x, level_y, frame_rng)
	var name := str(name_result["name"])
	return {"node": {
		"key": node_key(level_x, level_y),
		"x": position.x,
		"y": position.y,
		"level": level_x,
		"yLevel": level_y,
		"isMid": is_mid,
		"name": name,
		"seed": seed_value,
		"planetScale": visual_scale,
		"labelScale": visual_scale,
		"planetFrame": frame,
		"completed": completed,
		"available": available,
		"locked": not available and not completed,
		"highlight": available and state != null and state.max_completed_level == level_x - 1,
		"current": state != null and state.current_level == Vector2i(level_x, level_y),
	}}


static func _position_and_rng(level_x: int, level_y: int, col_index: int) -> Dictionary:
	# MapScene.setXY : Random.seed(xyToSeed(x,y)), puis trois hash et deux g.
	# `col_index` est l'index absolu de la colonne (0-127).
	var rng := AS3Random.new(level_seed(level_x, level_y))
	var hash_sum := rng.hash(level_x + 1) % 280 \
		+ rng.hash(level_x + 2) % 280 + rng.hash(level_x) % 280
	var y_offset := int(float(hash_sum) / 3.0 - 140.0)
	return {
		"position": Vector2(
			CENTER.x + col_index * X_STEP + rng.g() % 140 - 70,
			CENTER.y + level_y * Y_STEP + y_offset + rng.g() % 40 - 20),
		"rng": rng,
	}


static func generate_name(seed_value: int) -> String:
	return generate_name_with_state(seed_value)["name"]


static func generate_name_with_state(seed_value: int) -> Dictionary:
	## Galaxy.generateName(seed) : renvoie aussi l'état du RNG après le nom,
	## car LevelSelector.init utilise ensuite ce même flux pour la frame.
	var rng := AS3Random.new(seed_value + 444)
	var name := _generate_name_with(rng, false, false, _names())
	return {"name": name, "rng": rng}


static func _generate_name_with(rng: AS3Random, compound: bool, second_pass: bool,
		data: Dictionary) -> String:
	var starts: Array = data["starts"]
	var ends: Array = data["ends"]
	var vowels: Array = data["vowels"]
	var consonants: Array = data["consonants"]
	var all_letters: Array = data["all"]
	var name := ""
	var was_compound := compound
	if not compound:
		compound = (rng.g() & 0x0F) <= 2
	if not compound or (rng.g() & 0x0F) > 3:
		name += _rnd_element(rng, starts)
	var letter_count := rng.g() % 100
	if compound:
		letter_count = 0
	elif letter_count < 15:
		letter_count = 0
	else:
		letter_count = 1
	while letter_count > 0:
		name = _attach(rng, name, _rnd_element(rng, all_letters), vowels, consonants)
		letter_count -= 1
	if not compound or (rng.g() & 0x0F) > 3 or name.is_empty():
		name = _attach(rng, name, _rnd_element(rng, ends), vowels, consonants)
	if compound and not was_compound:
		var first := name
		var second := _generate_name_with(rng, true, false, data)
		name = second + "-" + first
	if not compound and (rng.g() & 0x0F) < 2:
		name += "-" + str(1 + rng.g() % 9)
	return name


static func _attach(rng: AS3Random, current: String, letter: String,
		vowels: Array, consonants: Array) -> String:
	var last := current.substr(current.length() - 1, 1) if not current.is_empty() else ""
	var first := letter.substr(0, 1)
	var last_vowel := vowels.has(last)
	var first_vowel := vowels.has(first)
	if not last.is_empty() and not first.is_empty() and last_vowel == first_vowel:
		if last_vowel:
			current += _rnd_element(rng, consonants)
		else:
			current += _rnd_element(rng, vowels)
	return current + letter


static func _rnd_element(rng: AS3Random, values: Array) -> String:
	if values.is_empty():
		return ""
	return str(values[(int(rng.g() / 117.0)) % values.size()])


static func _names() -> Dictionary:
	var language_key := str(DataStore.active_language)
	if _name_data_by_language.has(language_key):
		return _name_data_by_language[language_key]
	var raw_start := DataStore.get_text("GALAXY_S", "default")
	var raw_end := DataStore.get_text("GALAXY_E", "default")
	var raw_vowels := DataStore.get_text("GALAXY_GL", "default")
	var raw_consonants := DataStore.get_text("GALAXY_SO", "default")
	var data := {
		"starts": raw_start.split(","),
		"ends": raw_end.split(","),
		"vowels": raw_vowels.split(","),
		"consonants": raw_consonants.split(","),
	}
	data["all"] = (data["vowels"] as Array) + (data["consonants"] as Array)
	_name_data_by_language[language_key] = data
	return data
