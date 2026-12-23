class_name ShipTests
extends RefCounted
## Tests déterministes du noyau vaisseau, indépendants de l'interface.
##
## Tous les modules du jeu original sont des acceptors 1 x 1 ; les scénarios
## multi-cases utilisent des identifiants de fixture locaux à la grille.

const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const SHIP_CONFIGS := preload("res://scripts/ship/ship_configs.gd")
const DAILY_CHALLENGE := preload("res://scripts/progression/daily_challenge.gd")
const SHIP_PARITY_FIXTURE := "res://docs/ship-parity.json"
const PARITY_FLOAT_TOLERANCES := {
	"dps": 0.011,
	"multiDps": 0.011,
	"burst": 0.011,
	"power": 1.0,
	"fuelEndurance": 0.06,
	"range": 0.011,
	"shieldRange": 0.011,
}
const PARITY_INT_FIELDS := {
	"hull": "hull",
	"shield": "shield",
	"resistance": "resistance",
	"modules": "modules",
	"speedPercent": "speedPercent",
	"shieldReduction": "shieldReductionPercent",
}
## `cost` n'existe pas dans ShipStats.evaluate (porté par ShipStats.stats_for_slot).
const PARITY_IGNORED_FIELDS := ["cost"]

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
	_test_balance_identities()
	_test_balance_matrix_parity()
	_test_simple_placement()
	_test_multi_cell_geometry()
	_test_move_and_collisions()
	_test_module_swap()
	_test_remove_and_mandatory_modules()
	_test_limits_and_edges()
	_test_all_twenty_types()
	_test_serialization_and_as3()
	_test_validation_bounds()
	_test_level_resource_isolation()
	_test_orientation_rules()
	_test_reproducibility()
	_test_touch_preferences()
	_test_daily_challenge()
	_test_economy_history()
	_test_ship_configs()
	_test_save_export_import()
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


func _test_balance_identities() -> void:
	## Audit d'équilibrage : le DPS affiché suit la cadence réelle (plancher de
	## 10 images, salves espacées de 10 images, arrondi entier des dégâts),
	## les synergies produisent un gain mesurable et le Laser 11-20 prolonge
	## son faisceau.
	_start("équilibrage : identités et synergies")
	var rifle1 := SHIP_STATS.evaluate([{"id": "r1", "type_id": 10, "level": 1, "cell": Vector2i(0, 0)}], catalog)
	_check("DPS réel RIFFLE niv. 1 (salve 2 balles, 100 images)",
		absf(float(rifle1.get("dps", 0.0)) - 1.2) < 0.01, str(rifle1.get("dps", 0.0)))
	var rifle10 := SHIP_STATS.evaluate([{"id": "r10", "type_id": 10, "level": 10, "cell": Vector2i(0, 0)}], catalog)
	_check("DPS réel RIFFLE niv. 10 (18,0 et non 112,5)",
		absf(float(rifle10.get("dps", 0.0)) - 18.0) < 0.01, str(rifle10.get("dps", 0.0)))
	var rifle20 := SHIP_STATS.evaluate([{"id": "r20", "type_id": 10, "level": 20, "cell": Vector2i(0, 0)}], catalog)
	_check("DPS réel RIFFLE niv. 20 (126,0 et non 1260)",
		absf(float(rifle20.get("dps", 0.0)) - 126.0) < 0.01, str(rifle20.get("dps", 0.0)))
	var rocket10 := SHIP_STATS.evaluate([{"id": "k10", "type_id": 30, "level": 10, "cell": Vector2i(0, 0)}], catalog)
	_check("DPS réel ROCKET niv. 10 (tir unique 250 images)",
		absf(float(rocket10.get("dps", 0.0)) - 22.32) < 0.01, str(rocket10.get("dps", 0.0)))
	var laser10 := SHIP_STATS.evaluate([{"id": "l10", "type_id": 15, "level": 10, "cell": Vector2i(0, 0)}], catalog)
	_check("DPS réel LASER chargé niv. 10 (faisceau 42 images)",
		absf(float(laser10.get("dps", 0.0)) - 21.0 / (95.0 / 60.0)) < 0.02,
		str(laser10.get("dps", 0.0)))
	var laser20 := SHIP_STATS.evaluate([{"id": "l20", "type_id": 15, "level": 20, "cell": Vector2i(0, 0)}], catalog)
	_check("LASER niv. 20 : faisceau prolongé (102 images) et DPS supérieur",
		absf(float(laser20.get("dps", 0.0)) - 374.0 / (148.0 / 60.0)) < 0.05
		and float(laser20.get("dps", 0.0)) > float(laser10.get("dps", 0.0)),
		str(laser20.get("dps", 0.0)))
	var crafted := SHIP_STATS.evaluate([{"id": "c", "type_id": 50, "level": 1,
		"cell": Vector2i(0, 0), "crafted": {"R": 5, "G": 1, "B": 4}}], catalog)
	_check("DPS réel CRAFTED R5 G1 B4 (4 balles espacées de 10 images)",
		absf(float(crafted.get("dps", 0.0)) - 12.0) < 0.01, str(crafted.get("dps", 0.0)))
	# Feu concentré : deux RIFFLE niv. 10 adjacents. Dégâts arrondis à 3
	# (inchangés) mais recharge et espacement à 9 images : 20,0 DPS chacun.
	var pair := SHIP_STATS.evaluate([
		{"id": "a", "type_id": 10, "level": 10, "cell": Vector2i(0, 0)},
		{"id": "b", "type_id": 10, "level": 10, "cell": Vector2i(1, 0)}], catalog)
	var apart := SHIP_STATS.evaluate([
		{"id": "a", "type_id": 10, "level": 10, "cell": Vector2i(0, 0)},
		{"id": "b", "type_id": 10, "level": 10, "cell": Vector2i(2, 0)}], catalog)
	_check("Feu concentré : +11 % réels sur arme rapide (40,0 contre 36,0)",
		absf(float(pair.get("dps", 0.0)) - 40.0) < 0.02
		and absf(float(apart.get("dps", 0.0)) - 36.0) < 0.02
		and (pair.get("synergies", []) as Array).size() == 1,
		"%s / %s" % [str(pair.get("dps", 0.0)), str(apart.get("dps", 0.0))])
	var reactor := SHIP_STATS.evaluate([
		{"id": "l", "type_id": 15, "level": 1, "cell": Vector2i(0, 0)},
		{"id": "f", "type_id": 5, "level": 1, "cell": Vector2i(1, 0)}], catalog)
	_check("Liaison réacteur : +15 % de portée réelle",
		absf(float(reactor.get("range", 0.0)) - 210.0 * 1.15) < 0.01,
		str(reactor.get("range", 0.0)))
	var shields := SHIP_STATS.evaluate([
		{"id": "s1", "type_id": 20, "level": 1, "cell": Vector2i(0, 0)},
		{"id": "s2", "type_id": 40, "level": 1, "cell": Vector2i(1, 0)}], catalog)
	_check("Bouclier en réseau : +15 % PV sur les deux boucliers",
		int(shields.get("shield", 0)) == int(ceil(25.0 * 1.15)) + int(ceil(600.0 * 1.15)),
		str(shields.get("shield", 0)))
	var firerate := SHIP_STATS.evaluate([
		{"id": "r", "type_id": 10, "level": 1, "cell": Vector2i(0, 0)},
		{"id": "c", "type_id": 1, "level": 1, "cell": Vector2i(1, 0)}], catalog)
	_check("CABIN_1 : cadence réelle prise en compte dans le DPS",
		absf(float(firerate.get("dps", 0.0)) - (2.0 / (74.0 / 60.0))) < 0.02,
		str(firerate.get("dps", 0.0)))
	var locked := SHIP_STATS.evaluate([
		{"id": "c2a", "type_id": 2, "level": 1, "cell": Vector2i(0, 0)},
		{"id": "c2b", "type_id": 2, "level": 1, "cell": Vector2i(1, 0)},
		{"id": "c2c", "type_id": 2, "level": 1, "cell": Vector2i(2, 0)},
		{"id": "c2d", "type_id": 2, "level": 1, "cell": Vector2i(3, 0)}], catalog)
	_check("CABIN_2 : réduction des dégâts plafonnée à 75 %",
		int(locked.get("shieldReduction", 0)) == 75, str(locked.get("shieldReduction", 0)))


