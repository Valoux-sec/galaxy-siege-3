extends RefCounted
## Trois emplacements de construction sauvegardés dans le profil.
##
## Un emplacement garde un nom, les modules installés et leurs cases. Les
## statistiques d'un instantané passent par `ShipStats.evaluate` sur les entrées
## reconstruites ; la sauvegarde et le chargement valident la construction avec
## `ShipStats.entries_for_ship`. Le chargement est transactionnel : une copie de
## travail reçoit la construction, puis remplace l'état seulement si le vaisseau
## reste valide et que tous les modules existent encore dans le profil.

const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const SLOT_COUNT := 3


static func empty_slots() -> Array:
	return [{}, {}, {}]


static func default_name(slot: int) -> String:
	return "Config %d" % (clampi(slot, 0, SLOT_COUNT - 1) + 1)


static func _valid_slot(slot: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT


static func _clean_module(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var entry := raw as Dictionary
	var raw_cell: Variant = entry.get("cell", [])
	if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2:
		return {}
	var cell := raw_cell as Array
	var type_id := int(entry.get("type_id", entry.get("type", -1)))
	var id := str(entry.get("id", ""))
	if id.is_empty() or type_id < 0:
		return {}
	var stats_value: Variant = entry.get("stats", {})
	var crafted_value: Variant = entry.get("crafted", {})
	return {
		"id": id,
		"type_id": type_id,
		"level": maxi(1, int(entry.get("level", 1))),
		"cell": [int(cell[0]), int(cell[1])],
		"rotation": int(entry.get("rotation", 0)),
		"stats": (stats_value as Dictionary).duplicate(true) \
			if typeof(stats_value) == TYPE_DICTIONARY else {},
		"crafted": (crafted_value as Dictionary).duplicate(true) \
			if typeof(crafted_value) == TYPE_DICTIONARY else {},
		"alive": true,
	}


static func normalize_slots(raw: Variant) -> Array:
	## Assainit trois emplacements relus d'une sauvegarde sans jamais bloquer le
	## profil : les entrées invalides sont ignorées et les cases restent bornées.
	var slots := empty_slots()
	if typeof(raw) != TYPE_ARRAY:
		return slots
	var entries := raw as Array
	for index in range(mini(SLOT_COUNT, entries.size())):
		var value: Variant = entries[index]
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var slot := value as Dictionary
		var raw_modules: Variant = slot.get("modules", [])
		if typeof(raw_modules) != TYPE_ARRAY:
			continue
		var modules: Array = []
		for raw_module in raw_modules:
			var cleaned := _clean_module(raw_module)
			if cleaned.is_empty():
				continue
			var cell: Array = cleaned["cell"]
			if int(cell[0]) < 0 or int(cell[1]) < 0 \
					or int(cell[0]) >= ShipGrid.WIDTH or int(cell[1]) >= ShipGrid.HEIGHT:
				continue
			modules.append(cleaned)
		var slot_name := str(slot.get("name", "")).strip_edges()
		if slot_name.length() > 40:
			slot_name = slot_name.substr(0, 40)
		if modules.is_empty() and slot_name.is_empty():
			continue
		slots[index] = {"name": slot_name, "modules": modules}
	return slots


static func is_empty_slot(state: ShipState, slot: int) -> bool:
	if state == null or not _valid_slot(slot):
		return true
	if state.ship_configs.size() < SLOT_COUNT:
		return true
	var value: Variant = state.ship_configs[slot]
	if typeof(value) != TYPE_DICTIONARY:
		return true
	var modules: Variant = (value as Dictionary).get("modules", [])
	return typeof(modules) != TYPE_ARRAY or (modules as Array).is_empty()


static func stored_name(state: ShipState, slot: int) -> String:
	## Nom réellement enregistré, vide quand l'emplacement utilise le nom par
	## défaut localisé à l'affichage.
	if state == null or not _valid_slot(slot) or state.ship_configs.size() < SLOT_COUNT:
		return ""
	var value: Variant = state.ship_configs[slot]
	if typeof(value) != TYPE_DICTIONARY:
		return ""
	return str((value as Dictionary).get("name", "")).strip_edges()


static func slot_name(state: ShipState, slot: int) -> String:
	var stored := stored_name(state, slot)
	return stored if not stored.is_empty() else default_name(slot)


static func slot_module_count(state: ShipState, slot: int) -> int:
	if is_empty_slot(state, slot):
		return 0
	var value: Dictionary = state.ship_configs[slot]
	return (value.get("modules", []) as Array).size()


static func snapshot(state: ShipState) -> Dictionary:
	## Instantané de la construction courante, validé par les entrées réelles.
	var modules: Array = []
	if state == null:
		return {"name": "", "modules": modules}
	var entries := SHIP_STATS.entries_for_ship(state)
	var ship_modules := state.get_ship_modules()
	if entries.size() != ship_modules.size() or entries.is_empty():
		return {}
	for value in ship_modules:
		var module := value as ShipModule
		if module == null:
			return {}
		modules.append({
			"id": module.id,
			"type_id": module.type_id,
			"level": module.level,
			"cell": [module.cell.x, module.cell.y],
			"rotation": module.rotation,
			"stats": module.stats.duplicate(true),
			"crafted": module.crafted.duplicate(true),
			"alive": true,
		})
	return {"name": "", "modules": modules}


static func save_slot(state: ShipState, slot: int, config_name: String = "") -> Dictionary:
	## Sauvegarde la construction courante dans un emplacement. La validation
	## passe par `validate_ship()` et `ShipStats.entries_for_ship` avant toute
	## écriture ; le nom fourni est conservé, sinon un nom vide est enregistré
	## pour que l'affichage localise le nom par défaut dans la langue active.
	if state == null:
		return {"ok": false, "code": "no_state"}
	if not _valid_slot(slot):
		return {"ok": false, "code": "invalid_slot", "slot": slot}
	var validation := state.validate_ship()
	if not bool(validation.get("ok", false)):
		return {"ok": false, "code": str(validation.get("code", "invalid")),
			"slot": slot}
	var captured := snapshot(state)
	if captured.is_empty():
		return {"ok": false, "code": "invalid", "slot": slot}
	var slots := normalize_slots(state.ship_configs)
	var chosen := config_name.strip_edges()
	if chosen.length() > 40:
		chosen = chosen.substr(0, 40)
	if chosen.is_empty():
		var previous: Variant = slots[slot]
		if typeof(previous) == TYPE_DICTIONARY:
			chosen = str((previous as Dictionary).get("name", "")).strip_edges()
			if chosen.length() > 40:
				chosen = chosen.substr(0, 40)
	var modules: Array = captured["modules"]
	slots[slot] = {"name": chosen, "modules": modules}
	state.ship_configs = slots
	return {"ok": true, "slot": slot, "name": chosen, "modules": modules.size()}


static func entries_for_slot(state: ShipState, slot: int) -> Array:
	var result: Array = []
	if is_empty_slot(state, slot):
		return result
	var value: Dictionary = state.ship_configs[slot]
	for raw in value.get("modules", []):
		var cleaned := _clean_module(raw)
		if cleaned.is_empty():
			continue
		var cell: Array = cleaned["cell"]
		# Le chargement replace les modules actuels du profil : l'évaluation
		# utilise donc leurs statistiques courantes quand le module existe,
		# pour que la comparaison corresponde au vaisseau réellement chargé.
		var module_id := str(cleaned["id"])
		var module := state.get_module(module_id) if state != null else null
		var live := module != null and module.type_id == int(cleaned["type_id"])
		result.append({
			"id": module_id,
			"type_id": int(cleaned["type_id"]),
			"level": module.level if live else int(cleaned["level"]),
			"cell": Vector2i(int(cell[0]), int(cell[1])),
			"stats": module.stats.duplicate(true) if live \
				else (cleaned["stats"] as Dictionary).duplicate(true),
			"crafted": module.crafted.duplicate(true) if live \
				else (cleaned["crafted"] as Dictionary).duplicate(true),
			"alive": true,
		})
	return result


static func stats_for_slot(state: ShipState, slot: int) -> Dictionary:
	## Évalue un instantané sauvegardé avec exactement le même barème que le
	## vaisseau courant (`ShipStats.evaluate`) et les statistiques actuelles des
	## modules du profil, comme le chargement.
	var entries := entries_for_slot(state, slot)
	if entries.is_empty():
		return {}
	return SHIP_STATS.evaluate(entries, state.catalog if state != null else null)


static func _signed_int(value: int) -> String:
	return ("+%d" % value) if value > 0 else str(value)


static func _signed_float(value: float) -> String:
	if value > 0.01:
		return "+%.1f" % value
	if value < -0.01:
		return "%.1f" % value
	return "0.0"


static func compare(state: ShipState, slot_a: int, slot_b: int) -> Dictionary:
	## Compare deux emplacements avec `ShipStats.evaluate` et retourne les écarts
	## signés de B par rapport à A.
	if state == null:
		return {"ok": false, "code": "no_state"}
	if not _valid_slot(slot_a) or not _valid_slot(slot_b):
		return {"ok": false, "code": "invalid_slot"}
	if slot_a == slot_b:
		return {"ok": false, "code": "same_slot"}
	if is_empty_slot(state, slot_a) or is_empty_slot(state, slot_b):
		return {"ok": false, "code": "empty_slot"}
	var stats_a := stats_for_slot(state, slot_a)
	var stats_b := stats_for_slot(state, slot_b)
	if stats_a.is_empty() or stats_b.is_empty():
		return {"ok": false, "code": "empty_slot"}
	var deltas := {
		"dps": float(stats_b.get("dps", 0.0)) - float(stats_a.get("dps", 0.0)),
		"resistance": int(stats_b.get("resistance", 0)) - int(stats_a.get("resistance", 0)),
		"shield": int(stats_b.get("shield", 0)) - int(stats_a.get("shield", 0)),
		"speedPercent": int(stats_b.get("speedPercent", 100)) - int(stats_a.get("speedPercent", 100)),
		"power": int(stats_b.get("power", 0)) - int(stats_a.get("power", 0)),
		"range": int(round(float(stats_b.get("range", 0.0)) - float(stats_a.get("range", 0.0)))),
	}
	var changed := false
	for key in deltas.keys():
		var delta := float(deltas[key])
		if absf(delta) > 0.0001:
			changed = true
			break
	return {
		"ok": true,
		"a": {"slot": slot_a, "name": slot_name(state, slot_a), "stats": stats_a},
		"b": {"slot": slot_b, "name": slot_name(state, slot_b), "stats": stats_b},
		"deltas": deltas,
		"changed": changed,
	}


static func apply_slot(state: ShipState, slot: int) -> Dictionary:
	## Charge un emplacement sur une copie de travail puis adopte l'état obtenu.
	## Refuse sans rien modifier si un module a disparu, si une case n'est plus
	## libre/débloquée ou si le vaisseau résultant n'est plus valide.
	if state == null:
		return {"ok": false, "code": "no_state"}
	if not _valid_slot(slot):
		return {"ok": false, "code": "invalid_slot", "slot": slot}
	if is_empty_slot(state, slot):
		return {"ok": false, "code": "empty_slot", "slot": slot}
	var value: Dictionary = state.ship_configs[slot]
	var snapshot_modules: Array = value.get("modules", [])
	var candidate := ShipState.new(state.catalog)
	if not candidate.from_dict(state.to_dict()):
		return {"ok": false, "code": "candidate_invalid", "slot": slot}
	candidate.grid.clear()
	for raw in candidate.modules.values():
		var stored := raw as ShipModule
		if stored == null:
			continue
		stored.location = "store"
		stored.cell = Vector2i(-1, -1)
		stored.rotation = 0
	var placed: Dictionary = {}
	for raw_module in snapshot_modules:
		var cleaned := _clean_module(raw_module)
		if cleaned.is_empty():
			return {"ok": false, "code": "invalid_snapshot", "slot": slot}
		var module_id := str(cleaned["id"])
		if placed.has(module_id):
			return {"ok": false, "code": "invalid_snapshot", "slot": slot}
		var module := candidate.get_module(module_id)
		if module == null or module.type_id != int(cleaned["type_id"]):
			return {"ok": false, "code": "missing_module", "slot": slot,
				"module": module_id}
		var cell_array: Array = cleaned["cell"]
		var cell := Vector2i(int(cell_array[0]), int(cell_array[1]))
		if not candidate.cell_is_unlocked(cell):
			return {"ok": false, "code": "locked", "slot": slot, "module": module_id}
		var rotation := int(cleaned["rotation"])
		var placed_result := candidate.grid.place(module.id, cell, module.footprint,
			rotation, module.allowed_rotations)
		if not bool(placed_result.get("ok", false)):
			return {"ok": false, "code": str(placed_result.get("code", "placement")),
				"slot": slot, "module": module_id}
		module.location = "ship"
		module.cell = cell
		module.rotation = int(placed_result.get("rotation", rotation))
		placed[module_id] = true
	var valid := candidate.validate_ship()
	if not bool(valid.get("ok", false)):
		return {"ok": false, "code": str(valid.get("code", "invalid")), "slot": slot}
	var entries := SHIP_STATS.entries_for_ship(candidate)
	if entries.size() != snapshot_modules.size() or entries.size() != placed.size():
		return {"ok": false, "code": "invalid_snapshot", "slot": slot}
	for entry in entries:
		if not placed.has(str((entry as Dictionary).get("id", ""))):
			return {"ok": false, "code": "invalid_snapshot", "slot": slot}
	state._adopt(candidate)
	return {"ok": true, "slot": slot, "modules": placed.size(),
		"entries": entries.size()}


static func delta_texts(deltas: Dictionary) -> Dictionary:
	## Valeurs signées prêtes à afficher pour les six écarts suivis par le hangar.
	return {
		"dps": _signed_float(float(deltas.get("dps", 0.0))),
		"resistance": _signed_int(int(deltas.get("resistance", 0))),
		"shield": _signed_int(int(deltas.get("shield", 0))),
		"speedPercent": _signed_int(int(deltas.get("speedPercent", 0))) + "%",
		"power": _signed_int(int(deltas.get("power", 0))),
		"range": _signed_int(int(deltas.get("range", 0))),
	}
