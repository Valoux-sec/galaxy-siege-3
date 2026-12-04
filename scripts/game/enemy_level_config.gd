class_name EnemyLevelConfig
extends RefCounted
## Configuration d'ennemis d'un niveau, séparée de son exécution.
##
## Reproduit, dans l'ordre, les appels aléatoires de :
##   Galaxy.generate   -> présence des tailles, AlienSettings, bulletType ;
##   Wave.init         -> 2-3 vagues + vague globale ;
##   AlienBaseGenerator -> composition, variante intérieure et côtés.
##
## Aucun ennemi n'est créé ici. Les plans peuvent être testés et sérialisés
## sans lancer une partie.

const ENEMY_CAP := 130
const WAVE_POWER_SHARE := 0.28
# Le tirage de moitié de puissance est séparé du flux AS3 seedé pour ne pas
# décaler les vagues. La formule d'origine `Math.random() % level > 40` ne
# peut jamais dépasser 40 avec Math.random() dans [0,1) ; on applique donc
# l'intention `rnd() * level > 40` de façon déterministe.
const HALVE_SEED_OFFSET := 0x51ED
const TG := preload("res://scripts/generators/texture_generator.gd")
const HANGAR := preload("res://scripts/hangar/hangar_assets.gd")

var level_data: Dictionary = {}
var database: EnemyDatabase = null
var level_number := 0
var level_y := 0
var seed_value := 0
var galaxy_size := 0.0
var galaxy_power := 0.0
var presence := {"small": true, "middle": true, "big": true}
var settings: Dictionary = {}
var appearances: Dictionary = {}
var halve_power := false
var bullet_type := 2
var global_target_speed1 := 0.01
var global_target_speed2 := 0.00273
var resource_spawn_quantity := 6
var waves: Array = []
var global_wave: Dictionary = {}
var boss: Dictionary = {}
var error := ""
var _boss_sides_eye_set := false


func configure(data: Dictionary, db: EnemyDatabase, with_appearances: bool = true,
		apply_halving: bool = true) -> bool:
	level_data = data
	database = db
	if database == null or not database.load_data():
		error = "base d'ennemis indisponible"
		return false
	level_number = int(data.get("number", data.get("x", 0)))
	level_y = int(data.get("y", 0))
	seed_value = int(data.get("seed", 0))
	var width := int(data.get("width", 18))
	var height := int(data.get("height", 42))
	galaxy_size = float((height - 12) * 50)
	galaxy_power = float(26 + level_number * 20)
	halve_power = false
	appearances.clear()
	var rng := AS3Random.new(seed_value)
	_presence(rng)
	settings["small"] = _make_settings(1, database.get_profile("alien_small"), rng)
	if bool(presence["middle"]):
		settings["middle"] = _make_settings(8, database.get_profile("alien_middle"), rng)
	if bool(presence["big"]):
		settings["big"] = _make_settings(64, database.get_profile("alien_big"), rng)
	if with_appearances:
		_generate_appearances()
	if apply_halving:
		_apply_halving()
	bullet_type = (rng.g() & 0x0F) + 2
	global_target_speed1 = 0.008 + rng.rnd() * 0.004
	global_target_speed2 = 0.00203 + rng.rnd() * 0.002
	if (rng.g() & 1) == 0:
		global_target_speed1 *= -1.0
	if level_number == 0:
		resource_spawn_quantity = 6
	elif level_number < 4:
		resource_spawn_quantity = 16
	else:
		resource_spawn_quantity = 90
	_build_waves()
	_build_boss()
	error = ""
	return true


func _presence(rng: AS3Random) -> void:
	presence = {"small": true, "middle": true, "big": true}
	if level_number >= 4:
		# Galaxy.generate : `_loc8_:int` ; `_loc8_ / 18` tronque la division.
		var count := int(rng.g() & 7)
		count = int(count * count / 18.0)
		while count > 0:
			var roll := rng.g() & 0x7F
			if roll < 42:
				presence["small"] = false
			elif roll < 84:
				presence["middle"] = false
			else:
				presence["big"] = false
			count -= 1
	elif level_number >= 2:
		presence["big"] = false
	else:
		presence["big"] = false
		presence["middle"] = false


