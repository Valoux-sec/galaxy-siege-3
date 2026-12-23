class_name ModuleCatalog
extends RefCounted
## Catalogue des 20 types de modules, construit depuis les données extraites.
##
## `Data/ship_modules.json` est généré par `tools/build_ship_data.py` à partir
## de `Data/modules.json` et de `docs/module_stats.json` (variante B). Les
## statistiques des niveaux 2 à 20 sont calculées, pas observées : le catalogue
## conserve donc le drapeau `calculated` et ne prétend pas les valider.
##
## Les modules standards et les nouvelles armes 60/61/62 vont jusqu'au niveau
## 20 ; le module fabriqué 50 jusqu'à 38 ; 55/56/57 gardent leur plafond propre.

const DATA_PATH := "res://Data/ship_modules.json"
const EXPECTED_TYPES := [0, 1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 36, 40, 50, 55, 56, 57, 60, 61, 62]
## `Module.updateView` initialise `delay` à 90 avant son switch ; le type 50
## (`CRAFTED`) ne le remplace pas.
const CRAFTED_DELAY := 90
## Plafonds de `AwardRecord.as` et de `Module.updateView()`. Le type 50 est
## fabriqué jusqu'au niveau 38 (R+G+B-2 avec 40 ingénieurs au maximum).
const MAX_LEVELS := {50: 38, 55: 3, 56: 1, 57: 3}
const DEFAULT_MAX_LEVEL := 20
## Bornes de validation du module fabriqué (type 50). CraftRoom.as exige au
## moins un cristal de chaque couleur et 40 ingénieurs au maximum :
## R,G,B >= 1 et R+G+B <= 40, donc dégâts R+1 <= 39, portée 95+25G <= 1045,
## balles <= 38, PV 5+2(R+G+B) <= 85, prix 4(R+G+B) <= 160.
const CRAFTED_MAX_TOTAL := 40
const CRAFTED_LIMITS := {
	"damage": [0, 39],
	"range": [0, 1045],
	"bulletsCount": [0, 38],
	"HP": [0, 85],
	"price": [0, 160],
	"engineersUsed": [0, 40],
	"delay": [1, 600],
}

var types: Dictionary = {}
var type_order: Array = []
var calculated := false
var warning := ""
var error := ""
var loaded := false
var _max_price := -1


func _init() -> void:
	load_catalog()


func load_catalog() -> bool:
	types.clear()
	type_order.clear()
	_max_price = -1
	error = ""
	if not FileAccess.file_exists(DATA_PATH):
		error = "catalogue absent : %s" % DATA_PATH
		return false
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		error = "catalogue illisible : %s" % DATA_PATH
		return false
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		error = "catalogue JSON invalide ligne %d : %s" % [
			json.get_error_line(), json.get_error_message()]
		return false
	if typeof(json.data) != TYPE_DICTIONARY:
		error = "catalogue : racine inattendue"
		return false
	var data: Dictionary = json.data
	var raw_types: Variant = data.get("types", {})
	if typeof(raw_types) != TYPE_DICTIONARY:
		error = "catalogue : `types` absent"
		return false
	types = raw_types
	calculated = bool(data.get("calculated", false))
	warning = str(data.get("warning", ""))
	for value in data.get("typeOrder", []):
		type_order.append(int(value))
	if type_order.is_empty():
		for key in types.keys():
			type_order.append(int(key))
		type_order.sort()
	loaded = type_order.size() == EXPECTED_TYPES.size()
	if not loaded:
		error = "catalogue : %d types au lieu de 20" % type_order.size()
	return loaded


func has_type(type_id: int) -> bool:
	return types.has(str(type_id))


func max_level_for(type_id: int) -> int:
	return int(MAX_LEVELS.get(type_id, DEFAULT_MAX_LEVEL))


func max_price() -> int:
	## Prix catalogue maximal, calculé une fois depuis le catalogue chargé :
	## sert de plafond de validation au prix payé d'un module sauvegardé.
	if _max_price >= 0:
		return _max_price
	var maximum := 0
	for value in type_order:
		var type_id := int(value)
		for level in range(1, max_level_for(type_id) + 1):
			var sample_crafted: Dictionary = {"R": 14, "G": 13, "B": 13} \
				if type_id == 50 else {}
			var stats := stats_for(type_id, level, sample_crafted)
			maximum = maxi(maximum, int(stats.get("price", 0)))
	_max_price = maximum
	return _max_price


