class_name MenuTests
extends RefCounted
## Vérifications des trois écrans restaurés à l'étape 10.
##
## Les scènes sont instanciées avec `renderMode` pour ne jamais toucher au
## profil réel. Les contrôles portent sur le chargement des routes, la
## conservation de l'état, les cinq trophées et la validation de WINNER.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
## Toutes les routes d'écran du jeu : une scène qui ne se construit plus
## (comme trophées avant sa réparation) doit faire échouer la suite.
const ROUTES := ["main_menu", "trophies", "winroom", "craft",
	"settings", "shop", "map", "farm", "details", "records"]
const SCENES := {
	"main_menu": "res://scenes/main_menu.tscn",
	"trophies": "res://scenes/trophies.tscn",
	"winroom": "res://scenes/winroom.tscn",
	"craft": "res://scenes/craft.tscn",
	"settings": "res://scenes/settings.tscn",
	"shop": "res://scenes/shop.tscn",
	"map": "res://scenes/map.tscn",
	"farm": "res://scenes/farm.tscn",
	"details": "res://scenes/details.tscn",
	"records": "res://scenes/records.tscn",
}
## Chemin distinct du profil réel : les tests de cycle de vie WinRoom écrivent
## un vrai JSON pour vérifier le reset immédiat, la pause et la reprise.
const WINROOM_TEST_SAVE := "user://step10_winroom_reset_test.json"

var checks: Array = []
var failures: Array = []
var cases: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0


func run() -> Dictionary:
	_test_language_selector()
	_test_language_button()
	_test_hd_buttons()
	_test_routes()
	_test_layout()
	_test_main_menu()
	_test_main_menu_backdrop()
	_test_trophies()
	_test_winroom()
	_test_winroom_reset_refusal()
	_test_winroom_kill_during_save()
	_test_winroom_kill_partial_tmp()
	_test_winroom_stale_reset_marker()
	_test_winroom_stale_marker_backup()
	_test_winroom_close()
	_test_winroom_pause_resume()
	_test_game_pause()
	_test_craft()
	_test_secondary_screens()
	# Les écrans de cycle de vie ont pu lancer leur musique ; on libère les
	# lecteurs avant la sortie headless pour ne pas laisser de références.
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	return {
		"ok": failures.is_empty(),
		"version": App.VERSION,
		"checks": checks.size(),
		"failures": failures,
		"cases": cases,
	}


func _start(name: String) -> void:
	_case = name
	_case_checks = 0
	_case_failed = 0


func _end() -> void:
	cases.append({"case": _case, "checks": _case_checks, "ok": _case_failed == 0})


func _check(label: String, condition: bool, detail: String = "") -> void:
	_case_checks += 1
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		_case_failed += 1
		failures.append(entry)


func _test_language_selector() -> void:
	## Le sélecteur doit proposer EN, FR et RU, et changer réellement les
	## textes lus par les overlays.
	_start("langues")
	var original := Localizer.language
	_check("langue initiale EN", original == "default" and Localizer.label() == "EN")
	_check("français disponible", Localizer.set_language("fr"))
	_check("libellé FR", Localizer.label() == "FR")
	_check("textes français actifs",
		DataStore.get_text("SETTINGS") == "RÉGLAGES"
		and DataStore.get_text("CONTINUE") == "CONTINUER"
		and DataStore.get_text("FUEL") == "RÉSERVOIR"
		and DataStore.get_text("PAUSE") == "PAUSE")
	var languages: Dictionary = DataStore.data.get("texts", {}).get("languages", {})
	var en: Dictionary = languages.get("default", {})
	var fr: Dictionary = languages.get("fr", {})
	var ru: Dictionary = languages.get("ru", {})
	var empty_fr: Array[String] = []
	var missing_fr: Array[String] = []
	var extra_fr: Array[String] = []
	for key in fr.keys():
		if str(fr[key]).strip_edges().is_empty():
			empty_fr.append(str(key))
		if not en.has(key):
			extra_fr.append(str(key))
	for key in en.keys():
		if not fr.has(key):
			missing_fr.append(str(key))
	_check("143 libellés FR complets",
		fr.size() == 143 and empty_fr.is_empty()
		and missing_fr.is_empty() and extra_fr.is_empty())
	_check("tables EN/RU intactes", en.size() == 143 and ru.size() == 143)
	var cycled := Localizer.cycle_language()
	_check("cycle FR → RU", cycled == "ru" and Localizer.label() == "RU")
	cycled = Localizer.cycle_language()
	_check("cycle RU → EN", cycled == "default" and Localizer.label() == "EN")
	cycled = Localizer.cycle_language()
	_check("cycle EN → FR", cycled == "fr" and Localizer.label() == "FR")
	Localizer.set_language(original)
	_end()


func _test_language_button() -> void:
	## Le chemin réel du bouton du menu : pression puis relâchement dans
	## LANG_RECT, sans passer directement par Localizer.cycle_language().
	_start("langue bouton")
	var original := Localizer.language
	var screen := _instantiate("main_menu", ShipState.create_default())
	var overlay = screen.get("overlay") if screen != null else null
	var clicked := false
	if overlay != null:
		var center := Vector2(761, 50)
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = center
		overlay.call("_gui_input", press)
		var release := InputEventMouseButton.new()
		release.button_index = MOUSE_BUTTON_LEFT
		release.pressed = false
		release.position = center
		overlay.call("_gui_input", release)
		clicked = Localizer.language == "fr" and Localizer.label() == "FR"
	_check("clic sur le bouton langue → FR", clicked)
	Localizer.set_language(original)
	_release(screen)
	_end()