func _make_settings(size_value: int, profile: Dictionary, rng: AS3Random) -> Dictionary:
	var size_factor := maxf(1.0, sqrt(float(size_value)) / 2.0)
	var hp_multiplier := 1 + mini(int(level_number / 10.0), 3)
	var result := {
		"size": size_value,
		"wavePower": 0.05 + rng.rnd() * 0.3,
		"waveFrequ": 0.02 + rng.rnd() * 0.2,
		"damage": 1,
		"speed": 0.05,
		"attackSpeed": 0.05,
		"isShoot": false,
		"isCamicadze": false,
		"hp": int(hp_multiplier * maxf(1.0, float(size_value) / 2.0)),
		"range": 50,
		"delay": 180,
		"attackPoint": float(profile.get("bounds", 15.0)),
	}
	if size_value > 1 and (rng.g() & 1) != 0:
		result["range"] = 80
		result["isShoot"] = true
	else:
		result["range"] = 50
	if size_value == 1:
		result["isCamicadze"] = (rng.g() & 1) == 0
	elif size_value == 64:
		result["range"] = int(result["range"]) + 30
		result["damage"] = int(result["damage"]) + 6 + int(level_number / 4.0)
	# AlienSettings : `_loc6_:int = param2 / 5 + sqrt(param1)` tronque.
	var modifier_count := int(float(level_number) / 5.0 + sqrt(float(size_value)))
	var base_delay := 180.0
	while modifier_count > 0:
		match rng.g() % 5:
			0:
				result["damage"] = int(result["damage"]) + 1
			1:
				if int(result["range"]) < 250:
					result["range"] = int(result["range"]) + 10
				else:
					modifier_count += 1
			2:
				result["speed"] = float(result["speed"]) + 0.02
			3:
				base_delay *= 0.95
			_:
				result["attackSpeed"] = float(result["attackSpeed"]) + 0.1
		modifier_count -= 1
	if bool(result["isCamicadze"]):
		result["damage"] = int(result["damage"]) * 2
	result["delay"] = int(base_delay)
	result["attackSpeed"] = float(result["attackSpeed"]) + float(result["speed"])
	result["speed"] = maxf(0.02, float(result["speed"]) / size_factor)
	result["attackSpeed"] = maxf(0.04, float(result["attackSpeed"]) / size_factor)
	result["waveFrequ"] = float(result["waveFrequ"]) / size_factor
	return result


