class_name ModuleCatalog
extends RefCounted
## Catalogue des 17 types de modules, construit depuis les données extraites.
##
## `Data/ship_modules.json` est généré par `tools/build_ship_data.py` à partir
## de `Data/modules.json` et de `docs/module_stats.json` (variante B). Les
## statistiques des niveaux 2 à 20 sont calculées, pas observées : le catalogue
## conserve donc le drapeau `calculated` et ne prétend pas les valider.
##
## `AwardRecord.as` propose les armes 10/15/30 jusqu'au niveau 20 ; les autres
## types restent plafonnés à 10 (ou à leur plafond propre pour 50/55/56/57).

const DATA_PATH := "res://Data/ship_modules.json"
const EXPECTED_TYPES := [0, 1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 36, 40, 50, 55, 56, 57]
const PORT_SIZE_DEFAULT := 13
## `Module.updateView` initialise `delay` à 90 avant son switch ; le type 50
## (`CRAFTED`) ne le remplace pas.
const CRAFTED_DELAY := 90
## Plafonds de `AwardRecord.as` et de `Module.updateView()`. Le type 50 est
## fabriqué jusqu'au niveau 38 (R+G+B-2 avec 40 ingénieurs au maximum).
const MAX_LEVELS := {10: 20, 15: 20, 30: 20, 50: 38}
const DEFAULT_MAX_LEVEL := 10

var types: Dictionary = {}
var type_order: Array = []
var calculated := false
var warning := ""
var error := ""
var loaded := false


func _init() -> void:
	load_catalog()


func load_catalog() -> bool:
	types.clear()
	type_order.clear()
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
		error = "catalogue : %d types au lieu de 17" % type_order.size()
	return loaded


func has_type(type_id: int) -> bool:
	return types.has(str(type_id))


func max_level_for(type_id: int) -> int:
	return int(MAX_LEVELS.get(type_id, DEFAULT_MAX_LEVEL))


func get_type(type_id: int) -> Dictionary:
	var value: Variant = types.get(str(type_id), {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


func make_module(type_id: int, level: int = 1, location: String = "store",
		cell: Vector2i = Vector2i(-1, -1), rotation: int = 0,
		crafted: Dictionary = {}) -> ShipModule:
	if not has_type(type_id):
		return null
	# Les modules fabriqués (type 50) dépassent le niveau 10 : CraftRoom.as crée
	# `Module.getNew(50, R+G+B-2, ...)`, soit jusqu'au niveau 38 avec 40
	# ingénieurs. Les armes 10/15/30 suivent le plafond 20 d'AwardRecord.as.
	if level < 1 or level > max_level_for(type_id):
		return null
	var data := get_type(type_id)
	var stats := stats_for(type_id, level, crafted)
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
	module.crafted = crafted.duplicate(true)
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
		return _crafted_stats(crafted)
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


func _crafted_stats(crafted: Dictionary) -> Dictionary:
	# Import AS3 : `SHIP` ne conserve pas R/G/B, seulement les statistiques
	# fabriquées. On accepte donc les deux formes, sans recalculer les valeurs
	# observées dans la sauvegarde.
	if crafted.has("damage") and crafted.has("range") and crafted.has("bulletsCount"):
		return {
			"price": int(crafted.get("price", 0)),
			"HP": int(crafted.get("HP", 0)),
			"damage": int(crafted.get("damage", 0)),
			"range": int(crafted.get("range", 0)),
			"bulletsCount": int(crafted.get("bulletsCount", 0)),
			"delay": _crafted_delay(crafted),
			"control": 0,
			"fuel": 0,
			"capacity": 0,
			"engineersUsed": int(crafted.get("engineersUsed", 0)),
		}
	var red := int(crafted.get("R", 0))
	var green := int(crafted.get("G", 0))
	var blue := int(crafted.get("B", 0))
	if red + green + blue <= 0:
		return {}
	var total := red + green + blue
	return {
		"price": 4 * total,
		"HP": 5 + 2 * total,
		"damage": red + 1,
		"range": 95 + 25 * green,
		"bulletsCount": blue,
		"delay": _crafted_delay(crafted),
		"control": 0,
		"fuel": 0,
		"capacity": 0,
		"engineersUsed": total,
	}


func _crafted_delay(crafted: Dictionary) -> int:
	# `Module.updateView` initialise `delay` à 90 avant le switch et le cas 50
	# ne le remplace pas. Une sauvegarde AS3 ne conserve pas cette valeur :
	# elle est donc reconstruite, comme les autres champs dérivés.
	var delay := int(crafted.get("delay", CRAFTED_DELAY))
	return delay if delay > 0 else CRAFTED_DELAY


func level_data(type_id: int, level: int) -> Dictionary:
	var data := get_type(type_id)
	return _dict(_dict(data.get("levels", {})).get(str(level), {}))


func is_premium(type_id: int) -> bool:
	return bool(get_type(type_id).get("premium", false))


func is_crafted(type_id: int) -> bool:
	return bool(get_type(type_id).get("crafted", false))


func visual_for(type_id: int) -> Dictionary:
	return _dict(get_type(type_id).get("visual", {})).duplicate(true)


func starting_types() -> Array:
	var result: Array = []
	for type_id in type_order:
		if bool(get_type(type_id).get("startingUnlock", false)):
			result.append(type_id)
	return result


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