func _collect_mbutton_animations(value: Variant, found: Dictionary) -> void:
	if typeof(value) == TYPE_DICTIONARY:
		var node: Dictionary = value
		if str(node.get("class", "")) == "engine.MButton":
			var attrs_value: Variant = node.get("attrs", {})
			if typeof(attrs_value) == TYPE_DICTIONARY:
				var attrs: Dictionary = attrs_value
				if attrs.has("animation"):
					found[int(attrs["animation"])] = true
		for child in node.values():
			_collect_mbutton_animations(child, found)
	elif typeof(value) == TYPE_ARRAY:
		for child in value:
			_collect_mbutton_animations(child, found)


func _test_hd_buttons() -> void:
	## Chaque bouton PNG doit être remplacé par sa version HD, frame par
	## frame, sans toucher aux autres textures (vaisseaux, décors, etc.).
	_start("boutons HD")
	var required_ids: Array[int] = []
	var missing: Array[String] = []
	var textures: Dictionary = DataStore.data.get("textures", {}).get("textures", {})
	for key in textures.keys():
		var sprite_value: Variant = DataStore.get_texture(int(key)).get("sprite", {})
		var sprite: Dictionary = sprite_value if typeof(sprite_value) == TYPE_DICTIONARY else {}
		if HangarAssets.is_button_art(str(sprite.get("dir", ""))):
			required_ids.append(int(key))
	required_ids.sort()
	# Tous les MButton des scènes doivent être reconnus, même si leur nom ne
	# suit pas encore la convention des boutons d'interface.
	var mbuttons: Dictionary = {}
	_collect_mbutton_animations(DataStore.data.get("scenes", {}), mbuttons)
	for animation_id in mbuttons.keys():
		var sprite_value: Variant = DataStore.get_texture(int(animation_id)).get("sprite", {})
		var sprite: Dictionary = sprite_value if typeof(sprite_value) == TYPE_DICTIONARY else {}
		if not HangarAssets.is_button_art(str(sprite.get("dir", ""))):
			missing.append("MButton %d" % int(animation_id))
	var frames_checked := 0
	var manifest_ok := false
	var manifest_text := FileAccess.get_file_as_string(
		"res://assets/sprites/hd_buttons/manifest.json")
	var manifest_value: Variant = JSON.parse_string(manifest_text)
	if typeof(manifest_value) == TYPE_DICTIONARY:
		var records_value: Variant = (manifest_value as Dictionary).get("records", [])
		manifest_ok = typeof(records_value) == TYPE_ARRAY
	for animation_id in required_ids:
		var entry := DataStore.get_texture(animation_id)
		var sprite: Dictionary = entry.get("sprite", {})
		var size: Array = sprite.get("size", [])
		var original_width := int(size[0]) if size.size() > 0 else 0
		var original_height := int(size[1]) if size.size() > 1 else 0
		var frames := int(sprite.get("frames", 0))
		for frame in range(frames):
			var texture := HangarAssets.texture(animation_id, frame)
			frames_checked += 1
			var empty := true
			if texture != null:
				var image := texture.get_image()
				if image != null:
					var used := image.get_used_rect()
					empty = used.size.x <= 0 or used.size.y <= 0
			if texture == null or empty or original_width <= 0 or original_height <= 0 \
					or texture.get_width() < original_width * 4 \
					or texture.get_height() < original_height * 4 \
					or HangarAssets.display_size(texture) != Vector2(original_width, original_height):
				missing.append("%d:%d" % [animation_id, frame])
	if typeof(manifest_value) == TYPE_DICTIONARY:
		var records_value: Variant = (manifest_value as Dictionary).get("records", [])
		if typeof(records_value) == TYPE_ARRAY:
			manifest_ok = (records_value as Array).size() == frames_checked
	_check("tous les boutons PNG en HD, toutes frames",
		missing.is_empty() and frames_checked > 0 and manifest_ok,
		"%s / manifeste %s" % [str(missing), manifest_ok])
	_check("textures hors boutons non remplacées",
		not HangarAssets.is_button_art("Module_base") \
			and not HangarAssets.is_button_art("BG_mainMenu") \
			and HangarAssets.is_button_art("Btn_launch") \
			and HangarAssets.is_button_art("Pic_button"))
	_end()


func _test_routes() -> void:
	_start("routes")
	for route in ROUTES:
		_check("route déclarée : %s" % route, Router.ROUTES.has(route))
		_check("scène présente : %s" % route,
			ResourceLoader.exists(str(SCENES[route])))
	var pack := load(str(SCENES["main_menu"])) as PackedScene
	_check("menu principal instanciable", pack != null)
	_end()


func _test_layout() -> void:
	## Le stage doit remplir la largeur sur les formats proches, sans rogner le
	## contenu ; les formats très différents conservent leurs proportions.
	_start("layout")
	var stage := Control.new()
	stage.size = Vector2(App.STAGE_SIZE)
	STAGE_LAYOUT.apply(stage, Vector2(1280, 720))
	_check("16:9 remplit toute la fenêtre", stage.position.is_zero_approx()
		and is_equal_approx(stage.size.x * stage.scale.x, 1280.0)
		and is_equal_approx(stage.size.y * stage.scale.y, 720.0))
	STAGE_LAYOUT.apply(stage, Vector2(1920, 1111))
	_check("fenêtre maximisée réelle remplie", stage.position.is_zero_approx()
		and stage.scale.x > stage.scale.y
		and is_equal_approx(stage.size.x * stage.scale.x, 1920.0)
		and is_equal_approx(stage.size.y * stage.scale.y, 1111.0))
	STAGE_LAYOUT.apply(stage, Vector2(1536, 960))
	_check("16:10 remplit la largeur sans étirer", is_zero_approx(stage.position.x)
		and stage.scale.is_equal_approx(Vector2.ONE * stage.scale.x)
		and is_equal_approx(stage.size.x * stage.scale.x, 1536.0),
		"%s / %s / %.2f" % [stage.position, stage.scale, stage.size.x * stage.scale.x])
	STAGE_LAYOUT.apply(stage, Vector2(3440, 1440))
	_check("ultra-large conserve les proportions",
		stage.scale.is_equal_approx(Vector2.ONE * stage.scale.x))
	stage.free()
	_end()


