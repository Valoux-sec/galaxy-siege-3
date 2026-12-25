class_name MenuTests
extends "res://scripts/menu/menu_localization_tests.gd"


func run() -> Dictionary:
	_test_routes()
	_test_router_transaction()
	_test_cli_release_guard()
	_test_layout()
	_test_loading_screen()
	_test_language_select()
	_test_main_menu()
	_test_main_menu_navigation()
	_test_main_menu_backdrop()
	_test_background_glow()
	_test_trophies()
	_test_winroom()
	_test_craft()
	_test_secondary_screens()
	_test_records_history()
	_test_settings_save_transfer()
	_test_legacy_user_data_migration()
	_test_localization()
	_test_localized_screen_layout()
	_test_space_tint()
	_test_decor_tiles()
	_test_shop_previews()
	_test_shop_module_panel()
	_test_ux_texts()
	_test_ux_guide_model()
	_test_ux_state_and_tutorial_flow()
	_test_ux_screens()
	_test_selection_complete()
	_test_wide_screens()
	_test_ultrawide_screens()
	_test_android_safe_area_screens()
	_test_sharp_ui_corners()
	return {
		"ok": failures.is_empty(),
		"version": App.VERSION,
		"checks": checks.size(),
		"failures": failures,
		"cases": cases,
	}


func _ux_placeholders(regex: RegEx, text: String) -> Array:
	var result: Array = []
	for found in regex.search_all(text):
		result.append(found.get_string())
	result.sort()
	return result


func _sharp_pixel_ok(image: Image, point: Vector2i, kind: String) -> bool:
	var color := image.get_pixelv(point)
	if color.a < 0.8:
		return false
	match kind:
		"opaque":
			return true
		"dark":
			return maxf(color.r, maxf(color.g, color.b)) < 0.25
		"bright":
			return minf(color.r, minf(color.g, color.b)) > 0.75
		"accent":
			var high := maxf(color.r, maxf(color.g, color.b))
			var low := minf(color.r, minf(color.g, color.b))
			return high > 0.75 and high - low > 0.25
		"gray":
			return minf(color.r, minf(color.g, color.b)) > 0.5
		"green_yellow":
			return (color.g > 0.7 and color.r < 0.3 and color.b < 0.3) \
				or (color.r > 0.8 and color.g > 0.7 and color.b < 0.4)
		"light_olive":
			return color.r > 0.4 and color.g > 0.4 and color.b > 0.3
		"dark_olive":
			return color.r < 0.3 and color.g < 0.3 and color.b < 0.3
		"bar_gray":
			return maxf(color.r, maxf(color.g, color.b)) \
				- minf(color.r, minf(color.g, color.b)) < 0.05 and color.r > 0.25
	return false


func _test_shop_previews() -> void:
	## Les cartes de la boutique doivent dessiner l'aperçu du module dans leur
	## vignette, comme les cartes glissées et l'inventaire.
	_start("aperçus boutique")
	var state := ShipState.create_default()
	state.crystals = 1234
	var overlay := ShopOverlay.new()
	overlay.set_state(state)
	var recorder := DrawRecorder.new()
	overlay.call("_paint_shop", recorder)
	var visible_cards := 0
	var cards_with_art := 0
	var cards_inside_tile := 0
	var first_card_art := false
	for item_value in overlay.items:
		var item := item_value as Dictionary
		var index := int(item.get("index", -1))
		if index < 0 or not overlay._item_visible(item):
			continue
		visible_cards += 1
		var local_rect := overlay._item_rect(index)
		local_rect.position -= ShopOverlay.SHOP_VIEW_RECT.position
		var tile_rect := Rect2(local_rect.position,
			Vector2(local_rect.size.x, SHOP_GEOMETRY.TILE_HEIGHT))
		var art_draws := 0
		var art_inside := true
		for draw_value in recorder.draws:
			var draw := draw_value as Dictionary
			if not local_rect.has_point(draw["position"] as Vector2):
				continue
			art_draws += 1
			if not tile_rect.grow(0.5).encloses(_draw_record_bounds(draw)):
				art_inside = false
		if art_draws > 0:
			cards_with_art += 1
			if art_inside:
				cards_inside_tile += 1
		if index == 0:
			first_card_art = art_draws > 0
	_check("boutique : chaque carte visible a son aperçu",
		visible_cards > 0 and cards_with_art == visible_cards,
		"%d/%d cartes avec art" % [cards_with_art, visible_cards])
	_check("boutique : aperçu de la première carte dans sa vignette",
		first_card_art)
	_check("boutique : aperçus contenus dans les vignettes",
		cards_inside_tile == visible_cards,
		"%d/%d aperçus dans la vignette" % [cards_inside_tile, visible_cards])
	overlay.set("_drag_active", true)
	overlay.set("drag_index", 0)
	overlay.set("mouse_position", Vector2(520, 220))
	var drag_recorder := DrawRecorder.new()
	overlay.call("_paint_drag", drag_recorder)
	_check("boutique : carte glissée avec aperçu",
		drag_recorder.draws.size() >= 1)
	# Tous les types et niveaux extrêmes : l'aperçu tient dans la vignette.
	var catalog := ModuleCatalog.new()
	var card_rect := Rect2(Vector2.ZERO, ShopOverlay.CARD_SIZE)
	var card_tile := Rect2(Vector2.ZERO,
		Vector2(ShopOverlay.CARD_SIZE.x, SHOP_GEOMETRY.TILE_HEIGHT))
	var all_types_ok := true
	var all_types_missing := 0
	for type_value in catalog.type_order:
		var type_id := int(type_value)
		var crafted := {"R": 2, "G": 3, "B": 4} if type_id == 50 else {}
		var max_level := 1
		for candidate in range(1, catalog.max_level_for(type_id) + 1):
			if not catalog.stats_for(type_id, candidate, crafted).is_empty():
				max_level = candidate
		for level_value in [1, max_level]:
			var module := catalog.make_module(type_id, int(level_value), "store",
				Vector2i(-1, -1), 0, crafted)
			if module == null:
				all_types_missing += 1
				continue
			var item := {"art": module, "level": int(level_value),
				"price": module.price, "premium": module.premium,
				"shortName": module.name_key, "index": -1}
			var card_recorder := DrawRecorder.new()
			SHOP_SKIN.paint_card(card_recorder, item, card_rect, false, false,
				ShopOverlay.SHOP_VIEW_RECT, ShopOverlay.CARD_SIZE, Vector2(-1, -1),
				1.0, Callable(overlay, "_draw_module_art_on"))
			var drawn := 0
			for draw_value in card_recorder.draws:
				var draw := draw_value as Dictionary
				if not card_rect.has_point(draw["position"] as Vector2):
					continue
				drawn += 1
				if not card_tile.grow(0.5).encloses(_draw_record_bounds(draw)):
					all_types_ok = false
			if drawn == 0:
				all_types_ok = false
	_check("boutique : aperçus de tous les types contenus dans la vignette",
		all_types_missing == 0 and all_types_ok,
		"%d type(s) sans module, art %s" % [all_types_missing,
			"OK" if all_types_ok else "hors vignette"])
	overlay.set("_drag_active", false)
	overlay.set("drag_index", -1)
	overlay.free()
	_end()


