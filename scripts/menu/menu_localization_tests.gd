extends "res://scripts/menu/menu_layout_tests.gd"


func _localization_pattern(value: String) -> String:
	var out := "(?s)"
	var index := 0
	var length := value.length()
	while index < length:
		var ch := value[index]
		if ch == "%":
			if index + 1 < length and value[index + 1] == "%":
				out += "%"
				index += 2
				continue
			var probe := index + 1
			while probe < length and ((value[probe] >= "0" and value[probe] <= "9") or value[probe] == "."):
				probe += 1
			if probe < length and (value[probe] == "d" or value[probe] == "s" or value[probe] == "f"):
				out += ".+"
				index = probe + 1
				continue
		if (String.chr(92) + "^$.|?*+()[]{}").contains(ch):
			out += String.chr(92) + ch
		else:
			out += ch
		index += 1
	return out


func _is_word_char(ch: String) -> bool:
	if ch.is_empty():
		return false
	var code := ch.unicode_at(0)
	if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
		return true
	if code >= 0xC0 and code <= 0x24F and code != 0xD7 and code != 0xF7:
		return true
	return code >= 0x400 and code <= 0x4FF


func _text_boundaries_ok(item: String, start: int, end: int) -> bool:
	if start < 0 or end <= start or end > item.length():
		return false
	if start > 0 and _is_word_char(item[start - 1]) and _is_word_char(item[start]):
		return false
	if end < item.length() and _is_word_char(item[end - 1]) and _is_word_char(item[end]):
		return false
	return true


func _contains_bounded_text(item: String, value: String) -> bool:
	if value.is_empty():
		return true
	var start := item.find(value)
	while start >= 0:
		if _text_boundaries_ok(item, start, start + value.length()):
			return true
		start = item.find(value, start + 1)
	return false


func _regex_match_bounded(item: String, regex: RegEx) -> bool:
	var offset := 0
	while offset <= item.length():
		var match := regex.search(item, offset)
		if match == null:
			return false
		var start := match.get_start()
		var end := match.get_end()
		if _text_boundaries_ok(item, start, end):
			return true
		offset = maxi(start + 1, offset + 1)
	return false


func _audit_missing_keys(result: Dictionary) -> Array:
	var unique := {}
	for screen_name in AUDIT_SCREENS:
		var entry: Dictionary = result.get(screen_name, {})
		for item in entry.get("texts", []):
			unique[str(item)] = true
	var missing: Array = []
	for key_value in DataStore.ui_text_keys():
		var key := str(key_value)
		var value := DataStore.get_text(key, "default")
		if value.is_empty():
			continue
		var found := false
		if not value.contains("%"):
			for item in unique.keys():
				if _contains_bounded_text(str(item), value):
					found = true
					break
		else:
			var regex := RegEx.new()
			regex.compile(_localization_pattern(value))
			for item in unique.keys():
				if _regex_match_bounded(str(item), regex):
					found = true
					break
		if not found:
			missing.append(key)
	return missing


func _audit_record(result: Dictionary, screen_name: String, canvas) -> void:
	var entry: Dictionary = result.get(screen_name, {"errors": [], "texts": []})
	canvas.finalize()
	for error in canvas.errors:
		entry["errors"].append(str(error))
	for text in canvas.texts:
		entry["texts"].append(str(text))
	result[screen_name] = entry


func _audit_fail(result: Dictionary, screen_name: String, message: String) -> void:
	var entry: Dictionary = result.get(screen_name, {"errors": [], "texts": []})
	entry["errors"].append(message)
	result[screen_name] = entry


func _audit_localized_screens() -> Dictionary:
	var result := {}
	_audit_shop(result)
	_audit_records(result)
	_audit_menu(result)
	_audit_trophies(result)
	_audit_hud(result)
	_audit_victory(result)
	_audit_faille_hud(result)
	_audit_faille_boss(result)
	_audit_faille_end(result)
	_audit_farm_portal(result)
	_audit_pause(result)
	_audit_language_select(result)
	_audit_craft_overlay(result)
	_audit_details_error(result)
	_audit_hangar(result)
	_audit_settings(result)
	return result


func _audit_language_select(result: Dictionary) -> void:
	var state := ShipState.create_default()
	var screen := _instantiate("language_select", state)
	if screen == null:
		_audit_fail(result, "langue", "scène de langue absente")
		return
	var canvas = _audit_new("langue")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	screen.set("draw_target", null)
	_audit_record(result, "langue", canvas)
	_release(screen)


func _audit_craft_overlay(result: Dictionary) -> void:
	var state := _audit_state()
	state.engineers = 4
	state.crystals_r = 2
	state.crystals_g = 2
	state.crystals_b = 2
	var overlay = CraftOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	overlay.set_state(state)
	overlay.add("R")
	overlay.add("G")
	overlay.add("B")
	var skin := preload("res://scripts/craft/craft_skin.gd")
	var craft_geom := preload("res://scripts/craft/craft_geometry.gd")
	var shadow_alphas: Array = [0.95, craft_geom.COUNTER_ALPHA_ALERT,
		craft_geom.COUNTER_ALPHA_IDLE]
	var canvas = _audit_new("atelier/description")
	_audit_ignore_craft_shadows(canvas, craft_geom, shadow_alphas)
	skin.draw(canvas, state, overlay.preview_module(),
		overlay.call("_remaining_values"), overlay.call("_allocated_values"),
		overlay.total(), 0.0, overlay.call("_error_text"),
		overlay.get("_fly_texts"), "", Vector2.ZERO, Vector2.ZERO, Rect2())
	_audit_record(result, "atelier", canvas)
	var craft_result: Dictionary = overlay.craft()
	var success = _audit_new("atelier/succes")
	_audit_ignore_craft_shadows(success, craft_geom, shadow_alphas)
	skin.draw(success, overlay.state, overlay.preview_module(),
		overlay.call("_remaining_values"), overlay.call("_allocated_values"),
		overlay.total(), 0.0, overlay.call("_error_text"),
		overlay.get("_fly_texts"), "", Vector2.ZERO, Vector2.ZERO, Rect2())
	_audit_record(result, "atelier", success)
	if not bool(craft_result.get("ok", false)):
		_audit_fail(result, "atelier", "fabrication d'audit refusée")
	overlay.get("_fly_texts").clear()
	overlay.call("_activate", "shop:G")
	var unavailable = _audit_new("atelier/boutique")
	_audit_ignore_craft_shadows(unavailable, craft_geom, shadow_alphas)
	skin.draw(unavailable, overlay.state, overlay.preview_module(),
		overlay.call("_remaining_values"), overlay.call("_allocated_values"),
		overlay.total(), 0.0, overlay.call("_error_text"),
		overlay.get("_fly_texts"), "", Vector2.ZERO, Vector2.ZERO, Rect2())
	_audit_record(result, "atelier", unavailable)
	overlay.free()
	# Confirmation avant fabrication et comparaison avec un module fabriqué
	# possédé : dessinées par le vrai skin dans la langue courante.
	var confirm_state := _audit_state()
	confirm_state.engineers = 8
	confirm_state.crystals_r = 2
	confirm_state.crystals_g = 2
	confirm_state.crystals_b = 2
	confirm_state.craft_module(2, 2, 2)
	confirm_state.engineers = 4
	confirm_state.crystals_r = 2
	confirm_state.crystals_g = 2
	confirm_state.crystals_b = 2
	var confirm_overlay = CraftOverlay.new()
	confirm_overlay.size = Vector2(App.STAGE_SIZE)
	confirm_overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	confirm_overlay.set_state(confirm_state)
	confirm_overlay.add("R")
	confirm_overlay.add("G")
	confirm_overlay.add("B")
	confirm_overlay.call("_request_craft")
	var dialog = _audit_new("atelier/confirmation")
	_audit_ignore_craft_shadows(dialog, craft_geom, shadow_alphas)
	skin.draw(dialog, confirm_state, confirm_overlay.preview_module(),
		confirm_overlay.call("_remaining_values"), confirm_overlay.call("_allocated_values"),
		confirm_overlay.total(), 0.0, confirm_overlay.call("_error_text"),
		confirm_overlay.get("_fly_texts"), "",
		confirm_overlay.get("layout_offset"), confirm_overlay.get("right_offset"),
		Rect2(), "", Rect2(), false, confirm_overlay.preview_comparison(),
		confirm_overlay.confirm_open(), "yes", "",
		confirm_overlay.confirm_title_text(), confirm_overlay.confirm_text_value(),
		confirm_overlay.get("_craft_fx_timer"), confirm_overlay.get("stage_size"))
	_audit_record(result, "atelier", dialog)
	var craft_fx = _audit_new("atelier/eclats")
	_audit_ignore_craft_shadows(craft_fx, craft_geom, shadow_alphas)
	skin.draw(craft_fx, confirm_state, confirm_overlay.preview_module(),
		confirm_overlay.call("_remaining_values"), confirm_overlay.call("_allocated_values"),
		confirm_overlay.total(), 0.0, confirm_overlay.call("_error_text"),
		confirm_overlay.get("_fly_texts"), "",
		confirm_overlay.get("layout_offset"), confirm_overlay.get("right_offset"),
		Rect2(), "", Rect2(), false, {}, false, "", "", "", "", 0.3,
		confirm_overlay.get("stage_size"))
	_audit_record(result, "atelier", craft_fx)
	confirm_overlay.free()