func _generate_appearances() -> void:
	appearances.clear()
	# recreateTextures(SEED) : seed(SEED + 1332), 6 rnd() (matrice du décor),
	# 1 g() (tuiles), 6 rnd() (aliensColor), puis g() pour le cou et g() pour
	# le frame des yeux. Les trois corps partagent ensuite le même Random.
	var appearance_rng := AS3Random.new(seed_value + 1332)
	for _index in range(6):
		appearance_rng.rnd()
	appearance_rng.g()
	for _index in range(6):
		appearance_rng.rnd()
	# recreateTextures : un g() pour le frame du cou (42), puis un g() pour
	# le frame des yeux (33/36/38). Les deux précèdent generateAlienBody.
	var neck_seed := appearance_rng.g()
	var eyes_seed := appearance_rng.g()
	# Les trois corps partagent le Random laissé après ces deux tirages.
	var body_rng := AS3Random.new(appearance_rng.state)
	var sizes := {"small": 2, "middle": 3, "big": 4}
	for key in ["small", "middle", "big"]:
		if not settings.has(key):
			continue
		var result := TG.generate_alien(int(sizes[key]), seed_value,
			seed_value, eyes_seed, body_rng)
		var image: Image = result.get("image", null)
		if image == null:
			continue
		# AlienSettings.attackPoint est un int : Flash tronque la valeur.
		# Le signe dépend de l'opacité du pixel central du corps généré.
		var attack_point := float(int(result.get("attackPoint",
			float(settings[key].get("attackPoint", 15.0)))))
		appearances[key] = {
			"texture": ImageTexture.create_from_image(image),
			"attackPoint": attack_point,
			"eyesSeed": eyes_seed,
			"neckSeed": neck_seed,
		}
		if key == "big":
			# recreateTextures : après le corps du grand alien, Random.g()
			# choisit le frame de la main (40). Le cou (42) est celui tiré
			# avant les yeux. Les deux reçoivent aliensColor.
			var hand_seed := body_rng.g()
			var hand_frames := maxi(1, int((DataStore.get_texture(40).get("sprite",
				{}) as Dictionary).get("frames", 1)))
			var neck_frames := maxi(1, int((DataStore.get_texture(42).get("sprite",
				{}) as Dictionary).get("frames", 1)))
			var hand_frame := hand_seed % hand_frames
			var neck_frame := neck_seed % neck_frames
			appearances[key]["handSeed"] = hand_seed
			var hand_image := TG.recolor_alien_part(HANGAR.texture(40, hand_frame), seed_value)
			var neck_image := TG.recolor_alien_part(HANGAR.texture(42, neck_frame), seed_value)
			if hand_image != null:
				appearances[key]["handTexture"] = ImageTexture.create_from_image(hand_image)
			if neck_image != null:
				appearances[key]["neckTexture"] = ImageTexture.create_from_image(neck_image)
		(settings[key] as Dictionary)["attackPoint"] = attack_point


func _apply_halving() -> void:
	halve_power = false
	if level_number <= 0:
		return
	# Math.random() n'est pas le RNG AS3 seedé. On garde une décision
	# déterministe séparée pour ne pas décaler la séquence des vagues.
	var roll_rng := AS3Random.new(seed_value + HALVE_SEED_OFFSET)
	var roll := roll_rng.rnd() * float(level_number)
	if roll <= 40.0:
		return
	halve_power = true
	galaxy_power /= 2.0
	_multiply_settings(2)


func _multiply_settings(multiplier: int) -> void:
	# AlienSettings.multiply : seuls damage et HP sont multipliés.
	for key in settings:
		var entry := settings[key] as Dictionary
		entry["damage"] = int(entry.get("damage", 1)) * multiplier
		entry["hp"] = int(entry.get("hp", 1)) * multiplier


func _build_waves() -> void:
	var rng := AS3Random.new(seed_value + 44)
	var count := int(2 + rng.rnd() * 2.0)
	var remaining := galaxy_power
	var share := 1.0 / float(count + 1)
	waves.clear()
	for index in range(count):
		var power := int(float(remaining) * WAVE_POWER_SHARE)
		remaining -= power
		var pos := galaxy_size * (float(count - index) * share + 0.1 * rng.rnd())
		var plan := _composition(power, rng)
		plan["kind"] = "local"
		plan["trigger"] = pos
		plan["power"] = power
		plan["seed"] = 0
		waves.append(plan)
	waves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["trigger"]) < float(b["trigger"]))
	for index in range(waves.size()):
		(waves[index] as Dictionary)["number"] = index + 1
	global_wave = _composition(remaining, rng)
	global_wave["kind"] = "global"
	global_wave["trigger"] = galaxy_size / 10.0
	global_wave["power"] = remaining
	global_wave["seed"] = 0
	global_wave["number"] = 0