static func is_valid_type_level(type_id: int, level: int) -> bool:
	return type_id in EXPECTED_TYPES and level >= 1 \
		and level <= int(MAX_LEVELS.get(type_id, DEFAULT_MAX_LEVEL))


static func _is_finite_integer(value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floor(number)


static func _bounded_integer(value: Variant, limits: Array) -> bool:
	if not _is_finite_integer(value):
		return false
	var number := int(value)
	return number >= int(limits[0]) and number <= int(limits[1])


static func sanitize_crafted(crafted: Dictionary) -> Dictionary:
	## Valide la forme sauvegardée de `crafted` : soit R/G/B (cristaux, au moins
	## un de chaque et 40 au total), soit les statistiques AS3 (dégâts, portée,
	## balles et champs optionnels). Si HP, price ou engineersUsed est fourni,
	## la cohérence dérivée de R/G/B est exigée. Retourne le dictionnaire
	## canonique, ou {} si une valeur est invalide.
	if crafted.is_empty():
		return {}
	var has_as3 := crafted.has("damage") or crafted.has("range") \
		or crafted.has("bulletsCount")
	if has_as3:
		if not (crafted.has("damage") and crafted.has("range")
				and crafted.has("bulletsCount")):
			return {}
		for key in crafted.keys():
			if not CRAFTED_LIMITS.has(str(key)):
				return {}
			if not _bounded_integer(crafted[key], CRAFTED_LIMITS[str(key)]):
				return {}
		var cleaned: Dictionary = {}
		for key in crafted.keys():
			cleaned[str(key)] = int(crafted[key])
		if crafted.has("HP") or crafted.has("price") or crafted.has("engineersUsed"):
			var damage := int(cleaned["damage"])
			var range_value := int(cleaned["range"])
			var bullets := int(cleaned["bulletsCount"])
			if damage < 2 or bullets < 1 or range_value < 120 \
					or (range_value - 95) % 25 != 0:
				return {}
			var total := (damage - 1) + int((range_value - 95) / 25) + bullets
			if total > CRAFTED_MAX_TOTAL:
				return {}
			if cleaned.has("HP") and int(cleaned["HP"]) != 5 + 2 * total:
				return {}
			if cleaned.has("price") and int(cleaned["price"]) != 4 * total:
				return {}
			if cleaned.has("engineersUsed") \
					and int(cleaned["engineersUsed"]) != total:
				return {}
		return cleaned
	for key in crafted.keys():
		if not (str(key) in ["R", "G", "B"]):
			return {}
	if not (crafted.has("R") and crafted.has("G") and crafted.has("B")):
		return {}
	var total := 0
	var cleaned_rgb: Dictionary = {}
	for key in ["R", "G", "B"]:
		if not _bounded_integer(crafted[key], [1, CRAFTED_MAX_TOTAL]):
			return {}
		var value := int(crafted[key])
		cleaned_rgb[key] = value
		total += value
	if total > CRAFTED_MAX_TOTAL:
		return {}
	return cleaned_rgb


static func clean_config_entry(raw: Variant, catalog: ModuleCatalog) -> Dictionary:
	## Validation unique d'une entrée de configuration sauvegardée : identifiant,
	## cellule et rotation bornées, type/niveau du catalogue, `crafted` assaini
	## et statistiques recalculées depuis le catalogue.
	if catalog == null or typeof(raw) != TYPE_DICTIONARY:
		return {}
	var entry := raw as Dictionary
	var raw_id: Variant = entry.get("id", "")
	if typeof(raw_id) != TYPE_STRING:
		return {}
	var id := str(raw_id).strip_edges()
	if id.is_empty() or id.length() > 64:
		return {}
	var raw_cell: Variant = entry.get("cell", [])
	if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2:
		return {}
	var cell := raw_cell as Array
	if not _is_finite_integer(cell[0]) or not _is_finite_integer(cell[1]):
		return {}
	var cell_x := int(cell[0])
	var cell_y := int(cell[1])
	if cell_x < 0 or cell_y < 0 or cell_x >= ShipGrid.WIDTH \
			or cell_y >= ShipGrid.HEIGHT:
		return {}
	var raw_type: Variant = entry.get("type_id", entry.get("type", -1))
	var raw_level: Variant = entry.get("level", 1)
	if not _is_finite_integer(raw_type) or not _is_finite_integer(raw_level):
		return {}
	var type_id := int(raw_type)
	var level := int(raw_level)
	if not catalog.has_type(type_id) or not is_valid_type_level(type_id, level):
		return {}
	var raw_rotation: Variant = entry.get("rotation", 0)
	if not _is_finite_integer(raw_rotation):
		return {}
	var rotation := int(raw_rotation)
	if rotation < 0 or rotation > 270 or rotation % 90 != 0:
		return {}
	var raw_crafted: Variant = entry.get("crafted", {})
	if typeof(raw_crafted) != TYPE_DICTIONARY:
		return {}
	var crafted: Dictionary = {}
	if type_id == 50:
		crafted = sanitize_crafted(raw_crafted as Dictionary)
		if crafted.is_empty():
			return {}
	var stats := catalog.stats_for(type_id, level, crafted)
	if stats.is_empty():
		return {}
	return {
		"id": id,
		"type_id": type_id,
		"level": level,
		"cell": [cell_x, cell_y],
		"rotation": rotation,
		"stats": stats.duplicate(true),
		"crafted": crafted.duplicate(true),
		"alive": true,
	}


func get_type(type_id: int) -> Dictionary:
	var value: Variant = types.get(str(type_id), {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


func make_module(type_id: int, level: int = 1, location: String = "store",
		cell: Vector2i = Vector2i(-1, -1), rotation: int = 0,
		crafted: Dictionary = {}) -> ShipModule:
	if not has_type(type_id):
		return null
	# Les modules fabriqués (type 50) dépassent le niveau 20 : CraftRoom.as crée
	# `Module.getNew(50, R+G+B-2, ...)`, soit jusqu'au niveau 38 avec 40
	# ingénieurs. Les modules standards et les armes 60/61/62 suivent le
	# plafond 20 ; 55/56/57 gardent leur plafond propre.
	if level < 1 or level > max_level_for(type_id):
		return null
	var data := get_type(type_id)
	var stored_crafted: Dictionary = {}
	var stats: Dictionary
	if type_id == 50:
		stored_crafted = sanitize_crafted(crafted)
		if stored_crafted.is_empty():
			return null
		stats = _crafted_stats_clean(stored_crafted)
	else:
		stored_crafted = crafted.duplicate(true)
		stats = stats_for(type_id, level, crafted)
	if stats.is_empty():
		return null
	var module := ShipModule.new()
	module.type_id = type_id
	module.level = level
	module.location = location
	module.cell = cell
	module.rotation = rotation
	module.stats = stats
	module.price = int(stats.get("price", 0))
	module.paid_price = module.price
	module.name_key = str(data.get("nameKey", str(type_id)))
	module.premium = bool(data.get("premium", false))
	module.crafted = stored_crafted
	module.visual = _dict(data.get("visual", {})).duplicate(true)
	# L'Acceptor original a `rect = 50 x 50` et `isSingle = true` pour chaque
	# case du port. Un Module n'y occupe donc qu'une seule case, même si son
	# sprite 64 x 64 déborde visuellement. Le noyau accepte néanmoins d'autres
	# empreintes pour les tests et les futures étapes.
	module.footprint = Vector2i.ONE
	module.allowed_rotations = [0]
	return module


func stats_for(type_id: int, level: int, crafted: Dictionary = {}) -> Dictionary:
	if not has_type(type_id) or level < 1 or level > max_level_for(type_id):
		return {}
	var data := get_type(type_id)
	if type_id == 50:
		var cleaned := sanitize_crafted(crafted)
		return _crafted_stats_clean(cleaned) if not cleaned.is_empty() else {}
	var stats: Dictionary = {}
	if type_id == 55:
		var prices: Array = _dict(data.get("special", {})).get("priceByLevel", [])
		if level > prices.size():
			return {}
		stats = {"price": int(prices[level - 1]), "HP": 20}
	elif type_id == 56:
		# AS3 divise des Number : 1²/2 + 1 = 1,5, et `price` (int) reçoit 75.
		stats = {"price": int(50.0 * (float(int(level * level)) / 2.0 + 1.0)), "HP": 15}
	elif type_id == 57:
		var prices_call: Array = _dict(data.get("special", {})).get("priceByLevel", [])
		if level > prices_call.size():
			return {}
		stats = {"price": int(prices_call[level - 1]), "HP": 10 * level}
	else:
		var levels := _dict(data.get("levels", {}))
		var raw: Variant = levels.get(str(level), {})
		if typeof(raw) != TYPE_DICTIONARY:
			return {}
		stats = (raw as Dictionary).duplicate(true)
		# Champs dérivés de Module.updateView(), absents des paramètres aléatoires.
		if type_id >= 0 and type_id <= 3:
			stats["control"] = 1
		if type_id == 25:
			stats["delay"] = 30
		if not stats.has("fuel"):
			stats["fuel"] = 0
		if not stats.has("capacity"):
			stats["capacity"] = 0
	return _with_hp_progression(type_id, level, stats)


func _with_hp_progression(type_id: int, level: int, stats: Dictionary) -> Dictionary:
	## Les paramètres aléatoires d'origine donnent parfois le même HP à deux
	## niveaux (Riffle 1 et 2, Laser 1 à 5, grappin à tous les niveaux). Le
	## niveau propre du module doit pourtant renforcer sa résistance : on
	## garantit donc au moins 10 % du HP de base (arrondi, minimum 1) par niveau,
	## sans jamais diminuer la valeur du catalogue. Le module fabriqué (type 50)
	## garde ses statistiques R/G/B, qui ne dépendent pas du niveau.
	if level <= 1 or not stats.has("HP"):
		return stats
	var base_hp := int(stats_for(type_id, 1).get("HP", int(stats["HP"])))
	var previous_hp := int(stats_for(type_id, level - 1).get("HP", base_hp))
	var step := maxi(1, int(round(float(base_hp) * 0.1)))
	stats["HP"] = maxi(int(stats["HP"]), previous_hp + step)
	return stats


func _crafted_stats_clean(cleaned: Dictionary) -> Dictionary:
	# Import AS3 : `SHIP` ne conserve pas R/G/B, seulement les statistiques
	# fabriquées. On accepte donc les deux formes, sans recalculer les valeurs
	# observées dans la sauvegarde, après validation des bornes.
	if cleaned.has("damage"):
		return {
			"price": int(cleaned.get("price", 0)),
			"HP": int(cleaned.get("HP", 0)),
			"damage": int(cleaned.get("damage", 0)),
			"range": int(cleaned.get("range", 0)),
			"bulletsCount": int(cleaned.get("bulletsCount", 0)),
			"delay": _crafted_delay(cleaned),
			"control": 0,
			"fuel": 0,
			"capacity": 0,
			"engineersUsed": int(cleaned.get("engineersUsed", 0)),
		}
	var red := int(cleaned.get("R", 0))
	var green := int(cleaned.get("G", 0))
	var blue := int(cleaned.get("B", 0))
	var total := red + green + blue
	return {
		"price": 4 * total,
		"HP": 5 + 2 * total,
		"damage": red + 1,
		"range": 95 + 25 * green,
		"bulletsCount": blue,
		"delay": _crafted_delay(cleaned),
		"control": 0,
		"fuel": 0,
		"capacity": 0,
		"engineersUsed": total,
	}


func _crafted_delay(crafted: Dictionary) -> int:
	# `Module.updateView` initialise `delay` à 90 avant le switch et le cas 50
	# ne le remplace pas. Une sauvegarde AS3 ne conserve pas cette valeur :
	# elle est donc reconstruite, comme les autres champs dérivés.
	return int(crafted.get("delay", CRAFTED_DELAY))


func level_data(type_id: int, level: int) -> Dictionary:
	var data := get_type(type_id)
	return _dict(_dict(data.get("levels", {})).get(str(level), {}))


func report() -> Dictionary:
	return {
		"ok": loaded and error.is_empty(),
		"types": type_order.size(),
		"typeIds": type_order.duplicate(),
		"calculatedLevels": calculated,
		"warning": warning,
		"error": error,
	}


func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