func _audit_ignore_craft_shadows(canvas, craft_geom, alphas: Array) -> void:
	for alpha in alphas:
		canvas.ignore_color(Color(craft_geom.COUNTER_SHADOW.r, craft_geom.COUNTER_SHADOW.g,
			craft_geom.COUNTER_SHADOW.b, craft_geom.COUNTER_SHADOW.a * float(alpha)))
	canvas.ignore_color(craft_geom.FLY_SHADOW)


func _audit_details_error(result: Dictionary) -> void:
	var skin := preload("res://scripts/menu/details_skin.gd")
	var canvas = _audit_new("details")
	skin.draw(canvas, {
		"ok": false,
		"error": "base d'ennemis indisponible",
		"name": "Kepler",
		"danger": 2,
		"video": "vid_01",
		"pilots": 0,
		"engineers": 0,
	}, "", DETAILS_GEOMETRY.back_rect(), DETAILS_GEOMETRY.icon_rect())
	_audit_record(result, "details", canvas)
	# Aperçu éditeur du panneau de victoire (mêmes textes que le jeu).
	var preview_script := preload("res://scripts/game/game_win_panel_layout.gd")
	var preview = preview_script.new()
	preview.size = Vector2(App.STAGE_SIZE)
	var win_canvas = _audit_new("victoire_editeur")
	preview.draw_target = win_canvas
	preview.call("_draw")
	preview.draw_target = null
	preview.free()
	_audit_record(result, "victoire", win_canvas)


