class_name ShipTests
extends RefCounted
## Tests déterministes du noyau vaisseau, indépendants de l'interface.
##
## Tous les modules du jeu original sont des acceptors 1 x 1 ; les scénarios
## multi-cases utilisent des identifiants de fixture locaux à la grille.

var checks: Array = []
var failures: Array = []
var catalog: ModuleCatalog
var _case := ""


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
		return _report()
	_test_catalog()
	_test_simple_placement()
	_test_multi_cell_geometry()
	_test_move_and_collisions()
	_test_module_swap()
	_test_remove_and_mandatory_modules()
	_test_limits_and_edges()
	_test_all_twenty_types()
	_test_serialization_and_as3()
	_test_level_resource_isolation()
	_test_orientation_rules()
	_test_reproducibility()
	_test_touch_preferences()
	return _report()


func _start(case_name: String) -> void:
	_case = case_name


func _check(label: String, condition: bool, detail: String = "") -> void:
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		failures.append(entry)


func _test_catalog() -> void:
	_start("catalogue 20 types")
	_check("catalogue chargé", catalog.loaded, catalog.error)
	_check("20 types", catalog.type_order.size() == 20, str(catalog.type_order))
	_check("ordre original + nouvelles armes", catalog.type_order == [0, 1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 36, 40, 50, 55, 56, 57, 60, 61, 62],
		str(catalog.type_order))
	var crafted := {"R": 2, "G": 3, "B": 4}
	for type_id in catalog.type_order:
		var module := catalog.make_module(int(type_id), 1, "store", Vector2i(-1, -1), 0, crafted)
		_check("type %d instanciable" % type_id, module != null)
		if module != null:
			_check("type %d empreinte 1x1" % type_id, module.footprint == Vector2i.ONE,
				str(module.footprint))
			_check("type %d orientation 0" % type_id, module.allowed_rotations == [0],
				str(module.allowed_rotations))
	_check("niveau 1 RIFFLE exact", _stats_int(10, 1, "HP") == 12)
	_check("niveau 1 FUEL exact", _stats_int(5, 1, "fuel") == 5)
	_check("niveau 1 SHIELD exact", _stats_int(20, 1, "range") == 40)
	_check("niveau 1 SHIELD2 exact", _stats_int(40, 1, "HP") == 600)
	_check("niveau 1 GRABBER exact", _stats_int(25, 1, "capacity") == 6)
	_check("niveau 1 PLASMA exact", _stats_int(36, 1, "damage") == 10)
	_check("NUKE niveau 1", _stats_int(55, 1, "price") == 100 and _stats_int(55, 1, "HP") == 20)
	_check("HEAL niveau 1", _stats_int(56, 1, "price") == 75 and _stats_int(56, 1, "HP") == 15)
	_check("CALL niveau 1", _stats_int(57, 1, "price") == 100 and _stats_int(57, 1, "HP") == 10)
	_check("CRAFTED calculé", _stats_int(50, 1, "price") == 36 and _stats_int(50, 1, "damage") == 3,
		str(catalog.stats_for(50, 1, crafted)))
	_check("CRAFTED recharge 90 frames", _stats_int(50, 1, "delay") == 90,
		str(catalog.stats_for(50, 1, crafted)))
	_check("RAILGUN niveau 1", _stats_int(60, 1, "price") == 18
		and _stats_int(60, 1, "HP") == 14 and _stats_int(60, 1, "damage") == 8
		and _stats_int(60, 1, "range") == 260)
	_check("SCATTER niveau 1", _stats_int(61, 1, "price") == 16
		and _stats_int(61, 1, "pellets") == 3 and _stats_int(61, 1, "damage") == 3)
	_check("TESLA niveau 1", _stats_int(62, 1, "price") == 20
		and _stats_int(62, 1, "chain") == 2 and _stats_int(62, 1, "damage") == 4)
	_check("plafonds 20 des modules standards", catalog.max_level_for(5) == 20
		and catalog.max_level_for(20) == 20 and catalog.max_level_for(25) == 20
		and catalog.max_level_for(40) == 20 and catalog.max_level_for(60) == 20
		and catalog.max_level_for(61) == 20 and catalog.max_level_for(62) == 20)
	_check("plafonds propres 50/55/56/57", catalog.max_level_for(50) == 38
		and catalog.max_level_for(55) == 3 and catalog.max_level_for(56) == 1
		and catalog.max_level_for(57) == 3)