func _composition(power: float, rng: AS3Random) -> Dictionary:
	var counts := {"big": 0, "middle": 0, "small": 0}
	var remaining := maxf(0.0, power)
	if bool(presence["big"]):
		counts["big"] = int(round(rng.rnd() * (float(remaining) / 16.0)))
		remaining -= int(counts["big"]) * 16
	if bool(presence["middle"]):
		counts["middle"] = int(round(rng.rnd() * (float(remaining) / 4.0)))
		remaining -= int(counts["middle"]) * 4
	if bool(presence["small"]):
		counts["small"] = int(round(rng.rnd() * float(remaining)))
		remaining -= int(counts["small"])
	if bool(presence["small"]):
		counts["small"] = int(counts["small"]) + int(ceil(float(remaining)))
	elif bool(presence["middle"]):
		counts["middle"] = int(counts["middle"]) + int(ceil(float(remaining) / 4.0))
	elif bool(presence["big"]):
		counts["big"] = int(counts["big"]) + int(ceil(float(remaining) / 16.0))
	# Wave.as tire bigSide, puis smallSide, puis midSide. L'ordre est
	# important : chaque tirage décale les côtés et les vagues suivantes.
	var big_side := rng.g()
	var small_side := rng.g()
	var middle_side := rng.g()
	return {
		"big": int(counts["big"]),
		"middle": int(counts["middle"]),
		"small": int(counts["small"]),
		"bigSide": big_side,
		"middleSide": middle_side,
		"smallSide": small_side,
	}


func _build_boss() -> void:
	_boss_sides_eye_set = false
	var lair := level_data.get("lair", [0.0, 0.0]) as Array
	var heart := Vector2(float(lair[0]) if lair.size() > 0 else 0.0,
		float(lair[1]) if lair.size() > 1 else 825.0)
	var rng := AS3Random.new(seed_value)
	var count_parts := -1
	count_parts += mini(int(level_number / 2.0), 5)
	count_parts += mini(int(level_number / 8.0), 5)
	count_parts += mini(int(level_number / 16.0), 5)
	count_parts += mini(int(level_number / 32.0), 5)
	# generateBaseHere : la liste est consommée avec pop(), donc dans l'ordre
	# inverse de son remplissage. addNextObj tire une largeur de rangée à
	# chaque appel et addSides part de (0, 0) avant le premier bloc.
	var part_ids: Array = []
	var base_blocks := 0
	var roll_count := count_parts
	while roll_count > 0:
		var roll := rng.g() & 0xFF
		if roll < 50:
			part_ids.append("lair_egg")
		elif roll < 170:
			part_ids.append("lair_shoot")
		else:
			base_blocks += 1
		roll_count -= 1
	if level_number > 1:
		var insert_at := rng.g() % (part_ids.size() + 1)
		part_ids.insert(insert_at, "lair_shoot")
	var ordered: Array = []
	for index in range(part_ids.size() - 1, -1, -1):
		ordered.append(part_ids[index])
	for _index in range(base_blocks):
		ordered.append("lair_base")
	var parts: Array = []
	var side_parts: Array = []
	var cur_x := 1
	var cur_y := 0
	var latest_x := 0
	var latest_y := 0
	for part_id in ordered:
		_add_boss_part(parts, str(part_id), cur_x, cur_y, latest_x, latest_y)
		if cur_x != 0:
			_add_boss_part(parts, str(part_id), -cur_x, cur_y, latest_x, latest_y)
		if cur_y != latest_y:
			# addSides() est appelé après l'ajout de la partie qui ouvre
			# une nouvelle rangée, avec latestLayerX/Y de la rangée précédente.
			_append_side(side_parts, latest_x, latest_y, rng)
			latest_y = cur_y
		# addLairObjSymmetry met à jour latestLayerX après CHAQUE partie.
		latest_x = cur_x
		# addNextObj avance curX après CHAQUE partie, puis passe à la
		# rangée suivante quand la largeur tirée est dépassée.
		cur_x += 1
		var row_limit := 2 + rng.g() % maxi(1, mini(6, 2 + int(level_number / 8.0)))
		if cur_x > row_limit:
			cur_x = 0
			cur_y += 1
	# addSides() final de generateBaseHere.
	_append_side(side_parts, latest_x, latest_y, rng)
	var interior_count := mini(6, 3 + int(level_number / 3.0))
	var interior_index := level_number % interior_count
	var interior := "lair_i_p2"
	match interior_index:
		0:
			interior = "lair_i_p2"
		1:
			interior = "lair_i_t"
		2:
			interior = "lair_i_p"
		3:
			interior = "lair_i_p3"
		4:
			interior = "lair_i_p4"
		_:
			interior = "lair_i_p5"
	var side_count := mini(5, 2 + int(level_number / 3.0))
	var side_index := (level_number + level_y * 2) % side_count
	var side_key := ""
	match side_index:
		1:
			side_key = "2"
		2:
			side_key = "3"
		3:
			side_key = "4"
		4:
			side_key = "5"
	# Comptage des enfants AlienBeamer réellement présents dans objects.json.
	var beam_count := 0
	if interior == "lair_i_p2":
		beam_count = 2
	elif interior == "lair_i_p" or interior == "lair_i_p3" or interior == "lair_i_p4" \
			or interior == "lair_i_p5":
		beam_count = 4
	if side_key == "5":
		# lair_i_el5 / lair_i_er5 : trois AlienBeamer de chaque côté.
		beam_count += 6
	var ray_count := 2 if side_key == "4" else 0
	boss = {
		"heart": heart,
		"parts": parts,
		"sideParts": side_parts,
		"baseBlocks": base_blocks,
		"rowLimit": 2 + mini(6, 2 + int(level_number / 8.0)),
		"interior": interior,
		"sideKey": side_key,
		"beamCount": beam_count,
		"taker": interior == "lair_i_t",
		"rayCount": ray_count,
		# État après le dernier addSides ; fige aussi le nombre de tirages.
		"rngState": rng.state,
		"damage": 1 + int(level_number / 10.0),
		"heartHp": 25,
		"heartBounds": 17.0,
	}