func _test_main_menu() -> void:
	_start("main-menu")
	var state := ShipState.create_default()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check("état conservé", screen.call("get_state") == state)
	_check("continuer vers le hangar", str(screen.call("continue_route")) == "hangar")
	_check("overlay présent", screen.get("overlay") != null)
	_check("quatre boutons", screen.get("overlay") != null
		and _overlay_rects(screen.get("overlay")))
	_release(screen)
	_end()


func _test_main_menu_backdrop() -> void:
	## Le fond fourni est obligatoire : il est chargé, couvre l'écran sans
	## déformation et masque toujours le décor BG_mainMenu d'origine.
	_start("main-menu backdrop")
	var path := "res://assets/sprites/fonddujeu.png"
	_check("fond d'accueil présent",
		ResourceLoader.exists(path) or FileAccess.file_exists(path), path)
	var state := ShipState.create_default()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	var background := screen.get("_background") as ColorRect
	var frame := screen.get("_frame") as ColorRect
	var base_view = screen.get("_base_view")
	var backdrop := screen.get("_backdrop") as TextureRect
	var texture: Texture2D = backdrop.texture if backdrop != null else null
	_check("fond chargé", texture != null)
	if texture != null:
		var source := Vector2(texture.get_width(), texture.get_height())
		_check("fond non vide", source.x > 0.0 and source.y > 0.0, str(source))
		_check("fond plein écran", backdrop != null
			and backdrop.anchor_left == 0.0 and backdrop.anchor_top == 0.0
			and backdrop.anchor_right == 1.0 and backdrop.anchor_bottom == 1.0
			and is_zero_approx(backdrop.offset_right)
			and is_zero_approx(backdrop.offset_bottom))
		## Ces deux propriétés sont la garantie de cadrage : l'image remplit la
		## fenêtre en conservant son rapport, quitte à rogner les bords.
		_check("couverture sans déformation", backdrop != null
			and backdrop.expand_mode == TextureRect.EXPAND_IGNORE_SIZE
			and backdrop.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		var stage := screen.get("_stage") as Control
		_check("fond derrière le logo et les boutons",
			stage != null and background != null
			and backdrop.get_index() > background.get_index()
			and backdrop.get_index() < stage.get_index())
		var cover := _cover_size(source, Vector2(1280, 720))
		_check("couverture 16:9 sans déformation",
			is_equal_approx(cover.x / source.x, cover.y / source.y)
			and cover.x >= 1280.0 and cover.y >= 720.0,
			str(cover))
	_check("ancien décor masqué", frame != null and not frame.visible
		and base_view != null and not bool(base_view.get("draw_background_color")))
	_check("animation de fond d'origine masquée", base_view != null
		and (base_view.get("hidden_animations") as PackedInt32Array).has(168))
	## L'identifiant masqué doit bien être l'animation du fond BG_mainMenu,
	## pas un autre nœud de la scène qui changerait avec les données.
	var menu_scene := DataStore.get_scene("mainMenu")
	var bg_animation := _find_animation_by_texture(menu_scene, "BG_mainMenu")
	_check("animation du fond BG_mainMenu identifiée", bg_animation == 168)
	_release(screen)
	_end()


func _test_trophies() -> void:
	_start("trophies")
	var state := ShipState.create_default()
	state.give_achievement("WINNER")
	var screen := _instantiate("trophies", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	var overlay = screen.get("overlay")
	_check("cinq trophées", overlay != null and overlay.call("trophy_names").size() == 5)
	_check("état conservé", screen.call("get_state") == state)
	_check("gagnant sélectionné", overlay != null and str(overlay.get("selected_name")) == "WINNER")
	if overlay != null:
		overlay.call("set_scroll", 218.0)
		_check("défilement borné", is_equal_approx(float(overlay.get("scroll_x")), 218.0))
		overlay.call("set_scroll", -50.0)
		_check("défilement négatif borné", is_equal_approx(float(overlay.get("scroll_x")), 0.0))
	_release(screen)
	_end()


func _test_winroom() -> void:
	_start("winroom")
	var state := ShipState.create_default()
	var screen := _instantiate("winroom", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check("WINNER validé", bool(state.achievements.get("WINNER", false)))
	_check("overlay présent", screen.get("overlay") != null)
	_release(screen)
	_end()


func _test_winroom_reset_refusal() -> void:
	## Un catalogue indisponible ne doit jamais transformer le profil en état
	## vide : le reset refuse et laisse la progression et les trophées intacts.
	_start("winroom reset refusé")
	var catalog := ModuleCatalog.new()
	var state := ShipState.create_default(catalog)
	state.give_achievement("WINNER")
	var before := state.to_dict()
	var broken_catalog := ModuleCatalog.new()
	broken_catalog.loaded = false
	broken_catalog.types.clear()
	broken_catalog.type_order.clear()
	state.catalog = broken_catalog
	_check("reset refusé si catalogue invalide", not state.reset_after_win())
	_check("erreur de refus renseignée", not state.error.is_empty(), state.error)
	_check("profil inchangé après refus", state.to_dict() == before)
	_end()


func _test_winroom_kill_during_save() -> void:
	## Simule un kill entre l'écriture de `.tmp` et son renommage : le principal
	## contient encore l'ancien profil final, mais le `.tmp` reset doit gagner.
	_start("winroom kill pendant sauvegarde")
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var old := _winroom_fixture()
	_check("ancien profil écrit", old.save_to_file(WINROOM_TEST_SAVE), old.error)
	var reset := _winroom_fixture()
	reset.give_achievement("WINNER")
	_check("reset préparé", reset.reset_after_win(), reset.error)
	var temporary := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE + ".tmp"),
		FileAccess.WRITE)
	_check("sauvegarde temporaire écrite", temporary != null)
	if temporary != null:
		temporary.store_string(reset.to_json() + "\n")
		temporary.flush()
		temporary.close()
	var recovered := _reload_winroom_state(WINROOM_TEST_SAVE, "kill pendant écriture")
	if recovered != null:
		_check_winroom_reset(recovered, "kill pendant écriture relu")
		_check_winroom_trophies(recovered, "kill pendant écriture relu")
	_check("temporaire consommé",
		not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".tmp")))
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	_end()