func _test_simple_placement() -> void:
	_start("placement simple")
	var state := ShipState.create_default(catalog)
	_check("état de départ valide", state.is_valid(), str(state.validate_ship()))
	var rifle := _first_store_of_type(state, 10)
	_check("RIFFLE dans le stock", rifle != null)
	if rifle == null:
		return
	var before := state.get_ship_modules().size()
	var result := state.place_from_store(rifle.id, Vector2i(3, 2))
	_check("placement accepté", bool(result.get("ok", false)), str(result))
	_check("module sur le vaisseau", rifle.location == "ship")
	_check("cellule enregistrée", rifle.cell == Vector2i(3, 2), str(rifle.cell))
	_check("compteur +1", state.get_ship_modules().size() == before + 1)
	_check("occupation", state.grid.module_at(Vector2i(3, 2)) == rifle.id)
	_check("totaux capacité", int(state.totals()["capacity"]) == 6)


func _test_multi_cell_geometry() -> void:
	_start("multi-cases et orientations")
	var grid := ShipGrid.new()
	var allowed := [0, 90]
	var placed := grid.place("bulk", Vector2i(0, 0), Vector2i(2, 1), 0, allowed)
	_check("2x1 posé", bool(placed.get("ok", false)), str(placed))
	_check("deux cases occupées", grid.cells_of("bulk").size() == 2, str(grid.cells_of("bulk")))
	_check("occupation case 1", grid.module_at(Vector2i(1, 0)) == "bulk")
	var collision := grid.place("other", Vector2i(1, 0), Vector2i.ONE, 0, [0])
	_check("collision détectée", str(collision.get("code", "")) == "collision", str(collision))
	var turned := grid.place("vertical", Vector2i(8, 0), Vector2i(2, 1), 90, allowed)
	_check("rotation 90 change l'empreinte", bool(turned.get("ok", false)), str(turned))
	_check("empreinte résolue 1x2", grid.placement("vertical").get("resolvedFootprint") == Vector2i(1, 2),
		str(grid.placement("vertical")))
	var outside := grid.place("outside", Vector2i(8, 4), Vector2i(2, 1), 0, allowed)
	_check("hors grille refusé", str(outside.get("code", "")) == "bounds", str(outside))
	var bad_rotation := grid.place("bad", Vector2i(0, 3), Vector2i.ONE, 45, allowed)
	_check("rotation non orthogonale refusée", str(bad_rotation.get("code", "")) == "rotation",
		str(bad_rotation))
	var forbidden := grid.place("forbidden", Vector2i(0, 4), Vector2i.ONE, 180, [0])
	_check("orientation non autorisée refusée", str(forbidden.get("code", "")) == "orientation",
		str(forbidden))
	var cross := grid.place("cross", Vector2i(4, 2), Vector2i(1, 2), 0, allowed)
	_check("fixture 1x2 posée", bool(cross.get("ok", false)), str(cross))
	var swap_preview := grid.can_swap("bulk", "cross")
	_check("échange multi-cases accepté", bool(swap_preview.get("ok", false)),
		str(swap_preview))
	_check("empreintes croisées", swap_preview.get("firstCells") == [Vector2i(4, 2),
		Vector2i(5, 2)] and swap_preview.get("secondCells") == [Vector2i(0, 0),
		Vector2i(0, 1)], str(swap_preview))
	var swapped := grid.swap("bulk", "cross")
	_check("échange multi-cases appliqué", bool(swapped.get("ok", false)), str(swapped))
	_check("origines échangées", grid.placement("bulk").get("cell") == Vector2i(4, 2)
		and grid.placement("cross").get("cell") == Vector2i(0, 0),
		"%s / %s" % [grid.placement("bulk"), grid.placement("cross")])
	_check("cases des deux empreintes échangées",
		grid.cells_of("bulk") == [Vector2i(4, 2), Vector2i(5, 2)]
		and grid.cells_of("cross") == [Vector2i(0, 0), Vector2i(0, 1)],
		"%s / %s" % [grid.cells_of("bulk"), grid.cells_of("cross")])
	_check("anciennes cases libérées", grid.module_at(Vector2i(1, 0)) == ""
		and grid.module_at(Vector2i(4, 3)) == "")
	_check("nouvelles cases occupées", grid.module_at(Vector2i(5, 2)) == "bulk"
		and grid.module_at(Vector2i(0, 1)) == "cross")
	var bounds_grid := ShipGrid.new()
	bounds_grid.place("wide", Vector2i(0, 0), Vector2i(2, 1), 0, allowed)
	bounds_grid.place("edge", Vector2i(8, 0), Vector2i.ONE, 0, [0])
	var bounds_swap := bounds_grid.can_swap("wide", "edge")
	_check("échange hors grille refusé", str(bounds_swap.get("code", "")) == "bounds",
		str(bounds_swap))
	_check("grille inchangée après refus hors grille",
		bounds_grid.placement("wide").get("cell") == Vector2i(0, 0)
		and bounds_grid.placement("edge").get("cell") == Vector2i(8, 0))
	var collision_grid := ShipGrid.new()
	collision_grid.place("wide", Vector2i(0, 0), Vector2i(2, 1), 0, allowed)
	collision_grid.place("target", Vector2i(5, 0), Vector2i.ONE, 0, [0])
	collision_grid.place("blocker", Vector2i(6, 0), Vector2i.ONE, 0, [0])
	var blocked_swap := collision_grid.can_swap("wide", "target")
	_check("échange avec une tierce collision refusé",
		str(blocked_swap.get("code", "")) == "collision", str(blocked_swap))
	_check("grille inchangée après collision",
		collision_grid.placement("wide").get("cell") == Vector2i(0, 0)
		and collision_grid.placement("target").get("cell") == Vector2i(5, 0))


