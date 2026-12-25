extends "res://scripts/menu/menu_localization_helpers_tests.gd"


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
