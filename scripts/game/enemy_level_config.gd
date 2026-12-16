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
## Galaxy.recreateTextures resème Random avec SEED + 1332.
const TEXTURE_SEED_OFFSET := 1332
## generateAlienBody : 33/36/38 avec la taille 2/3/4 du profil.
const APPEARANCE_SIZES := {"small": 2, "middle": 3, "big": 4}
## Galaxy.recreateTextures : racine enemyHand_* placée sur un cercle de 20.
const BIG_ARM_ORBIT_RADIUS := 20.0
## AlienSettings.size des trois profils (alien_small/middle/big).
const SETTINGS_KEYS := {1: "small", 8: "middle", 64: "big"}
## Nombre maximum d'apparences de niveau gardées en mémoire.
const APPEARANCE_CACHE_LIMIT := 6

var level_data: Dictionary = {}
var database: EnemyDatabase = null
var level_number := 0
var level_y := 0
var seed_value := 0
var galaxy_size := 0.0
var galaxy_power := 0
var presence := {"small": true, "middle": true, "big": true}
var settings: Dictionary = {}
var bullet_type := 2
var global_target_speed1 := 0.01
var global_target_speed2 := 0.00273
var resource_spawn_quantity := 6
var waves: Array = []
var global_wave: Dictionary = {}
var boss: Dictionary = {}
## Apparence générée par niveau (recreateTextures / generateAlienBody).
## Chaque taille présente reçoit sa texture, sa teinte et son attackPoint.
var appearances: Dictionary = {}
var error := ""
## Cache FIFO des apparences composées, indexé par seed, présence et archive.
## Un Dictionary Godot 4 garde l'ordre d'insertion : la première clé est la
## plus ancienne.
static var _appearance_cache: Dictionary = {}


## Construit la configuration du niveau.
##
## `with_appearances = false` garde les formules (présence, PV, vagues, boss)
## sans composer les textures d'apparences et laisse `attackPoint` à la valeur du
## profil : les contrôles qui n'affichent rien n'ont pas à payer la génération
## d'images.
func configure(data: Dictionary, db: EnemyDatabase,
		with_appearances: bool = true) -> bool:
	if not _configure_base(data, db):
		return false
	_build_waves()
	_build_boss()
	# Reconfigurer une instance ne doit jamais laisser les textures du niveau
	# précédent, même quand on ne les recompose pas.
	appearances.clear()
	if with_appearances:
		_build_appearances()
	error = ""
	return true


func configure_details(data: Dictionary, db: EnemyDatabase) -> bool:
	## Fiche de planète : présence, réglages et apparences d'archive
	## (`isGrayScale` de PlanetDetails.onShow), sans vagues ni base alien.
	if not _configure_base(data, db):
		return false
	waves.clear()
	global_wave.clear()
	boss.clear()
	_build_appearances(true)
	error = ""
	return true


func _configure_base(data: Dictionary, db: EnemyDatabase) -> bool:
	level_data = data
	database = db
	if database == null or not database.load_data():
		error = "base d'ennemis indisponible"
		return false
	level_number = int(data.get("number", data.get("x", 0)))
	level_y = int(data.get("y", 0))
	seed_value = int(data.get("seed", 0))
	var height := int(data.get("height", 42))
	galaxy_size = float((height - 12) * 50)
	galaxy_power = 26 + level_number * 20
	var rng := AS3Random.new(seed_value)
	settings.clear()
	_presence(rng)
	settings["small"] = _make_settings(1, database.get_profile("alien_small"), rng)
	if bool(presence["middle"]):
		settings["middle"] = _make_settings(8, database.get_profile("alien_middle"), rng)
	if bool(presence["big"]):
		settings["big"] = _make_settings(64, database.get_profile("alien_big"), rng)
	bullet_type = (rng.g() & 0x0F) + 2
	global_target_speed1 = 0.008 + rng.rnd() * 0.004
	global_target_speed2 = 0.00203 + rng.rnd() * 0.002
	if (rng.g() & 1) == 0:
		global_target_speed1 *= -1.0
	# Galaxy.generate teste `Math.random() % _loc6_ > 40`. Math.random() rend
	# une valeur de [0,1) ; le modulo par un niveau >= 1 laisse la fraction
	# inchangée, donc la comparaison est toujours fausse. Au niveau 0, le modulo
	# par zéro donne NaN, faux aussi. La branche AS3 ne s'exécute jamais :
	# ni la puissance divisée par 2, ni les PV et dégâts doublés.
	if level_number == 0:
		resource_spawn_quantity = 6
	elif level_number < 4:
		resource_spawn_quantity = 16
	else:
		resource_spawn_quantity = 90
	return true