func _test_move_and_collisions() -> void:
	_start("déplacement et collisions")
	var state := ShipState.create_default(catalog)
	var rifle := _first_store_of_type(state, 10)
	var placed := state.place_from_store(rifle.id, Vector2i(3, 4))
	_check("installation", bool(placed.get("ok", false)), str(placed))
	var collision := state.move_module(rifle.id, Vector2i(4, 2))
	_check("collision avec cabine refusée", str(collision.get("code", "")) == "collision", str(collision))
	_check("position conservée après refus", rifle.cell == Vector2i(3, 4), str(rifle.cell))
	var moved := state.move_module(rifle.id, Vector2i(2, 4))
	_check("déplacement accepté", bool(moved.get("ok", false)), str(moved))
	_check("nouvelle cellule", rifle.cell == Vector2i(2, 4), str(rifle.cell))
	_check("ancienne cellule libre", state.grid.module_at(Vector2i(3, 4)) == "")
	_check("nouvelle occupation", state.grid.module_at(Vector2i(2, 4)) == rifle.id)
	var out := state.move_module(rifle.id, Vector2i(-1, 2))
	_check("déplacement hors grille refusé", str(out.get("code", "")) == "bounds", str(out))
	_check("position conservée après hors grille", rifle.cell == Vector2i(2, 4), str(rifle.cell))