func _test_shop_module_panel() -> void:
	## La boutique remplace l'ancien HUD portrait + description par un panneau
	## d'information du module, sans photo de personne, avec les mêmes textes.
	_start("panneau module boutique")
	var state := ShipState.create_default()
	state.crystals = 1234
	var screen := _instantiate("shop", state)
	if screen == null:
		_check("écran boutique construit", false)
		_end()
		return
	var base_view = screen.get("_base_view")
	var hidden_names: PackedStringArray = base_view.get("hidden_names") \
		if base_view != null else PackedStringArray()
	var portrait_animation := _find_animation_by_texture(
		DataStore.get_scene("shop"), "texture_166")
	_check("boutique : ancien HUD portrait + description masqué",
		hidden_names.has("descFrame") and portrait_animation == 166,
		"%s / portrait=%d" % [hidden_names, portrait_animation])
	_check("boutique : bouton restaurer les achats masqué",
		hidden_names.has("restoreBtn") and hidden_names.has("defaultAcceptor")
		and hidden_names.has("trash") and hidden_names.has("crystallsCounter"),
		str(hidden_names))
	var base_shifts: Dictionary = base_view.get("node_shifts") \
		if base_view != null else {}
	var hidden_self: PackedInt32Array = base_view.get("hidden_self_animations") \
		if base_view != null else PackedInt32Array()
	_check("boutique : icône VENDRE du décor masquée",
		hidden_self.has(SHOP_GEOMETRY.TRASH_ICON_ANIMATION), str(hidden_self))
	_check("boutique : panneau d'information ne masque pas VENDRE",
		SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
			<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0 <= ShopOverlay.TRASH_RECT.position.x
		and is_equal_approx(float(base_shifts.get("trash", 0.0)), SHOP_GEOMETRY.SELL_SHIFT)
		and not base_shifts.has("defaultAcceptor"),
		"%s / cadre %.1f / %s / %s" % [SHOP_GEOMETRY.MODULE_PANEL_RECT,
			SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT,
			ShopOverlay.TRASH_RECT, base_shifts])
	var layout = SHOP_HUD_LAYOUT.new()
	layout.call("_ensure_backdrop")
	var backdrop = layout.get("_backdrop")
	var preview_hidden: PackedStringArray = backdrop.get("hidden_names") \
		if backdrop != null else PackedStringArray()
	var preview_hidden_self: PackedInt32Array = backdrop.get("hidden_self_animations") \
		if backdrop != null else PackedInt32Array()
	var preview_shifts: Dictionary = backdrop.get("node_shifts") \
		if backdrop != null else {}
	layout.free()
	_check("boutique : aperçu éditeur masque aussi highlight et descFrame",
		preview_hidden.has("highlight") and preview_hidden.has("descFrame")
		and preview_hidden_self.has(SHOP_GEOMETRY.TRASH_ICON_ANIMATION)
		and is_equal_approx(float(preview_shifts.get("trash", 0.0)), SHOP_GEOMETRY.SELL_SHIFT),
		"%s / %s / %s" % [preview_hidden, preview_hidden_self, preview_shifts])
	var overlay = screen.get("overlay")
	if overlay == null:
		_check("overlay boutique présent", false)
		_release(screen)
		_end()
		return
	var items: Array = overlay.get("items")
	if items.is_empty():
		_check("boutique : cartes présentes", false)
		_release(screen)
		_end()
		return
	overlay.set("selected_index", 0)
	overlay.set("_inventory_selected_id", "")
	var recorder := DrawRecorder.new()
	overlay.call("_draw_description", recorder)
	var panel_rect: Rect2 = SHOP_GEOMETRY.MODULE_PANEL_RECT
	var panel_drawn := false
	for rect_value in recorder.rects:
		var entry := rect_value as Dictionary
		if bool(entry.get("filled", false)) \
				and (entry.get("rect", Rect2()) as Rect2) == panel_rect:
			panel_drawn = true
			break
	_check("boutique : nouveau panneau dessiné à la place de l'ancien HUD",
		panel_drawn, str(panel_rect))
	var item: Dictionary = items[0]
	var short_name := str(item.get("shortName", ""))
	var expected_hint := str(overlay.call("_shop_hint", item))
	var price_label := DataStore.get_text("UI_SHOP_STAT_PRICE", "default")
	var price_value := str(int(item.get("price", 0)))
	var title_found := false
	var hint_found := false
	var price_found := false
	var price_value_found := false
	for string_value in recorder.strings:
		var entry := string_value as Dictionary
		var value := str(entry.get("text", ""))
		if not short_name.is_empty() and value.contains(short_name):
			title_found = true
		if value == expected_hint:
			hint_found = true
		if value == price_label:
			price_found = true
		if value == price_value:
			price_value_found = true
	_check("boutique : titre, statistiques et aide du module conservés",
		title_found and hint_found and price_found and price_value_found,
		"%s / %s / %s / %s" % [title_found, hint_found, price_found,
			price_value_found])
	var art_drawn := false
	for draw_value in recorder.draws:
		var draw := draw_value as Dictionary
		var position: Vector2 = draw.get("position", Vector2.ZERO)
		if SHOP_GEOMETRY.MODULE_ART_RECT.grow(0.5).has_point(position):
			art_drawn = true
			break
	_check("boutique : art du module dans la vignette du panneau", art_drawn)
	overlay.set("selected_index", -1)
	overlay.set("_inventory_selected_id", "")
	var empty_recorder := DrawRecorder.new()
	overlay.call("_draw_description", empty_recorder)
	var empty_texts: Array = []
	for string_value in empty_recorder.strings:
		empty_texts.append(str((string_value as Dictionary).get("text", "")))
	_check("boutique : panneau vide garde les deux textes d'aide",
		empty_texts.has(DataStore.get_text("UI_SHOP_SELECT_MODULE", "default"))
		and empty_texts.has(DataStore.get_text("UI_SHOP_BUY_OR_DRAG", "default")),
		str(empty_texts))
	_release(screen)
	_end()


func _test_ux_texts() -> void:
	_start("textes UX")
	var keys := UX_TEXTS.keys()
	_check("textes UX : 101 clés exactement", keys.size() == 101, str(keys.size()))
	var aligned := true
	var non_empty := true
	var placeholders_ok := true
	var regex := RegEx.new()
	regex.compile("%[dsf]")
	for language in ["default", "fr", "ru"]:
		var table := UX_TEXTS.entries_for(language)
		if table.size() != keys.size():
			aligned = false
		for key_value in keys:
			var key := str(key_value)
			var value := str(table.get(key, ""))
			if value.is_empty():
				non_empty = false
			if _ux_placeholders(regex, value) != _ux_placeholders(regex, UX_TEXTS.t(key, "default")):
				placeholders_ok = false
	_check("textes UX : trois langues alignées", aligned)
	_check("textes UX : traductions non vides", non_empty)
	_check("textes UX : marqueurs de format alignés", placeholders_ok)
	_check("textes UX : FR et RU diffèrent de l'anglais",
		UX_TEXTS.t("UX_TUT_NEXT", "fr") != UX_TEXTS.t("UX_TUT_NEXT", "default")
		and UX_TEXTS.t("UX_TUT_NEXT", "ru") != UX_TEXTS.t("UX_TUT_NEXT", "default"))
	# Infobulles : 4 champs non vides dans les trois langues.
	var previous_language := Localizer.language
	var tips_ok := true
	var tip_keys := UX_TOOLTIPS.keys()
	for language in ["default", "fr", "ru"]:
		Localizer._apply(language, false)
		for key_value in tip_keys:
			var tip: Dictionary = UX_TOOLTIPS.get_tip(str(key_value))
			for field in ["title", "use", "when", "gain"]:
				if str(tip.get(field, "")).is_empty():
					tips_ok = false
	Localizer._apply(previous_language, false)
	_check("infobulles : 17 clés complètes en EN/FR/RU", tip_keys.size() == 17 and tips_ok, str(tip_keys.size()))
	# Chaque clé déclarée est référencée par un script UX (ou générée par
	# les boucles d'infobulles).
	var sources := [
		"res://scripts/ux/ux_texts.gd", "res://scripts/ux/ux_state.gd",
		"res://scripts/ux/guide_model.gd", "res://scripts/ux/tooltip_catalog.gd",
		"res://scripts/ux/ux_kit.gd", "res://scripts/ux/ux_theme.gd",
		"res://scripts/ux/tutorial_overlay.gd",
		"res://scripts/hangar/container_popup.gd",
	]
	var key_regex := RegEx.new()
	key_regex.compile("\"UX_[A-Z0-9_]+\"")
	var referenced := {}
	for path in sources:
		var source := FileAccess.get_file_as_string(path)
		for result in key_regex.search_all(source):
			var found := result.get_string()
			referenced[found.substr(1, found.length() - 2)] = true
	for key_value in tip_keys:
		var upper := str(key_value).to_upper()
		for suffix in ["TITLE", "USE", "WHEN", "GAIN"]:
			referenced["UX_TIP_%s_%s" % [upper, suffix]] = true
	var key_set := {}
	for key_value in keys:
		key_set[str(key_value)] = true
	var unknown: Array = []
	var unreferenced: Array = []
	for key in referenced.keys():
		if not key_set.has(str(key)):
			unknown.append(str(key))
	for key in key_set.keys():
		if not referenced.has(key):
			unreferenced.append(str(key))
	_check("textes UX : toutes les clés appelées existent",
		unknown.is_empty() and unreferenced.is_empty(),
		"inconnues : %s, non référencées : %s" % [str(unknown), str(unreferenced)])
	_end()


