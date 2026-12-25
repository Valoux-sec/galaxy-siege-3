extends "res://scripts/menu/menu_layout_tests.gd"


func _test_records_history() -> void:
	_start("records : historique économique")
	var state := _audit_history_state()
	var screen := _instantiate("records", state)
	_check("records historique : écran construit", screen != null)
	if screen == null:
		_end()
		return
	var overlay = screen.get("overlay")
	var skin := preload("res://scripts/menu/records_skin.gd")
	var geometry := preload("res://scripts/menu/records_geometry.gd")
	var back_count := {"count": 0}
	overlay.back_requested.connect(func() -> void:
		back_count["count"] = int(back_count["count"]) + 1)
	var button_rect: Rect2 = overlay.call("_rect_for", "history")
	_check("records historique : bouton présent sans chevaucher Retour",
		button_rect.size == Vector2(144, 52)
		and not button_rect.intersects(RecordsOverlay.BACK_RECT)
		and str(overlay.call("_key_at", button_rect.get_center())) == "history")
	var history_label := DataStore.get_text("UI_HISTORY_BUTTON")
	_check("records historique : bouton encadré dessiné avec historique",
		_records_has_text(skin, state, history_label))
	var empty_screen := _instantiate("records", ShipState.create_default())
	var empty_overlay = empty_screen.get("overlay") if empty_screen != null else null
	_check("records historique : bouton masqué sans historique",
		empty_overlay != null
		and not _records_has_text(skin, ShipState.create_default(), history_label)
		and str(empty_overlay.call("_key_at",
			(empty_overlay.call("_rect_for", "history") as Rect2).get_center())).is_empty())
	_release(empty_screen)
	var totals: Dictionary = skin.history_crystal_totals(state)
	var page_zero: Array = skin.history_page_entries(state, 0)
	_check("records historique : résumé des gains et dépenses",
		int(totals.get("gained", 0)) == 55 and int(totals.get("spent", 0)) == 90
		and int(skin.history_page_count(state)) == 2 and page_zero.size() == 7
		and int((page_zero[0] as Dictionary).get("seq", 0)) == 11
		and str((page_zero[0] as Dictionary).get("kind", "")) == "loot",
		"%s / %d" % [str(totals), page_zero.size()])
	_check("records historique : libellés et montants formatés",
		skin.history_entry_text({"kind": "buy", "detail": {"type": 10, "level": 1}})
			== DataStore.get_text("UI_HISTORY_KIND_BUY") % ProgressRules.module_name(10, 1)
		and skin.history_entry_text({"kind": "gather", "detail": {}})
			== DataStore.get_text("UI_HISTORY_KIND_GATHER")
		and skin.history_amount_text({"currency": "crystal", "amount": -5}) == "-5"
		and skin.history_amount_text({"currency": "G", "amount": 2}) == "+2 G"
		and skin.history_balance_text({"currency": "B", "balance": 7})
			== DataStore.get_text("UI_HISTORY_COLOR_BALANCE") % ["B", 7])
	overlay.call("_begin_press", button_rect.get_center())
	overlay.call("_end_press", button_rect.get_center())
	_check("records historique : clic sur le bouton ouvre le panneau",
		bool(overlay.get("_history_open")) and int(overlay.get("_history_page")) == 0
		and int(back_count["count"]) == 0)
	var panel_rect: Rect2 = overlay.call("_rect_for", "history_panel")
	var history_close_rect: Rect2 = overlay.call("_rect_for", "history_close")
	var totals_top := panel_rect.position.y + geometry.HISTORY_TOTALS_OFFSET \
		- HangarAssets.font().get_ascent(geometry.HISTORY_ROW_SIZE)
	_check("records historique : panneau centré et solde sous CLOSE",
		panel_rect.size == Vector2(600, 344)
		and is_equal_approx(panel_rect.get_center().x, 410.0)
		and Rect2(0, 0, 820, 480).encloses(panel_rect)
		and totals_top >= history_close_rect.end.y + 4.0,
		"panneau %s, CLOSE %s, solde haut %.1f" % [panel_rect, history_close_rect, totals_top])
	var prev_rect: Rect2 = overlay.call("_rect_for", "history_prev")
	var next_rect: Rect2 = overlay.call("_rect_for", "history_next")
	_check("records historique : précédent inactif en première page",
		str(overlay.call("_key_at", prev_rect.get_center())).is_empty()
		and str(overlay.call("_key_at", next_rect.get_center())) == "history_next")
	overlay.call("_begin_press", next_rect.get_center())
	overlay.call("_end_press", next_rect.get_center())
	_check("records historique : clic suivant passe à la page 2",
		int(overlay.get("_history_page")) == 1
		and str(overlay.call("_key_at", next_rect.get_center())).is_empty()
		and str(overlay.call("_key_at", prev_rect.get_center())) == "history_prev")
	overlay.call("_begin_press", prev_rect.get_center())
	overlay.call("_end_press", prev_rect.get_center())
	_check("records historique : clic précédent revient en page 1",
		int(overlay.get("_history_page")) == 0)
	# Tactile : toucher Suivant puis fermer.
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = next_rect.get_center()
	touch.pressed = true
	overlay.call("_gui_input", touch)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.position = next_rect.get_center()
	touch_up.pressed = false
	overlay.call("_gui_input", touch_up)
	_check("records historique : tactile suivant passe en page 2",
		int(overlay.get("_history_page")) == 1)
	var close_rect: Rect2 = overlay.call("_rect_for", "history_close")
	overlay.call("_begin_press", close_rect.get_center())
	overlay.call("_end_press", close_rect.get_center())
	_check("records historique : fermeture par le bouton sans quitter records",
		not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0
		and str(overlay.get("_focus_key")) == "history")
	# Clavier : Tab vers Historique, Entrée ouvre, flèches et Entrée tournent.
	overlay.set("_focus_key", "back")
	overlay.set("_focus_visible", false)
	_check("records historique : Tab atteint le bouton Historique",
		overlay.call("_handle_key", _nav_key(KEY_TAB))
		and str(overlay.get("_focus_key")) == "history")
	_check("records historique : Entrée ouvre le panneau",
		overlay.call("_handle_key", _nav_key(KEY_ENTER))
		and bool(overlay.get("_history_open"))
		and str(overlay.get("_focus_key")) == "history_close")
	overlay.call("_handle_key", _nav_key(KEY_RIGHT))
	_check("records historique : flèche droite atteint Suivant",
		str(overlay.get("_focus_key")) == "history_next")
	overlay.call("_handle_key", _nav_key(KEY_ENTER))
	_check("records historique : Entrée sur Suivant change de page",
		int(overlay.get("_history_page")) == 1
		and str(overlay.get("_focus_key")) == "history_prev")
	overlay.call("_handle_key", _nav_key(KEY_PAGEUP))
	_check("records historique : Page précédente revient en page 1",
		int(overlay.get("_history_page")) == 0)
	_check("records historique : Échap ferme le panneau sans quitter",
		overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
		and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Manette : A ouvre, A sur Suivant tourne, B ferme le panneau.
	overlay.set("_focus_key", "history")
	overlay.set("_focus_visible", false)
	_check("records historique : manette A ouvre le panneau",
		overlay.call("_handle_joypad_button", JOY_BUTTON_A)
		and bool(overlay.get("_history_open")))
	overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_RIGHT)
	overlay.call("_handle_joypad_button", JOY_BUTTON_A)
	_check("records historique : manette A sur Suivant tourne la page",
		int(overlay.get("_history_page")) == 1)
	_check("records historique : manette B ferme le panneau",
		overlay.call("_handle_joypad_button", JOY_BUTTON_B)
		and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Retour système : ferme d'abord le panneau, reste sur records.
	overlay.set("_focus_key", "history")
	overlay.call("_handle_key", _nav_key(KEY_ENTER))
	# Le mode rendu désactive handle_back : on repasse en mode jeu le temps
	# de vérifier que le retour système consomme d'abord le panneau.
	screen.set("_render_mode", false)
	var dismissed := bool(screen.call("handle_back"))
	screen.set("_render_mode", true)
	_check("records historique : retour système ferme le panneau d'abord",
		dismissed and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Grand écran : panneau centré, bouton ancré à droite.
	var logical := Vector2(1120.0, 480.0)
	overlay.apply_stage_layout(logical)
	var wide_button: Rect2 = overlay.call("_rect_for", "history")
	var wide_panel: Rect2 = overlay.call("_rect_for", "history_panel")
	_check("records historique 21:9 : bouton à droite et panneau centré",
		is_equal_approx(wide_button.end.x, logical.x - 40.0)
		and is_equal_approx(wide_panel.get_center().x, logical.x * 0.5)
		and Rect2(Vector2.ZERO, logical).encloses(wide_panel))
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	# Rendu du panneau : aucun texte hors cadre ni collision.
	overlay.call("_open_history")
	var canvas = _audit_new("records/historique-test")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	canvas.finalize()
	_check("records historique : panneau dessiné sans erreur de cadre",
		canvas.errors.is_empty() and not canvas.texts.is_empty(),
		_audit_detail(canvas.errors))
	_check("records historique : géométrie du panneau cohérente",
		geometry.history_button_rect() == geometry.history_button_rect(Vector2(820, 480))
		and geometry.history_panel_rect() == geometry.history_panel_rect(Vector2(820, 480)))
	_release(screen)
	_end()


func _test_legacy_user_data_migration() -> void:
	## Le renommage du projet change `user://` : les fichiers de l'ancien
	## dossier « Galaxy Siege 3 » doivent être copiés sans écraser l'existant.
	_start("migration du dossier utilisateur")
	var legacy_dir := ProjectSettings.globalize_path("user://reborn_migration_legacy_test")
	var target_dir := ProjectSettings.globalize_path("user://reborn_migration_target_test")
	for directory in [legacy_dir, target_dir]:
		_clear_test_directory(directory)
	DirAccess.make_dir_recursive_absolute(legacy_dir)
	DirAccess.make_dir_recursive_absolute(target_dir)
	var ship_text := "{\"saveVersion\":6,\"crystals\":42}\n"
	for file_name in ["galaxy_siege_ship.json", "galaxy_siege_ship.json.bak"]:
		var handle := FileAccess.open(legacy_dir.path_join(file_name), FileAccess.WRITE)
		if handle != null:
			handle.store_string(ship_text if file_name.ends_with(".json") else "ancien backup")
			handle.close()
	var locale_handle := FileAccess.open(target_dir.path_join("galaxy_siege_locale.json"),
		FileAccess.WRITE)
	if locale_handle != null:
		locale_handle.store_string("{\"language\":\"fr\"}\n")
		locale_handle.close()
	var summary: Dictionary = App.migrate_legacy_user_data(legacy_dir, target_dir)
	var ship_copy := target_dir.path_join("galaxy_siege_ship.json")
	var backup_copy := ship_copy + ".bak"
	var copied_ok := int(summary.get("copied", 0)) == 2 \
		and int(summary.get("skipped", 0)) == 0 and int(summary.get("failed", 0)) == 0 \
		and FileAccess.file_exists(ship_copy) \
		and FileAccess.get_file_as_string(ship_copy) == ship_text \
		and FileAccess.file_exists(backup_copy)
	var kept_ok := FileAccess.file_exists(target_dir.path_join("galaxy_siege_locale.json")) \
		and FileAccess.get_file_as_string(target_dir.path_join("galaxy_siege_locale.json")) \
			== "{\"language\":\"fr\"}\n"
	_check("migration : sauvegardes et .bak copiés sans écraser la langue existante",
		copied_ok and kept_ok, str(summary))
	var second: Dictionary = App.migrate_legacy_user_data(legacy_dir, target_dir)
	_check("migration : second lancement sans nouvelle copie",
		int(second.get("copied", 0)) == 0 and int(second.get("skipped", 0)) == 2
		and int(second.get("failed", 0)) == 0, str(second))
	var missing: Dictionary = App.migrate_legacy_user_data("", target_dir)
	_check("migration : dossier hérité absent sans erreur",
		int(missing.get("copied", 0)) == 0 and int(missing.get("failed", 0)) == 0,
		str(missing))
	_clear_test_directory(legacy_dir)
	_clear_test_directory(target_dir)
	_end()


func _test_settings_save_transfer() -> void:
	_start("réglages : export et import de sauvegarde")
	var dir := OS.get_temp_dir().path_join("gs3_settings_transfer_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var save_path := dir.path_join("profile.json")
	var state := ShipState.create_default()
	state.crystals = 456
	state.crystals_g = 9
	var screen := _instantiate("settings", state,
		{"renderMode": false, "savePath": save_path})
	_check("réglages : écran d'échange créé",
		screen != null and screen.get("overlay") != null)
	if screen != null and screen.get("overlay") != null:
		var overlay = screen.get("overlay")
		var export_center: Vector2 = SettingsOverlay.EXPORT_RECT.get_center()
		overlay.call("_begin_press", export_center)
		overlay.call("_end_press", export_center)
		var exported_code := str(screen.get("last_export_code"))
		_check("réglages : Exporter produit un code avec empreinte SHA-256 et un message",
			exported_code.begins_with(ShipState.EXPORT_PREFIX)
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_EXPORT_OK")
			and bool(overlay.get("status_ok")))
		state.crystals = 1
		var imported: Dictionary = screen.call("_apply_import_code", exported_code)
		_check("réglages : import restaure le profil et affiche le succès",
			bool(imported.get("ok", false)) and state.crystals == 456
			and state.crystals_g == 9
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_OK")
			and bool(overlay.get("status_ok")))
		var file_state := ShipState.new(ModuleCatalog.new())
		_check("réglages : import écrit la sauvegarde cible",
			file_state.load_from_file(save_path) and file_state.crystals == 456)
		var refused: Dictionary = screen.call("_apply_import_code", "code-invalide")
		_check("réglages : import invalide affiche l'erreur sans mutation",
			not bool(refused.get("ok", true)) and state.crystals == 456
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_ERR")
			and not bool(overlay.get("status_ok")))
		overlay.call("clear_status")
		_check("réglages : message d'état effaçable",
			str(overlay.get("status_message")).is_empty())
		# Un import valide demande d'abord confirmation : la progression
		# courante reste intacte tant que l'utilisateur n'a pas répondu oui.
		state.crystals = 7
		screen.call("_offer_import_code", exported_code)
		_check("réglages : import valide demande confirmation sans mutation",
			state.crystals == 7 and bool(overlay.get("show_confirm"))
			and str(overlay.get("confirm_mode")) == "import")
		var no_center: Vector2 = SettingsOverlay.CONFIRM_NO_RECT.get_center()
		overlay.call("_begin_press", no_center)
		overlay.call("_end_press", no_center)
		_check("réglages : refus de confirmation laisse la progression",
			state.crystals == 7 and not bool(overlay.get("show_confirm")))
		screen.call("_offer_import_code", exported_code)
		var yes_center: Vector2 = SettingsOverlay.CONFIRM_YES_RECT.get_center()
		overlay.call("_begin_press", yes_center)
		overlay.call("_end_press", yes_center)
		_check("réglages : confirmation applique l'import",
			state.crystals == 456 and state.crystals_g == 9
			and not bool(overlay.get("show_confirm"))
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_OK"))
		var import_clicks := [0]
		var export_clicks := [0]
		overlay.import_requested.connect(func() -> void:
			import_clicks[0] = int(import_clicks[0]) + 1)
		overlay.export_requested.connect(func() -> void:
			export_clicks[0] = int(export_clicks[0]) + 1)
		var import_center: Vector2 = SettingsOverlay.IMPORT_RECT.get_center()
		overlay.call("_begin_press", import_center)
		overlay.call("_end_press", import_center)
		_check("réglages : presse-papiers vide refusé sans mutation",
			state.crystals == 456 and not bool(overlay.get("status_ok"))
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_ERR"))
		overlay.call("_begin_press", export_center)
		overlay.call("_end_press", export_center)
		_check("réglages : boutons tactiles Exporter/Importer actifs",
			int(import_clicks[0]) == 1 and int(export_clicks[0]) == 1)
		_check("réglages : zones tactiles Exporter/Importer distinctes",
			str(overlay.call("_key_at", export_center)) == "export"
			and str(overlay.call("_key_at", import_center)) == "import")
		_release(screen)
	var dir_access := DirAccess.open(dir)
	if dir_access != null:
		for file_name in dir_access.get_files():
			dir_access.remove(file_name)
	DirAccess.remove_absolute(dir)
	_end()