func _test_module_swap() -> void:
	_start("échange de modules")
	var state := ShipState.create_default(catalog)
	var rifle := _first_store_of_type(state, 10)
	var store_grabber := _first_store_of_type(state, 25)
	var ship_grabber := _first_ship_of_type(state, 25)
	var cabin := _first_ship_of_type(state, 0)
	var fuel := _first_ship_of_type(state, 5)
	_check("modules du scénario présents", rifle != null and store_grabber != null
		and ship_grabber != null and cabin != null and fuel != null)
	if rifle == null or store_grabber == null or ship_grabber == null \
			or cabin == null or fuel == null:
		return
	var capacity_preview := state.can_swap_modules(rifle.id, ship_grabber.id)
	_check("échange qui retirerait la capacité refusé",
		str(capacity_preview.get("code", "")) == "no_capacity", str(capacity_preview))
	var capacity_swap := state.swap_modules(rifle.id, ship_grabber.id)
	_check("refus capacité sans mutation", not bool(capacity_swap.get("ok", false))
		and rifle.location == "store" and ship_grabber.location == "ship"
		and ship_grabber.cell == Vector2i(4, 3)
		and state.grid.module_at(Vector2i(4, 3)) == ship_grabber.id, str(capacity_swap))
	var fuel_preview := state.can_swap_modules(rifle.id, fuel.id)
	_check("échange qui retirerait le carburant refusé",
		str(fuel_preview.get("code", "")) == "no_fuel", str(fuel_preview))
	var fuel_swap := state.swap_modules(rifle.id, fuel.id)
	_check("refus carburant sans mutation", not bool(fuel_swap.get("ok", false))
		and rifle.location == "store" and fuel.location == "ship"
		and fuel.cell == Vector2i(4, 4)
		and state.grid.module_at(Vector2i(4, 4)) == fuel.id, str(fuel_swap))
	state.place_from_store(rifle.id, Vector2i(3, 4))
	var rifle_cell := rifle.cell
	var grabber_cell := ship_grabber.cell
	var preview_ship := state.can_swap_modules(rifle.id, ship_grabber.id)
	_check("aperçu échange entre deux modules placés", bool(preview_ship.get("ok", false))
		and preview_ship.get("cells", []).size() == 2, str(preview_ship))
	var ship_swap := state.swap_modules(rifle.id, ship_grabber.id)
	_check("échange entre deux modules placés", bool(ship_swap.get("ok", false))
		and ship_swap.get("cells", []).size() == 2, str(ship_swap))
	_check("rifle sur la case du grabber", rifle.cell == grabber_cell, str(rifle.cell))
	_check("grabber sur la case du rifle", ship_grabber.cell == rifle_cell,
		str(ship_grabber.cell))
	_check("les deux restent sur le vaisseau", rifle.location == "ship"
		and ship_grabber.location == "ship")
	_check("compteur inchangé après échange", state.get_ship_modules().size() == 4,
		str(state.get_ship_modules().size()))
	_check("occupation échangée", state.grid.module_at(rifle_cell) == ship_grabber.id
		and state.grid.module_at(grabber_cell) == rifle.id)
	_check("vaisseau valide après échange", state.is_valid())
	_check("totaux conservés après échange placé",
		_vitals(state) == {"cabins": 1, "fuel": 5, "capacity": 6}, str(_vitals(state)))
	var preview_store := state.can_swap_modules(store_grabber.id, rifle.id)
	_check("aperçu stock vers module installé", bool(preview_store.get("ok", false)),
		str(preview_store))
	var store_swap := state.swap_modules(store_grabber.id, rifle.id)
	_check("échange stock vers module installé", bool(store_swap.get("ok", false))
		and store_swap.get("cells", []).size() == 1, str(store_swap))
	_check("grabber du stock installé", store_grabber.location == "ship"
		and store_grabber.cell == grabber_cell, str(store_grabber.cell))
	_check("rifle renvoyé au stock", rifle.location == "store"
		and rifle.cell == Vector2i(-1, -1), str(rifle.cell))
	_check("occupation après échange stock", state.grid.module_at(grabber_cell) == store_grabber.id
		and state.grid.module_at(rifle_cell) == ship_grabber.id)
	_check("compteur inchangé après échange stock", state.get_ship_modules().size() == 4,
		str(state.get_ship_modules().size()))
	_check("vaisseau valide après échange stock", state.is_valid())
	_check("capacité ajoutée après échange stock",
		_vitals(state) == {"cabins": 1, "fuel": 5, "capacity": 12}, str(_vitals(state)))
	var preview_cabin := state.can_swap_modules(rifle.id, cabin.id)
	_check("échange qui retirerait la cabine refusé", not bool(preview_cabin.get("ok", false))
		and str(preview_cabin.get("code", "")) == "no_cabin", str(preview_cabin))
	var cabin_swap := state.swap_modules(rifle.id, cabin.id)
	_check("échange cabine refusé sans mutation", not bool(cabin_swap.get("ok", false))
		and cabin.location == "ship" and cabin.cell == Vector2i(4, 2)
		and rifle.location == "store" and state.grid.module_at(Vector2i(4, 2)) == cabin.id,
		str(cabin_swap))
	var cabin_fuel := state.swap_modules(cabin.id, fuel.id)
	_check("échange entre cabine et carburant accepté", bool(cabin_fuel.get("ok", false)),
		str(cabin_fuel))
	_check("cabine et carburant ont échangé leurs cases", cabin.cell == Vector2i(4, 4)
		and fuel.cell == Vector2i(4, 2), "%s / %s" % [cabin.cell, fuel.cell])
	_check("vaisseau valide après échange cabine", state.is_valid())
	_check("totaux conservés après échange cabine",
		_vitals(state) == {"cabins": 1, "fuel": 5, "capacity": 12}, str(_vitals(state)))


func _test_remove_and_mandatory_modules() -> void:
	_start("retrait et modules obligatoires")
	var state := ShipState.create_default(catalog)
	var rifle := _first_store_of_type(state, 10)
	state.place_from_store(rifle.id, Vector2i(3, 4))
	var removed := state.remove_to_store(rifle.id)
	_check("retrait accepté", bool(removed.get("ok", false)), str(removed))
	_check("module dans le stock", rifle.location == "store")
	_check("case libérée", state.grid.module_at(Vector2i(3, 4)) == "")
	var cabin := _first_ship_of_type(state, 0)
	_check("cabine présente", cabin != null)
	if cabin != null:
		var refused := state.remove_to_store(cabin.id)
		_check("retrait dernière cabine refusé", str(refused.get("code", "")) == "no_cabin",
			str(refused))
		_check("cabine toujours sur le vaisseau", cabin.location == "ship")
	var fuel := _first_ship_of_type(state, 5)
	if fuel != null:
		var fuel_refused := state.remove_to_store(fuel.id)
		_check("retrait dernier carburant refusé", str(fuel_refused.get("code", "")) == "no_fuel",
			str(fuel_refused))