func _test_ux_guide_model() -> void:
	_start("modèle UX")
	var state := ShipState.create_default()
	var badges: Dictionary = UX_GUIDE.hangar_badges(state)
	_check("badges : faille à découvrir au départ", badges.has("farm")
		and not badges.has("ship_upgrade") and not badges.has("shop") and not badges.has("craft"))
	state.crystals = 100
	badges = UX_GUIDE.hangar_badges(state)
	var seen_all: Array = []
	for pair_value in state.unlocked_modules:
		if typeof(pair_value) == TYPE_ARRAY and (pair_value as Array).size() >= 2:
			seen_all.append("%d-%d" % [int(pair_value[0]), int(pair_value[1])])
	var seen_badges: Dictionary = UX_GUIDE.hangar_badges(state, seen_all)
	ProgressRules.unlock_module(state, 10, 2)
	var new_badges: Dictionary = UX_GUIDE.hangar_badges(state, seen_all)
	var overlay := HangarOverlay.new()
	overlay.state = state
	UxState.reset_memory()
	UxState.shop_seen = seen_all.duplicate()
	var overlay_new: Dictionary = overlay.hangar_badges()
	UxState.mark_shop_seen_up_to(10, 2)
	var overlay_seen: Dictionary = overlay.hangar_badges()
	overlay.free()
	_check("100 cristaux : amélioration et boutique signalées",
		badges.has("ship_upgrade") and badges.has("shop")
		and not seen_badges.has("shop") and new_badges.has("shop")
		and overlay_new.has("shop") and not overlay_seen.has("shop"))
	state.engineers = 4
	state.crystals_r = 1
	state.crystals_g = 1
	state.crystals_b = 1
	badges = UX_GUIDE.hangar_badges(state)
	_check("atelier prêt : badge atelier", badges.has("craft"))
	state.farm_runs = 1
	badges = UX_GUIDE.hangar_badges(state)
	_check("faille jouée : badge retiré", not badges.has("farm"))
	_check("badges sans état", UX_GUIDE.hangar_badges(null).is_empty())
	_check("tutoriel : 7 ou 8 étapes hangar",
		UX_GUIDE.tutorial_steps("hangar", false).size() == 7
		and UX_GUIDE.tutorial_steps("hangar", true).size() == 8
		and UX_GUIDE.tutorial_steps("inconnu", false).is_empty())
	_check("infobulles : 17 clés", UX_GUIDE.tooltip_keys().size() == 17)
	_end()