func _test_balance_matrix_parity() -> void:
	## Parité avec la copie Python de tools/balance_matrix.evaluate_ship :
	## docs/ship-parity.json est généré par tools/ship_parity.py et vérifié
	## par check_docs.py ; ce test confronte les mêmes cas à ShipStats.
	_start("équilibrage : parité ShipStats et balance_matrix")
	var file := FileAccess.open(SHIP_PARITY_FIXTURE, FileAccess.READ)
	var cases: Array = []
	var load_error := ""
	if file == null:
		load_error = "fixture absente : %s" % SHIP_PARITY_FIXTURE
	else:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if typeof(parsed) == TYPE_DICTIONARY \
				and typeof((parsed as Dictionary).get("cases")) == TYPE_ARRAY:
			cases = (parsed as Dictionary)["cases"]
		else:
			load_error = "fixture illisible : %s" % SHIP_PARITY_FIXTURE
	var groups := [
		{"id": "cadence", "label": "parité balance_matrix : cadence réelle et armes"},
		{"id": "focused", "label": "parité balance_matrix : Feu concentré et synergies"},
		{"id": "laser", "label": "parité balance_matrix : laser chargé"},
	]
	var consumed := 0
	for group_index in range(groups.size()):
		var group: Dictionary = groups[group_index]
		if not load_error.is_empty():
			_check(str(group["label"]), false, load_error)
			continue
		var errors: Array = []
		var count := 0
		for case_value in cases:
			if typeof(case_value) != TYPE_DICTIONARY:
				continue
			var case: Dictionary = case_value
			if str(case.get("group", "")) != str(group["id"]):
				continue
			count += 1
			_parity_case_errors(case, errors)
		consumed += count
		if count == 0:
			errors.append("aucun cas dans la fixture")
		if group_index == groups.size() - 1 and consumed != cases.size():
			errors.append("%d cas non couverts sur %d" % [cases.size() - consumed, cases.size()])
		var detail := "%d cas" % count if errors.is_empty() \
			else "; ".join(PackedStringArray(errors))
		_check(str(group["label"]), errors.is_empty(), detail)


func _parity_case_errors(case: Dictionary, errors: Array) -> void:
	var case_name := str(case.get("name", "?"))
	var raw_modules: Variant = case.get("modules")
	var raw_expected: Variant = case.get("expected")
	if typeof(raw_modules) != TYPE_ARRAY or typeof(raw_expected) != TYPE_DICTIONARY:
		errors.append("%s : cas incomplet" % case_name)
		return
	var entries: Array = []
	for module_value in raw_modules:
		if typeof(module_value) != TYPE_DICTIONARY:
			errors.append("%s : module invalide" % case_name)
			return
		var module: Dictionary = module_value
		var raw_cell: Variant = module.get("cell")
		if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2:
			errors.append("%s : cellule invalide" % case_name)
			return
		var cell_values: Array = raw_cell
		var entry := {
			"id": str(module.get("id", "")),
			"type_id": int(module.get("type_id", -1)),
			"level": int(module.get("level", 1)),
			"cell": Vector2i(int(cell_values[0]), int(cell_values[1])),
		}
		if module.has("crafted") and typeof(module["crafted"]) == TYPE_DICTIONARY:
			entry["crafted"] = (module["crafted"] as Dictionary).duplicate(true)
		entries.append(entry)
	var actual := SHIP_STATS.evaluate(entries, catalog)
	var expected: Dictionary = raw_expected
	for expected_key_value in expected.keys():
		var reference_key := str(expected_key_value)
		if not PARITY_FLOAT_TOLERANCES.has(reference_key) \
				and not PARITY_INT_FIELDS.has(reference_key) \
				and not PARITY_INT_FIELDS.values().has(reference_key) \
				and reference_key != "synergies" \
				and not PARITY_IGNORED_FIELDS.has(reference_key):
			errors.append("%s.%s : champ de référence non comparé" % [case_name, reference_key])
	for float_key_value in PARITY_FLOAT_TOLERANCES.keys():
		var float_key := str(float_key_value)
		_parity_float_errors(case_name, float_key, actual, expected,
			float(PARITY_FLOAT_TOLERANCES[float_key]), errors)
	for int_key_value in PARITY_INT_FIELDS.keys():
		var int_key := str(int_key_value)
		var expected_key := str(PARITY_INT_FIELDS[int_key])
		var actual_int := int(actual.get(int_key, -999999))
		var expected_int := int(expected.get(expected_key, -999998))
		if actual_int != expected_int:
			errors.append("%s.%s : %s ≠ %s" % [case_name, int_key,
				str(actual_int), str(expected_int)])
	var actual_synergies: Array = []
	for synergy_value in actual.get("synergies", []):
		if typeof(synergy_value) == TYPE_DICTIONARY:
			actual_synergies.append(str((synergy_value as Dictionary).get("id", "")))
	actual_synergies.sort()
	var expected_synergies: Array = []
	for synergy_name in expected.get("synergies", []):
		expected_synergies.append(str(synergy_name))
	expected_synergies.sort()
	if actual_synergies != expected_synergies:
		errors.append("%s.synergies : %s ≠ %s" % [case_name,
			str(actual_synergies), str(expected_synergies)])


func _parity_float_errors(case_name: String, key: String, actual: Dictionary,
		expected: Dictionary, tolerance: float, errors: Array) -> void:
	if not expected.has(key):
		errors.append("%s.%s absent de la référence" % [case_name, key])
		return
	var actual_value := float(actual.get(key, -999999.0))
	var expected_value := float(expected[key])
	if absf(actual_value - expected_value) > tolerance:
		errors.append("%s.%s : %.3f ≠ %s" % [case_name, key, actual_value,
			str(expected_value)])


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