func _test_winroom_stale_reset_marker() -> void:
	## Si la suppression du marqueur échoue après une sauvegarde normale, le
	## marqueur ne doit pas écraser un profil plus récent au prochain lancement.
	_start("winroom marqueur obsolète")
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var reset := _winroom_fixture()
	reset.give_achievement("WINNER")
	_check("reset préparé", reset.reset_after_win(), reset.error)
	reset.save_to_file(WINROOM_TEST_SAVE)
	var marker := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE + ".reset"),
		FileAccess.WRITE)
	_check("marqueur obsolète écrit", marker != null)
	if marker != null:
		marker.store_string(reset.to_json() + "\n")
		marker.flush()
		marker.close()
	# Écrit le profil directement, sans passer par save_to_file : le marqueur
	# reste en place et devient plus ancien que le profil principal.
	OS.delay_msec(1100)
	var newer := _winroom_fixture()
	newer.crystals = 777
	var file := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE), FileAccess.WRITE)
	_check("profil plus récent écrit", file != null)
	if file != null:
		file.store_string(newer.to_json() + "\n")
		file.flush()
		file.close()
	var reloaded := _reload_winroom_state(WINROOM_TEST_SAVE, "marqueur obsolète")
	_check("profil récent conservé", reloaded != null and reloaded.crystals == 777,
		str(reloaded.crystals) if reloaded != null else "absent")
	_check("marqueur obsolète conservé en secours",
		FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".reset")))
	# Le profil principal devient illisible : le marqueur reset doit être le
	# dernier secours utile, avant l'ancien `.bak`.
	var broken := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE),
		FileAccess.WRITE)
	if broken != null:
		broken.store_string("{profil corrompu")
		broken.close()
	var recovered := _reload_winroom_state(WINROOM_TEST_SAVE, "marqueur secours")
	if recovered != null:
		_check_winroom_reset(recovered, "marqueur secours relu")
		_check_winroom_trophies(recovered, "marqueur secours relu")
	_check("marqueur secours consommé",
		not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".reset")))
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	_end()


func _test_winroom_stale_marker_backup() -> void:
	## Un marqueur reset ancien ne doit pas battre un `.bak` plus récent :
	## sinon une sauvegarde post-reset serait écrasée par une vieille photo.
	_start("winroom marqueur vs backup")
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var reset := _winroom_fixture()
	reset.give_achievement("WINNER")
	reset.reset_after_win()
	reset.save_to_file(WINROOM_TEST_SAVE)
	var marker := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE + ".reset"),
		FileAccess.WRITE)
	if marker != null:
		marker.store_string(reset.to_json() + "\n")
		marker.close()
	OS.delay_msec(1100)
	var main_state := _winroom_fixture()
	main_state.crystals = 777
	var main_file := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE),
		FileAccess.WRITE)
	if main_file != null:
		main_file.store_string(main_state.to_json() + "\n")
		main_file.close()
	OS.delay_msec(1100)
	var backup := _winroom_fixture()
	backup.crystals = 888
	var backup_file := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE + ".bak"),
		FileAccess.WRITE)
	if backup_file != null:
		backup_file.store_string(backup.to_json() + "\n")
		backup_file.close()
	var broken := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE),
		FileAccess.WRITE)
	if broken != null:
		broken.store_string("{profil corrompu")
		broken.close()
	var recovered := _reload_winroom_state(WINROOM_TEST_SAVE, "backup récent")
	_check("backup récent prioritaire",
		recovered != null and recovered.crystals == 888,
		str(recovered.crystals) if recovered != null else "absent")
	_check("marqueur obsolète purgé après récupération",
		not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".reset")))
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	_end()


func _test_winroom_kill_partial_tmp() -> void:
	## Marqueur écrit avant le `.tmp` : un kill pendant l'écriture du `.tmp`
	## laisse un temporaire tronqué et l'ancien principal, mais le marqueur
	## reset doit gagner puis être consommé par la réparation.
	_start("winroom kill marqueur")
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var old := _winroom_fixture()
	_check("ancien profil écrit", old.save_to_file(WINROOM_TEST_SAVE), old.error)
	var reset := _winroom_fixture()
	reset.give_achievement("WINNER")
	_check("reset préparé", reset.reset_after_win(), reset.error)
	var marker := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE + ".reset"),
		FileAccess.WRITE)
	_check("marqueur reset écrit", marker != null)
	if marker != null:
		marker.store_string(reset.to_json() + "\n")
		marker.flush()
		marker.close()
	var temporary := FileAccess.open(App.absolute_path(WINROOM_TEST_SAVE + ".tmp"),
		FileAccess.WRITE)
	if temporary != null:
		temporary.store_string("{temporaire tronqué")
		temporary.close()
	var recovered := _reload_winroom_state(WINROOM_TEST_SAVE, "kill pendant tmp")
	if recovered != null:
		_check_winroom_reset(recovered, "kill pendant tmp relu")
		_check_winroom_trophies(recovered, "kill pendant tmp relu")
	_check("marqueur consommé",
		not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".reset")))
	_check("temporaire tronqué remplacé",
		not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".tmp")))
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	_end()