func _test_ux_state_and_tutorial_flow() -> void:
	_start("état UX et tutoriel")
	UxState.reset_memory()
	UxState.mark_shop_seen([[10, 1]])
	UxState.mark_shop_seen_up_to(15, 2)
	_check("départ : tutoriel du hangar à voir", UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_HANGAR
		and UxState.tutorial_step == 0
		and UxState.is_shop_seen(10, 1) and UxState.is_shop_seen(15, 2)
		and not UxState.is_shop_seen(15, 3))
	UxState.set_tutorial_step(2)
	_check("étape de tutoriel enregistrée", UxState.tutorial_step == 2)
	UxState.set_tutorial_step(6)
	var stage_after_hangar := UxState.advance_tutorial(7)
	_check("fin du hangar : tutoriel terminé", stage_after_hangar == UxState.STAGE_DONE
		and UxState.tutorial_done and not UxState.tutorial_active())
	UxState.reset_memory()
	UxState.skip_tutorial()
	_check("passer le tutoriel : inactif", not UxState.tutorial_active()
		and UxState.tutorial_skipped and not UxState.tutorial_done
		and not UxState.is_shop_seen(10, 1))
	UxState.reset_memory()
	_check("réinitialisation : tutoriel du hangar à revoir", UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_HANGAR and UxState.tutorial_step == 0)
	# Persistance dans un fichier de test dédié (jamais le fichier réel).
	var path := "user://ux_state_test.json"
	UxState.tutorial_done = true
	UxState.tutorial_skipped = false
	UxState.tutorial_stage = UxState.STAGE_DONE
	UxState.tutorial_step = 0
	UxState.shop_seen = ["10-1", "15-2"]
	var saved := UxState.save_to(path)
	UxState.reset_memory()
	var loaded := UxState.load_from(path)
	_check("état UX : sauvegarde et relecture", saved and loaded and UxState.tutorial_done
		and UxState.tutorial_stage == UxState.STAGE_DONE
		and UxState.is_shop_seen(10, 1) and UxState.is_shop_seen(15, 2))
	_check("état UX : écriture atomique sans .tmp restant",
		FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"))
	UxState.tutorial_step = 3
	var resaved := UxState.save_to(path)
	var backup_data: Variant = null
	if FileAccess.file_exists(path + ".bak"):
		backup_data = JSON.parse_string(FileAccess.get_file_as_string(path + ".bak"))
	var current_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check("état UX : ancien état conservé en .bak",
		resaved and typeof(backup_data) == TYPE_DICTIONARY
		and int((backup_data as Dictionary).get("tutorialStep", -1)) == 0
		and bool((backup_data as Dictionary).get("tutorialDone", false))
		and typeof(current_data) == TYPE_DICTIONARY
		and int((current_data as Dictionary).get("tutorialStep", -1)) == 3
		and not FileAccess.file_exists(path + ".tmp"))
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(App.absolute_path(path + suffix))
	# Branche d'échec : si le remplacement échoue, la cible reste intacte.
	var fail_path := "user://ux_atomic_fail_test.json"
	var fail_backup := fail_path + ".bak"
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(fail_path + suffix) \
				or DirAccess.dir_exists_absolute(App.absolute_path(fail_path + suffix)):
			DirAccess.remove_absolute(App.absolute_path(fail_path + suffix))
	var fail_file := FileAccess.open(fail_path, FileAccess.WRITE)
	if fail_file != null:
		fail_file.store_string("{\"keep\":true}\n")
		fail_file.close()
	var backup_blocked := DirAccess.make_dir_absolute(
		App.absolute_path(fail_backup)) == OK
	var failed_write := App.write_text_atomic(fail_path, "{\"keep\":false}\n")
	var kept_text := ""
	if FileAccess.file_exists(fail_path):
		kept_text = FileAccess.get_file_as_string(fail_path)
	_check("écriture atomique : échec de renommage sans perte de la cible",
		backup_blocked and not failed_write and kept_text == "{\"keep\":true}\n"
		and not FileAccess.file_exists(fail_path + ".tmp"))
	if DirAccess.dir_exists_absolute(App.absolute_path(fail_backup)):
		DirAccess.remove_absolute(App.absolute_path(fail_backup))
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(fail_path + suffix):
			DirAccess.remove_absolute(App.absolute_path(fail_path + suffix))
	# Migration : un ancien état bloqué sur le tableau de bord repart au hangar.
	var legacy_path := "user://ux_state_legacy_test.json"
	var legacy_file := FileAccess.open(legacy_path, FileAccess.WRITE)
	if legacy_file != null:
		legacy_file.store_string(JSON.stringify({
			"schema": "gs3.ux/1",
			"welcomeSeen": true,
			"tutorialDone": false,
			"tutorialSkipped": false,
			"tutorialStage": "dashboard",
			"tutorialStep": 2,
		}))
		legacy_file.close()
	UxState.reset_memory()
	var legacy_loaded := UxState.load_from(legacy_path)
	_check("état UX : ancien tableau de bord migré vers le hangar",
		legacy_loaded and UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_HANGAR and UxState.tutorial_step == 0
		and not UxState.is_shop_seen(10, 1))
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(App.absolute_path(legacy_path))
	# Cohérence : une étape terminée sans drapeau done reste terminée.
	var done_path := "user://ux_state_done_test.json"
	var done_file := FileAccess.open(done_path, FileAccess.WRITE)
	if done_file != null:
		done_file.store_string(JSON.stringify({
			"schema": "gs3.ux/2",
			"tutorialDone": false,
			"tutorialSkipped": true,
			"tutorialStage": "done",
			"tutorialStep": 3,
		}))
		done_file.close()
	UxState.reset_memory()
	var done_loaded := UxState.load_from(done_path)
	_check("état UX : étape done normalisée", done_loaded and UxState.tutorial_done
		and not UxState.tutorial_skipped and not UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_DONE and UxState.tutorial_step == 0)
	if FileAccess.file_exists(done_path):
		DirAccess.remove_absolute(App.absolute_path(done_path))
	_check("état UX : fichier réel protégé en mode test", not UxState.save_state())
	var reloaded := UxState.load_state()
	_check("état UX : load_state test remet à zéro", not reloaded
		and UxState.tutorial_active() and UxState.tutorial_stage == UxState.STAGE_HANGAR)
	UxState.reset_memory()
	_end()


func _test_ux_screens() -> void:
	_start("écrans UX")
	UxState.reset_memory()
	var state := ShipState.create_default()
	# Surcouche de tutoriel : étapes, cible, clavier, boutons.
	var tutorial := UX_TUTORIAL.new()
	var steps := UX_GUIDE.tutorial_steps("hangar", false)
	var rects := {"grid": Rect2(16, 96, 300, 280), "store": Rect2(0, 18, 180, 347),
		"ship_upgrade": Rect2(330, 360, 140, 40),
		"launch": Rect2(650, 400, 150, 50)}
	tutorial.call("setup", steps, rects, 0, true)
	var tut_signals := {"step": -1, "finished": false, "skipped": false, "target": ""}
	tutorial.step_changed.connect(func(index: int) -> void: tut_signals["step"] = index)
	tutorial.finished.connect(func() -> void: tut_signals["finished"] = true)
	tutorial.skipped.connect(func() -> void: tut_signals["skipped"] = true)
	tutorial.target_clicked.connect(func(id: String) -> void: tut_signals["target"] = id)
	_check("tutoriel : première étape et cible", str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_module"
		and (tutorial.call("button_rects") as Dictionary)["target"] == rects["store"])
	var tut_next := tutorial.call("next_button") as Button
	var tut_skip := tutorial.call("skip_button") as Button
	var tut_lang := tutorial.call("language_button") as Button
	_check("tutoriel : boutons natifs Suivant / Passer / Langue", tut_next != null and tut_skip != null
		and tut_lang != null and tut_next.text == UX_TEXTS.t("UX_TUT_NEXT")
		and tut_skip.text == UX_TEXTS.t("UX_TUT_SKIP")
		and tut_lang.text == UX_TEXTS.format("UX_TUT_LANGUAGE", [Localizer.label()]))
	if tut_next != null:
		tut_next.pressed.emit()
	_check("tutoriel : Suivant avance d'une étape", int(tut_signals["step"]) == 1)
	tutorial.call("handle_key", KEY_ENTER)
	_check("tutoriel : Entrée avance",
		str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_map")
	tutorial.call("_on_target")
	_check("tutoriel : clic sur la cible signalé et étape suivante",
		str(tut_signals["target"]) == "hangar_map"
		and str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_shop")
	tutorial.call("setup", steps, rects, steps.size() - 1, true)
	_check("tutoriel : dernière étape, bouton Ouvrir la carte", tut_next != null
		and tut_next.text == UX_TEXTS.t("UX_TUT_OPEN_MAP"))
	if tut_next != null:
		tut_next.pressed.emit()
	_check("tutoriel : fin signalée", bool(tut_signals["finished"]))
	tutorial.call("handle_key", KEY_ESCAPE)
	_check("tutoriel : Échap passe", bool(tut_signals["skipped"]))
	tutorial.call("setup", steps, rects, 0, true)
	var hidden_step := str((tutorial.call("current_step") as Dictionary).get("id", ""))
	var hidden_key := InputEventKey.new()
	hidden_key.keycode = KEY_ENTER
	hidden_key.pressed = true
	tutorial.call("_unhandled_key_input", hidden_key)
	_check("tutoriel hors de l'arbre : touche ignorée",
		str((tutorial.call("current_step") as Dictionary).get("id", "")) == hidden_step)
	tutorial.free()
	# Tutoriel actif : surcouche présente sur le hangar.
	UxState.reset_memory()
	var hangar_tutorial := _instantiate("hangar", state, {"renderMode": false})
	if hangar_tutorial != null:
		var hangar_tut = hangar_tutorial.call("get_tutorial_overlay")
		_check("hangar : tutoriel superposé au premier lancement", hangar_tut != null
			and int(hangar_tut.call("step_count")) == 7)
		var hangar_rects: Dictionary = hangar_tutorial.call("_tutorial_rects")
		_check("hangar : cibles du tutoriel présentes", hangar_rects.has("store")
			and hangar_rects.has("ship_upgrade") and hangar_rects.has("launch"))
		var hangar_overlay = hangar_tutorial.get("overlay")
		if hangar_overlay != null:
			hangar_overlay.call("_tutorial_select_module")
			_check("hangar : cible stock sélectionne un vrai module",
				hangar_overlay.call("selected_module") != null)
		UxState.skip_tutorial()
		hangar_tutorial.call("_sync_tutorial")
		_check("hangar : Passer retire la surcouche", hangar_tutorial.call("get_tutorial_overlay") == null)
		_release(hangar_tutorial)
	UxState.reset_memory()
	_end()


func _test_selection_complete() -> void:
	## Chaque écran jouable doit se piloter au clavier, à la manette et au
	## tactile (ou à la souris), avec un focus visible et un retour B/Échap.
	_start("sélection complète")

	# Tutoriel : tactile, clavier/manette, focus.
	var tutorial := UX_TUTORIAL.new()
	var steps := UX_GUIDE.tutorial_steps("hangar", false)
	var rects := {"grid": Rect2(16, 96, 300, 280),
		"ship_upgrade": Rect2(330, 360, 140, 40), "launch": Rect2(650, 400, 150, 50)}
	tutorial.call("setup", steps, rects, 0, false)
	var tut_events := {"step": 0, "skipped": 0}
	tutorial.step_changed.connect(func(index: int) -> void: tut_events["step"] = index)
	tutorial.skipped.connect(func() -> void: tut_events["skipped"] = int(tut_events["skipped"]) + 1)
	var tut_rects: Dictionary = tutorial.call("button_rects")
	var next_rect: Rect2 = tut_rects["next"]
	_check("tutoriel : toucher Suivant avance",
		tutorial.call("handle_touch", next_rect.get_center()) and int(tut_events["step"]) == 1)
	_check("tutoriel : manette A valide le focus",
		tutorial.call("handle_pad_button", JOY_BUTTON_A) and int(tut_events["step"]) == 2)
	var tut_focus_before: String = str(tutorial.call("_current_focus_key"))
	_check("tutoriel : croix change le focus",
		tutorial.call("handle_pad_button", JOY_BUTTON_DPAD_RIGHT)
		and str(tutorial.call("_current_focus_key")) != tut_focus_before)
	_check("tutoriel : manette B passe",
		tutorial.call("handle_pad_button", JOY_BUTTON_B) and int(tut_events["skipped"]) == 1)
	var skip_rect: Rect2 = (tutorial.call("button_rects") as Dictionary)["skip"]
	_check("tutoriel : toucher Passer",
		tutorial.call("handle_touch", skip_rect.get_center()) and int(tut_events["skipped"]) == 2)
	tutorial.free()

	# Pause : flèches et manette A/B.
	var game_screen := GameScreen.new()
	var pause_stage := Control.new()
	pause_stage.size = Vector2(App.STAGE_SIZE)
	game_screen.add_child(pause_stage)
	game_screen.set("_stage", pause_stage)
	game_screen.call("_build_pause_layer")
	game_screen.set("_paused", true)
	_check("pause : flèche bas change le focus",
		game_screen.call("_handle_pause_key", _nav_key(KEY_DOWN)))
	_check("pause : manette B reprend",
		game_screen.call("_handle_pause_joy_button", JOY_BUTTON_B)
		and not bool(game_screen.get("_paused")))
	game_screen.set("_paused", true)
	_check("pause : manette A valide Reprendre",
		game_screen.call("_handle_pause_joy_button", JOY_BUTTON_A)
		and not bool(game_screen.get("_paused")))
	game_screen.free()

	# Accueil : Tab parcourt le focus.
	var menu_screen := _instantiate("main_menu", ShipState.create_default())
	var menu_overlay = menu_screen.get("overlay") if menu_screen != null else null
	_check("accueil : overlay présent", menu_overlay != null)
	if menu_overlay != null:
		menu_overlay.set("_hover_key", "")
		menu_overlay.call("_gui_input", _nav_key(KEY_TAB))
		_check("accueil : Tab sélectionne un bouton",
			not str(menu_overlay.get("_hover_key")).is_empty())
	_release(menu_screen)

	# Boutique : clavier, manette, focus visible, fermeture, langue.
	var shop_screen := _instantiate("shop", ShipState.create_default())
	var shop_overlay = shop_screen.get("overlay") if shop_screen != null else null
	_check("boutique : overlay présent", shop_overlay != null)
	if shop_overlay != null:
		var shop_back := {"count": 0}
		shop_overlay.back_requested.connect(func() -> void:
			shop_back["count"] = int(shop_back["count"]) + 1)
		_check("boutique : clavier navigue",
			shop_overlay.call("_handle_key", _nav_key(KEY_TAB)))
		_check("boutique : manette navigue",
			shop_overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_RIGHT))
		_check("boutique : focus visible", bool(shop_overlay.get("_focus_visible")))
		var shop_inventory: Array = shop_overlay.call("_inventory_modules")
		if not shop_inventory.is_empty():
			shop_overlay.set("mouse_position", shop_overlay.call("_inventory_slot_center", 0))
			shop_overlay.call("_set_focus", "inv:" + (shop_inventory[0] as ShipModule).id)
			shop_overlay.set("_focus_visible", true)
			var focus_recorder := DrawRecorder.new()
			shop_overlay.call("_paint_focus", focus_recorder)
			var focused_inventory := str(shop_overlay.get("_inventory_selected_id"))
			shop_overlay.set("_focus_key", "trash")
			var trash_recorder := DrawRecorder.new()
			shop_overlay.call("_paint_focus", trash_recorder)
			_check("boutique : survol souris ignoré et aucun anneau décalé pendant le focus inventaire",
				shop_overlay.call("_inventory_hover_module") == null
				and focused_inventory == (shop_inventory[0] as ShipModule).id
				and focus_recorder.rects.is_empty()
				and trash_recorder.rects.is_empty())
		_check("boutique : Échap ferme",
			shop_overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
			and int(shop_back["count"]) == 1)
		_check("boutique : B ferme",
			shop_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(shop_back["count"]) == 2)
	var live_shop := ShopOverlay.new()
	live_shop.call("_ready")
	_check("boutique : langue connectée",
		Localizer.language_changed.is_connected(
			Callable(live_shop, "_on_language_changed")))
	live_shop.free()
	_release(shop_screen)

	# Atelier : focus initial, navigation, B retour, langue.
	var craft_state := ShipState.create_default()
	craft_state.engineers = 4
	craft_state.crystals_r = 2
	craft_state.crystals_g = 2
	craft_state.crystals_b = 2
	var craft_screen := _instantiate("craft", craft_state)
	var craft_overlay = craft_screen.get("overlay") if craft_screen != null else null
	_check("atelier : overlay présent", craft_overlay != null)
	if craft_overlay != null:
		var craft_focus_before: String = str(craft_overlay.call("focus_key"))
		_check("atelier : focus initial",
			not craft_focus_before.is_empty()
			and (craft_overlay.call("focus_rect") as Rect2).size.x > 0.0)
		_check("atelier : Tab change le focus",
			craft_overlay.call("_handle_key", _nav_key(KEY_TAB))
			and str(craft_overlay.call("focus_key")) != craft_focus_before)
		_check("atelier : manette navigue",
			craft_overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_DOWN))
		var craft_back := {"count": 0}
		craft_overlay.back_requested.connect(func() -> void:
			craft_back["count"] = int(craft_back["count"]) + 1)
		_check("atelier : B retour",
			craft_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(craft_back["count"]) == 1)
	var live_craft := CraftOverlay.new()
	live_craft.call("_ready")
	_check("atelier : langue connectée",
		Localizer.language_changed.is_connected(
			Callable(live_craft, "_on_language_changed")))
	live_craft.free()
	_release(craft_screen)

	# Réglages : navigation, confirmation OUI/NON, retour.
	var settings_screen := _instantiate("settings", ShipState.create_default())
	var settings_overlay = settings_screen.get("overlay") if settings_screen != null else null
	_check("réglages : overlay présent", settings_overlay != null)
	if settings_overlay != null:
		settings_overlay.call("_move_focus", 1)
		_check("réglages : focus visible", bool(settings_overlay.get("_focus_visible")))
		settings_overlay.set("_focus_key", "reset")
		settings_overlay.call("_confirm_focus")
		_check("réglages : confirmation OUI/NON ouverte",
			bool(settings_overlay.get("show_confirm"))
			and str(settings_overlay.get("_focus_key")) == "yes")
		settings_overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
		_check("réglages : Échap ferme la confirmation",
			not bool(settings_overlay.get("show_confirm"))
			and str(settings_overlay.get("_focus_key")) == "reset")
		var settings_back := {"count": 0}
		settings_overlay.back_requested.connect(func() -> void:
			settings_back["count"] = int(settings_back["count"]) + 1)
		_check("réglages : manette B retour",
			settings_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(settings_back["count"]) == 1)
	_release(settings_screen)

	# Détails, records, winroom : Entrée/Espace/A/B et focus visible.
	var details_screen := _instantiate("details", ShipState.create_default())
	var details_overlay = details_screen.get("overlay") if details_screen != null else null
	_check("détails : overlay présent", details_overlay != null)
	if details_overlay != null:
		var details_back := {"count": 0}
		details_overlay.back_requested.connect(func() -> void:
			details_back["count"] = int(details_back["count"]) + 1)
		_check("détails : Entrée valide le retour",
			details_overlay.call("_handle_key", _nav_key(KEY_ENTER))
			and bool(details_overlay.get("_focus_visible"))
			and int(details_back["count"]) == 1)
		_check("détails : manette B retour",
			details_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(details_back["count"]) == 2)
		_check("détails : manette A retour",
			details_overlay.call("_handle_joypad_button", JOY_BUTTON_A)
			and int(details_back["count"]) == 3)
	_release(details_screen)

	var records_screen := _instantiate("records", ShipState.create_default())
	var records_overlay = records_screen.get("overlay") if records_screen != null else null
	_check("records : overlay présent", records_overlay != null)
	if records_overlay != null:
		var records_back := {"count": 0}
		records_overlay.back_requested.connect(func() -> void:
			records_back["count"] = int(records_back["count"]) + 1)
		_check("records : Tab change le focus",
			records_overlay.call("_handle_key", _nav_key(KEY_TAB))
			and bool(records_overlay.get("_focus_visible")))
		_check("records : Entrée valide",
			records_overlay.call("_handle_key", _nav_key(KEY_ENTER))
			and int(records_back["count"]) == 1)
		_check("records : manette A valide",
			records_overlay.call("_handle_joypad_button", JOY_BUTTON_A)
			and int(records_back["count"]) == 2)
		_check("records : manette B retour",
			records_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(records_back["count"]) == 3)
	_release(records_screen)

	var winroom_screen := _instantiate("winroom", ShipState.create_default())
	var winroom_overlay = winroom_screen.get("overlay") if winroom_screen != null else null
	_check("winroom : overlay présent", winroom_overlay != null)
	if winroom_overlay != null:
		var winroom_close := {"count": 0}
		winroom_overlay.close_requested.connect(func() -> void:
			winroom_close["count"] = int(winroom_close["count"]) + 1)
		_check("winroom : flèche affiche le focus",
			winroom_overlay.call("_handle_key", _nav_key(KEY_LEFT))
			and bool(winroom_overlay.get("_focus_visible")))
		_check("winroom : Entrée ferme",
			winroom_overlay.call("_handle_key", _nav_key(KEY_ENTER))
			and int(winroom_close["count"]) == 1)
		_check("winroom : manette A ferme",
			winroom_overlay.call("_handle_joypad_button", JOY_BUTTON_A)
			and int(winroom_close["count"]) == 2)
		_check("winroom : manette B ferme",
			winroom_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(winroom_close["count"]) == 3)
	_release(winroom_screen)

	# Carte : multi-colonnes clavier, boutons Tab/Entrée, manette.
	var map_screen := _instantiate("map", ShipState.create_default())
	var map_overlay = map_screen.get("overlay") if map_screen != null else null
	_check("carte : overlay présent", map_overlay != null)
	if map_overlay != null:
		var level_before: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		map_overlay.call("_gui_input", _nav_key(KEY_RIGHT))
		var level_after: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		_check("carte : flèche droite change de colonne",
			level_after == level_before + 1,
			"%d -> %d" % [level_before, level_after])
		map_overlay.call("_gui_input", _nav_key(KEY_TAB))
		_check("carte : Tab cible un bouton",
			not str(map_overlay.get("_button_focus")).is_empty())
		var map_details := {"count": 0}
		map_overlay.details_requested.connect(func(_x: int, _y: int) -> void:
			map_details["count"] = int(map_details["count"]) + 1)
		map_overlay.set("_button_focus", "info")
		map_overlay.call("_gui_input", _nav_key(KEY_ENTER))
		_check("carte : Entrée active INFOS",
			int(map_details["count"]) == 1)
		map_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_Y))
		_check("carte : manette Y active INFOS",
			int(map_details["count"]) == 2)
		var level_before_pad: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		map_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_DPAD_RIGHT))
		var level_after_pad: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		_check("carte : croix droite change de colonne",
			level_after_pad == level_before_pad + 1)
	_release(map_screen)

	# Trophées : focus clavier, manette, tactile, retour souris après toucher.
	var trophy_screen := _instantiate("trophies", ShipState.create_default())
	var trophy_overlay = trophy_screen.get("overlay") if trophy_screen != null else null
	_check("trophées : overlay présent", trophy_overlay != null)
	if trophy_overlay != null:
		var trophy_close := {"count": 0}
		trophy_overlay.close_requested.connect(func() -> void:
			trophy_close["count"] = int(trophy_close["count"]) + 1)
		var trophy_focus_before: String = str(trophy_overlay.get("_focus_key"))
		trophy_overlay.call("_gui_input", _nav_key(KEY_TAB))
		_check("trophées : Tab change le focus",
			str(trophy_overlay.get("_focus_key")) != trophy_focus_before)
		trophy_overlay.set("_focus_key", "close")
		trophy_overlay.call("_gui_input", _nav_key(KEY_ENTER))
		_check("trophées : Entrée ferme",
			int(trophy_close["count"]) == 1)
		trophy_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_DPAD_LEFT))
		trophy_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_B))
		_check("trophées : manette B ferme",
			int(trophy_close["count"]) == 2)
		var close_center: Vector2 = TrophyOverlay.CLOSE_RECT.get_center()
		var press := InputEventScreenTouch.new()
		press.position = close_center
		press.pressed = true
		trophy_overlay.call("_gui_input", press)
		_check("trophées : toucher actif", bool(trophy_overlay.get("_touch_active")))
		var release_touch := InputEventScreenTouch.new()
		release_touch.position = close_center
		release_touch.pressed = false
		trophy_overlay.call("_gui_input", release_touch)
		_check("trophées : toucher Fermer ferme",
			int(trophy_close["count"]) == 3)
		var motion := InputEventMouseMotion.new()
		motion.position = Vector2(10, 10)
		trophy_overlay.call("_gui_input", motion)
		_check("trophées : souris active après toucher",
			not bool(trophy_overlay.get("_touch_active")))
	_release(trophy_screen)

	# Faille : clavier et manette entre Retour et Lancer.
	var farm = (load("res://scripts/farm/farm_screen.gd") as GDScript).new()
	farm.call("_handle_key", _nav_key(KEY_LEFT))
	_check("faille : flèche gauche sélectionne Retour",
		str(farm.get("_focus")) == "back" and bool(farm.get("_focus_visible")))
	farm.call("_handle_key", _nav_key(KEY_RIGHT))
	_check("faille : flèche droite sélectionne Lancer",
		str(farm.get("_focus")) == "launch")
	farm.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_DPAD_LEFT))
	_check("faille : manette sélectionne Retour", str(farm.get("_focus")) == "back")
	farm.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_DPAD_RIGHT))
	_check("faille : manette sélectionne Lancer", str(farm.get("_focus")) == "launch")
	farm.free()

	# Hangar : focus clavier/manette, module sélectionnable, B annule.
	var hangar_state := ShipState.create_default()
	var hangar := HangarOverlay.new()
	hangar.size = Vector2(App.STAGE_SIZE)
	hangar.apply_stage_layout(Vector2(App.STAGE_SIZE))
	hangar.set_state(hangar_state, "")
	_check("hangar : focus initial",
		not (hangar.call("_focus_keys") as Array).is_empty())
	hangar.set("_focus_key", "ship_upgrade")
	hangar.set("_focus_visible", true)
	var hangar_before: String = str(hangar.get("_focus_key"))
	_check("hangar : Tab change le focus",
		hangar.call("_handle_key", _nav_key(KEY_TAB))
		and str(hangar.get("_focus_key")) != hangar_before)
	_check("hangar : manette navigue",
		hangar.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_DPAD_RIGHT)))
	var ship_module: ShipModule = hangar_state.get_ship_modules()[0]
	hangar.set("_focus_key", "module:" + ship_module.id)
	hangar.call("_activate_focus")
	_check("hangar : A sélectionne un module",
		str(hangar.get("_key_move_id")) == ship_module.id
		and str(hangar.get("selected_id")) == ship_module.id)
	hangar.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_B))
	_check("hangar : B annule le déplacement",
		str(hangar.get("_key_move_id")).is_empty()
		and bool(hangar.get("_focus_visible")))
	hangar.free()
	_end()