func _audit_settings(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("settings", state)
	if screen == null:
		_audit_fail(result, "reglages", "scène réglages absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "reglages", "overlay réglages absent")
		_release(screen)
		return
	var layout: Dictionary = overlay.call("_layout_dict")
	var canvas = _audit_new("reglages")
	SETTINGS_SKIN.draw(canvas, "", "", 0.0, false, Localizer.label(), layout)
	_audit_record(result, "reglages", canvas)
	for entry in [["UI_SETTINGS_EXPORT_OK", true], ["UI_SETTINGS_IMPORT_OK", true],
			["UI_SETTINGS_IMPORT_ERR", false]]:
		var status_canvas = _audit_new("reglages/etat")
		SETTINGS_SKIN.draw(status_canvas, "", "", 0.0, false, Localizer.label(),
			layout, DataStore.get_text(str(entry[0]), "default"), bool(entry[1]))
		_audit_record(result, "reglages", status_canvas)
	var confirm_canvas = _audit_new("reglages/import-confirmation")
	SETTINGS_SKIN.draw(confirm_canvas, "", "", 0.0, true, Localizer.label(),
		layout, "", true, true)
	_audit_record(result, "reglages", confirm_canvas)
	_release(screen)


func _audit_hangar(result: Dictionary) -> void:
	## HUD du hangar : dessine les textes par les vrais peintres (`_hud_text`,
	## `_draw_panel`) dans le canevas strict, dans les trois langues. Chaque
	## catégorie a son canevas pour isoler les collisions utiles.
	var overlay = HangarOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var state := _audit_state()
	state.engineers = 4
	state.crystals = 100
	state.containers.append(0)
	overlay.set_state(state, "")
	var canvas = _audit_new("hangar/hud")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_top_bar")
	overlay.call("_draw_controls")
	overlay.call("_draw_containers")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Résumé du vaisseau sans sélection : DPS, puissance, résistance, bouclier,
	# vitesse et autonomie doivent tenir dans la fiche dans les trois langues.
	overlay.set_state(state, "")
	canvas = _audit_new("hangar/resume")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_description")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Bouton et pastille au niveau maximal.
	var max_state := _audit_state()
	max_state.engineers = 4
	max_state.ship_level = ShipState.MAX_SHIP_LEVEL
	overlay.set_state(max_state, "")
	canvas = _audit_new("hangar/max")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_top_bar")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Stock vide et stock rempli.
	var empty_overlay = HangarOverlay.new()
	empty_overlay.size = Vector2(App.STAGE_SIZE)
	empty_overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	empty_overlay.set_state(ShipState.new(ModuleCatalog.new()), "")
	canvas = _audit_new("hangar/stock-vide")
	empty_overlay.call("_draw_stock_panel", canvas)
	_audit_record(result, "hangar", canvas)
	empty_overlay.free()
	canvas = _audit_new("hangar/stock")
	overlay.call("_draw_stock_panel", canvas)
	_audit_record(result, "hangar", canvas)
	# Sans état : consigne de retrait et vente de base.
	overlay.set_state(null, "")
	canvas = _audit_new("hangar/sans-etat")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_description")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Fiches des modules : stats, badges, revente et blocage.
	var select_state := _audit_state()
	select_state.engineers = 4
	select_state.crystals = 100
	for value in select_state.get_store_modules():
		if (value as ShipModule).type_id == 10:
			select_state.place_from_store((value as ShipModule).id, Vector2i(3, 2))
			break
	var crafted := select_state.add_module(50, 2, "store", Vector2i(-1, -1), 0,
		{"R": 1, "G": 1, "B": 1})
	var special := select_state.add_module(55, 2, "store")
	var candidates: Array = []
	for value in select_state.get_ship_modules():
		candidates.append(value)
	for value in select_state.get_store_modules():
		candidates.append(value)
	if crafted != null:
		candidates.append(crafted)
	if special != null:
		candidates.append(special)
	var seen_types := {}
	for value in candidates:
		var module := value as ShipModule
		if module == null or seen_types.has(module.type_id):
			continue
		seen_types[module.type_id] = true
		overlay.set_state(select_state, module.id)
		canvas = _audit_new("hangar/module")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description")
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
	# Module du stock sélectionné : la ligne d'aide affiche l'écart réel de
	# statistiques avant installation (borné à la largeur de la fiche).
	for value in select_state.get_store_modules():
		var stock_module := value as ShipModule
		if stock_module == null or stock_module.type_id in [50, 55]:
			continue
		overlay.set_state(select_state, stock_module.id)
		canvas = _audit_new("hangar/apercu-installation")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description")
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
		break
	# Revente autorisée et glissement vers VENDRE.
	var sellable: ShipModule = null
	for value in select_state.get_ship_modules():
		var module := value as ShipModule
		if module != null and bool(select_state.sell_preview(module.id).get("ok", false)):
			sellable = module
			break
	if sellable != null:
		overlay.set_state(select_state, sellable.id)
		overlay.set("drag_id", sellable.id)
		overlay.set("drag_position", HangarOverlay.SELL_RECT.get_center())
		canvas = _audit_new("hangar/revente")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_sell_target", sellable, select_state.sell_preview(sellable.id))
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
		overlay.set_state(select_state, "")
	# Statuts, aides et erreurs : chaque message passe par la vraie ligne basse.
	var status_cases: Array = [
		"UI_HANGAR_INSTALLED", "UI_HANGAR_MOVED", "UI_HANGAR_MOVED_TO_STORE",
		"UI_HANGAR_SWAPPED", "UI_HANGAR_REMOVED", "UI_HANGAR_SELL_IMPOSSIBLE",
		"UI_HANGAR_REMOVE_IMPOSSIBLE", "UI_HANGAR_PLACEMENT_IMPOSSIBLE",
		"UI_HANGAR_OPEN_IMPOSSIBLE", "UI_HANGAR_UPGRADE_IMPOSSIBLE",
		"UI_HANGAR_CONTAINER_EMPTY", "UI_HANGAR_PORT_FULL",
		"UI_HANGAR_NO_UPGRADE", "UI_HANGAR_ERR_NOT_FOUND",
		"UI_HANGAR_ERR_ALREADY_ON_SHIP", "UI_HANGAR_ALREADY_IN_STOCK",
		"UI_HANGAR_ERR_SAME", "UI_HANGAR_ERR_BOTH_IN_STORE",
		"UI_HANGAR_ERR_INVALID_SLOT", "UI_HANGAR_ERR_INVALID_SHIP",
		"UI_HANGAR_ERR_ROTATION", "UI_HANGAR_ERR_ORIENTATION",
		"UI_HANGAR_ERR_FOOTPRINT", "UI_HANGAR_ERR_OUTSIDE",
		"UI_HANGAR_ERR_OCCUPIED", "UI_HANGAR_ERR_EMPTY_ID",
		"UI_HANGAR_ERR_NOT_ON_GRID", "UI_HANGAR_ERR_MODULE_IMPOSSIBLE",
		"UI_HANGAR_ERR_UPGRADE_MAX",
	]
	for key in status_cases:
		_audit_hangar_status(result, overlay, key,
			DataStore.get_text(key, "default"))
	var formatted_cases: Array = [
		["UI_HANGAR_SOLD", [12]],
		["UI_HANGAR_LAB_UNLOCKED", [4]],
		["UI_HANGAR_UPGRADE_DONE", [2, 80]],
		["UI_HANGAR_CONTAINER_MODULE", [12, 2]],
		["UI_HANGAR_CONTAINER_PORT", [24]],
		["UI_HANGAR_CONTAINER_ENGINEER", [5]],
		["UI_HANGAR_CONTAINER_OPENED", ["module"]],
		["UI_HANGAR_ERR_LOCKED", [24]],
		["UI_HANGAR_ERR_UPGRADE_CRYSTALS", [80]],
		["UI_HANGAR_UPGRADE_HINT", [1, 80]],
		["UI_HANGAR_UPGRADE_NO_CRYSTALS", [80]],
		["UI_HANGAR_LEVEL_RULE_HINT", [1, 80]],
		["UI_HANGAR_UPGRADE_MAX_HINT", [10]],
		["UI_HANGAR_LEVEL_MAX_HINT", [10]],
		["UI_HANGAR_UPGRADE_CTA_HINT", [80]],
		["UI_HANGAR_HINT_DRAG_SELL", [12]],
	]
	# Conseils de construction : les cinq messages passent par la vraie ligne basse.
	for advice_key in ["UI_ADVICE_NO_WEAPON", "UI_ADVICE_LOW_DPS", "UI_ADVICE_NO_SHIELD",
			"UI_ADVICE_LOW_FUEL", "UI_ADVICE_SYNERGY"]:
		_audit_hangar_status(result, overlay, advice_key,
			DataStore.get_text(advice_key, "default"))
	for entry in formatted_cases:
		var item: Array = entry
		_audit_hangar_status(result, overlay, str(item[0]),
			DataStore.get_text(str(item[0]), "default") % item[1])
	# Synergies de placement : les trois couples nom + description passent par
	# la vraie ligne basse, avec le format localisé à deux marqueurs.
	var synergy_keys: Array = [
		["UI_SYNERGY_FOCUSED_FIRE", "UI_SYNERGY_FOCUSED_FIRE_DESC"],
		["UI_SYNERGY_REACTOR_LINK", "UI_SYNERGY_REACTOR_LINK_DESC"],
		["UI_SYNERGY_SHIELD_NET", "UI_SYNERGY_SHIELD_NET_DESC"],
	]
	for pair in synergy_keys:
		var names: Array = pair
		var name_text := DataStore.get_text(str(names[0]), "default")
		var desc_text := DataStore.get_text(str(names[1]), "default")
		_audit_hangar_status(result, overlay, str(names[0]),
			DataStore.get_text("UI_HANGAR_SYNERGY_STATUS", "default") % [name_text, desc_text])
	# Configuration réelle avec synergies : le résumé et la fiche doivent tenir.
	var synergy_state := _audit_state()
	var extra_fuel := synergy_state.add_module(5, 1, "store")
	var rifle_a := synergy_state.add_module(10, 1, "store")
	var rifle_b := synergy_state.add_module(10, 1, "store")
	var shield_a := synergy_state.add_module(20, 1, "store")
	var shield_b := synergy_state.add_module(20, 1, "store")
	if extra_fuel != null:
		synergy_state.place_from_store(extra_fuel.id, Vector2i(2, 3), 0)
	if rifle_a != null:
		synergy_state.place_from_store(rifle_a.id, Vector2i(3, 3), 0)
	if rifle_b != null:
		synergy_state.place_from_store(rifle_b.id, Vector2i(3, 2), 0)
	if shield_a != null:
		synergy_state.place_from_store(shield_a.id, Vector2i(5, 2), 0)
	if shield_b != null:
		synergy_state.place_from_store(shield_b.id, Vector2i(5, 3), 0)
	overlay.set_state(synergy_state, "")
	canvas = _audit_new("hangar/synergies")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_ship_summary", canvas)
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	if rifle_a != null:
		overlay.set_state(synergy_state, rifle_a.id)
		canvas = _audit_new("hangar/synergie-module")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description")
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
	# Emplacement interdit pendant un glissement réel vers une case verrouillée.
	var forbidden_module: ShipModule = null
	for value in synergy_state.get_store_modules():
		forbidden_module = value as ShipModule
		if forbidden_module != null:
			break
	if forbidden_module != null:
		overlay.set_state(synergy_state, "")
		overlay.set("drag_id", forbidden_module.id)
		overlay.set("drag_position", overlay.call("cell_center", Vector2i(0, 0)))
		canvas = _audit_new("hangar/apercu-interdit")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description_hint", forbidden_module)
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
		overlay.set("drag_id", "")
	# Configurations : trois emplacements, comparaison A/B et statuts réels.
	overlay.set_state(_audit_state(), "")
	overlay.call("_toggle_configs")
	canvas = _audit_new("hangar/configs-vides")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_config_save", 0)
	var config_state: ShipState = overlay.get("state")
	var config_rifle: ShipModule = null
	for value in config_state.get_store_modules():
		var stored := value as ShipModule
		if stored != null and stored.type_id == 10:
			config_rifle = stored
			break
	if config_rifle != null:
		config_state.place_from_store(config_rifle.id, Vector2i(3, 2))
	overlay.call("_config_save", 1)
	canvas = _audit_new("hangar/configs-remplies")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_config_load", 0)
	canvas = _audit_new("hangar/configs-chargees")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_config_load", 2)
	canvas = _audit_new("hangar/configs-vide-erreur")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	var missing_modules: Array = (config_state.ship_configs[1] as Dictionary).get("modules", [])
	if not missing_modules.is_empty():
		(missing_modules[0] as Dictionary)["id"] = "module-disparu"
	overlay.call("_config_load", 1)
	canvas = _audit_new("hangar/configs-module-manquant")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	var invalid_config: Dictionary = (config_state.ship_configs[0] as Dictionary).duplicate(true)
	var invalid_modules: Array = invalid_config.get("modules", [])
	if not invalid_modules.is_empty():
		(invalid_modules[0] as Dictionary)["cell"] = [0, 0]
	config_state.ship_configs[2] = invalid_config
	overlay.call("_config_load", 2)
	canvas = _audit_new("hangar/configs-invalide")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_close_configs")
	overlay.free()


func _audit_hangar_status(result: Dictionary, overlay, key: String,
		text: String) -> void:
	overlay.set("_status_message", text)
	overlay.set("_status_error", true)
	var canvas = _audit_new("hangar/%s" % key)
	overlay.set("draw_target", canvas)
	overlay.call("_draw_description_hint", null)
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)


func _audit_shop(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("shop", state)
	if screen == null:
		_audit_fail(result, "boutique", "scène boutique absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "boutique", "overlay boutique absent")
		_release(screen)
		return
	var canvas = _audit_new("boutique")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "boutique", canvas)

	var view = _audit_new("boutique/cartes", ShopOverlay.SHOP_VIEW_RECT, false)
	overlay.call("_paint_shop", view)
	_audit_record(result, "boutique", view)

	var items: Array = overlay.get("items")
	for index in range(items.size()):
		if bool((items[index] as Dictionary).get("premium", false)):
			overlay.set("selected_index", index)
			canvas = _audit_new("boutique/premium")
			overlay.set("draw_target", canvas)
			overlay.call("_draw")
			overlay.set("draw_target", null)
			_audit_record(result, "boutique", canvas)
			break

	var inventory: Array = overlay.call("_inventory_modules")
	if not inventory.is_empty():
		overlay.set("selected_index", -1)
		overlay.set("_inventory_selected_id", (inventory[0] as ShipModule).id)
		canvas = _audit_new("boutique/inventaire")
		overlay.set("draw_target", canvas)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "boutique", canvas)
		overlay.set("_inventory_selected_id", "")

	for index in range(items.size()):
		overlay.set("selected_index", index)
		overlay.set("_inventory_selected_id", "")
		canvas = _audit_new("boutique/description")
		overlay.call("_draw_description", canvas)
		_audit_record(result, "boutique", canvas)
		canvas = _audit_new("boutique/carte")
		SHOP_SKIN.paint_card(canvas, items[index],
			Rect2(ShopOverlay.SHOP_VIEW_RECT.position + Vector2(2, 2),
			ShopOverlay.CARD_SIZE), false, false, ShopOverlay.SHOP_VIEW_RECT,
			ShopOverlay.CARD_SIZE, Vector2.ZERO, 1.0,
			Callable(overlay, "_draw_module_art_on"))
		_audit_record(result, "boutique", canvas)
	for module_value in inventory:
		var module := module_value as ShipModule
		overlay.set("selected_index", -1)
		overlay.set("_inventory_selected_id", module.id)
		canvas = _audit_new("boutique/module")
		overlay.call("_draw_inventory", canvas)
		overlay.call("_draw_description", canvas)
		overlay.call("_draw_trash", canvas)
		_audit_record(result, "boutique", canvas)
	overlay.set("selected_index", -1)
	overlay.set("_inventory_selected_id", "")
	canvas = _audit_new("boutique/description-vide")
	overlay.call("_draw_description", canvas)
	_audit_record(result, "boutique", canvas)
	for group in ["WEAPONS", "SERVICES", "PREMIUM"]:
		canvas = _audit_new("boutique/groupe")
		SHOP_SKIN.paint_group_header(canvas, group, 8.0, ShopOverlay.SHOP_VIEW_RECT,
			SHOP_GEOMETRY.COLUMNS)
		_audit_record(result, "boutique", canvas)
	if not items.is_empty():
		overlay.set("selected_index", 0)
		overlay.set("_drag_active", true)
		overlay.set("drag_index", 0)
		overlay.set("mouse_position", Vector2(520, 220))
		canvas = _audit_new("boutique/glisser-ecran")
		overlay.set("draw_target", canvas)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "boutique", canvas)
		overlay.set("_drag_active", false)
		overlay.set("drag_index", -1)
	state.crystals = 0
	overlay.call("set_state", state)
	canvas = _audit_new("boutique/sans-cristaux")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "boutique", canvas)
	state.crystals = 1234
	overlay.call("set_state", state)

	var toast_cases: Array = [
		[DataStore.get_text("UI_SHOP_BUY_IMPOSSIBLE", "default"), true],
		[DataStore.get_text("UI_SHOP_SELL_IMPOSSIBLE", "default"), true],
		[DataStore.get_text("UI_SHOP_PREMIUM_NO_IAP", "default"), true],
		[DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS", "default") % 9999, true],
		[DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS_SHORT", "default"), true],
		[DataStore.get_text("UI_SHOP_SOLD", "default") % 9999, false],
		[DataStore.get_text("UI_SHOP_DROP_IN_INVENTORY", "default"), true],
		[DataStore.get_text("UI_SHOP_DROP_IN_SELL", "default"), true],
	]
	if not items.is_empty():
		toast_cases.append([DataStore.get_text("UI_SHOP_BOUGHT", "default")
			% str((items[0] as Dictionary).get("shortName", "")), false])
	for toast_case in toast_cases:
		overlay.set("status", str(toast_case[0]))
		overlay.set("status_error", bool(toast_case[1]))
		overlay.set("_status_timer", 1.0)
		canvas = _audit_new("boutique/toast")
		overlay.call("_paint_toast", canvas)
		_audit_record(result, "boutique", canvas)
	overlay.set("status", "")
	overlay.set("status_error", false)
	overlay.set("_status_timer", 0.0)

	if not items.is_empty():
		overlay.set("_drag_active", true)
		overlay.set("drag_index", 0)
		overlay.set("mouse_position", Vector2(520, 220))
		canvas = _audit_new("boutique/glisser")
		overlay.call("_paint_drag", canvas)
		_audit_record(result, "boutique", canvas)
		overlay.set("_drag_active", false)
		overlay.set("drag_index", -1)
	if not inventory.is_empty():
		overlay.set("_inventory_drag_id", (inventory[0] as ShipModule).id)
		overlay.set("mouse_position", Vector2(520, 220))
		canvas = _audit_new("boutique/glisser-inventaire")
		overlay.call("_paint_drag", canvas)
		_audit_record(result, "boutique", canvas)
		overlay.set("_inventory_drag_id", "")
	# Aides de l'inventaire et du dépôt : leurs libellés restent dessinés par
	# les helpers réels, sur le même canevas strict, pour ne laisser aucune
	# clé EN/FR/RU hors contrôle.
	overlay.set("selected_index", -1)
	overlay.set("_inventory_selected_id", "")
	overlay.set("_inventory_drag_id", "")
	canvas = _audit_new("boutique/aide-inventaire")
	SHOP_SKIN.draw_inventory_hint(canvas, null, "", "", null)
	_audit_record(result, "boutique", canvas)
	canvas = _audit_new("boutique/aide-inventaire")
	SHOP_SKIN.draw_inventory_hint(canvas, null, "", "m1", null)
	_audit_record(result, "boutique", canvas)
	var panel_rect := Rect2(SHOP_GEOMETRY.MODULE_PANEL_RECT.position,
		SHOP_GEOMETRY.MODULE_PANEL_RECT.size)
	for item_value in items:
		var hint_item: Dictionary = item_value
		var hint := str(overlay.call("_drop_hint", int(hint_item.get("index", -1))))
		canvas = _audit_new("boutique/aide-depot")
		SHOP_SKIN.draw_module_hint(canvas, hint, panel_rect)
		_audit_record(result, "boutique", canvas)
	var repli := DataStore.validation_reason({"code": "autre"})
	canvas = _audit_new("boutique/aide-repli")
	SHOP_SKIN.draw_module_hint(canvas, repli, panel_rect)
	_audit_record(result, "boutique", canvas)
	# Module premium possédé : description et zone VENDRE refusent la revente.
	var premium_module := state.add_module(36, 1, "store")
	if premium_module != null:
		overlay.call("set_state", state)
		overlay.set("selected_index", -1)
		overlay.set("_inventory_selected_id", premium_module.id)
		overlay.set("_inventory_drag_id", "")
		canvas = _audit_new("boutique/premium-inventaire")
		overlay.set("draw_target", canvas)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "boutique", canvas)
		overlay.set("_inventory_selected_id", "")
	# Glissement d'un module vendable : la zone VENDRE invite à relâcher.
	var refreshed_inventory: Array = overlay.call("_inventory_modules")
	for module_value in refreshed_inventory:
		var sellable := module_value as ShipModule
		if sellable != null and bool(state.sell_preview(sellable.id).get("ok", false)):
			overlay.set("_inventory_selected_id", "")
			overlay.set("_inventory_drag_id", sellable.id)
			canvas = _audit_new("boutique/relacher-vente")
			overlay.set("draw_target", canvas)
			overlay.call("_draw")
			overlay.set("draw_target", null)
			_audit_record(result, "boutique", canvas)
			break
	overlay.set("_inventory_drag_id", "")
	overlay.set("_inventory_selected_id", "")
	# Revente d'un identifiant absent : le message d'erreur réel est dessiné.
	overlay.call("_sell_module", "absent-audit")
	canvas = _audit_new("boutique/toast-introuvable")
	overlay.call("_paint_toast", canvas)
	_audit_record(result, "boutique", canvas)
	overlay.set("status", "")
	overlay.set("status_error", false)
	overlay.set("_status_timer", 0.0)
	# Fiche avec comparaison : module de niveau supérieur déjà possédé.
	var compare_state := _audit_state()
	var compare_high := compare_state.add_module(10, 2, "store")
	if compare_high != null:
		overlay.call("set_state", compare_state)
		var compare_items: Array = overlay.get("items")
		for index in range(compare_items.size()):
			var candidate: Dictionary = compare_items[index]
			if int(candidate.get("type", -1)) == 10 and int(candidate.get("level", 1)) == 1:
				overlay.set("selected_index", index)
				overlay.set("_inventory_selected_id", "")
				canvas = _audit_new("boutique/comparaison")
				overlay.set("draw_target", canvas)
				overlay.call("_draw")
				overlay.set("draw_target", null)
				_audit_record(result, "boutique", canvas)
				break
		# Confirmations d'achat et de vente : voile, panneau et boutons YES/NO.
		# Chaque article achetable et chaque module vendable est dessiné pour
		# vérifier que la question tient (deux lignes au besoin).
		for index in range(compare_items.size()):
			var buy_candidate: Dictionary = compare_items[index]
			if bool(buy_candidate.get("premium", false)) \
					or compare_state.crystals < int(buy_candidate.get("price", 0)):
				continue
			overlay.call("_request_purchase", index)
			canvas = _audit_new("boutique/confirmation-achat")
			overlay.call("_paint_overlay", canvas)
			_audit_record(result, "boutique", canvas)
			overlay.call("_cancel_confirm")
		var confirm_inventory: Array = overlay.call("_inventory_modules")
		for module_value in confirm_inventory:
			var sell_candidate := module_value as ShipModule
			if sell_candidate != null and bool(compare_state.sell_preview(sell_candidate.id).get("ok", false)):
				overlay.call("_request_sell", sell_candidate.id)
				canvas = _audit_new("boutique/confirmation-vente")
				overlay.call("_paint_overlay", canvas)
				_audit_record(result, "boutique", canvas)
				overlay.call("_cancel_confirm")
		# Éclats actifs (achat et vente) : les primitives réelles passent aussi
		# par le canevas strict.
		overlay.set("_success_index", 0)
		overlay.set("_success_timer", 0.35)
		overlay.set("_sell_fx_timer", 0.3)
		canvas = _audit_new("boutique/eclats")
		overlay.call("_paint_overlay", canvas)
		_audit_record(result, "boutique", canvas)
		overlay.set("_success_timer", 0.0)
		overlay.set("_success_index", -1)
		overlay.set("_sell_fx_timer", 0.0)
		overlay.call("set_state", state)
	_release(screen)


func _audit_records(result: Dictionary) -> void:
	var state := _audit_history_state()
	var screen := _instantiate("records", state)
	if screen == null:
		_audit_fail(result, "records", "scène records absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "records", "overlay records absent")
		_release(screen)
		return
	var canvas = _audit_new("records")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "records", canvas)
	# Panneau d'historique ouvert : page 1 puis page 2, pour couvrir tous les
	# libellés d'opération et les trois devises colorées dans chaque langue.
	overlay.call("_open_history")
	var page_one = _audit_new("records/historique")
	overlay.set("draw_target", page_one)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "records", page_one)
	if bool(overlay.call("_turn_history_page", 1)):
		var page_two = _audit_new("records/historique-page-2")
		overlay.set("draw_target", page_two)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "records", page_two)
	_release(screen)