func _test_winroom_close() -> void:
	## Le reset doit être complet, immédiatement sauvegardé, et la fermeture ne
	## doit pas l'annuler. Le chemin de fermeture réel est exercé avec un hôte
	## Router temporaire, sans toucher au profil du joueur.
	_start("winroom fermeture")
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var state := _winroom_fixture()
	# Le flux réel arrive avec une sauvegarde de fin de partie déjà écrite :
	# le reset doit la remplacer, y compris dans le secours `.bak`.
	_check("fixture pré-sauvegardée", state.save_to_file(WINROOM_TEST_SAVE), state.error)
	var screen := _instantiate_live("winroom", state, WINROOM_TEST_SAVE)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check_winroom_reset(state, "après affichage")
	_check_winroom_trophies(state, "après affichage")
	_check("marqueur reset consommé après affichage",
		not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".reset"))
		and not FileAccess.file_exists(App.absolute_path(WINROOM_TEST_SAVE + ".reset.tmp")))
	var reloaded := _reload_winroom_state(WINROOM_TEST_SAVE, "reset immédiat")
	if reloaded != null:
		_check_winroom_reset(reloaded, "reset immédiat relu")
		_check_winroom_trophies(reloaded, "reset immédiat relu")
	var backup := _reload_winroom_state(WINROOM_TEST_SAVE + ".bak", "reset immédiat .bak")
	if backup != null:
		_check_winroom_reset(backup, "reset immédiat .bak relu")
		_check_winroom_trophies(backup, "reset immédiat .bak relu")
	# La fermeture doit elle-même réécrire le reset : si elle disparaît, le
	# rechargement qui suit échouera au lieu de relire le fichier du setup.
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var close_result := _close_winroom_with_host(screen)
	_check("fermeture : clic overlay", bool(close_result.get("overlay_click", false)))
	_check("fermeture : route hangar", str(close_result.get("route", "")) == "hangar",
		str(close_result.get("route", "")))
	var hangar_state = close_result.get("hangar_state")
	_check("fermeture : hangar construit", hangar_state is ShipState)
	_check("fermeture : overlay hangar construit",
		bool(close_result.get("hangar_overlay_ok", false)))
	_check("fermeture : profil transmis à l'overlay",
		close_result.get("hangar_overlay_state") == hangar_state)
	if hangar_state is ShipState:
		_check_winroom_reset(hangar_state, "hangar après fermeture")
		_check_winroom_trophies(hangar_state, "hangar après fermeture")
	_check_winroom_reset(state, "après fermeture")
	_check_winroom_trophies(state, "après fermeture")
	var after_close := _reload_winroom_state(WINROOM_TEST_SAVE, "après fermeture")
	if after_close != null:
		_check_winroom_reset(after_close, "après fermeture relu")
		_check_winroom_trophies(after_close, "après fermeture relu")
	var backup_after_close := _reload_winroom_state(WINROOM_TEST_SAVE + ".bak",
		"après fermeture .bak")
	if backup_after_close != null:
		_check_winroom_reset(backup_after_close, "après fermeture .bak relu")
		_check_winroom_trophies(backup_after_close, "après fermeture .bak relu")
	# Un principal absent ne doit pas ressusciter l'ancien profil via .bak.
	DirAccess.remove_absolute(App.absolute_path(WINROOM_TEST_SAVE))
	var recovered := _reload_winroom_state(WINROOM_TEST_SAVE, "principal absent")
	if recovered != null:
		_check_winroom_reset(recovered, "secours après principal absent")
		_check_winroom_trophies(recovered, "secours après principal absent")
	_release(screen)
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	_end()


func _test_winroom_pause_resume() -> void:
	## La pause sauvegarde le reset déjà appliqué ; une reprise qui recharge le
	## fichier doit retrouver le profil neuf et tous les trophées. Libérer
	## l'écran sans appeler la fermeture simule un kill du processus.
	_start("winroom pause/reprise")
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var state := _winroom_fixture()
	var screen := _instantiate_live("winroom", state, WINROOM_TEST_SAVE)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	# Supprime la sauvegarde du setup : la pause doit elle-même réécrire le
	# reset, et non se contenter de relire un fichier déjà présent.
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	# Passe par le vrai cycle de vie de Main quand il est disponible : pause
	# de l'arbre, appel du screen, puis reprise. Repli direct sinon.
	var tree := Engine.get_main_loop() as SceneTree
	var main_node: Node = tree.current_scene if tree != null else null
	var main_cycle := main_node != null \
		and main_node.has_method("_handle_app_pause") \
		and main_node.has_method("_handle_app_resume")
	_check("cycle de vie Main exercé", main_cycle)
	if main_cycle:
		Router.current_screen = screen
		main_node.call("_handle_app_pause")
		_check("pause globale active", tree.paused)
		main_node.call("_handle_app_resume")
		_check("reprise globale inactive", not tree.paused)
		Router.current_screen = null
	else:
		screen.call("handle_app_pause")
	var paused := _reload_winroom_state(WINROOM_TEST_SAVE, "après pause")
	if paused != null:
		_check_winroom_reset(paused, "pause relue")
		_check_winroom_trophies(paused, "pause relue")
	var paused_backup := _reload_winroom_state(WINROOM_TEST_SAVE + ".bak",
		"après pause .bak")
	if paused_backup != null:
		_check_winroom_reset(paused_backup, "pause .bak relue")
		_check_winroom_trophies(paused_backup, "pause .bak relue")
	# Kill simulé : on ne passe ni par `_on_close_requested` ni par le Router.
	_release(screen)
	var after_kill := _reload_winroom_state(WINROOM_TEST_SAVE, "après kill")
	if after_kill == null:
		_wipe_winroom_save(WINROOM_TEST_SAVE)
		_end()
		return
	_check_winroom_reset(after_kill, "kill relu")
	_check_winroom_trophies(after_kill, "kill relu")
	# Reprise : nouvel écran sur l'état relu ; le reset ne doit pas perdre les
	# trophées ni réintroduire l'ancienne progression. On retire le fichier
	# avant le setup pour prouver que la reprise le réécrit réellement.
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	var resumed_screen := _instantiate_live("winroom", after_kill, WINROOM_TEST_SAVE)
	if resumed_screen == null:
		_check("écran de reprise construit", false)
		_wipe_winroom_save(WINROOM_TEST_SAVE)
		_end()
		return
	_check_winroom_reset(after_kill, "reprise")
	_check_winroom_trophies(after_kill, "reprise")
	var after_resume := _reload_winroom_state(WINROOM_TEST_SAVE, "après reprise")
	if after_resume != null:
		_check_winroom_reset(after_resume, "reprise relue")
		_check_winroom_trophies(after_resume, "reprise relue")
	_release(resumed_screen)
	_wipe_winroom_save(WINROOM_TEST_SAVE)
	_end()