func _add_boss_part(parts: Array, profile_id: String, cell_x: int, cell_y: int,
		_latest_x: int, _latest_y: int) -> void:
	var profile := database.get_profile(profile_id)
	if profile.is_empty():
		return
	var offset := Vector2(float(cell_x * 60), float(cell_y * 55))
	var hp_base := int(profile.get("hpBase", 1))
	parts.append({
		"profile": profile_id,
		"offset": [offset.x, offset.y],
		"hp": hp_base + level_number * hp_base,
		"role": profile.get("role", ""),
	})


func _append_side(side_parts: Array, latest_x: int, latest_y: int,
		rng: AS3Random) -> void:
	# AlienBaseGenerator.addSides : le premier appel a eyeLX = NaN, donc
	# la condition court-circuite Random.rnd(). Les appels suivants tirent.
	if _boss_sides_eye_set:
		rng.rnd()
	else:
		_boss_sides_eye_set = true
	# addSides : la paroi gauche garde son orientation, la droite est
	# dessinée avec scaleX = -1.
	side_parts.append({
		"side": "left", "offset": [-latest_x * 60 - 45, latest_y * 55],
		"scaleX": 1.0})
	side_parts.append({
		"side": "right", "offset": [latest_x * 60 + 45, latest_y * 55],
		"scaleX": -1.0})


func settings_for(wave_key: String) -> Dictionary:
	return (settings.get(wave_key, {}) as Dictionary).duplicate(true)


func appearance_for(wave_key: String) -> Dictionary:
	return (appearances.get(wave_key, {}) as Dictionary).duplicate()


func summary() -> Dictionary:
	return {
		"level": level_number,
		"seed": seed_value,
		"galaxySize": galaxy_size,
		"galaxyPower": galaxy_power,
		"halvedPower": halve_power,
		"presence": presence.duplicate(),
		"settings": settings.duplicate(true),
		"bulletType": bullet_type,
		"globalTargetSpeed1": global_target_speed1,
		"globalTargetSpeed2": global_target_speed2,
		"resourceSpawnQuantity": resource_spawn_quantity,
		"waves": waves.duplicate(true),
		"globalWave": global_wave.duplicate(true),
		"boss": boss.duplicate(true),
		"error": error,
	}