func _test_validation_bounds() -> void:
	_start("validation des sauvegardes")
	_check("crafted R/G/B négatif refusé",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"R": -1, "G": 3, "B": 4}) == null
		and catalog.stats_for(50, 1, {"R": 2, "G": 3, "B": -1}).is_empty())
	_check("crafted R/G/B couleur nulle refusée",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"R": 40, "G": 0, "B": 0}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"R": 1, "G": 1, "B": 0}) == null)
	_check("crafted R/G/B total dépassé refusé",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"R": 39, "G": 1, "B": 1}) == null)
	_check("crafted R/G/B borne 40 acceptée",
		catalog.make_module(50, 38, "store", Vector2i(-1, -1), 0,
			{"R": 38, "G": 1, "B": 1}) != null)
	_check("crafted AS3 négatif refusé",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": -1, "range": 120, "bulletsCount": 1, "HP": 10, "price": 4}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 2, "range": -5, "bulletsCount": 1, "HP": 10, "price": 4}) == null)
	_check("crafted AS3 énorme refusé",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 999999, "range": 120, "bulletsCount": 1, "HP": 10, "price": 4}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 2, "range": 120, "bulletsCount": 1, "HP": 10, "price": 999999}) == null)
	_check("crafted valeurs non entières ou types invalides refusés",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 2.5, "range": 120, "bulletsCount": 1, "HP": 10, "price": 4}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": "2", "range": 120, "bulletsCount": 1, "HP": 10, "price": 4}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"R": 2, "G": 3, "B": 4, "extra": 1}) == null)
	_check("crafted AS3 cohérent accepté",
		catalog.make_module(50, 7, "store", Vector2i(-1, -1), 0,
			{"damage": 3, "range": 170, "bulletsCount": 4, "HP": 23, "price": 36}) != null)
	_check("crafted AS3 incohérent ou surpuissant refusé",
		catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 41, "range": 1095, "bulletsCount": 40, "HP": 85,
				"price": 160, "engineersUsed": 40}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 3, "range": 170, "bulletsCount": 4, "HP": 24, "price": 36}) == null
		and catalog.make_module(50, 1, "store", Vector2i(-1, -1), 0,
			{"damage": 3, "range": 170, "bulletsCount": 4, "price": 32}) == null)
	_check("crafted AS3 partiel historique accepté",
		catalog.make_module(50, 37, "store", Vector2i(-1, -1), 0,
			{"damage": 1, "range": 1, "bulletsCount": 1}) != null)
	var state := ShipState.create_default(catalog)
	var before := state.to_json()
	var bad_crafted: Dictionary = state.to_dict()
	(bad_crafted["modules"] as Array).append({
		"id": "bad-crafted", "type": 50, "level": 1, "location": "store",
		"cell": [-1, -1], "rotation": 0,
		"crafted": {"damage": -2, "range": 120, "bulletsCount": 1, "HP": 10, "price": 4},
	})
	_check("sauvegarde : crafted AS3 négatif refusé",
		not state.from_dict(bad_crafted) and state.to_json() == before)
	var bad_paid: Dictionary = state.to_dict()
	((bad_paid["modules"] as Array)[0] as Dictionary)["paidPrice"] = 999999999
	_check("sauvegarde : paidPrice énorme refusé",
		not state.from_dict(bad_paid) and state.to_json() == before)
	var bad_paid_negative: Dictionary = state.to_dict()
	((bad_paid_negative["modules"] as Array)[0] as Dictionary)["paidPrice"] = -5
	_check("sauvegarde : paidPrice négatif refusé",
		not state.from_dict(bad_paid_negative) and state.to_json() == before)
	var bad_paid_type: Dictionary = state.to_dict()
	((bad_paid_type["modules"] as Array)[0] as Dictionary)["paidPrice"] = "5"
	_check("sauvegarde : paidPrice non numérique refusé",
		not state.from_dict(bad_paid_type) and state.to_json() == before)
	var max_paid := catalog.max_price()
	var paid_max: Dictionary = state.to_dict()
	var first_paid_entry: Dictionary = (paid_max["modules"] as Array)[0]
	var first_paid_id := str(first_paid_entry.get("id", ""))
	first_paid_entry["paidPrice"] = max_paid
	var paid_max_state := ShipState.new(catalog)
	_check("sauvegarde : paidPrice borne catalogue acceptée",
		max_paid > 0 and paid_max_state.from_dict(paid_max)
		and paid_max_state.get_module(first_paid_id) != null
		and paid_max_state.get_module(first_paid_id).paid_price == max_paid,
		"max=%d" % max_paid)
	var paid_too_high: Dictionary = state.to_dict()
	((paid_too_high["modules"] as Array)[0] as Dictionary)["paidPrice"] = max_paid + 1
	_check("sauvegarde : paidPrice au-delà du catalogue refusé",
		not state.from_dict(paid_too_high) and state.to_json() == before)
	var bad_configs: Dictionary = state.to_dict()
	bad_configs["shipConfigs"] = [
		{"name": "Invalide", "modules": [
			{"id": "x1", "type_id": 999, "level": 1, "cell": [0, 0], "rotation": 0},
			{"id": "x2", "type_id": 10, "level": 99, "cell": [0, 0], "rotation": 0},
			{"id": "x3", "type_id": 50, "level": 1, "cell": [0, 0], "rotation": 0,
				"crafted": {"damage": -1, "range": 120, "bulletsCount": 1, "HP": 10, "price": 4}},
			{"id": 42, "type_id": 10, "level": 1, "cell": [0, 0], "rotation": 0},
			{"id": "x4", "type_id": 10, "level": 1, "cell": [0.5, 0], "rotation": 0},
			{"id": "x5", "type_id": 10, "level": 1, "cell": [0, 0], "rotation": 45},
		]},
		{"name": "Stats injectées", "modules": [
			{"id": "absent", "type_id": 10, "level": 1, "cell": [3, 4], "rotation": 0,
				"stats": {"damage": 99999, "HP": 99999, "price": 99999}, "crafted": {}},
		]},
	]
	var sanitized_cfg := ShipState.new(catalog)
	var cfg_loaded := sanitized_cfg.from_dict(bad_configs)
	_check("configurations : entrées invalides écartées au chargement",
		cfg_loaded and SHIP_CONFIGS.is_empty_slot(sanitized_cfg, 0)
		and SHIP_CONFIGS.slot_module_count(sanitized_cfg, 1) == 1)
	var injected_entry: Dictionary = ((sanitized_cfg.ship_configs[1] as Dictionary)["modules"] as Array)[0]
	var expected_stats := catalog.stats_for(10, 1)
	_check("configurations : statistiques recalculées depuis le catalogue",
		int((injected_entry.get("stats", {}) as Dictionary).get("damage", -1))
			== int(expected_stats.get("damage", -2))
		and int((injected_entry.get("stats", {}) as Dictionary).get("HP", -1))
			== int(expected_stats.get("HP", -2))
		and (injected_entry.get("crafted", {}) as Dictionary).is_empty())
	var cleaned_entries := SHIP_CONFIGS.entries_for_slot(sanitized_cfg, 1)
	_check("configurations : entrées nettoyées utilisent le barème catalogue",
		cleaned_entries.size() == 1
		and int(((cleaned_entries[0] as Dictionary).get("stats", {}) as Dictionary)
			.get("damage", -1)) == int(expected_stats.get("damage", -2)))
	var config_state := ShipState.create_default(catalog)
	SHIP_CONFIGS.save_slot(config_state, 0, "Base")
	var config_modules: Array = (config_state.ship_configs[0] as Dictionary)["modules"]
	(config_modules[0] as Dictionary)["level"] = 99
	var before_level_load := config_state.to_json()
	var level_load := SHIP_CONFIGS.apply_slot(config_state, 0)
	_check("configurations : niveau hors catalogue refusé",
		not bool(level_load.get("ok", true))
		and str(level_load.get("code", "")) == "invalid_snapshot"
		and config_state.to_json() == before_level_load, str(level_load))
	config_modules[0] = {"id": "m50", "type_id": 50, "level": 1, "cell": [4, 2],
		"rotation": 0, "stats": {},
		"crafted": {"damage": -1, "range": 120, "bulletsCount": 1, "HP": 10, "price": 4}}
	var before_crafted_load := config_state.to_json()
	var crafted_load := SHIP_CONFIGS.apply_slot(config_state, 0)
	_check("configurations : crafted invalide refusé",
		not bool(crafted_load.get("ok", true))
		and str(crafted_load.get("code", "")) == "invalid_snapshot"
		and config_state.to_json() == before_crafted_load, str(crafted_load))
	var crafted_config_state := ShipState.create_default(catalog)
	var crafted_installed := crafted_config_state.add_module(50, 7, "ship",
		Vector2i(5, 2), 0, {"R": 2, "G": 3, "B": 4})
	var crafted_save := SHIP_CONFIGS.save_slot(crafted_config_state, 0, "Fabriqué")
	var crafted_reloaded := ShipState.new(catalog)
	var crafted_reloaded_ok := crafted_reloaded.from_dict(crafted_config_state.to_dict())
	var found_crafted := false
	var crafted_config_stats_ok := false
	for raw_entry in (crafted_reloaded.ship_configs[0] as Dictionary).get("modules", []):
		var config_entry: Dictionary = raw_entry
		if int(config_entry.get("type_id", -1)) == 50:
			found_crafted = true
			var config_stats: Dictionary = config_entry.get("stats", {})
			crafted_config_stats_ok = int(config_stats.get("HP", 0)) == 23 \
				and int(config_stats.get("range", 0)) == 170 \
				and int(config_stats.get("price", 0)) == 36
	_check("configurations : module fabriqué valide relu et conservé",
		crafted_installed != null and bool(crafted_save.get("ok", false))
		and crafted_reloaded_ok and found_crafted and crafted_config_stats_ok)
	var crafted_apply := SHIP_CONFIGS.apply_slot(crafted_reloaded, 0)
	_check("configurations : module fabriqué valide rechargé",
		bool(crafted_apply.get("ok", false))
		and crafted_reloaded.get_ship_modules().size()
			== crafted_config_state.get_ship_modules().size(), str(crafted_apply))
	var keep := ShipState.create_default(catalog)
	keep.crystals = 77
	var keep_before := keep.to_json()
	_check("import AS3 vide refusé sans mutation",
		not keep.import_as3_ship("") and keep.to_json() == keep_before and keep.is_valid())
	_check("import AS3 type inconnu refusé sans mutation",
		not keep.import_as3_ship("999,1,3,2")
		and keep.to_json() == keep_before and keep.is_valid())
	_check("import AS3 fabriqué négatif refusé sans mutation",
		not keep.import_as3_ship("50,1,-1,120,1,10,4,3,2")
		and keep.to_json() == keep_before and keep.is_valid())
	_check("import AS3 nombre invalide refusé sans mutation",
		not keep.import_as3_ship("50,abc,2,120,1,10,4,3,2")
		and keep.to_json() == keep_before and keep.is_valid())
	_check("import AS3 incomplet refusé sans mutation",
		not keep.import_as3_ship("50,1,2,120,1,10,4,3,2")
		and keep.to_json() == keep_before and keep.is_valid())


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
		and ShipState.SAVE_VERSION == 6)
	var v1: Dictionary = current.duplicate(true)
	v1["saveVersion"] = 1
	# Profil v1 : accessibilité sans champ haptics (absent à l'époque).
	v1["accessibility"] = {"touchMode": "fixed", "leftHanded": true,
		"anchorSlot": 1, "scale": 1.2, "opacity": 0.6, "sensitivity": 1.3,
		"reducedEffects": true}
	var migrated_v1 := ShipState.new(catalog)
	var v1_ok := migrated_v1.from_dict(v1)
	_check("migration v1 → v6 : réglages conservés, défauts ajoutés",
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
	_check("migration v2 → v6 : graphismes faible et 60 FPS dérivés",
		v2_ok and migrated_v2.effects_quality == "low" and migrated_v2.fps_cap == 60
		and not migrated_v2.touch_haptics_enabled and migrated_v2.touch_mode == "dynamic")
	var v3: Dictionary = current.duplicate(true)
	v3["saveVersion"] = 3
	v3.erase("dailyChallenge")
	v3.erase("shipConfigs")
	var migrated_v3 := ShipState.new(catalog)
	var v3_ok := migrated_v3.from_dict(v3)
	_check("migration v3 → v6 : défi quotidien et configurations ajoutés",
		v3_ok and migrated_v3.daily_date.is_empty()
		and not migrated_v3.daily_attempted and migrated_v3.daily_runs == 0
		and migrated_v3.ship_configs.size() == SHIP_CONFIGS.SLOT_COUNT
		and SHIP_CONFIGS.is_empty_slot(migrated_v3, 0)
		and SHIP_CONFIGS.is_empty_slot(migrated_v3, 2)
		and migrated_v3.crystals == state.crystals)
	var v4: Dictionary = current.duplicate(true)
	v4["saveVersion"] = 4
	v4.erase("battleRecords")
	v4.erase("battleCareer")
	var migrated_v4 := ShipState.new(catalog)
	var v4_ok := migrated_v4.from_dict(v4)
	_check("migration v4 → v6 : records de combat initialisés",
		v4_ok and migrated_v4.battle_records.is_empty()
		and migrated_v4.career_battles == 0 and migrated_v4.career_wins == 0
		and migrated_v4.battle_career_dict().has("damageDealt")
		and migrated_v4.crystals == state.crystals)
	var v5: Dictionary = current.duplicate(true)
	v5["saveVersion"] = 5
	v5.erase("economyHistory")
	v5.erase("economySeq")
	var migrated_v5 := ShipState.new(catalog)
	var v5_ok := migrated_v5.from_dict(v5)
	_check("migration v5 → v6 : historique économique vide initialisé",
		v5_ok and migrated_v5.economy_history.is_empty()
		and migrated_v5.economy_seq == 0 and migrated_v5.crystals == state.crystals)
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


func _test_daily_challenge() -> void:
	_start("défi quotidien")
	_check("date locale valide", DAILY_CHALLENGE.is_valid_date_key("2026-12-19"))
	_check("dates invalides refusées",
		not DAILY_CHALLENGE.is_valid_date_key("2026-02-30")
		and not DAILY_CHALLENGE.is_valid_date_key("2026-13-01")
		and not DAILY_CHALLENGE.is_valid_date_key("19-12-2026")
		and not DAILY_CHALLENGE.is_valid_date_key("2026-2-3"))
	_check("année bissextile acceptée, année commune refusée",
		DAILY_CHALLENGE.is_valid_date_key("2028-02-29")
		and not DAILY_CHALLENGE.is_valid_date_key("2027-02-29"))
	var date_a := DAILY_CHALLENGE.date_key({"year": 2026, "month": 12, "day": 19})
	_check("date formatée AAAA-MM-JJ", date_a == "2026-12-19")
	var seed_a := DAILY_CHALLENGE.seed_for_date(date_a)
	var seed_b := DAILY_CHALLENGE.seed_for_date(date_a)
	var seed_c := DAILY_CHALLENGE.seed_for_date("2026-12-20")
	_check("graine stable et dépendante de la date",
		seed_a > 0 and seed_a == seed_b and seed_c > 0 and seed_a != seed_c)
	_check("graine depuis un dictionnaire de date",
		DAILY_CHALLENGE.seed_for_date_dict({"year": 2026, "month": 12, "day": 19}) == seed_a)
	_check("graine nulle sur date invalide", DAILY_CHALLENGE.seed_for_date("bad") == 0)
	_check("récompense plafonnée par vague",
		DAILY_CHALLENGE.reward_for_wave(-2) == 0
		and DAILY_CHALLENGE.reward_for_wave(0) == 0
		and DAILY_CHALLENGE.reward_for_wave(1) == 5
		and DAILY_CHALLENGE.reward_for_wave(3) == 15
		and DAILY_CHALLENGE.reward_for_wave(5) == 25
		and DAILY_CHALLENGE.reward_for_wave(9) == 25)
	var state := ShipState.create_default(catalog)
	state.crystals = 10
	var first := state.record_daily_attempt(date_a, 3, 5, true)
	_check("première tentative acceptée et récompensée",
		bool(first.get("ok", false)) and int(first.get("reward", 0)) == 15
		and state.crystals == 25 and state.daily_runs == 1 and state.daily_best_wave == 3
		and state.daily_wave == 3 and state.daily_combo == 5 and state.daily_extracted
		and state.daily_date == date_a and state.daily_reward == 15, str(first))
	_check("statut du jour", state.daily_attempted_for(date_a)
		and bool(state.daily_status(date_a).get("attempted", false))
		and int(state.daily_status(date_a).get("wave", 0)) == 3
		and int(state.daily_status(date_a).get("reward", 0)) == 15)
	var duplicate := state.record_daily_attempt(date_a, 5, 9, false)
	_check("seconde tentative le même jour refusée sans mutation",
		not bool(duplicate.get("ok", true))
		and str(duplicate.get("code", "")) == "already_attempted"
		and state.crystals == 25 and state.daily_runs == 1 and state.daily_wave == 3
		and state.daily_combo == 5 and state.daily_reward == 15 and state.daily_extracted,
		str(duplicate))
	var date_b := "2026-12-20"
	var next := state.record_daily_attempt(date_b, 7, 0, false)
	_check("jour suivant accepté, plafonné et sans série",
		bool(next.get("ok", false)) and int(next.get("reward", 0)) == 25
		and state.crystals == 50 and state.daily_runs == 2 and state.daily_best_wave == 7
		and state.daily_date == date_b and state.daily_wave == 7
		and not state.daily_extracted and state.daily_reward == 25, str(next))
	var invalid := state.record_daily_attempt("2026-12-99", 2, 0, false)
	_check("date invalide refusée sans mutation",
		not bool(invalid.get("ok", true)) and state.crystals == 50
		and state.daily_runs == 2 and state.daily_date == date_b)
	var restored := ShipState.new(catalog)
	var payload: Dictionary = state.to_dict()
	var restored_ok := restored.from_dict(payload)
	_check("défi quotidien relu depuis le JSON",
		restored_ok and restored.daily_date == date_b and restored.daily_attempted
		and restored.daily_wave == 7 and restored.daily_reward == 25
		and restored.daily_runs == 2 and restored.daily_best_wave == 7
		and not bool(restored.record_daily_attempt(date_b, 1, 0, false).get("ok", true)))
	var parsed: Variant = JSON.parse_string(state.to_json())
	var parsed_dict: Dictionary = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	var parsed_daily: Dictionary = parsed_dict.get("dailyChallenge", {})
	_check("champ dailyChallenge écrit dans le JSON",
		str(parsed_daily.get("date", "")) == date_b
		and bool(parsed_daily.get("attempted", false))
		and int(parsed_daily.get("reward", 0)) == 25)


func _test_economy_history() -> void:
	_start("historique économique")
	var state := ShipState.create_default(catalog)
	_check("historique vide au départ",
		state.economy_history.is_empty() and state.economy_seq == 0)
	ProgressRules.unlock_module(state, 10, 2)
	var price := int(catalog.stats_for(10, 2).get("price", 0))
	state.crystals = price + 50
	var before_purchase := state.crystals
	var bought := state.buy_module(10, 2)
	var buy_entry: Dictionary = state.economy_history[0] if state.economy_history.size() == 1 else {}
	_check("achat tracé avec solde après opération",
		bool(bought.get("ok", false)) and state.economy_history.size() == 1
		and str(buy_entry.get("kind", "")) == "buy"
		and str(buy_entry.get("currency", "")) == "crystal"
		and int(buy_entry.get("amount", 0)) == -price
		and int(buy_entry.get("balance", -1)) == before_purchase - price
		and int((buy_entry.get("detail", {}) as Dictionary).get("type", -1)) == 10
		and int((buy_entry.get("detail", {}) as Dictionary).get("level", -1)) == 2,
		str(state.economy_history))
	var module_id := str(bought.get("moduleId", ""))
	state.sell_module(module_id)
	var sell_entry: Dictionary = state.economy_history[1] if state.economy_history.size() == 2 else {}
	_check("revente tracée",
		str(sell_entry.get("kind", "")) == "sell"
		and int(sell_entry.get("amount", 0)) == ProgressRules.sell_price(price)
		and int(sell_entry.get("balance", -1)) == state.crystals
		and int((sell_entry.get("detail", {}) as Dictionary).get("type", -1)) == 10)
	state.crystals = 1000
	var upgraded := state.upgrade_ship()
	var upgrade_entry: Dictionary = state.economy_history[2] if state.economy_history.size() == 3 else {}
	_check("amélioration du vaisseau tracée",
		bool(upgraded.get("ok", false)) and state.economy_history.size() == 3
		and str(upgrade_entry.get("kind", "")) == "upgrade"
		and int(upgrade_entry.get("amount", 0)) == -state.ship_upgrade_cost(2)
		and int(upgrade_entry.get("balance", -1)) == state.crystals
		and int((upgrade_entry.get("detail", {}) as Dictionary).get("level", 0)) == 2)
	state.engineers = 6
	state.crystals_r = 5
	state.crystals_g = 5
	state.crystals_b = 5
	var crafted := state.craft_module(2, 1, 1)
	var craft_ok := bool(crafted.get("ok", false)) and state.economy_history.size() == 6
	var expected_craft := [["R", -2, 3], ["G", -1, 4], ["B", -1, 4]]
	for index in range(expected_craft.size()):
		var entry: Dictionary = state.economy_history[3 + index] if craft_ok else {}
		var expected: Array = expected_craft[index]
		if str(entry.get("kind", "")) != "craft" \
				or str(entry.get("currency", "")) != str(expected[0]) \
				or int(entry.get("amount", 0)) != int(expected[1]) \
				or int(entry.get("balance", -1)) != int(expected[2]) \
				or int((entry.get("detail", {}) as Dictionary).get("level", -1)) \
					!= int(crafted.get("level", -2)):
			craft_ok = false
	_check("fabrication tracée en trois entrées R/G/B", craft_ok,
		str(state.economy_history.slice(3)))
	state.apply_collected_resources(["res_R", "res_R", "res_G"])
	var gather_ok := state.economy_history.size() == 8
	var gather_r: Dictionary = state.economy_history[6] if gather_ok else {}
	var gather_g: Dictionary = state.economy_history[7] if gather_ok else {}
	_check("récolte tracée par couleur (agrégée)",
		gather_ok and str(gather_r.get("kind", "")) == "gather"
		and str(gather_r.get("currency", "")) == "R"
		and int(gather_r.get("amount", 0)) == 2
		and int(gather_r.get("balance", -1)) == state.crystals_r
		and str(gather_g.get("currency", "")) == "G"
		and int(gather_g.get("amount", 0)) == 1
		and int(gather_g.get("balance", -1)) == state.crystals_g,
		str(state.economy_history))
	var daily_before := state.crystals
	var daily := state.record_daily_attempt("2026-12-19", 3, 5, true)
	var daily_entry: Dictionary = state.economy_history.back()
	_check("défi quotidien tracé",
		bool(daily.get("ok", false)) and str(daily_entry.get("kind", "")) == "daily"
		and int(daily_entry.get("amount", 0)) == int(daily.get("reward", -1))
		and int(daily_entry.get("balance", -1)) == daily_before + int(daily.get("reward", 0))
		and int((daily_entry.get("detail", {}) as Dictionary).get("wave", -1)) == 3)
	var reward_before := state.crystals
	state.credit_crystals(40, "reward", {"level": 4})
	var reward_entry: Dictionary = state.economy_history.back()
	_check("récompense de campagne créditée et tracée",
		state.crystals == reward_before + 40
		and str(reward_entry.get("kind", "")) == "reward"
		and int(reward_entry.get("amount", 0)) == 40
		and int(reward_entry.get("balance", -1)) == state.crystals
		and int((reward_entry.get("detail", {}) as Dictionary).get("level", 0)) == 4)
	var count_before := state.economy_history.size()
	var crystals_before_invalid := state.crystals
	state.credit_crystals(0, "reward", {"level": 5})
	state.credit_crystals(-7, "loot")
	_check("crédits nuls ou négatifs ignorés",
		state.economy_history.size() == count_before
		and state.crystals == crystals_before_invalid)
	state.credit_crystals(9, "inconnu")
	_check("crédit de type inconnu refusé sans toucher au solde",
		state.economy_history.size() == count_before
		and state.crystals == crystals_before_invalid,
		"%d cristaux, %d entrées" % [state.crystals, state.economy_history.size()])
	state.credit_crystals(7, "farm", {"wave": 6})
	_check("Faille tracée avec sa vague",
		str(state.economy_history.back().get("kind", "")) == "farm"
		and int((state.economy_history.back().get("detail", {}) as Dictionary).get("wave", 0)) == 6)
	state.credit_crystals(3, "loot")
	_check("butin de combat tracé",
		str(state.economy_history.back().get("kind", "")) == "loot"
		and int(state.economy_history.back().get("amount", 0)) == 3)
	state.credit_crystals(1, "loot", {"level": 2, "inconnu": 9, "wave": -3})
	_check("détail assaini à la source",
		state.economy_history.back().get("detail", {}) == {"level": 2},
		str(state.economy_history.back().get("detail", {})))
	var payload := state.to_dict()
	var loaded := ShipState.new(catalog)
	var loaded_ok := loaded.from_dict(payload)
	_check("historique persistant par to_dict/from_dict",
		loaded_ok and loaded.economy_seq == state.economy_seq
		and JSON.stringify(loaded.economy_history) == JSON.stringify(state.economy_history)
		and loaded.crystals == state.crystals)
	var parsed: Variant = JSON.parse_string(state.to_json())
	var parsed_loaded := ShipState.new(catalog)
	var parsed_ok := parsed_loaded.from_dict(parsed as Dictionary \
		if typeof(parsed) == TYPE_DICTIONARY else {})
	_check("historique relu depuis le JSON",
		parsed_ok and JSON.stringify(parsed_loaded.economy_history)
			== JSON.stringify(state.economy_history))
	var disk_path := "user://ship_history_disk_test.json"
	var written := state.save_to_file(disk_path, true)
	var disk_state := ShipState.new(catalog)
	var disk_loaded := disk_state.load_from_file(disk_path)
	_check("historique sauvegardé sur disque et relu",
		written and disk_loaded
		and JSON.stringify(disk_state.economy_history) == JSON.stringify(state.economy_history)
		and disk_state.economy_seq == state.economy_seq)
	for suffix in ["", ".tmp", ".bak", ".prev"]:
		if FileAccess.file_exists(disk_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(disk_path + suffix))
	var seq_before_cap := state.economy_seq
	for _index in range(120):
		state.credit_crystals(1, "loot")
	_check("historique plafonné aux 100 dernières entrées",
		state.economy_history.size() == ShipState.ECONOMY_HISTORY_LIMIT
		and int(state.economy_history[0].get("seq", 0)) == state.economy_seq - 99
		and int(state.economy_history.back().get("seq", 0)) == state.economy_seq
		and state.economy_seq > seq_before_cap,
		"%d entrées, seq %d" % [state.economy_history.size(), state.economy_seq])
	var corrupt: Dictionary = state.to_dict().duplicate(true)
	corrupt["economySeq"] = "invalide"
	var valid_zero_seq := {"seq": 0, "kind": "gather", "currency": "G",
		"amount": 2, "balance": 5, "detail": {"level": 1, "wave": "x"}}
	corrupt["economyHistory"] = [
		"texte", 42, {"seq": 1, "kind": "inconnu", "currency": "crystal",
			"amount": 2, "balance": 2},
		{"seq": 2, "kind": "loot", "currency": "X", "amount": 2, "balance": 2},
		{"seq": 3, "kind": "loot", "currency": "crystal", "amount": 0, "balance": 2},
		{"seq": 4, "kind": "loot", "currency": "crystal", "amount": "2", "balance": 2},
		{"seq": 5, "kind": "loot", "currency": "crystal", "amount": 2, "balance": -9},
		{"seq": 5, "kind": "loot", "currency": "crystal", "amount": 3, "balance": 7},
		valid_zero_seq,
	]
	var sanitized := ShipState.new(catalog)
	var sanitized_ok := sanitized.from_dict(corrupt)
	var seq_normalized := sanitized.economy_history.size() == 3
	if seq_normalized:
		for index in range(1, sanitized.economy_history.size()):
			if int(sanitized.economy_history[index].get("seq", 0)) \
					<= int(sanitized.economy_history[index - 1].get("seq", 0)):
				seq_normalized = false
	_check("historique corrompu assaini au chargement",
		sanitized_ok and sanitized.economy_history.size() == 3
		and int(sanitized.economy_history[0].get("balance", -1)) == 0
		and int(sanitized.economy_history[1].get("amount", 0)) == 3
		and int(sanitized.economy_history[1].get("seq", 0)) > 0
		and int(sanitized.economy_history[2].get("amount", 0)) == 2
		and sanitized.economy_history[2].get("detail", {}) == {"level": 1}
		and sanitized.economy_seq >= int(sanitized.economy_history[2].get("seq", 0)),
		str(sanitized.economy_history))
	_check("séquences d'historique uniques et croissantes au chargement",
		seq_normalized, str(sanitized.economy_history))
	var not_array: Dictionary = state.to_dict().duplicate(true)
	not_array["economyHistory"] = "corrompu"
	var not_array_state := ShipState.new(catalog)
	_check("historique non tableau ignoré",
		not_array_state.from_dict(not_array) and not_array_state.economy_history.is_empty())
	var exported := state.export_code()
	var imported := ShipState.new(catalog)
	var import_result := imported.import_code(str(exported.get("code", "")))
	_check("historique conservé par export/import",
		bool(exported.get("ok", false)) and bool(import_result.get("ok", true))
		and JSON.stringify(imported.economy_history) == JSON.stringify(state.economy_history)
		and imported.economy_seq == state.economy_seq, str(import_result))
	var reset_ok := loaded.reset_after_win()
	_check("reset final vide l'historique",
		reset_ok and loaded.economy_history.is_empty() and loaded.economy_seq == 0)


func _test_ship_configs() -> void:
	_start("configurations du vaisseau")
	var state := ShipState.create_default(catalog)
	_check("trois emplacements vides au départ",
		state.ship_configs.size() == 3 and SHIP_CONFIGS.SLOT_COUNT == 3
		and SHIP_CONFIGS.is_empty_slot(state, 0)
		and SHIP_CONFIGS.is_empty_slot(state, 1)
		and SHIP_CONFIGS.is_empty_slot(state, 2))
	_check("noms par défaut des emplacements",
		SHIP_CONFIGS.default_name(0) == "Config 1"
		and SHIP_CONFIGS.default_name(2) == "Config 3")
	var rifle := _first_store_of_type(state, 10)
	var placed := state.place_from_store(rifle.id, Vector2i(3, 2))
	_check("vaisseau de départ équipé", bool(placed.get("ok", false)), str(placed))
	var save_a := SHIP_CONFIGS.save_slot(state, 0, "Chasseur")
	var snapshot_a: Dictionary = state.ship_configs[0]
	var modules_a: Array = snapshot_a.get("modules", [])
	var found_cell := false
	for raw in modules_a:
		var entry: Dictionary = raw
		if str(entry.get("id", "")) == rifle.id:
			found_cell = entry.get("cell", []) == [3, 2]
	_check("sauvegarde du slot 0 : nom, modules et cases",
		bool(save_a.get("ok", false)) and str(snapshot_a.get("name", "")) == "Chasseur"
		and modules_a.size() == state.get_ship_modules().size() and found_cell,
		str(save_a))
	var entries_a := SHIP_CONFIGS.entries_for_slot(state, 0)
	var stats_a := SHIP_CONFIGS.stats_for_slot(state, 0)
	var evaluated_a := SHIP_STATS.evaluate(entries_a, catalog)
	_check("statistiques d'un slot via ShipStats.evaluate",
		not entries_a.is_empty()
		and is_equal_approx(float(stats_a.get("dps", -1.0)), float(evaluated_a.get("dps", -2.0)))
		and int(stats_a.get("resistance", -1)) == int(evaluated_a.get("resistance", -2))
		and int(stats_a.get("shield", -1)) == int(evaluated_a.get("shield", -2)))
	var rifle_b := state.add_module(10, 1, "store")
	var shield := state.add_module(20, 1, "store")
	var added_rifle := state.place_from_store(rifle_b.id, Vector2i(3, 3)) if rifle_b != null else {}
	var added_shield := state.place_from_store(shield.id, Vector2i(5, 2)) if shield != null else {}
	_check("seconds modules placés",
		bool(added_rifle.get("ok", false)) and bool(added_shield.get("ok", false)),
		"%s / %s" % [str(added_rifle), str(added_shield)])
	var save_b := SHIP_CONFIGS.save_slot(state, 1, "Lourd")
	_check("sauvegarde du slot 1", bool(save_b.get("ok", false)), str(save_b))
	var comparison := SHIP_CONFIGS.compare(state, 0, 1)
	var deltas: Dictionary = comparison.get("deltas", {})
	_check("comparaison A/B via ShipStats.evaluate",
		bool(comparison.get("ok", false)) and bool(comparison.get("changed", false))
		and str((comparison.get("a", {}) as Dictionary).get("name", "")) == "Chasseur"
		and str((comparison.get("b", {}) as Dictionary).get("name", "")) == "Lourd"
		and float(deltas.get("dps", 0.0)) > 0.0
		and int(deltas.get("resistance", 0)) > 0
		and deltas.has("shield") and deltas.has("speedPercent")
		and deltas.has("power") and deltas.has("range"), str(comparison))
	var delta_texts := SHIP_CONFIGS.delta_texts(deltas)
	_check("écarts signés prêts à afficher",
		str(delta_texts.get("dps", "")).begins_with("+")
		and str(delta_texts.get("speedPercent", "")).ends_with("%")
		and str(delta_texts.get("resistance", "")).begins_with("+"))
	var same := SHIP_CONFIGS.compare(state, 0, 0)
	_check("comparaison du même slot refusée",
		not bool(same.get("ok", true)) and str(same.get("code", "")) == "same_slot")
	var empty_compare := SHIP_CONFIGS.compare(state, 0, 2)
	_check("comparaison avec un slot vide refusée",
		not bool(empty_compare.get("ok", true))
		and str(empty_compare.get("code", "")) == "empty_slot")
	var loaded := SHIP_CONFIGS.apply_slot(state, 0)
	_check("chargement du slot 0 : modules et cases restaurés",
		bool(loaded.get("ok", false))
		and state.get_ship_modules().size() == modules_a.size()
		and state.grid.module_at(Vector2i(3, 2)) == rifle.id
		and state.grid.module_at(Vector2i(3, 3)).is_empty()
		and state.get_module(rifle_b.id).location == "store"
		and state.get_module(shield.id).location == "store", str(loaded))
	var slot_zero_dps := float(SHIP_CONFIGS.stats_for_slot(state, 0).get("dps", 0.0))
	var live_rifle := state.get_module(rifle.id)
	var previous_level := live_rifle.level
	var previous_stats := live_rifle.stats.duplicate(true)
	var previous_crafted := live_rifle.crafted.duplicate(true)
	var upgraded_rifle := catalog.make_module(live_rifle.type_id, 2, "ship",
		live_rifle.cell, live_rifle.rotation, live_rifle.crafted)
	if upgraded_rifle != null:
		live_rifle.level = upgraded_rifle.level
		live_rifle.stats = upgraded_rifle.stats.duplicate(true)
		live_rifle.crafted = upgraded_rifle.crafted.duplicate(true)
	var boosted_stats := SHIP_CONFIGS.stats_for_slot(state, 0)
	var reloaded_live := SHIP_CONFIGS.apply_slot(state, 0)
	var live_ship_stats := SHIP_STATS.evaluate(SHIP_STATS.entries_for_ship(state), catalog)
	_check("comparaison reflète les statistiques actuelles du module",
		upgraded_rifle != null and float(boosted_stats.get("dps", 0.0)) > slot_zero_dps,
		"%s → %s" % [str(slot_zero_dps), str(boosted_stats.get("dps", 0.0))])
	_check("comparaison égale le vaisseau réellement chargé",
		bool(reloaded_live.get("ok", false))
		and absf(float(boosted_stats.get("dps", 0.0))
			- float(live_ship_stats.get("dps", 0.0))) < 0.001,
		"%s / %s" % [str(boosted_stats.get("dps", 0.0)),
			str(live_ship_stats.get("dps", 0.0))])
	var reloaded_rifle := state.get_module(rifle.id)
	reloaded_rifle.level = previous_level
	reloaded_rifle.stats = previous_stats
	reloaded_rifle.crafted = previous_crafted
	var name_state := ShipState.create_default()
	_check("nom par défaut non figé dans la sauvegarde",
		SHIP_CONFIGS.save_slot(name_state, 2, "").get("name", "x").is_empty()
		and SHIP_CONFIGS.stored_name(name_state, 2).is_empty()
		and SHIP_CONFIGS.slot_name(name_state, 2) == SHIP_CONFIGS.default_name(2))
	var before_empty := state.to_json()
	var empty_load := SHIP_CONFIGS.apply_slot(state, 2)
	_check("chargement d'un slot vide refusé sans mutation",
		not bool(empty_load.get("ok", true))
		and str(empty_load.get("code", "")) == "empty_slot" and state.to_json() == before_empty)
	var missing_modules: Array = (state.ship_configs[1] as Dictionary).get("modules", [])
	for index in range(missing_modules.size()):
		var entry: Dictionary = missing_modules[index]
		if str(entry.get("id", "")) == rifle_b.id:
			entry["id"] = "module-disparu"
	var before_missing := state.to_json()
	var missing_load := SHIP_CONFIGS.apply_slot(state, 1)
	_check("module manquant : refus sans mutation",
		not bool(missing_load.get("ok", true))
		and str(missing_load.get("code", "")) == "missing_module"
		and state.to_json() == before_missing, str(missing_load))
	var invalid_snapshot := SHIP_CONFIGS.save_slot(state, 2, "Case verrouillée")
	var slot_two_modules: Array = (state.ship_configs[2] as Dictionary).get("modules", [])
	if not slot_two_modules.is_empty():
		(slot_two_modules[0] as Dictionary)["cell"] = [0, 0]
	var before_invalid := state.to_json()
	var invalid_load := SHIP_CONFIGS.apply_slot(state, 2)
	_check("instantané invalide : refus sans mutation",
		bool(invalid_snapshot.get("ok", false))
		and not bool(invalid_load.get("ok", true))
		and state.to_json() == before_invalid, str(invalid_load))
	var empty_ship := ShipState.new(ModuleCatalog.new())
	var invalid_save := SHIP_CONFIGS.save_slot(empty_ship, 0, "Vide")
	_check("sauvegarde d'un vaisseau invalide refusée",
		not bool(invalid_save.get("ok", true))
		and SHIP_CONFIGS.is_empty_slot(empty_ship, 0))
	_check("slot hors bornes refusé",
		str(SHIP_CONFIGS.save_slot(state, 3, "X").get("code", "")) == "invalid_slot"
		and str(SHIP_CONFIGS.apply_slot(state, -1).get("code", "")) == "invalid_slot")
	var restored := ShipState.new(catalog)
	var restored_ok := restored.from_dict(state.to_dict())
	_check("configurations relues depuis le JSON",
		restored_ok and restored.ship_configs.size() == 3
		and str((restored.ship_configs[0] as Dictionary).get("name", "")) == "Chasseur"
		and SHIP_CONFIGS.entries_for_slot(restored, 0).size() == modules_a.size()
		and not SHIP_CONFIGS.is_empty_slot(restored, 1))
	var corrupted: Dictionary = state.to_dict()
	corrupted["shipConfigs"] = [
		{"name": "X", "modules": [{"id": "m", "type_id": 10, "cell": [99, 99]}]},
		"oops", null,
	]
	var sanitized := ShipState.new(catalog)
	var sanitized_ok := sanitized.from_dict(corrupted)
	_check("configurations corrompues assainies au chargement",
		sanitized_ok and sanitized.ship_configs.size() == 3
		and SHIP_CONFIGS.is_empty_slot(sanitized, 0)
		and SHIP_CONFIGS.is_empty_slot(sanitized, 1)
		and SHIP_CONFIGS.is_empty_slot(sanitized, 2))


func _signed_export_code(data: Dictionary) -> String:
	var payload := {"format": ShipState.EXPORT_FORMAT, "version": ShipState.EXPORT_VERSION,
		"saveVersion": int(data.get("saveVersion", ShipState.SAVE_VERSION)), "data": data}
	var encoded := Marshalls.raw_to_base64(
		JSON.stringify(payload, "", false).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))
	return ShipState.EXPORT_PREFIX + encoded.sha256_text().substr(0, 16) + ":" + encoded