func _instantiate_live(route: String, state: ShipState, save_path: String) -> Node:
	## Variante sans `renderMode` : le setup doit réellement donner WINNER,
	## réinitialiser le profil et persister le résultat.
	var packed := load(str(SCENES[route])) as PackedScene
	if packed == null:
		return null
	var screen := packed.instantiate()
	screen.call("_ready")
	screen.call("setup", {"state": state, "savePath": save_path})
	return screen


func _winroom_fixture() -> ShipState:
	var state := ShipState.create_default()
	state.ship_level = 7
	state.port_size = 45
	state.crystals = 321
	state.crystals_r = 9
	state.crystals_g = 8
	state.crystals_b = 7
	state.engineers = 8
	state.current_level = Vector2i(42, 3)
	state.completed_level = Vector2i(42, 3)
	state.max_completed_level = 42
	state.completed_levels = {"42:3": true, "0:0": true}
	state.store_level_resources(42, 3, [{"kind": "res_R", "x": 1, "y": 2}])
	state.unlocked_modules.append([10, 2])
	state.containers = [1, -30]
	state.achievements = {"KILL3BOSS": true, "BUILD45": true}
	state.achievement_counts = {"KILL3BOSS": 3, "BUILD45": 1, "SAVE20": 4}
	state.tries = 9
	state.score = 42
	state.pending_reward = {
		"levelX": 42, "levelY": 3, "crystals": 12, "returnRoute": "hangar",
		"options": [{"type": 15, "level": 1}, {"type": 10, "level": 1}],
	}
	state.add_module(15, 1, "store")
	return state


func _check_winroom_reset(state: ShipState, label: String) -> void:
	_check("profil neuf (%s) : cristaux" % label, state.crystals == 0,
		str(state.crystals))
	_check("profil neuf (%s) : port" % label, state.port_size == 13,
		str(state.port_size))
	_check("profil neuf (%s) : ingénieurs" % label, state.engineers == 3,
		str(state.engineers))
	_check("profil neuf (%s) : R/G/B" % label,
		state.crystals_r == 1 and state.crystals_g == 1 and state.crystals_b == 1)
	_check("profil neuf (%s) : vaisseau" % label, state.ship_level == 1)
	_check("profil neuf (%s) : modules de départ" % label,
		state.modules.size() == 5 and state.get_ship_modules().size() == 3
		and state.get_store_modules().size() == 2, str(state.modules.size()))
	_check("profil neuf (%s) : niveaux" % label,
		state.current_level == Vector2i.ZERO
		and state.completed_level == Vector2i(-1, 0)
		and state.max_completed_level == 0 and state.completed_levels.is_empty())
	_check("profil neuf (%s) : ressources" % label,
		not state.has_any_level_resources() and state.containers.is_empty())
	_check("profil neuf (%s) : déblocages exacts" % label,
		state.unlocked_modules == ProgressRules.starting_unlocked())
	_check("profil neuf (%s) : essais/score" % label, state.tries == 0 and state.score == 0)
	_check("profil neuf (%s) : récompense en attente" % label,
		state.pending_reward.is_empty())
	_check("profil neuf (%s) : vaisseau valide" % label, state.is_valid())
	_check("profil neuf (%s) : prochain identifiant" % label, state.next_id == 6,
		str(state.next_id))
	var ship_types: Array = []
	var ship_cells: Array = []
	for module in state.get_ship_modules():
		ship_types.append(module.type_id)
		ship_cells.append(module.cell)
	_check("profil neuf (%s) : modules installés exacts" % label,
		ship_types == [0, 25, 5]
		and ship_cells == [Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4)],
		"%s / %s" % [ship_types, ship_cells])
	var store_types: Array = []
	for module in state.get_store_modules():
		store_types.append(module.type_id)
	_check("profil neuf (%s) : modules en stock exacts" % label,
		store_types == [10, 25], str(store_types))


func _check_winroom_trophies(state: ShipState, label: String) -> void:
	_check("trophées conservés (%s) : KILL3BOSS" % label,
		bool(state.achievements.get("KILL3BOSS", false)))
	_check("trophées conservés (%s) : BUILD45" % label,
		bool(state.achievements.get("BUILD45", false)))
	_check("trophées conservés (%s) : WINNER" % label,
		bool(state.achievements.get("WINNER", false)))
	_check("trophées conservés (%s) : SAVE20 non validé" % label,
		not bool(state.achievements.get("SAVE20", false)))
	_check("trophées conservés (%s) : UPGRADE20 non validé" % label,
		not bool(state.achievements.get("UPGRADE20", false)))
	_check("compteurs conservés (%s)" % label,
		int(state.achievement_counts.get("SAVE20", 0)) == 4
		and int(state.achievement_counts.get("KILL3BOSS", 0)) == 3)
	_check("profil cohérent après reset (%s)" % label, state.error.is_empty(), state.error)


