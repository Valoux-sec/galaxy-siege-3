extends "res://scripts/menu/menu_localization_endgame_tests.gd"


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


func _test_localization() -> void:
	## Les libellés codés en dur de la boutique, des records, du panneau de
	## victoire et de la Faille vivent dans Data/ui_texts.json. Le test vérifie
	## que l'overlay est aligné sur DataStore, que les marqueurs de format sont
	## identiques dans les trois langues, que chaque clé déclarée est utilisée
	## et que la bascule EN/FR/RU change réellement le texte affiché.
	_start("localisation")
	var previous_language := Localizer.language
	Localizer._apply("default", false)
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://Data/ui_texts.json"))
	var overlay: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		overlay = parsed as Dictionary
	var entries := {"default": {}, "fr": {}, "ru": {}}
	for language in ["default", "fr", "ru"]:
		var value: Variant = overlay.get(language, null)
		if typeof(value) == TYPE_DICTIONARY:
			entries[language] = value as Dictionary
	var keys := DataStore.ui_text_keys()
	var key_set := {}
	for key in keys:
		key_set[str(key)] = true
	var keys_aligned := DataStore.loaded and not keys.is_empty()
	for language in ["default", "fr", "ru"]:
		var language_entries: Dictionary = entries[language]
		if language_entries.size() != key_set.size():
			keys_aligned = false
		for key in language_entries.keys():
			if not key_set.has(str(key)):
				keys_aligned = false
		for key in key_set.keys():
			if not language_entries.has(key):
				keys_aligned = false
	var sizes: Array = []
	for language in ["default", "fr", "ru"]:
		var language_entries: Dictionary = entries[language]
		sizes.append(language_entries.size())
	_check("textes UI : clés alignées sur l'overlay", keys_aligned,
		"%d clés DataStore, overlay %s" % [keys.size(), str(sizes)])
	var complete := true
	var markers_ok := true
	var details: Array = []
	var default_entries: Dictionary = entries["default"]
	for key in key_set.keys():
		var expected_markers := _format_placeholders(str(default_entries.get(key, "")))
		for language in ["default", "fr", "ru"]:
			var language_entries: Dictionary = entries[language]
			var value: Variant = language_entries.get(key, null)
			if typeof(value) != TYPE_STRING or str(value).is_empty():
				complete = false
				details.append("%s:%s vide" % [language, key])
				continue
			if _format_placeholders(str(value)) != expected_markers:
				markers_ok = false
				details.append("%s:%s marqueurs" % [language, key])
	_check("textes UI : traductions complètes et marqueurs alignés",
		complete and markers_ok, ", ".join(details.slice(0, 5)))
	var sources := [
		"res://scripts/autoload/data_store.gd",
		"res://scripts/menu/language_select_screen.gd",
		"res://scripts/menu/main_menu_screen.gd",
		"res://scripts/menu/details_skin.gd",
		"res://scripts/game/game_win_panel_layout.gd",
		"res://scripts/hangar/hangar_overlay.gd",
		"res://scripts/hangar/hangar_overlay_core.gd",
		"res://scripts/hangar/hangar_overlay_paint.gd",
		"res://scripts/ship/ship_stats.gd",
		"res://scripts/craft/craft_overlay.gd",
		"res://scripts/craft/craft_skin.gd",
		"res://scripts/shop/shop_overlay.gd",
		"res://scripts/shop/shop_overlay_core.gd",
		"res://scripts/shop/shop_skin.gd",
		"res://scripts/menu/records_geometry.gd",
		"res://scripts/menu/records_skin.gd",
		"res://scripts/settings/settings_geometry.gd",
		"res://scripts/settings/settings_overlay.gd",
		"res://scripts/settings/settings_skin.gd",
		"res://scripts/settings/settings_screen.gd",
		"res://scripts/menu/main_menu_geometry.gd",
		"res://scripts/menu/trophy_geometry.gd",
		"res://scripts/game/game_ui.gd",
		"res://scripts/game/game_hud_skin.gd",
		"res://scripts/game/game_win_skin.gd",
		"res://scripts/game/win_panel_model.gd",
		"res://scripts/game/game_screen.gd",
		"res://scripts/game/game_screen_core.gd",
		"res://scripts/game/game_screen_state.gd",
		"res://scripts/game/farm_alerts.gd",
		"res://scripts/game/farm_run.gd",
		"res://scripts/game/game_view.gd",
		"res://scripts/game/level_environment.gd",
		"res://scripts/game/wave_manager.gd",
		"res://scripts/game/farm_boss_attack.gd",
		"res://scripts/farm/farm_screen.gd",
	]
	var regex := RegEx.new()
	regex.compile("\"UI_[A-Z0-9_]+\"")
	var referenced := {}
	for path in sources:
		var source := FileAccess.get_file_as_string(path)
		for result in regex.search_all(source):
			var found := result.get_string()
			referenced[found.substr(1, found.length() - 2)] = true
	var unknown: Array = []
	var unreferenced: Array = []
	for key in referenced.keys():
		if not key_set.has(str(key)):
			unknown.append(str(key))
	for key in key_set.keys():
		if not referenced.has(key):
			unreferenced.append(str(key))
	_check("textes UI : toutes les clés appelées existent",
		unknown.is_empty() and unreferenced.is_empty(),
		"%d clés, inconnues : %s, non référencées : %s" % [
			referenced.size(), str(unknown), str(unreferenced)])
	var default_ok := DataStore.get_text("UI_SHOP_TITLE") == "SHOP" \
		and DataStore.get_text("UI_WIN_PICK") == "Choose an upgrade:" \
		and DataStore.get_text("UI_FARM_EXTRACT") == "EXTRACT" \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "HISTORY" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "CONFIRM AGAIN" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply("fr", false)
	var fr_ok := DataStore.get_text("UI_SHOP_TITLE") == "BOUTIQUE" \
		and DataStore.get_text("UI_WIN_PICK") == "Choisissez une amélioration :" \
		and DataStore.get_text("UI_FARM_EXTRACT") == "EXTRAIRE" \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "HISTORIQUE" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "CONFIRMER À NOUVEAU" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply("ru", false)
	var ru_title := DataStore.get_text("UI_SHOP_TITLE")
	var ru_ok := ru_title != "SHOP" and ru_title != "" \
		and DataStore.get_text("UI_WIN_PICK") != "Choose an upgrade:" \
		and DataStore.get_text("UI_RECORDS_SCORE").contains("%d") \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "ИСТОРИЯ" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "ПОДТВЕРДИТЬ ЕЩЁ РАЗ" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply(previous_language, false)
	_check("localisation : textes par défaut en anglais", default_ok)
	_check("localisation : textes en français", fr_ok)
	_check("localisation : textes en russe", ru_ok)
	var restored_title := DataStore.get_text("UI_SHOP_TITLE")
	var expected_restored := DataStore.get_text("UI_SHOP_TITLE", previous_language) \
		if previous_language != "default" else "SHOP"
	_check("localisation : langue restaurée",
		Localizer.language == previous_language
		and restored_title == expected_restored)
	_end()