func _test_limits_and_edges() -> void:
	_start("limites 9x5")
	var state := ShipState.create_default(catalog)
	var rifle := _first_store_of_type(state, 10)
	var locked := state.place_from_store(rifle.id, Vector2i(0, 0))
	_check("case verrouillée refusée", str(locked.get("code", "")) == "locked", str(locked))
	var outside := state.place_from_store(rifle.id, Vector2i(9, 0))
	_check("colonne 9 hors grille", str(outside.get("code", "")) == "bounds", str(outside))
	_check("port 13 = 13 cases", _unlocked_count(state) == 13, str(_unlocked_count(state)))
	state.port_size = 45
	_check("port 45 = 45 cases", _unlocked_count(state) == 45, str(_unlocked_count(state)))
	var full := ShipState.new(catalog)
	full.port_size = 45
	var types := [0, 1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 36, 40, 50, 55, 56, 57, 60, 61, 62]
	var index := 0
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var type_id := int(types[index % types.size()])
			var crafted := {"R": 1, "G": 1, "B": 1}
			var module := full.add_module(type_id, 1, "ship", Vector2i(column, row), 0, crafted)
			if module == null:
				break
			index += 1
	_check("45 modules placés", full.get_ship_modules().size() == 45,
		str(full.get_ship_modules().size()))
	_check("grille pleine", full.grid.is_full())
	var extra := full.add_module(10, 1, "store")
	var extra_result := full.place_from_store(extra.id, Vector2i(0, 0))
	_check("46e module refusé", str(extra_result.get("code", "")) == "collision", str(extra_result))
	_check("cellule coin haut-gauche", full.cell_is_unlocked(Vector2i(0, 0)))
	_check("cellule coin bas-droit", full.cell_is_unlocked(Vector2i(8, 4)))
	_check("cellule hors grille", not full.cell_is_unlocked(Vector2i(9, 4)))


func _test_all_twenty_types() -> void:
	_start("20 types")
	var state := ShipState.create_catalog_demo(catalog)
	_check("état catalogue valide", state.is_valid(), str(state.error))
	_check("20 modules sur le vaisseau", state.get_ship_modules().size() == 20,
		str(state.get_ship_modules().size()))
	var found: Dictionary = {}
	for module in state.get_ship_modules():
		found[module.type_id] = true
	for type_id in catalog.type_order:
		_check("type %d présent" % type_id, found.has(type_id))
	_check("port 45", state.port_size == 45)
	_check("configuration 20 entrées", state.get_configuration()["modules"].size() == 20)
	_check("types uniques", found.size() == 20, str(found.size()))


func _test_serialization_and_as3() -> void:
	_start("sauvegarde et rechargement")
	var state := ShipState.create_default(catalog)
	var rifle := _first_store_of_type(state, 10)
	state.place_from_store(rifle.id, Vector2i(3, 4))
	var json := state.to_json()
	var restored := ShipState.new(catalog)
	var loaded := restored.from_dict(JSON.parse_string(json))
	_check("JSON relu", loaded, restored.error)
	_check("JSON identique", json == restored.to_json(), "sérialisation non stable")
	_check("mêmes modules", restored.get_ship_modules().size() == state.get_ship_modules().size())
	_check("même cellule", restored.get_module(rifle.id).cell == Vector2i(3, 4))
	var path := "user://ship_test.json"
	_check("écriture fichier", state.save_to_file(path), state.error)
	var from_file := ShipState.new(catalog)
	_check("lecture fichier", from_file.load_from_file(path), from_file.error)
	_check("mêmes types après fichier", _type_multiset(from_file) == _type_multiset(state))
	_check("fichier nettoyé", DirAccess.remove_absolute(App.absolute_path(path)) == OK or
		not FileAccess.file_exists(path))
	var as3 := state.export_as3_ship()
	_check("format AS3 non vide", not as3.is_empty(), as3)
	var imported := ShipState.new(catalog)
	_check("import AS3", imported.import_as3_ship(as3), imported.error)
	_check("mêmes cellules AS3", _cells(imported) == _cells(state), as3)
	var crafted_state := ShipState.new(catalog)
	crafted_state.port_size = 45
	var crafted := crafted_state.add_module(50, 1, "ship", Vector2i(2, 2), 0,
		{"damage": 3, "range": 170, "bulletsCount": 4, "HP": 23, "price": 36})
	crafted_state.add_module(0, 1, "ship", Vector2i(3, 2))
	crafted_state.add_module(5, 1, "ship", Vector2i(4, 2))
	crafted_state.add_module(25, 1, "ship", Vector2i(5, 2))
	var crafted_as3 := crafted_state.export_as3_ship()
	var crafted_import := ShipState.new(catalog)
	_check("import AS3 fabriqué", crafted_import.import_as3_ship(crafted_as3), crafted_import.error)
	_check("stats fabriquées conservées", crafted_import.get_module("m1").stat("range") == 170,
		crafted_as3)
	_check("recharge reconstruite à l'import",
		crafted_import.get_module("m1").stat("delay") == 90, crafted_as3)


