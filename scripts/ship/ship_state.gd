class_name ShipState
extends RefCounted
## État sérialisable du vaisseau et de son stock.
##
## Règles reprises de Hangar.shipIsWrong() : le vaisseau doit conserver au moins
## une cabine, du carburant et de la capacité. La connexité est calculée pour
## l'affichage, mais n'est PAS une condition de validation dans le code AS3.

const SCHEMA := "gs3.ship/1"
const PORT_POSITION := {"x": 478, "y": 160}
const PORT_ORDER := [
	[44, 42, 40, 38, 37, 39, 41, 43, 45],
	[35, 28, 26, 24, 22, 23, 25, 27, 36],
	[33, 20, 14, 8, 3, 9, 15, 21, 34],
	[31, 18, 12, 6, 2, 7, 13, 19, 32],
	[29, 16, 10, 4, 1, 5, 11, 17, 30],
]

var catalog: ModuleCatalog
var grid := ShipGrid.new()
var modules: Dictionary = {}
var port_size := 13
var crystals := 0
var next_id := 1
var error := ""


func _init(catalog_ref: ModuleCatalog = null) -> void:
	catalog = catalog_ref if catalog_ref != null else ModuleCatalog.new()


static func create_default(catalog_ref: ModuleCatalog = null) -> ShipState:
	## État de départ `Hangar.initModules()` : deux modules au stock, puis une
	## cabine, un grappin et un réservoir empilés au centre du port.
	var state := ShipState.new(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.add_module(10, 1, "store")
	state.add_module(25, 1, "store")
	state.add_module(0, 1, "ship", Vector2i(4, 2))
	state.add_module(25, 1, "ship", Vector2i(4, 3))
	state.add_module(5, 1, "ship", Vector2i(4, 4))
	return state


static func create_demo(catalog_ref: ModuleCatalog = null) -> ShipState:
	## Configuration de démonstration, explicitement hors sauvegarde de jeu.
	var state := create_default(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.add_module(15, 1, "ship", Vector2i(3, 2))
	state.add_module(20, 1, "ship", Vector2i(5, 2))
	state.add_module(30, 1, "ship", Vector2i(2, 3))
	state.add_module(35, 1, "ship", Vector2i(3, 3))
	state.add_module(36, 1, "ship", Vector2i(5, 3))
	state.add_module(40, 1, "ship", Vector2i(6, 3))
	state.add_module(10, 1, "ship", Vector2i(2, 4))
	state.add_module(55, 1, "store")
	state.add_module(56, 1, "store")
	return state


static func create_catalog_demo(catalog_ref: ModuleCatalog = null) -> ShipState:
	## Les 17 types sur un port entièrement débloqué. Sert aux tests et à la
	## planche de comparaison, jamais de configuration initiale.
	var state := ShipState.new(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.port_size = 45
	var cells := [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
		Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0),
		Vector2i(8, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1),
		Vector2i(7, 1),
	]
	var crafted := {"R": 2, "G": 3, "B": 4}
	for index in range(state.catalog.type_order.size()):
		var type_id := int(state.catalog.type_order[index])
		var module = state.add_module(type_id, 1, "ship", cells[index], 0, crafted)
		if module == null:
			state.error = "démonstration : type %d non instanciable" % type_id
			return state
	if not state.is_valid():
		state.error = "démonstration invalide : " + str(state.validate_ship())
	return state


func add_module(type_id: int, level: int, location: String = "store",
		cell: Vector2i = Vector2i(-1, -1), rotation: int = 0,
		crafted: Dictionary = {}) -> ShipModule:
	## Ajout bas niveau, utilisé pour le chargement et les fixtures de test.
	## L'interface passe ensuite par place_from_store()/move_module().
	var module := catalog.make_module(type_id, level, location, cell, rotation, crafted)
	if module == null:
		return null
	module.id = "m%d" % next_id
	next_id += 1
	if location == "ship":
		module.footprint = Vector2i.ONE
		var placed := grid.place(module.id, cell, module.footprint, rotation,
			module.allowed_rotations)
		if not bool(placed.get("ok", false)):
			error = str(placed.get("reason", "placement impossible"))
			return null
		module.rotation = int(placed.get("rotation", rotation))
	modules[module.id] = module
	error = ""
	return module


func get_module(id: String) -> ShipModule:
	return modules.get(id, null) as ShipModule


func get_store_modules() -> Array:
	var result: Array = []
	for module in modules.values():
		if module.location == "store":
			result.append(module)
	result.sort_custom(func(a: ShipModule, b: ShipModule) -> bool: return _id_number(a.id) < _id_number(b.id))
	return result


func get_ship_modules() -> Array:
	var result: Array = []
	for module in modules.values():
		if module.location == "ship":
			result.append(module)
	result.sort_custom(func(a: ShipModule, b: ShipModule) -> bool:
		if a.cell.y == b.cell.y:
			return a.cell.x < b.cell.x
		return a.cell.y < b.cell.y)
	return result


func find_ship_module_at(cell: Vector2i) -> ShipModule:
	var id := grid.module_at(cell)
	return get_module(id) if not id.is_empty() else null


func cell_is_unlocked(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= ShipGrid.WIDTH or cell.y >= ShipGrid.HEIGHT:
		return false
	return PORT_ORDER[cell.y][cell.x] <= port_size


func unlock_index(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= ShipGrid.WIDTH or cell.y >= ShipGrid.HEIGHT:
		return -1
	return PORT_ORDER[cell.y][cell.x]


func place_from_store(id: String, cell: Vector2i, rotation: int = 0) -> Dictionary:
	var module := get_module(id)
	if module == null:
		return _failure("missing", "Module introuvable.")
	if module.location != "store":
		return _failure("not_in_store", "Ce module est déjà sur le vaisseau.")
	return _relocate(module, cell, rotation, true)


func move_module(id: String, cell: Vector2i, rotation: int = 0) -> Dictionary:
	var module := get_module(id)
	if module == null:
		return _failure("missing", "Module introuvable.")
	if module.location != "ship":
		return place_from_store(id, cell, rotation)
	if module.cell == cell and module.rotation == rotation:
		return {"ok": true, "cells": grid.cells_of(id), "message": ""}
	return _relocate(module, cell, rotation, false)


func remove_to_store(id: String) -> Dictionary:
	var module := get_module(id)
	if module == null:
		return _failure("missing", "Module introuvable.")
	if module.location != "ship":
		return _failure("not_on_ship", "Ce module est déjà au stock.")
	var old_cell := module.cell
	var old_rotation := module.rotation
	grid.remove(id)
	module.location = "store"
	module.cell = Vector2i(-1, -1)
	module.rotation = 0
	var valid := validate_ship()
	if not bool(valid.get("ok", false)):
		module.location = "ship"
		module.cell = old_cell
		module.rotation = old_rotation
		grid.place(id, old_cell, module.footprint, old_rotation, module.allowed_rotations)
		return _failure(str(valid.get("code", "invalid")), str(valid.get("reason", "Vaisseau invalide.")))
	return {"ok": true, "cells": [], "message": "Module déplacé vers le stock."}


func _relocate(module: ShipModule, cell: Vector2i, rotation: int, from_store: bool) -> Dictionary:
	var old_location := module.location
	var old_cell := module.cell
	var old_rotation := module.rotation
	var check := grid.can_place(cell, module.footprint, rotation, module.id,
		module.allowed_rotations)
	if not bool(check.get("ok", false)):
		return _failure(str(check.get("code", "invalid")), str(check.get("reason", "Placement impossible.")))
	for value in check.get("cells", []):
		if not cell_is_unlocked(value):
			return _failure("locked", "Cette case n'est pas encore débloquée (port %d)." % port_size)
	var placed := grid.place(module.id, cell, module.footprint, rotation,
		module.allowed_rotations)
	if not bool(placed.get("ok", false)):
		return _failure(str(placed.get("code", "invalid")), str(placed.get("reason", "Placement impossible.")))
	module.location = "ship"
	module.cell = cell
	module.rotation = rotation
	var valid := validate_ship()
	if not bool(valid.get("ok", false)):
		if old_location == "ship":
			grid.place(module.id, old_cell, module.footprint, old_rotation, module.allowed_rotations)
		else:
			grid.remove(module.id)
		module.location = old_location
		module.cell = old_cell
		module.rotation = old_rotation
		var detail := str(valid.get("reason", "Vaisseau invalide."))
		return _failure(str(valid.get("code", "invalid")), detail)
	return {
		"ok": true,
		"cells": placed.get("cells", []),
		"message": "Module installé." if from_store else "Module déplacé.",
	}


func validate_ship() -> Dictionary:
	var totals_data := totals()
	if int(totals_data.get("cabins", 0)) <= 0:
		return {"ok": false, "code": "no_cabin", "reason": "Le vaisseau doit garder une cabine."}
	if int(totals_data.get("fuel", 0)) <= 0:
		return {"ok": false, "code": "no_fuel", "reason": "Le vaisseau doit garder du carburant."}
	if int(totals_data.get("capacity", 0)) <= 0:
		return {"ok": false, "code": "no_capacity", "reason": "Le vaisseau doit garder de la capacité."}
	return {"ok": true, "code": "", "reason": ""}


func is_valid() -> bool:
	return bool(validate_ship().get("ok", false))


func totals() -> Dictionary:
	var result := {
		"modules": 0,
		"cabins": 0,
		"fuel": 0,
		"capacity": 0,
		"control": 0,
		"fireRateBonus": 0,
		"shieldBonus": 0,
		"speedMultiplier": 1.0,
	}
	for module in get_ship_modules():
		result["modules"] = int(result["modules"]) + 1
		var control := int(module.stat("control", 0))
		var fuel := int(module.stat("fuel", 0))
		var capacity := int(module.stat("capacity", 0))
		result["control"] = int(result["control"]) + control
		result["cabins"] = int(result["cabins"]) + control
		result["fuel"] = int(result["fuel"]) + fuel
		result["capacity"] = int(result["capacity"]) + capacity
		if module.type_id == 1:
			result["fireRateBonus"] = int(result["fireRateBonus"]) + 1
		elif module.type_id == 2:
			result["shieldBonus"] = int(result["shieldBonus"]) + 1
		elif module.type_id == 3:
			result["speedMultiplier"] = float(result["speedMultiplier"]) * 1.3
	return result


func is_ship_connected() -> bool:
	## Diagnostic visuel uniquement : Hangar.shipIsWrong() ne l'utilise pas.
	var ship_modules := get_ship_modules()
	if ship_modules.size() <= 1:
		return true
	var occupied := grid.occupied_cells()
	var start: Vector2i = ship_modules[0].cell
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for value in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var delta: Vector2i = value
			var neighbor := current + delta
			if occupied.has(neighbor) and not seen.has(neighbor):
				seen[neighbor] = true
				queue.append(neighbor)
	return seen.size() >= ship_modules.size()


func get_configuration() -> Dictionary:
	var entries: Array = []
	for module in get_ship_modules():
		entries.append({
			"id": module.id,
			"type": module.type_id,
			"level": module.level,
			"cell": [module.cell.x, module.cell.y],
			"rotation": module.rotation,
			"stats": module.stats.duplicate(true),
		})
	return {"grid": [ShipGrid.WIDTH, ShipGrid.HEIGHT], "portSize": port_size,
		"totals": totals(), "modules": entries}


func to_dict() -> Dictionary:
	var entries: Array = []
	for module in modules.values():
		entries.append(module.to_dict())
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _id_number(str(a["id"])) < _id_number(str(b["id"])))
	return {
		"schema": SCHEMA,
		"portSize": port_size,
		"crystals": crystals,
		"nextId": next_id,
		"modules": entries,
	}


func to_json(indent: String = "  ") -> String:
	return JSON.stringify(to_dict(), indent, false)


func from_dict(data: Dictionary) -> bool:
	if str(data.get("schema", SCHEMA)) != SCHEMA:
		error = "schéma de sauvegarde inconnu"
		return false
	clear()
	port_size = clampi(int(data.get("portSize", 13)), 1, 45)
	crystals = int(data.get("crystals", 0))
	var entries: Array = data.get("modules", [])
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			error = "entrée de module invalide"
			return false
		var entry: Dictionary = value
		var type_id := int(entry.get("type", -1))
		var level := int(entry.get("level", 1))
		var crafted: Dictionary = entry.get("crafted", {})
		var module := catalog.make_module(type_id, level, str(entry.get("location", "store")),
			Vector2i(-1, -1), int(entry.get("rotation", 0)), crafted)
		if module == null:
			error = "module impossible à reconstruire : type %d niveau %d" % [type_id, level]
			return false
		module.id = str(entry.get("id", "m%d" % next_id))
		var cell_array: Array = entry.get("cell", [-1, -1])
		module.cell = Vector2i(int(cell_array[0]), int(cell_array[1]))
		module.location = str(entry.get("location", "store"))
		module.rotation = int(entry.get("rotation", 0))
		if module.location == "ship":
			var placed := grid.place(module.id, module.cell, module.footprint,
				module.rotation, module.allowed_rotations)
			if not bool(placed.get("ok", false)):
				error = "sauvegarde incohérente : " + str(placed.get("reason", "collision"))
				return false
		modules[module.id] = module
		next_id = maxi(next_id, _id_number(module.id) + 1)
	next_id = maxi(next_id, int(data.get("nextId", 1)))
	if not is_valid():
		var valid := validate_ship()
		error = str(valid.get("reason", "vaisseau invalide"))
		return false
	return true


func load_from_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		error = "sauvegarde absente"
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		error = "sauvegarde illisible"
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		error = "sauvegarde JSON invalide"
		return false
	return from_dict(parsed)


func save_to_file(path: String) -> bool:
	var absolute := App.absolute_path(path)
	var directory := absolute.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		error = "écriture impossible : %s" % path
		return false
	file.store_string(to_json() + "\n")
	file.close()
	return true


func export_as3_ship() -> String:
	var entries: Array = []
	for module in get_ship_modules():
		var text := "%d,%d" % [module.type_id, module.level]
		if module.type_id == 50:
			text += ",%d,%d,%d,%d,%d" % [
				int(module.stat("damage", 0)), int(module.stat("range", 0)),
				int(module.stat("bulletsCount", 0)), int(module.stat("HP", 0)),
				module.price,
			]
		text += ",%d,%d" % [module.cell.x, module.cell.y]
		entries.append({"text": text, "cell": module.cell})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: Vector2i = a["cell"]
		var cb: Vector2i = b["cell"]
		if ca.y == cb.y:
			return ca.x < cb.x
		return ca.y < cb.y)
	var result: Array = []
	for entry in entries:
		result.append(str(entry["text"]))
	return "#".join(result)


func import_as3_ship(text: String) -> bool:
	clear()
	if text.strip_edges().is_empty():
		error = "sauvegarde AS3 vide"
		return false
	for raw in text.split("#"):
		if raw.strip_edges().is_empty():
			continue
		var parts := raw.split(",")
		if parts.size() < 4:
			error = "entrée AS3 incomplète : %s" % raw
			return false
		var type_id := int(parts[0])
		var level := int(parts[1])
		var crafted: Dictionary = {}
		var cell_offset := 2
		if type_id == 50:
			if parts.size() < 9:
				error = "module fabriqué AS3 incomplet"
				return false
			crafted = {
				"damage": int(parts[2]), "range": int(parts[3]),
				"bulletsCount": int(parts[4]), "HP": int(parts[5]),
				"price": int(parts[6]),
			}
			cell_offset = 7
		var cell := Vector2i(int(parts[cell_offset]), int(parts[cell_offset + 1]))
		var module := add_module(type_id, level, "ship", cell, 0, crafted)
		if module == null:
			error = "import AS3 impossible pour %s" % raw
			return false
	if not is_valid():
		var valid := validate_ship()
		error = str(valid.get("reason", "vaisseau AS3 invalide"))
		return false
	return true


func clear() -> void:
	grid.clear()
	modules.clear()
	port_size = 13
	crystals = 0
	next_id = 1
	error = ""


func _id_number(id: String) -> int:
	if id.begins_with("m"):
		return int(id.substr(1))
	return 0


func _failure(code: String, reason: String) -> Dictionary:
	return {"ok": false, "code": code, "reason": reason}