func configure_farm(data: Dictionary, db: EnemyDatabase, seed_input: int) -> bool:
	## Configuration de la Faille : les trois tailles sont toujours présentes,
	## aucune vague de niveau ni base alien n'est construite. Les PV et dégâts
	## de base restent ceux du niveau 1 ; FarmRun les module vague par vague.
	database = db
	if database == null or not database.load_data():
		error = "base d'ennemis indisponible"
		return false
	level_data = data
	level_number = 0
	level_y = 0
	seed_value = seed_input
	var height := int(data.get("height", 20))
	galaxy_size = float((height - 12) * 50)
	galaxy_power = 26
	presence = {"small": true, "middle": true, "big": true}
	settings.clear()
	var rng := AS3Random.new(seed_value + 44)
	settings["small"] = _make_settings(1, database.get_profile("alien_small"), rng)
	settings["middle"] = _make_settings(8, database.get_profile("alien_middle"), rng)
	settings["big"] = _make_settings(64, database.get_profile("alien_big"), rng)
	bullet_type = (rng.g() & 0x0F) + 2
	global_target_speed1 = 0.008 + rng.rnd() * 0.004
	global_target_speed2 = 0.00203 + rng.rnd() * 0.002
	if (rng.g() & 1) == 0:
		global_target_speed1 *= -1.0
	resource_spawn_quantity = 6
	waves.clear()
	global_wave.clear()
	boss.clear()
	_build_appearances()
	error = ""
	return true


func _presence(rng: AS3Random) -> void:
	presence = {"small": true, "middle": true, "big": true}
	if level_number >= 4:
		# Galaxy.generate : `_loc8_` est un int, la division est donc
		# tronquée (`_loc8_ = _loc8_ / 18`). Un compteur flottant ajoute des
		# itérations et retire des tailles que l'original conserve.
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
	var modifier_count := float(level_number) / 5.0 + sqrt(float(size_value))
	var base_delay := 180.0
	# AlienSettings : `_loc6_` est un Number ; 2.8 produit 3 modifications.
	# Borne dure sur le nombre de tirages : aucun tirage ne doit pouvoir faire
	# tourner la boucle indéfiniment si le RNG rend toujours la branche 1.
	var max_modifiers := int(ceil(modifier_count)) + 64
	while modifier_count > 0.0 and max_modifiers > 0:
		max_modifiers -= 1
		match rng.g() % 5:
			0:
				result["damage"] = int(result["damage"]) + 1
			1:
				if int(result["range"]) < 250:
					result["range"] = int(result["range"]) + 10
				# range déjà au plafond : la modification est consommée sans
				# rien changer, elle ne rend pas son jeton à la boucle.
			2:
				result["speed"] = float(result["speed"]) + 0.02
			3:
				base_delay *= 0.95
			_:
				result["attackSpeed"] = float(result["attackSpeed"]) + 0.1
		modifier_count -= 1.0
	if bool(result["isCamicadze"]):
		result["damage"] = int(result["damage"]) * 2
	result["delay"] = int(base_delay)
	result["attackSpeed"] = float(result["attackSpeed"]) + float(result["speed"])
	result["speed"] = maxf(0.02, float(result["speed"]) / size_factor)
	result["attackSpeed"] = maxf(0.04, float(result["attackSpeed"]) / size_factor)
	result["waveFrequ"] = float(result["waveFrequ"]) / size_factor
	return result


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


func _composition(power: int, rng: AS3Random) -> Dictionary:
	var counts := {"big": 0, "middle": 0, "small": 0}
	var remaining := maxi(0, power)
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
	return {
		"big": int(counts["big"]),
		"middle": int(counts["middle"]),
		"small": int(counts["small"]),
		# Wave.as tire bigSide, puis smallSide, puis midSide : l'ordre
		# conditionne les apparitions et tous les tirages suivants.
		"bigSide": rng.g(),
		"smallSide": rng.g(),
		"middleSide": rng.g(),
	}