func _test_orientation_rules() -> void:
	_start("règles d'orientation")
	var grid := ShipGrid.new()
	var check := grid.can_place(Vector2i(0, 0), Vector2i.ONE, 90, "", [0])
	_check("module original non rotatif", str(check.get("code", "")) == "orientation", str(check))
	var test_check := grid.can_place(Vector2i(0, 0), Vector2i(2, 1), 90, "", [0, 90])
	_check("fixture 2x1 rotative", bool(test_check.get("ok", false)), str(test_check))
	_check("empreinte 2x1 devient 1x2",
		test_check.get("resolvedFootprint") == Vector2i(1, 2), str(test_check))
	_check("rotation 180 non autorisée pour la fixture",
		str(grid.can_place(Vector2i(0, 0), Vector2i(2, 1), 180, "", [0, 90]).get("code", "")) ==
		"orientation")


func _test_level_resource_isolation() -> void:
	## Le profil ne doit partager aucun tableau ni dictionnaire avec les
	## appelants : une mutation locale ne peut pas corrompre la sauvegarde.
	_start("isolation des ressources de niveau")
	var state := ShipState.create_default(catalog)
	var entries := [{"kind": "res_C", "x": 10.0, "y": 20.0}]
	state.store_level_resources(3, -1, entries)
	(entries[0] as Dictionary)["x"] = 99.0
	var stored: Variant = state.saved_level_resources(3, -1)
	var write_ok := stored is Array
	if write_ok:
		write_ok = float((stored[0] as Dictionary)["x"]) == 10.0
	_check("écriture copiée", write_ok, str(stored))
	if stored is Array:
		(stored[0] as Dictionary)["y"] = 99.0
	var reread: Variant = state.saved_level_resources(3, -1)
	var read_ok := reread is Array
	if read_ok:
		read_ok = float((reread[0] as Dictionary)["y"]) == 20.0
	_check("lecture copiée", read_ok, str(reread))
	_check("absence de clé", not state.has_level_resources(3, 0) \
		and state.saved_level_resources(3, 0) == null)


func _test_reproducibility() -> void:
	_start("reproductibilité")
	var a := ShipState.create_default(catalog)
	var b := ShipState.create_default(catalog)
	var rifle_a := _first_store_of_type(a, 10)
	var rifle_b := _first_store_of_type(b, 10)
	var result_a := a.place_from_store(rifle_a.id, Vector2i(3, 4))
	var result_b := b.place_from_store(rifle_b.id, Vector2i(3, 4))
	_check("mêmes opérations", bool(result_a.get("ok", false)) == bool(result_b.get("ok", false)))
	_check("même JSON", a.to_json() == b.to_json())
	_check("même configuration", JSON.stringify(a.get_configuration()) ==
		JSON.stringify(b.get_configuration()))