func _audit_menu(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_audit_fail(result, "menu", "scène menu absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "menu", "overlay menu absent")
		_release(screen)
		return
	# Le menu est dessiné par le vrai skin et contrôlé comme les autres textes.
	# L'ombre du logo (copie décalée du même texte) est ignorée par sa couleur.
	var canvas = _audit_new("menu")
	canvas.ignore_color(MAIN_MENU_GEOMETRY.LOGO_SHADOW_COLOR)
	MAIN_MENU_SKIN.draw(canvas, state, "", "",
		overlay.call("_all_rects"), overlay.get("stage_size"))
	_audit_record(result, "menu", canvas)
	var notice = _audit_new("menu/notice")
	notice.ignore_color(MAIN_MENU_GEOMETRY.LOGO_SHADOW_COLOR)
	MAIN_MENU_SKIN.draw(notice, state, "",
		DataStore.get_text("UI_MENU_SAVE_CORRUPT", "default"),
		overlay.call("_all_rects"), overlay.get("stage_size"))
	_audit_record(result, "menu", notice)
	_release(screen)


func _audit_trophies(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("trophies", state)
	if screen == null:
		_audit_fail(result, "trophees", "scène trophées absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "trophees", "overlay trophées absent")
		_release(screen)
		return
	# Sans trophée obtenu : le texte d'invite est dessiné. Défilement au
	# maximum pour que les cinq cartes restent dans le cadre 820 x 480.
	overlay.call("set_scroll", 218.0)
	var canvas = _audit_new("trophees")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "trophees", canvas)
	# Avec un trophée sélectionné : titre et description du panneau.
	state.give_achievement("WINNER")
	overlay.call("set_state", state)
	overlay.call("set_scroll", 218.0)
	canvas = _audit_new("trophees/description")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "trophees", canvas)
	_release(screen)


func _audit_hud(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup(_audit_state(), 0, 0, true):
		_audit_fail(result, "hud", "setup campagne échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	controller.state.time_frames = 300
	controller.enemies.wave_banner = DataStore.get_text("UI_HUD_WAVE", "default") % 12
	controller.enemies.wave_banner_frames = 120
	ui.set("_fuel_alert_timer", 1.5)
	var canvas = _audit_new("hud")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "hud", canvas)
	var wave_centered := false
	for record_value in canvas.records:
		var record: Dictionary = record_value
		if str(record.get("text", "")) == str(controller.enemies.wave_banner):
			var raw: Rect2 = record.get("raw", Rect2())
			wave_centered = absf(raw.get_center().x - App.STAGE_SIZE.x * 0.5) <= 2.0
	if not wave_centered:
		_audit_fail(result, "hud", "bandeau de vague non centré (centre attendu 410)")
	ui.free()
	controller.cleanup()
	# Variantes d'environnement : bandeau, annonce et états des trois
	# environnements, dessinés par le vrai `GameUI._draw()` dans les trois
	# langues. Chaque variante a son canevas strict ; les textes sont
	# regroupés sous « hud » pour la couverture des clés.
	_audit_hud_environment(result, 3, "hud/asteroides", 30,
		func(env: LevelEnvironment, camera: Vector2) -> void:
			env.asteroid_phase = "telegraph"
			env.asteroid_telegraph = {"lane_y": camera.y + 240.0,
				"direction": 1.0, "count": 2})
	_audit_hud_environment(result, 3, "hud/asteroides_actifs", 300,
		func(env: LevelEnvironment, camera: Vector2) -> void:
			env.asteroid_phase = "wait"
			env.asteroids = [{"position": Vector2(410.0, camera.y + 240.0)}])
	_audit_hud_environment(result, 4, "hud/turbulence_annonce", 30,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "warning"
			env.turbulence_direction = Vector2.RIGHT)
	_audit_hud_environment(result, 4, "hud/turbulence_rafale", 60,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "gust"
			env.turbulence_direction = Vector2.RIGHT)
	_audit_hud_environment(result, 4, "hud/turbulence_calme", 300,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "calm")
	_audit_hud_environment(result, 5, "hud/gravite", 30,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.gravity_in_field = true
			env.gravity_field_index = 0)


func _audit_hud_environment(result: Dictionary, level_x: int, label: String,
		frames: int, configure: Callable) -> void:
	var controller := GameController.new()
	if not controller.setup(_audit_state(), level_x, 0, true):
		_audit_fail(result, "hud",
			"%s : setup campagne échoué : %s" % [label, controller.level.error])
		controller.cleanup()
		return
	var env := controller.level_environment
	env.frames = frames
	configure.call(env, controller.camera)
	controller.state.time_frames = frames
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	var canvas = _audit_new(label)
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "hud", canvas)
	ui.free()
	controller.cleanup()


func _audit_draw_victory(result: Dictionary, ui: GameUI, label: String) -> void:
	var canvas = _audit_new(label)
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "victoire", canvas)


func _audit_base_pending(options: Array, include_grabber: bool = true) -> Dictionary:
	var pending := {
		"levelX": 0, "levelY": 0, "returnRoute": "hangar",
		"crystals": 25, "baseCrystals": 18, "performanceBonus": 5,
		"bossBonus": 2, "bossStages": 3, "crystalsBefore": 1200,
		"lootCrystals": 4, "modulesAlive": 4, "modulesTotal": 5,
		"stored": 12, "options": options.duplicate(true),
	}
	pending["grabber"] = 2 if include_grabber else 0
	return pending


func _audit_restore_report_telemetry(state: GameState) -> void:
	state.time_frames = 3000
	state.damage_dealt = 86
	state.damage_received = 14
	state.shots_fired = 12
	state.shots_hit = 8
	state.enemies_destroyed = 4
	state.damage_by_weapon = {
		"10": {"damage": 54, "hits": 6}, "15": {"damage": 32, "hits": 2},
	}
	state.battle_report = {}


func _audit_victory(result: Dictionary) -> void:
	var state := _audit_state()
	state.crystals = 1204
	var options := [{"type": 10, "level": 2}, {"type": 30, "level": 1}]
	state.pending_reward = _audit_base_pending(options)
	var controller := GameController.new()
	if not controller.setup(state, 0, 0, true):
		_audit_fail(result, "victoire", "setup campagne échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	controller.state.level_number = 3
	controller.state.reward_crystals = 25
	controller.state.boss_reward_bonus = 2
	controller.environment.resources_stored = 12
	_audit_restore_report_telemetry(controller.state)
	if not controller.state.win():
		controller.state.phase = GameState.Phase.WON
	## Le panneau de victoire passe par le vrai `GameUI._draw()` : HUD, animation
	## et panneau de fin sont ainsi mesurés ensemble sur le canevas strict.
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	ui.set_render_mode(true)
	ui.set_win_preview_time(1.5)
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire")
	## Cartes : deux options disponibles, l'une sélectionnée, l'autre normale.
	ui.set_reward_selection(1)
	_audit_draw_victory(result, ui, "victoire/selection-seconde")
	var error_text := DataStore.get_text("UI_WIN_REWARD_FAILED", "default") % DataStore.get_text("UI_WIN_ERR_MISSING_CATALOG", "default")
	ui.set_reward_selection(0)
	ui.set_reward_error(error_text)
	_audit_draw_victory(result, ui, "victoire/erreur")
	## Une seule option : une seule carte sélectionnable, en haut.
	ui.set_reward_options([options[0]])
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/unique")
	ui.set_reward_error(DataStore.get_text("UI_WIN_SAVE_FAILED", "default"))
	_audit_draw_victory(result, ui, "victoire/sauvegarde")
	## Statistiques avant/après avec projectiles (Riffle niveau 1 -> 4).
	ui.set_reward_options([{"type": 10, "level": 4}])
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/projectiles")
	ui.set_reward_error(DataStore.get_text("UI_WIN_REWARD_FAILED", "default") % DataStore.get_text("UI_WIN_ERR_INVALID_AWARD", "default"))
	_audit_draw_victory(result, ui, "victoire/erreur-invalide")
	ui.set_reward_error(DataStore.get_text("UI_WIN_REWARD_REQUIRED", "default"))
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/recompense-requise")
	## Mission gagnée sans dégâts et sans tir : précision « N/A ».
	state.crystals = 1204
	state.pending_reward = _audit_base_pending(options, false)
	controller.state.reward_crystals = 25
	controller.state.boss_reward_bonus = 0
	controller.state.time_frames = 1800
	controller.state.damage_dealt = 0
	controller.state.damage_received = 0
	controller.state.shots_fired = 0
	controller.state.shots_hit = 0
	controller.state.enemies_destroyed = 0
	controller.state.damage_by_weapon = {}
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/sans-tir")
	## Grosse récompense et nombreuses éliminations : les grands nombres
	## restent dans leurs tuiles et leurs lignes.
	state.crystals = 4999
	state.pending_reward = {
		"levelX": 0, "levelY": 0, "returnRoute": "hangar",
		"crystals": 2500, "baseCrystals": 2400, "performanceBonus": 60,
		"bossBonus": 40, "bossStages": 3, "crystalsBefore": 4999,
		"lootCrystals": 1, "modulesAlive": 5, "modulesTotal": 5,
		"stored": 1234, "grabber": 0, "options": options.duplicate(true),
	}
	controller.state.reward_crystals = 2500
	controller.state.boss_reward_bonus = 40
	controller.state.time_frames = 360000
	controller.state.damage_dealt = 987654
	controller.state.damage_received = 12345
	controller.state.shots_fired = 9999
	controller.state.shots_hit = 9999
	controller.state.enemies_destroyed = 9999
	controller.state.damage_by_weapon = {"10": {"damage": 987654, "hits": 9999}}
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/grosse-recompense")
	## Amélioration trop chère : sélectionnable (déblocage gratuit), solde
	## insuffisant pour l'achat ensuite.
	state.crystals = 0
	state.pending_reward = {}
	controller.state.reward_crystals = 0
	controller.state.boss_reward_bonus = 0
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/trop-chere")
	## Déjà possédée (Riffle niveau 1) : carte non sélectionnable, bouton
	## CONTINUER, récompense conservée.
	ui.set_reward_options([{"type": 10, "level": 1}])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/proprietaire")
	## Absente du catalogue : état indisponible distinct.
	ui.set_reward_options([{"type": 9999, "level": 1}])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/indisponible")
	## Aucune amélioration proposée : encart dédié et continuation.
	ui.set_reward_options([])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/aucune")
	## Défaite : rapport, message et bouton de retour au hangar.
	controller.state.phase = GameState.Phase.LOST
	controller.state.battle_report = {}
	ui.set_reward_options([])
	ui.set_reward_selection(-1)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/défaite")
	ui.free()
	controller.cleanup()


func _audit_faille_hud(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 4242):
		_audit_fail(result, "faille_hud", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var farm: FarmRun = controller.enemies.farm
	if farm == null:
		_audit_fail(result, "faille_hud", "directeur de Faille absent")
		controller.cleanup()
		return
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	farm.phase = "prep"
	farm.wave = 0
	farm.timer = 300.0
	farm.combo = 0
	farm.pending_crystals = 0
	farm.risk_bonus = 0
	controller.enemies.wave_banner = ""
	controller.enemies.wave_banner_frames = 0
	var canvas = _audit_new("faille_hud/prep")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	farm.phase = "intermission"
	farm.wave = 5
	farm.combo = 3
	farm.pending_crystals = 8
	farm.risk_bonus = 0
	ui.set_farm_confirm(false)
	canvas = _audit_new("faille_hud/intermission")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	farm.phase = "active"
	farm.wave = 12
	farm.combo = 13
	farm.pending_crystals = 345
	farm.risk_bonus = 12
	controller.environment.crystals_collected = 67
	ui.set_farm_confirm(false)
	controller.projectiles.clear()
	controller.enemies.enemies.clear()
	controller.enemies.spies.clear()
	var camera := controller.camera
	var profile := {"id": "audit_alert", "bounds": 12.0, "hpBase": 1,
		"role": "alien", "size": 1}
	var above := EnemyAlien.new()
	above.setup_from_profile(profile, camera + Vector2(410, -30), 1)
	controller.enemies.enemies.append(above)
	var above_two := EnemyAlien.new()
	above_two.setup_from_profile(profile, camera + Vector2(500, -40), 1)
	controller.enemies.enemies.append(above_two)
	var right := EnemyAlien.new()
	right.setup_from_profile(profile, camera + Vector2(870, 120), 1)
	controller.enemies.enemies.append(right)
	var clipped := EnemyAlien.new()
	clipped.setup_from_profile(profile, camera + Vector2(-5, 250), 1)
	controller.enemies.enemies.append(clipped)
	var visible := EnemyAlien.new()
	visible.setup_from_profile(profile, camera + Vector2(410, 240), 1)
	controller.enemies.enemies.append(visible)
	var spy := EnemySpy.new()
	spy.setup_spy(profile, camera + Vector2(410, 520), 1, AS3Random.new(7))
	controller.enemies.spies.append(spy)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 270), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(860, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_test_bullet(
		camera + Vector2(-40, 200), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(410, 530), -PI / 2.0, 1, 0, null)
	controller.enemies.wave_banner = DataStore.get_text(
		"UI_FARM_BANNER_BOSS_CLEARED", "default") % [120, 12, 45]
	controller.enemies.wave_banner_frames = 120
	canvas = _audit_new("faille_hud/active")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	ui.set_farm_confirm(true)
	canvas = _audit_new("faille_hud/confirmation")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	var banners: Array = [
		DataStore.get_text("UI_FARM_BANNER_READY", "default"),
		DataStore.get_text("UI_FARM_BANNER_WAVE", "default") % 12,
		DataStore.get_text("UI_FARM_BANNER_BOSS_WAVE", "default") % 15,
		DataStore.get_text("UI_FARM_BANNER_BOSS_CLEARED", "default") % [120, 15, 45],
		DataStore.get_text("UI_FARM_BANNER_WAVE_CLEARED", "default") % [12, 45],
		DataStore.get_text("UI_FARM_BANNER_RISK_LOST", "default"),
		DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") \
			% DataStore.get_text("UI_FARM_ATTACK_NOVA", "default"),
		DataStore.get_text("UI_FARM_BANNER_BOSS_DEFEATED", "default") % 30,
		DataStore.get_text("UI_FARM_BOSS_BAR", "default") % 15,
		DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") 			% DataStore.get_text("UI_FARM_ATTACK_BARRAGE", "default"),
	]
	for banner_text in banners:
		controller.enemies.wave_banner = str(banner_text)
		controller.enemies.wave_banner_frames = 120
		canvas = _audit_new("faille_hud/bannière")
		ui.set("draw_target", canvas)
		ui.call("_draw")
		_audit_record(result, "faille_hud", canvas)
	ui.set("draw_target", null)
	ui.free()
	controller.cleanup()


func _audit_faille_boss(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 8181):
		_audit_fail(result, "faille_boss", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var farm: FarmRun = controller.enemies.farm
	if farm == null:
		_audit_fail(result, "faille_boss", "directeur de Faille absent")
		controller.cleanup()
		return
	var boss := farm.debug_start_boss(10, 10)
	if boss == null:
		_audit_fail(result, "faille_boss", "boss de palier absent")
		controller.cleanup()
		return
	boss.max_hp = 5000
	boss.hp = 3200
	farm.wave = 10
	var specs := [["nova", Vector2(300, 200), 70.0],
		["barrage", Vector2(560, 330), 48.0]]
	for spec in specs:
		var attack = FARM_BOSS_ATTACK.new()
		var center: Vector2 = controller.camera + (spec[1] as Vector2)
		attack.setup(str(spec[0]), center, float(spec[2]), 120, 10,
			center - Vector2(0, 40), 0)
		farm.boss_attacks.append(attack)
	var view := GameView.new()
	view.controller = controller
	var canvas = _audit_new("faille_boss")
	view.call("_draw_farm_boss_hazards", canvas)
	view.call("_draw_farm_boss_bar", canvas)
	_audit_record(result, "faille_boss", canvas)
	view.free()
	controller.cleanup()


func _audit_faille_end(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 2024):
		_audit_fail(result, "faille_fin", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	controller.state.extract()
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	var variants: Array = [
		{"extracted": true, "abandoned": false, "wave": 12, "crystals": 345,
			"salvage": 100, "maxCombo": 14, "riskBonus": 12,
			"riskBonusSecured": 12, "riskBonusLost": 0, "saveFailed": true,
			"dailyReward": 20},
		{"extracted": false, "abandoned": false, "wave": 12, "crystals": 345,
			"salvage": 50, "maxCombo": 14, "riskBonus": 12,
			"riskBonusSecured": 0, "riskBonusLost": 12, "saveFailed": false},
		{"extracted": false, "abandoned": true, "wave": 9, "crystals": 100,
			"salvage": 50, "maxCombo": 3, "riskBonus": 0,
			"riskBonusSecured": 0, "riskBonusLost": 0, "saveFailed": false},
	]
	for variant in variants:
		controller.farm_result = (variant as Dictionary).duplicate(true)
		var canvas = _audit_new("faille_fin")
		ui.set("draw_target", canvas)
		ui.call("_draw")
		_audit_record(result, "faille_fin", canvas)
	ui.set("draw_target", null)
	ui.free()
	controller.cleanup()


func _audit_farm_portal(result: Dictionary) -> void:
	var packed := load("res://scenes/farm.tscn") as PackedScene
	if packed == null:
		_audit_fail(result, "portail", "scène farm.tscn absente")
		return
	var screen := packed.instantiate()
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(App.STAGE_SIZE)
	screen.call("_ready")
	screen.call("setup", {"renderMode": true, "state": _audit_state(), "dailyDate": "2026-12-19"})
	var state: ShipState = screen.get("state")
	if state == null:
		_audit_fail(result, "portail", "état du portail absent")
		screen.free()
		return
	var canvas = _audit_new("portail")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	state.pending_reward = {"grabber": 1}
	canvas = _audit_new("portail/attente")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	state.pending_reward = {}
	screen.set("state", null)
	canvas = _audit_new("portail/sans-profil")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	screen.set("state", state)
	var invalid := _audit_state()
	invalid.modules.clear()
	screen.set("state", invalid)
	canvas = _audit_new("portail/vaisseau-invalide")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	screen.set("state", state)
	state.record_daily_attempt("2026-12-19", 3, 5, true)
	canvas = _audit_new("portail/defi-termine")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	for key in ["UI_FARM_PORTAL_SAVE_FAILED", "UI_FARM_LAUNCH_PENDING", "UI_DAILY_ALREADY"]:
		screen.set("notice", DataStore.get_text(key, "default"))
		canvas = _audit_new("portail/notice")
		screen.set("draw_target", canvas)
		screen.call("_draw")
		_audit_record(result, "portail", canvas)
	screen.set("notice", "")
	screen.free()


func _audit_pause(result: Dictionary) -> void:
	var entry: Dictionary = result.get("pause", {"errors": [], "texts": []})
	for farm_mode in [false, true]:
		var screen := GameScreen.new()
		var stage := Control.new()
		stage.size = Vector2(App.STAGE_SIZE)
		screen.add_child(stage)
		screen.set("_stage", stage)
		screen.set("_farm_mode", farm_mode)
		screen.call("_build_pause_layer")
		var title: Label = screen.get("_pause_title")
		var resume: Button = screen.get("_pause_resume")
		var quit: Button = screen.get("_pause_quit")
		if title == null or resume == null or quit == null:
			entry["errors"].append("pause : contrôles absents (mode %s)" % str(farm_mode))
			screen.free()
			continue
		entry["texts"].append(title.text)
		entry["texts"].append(resume.text)
		entry["texts"].append(quit.text)
		var section: Label = screen.get("_pause_touch_section")
		var touch_buttons: Dictionary = screen.get("_pause_touch_buttons")
		if section == null or touch_buttons.size() != 9:
			entry["errors"].append("pause : réglages tactiles incomplets (mode %s)" % str(farm_mode))
			screen.free()
			continue
		entry["texts"].append(section.text)
		var extra_controls: Array = [section]
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var touch_button := touch_buttons.get(setting) as Button
			if touch_button == null:
				entry["errors"].append("pause : bouton tactile « %s » absent (mode %s)" % [
					str(setting), str(farm_mode)])
				continue
			entry["texts"].append(touch_button.text)
			extra_controls.append(touch_button)
		# Variante opposée : couvre les libellés FIXE, GAUCHER, MILIEU,
		# EFFETS RÉDUITS et les valeurs formatées dans les trois langues.
		var controller := GameController.new()
		screen.set("controller", controller)
		controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": true,
			"anchorSlot": 1, "scale": 1.2, "opacity": 0.4, "sensitivity": 0.7,
			"effectsQuality": "low", "fpsCap": 30, "haptics": false})
		screen.call("_refresh_pause_text")
		entry["texts"].append(section.text)
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var variant_button := touch_buttons.get(setting) as Button
			if variant_button != null:
				entry["texts"].append(variant_button.text)
		# Variante graphismes moyens : couvre le libellé intermédiaire.
		controller.apply_touch_settings({"effectsQuality": "medium", "fpsCap": 60})
		screen.call("_refresh_pause_text")
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var medium_button := touch_buttons.get(setting) as Button
			if medium_button != null:
				entry["texts"].append(medium_button.text)
		# Variante dynamique : couvre le troisième libellé de mode.
		controller.apply_touch_settings({"touchMode": "dynamic"})
		screen.call("_refresh_pause_text")
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var dynamic_button := touch_buttons.get(setting) as Button
			if dynamic_button != null:
				entry["texts"].append(dynamic_button.text)
		screen.set("controller", null)
		controller.cleanup()
		var box := title.get_parent() as VBoxContainer
		var panel := box.get_parent() as PanelContainer if box != null else null
		if panel == null or box == null:
			entry["errors"].append("pause : panneau ou boîte absents (mode %s)" % str(farm_mode))
			screen.free()
			continue
		## Godot calcule lui-même la taille minimale réelle du panneau et de
		## chaque contrôle (police, StyleBox, marges, séparation du VBox) :
		## aucune largeur ni hauteur n'est recopiée ici.
		var panel_min := panel.get_combined_minimum_size()
		if panel_min.x > panel.size.x + 0.01 or panel_min.y > panel.size.y + 0.01:
			entry["errors"].append(
				"pause : panneau requis %.2f × %.2f > %.2f × %.2f (mode %s)" % [
					panel_min.x, panel_min.y, panel.size.x, panel.size.y, str(farm_mode)])
		var box_min := box.get_combined_minimum_size()
		if box_min.x > panel_min.x + 0.01 and box_min.x > panel.size.x + 0.01:
			entry["errors"].append("pause : boîte %.2f > panneau %.2f (mode %s)" % [
				box_min.x, panel.size.x, str(farm_mode)])
		for control_value in [title, resume, quit] + extra_controls:
			var control := control_value as Control
			var control_min := control.get_combined_minimum_size()
			if control_min.x > panel.size.x + 0.01:
				entry["errors"].append("pause : contrôle « %s » requis %.2f > %.2f (mode %s)" % [
					str(control_value.get("text")), control_min.x, panel.size.x, str(farm_mode)])
		screen.free()
	result["pause"] = entry


func _premultiplied_delta(data: PackedByteArray, a: int, b: int) -> float:
	var alpha_a := float(data[a + 3])
	var alpha_b := float(data[b + 3])
	var total := absf(alpha_a - alpha_b)
	for channel in range(3):
		total += absf(float(data[a + channel]) * alpha_a
			- float(data[b + channel]) * alpha_b) / 255.0
	return total


func _image_wrap_means(image: Image) -> Dictionary:
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var band := maxi(1, int(round(height * 0.06)))
	var lr_total := 0.0
	var lr_center_total := 0.0
	var lr_center_count := 0
	for y in range(height):
		var lr_delta := _premultiplied_delta(data, y * width * 4,
			(y * width + width - 1) * 4)
		lr_total += lr_delta
		if absi(y - (height >> 1)) <= band:
			lr_center_total += lr_delta
			lr_center_count += 1
	band = maxi(1, int(round(width * 0.06)))
	var tb_total := 0.0
	var tb_center_total := 0.0
	var tb_center_count := 0
	for x in range(width):
		var tb_delta := _premultiplied_delta(data, x * 4,
			((height - 1) * width + x) * 4)
		tb_total += tb_delta
		if absi(x - (width >> 1)) <= band:
			tb_center_total += tb_delta
			tb_center_count += 1
	return {
		"lr": lr_total / float(height * 4),
		"tb": tb_total / float(width * 4),
		"lr_center": lr_center_total / float(maxi(1, lr_center_count) * 4),
		"tb_center": tb_center_total / float(maxi(1, tb_center_count) * 4),
	}


func _image_inner_means(image: Image) -> Dictionary:
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var lr_total := 0.0
	var lr_count := 0
	for y in range(0, height, 16):
		for x in range(0, width - 1, 16):
			var offset := (y * width + x) * 4
			lr_total += _premultiplied_delta(data, offset, offset + 4)
			lr_count += 1
	var tb_total := 0.0
	var tb_count := 0
	for y in range(0, height - 1, 16):
		for x in range(0, width, 16):
			var offset := (y * width + x) * 4
			tb_total += _premultiplied_delta(data, offset, offset + width * 4)
			tb_count += 1
	return {
		"lr": lr_total / float(maxi(1, lr_count) * 4),
		"tb": tb_total / float(maxi(1, tb_count) * 4),
	}


func _tile_regions_area(regions: Array) -> float:
	var total := 0.0
	for region_value in regions:
		var region := region_value as Dictionary
		total += (region["dest"] as Rect2).get_area()
	return total


func _tile_regions_inside(regions: Array, frame: Rect2, texture_size: Vector2) -> bool:
	for region_value in regions:
		var region := region_value as Dictionary
		var dest: Rect2 = region["dest"]
		var src: Rect2 = region["src"]
		if dest.size.x <= 0.0 or dest.size.y <= 0.0:
			return false
		if dest.position.x < frame.position.x - 0.01 \
				or dest.position.y < frame.position.y - 0.01 \
				or dest.end.x > frame.end.x + 0.01 \
				or dest.end.y > frame.end.y + 0.01:
			return false
		if src.position.x < -0.01 or src.position.y < -0.01 \
				or src.end.x > texture_size.x + 0.01 \
				or src.end.y > texture_size.y + 0.01:
			return false
	return true


func _test_localized_screen_layout() -> void:
	## Chaque écran localisé est dessiné par son vrai `_draw()` dans les trois
	## langues, sur un cadre d'audit strict : toute largeur non bornée, tout
	## texte hors cadre, toute troncature et toute collision entre glyphes fait
	## échouer le contrôle. FR et RU doivent aussi différer réellement du
	## `default`, pour prouver que la locale active alimente l'écran.
	_start("mise en page multilingue")
	var previous_language := Localizer.language
	var per_language := {}
	var missing_by_language := {}
	for language in ["default", "fr", "ru"]:
		Localizer._apply(language, false)
		var result := _audit_localized_screens()
		per_language[language] = result
		missing_by_language[language] = _audit_missing_keys(result)
		for screen_name in AUDIT_SCREENS:
			var entry: Dictionary = result.get(screen_name,
				{"errors": ["scénario absent"], "texts": []})
			var screen_errors: Array = entry.get("errors", [])
			var screen_texts: Array = entry.get("texts", [])
			var count := screen_texts.size()
			var ok := screen_errors.is_empty() and count > 0
			var detail := ""
			if not screen_errors.is_empty():
				detail = "%d erreur(s) : %s" % [
					screen_errors.size(), _audit_detail(screen_errors)]
			elif count <= 0:
				detail = "aucun texte dessiné"
			_check("%s [%s] : textes bornés, dans le cadre, sans collision (%d textes)"
				% [screen_name, language, count], ok, detail)
	for language in ["fr", "ru"]:
		var identical: Array = []
		for screen_name in AUDIT_SCREENS:
			var base_entry: Dictionary = per_language["default"].get(screen_name, {})
			var lang_entry: Dictionary = per_language[language].get(screen_name, {})
			var base_sig := ""
			for item in base_entry.get("texts", []):
				base_sig += str(item) + "\n"
			var lang_sig := ""
			for item in lang_entry.get("texts", []):
				lang_sig += str(item) + "\n"
			if lang_sig == base_sig or lang_sig.is_empty():
				identical.append(screen_name)
		_check("textes réels %s : chaque écran diffère de l'anglais" % language,
			identical.is_empty(), "identiques : %s" % str(identical))
	var ui_key_count := DataStore.ui_text_keys().size()
	for language in ["default", "fr", "ru"]:
		var missing: Array = missing_by_language[language]
		_check("libellés UI [%s] : les %d clés sont couvertes et auditées"
			% [language, ui_key_count], missing.is_empty(),
			"absentes : %s" % str(missing))
	Localizer._apply(previous_language, false)
	_end()


func _test_space_tint() -> void:
	## Les textures HD portent déjà le bleu d'origine. La teinte assombrit le
	## fond bleu (l1) et la nébuleuse (l2) pour retrouver le bleu sombre de la
	## référence ; les cœurs blancs des étoiles et l'alpha ne bougent pas. La
	## ColorMatrix AS3, appliquée à ce bleu, le rendait violet. Le test charge
	## la vraie texture HD de l1, puis rejoue les deux échelles sur une petite
	## texture et vérifie le choix de couche.
	_start("teinte l1/l2")
	var hd := Image.load_from_file(ProjectSettings.globalize_path(
		"res://assets/sprites/hd/DefineSprite_626_Space_StarB_pic/1.png"))
	var hd_ok := hd != null and not hd.is_empty()
	var hd_blue := Color8(0, 0, 0, 0)
	if hd_ok:
		var hd_tinted: Image = SceneView._space_tinted_texture(
			ImageTexture.create_from_image(hd), SceneView.SPACE_BLUE_SCALE).get_image()
		hd_blue = hd_tinted.get_pixel(0, 0)
	_check("l1 HD : fond bleu conservé",
		hd_ok and hd_blue.r < 0.01 and hd_blue.g < 0.01 and hd_blue.b > 0.5)
	var source_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	source_image.set_pixel(0, 0, Color(0.0, 0.0, 1.0, 1.0))
	source_image.set_pixel(1, 0, Color(1.0, 0.0, 0.0, 128.0 / 255.0))
	source_image.set_pixel(0, 1, Color(0.0, 1.0, 0.0, 64.0 / 255.0))
	source_image.set_pixel(1, 1, Color(0.0, 0.0, 0.0, 0.0))
	var source := ImageTexture.create_from_image(source_image)
	var blue_l1 := float(int(round(255.0 * SceneView.SPACE_BLUE_SCALE))) / 255.0
	var blue_l2 := float(int(round(255.0 * SceneView.SPACE_NEBULA_SCALE))) / 255.0
	var l1: Image = SceneView._space_tinted_texture(
		source, SceneView.SPACE_BLUE_SCALE).get_image()
	_check("l1 : fond bleu assombri",
		l1.get_pixel(0, 0).is_equal_approx(Color(0.0, 0.0, blue_l1, 1.0)),
		"%s attendu %s" % [l1.get_pixel(0, 0), blue_l1])
	_check("l1 : pixels colorés inchangés",
		l1.get_pixel(1, 0).is_equal_approx(Color(1.0, 0.0, 0.0, 128.0 / 255.0))
		and l1.get_pixel(0, 1).is_equal_approx(Color(0.0, 1.0, 0.0, 64.0 / 255.0)),
		"%s / %s" % [l1.get_pixel(1, 0), l1.get_pixel(0, 1)])
	_check("l1 : transparents inchangés",
		l1.get_pixel(1, 1).is_equal_approx(Color(0.0, 0.0, 0.0, 0.0)))
	var l2: Image = SceneView._space_tinted_texture(
		source, SceneView.SPACE_NEBULA_SCALE).get_image()
	_check("l2 : nébuleuse assombrie davantage",
		l2.get_pixel(0, 0).is_equal_approx(Color(0.0, 0.0, blue_l2, 1.0))
		and l2.get_pixel(0, 0).b < l1.get_pixel(0, 0).b,
		"%s attendu %s" % [l2.get_pixel(0, 0), blue_l2])
	_check("l1 et l2 teintées différemment",
		SceneView._space_layer_texture(SceneView.SPACE_STAR_B, source)
			!= SceneView._space_layer_texture(SceneView.SPACE_STAR_F, source))
	_check("couche inconnue laissée telle quelle",
		SceneView._space_layer_texture(999, source) == source)
	## Couche `l2` réelle : nébuleuse assombrie, étoiles blanches et alpha
	## intacts. Source dédiée pour retrouver les valeurs attendues en octets.
	var flat_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	flat_image.set_pixel(0, 0, Color8(0, 0, 255, 255))
	flat_image.set_pixel(1, 0, Color8(255, 255, 255, 128))
	flat_image.set_pixel(0, 1, Color8(0, 0, 255, 64))
	flat_image.set_pixel(1, 1, Color8(0, 0, 0, 0))
	var flat := ImageTexture.create_from_image(flat_image)
	var layer_l2: Image = SceneView._space_layer_texture(
		SceneView.SPACE_STAR_F, flat).get_image()
	var l2_byte := int(round(255.0 * SceneView.SPACE_NEBULA_SCALE))
	_check("l2 : couche nébuleuse, alpha conservé",
		layer_l2.get_pixel(0, 0).is_equal_approx(Color8(0, 0, l2_byte, 255))
		and layer_l2.get_pixel(0, 1).is_equal_approx(Color8(0, 0, l2_byte, 64)))
	_check("l2 : étoiles et alpha intacts",
		layer_l2.get_pixel(1, 0).is_equal_approx(Color8(255, 255, 255, 128)))
	_check("l2 : transparents inchangés",
		layer_l2.get_pixel(1, 1).is_equal_approx(Color8(0, 0, 0, 0)))
	_end()


func _test_decor_tiles() -> void:
	## Bordures de décor répétées : Space_StarF (l2) doit se raccorder sans
	## couture, et les tuiles MFillSprite (l1, l2, grille) doivent être coupées
	## au cadre au lieu de déborder d'une tuile entière.
	_start("tiles de décor")
	var l2 := Image.load_from_file(ProjectSettings.globalize_path(
		"res://assets/sprites/hd/DefineSprite_628_Space_StarF_pic/1.png"))
	var l2_ok := l2 != null and not l2.is_empty()
	_check("Space_StarF HD chargé", l2_ok)
	if l2_ok:
		if l2.is_compressed():
			l2.decompress()
		l2.convert(Image.FORMAT_RGBA8)
		var seam := _image_wrap_means(l2)
		var inner := _image_inner_means(l2)
		var lr_inner := float(inner["lr"])
		var tb_inner := float(inner["tb"])
		_check("Space_StarF : bords gauche/droite raccordés",
			float(seam["lr"]) <= lr_inner and float(seam["lr_center"]) <= lr_inner
			and float(seam["lr"]) < 2.0,
			"raccord %.2f (centre %.2f), intérieur %.2f" % [
				seam["lr"], seam["lr_center"], lr_inner])
		_check("Space_StarF : bords haut/bas raccordés",
			float(seam["tb"]) <= tb_inner and float(seam["tb_center"]) <= tb_inner
			and float(seam["tb"]) < 2.0,
			"raccord %.2f (centre %.2f), intérieur %.2f" % [
				seam["tb"], seam["tb_center"], tb_inner])
	var frame := Rect2(0, 0, 256, 256)
	var l1_tex := Vector2(1548, 1548)
	var l1_regions := SceneView._tile_regions(frame, 3.203125, 2.198,
		Vector2.ZERO, l1_tex)
	var l1_area := _tile_regions_area(l1_regions)
	_check("l1 : 12 tuiles visibles, aucune hors cadre",
		l1_regions.size() == 12 and _tile_regions_inside(l1_regions, frame, l1_tex)
		and absf(l1_area - frame.get_area()) < 0.05,
		"%d tuiles, aire %.2f" % [l1_regions.size(), l1_area])
	var l1_tile := Vector2(frame.size.x / 3.203125, frame.size.y / 2.198)
	var partial_ok := false
	for region_value in l1_regions:
		var region := region_value as Dictionary
		var dest: Rect2 = region["dest"]
		var src: Rect2 = region["src"]
		if is_equal_approx(dest.end.x, frame.end.x) and dest.size.x < l1_tile.x - 0.01:
			partial_ok = is_equal_approx(src.size.x / l1_tex.x, dest.size.x / l1_tile.x) \
				and src.size.x < l1_tex.x
	_check("l1 : dernière colonne coupée au cadre et dans la source", partial_ok)
	var grid_frame := Rect2(0, 0, 64, 64)
	var grid_tex := Vector2(536, 536)
	var grid_regions := SceneView._tile_regions(grid_frame, 11.34, 5.25,
		Vector2.ZERO, grid_tex)
	var grid_area := _tile_regions_area(grid_regions)
	_check("grille : 72 tuiles coupées au cadre",
		grid_regions.size() == 72 and _tile_regions_inside(grid_regions, grid_frame, grid_tex)
		and absf(grid_area - grid_frame.get_area()) < 0.05,
		"%d tuiles, aire %.2f" % [grid_regions.size(), grid_area])
	var l2_tex := Vector2(1745, 1721)
	if l2_ok:
		l2_tex = Vector2(l2.get_size())
	var shifted := SceneView._tile_regions(frame, 3.203125, 1.88,
		Vector2(0.35, 0.6), l2_tex)
	var shifted_area := _tile_regions_area(shifted)
	_check("l2 décalé : couverture complète sans débordement",
		not shifted.is_empty() and _tile_regions_inside(shifted, frame, l2_tex)
		and absf(shifted_area - frame.get_area()) < 0.05,
		"%d tuiles, aire %.2f" % [shifted.size(), shifted_area])
	_end()