func _build_boss() -> void:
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
	var eyes_defined := false
	for part_id in ordered:
		_add_boss_part(parts, str(part_id), cur_x, cur_y, latest_x, latest_y)
		if cur_x != 0:
			_add_boss_part(parts, str(part_id), -cur_x, cur_y, latest_x, latest_y)
		if cur_y != latest_y:
			# addSides() est appelé après l'ajout de la partie qui ouvre
			# une nouvelle rangée, avec latestLayerX/Y de la rangée précédente.
			_append_side(side_parts, latest_x, latest_y, rng, eyes_defined)
			eyes_defined = true
			latest_y = cur_y
		latest_x = cur_x
		cur_x += 1
		var row_limit := 2 + rng.g() % maxi(1, mini(6, 2 + int(level_number / 8.0)))
		if cur_x > row_limit:
			cur_x = 0
			cur_y += 1
	# addSides() final de generateBaseHere.
	_append_side(side_parts, latest_x, latest_y, rng, eyes_defined)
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
		rng: AS3Random, eyes_defined: bool) -> void:
	# addSides() : `if(isNaN(eyeLX) || Random.rnd() > 0.5)`. Le premier appel
	# part de eyeLX = NaN et ne consomme donc aucun tirage ; les suivants en
	# consomment un, ce qui décale les largeurs de rangée.
	if eyes_defined:
		rng.rnd()
	side_parts.append({
		"side": "left", "offset": [-latest_x * 60 - 45, latest_y * 55],
		"scaleX": 1})
	side_parts.append({
		"side": "right", "offset": [latest_x * 60 + 45, latest_y * 55],
		"scaleX": -1})


static func clear_appearance_cache() -> void:
	_appearance_cache.clear()


func _cached_appearances(cache_key: String) -> bool:
	## Restaure une copie profonde des apparences mémorisées et réaligne
	## `attackPoint` dans les réglages ; faux si la clé est absente.
	if not _appearance_cache.has(cache_key):
		return false
	appearances = (_appearance_cache[cache_key] as Dictionary).duplicate(true)
	for key_value in appearances.keys():
		var key := str(key_value)
		if settings.has(key):
			(settings[key] as Dictionary)["attackPoint"] = float(
				(appearances[key_value] as Dictionary).get("attackPoint", 0.0))
	return true


func _remember_appearances(cache_key: String) -> void:
	## Mémorise une copie et évince la plus ancienne entrée au-delà de la limite.
	if _appearance_cache.size() >= APPEARANCE_CACHE_LIMIT:
		_appearance_cache.erase(_appearance_cache.keys()[0])
	_appearance_cache[cache_key] = appearances.duplicate(true)


func _build_appearances(archive: bool = false) -> void:
	## Galaxy.recreateTextures : Random.seed(SEED + 1332), deux matrices de
	## couleur à 6 rnd(), le tileset puis le cou entre elles, et enfin le
	## tirage `_loc10_` (frame des yeux) partagé par les trois corps.
	## `archive` applique la matrice grise de PlanetDetails.onShow.
	appearances.clear()
	# Relancer le même niveau (ou rouvrir sa fiche) réutilise les textures
	# déjà composées : la clé couvre tout ce qui influence la génération.
	var cache_key := "%d:%s:%s:%s:%s" % [seed_value,
		str(bool(presence.get("small", false))),
		str(bool(presence.get("middle", false))),
		str(bool(presence.get("big", false))), str(archive)]
	if _cached_appearances(cache_key):
		return
	var palette: Array = GeneratorPalettes.alien(seed_value)
	if archive:
		palette = GeneratorPalettes.grayscale(palette)
	var rng := AS3Random.new(seed_value + TEXTURE_SEED_OFFSET)
	for _index in range(6):
		rng.rnd()
	rng.g()
	for _index in range(6):
		rng.rnd()
	rng.g()
	var eyes_seed := rng.g()
	for key in ["small", "middle", "big"]:
		if not bool(presence.get(key, false)):
			continue
		var size_value := int(APPEARANCE_SIZES[key])
		var body := TextureGenerator.generate_alien(size_value, seed_value,
			seed_value, eyes_seed, rng, TextureGenerator.ALIEN_APPEARANCE_SCALE,
			archive)
		var attack_point := float(body.get("attackPoint", 15.0))
		var texture := TextureGenerator.appearance_texture(body)
		if texture == null:
			continue
		appearances[key] = {
			"size": size_value,
			"texture": texture,
			"attackPoint": attack_point,
			"tint": _palette_tint(palette),
			"eyesSeed": eyes_seed,
			"archive": archive,
			"arms": [],
		}
		# recreateTextures affecte aussi Alien.settings*.attackPoint.
		if settings.has(key):
			(settings[key] as Dictionary)["attackPoint"] = attack_point
	if bool(presence.get("big", false)) and appearances.has("big"):
		(appearances["big"] as Dictionary)["arms"] = _build_big_arms(rng)
	_remember_appearances(cache_key)