func _test_touch_preferences() -> void:
	_start("préférences tactiles et accessibilité")
	var state := ShipState.create_default(catalog)
	_check("défauts tactiles : libre, droitier, graphismes élevés 60 FPS, vibrations actives",
		state.touch_mode == "float" and not state.touch_left_handed
		and state.touch_anchor_slot == 0 and is_equal_approx(state.touch_scale, 1.0)
		and is_equal_approx(state.touch_opacity, 1.0)
		and is_equal_approx(state.touch_sensitivity, 1.0) and not state.reduced_effects
		and state.effects_quality == "high" and state.fps_cap == 60
		and state.touch_haptics_enabled)
	state.apply_touch_settings({"touchMode": "fixed", "leftHanded": true,
		"anchorSlot": 1, "scale": 1.2, "opacity": 0.6, "sensitivity": 1.3,
		"effectsQuality": "low", "fpsCap": 30, "haptics": false})
	var data: Dictionary = state.to_dict()
	var restored := ShipState.new(catalog)
	var restored_ok := restored.from_dict(data)
	_check("sauvegarde JSON : réglages tactiles relus à l'identique",
		restored_ok and restored.touch_settings() == state.touch_settings()
		and restored.reduced_effects and restored.effects_quality == "low"
		and restored.fps_cap == 30 and not restored.touch_haptics_enabled,
		str(restored.touch_settings()))
	var legacy: Dictionary = state.to_dict()
	legacy.erase("accessibility")
	var legacy_state := ShipState.new(catalog)
	var legacy_ok := legacy_state.from_dict(legacy)
	_check("ancienne sauvegarde sans réglages : défauts appliqués",
		legacy_ok and legacy_state.touch_settings() == ShipState.create_default(catalog).touch_settings())
	var invalid := ShipState.new(catalog)
	invalid.apply_touch_settings({"touchMode": "warp", "leftHanded": 1,
		"anchorSlot": 7, "scale": 0.1, "opacity": 9.0, "sensitivity": 0.0,
		"effectsQuality": "ultra", "fpsCap": 99})
	_check("valeurs hors bornes : assainies sans erreur",
		invalid.touch_mode == "float" and invalid.touch_left_handed
		and invalid.touch_anchor_slot == 1 and is_equal_approx(invalid.touch_scale, 0.75)
		and is_equal_approx(invalid.touch_opacity, 1.0)
		and invalid.effects_quality == "high" and invalid.fps_cap == 60
		and is_equal_approx(invalid.touch_sensitivity, 0.5))
	state.cycle_touch_setting("mode")
	var mode_dynamic := state.touch_mode == "dynamic"
	state.cycle_touch_setting("mode")
	var mode_float := state.touch_mode == "float"
	state.cycle_touch_setting("mode")
	state.cycle_touch_setting("handed")
	state.cycle_touch_setting("anchor")
	state.cycle_touch_setting("effects")
	state.cycle_touch_setting("fps")
	state.cycle_touch_setting("haptics")
	_check("cycle : trois modes, main, position, graphismes, FPS et vibrations",
		mode_dynamic and mode_float and state.touch_mode == "fixed"
		and not state.touch_left_handed and state.touch_anchor_slot == 0
		and state.effects_quality == "high" and state.fps_cap == 60
		and not state.reduced_effects and state.touch_haptics_enabled)
	state.apply_touch_settings({"scale": 1.0, "opacity": 1.0, "sensitivity": 1.0})
	state.cycle_touch_setting("scale")
	var scale_step := is_equal_approx(state.touch_scale, 1.2)
	state.cycle_touch_setting("scale")
	state.cycle_touch_setting("scale")
	var scale_wrap := is_equal_approx(state.touch_scale, 1.0)
	state.cycle_touch_setting("opacity")
	var opacity_step := is_equal_approx(state.touch_opacity, 0.4)
	state.cycle_touch_setting("sensitivity")
	var sens_step := is_equal_approx(state.touch_sensitivity, 1.15)
	_check("cycle : paliers taille, opacité et sensibilité",
		scale_step and scale_wrap and opacity_step and sens_step)
	var saved := state.touch_settings()
	var reset_ok := state.reset_after_win()
	_check("reset final : préférences tactiles conservées",
		reset_ok and state.touch_settings() == saved)
	# --- Version de schéma et migrations ------------------------------------
	state.apply_touch_settings({"touchMode": "dynamic", "haptics": false})
	var current: Dictionary = state.to_dict()
	_check("sauvegarde : version de schéma courante écrite",
		int(current.get("saveVersion", 0)) == ShipState.SAVE_VERSION
		and ShipState.SAVE_VERSION == 3)
	var v1: Dictionary = current.duplicate(true)
	v1["saveVersion"] = 1
	# Profil v1 : accessibilité sans champ haptics (absent à l'époque).
	v1["accessibility"] = {"touchMode": "fixed", "leftHanded": true,
		"anchorSlot": 1, "scale": 1.2, "opacity": 0.6, "sensitivity": 1.3,
		"reducedEffects": true}
	var migrated_v1 := ShipState.new(catalog)
	var v1_ok := migrated_v1.from_dict(v1)
	_check("migration v1 → v3 : réglages conservés, défauts ajoutés",
		v1_ok and migrated_v1.touch_mode == "fixed" and migrated_v1.touch_left_handed
		and is_equal_approx(migrated_v1.touch_scale, 1.2) and migrated_v1.reduced_effects
		and migrated_v1.effects_quality == "low" and migrated_v1.fps_cap == 60
		and migrated_v1.touch_haptics_enabled and migrated_v1.crystals == state.crystals)
	var v2: Dictionary = current.duplicate(true)
	v2["saveVersion"] = 2
	v2["accessibility"] = {"touchMode": "dynamic", "reducedEffects": true,
		"haptics": false}
	var migrated_v2 := ShipState.new(catalog)
	var v2_ok := migrated_v2.from_dict(v2)
	_check("migration v2 → v3 : graphismes faible et 60 FPS dérivés",
		v2_ok and migrated_v2.effects_quality == "low" and migrated_v2.fps_cap == 60
		and not migrated_v2.touch_haptics_enabled and migrated_v2.touch_mode == "dynamic")
	var future: Dictionary = current.duplicate(true)
	future["saveVersion"] = ShipState.SAVE_VERSION + 1
	var future_state := ShipState.new(catalog)
	_check("sauvegarde future : refusée proprement",
		not future_state.from_dict(future) and future_state.error.contains("trop récente"),
		future_state.error)
	var bad_version: Dictionary = current.duplicate(true)
	bad_version["saveVersion"] = "deux"
	var fractional_version: Dictionary = current.duplicate(true)
	fractional_version["saveVersion"] = 2.5
	_check("versions non numérique ou fractionnaire : refusées",
		not ShipState.new(catalog).from_dict(bad_version)
		and not ShipState.new(catalog).from_dict(fractional_version))
	# Relecture disque réelle : mode dynamique et vibrations coupées survivent.
	var disk_path := "user://ship_touch_disk_test.json"
	state.apply_touch_settings({"touchMode": "dynamic", "haptics": false,
		"effectsQuality": "medium", "fpsCap": 30})
	var written := state.save_to_file(disk_path, true)
	var disk_state := ShipState.new(catalog)
	var disk_loaded := disk_state.load_from_file(disk_path)
	var disk_version := int((JSON.parse_string(FileAccess.get_file_as_string(disk_path))
		as Dictionary).get("saveVersion", 0))
	_check("sauvegarde disque : joystick, graphismes et vibrations relus",
		written and disk_loaded and disk_state.touch_mode == "dynamic"
		and not disk_state.touch_haptics_enabled and disk_state.effects_quality == "medium"
		and disk_state.fps_cap == 30 and disk_version == ShipState.SAVE_VERSION)
	for suffix in ["", ".tmp", ".bak", ".prev"]:
		if FileAccess.file_exists(disk_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(disk_path + suffix))