func _test_sharp_ui_corners() -> void:
	## Panneaux des écrans boutique, atelier, records, trophées, winroom, carte et
	## détails : coins opaques (coins vifs), y compris le remplissage intérieur.
	## Boutons HD (originaux depuis le 23 décembre 2026,
	## tools/build_original_buttons.py) : coins du panneau opaques dans une marge
	## transparente, bordure d'accent conservée.
	_start("coins vifs")
	var specs := [
		{"id": 2, "frames": [0], "label": "bouton lecture carré",
			"points": [Vector2i(23, 23), Vector2i(472, 23),
				Vector2i(23, 472), Vector2i(472, 472)]},
		{"id": 3, "frames": [0, 1], "label": "bouton vert large",
			"points": [Vector2i(13, 13), Vector2i(1006, 13),
				Vector2i(13, 238), Vector2i(1006, 238)]},
		{"id": 4, "frames": [0, 1], "label": "bouton fermer",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 10, "frames": [0], "label": "panneau Pic_panel",
			"points": [Vector2i(0, 0), Vector2i(495, 0),
				Vector2i(0, 479), Vector2i(495, 479)]},
		{"id": 21, "frames": [0, 1], "label": "carte trophée verrouillée",
			"points": [Vector2i(0, 2), Vector2i(1024, 2),
				Vector2i(0, 1001), Vector2i(1024, 1001)]},
		{"id": 68, "frames": [0], "label": "panneau de stock",
			"points": [Vector2i(3, 46), Vector2i(1462, 48),
				Vector2i(114, 1740), Vector2i(130, 1734)]},
		{"id": 77, "frames": [0], "label": "panneau de description",
			"points": [Vector2i(10, 2), Vector2i(400, 2),
				Vector2i(10, 505), Vector2i(1740, 100)]},
		{"id": 78, "frames": [0], "full_corners": true, "label": "portrait carte"},
		{"id": 100, "frames": [0, 1], "label": "bouton retour",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 105, "frames": [0, 1], "label": "bouton info",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 129, "frames": [0], "label": "cadre vendre",
			"points": [Vector2i(0, 0), Vector2i(447, 0),
				Vector2i(0, 447), Vector2i(447, 447)]},
		{"id": 131, "frames": [0], "label": "compteur cristaux",
			"points": [Vector2i(0, 0), Vector2i(982, 0),
				Vector2i(0, 206), Vector2i(982, 206)]},
		{"id": 144, "frames": [0, 1], "label": "bouton valider",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 156, "frames": [0], "full_corners": true, "label": "portrait ingénieur"},
		{"id": 166, "frames": [0], "full_corners": true, "label": "portrait boutique"},
	]
	for spec_value in specs:
		var spec: Dictionary = spec_value
		var ok := true
		var detail := ""
		for frame_value in spec["frames"]:
			var frame := int(frame_value)
			var texture := HangarAssets.texture(int(spec["id"]), frame)
			if texture == null:
				ok = false
				detail = "texture absente"
				break
			var image := texture.get_image()
			if image == null or image.is_empty():
				ok = false
				detail = "image absente"
				break
			var points: Array = spec.get("points", [])
			if bool(spec.get("full_corners", false)):
				points = [Vector2i(0, 0),
					Vector2i(image.get_width() - 1, 0),
					Vector2i(0, image.get_height() - 1),
					Vector2i(image.get_width() - 1, image.get_height() - 1)]
			for point_value in points:
				var color := image.get_pixelv(point_value)
				if color.a < 0.8:
					ok = false
					detail = "frame %d pixel %s alpha %.2f" % [frame,
						str(point_value), color.a]
					break
			if not ok:
				break
		_check("coins vifs : %s" % str(spec["label"]), ok, detail)
	var panel := HangarAssets.texture(10, 0)
	var panel_ok := false
	var panel_shadow_ok := false
	if panel != null:
		var panel_image := panel.get_image()
		if panel_image != null and not panel_image.is_empty():
			var fill := panel_image.get_pixel(20, 20)
			panel_ok = fill.r > 0.15 and fill.g > 0.25 and fill.b > 0.2
			panel_shadow_ok = true
			for point_value in [Vector2i(0, 480), Vector2i(495, 480),
					Vector2i(0, 503), Vector2i(495, 503)]:
				var shadow := panel_image.get_pixelv(point_value)
				if shadow.a < 0.3 or shadow.a > 0.5 \
						or maxf(shadow.r, maxf(shadow.g, shadow.b)) > 0.1:
					panel_shadow_ok = false
					break
	_check("panneau Pic_panel : remplissage intérieur à coins vifs", panel_ok)
	_check("panneau Pic_panel : ombre basse à coins vifs", panel_shadow_ok)
	# Coins intérieurs : la bordure et le remplissage doivent être carrés, pas
	# seulement le coin extérieur opaque.
	var inner_specs := [
		{"id": 4, "frames": [0, 1], "label": "bouton fermer",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 100, "frames": [0, 1], "label": "bouton retour",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 105, "frames": [0, 1], "label": "bouton info",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 144, "frames": [0, 1], "label": "bouton valider",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 3, "frames": [0, 1], "label": "bouton vert large",
			"points": [[Vector2i(13, 13), "accent"]]},
		{"id": 21, "frames": [0, 1], "label": "carte trophée verrouillée",
			"points": [[Vector2i(20, 20), "opaque"], [Vector2i(40, 40), "bright"]]},
		{"id": 131, "frames": [0], "label": "compteur cristaux",
			"points": [[Vector2i(8, 8), "light_olive"],
				[Vector2i(974, 8), "light_olive"],
				[Vector2i(8, 198), "light_olive"],
				[Vector2i(974, 198), "light_olive"],
				[Vector2i(20, 20), "dark_olive"],
				[Vector2i(962, 20), "dark_olive"],
				[Vector2i(20, 186), "dark_olive"],
				[Vector2i(962, 186), "dark_olive"]]},
		{"id": 68, "frames": [0], "label": "panneau de stock",
			"points": [[Vector2i(1462, 46), "dark"],
				[Vector2i(1440, 1740), "bar_gray"]]},
		# Le hublot circulaire du cadre gauche (380,480) reste intact.
		{"id": 77, "frames": [0], "label": "panneau de description",
			"points": [[Vector2i(10, 2), "dark"], [Vector2i(400, 2), "dark"],
				[Vector2i(10, 505), "dark"], [Vector2i(1745, 100), "opaque"],
				[Vector2i(380, 480), "opaque"]]},
	]
	for spec_value in inner_specs:
		var spec: Dictionary = spec_value
		var ok := true
		var detail := ""
		for frame_value in spec["frames"]:
			var frame := int(frame_value)
			var texture := HangarAssets.texture(int(spec["id"]), frame)
			if texture == null:
				ok = false
				detail = "texture absente"
				break
			var image := texture.get_image()
			if image == null or image.is_empty():
				ok = false
				detail = "image absente"
				break
			for point_value in spec["points"]:
				var point: Vector2i = point_value[0]
				var kind := str(point_value[1])
				if not _sharp_pixel_ok(image, point, kind):
					ok = false
					detail = "frame %d pixel %s (%s)" % [frame, str(point), kind]
					break
			if not ok:
				break
		_check("coins vifs intérieurs : %s" % str(spec["label"]), ok, detail)
	# Les joints des panneaux à contour noir gardent le gris de la bordure,
	# les arcs jaunes et la fenêtre de portrait (pas de bloc noir ajouté).
	var joint_checks := [
		{"id": 77, "label": "description", "points": [
			[Vector2i(30, 30), 0.15], [Vector2i(70, 10), 0.25],
			[Vector2i(1740, 100), 0.25]]},
		{"id": 68, "label": "stock", "points": [
			[Vector2i(10, 50), 0.30], [Vector2i(30, 70), 0.18],
			[Vector2i(130, 1740), 0.30]]},
	]
	for joint_value in joint_checks:
		var joint: Dictionary = joint_value
		var texture := HangarAssets.texture(int(joint["id"]), 0)
		var colors_ok := texture != null
		var image: Image = texture.get_image() if texture != null else null
		if image == null or image.is_empty():
			colors_ok = false
		else:
			for point_value in joint["points"]:
				var pixel: Vector2i = point_value[0]
				var color := image.get_pixelv(pixel)
				if color.a < 0.8 or maxf(color.r, maxf(color.g, color.b)) < float(point_value[1]):
					colors_ok = false
					break
		_check("coins vifs : joint gris sans bloc noir (%s)" % str(joint["label"]),
			colors_ok)
	var desc_texture := HangarAssets.texture(77, 0)
	var desc_image: Image = desc_texture.get_image() if desc_texture != null else null
	var desc_ok := desc_image != null and not desc_image.is_empty()
	if desc_ok:
		var arc_a := desc_image.get_pixel(50, 442)
		var arc_b := desc_image.get_pixel(1700, 111)
		desc_ok = arc_a.r > 0.6 and arc_a.g > 0.5 and arc_a.b < 0.1 \
			and arc_b.r > 0.6 and arc_b.g > 0.5 and arc_b.b < 0.1
	_check("panneau description : arcs jaunes conservés", desc_ok)
	var window_ok := desc_image != null and not desc_image.is_empty() \
		and desc_image.get_pixel(100, 100).a < 0.05 \
		and desc_image.get_pixel(80, 80).a < 0.05
	_check("panneau description : fenêtre de portrait restée transparente", window_ok)
	var stock_texture := HangarAssets.texture(68, 0)
	var stock_image: Image = stock_texture.get_image() if stock_texture != null else null
	var stock_ok := stock_image != null and not stock_image.is_empty() \
		and stock_image.get_pixel(1448, 1740).a < 0.05
	_check("panneau stock : extrémité biseautée droite non remplie", stock_ok)
	var state := ShipState.create_default()
	var screen := _instantiate("records", state)
	if screen == null:
		_check("records : écran construit", false)
	else:
		var base_view = screen.get("_base_view")
		var hidden_names: PackedStringArray = base_view.get("hidden_names") \
			if base_view != null else PackedStringArray()
		_check("records : empilement tourné waiter masqué", hidden_names.has("waiter"))
		var recorder := DrawRecorder.new()
		var records_skin := preload("res://scripts/menu/records_skin.gd")
		records_skin.draw(recorder, state, "", Vector2(820, 480))
		var back_rect: Rect2 = RecordsOverlay.BACK_RECT
		var back_framed := false
		for rect_value in recorder.rects:
			var entry: Dictionary = rect_value
			if (entry.get("rect", Rect2()) as Rect2) == back_rect:
				back_framed = true
				break
		_check("records : bouton retour encadré, aucun bouton lecture inerte",
			recorder.draws.is_empty() and back_framed,
			"%d dessins / cadre=%s" % [recorder.draws.size(), str(back_framed)])
		var career_state := ShipState.create_default()
		career_state.completed_levels = {0: true, 1: true, 2: true}
		career_state.unlocked_modules = [[10, 1], [15, 1], [50, 1]]
		career_state.achievements = {"first": true, "boss": true}
		career_state.ship_level = 4
		career_state.farm_best_wave = 7
		career_state.farm_runs = 3
		career_state.farm_total_crystals = 123
		var catalog_types := 20
		if career_state.catalog != null and not career_state.catalog.type_order.is_empty():
			catalog_types = career_state.catalog.type_order.size()
		var career: Array = records_skin.career_lines(career_state)
		var career_ok := career.size() == 5 \
			and str(career[0]) == DataStore.get_text("UI_RECORDS_CAREER_LEVELS", "default") % 3 \
			and str(career[1]) == DataStore.get_text("UI_RECORDS_CAREER_MODULES", "default") % [3, catalog_types] \
			and str(career[2]) == DataStore.get_text("UI_RECORDS_CAREER_TROPHIES", "default") % 2 \
			and str(career[3]) == DataStore.get_text("UI_RECORDS_CAREER_FLEET", "default") \
				% [4, ShipState.MAX_SHIP_LEVEL, career_state.get_ship_modules().size()] \
			and str(career[4]) == DataStore.get_text("UI_RECORDS_CAREER_RIFT", "default") % [7, 3, 123]
		_check("records : objectifs de carrière calculés depuis la progression",
			career_ok, str(career))
		_check("records : objectifs de carrière vides sans état",
			records_skin.career_lines(null).is_empty())
		career_state.record_battle(0, 0, {
			"won": true, "levelNumber": 4, "frames": 1800, "damageDealt": 210,
			"damageTaken": 35, "kills": 9, "shots": 40, "hits": 24,
			"accuracy": 60, "bonus": 7, "rating": 255, "bestRating": 255,
		})
		var battle_lines: Array = records_skin.battle_lines(career_state)
		_check("records : lignes de combat et record personnel",
			battle_lines.size() == 2 \
			and str(battle_lines[0]) == DataStore.get_text("UI_RECORDS_BATTLES", "default") \
				% [210, 35, 9] \
			and str(battle_lines[1]) == DataStore.get_text("UI_RECORDS_BEST", "default") \
				% [255, 4, "00:30"], str(battle_lines))
		_check("records : lignes de combat vides sans état",
			records_skin.battle_lines(null).is_empty())
		_release(screen)
	_end()