static func _build_big_arms(rng: AS3Random) -> Array:
	## Galaxy.recreateTextures, bloc bigPresent : après les corps, tirage de la
	## frame des mains 40, de la variante enemyHand_* (ordre de Data/objects.json,
	## comme Lib.getObjectsList), puis 1 à 4 paires de bras. Chaque bras porte la
	## chaîne complète de son objet, racine comprise, avec la position orbitale
	## (rayon 20) et l'échelle de la paire déjà appliquées à la racine.
	var hand_sprite: Dictionary = DataStore.get_texture(40).get("sprite", {})
	var hand_frames := maxi(1, int(hand_sprite.get("frames", 1)))
	var hand_frame := int(rng.g()) % hand_frames  # handFrame de la texture 40
	var names: Array = DataStore.object_names("enemyHand_")
	var variant := ""
	if names.is_empty():
		rng.g()
	else:
		variant = str(names[int(float(rng.g()) / 117.0) % names.size()])
	var roll := rng.g() % 30
	var count := int(1.4 + float(roll * roll) / 290.0)
	var scale_value := 0.7 + _rnd(rng) * 0.3
	var angle := -2.741592653589793 + _rnd(rng) * 1.9
	var step := -angle * (0.3 + _rnd(rng) * 0.5) / float(count)
	_rnd(rng)  # AlienPart.phaseShift, sans effet sur les positions statiques
	var template: Dictionary = DataStore.get_object(variant)
	var arms: Array = []
	for _index in range(count):
		var chain := _hand_chain(template)
		if not chain.is_empty():
			chain["x"] = cos(angle) * BIG_ARM_ORBIT_RADIUS
			chain["y"] = sin(angle) * BIG_ARM_ORBIT_RADIUS
			chain["r"] = angle
			chain["scale"] = scale_value
		arms.append({
			"angle": angle,
			"scale": scale_value,
			"variant": variant,
			"handFrame": hand_frame,
			"chain": chain,
		})
		scale_value *= 0.79
		angle += step
	return arms


static func _hand_chain(template: Dictionary) -> Dictionary:
	## AlienPart de Data/objects.json normalisé (attributs par défaut résolus)
	## pour le rendu : animation, position, rotation, échelle uniforme, étirement
	## de texture (scaleX/scaleY) et décalage de texture (midX/midY).
	if template.is_empty():
		return {}
	var attrs: Dictionary = template.get("attrs", {})
	var node := {
		"animation": int(attrs.get("animation", 0)),
		"x": float(attrs.get("x", 0.0)),
		"y": float(attrs.get("y", 0.0)),
		"r": float(attrs.get("r", 0.0)),
		"scale": float(attrs.get("scale", 1.0)),
		"scaleX": float(attrs.get("scaleX", 1.0)),
		"scaleY": float(attrs.get("scaleY", 1.0)),
		"midX": float(attrs.get("midX", 0.0)),
		"midY": float(attrs.get("midY", 0.0)),
	}
	var children: Array = []
	for value in template.get("children", []):
		if typeof(value) == TYPE_DICTIONARY:
			var child := _hand_chain(value as Dictionary)
			if not child.is_empty():
				children.append(child)
	node["children"] = children
	return node


static func _rnd(rng: AS3Random) -> float:
	return float(rng.g() % 200) / 199.0


func _palette_tint(palette: Array) -> Color:
	## Approximation de la ColorMatrixFilter appliquée aux cous (42) et mains
	## (40) du grand alien : seul un modulate par niveau est appliqué à l'écran.
	if palette.size() < 20:
		return Color.WHITE
	return Color(
		clampf(float(palette[0]) + 0.2, 0.0, 1.0),
		clampf(float(palette[6]) + 0.2, 0.0, 1.0),
		clampf(float(palette[12]) + 0.2, 0.0, 1.0))


func appearance_for_size(size_value: int) -> Dictionary:
	## `size_value` est l'AlienSettings.size (1, 8 ou 64), pas la taille du
	## corps généré (2, 3 ou 4).
	return appearance_for(str(SETTINGS_KEYS.get(size_value, "")))


func appearance_for(wave_key: String) -> Dictionary:
	return appearances.get(wave_key, {}) as Dictionary


func settings_for(wave_key: String) -> Dictionary:
	return (settings.get(wave_key, {}) as Dictionary).duplicate(true)


func summary() -> Dictionary:
	return {
		"level": level_number,
		"seed": seed_value,
		"galaxySize": galaxy_size,
		"galaxyPower": galaxy_power,
		"presence": presence.duplicate(),
		"settings": settings.duplicate(true),
		"bulletType": bullet_type,
		"globalTargetSpeed1": global_target_speed1,
		"globalTargetSpeed2": global_target_speed2,
		"resourceSpawnQuantity": resource_spawn_quantity,
		"waves": waves.duplicate(true),
		"globalWave": global_wave.duplicate(true),
		"boss": boss.duplicate(true),
		"appearances": appearances.duplicate(),
		"error": error,
	}