func _reload_winroom_state(path: String, label: String) -> ShipState:
	var reloaded := ShipState.new(ModuleCatalog.new())
	if not reloaded.load_from_file(path):
		_check("sauvegarde relue : %s" % label, false, reloaded.error)
		return null
	_check("sauvegarde relue : %s" % label, true)
	return reloaded


func _close_winroom_with_host(screen: Node) -> Dictionary:
	## Router n'a pas encore d'hôte pendant `--verify-screens` (main.gd le pose
	## après les suites). On en installe un temporaire pour exercer le vrai
	## chemin de fermeture, puis on nettoie l'état global du routeur.
	## Router est déjà dans l'arbre : on lui greffe l'hôte temporaire, ce qui
	## évite d'ajouter un enfant au root pendant son _ready (interdit par Godot).
	var host := Control.new()
	host.name = "WinRoomCloseTestHost"
	Router.add_child(host)
	Router.set_host(host)
	## Exercer le signal réel du bouton de fermeture, pas seulement le slot.
	var overlay = screen.get("overlay")
	var overlay_click := false
	if overlay != null:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2(784, 30)
		overlay.call("_gui_input", click)
		overlay_click = true
	else:
		screen.call("_on_close_requested")
	var result := {"route": Router.current_route, "hangar_state": null,
		"hangar_overlay_ok": false, "hangar_overlay_state": null,
		"overlay_click": overlay_click}
	if Router.current_screen != null:
		if Router.current_screen.has_method("get_state"):
			result["hangar_state"] = Router.current_screen.call("get_state")
		var hangar_overlay = Router.current_screen.get("overlay")
		result["hangar_overlay_ok"] = hangar_overlay != null
		if hangar_overlay != null:
			result["hangar_overlay_state"] = hangar_overlay.get("state")
		Router.current_screen.free()
	Router.current_screen = null
	Router.history.clear()
	Router.current_route = ""
	Router.set_host(null)
	# Le fondu appartenait à l'hôte libéré : invalider sa référence évite un
	# accès à un objet détruit lors d'une route ultérieure.
	Router._transition = null
	Router._transition_token += 1
	host.free()
	return result