func _first_store_of_type(state: ShipState, type_id: int) -> ShipModule:
	for module in state.get_store_modules():
		if module.type_id == type_id:
			return module
	return null


func _first_ship_of_type(state: ShipState, type_id: int) -> ShipModule:
	for module in state.get_ship_modules():
		if module.type_id == type_id:
			return module
	return null


func _stats_int(type_id: int, level: int, key: String) -> int:
	var stats := catalog.stats_for(type_id, level, {"R": 2, "G": 3, "B": 4})
	return int(stats.get(key, -999))


func _vitals(state: ShipState) -> Dictionary:
	var totals := state.totals()
	return {
		"cabins": int(totals.get("cabins", 0)),
		"fuel": int(totals.get("fuel", 0)),
		"capacity": int(totals.get("capacity", 0)),
	}


func _unlocked_count(state: ShipState) -> int:
	var count := 0
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			if state.cell_is_unlocked(Vector2i(column, row)):
				count += 1
	return count


func _type_multiset(state: ShipState) -> Dictionary:
	var result: Dictionary = {}
	for module in state.modules.values():
		var key := "%d:%d" % [module.type_id, module.level]
		result[key] = int(result.get(key, 0)) + 1
	return result


func _cells(state: ShipState) -> Array:
	var result: Array = []
	for module in state.get_ship_modules():
		result.append("%d,%d:%d" % [module.cell.x, module.cell.y, module.type_id])
	result.sort()
	return result


func _report() -> Dictionary:
	var cases: Dictionary = {}
	for entry in checks:
		var case_name := str(entry.get("case", ""))
		if not cases.has(case_name):
			cases[case_name] = {"checks": 0, "failures": 0}
		cases[case_name]["checks"] = int(cases[case_name]["checks"]) + 1
		if not bool(entry.get("ok", false)):
			cases[case_name]["failures"] = int(cases[case_name]["failures"]) + 1
	return {
		"ok": failures.is_empty(),
		"checked": checks.size(),
		"failures": failures.size(),
		"failureDetails": failures,
		"cases": cases,
		"catalog": catalog.report() if catalog != null else {},
	}