func _test_save_export_import() -> void:
	_start("export et import de sauvegarde")
	var state := ShipState.create_default(catalog)
	state.crystals = 300
	state.crystals_r = 7
	state.engineers = 5
	var daily_result := state.record_daily_attempt("2026-12-19", 9, 150, true)
	var export_result := state.export_code()
	var code := str(export_result.get("code", ""))
	_check("export : code préfixé, signé et compressé",
		bool(export_result.get("ok", false)) and code.begins_with(ShipState.EXPORT_PREFIX)
		and int(export_result.get("payloadBytes", 0)) > 0
		and code.length() < int(export_result.get("payloadBytes", 0)) * 2)
	var dir := OS.get_temp_dir().path_join("gs3_export_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var save_path := dir.path_join("profile.json")
	var seeded := ShipState.create_default(catalog)
	seeded.crystals = 5
	_check("export : profil local initial écrit", seeded.save_to_file(save_path))
	var target := ShipState.new(catalog)
	var imported := target.import_code(code, save_path)
	_check("import : profil complet adopté",
		bool(imported.get("ok", false)) and target.crystals == 325
		and target.crystals_r == 7 and target.engineers == 5
		and target.get_ship_modules().size() == state.get_ship_modules().size()
		and target.daily_attempted_for("2026-12-19") and target.daily_reward == 25
		and bool(daily_result.get("ok", false)), str(imported))
	var reloaded := ShipState.new(catalog)
	var reloaded_ok := reloaded.load_from_file(save_path)
	_check("import : sauvegarde relue identique au profil importé",
		reloaded_ok and reloaded.to_json() == target.to_json()
		and reloaded.daily_attempted_for("2026-12-19"))
	var backup_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path + ".bak"))
	_check("import : ancien profil conservé en .bak",
		typeof(backup_data) == TYPE_DICTIONARY
		and int((backup_data as Dictionary).get("crystals", -1)) == 5)
	var before := target.to_json()
	var bad_checksum := code.substr(0, code.length() - 4) + "AAAA"
	var refused_checksum := target.import_code(bad_checksum, save_path)
	_check("import : somme altérée refusée sans mutation",
		not bool(refused_checksum.get("ok", true))
		and str(refused_checksum.get("code", "")) == "checksum" and target.to_json() == before)
	var refused_format := target.import_code("bonjour")
	var refused_empty := target.import_code("   ")
	_check("import : texte étranger ou vide refusé",
		not bool(refused_format.get("ok", true))
		and str(refused_format.get("code", "")) == "format"
		and str(refused_empty.get("code", "")) == "empty" and target.to_json() == before)
	var invalid_data := {"schema": "gs3.ship/1", "modules": []}
	var refused_invalid := target.import_code(_signed_export_code(invalid_data), save_path)
	_check("import : données invalides refusées sans mutation ni écrasement",
		not bool(refused_invalid.get("ok", true))
		and str(refused_invalid.get("code", "")) == "invalid"
		and target.to_json() == before
		and FileAccess.get_file_as_string(save_path).strip_edges() == before.strip_edges(),
		str(refused_invalid))
	var legacy_data: Dictionary = state.to_dict().duplicate(true)
	legacy_data["saveVersion"] = 2
	legacy_data["crystals"] = 77
	legacy_data.erase("dailyChallenge")
	legacy_data.erase("shipConfigs")
	legacy_data.erase("economyHistory")
	legacy_data.erase("economySeq")
	var legacy_access: Dictionary = legacy_data.get("accessibility", {}) as Dictionary
	legacy_access.erase("effectsQuality")
	legacy_access.erase("fpsCap")
	legacy_data["accessibility"] = legacy_access
	var legacy_state := ShipState.new(catalog)
	var legacy_result := legacy_state.import_code(_signed_export_code(legacy_data))
	var legacy_saved: Dictionary = legacy_state.to_dict()
	_check("import : ancienne sauvegarde v2 migrée en v6 sans perte",
		bool(legacy_result.get("ok", false)) and legacy_state.crystals == 77
		and int(legacy_saved.get("saveVersion", 0)) == ShipState.SAVE_VERSION
		and legacy_state.economy_history.is_empty() and legacy_state.economy_seq == 0
		and not legacy_state.daily_attempted_for("2026-12-19")
		and str((legacy_saved.get("accessibility", {}) as Dictionary).get("effectsQuality", "")) == "high"
		and int((legacy_saved.get("accessibility", {}) as Dictionary).get("fpsCap", 0)) == 60,
		str(legacy_result))
	var dir_access := DirAccess.open(dir)
	if dir_access != null:
		for file_name in dir_access.get_files():
			dir_access.remove(file_name)
	DirAccess.remove_absolute(dir)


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