func _wipe_winroom_save(path: String) -> void:
	for suffix in ["", ".tmp", ".bak", ".bak.tmp", ".prev", ".reset", ".reset.tmp"]:
		var absolute := App.absolute_path(path + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _test_game_pause() -> void:
	## Le menu de pause doit geler la boucle fixe, se refermer sur un second
	## retour et s'ouvrir aussi après une mise en pause Android.
	_start("jeu pause")
	var packed := load("res://scenes/game.tscn") as PackedScene
	var screen := packed.instantiate() if packed != null else null
	_check("scène de jeu construite", screen != null)
	if screen == null:
		_end()
		return
	# Placer l'écran dans l'arbre rend le focus et les signaux réels
	# testables ; l'hôte reste sous Router pour ne pas toucher au root pendant
	# le _ready de main.tscn.
	var host := Control.new()
	host.name = "GamePauseTestHost"
	host.size = Vector2(1280, 720)
	Router.add_child(host)
	host.add_child(screen)
	var state := ShipState.create_demo()
	var save_path := "user://step10_game_pause_test.json"
	screen.call("setup", {
		"renderMode": false,
		"state": state,
		"level": 0,
		"levelY": 0,
		"savePath": save_path,
	})
	var controller = screen.get("controller")
	_check("partie démarrée", controller != null
		and controller.state.phase == GameState.Phase.PLAYING)
	if controller != null:
		state.crystals = 777
		var opened: bool = screen.call("handle_back")
		_check("retour ouvre la pause", opened and bool(screen.get("_paused")))
		var layer = screen.get("_pause_layer")
		_check("couche de pause visible", layer != null and bool(layer.visible))
		var resume = screen.get("_pause_resume")
		var quit = screen.get("_pause_quit")
		_check("boutons de pause présents", resume != null and quit != null)
		_check("focus sur REPRENDRE", resume != null and resume.has_focus())
		_check("bouton hangar connecté", quit != null
			and quit.pressed.get_connections().size() == 1)
		var saved := JSON.parse_string(FileAccess.get_file_as_string(
			App.absolute_path(save_path))) as Dictionary
		_check("pause manuelle sauvegarde le profil",
			saved != null and int(saved.get("crystals", -1)) == 777)
		var accumulator: float = float(screen.get("_accumulator"))
		screen.call("_process", 0.5)
		_check("simulation gelée", is_equal_approx(float(screen.get("_accumulator")), accumulator))
		if resume != null:
			resume.emit_signal("pressed")
		_check("REPRENDRE ferme la pause", not bool(screen.get("_paused")))
		_check("focus rendu à l'écran", screen.has_focus())
		# Deux doigts : le premier pilote, le second ne peut que toucher l'UI.
		var stage = screen.get("_stage")
		if stage != null:
			var origin: Vector2 = stage.global_position
			var scale: Vector2 = stage.scale
			var first := InputEventScreenTouch.new()
			first.index = 0
			first.pressed = true
			first.position = origin + Vector2(5, 5) * scale
			screen.call("_gui_input", first)
			_check("premier doigt pilote", int(screen.get("_touch_index")) == 0
				and controller.pointer_down)
			var second := InputEventScreenTouch.new()
			second.index = 1
			second.pressed = true
			second.position = origin + Vector2(700, 50) * scale
			screen.call("_gui_input", second)
			_check("second doigt ne vole pas le pilotage",
				int(screen.get("_touch_index")) == 0 and controller.pointer_down)
			var second_back := InputEventScreenTouch.new()
			second_back.index = 1
			second_back.pressed = true
			second_back.position = origin + GameUI.BACK_RECT.get_center() * scale
			screen.call("_gui_input", second_back)
			_check("second doigt peut ouvrir la pause", bool(screen.get("_paused")))
			screen.call("handle_back")
			var release := InputEventScreenTouch.new()
			release.index = 0
			release.pressed = false
			release.position = origin + Vector2(5, 5) * scale
			screen.call("_gui_input", release)
			_check("relâchement du doigt pilote", int(screen.get("_touch_index")) == -1)
		screen.call("handle_app_pause")
		_check("pause Android ouvre le menu", bool(screen.get("_paused")))
		screen.call("handle_back")
		# Une fin de partie doit refermer le menu, même s'il était ouvert.
		screen.call("handle_back")
		controller.state.phase = GameState.Phase.WON
		screen.call("_on_phase_changed", GameState.Phase.WON)
		_check("WON referme la pause", not bool(screen.get("_paused")))
		controller.state.phase = GameState.Phase.PLAYING
		screen.call("handle_back")
		_check("pause rouverte avant LOST", bool(screen.get("_paused")))
		controller.state.phase = GameState.Phase.LOST
		screen.call("_on_phase_changed", GameState.Phase.LOST)
		_check("LOST referme la pause", not bool(screen.get("_paused")))
	_check("sauvegarde de pause créée",
		FileAccess.file_exists(App.absolute_path(save_path)))
	host.free()
	for suffix in ["", ".tmp", ".bak", ".bak.tmp", ".prev", ".reset", ".reset.tmp"]:
		var absolute := App.absolute_path(save_path + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)
	_end()


func _test_craft() -> void:
	_start("craft")
	var state := ShipState.create_default()
	state.engineers = 4
	state.crystals_r = 2
	state.crystals_g = 2
	state.crystals_b = 2
	var screen := _instantiate("craft", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check("état conservé", screen.call("get_state") == state)
	var base_view = screen.get("_base_view")
	var hidden_names: PackedStringArray = base_view.get("hidden_names") \
		if base_view != null else PackedStringArray()
	_check("panneau de stock coupé masqué", hidden_names.has("defaultAcceptor"))
	var overlay = screen.get("overlay")
	_check("couche atelier présente", overlay != null)
	if overlay != null:
		overlay.call("add", "R")
		overlay.call("add", "G")
		overlay.call("add", "B")
		var preview = overlay.call("preview_module")
		_check("aperçu du type 50", preview != null and preview.type_id == 50
			and preview.level == 1)
		var description: Array = overlay.call("description_lines")
		_check("recharge dans la description", description.size() == 5
			and description.has("Recharge : 1.50 s"), str(description))
		var count := state.get_store_modules().size()
		var result: Dictionary = overlay.call("craft")
		_check("fabrication acceptée", bool(result.get("ok", false)))
		_check("module ajouté au stock", state.get_store_modules().size() == count + 1)
		_check("cristaux débités", state.crystals_r == 1 and state.crystals_g == 1
			and state.crystals_b == 1)
	_release(screen)
	_end()


func _test_secondary_screens() -> void:
	## Réglages, boutique, carte, détails et records : chacun doit se
	## construire et exposer sa couche interactive. Ces écrans n'étaient pas
	## couverts, ce qui a laissé l'écran trophées disparaître sans alerte.
	_start("écrans secondaires")
	var state := ShipState.create_default()
	for route in ["settings", "shop", "map", "details", "records"]:
		var screen := _instantiate(route, state)
		_check("écran construit : %s" % route, screen != null)
		if screen == null:
			continue
		_check("couche interactive : %s" % route, screen.get("overlay") != null)
		_release(screen)
	_end()


func _instantiate(route: String, state: ShipState) -> Node:
	var packed := load(str(SCENES[route])) as PackedScene
	if packed == null:
		return null
	var screen := packed.instantiate()
	# `run()` est appelé pendant le _ready de main.tscn : le root est encore
	# occupé à installer ses enfants. Les écrans sont donc initialisés hors
	# arbre ; leur _ready ne dépend que de DataStore et de leurs enfants.
	screen.call("_ready")
	screen.call("setup", {
		"renderMode": true,
		"state": state,
		"savePath": "user://step10_menu_test.json",
	})
	return screen


func _find_animation_by_texture(node: Dictionary, texture_name: String) -> int:
	var attrs: Dictionary = node.get("attrs", {})
	if attrs.has("animation"):
		var texture := DataStore.get_texture(int(attrs["animation"]))
		if str(texture.get("name", "")) == texture_name:
			return int(attrs["animation"])
	for child in node.get("children", []):
		var found := _find_animation_by_texture(child as Dictionary, texture_name)
		if found >= 0:
			return found
	return -1


func _cover_size(source: Vector2, target: Vector2) -> Vector2:
	## Taille affichée par STRETCH_KEEP_ASPECT_COVERED : le plus grand facteur
	## qui remplit la cible, sans changer le rapport de l'image.
	if source.x <= 0.0 or source.y <= 0.0:
		return Vector2.ZERO
	return source * maxf(target.x / source.x, target.y / source.y)


func _overlay_rects(overlay) -> bool:
	var rects: Array = overlay.call("button_rects")
	if rects.size() != 4:
		return false
	for rect in rects:
		if rect == null or not (rect is Rect2) or (rect as Rect2).size.x <= 0.0:
			return false
	return true


func _release(screen: Node) -> void:
	if screen == null:
		return
	screen.free()
