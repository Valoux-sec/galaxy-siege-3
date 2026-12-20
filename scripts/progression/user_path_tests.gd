extends Node
## Parcours utilisateur complet : tutoriel, menu, hangar, boutique, reglages,
## carte, fiche, partie, victoire/recompense, defaite, Faille, atelier, reset,
## trophees, records, reprise de recompense et niveau final.
##
## Le profil reste isole dans `user://user-path-test-*` et chaque transition
## verifie que le profil et son chemin de sauvegarde sont conserves.
## Lancer : godot --headless --path . -- --verify-user-path

const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const CONTAINER_POPUP := preload("res://scripts/hangar/container_popup.gd")
const TEST_ROOT := "user://user-path-test-%d"

var checks := 0
var failures: Array[String] = []
var test_dir := ""
var host: Control
var catalog: ModuleCatalog
var save_path := ""
var _fx_before := true
var _music_before := true


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool, detail: String = "") -> void:
	checks += 1
	if not condition:
		var text := label if detail.is_empty() else "%s (%s)" % [label, detail]
		failures.append(text)
		push_error("[UserPath] " + text)


func _frames(count: int = 3) -> void:
	for _index in range(count):
		await get_tree().process_frame


func _route() -> Node:
	return Router.current_screen


func _route_name() -> String:
	return Router.current_route


func _state_of(screen: Variant) -> ShipState:
	if screen == null or not is_instance_valid(screen):
		return null
	return screen.get("state") as ShipState


func _path_of(screen: Variant) -> String:
	if screen == null or not is_instance_valid(screen):
		return ""
	return str(screen.get("_save_path"))


func _open_pending_containers(screen: Variant) -> void:
	## Le popup modal des conteneurs bloque le hangar tant qu'ils ne sont pas
	## ouverts ; le parcours les ouvre comme le joueur avant de continuer.
	if screen == null or not is_instance_valid(screen):
		return
	if not screen.has_method("get_container_popup"):
		return
	var guard := 0
	while guard < 64:
		guard += 1
		var popup = screen.call("get_container_popup")
		if popup == null or not is_instance_valid(popup):
			return
		if not bool(popup.call("is_active")):
			return
		match str(popup.call("current_phase")):
			"closed":
				popup.call("_open")
			"opening":
				popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
			"revealed", "error":
				popup.call("_continue")


func _saved_profile(path: String = "") -> ShipState:
	var target := path if not path.is_empty() else save_path
	var state := ShipState.new(catalog)
	state.load_from_file(target)
	return state


func _run() -> void:
	_fx_before = Audio.fx_enabled
	_music_before = Audio.music_enabled
	Audio.fx_enabled = false
	Audio.music_enabled = false
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	UxState.reset_memory()
	test_dir = TEST_ROOT % Time.get_ticks_usec()
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(test_dir)):
		push_error("[UserPath] repertoire de test deja present")
		get_tree().quit(1)
		return
	var error := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(test_dir))
	if error != OK:
		push_error("[UserPath] creation du profil isole impossible : %s" % error_string(error))
		get_tree().quit(1)
		return
	save_path = test_dir.path_join("profile.json")
	catalog = ModuleCatalog.new()
	_check("catalogue disponible", catalog.loaded)
	if not catalog.loaded:
		await _finish()
		return
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	Router.set_host(host)
	Router.history.clear()
	Router.current_route = ""
	Router.current_screen = null

	await _walk_tutorial_finish()
	await _walk_fresh_profile()
	await _walk_farm_and_annexes()
	await _walk_pending_reward_recovery()
	await _walk_final_level()
	await _finish()


func _cleanup_dir(path: String) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		return true
	var dir := DirAccess.open(absolute)
	if dir != null:
		dir.list_dir_begin()
		var name := dir.get_next()
		while not name.is_empty():
			if not dir.current_is_dir():
				DirAccess.remove_absolute(absolute.path_join(name))
			name = dir.get_next()
		dir.list_dir_end()
	return DirAccess.remove_absolute(absolute) == OK


func _finish() -> void:
	if Router.current_screen != null and is_instance_valid(Router.current_screen):
		Router.current_screen.queue_free()
	Router.current_screen = null
	Router.set_host(null)
	await _frames(2)
	if host != null and is_instance_valid(host):
		host.queue_free()
	host = null
	await _frames(2)
	UxState.reset_memory()
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	Audio.fx_enabled = _fx_before
	Audio.music_enabled = _music_before
	_check("nettoyage du repertoire isole", _cleanup_dir(test_dir))
	await get_tree().create_timer(0.2).timeout
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.report_path("progress/user-path-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var report_file := FileAccess.open(output, FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "  ", false) + "\n")
		report_file.close()
	print("USER_PATH_REPORT ", JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)


func _walk_tutorial_finish() -> void:
	var tutorial_path := test_dir.path_join("tutorial.json")
	UxState.reset_memory()
	var initial := ShipState.create_default(catalog)
	_check("profil tutoriel sauvegarde", initial.save_to_file(tutorial_path))
	_check("hangar tutoriel ouvert", Router.goto("hangar", {"state": initial,
		"savePath": tutorial_path}))
	await _frames(2)
	var hangar := _route()
	var tutorial = hangar.call("get_tutorial_overlay")
	_check("surcouche tutoriel prete", tutorial != null)
	var count := int(tutorial.call("step_count")) if tutorial != null else 0
	_check("sept etapes de tutoriel", count == 7, str(count))
	_check("langue initiale : preference prioritaire",
		Localizer.initial_language("fr", "en_US") == "fr"
		and Localizer.initial_language("ru", "fr_FR") == "ru")
	_check("langue initiale : detection systeme",
		Localizer.initial_language("", "fr_FR") == "fr"
		and Localizer.initial_language("", "ru-RU") == "ru"
		and Localizer.initial_language("", "en_US") == "default"
		and Localizer.initial_language("", "de_DE") == "default")
	var previous_language := Localizer.language
	var previous_settings_path := Localizer.settings_path
	var previous_test_mode := App.test_mode
	Localizer.settings_path = test_dir.path_join("locale.json")
	_check("langue au demarrage : locale systeme ou mode fixe",
		Localizer.startup_language("fr_FR") == "fr"
		and Localizer.startup_language("ru_RU") == "ru"
		and Localizer.startup_language("en_US") == "default"
		and Localizer.startup_language("fr_FR", true) == "default")
	App.test_mode = false
	var stored_write := Localizer._apply("ru", true)
	App.test_mode = previous_test_mode
	_check("langue : preference ecrite, relue et prioritaire",
		stored_write and FileAccess.file_exists(Localizer.settings_path)
		and Localizer.read_stored_language() == "ru"
		and Localizer.startup_language("fr_FR") == "ru"
		and Localizer.startup_language("en_US") == "ru")
	Localizer._apply(previous_language, false)
	Localizer.settings_path = previous_settings_path
	Localizer._apply("default", false)
	await _frames(1)
	var language_button = tutorial.call("language_button") if tutorial != null else null
	_check("bouton de langue dans le tutoriel", language_button != null
		and str(language_button.text) == UX_TEXTS.format("UX_TUT_LANGUAGE", ["EN"]))
	var tut_rects: Dictionary = tutorial.call("button_rects") if tutorial != null else {}
	var language_rect: Rect2 = tut_rects.get("language", Rect2())
	var card_rect: Rect2 = tut_rects.get("card", Rect2())
	var next_rect: Rect2 = tut_rects.get("next", Rect2())
	var skip_rect: Rect2 = tut_rects.get("skip", Rect2())
	_check("bouton langue dans la carte sans chevauchement",
		language_rect.size.x > 1.0 and language_rect.size.y > 1.0
		and card_rect.encloses(language_rect)
		and not language_rect.intersects(next_rect)
		and not language_rect.intersects(skip_rect))
	_check("bouton langue focusable au clavier",
		language_button != null and language_button.is_inside_tree()
		and language_button.is_visible_in_tree()
		and language_button.focus_mode == Control.FOCUS_ALL)
	if language_button != null:
		language_button.pressed.emit()
		await _frames(1)
	_check("langue francaise immediate dans le tutoriel",
		Localizer.language == "fr"
		and str(language_button.text) == UX_TEXTS.format("UX_TUT_LANGUAGE", ["FR"])
		and str(tutorial.call("next_button").text) == UX_TEXTS.t("UX_TUT_NEXT"))
	_check("changement de langue garde etape et profil",
		UxState.tutorial_step == 0 and _path_of(hangar) == tutorial_path
		and str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_module")
	if language_button != null:
		language_button.grab_focus()
		await _frames(1)
		language_button.pressed.emit()
		await _frames(1)
	_check("langue russe immediate dans le tutoriel",
		Localizer.language == "ru"
		and str(language_button.text) == UX_TEXTS.format("UX_TUT_LANGUAGE", ["RU"])
		and UxState.tutorial_step == 0)
	if language_button != null:
		language_button.pressed.emit()
		await _frames(1)
	_check("retour a l'anglais dans le tutoriel",
		Localizer.language == "default"
		and str(language_button.text) == UX_TEXTS.format("UX_TUT_LANGUAGE", ["EN"]))
	Localizer._apply(previous_language, false)
	await _frames(1)
	# Clic sur la cible Planete : l'action reelle ouvre la carte, le tutoriel
	# reste actif a l'etape suivante quand on revient au hangar.
	UxState.set_tutorial_step(2)
	hangar.call("_sync_tutorial")
	await _frames(1)
	tutorial = hangar.call("get_tutorial_overlay")
	_check("etape carte affichee", tutorial != null
		and str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_map")
	if tutorial != null:
		tutorial.call("_on_target")
	await _frames(3)
	_check("cible carte ouvre la carte", _route_name() == "map", _route_name())
	_check("tutoriel garde l'etape suivante", UxState.tutorial_step == 3
		and UxState.tutorial_active(), str(UxState.tutorial_step))
	var map := _route()
	_check("carte du tutoriel garde le chemin", _path_of(map) == tutorial_path,
		_path_of(map))
	map.call("handle_back")
	await _frames(2)
	hangar = _route()
	tutorial = hangar.call("get_tutorial_overlay")
	_check("retour carte reprend le tutoriel", _route_name() == "hangar"
		and tutorial != null
		and str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_shop",
		str(tutorial.call("current_step")) if tutorial != null else "sans surcouche")
	# Derniere etape : le bouton Ouvrir la carte termine et route vers la carte.
	if tutorial != null:
		UxState.set_tutorial_step(count - 1)
		hangar.call("_sync_tutorial")
		await _frames(1)
		tutorial = hangar.call("get_tutorial_overlay")
		var next_button = tutorial.call("next_button") if tutorial != null else null
		_check("bouton Ouvrir la carte present", next_button != null)
		if next_button != null:
			next_button.pressed.emit()
		await _frames(3)
	_check("fin tutoriel ouvre la carte", _route_name() == "map", _route_name())
	_check("tutoriel marque termine", UxState.tutorial_done and not UxState.tutorial_active())
	_check("carte finale garde le chemin", _path_of(_route()) == tutorial_path,
		_path_of(_route()))
	UxState.reset_memory()


func _walk_fresh_profile() -> void:
	_check("menu principal ouvert", Router.goto("main_menu", {"savePath": save_path}))
	await _frames(2)
	var menu := _route()
	var state := _state_of(menu)
	_check("menu sur la route main_menu", _route_name() == "main_menu")
	_check("profil neuf valide", state != null and bool(state.validate_ship().get("ok", false)))
	_check("profil neuf sans niveau termine", state != null and state.max_completed_level == 0)
	_check("continuer vers le hangar", menu != null and str(menu.call("continue_route")) == "hangar")
	_check("menu conserve le chemin de sauvegarde", _path_of(menu) == save_path,
		_path_of(menu))
	menu.call("_on_continue_requested")
	await _frames(2)
	var hangar := _route()
	state = _state_of(hangar)
	_check("continuer ouvre le hangar", _route_name() == "hangar", _route_name())
	_check("le hangar garde le profil", state != null and state.max_completed_level == 0)
	_check("le hangar garde le chemin", _path_of(hangar) == save_path, _path_of(hangar))
	_check("sauvegarde creee", FileAccess.file_exists(save_path))
	_check("tutoriel affiche au premier passage",
		hangar != null and hangar.call("get_tutorial_overlay") != null)
	hangar.call("_on_tutorial_skipped")
	await _frames(1)
	_check("tutoriel ferme", hangar.call("get_tutorial_overlay") == null)

	hangar.call("_on_shop_requested")
	await _frames(2)
	var shop := _route()
	_check("hangar ouvre la boutique", _route_name() == "shop", _route_name())
	_check("boutique garde le profil", _state_of(shop) == state)
	_check("boutique garde le chemin", _path_of(shop) == save_path, _path_of(shop))
	shop.call("_on_back_requested")
	await _frames(2)
	hangar = _route()
	var all_shop_seen := true
	for pair_value in state.unlocked_modules:
		if typeof(pair_value) != TYPE_ARRAY or (pair_value as Array).size() < 2:
			continue
		if not UxState.is_shop_seen(int(pair_value[0]), int(pair_value[1])):
			all_shop_seen = false
	_check("boutique revient au hangar", _route_name() == "hangar"
		and all_shop_seen, _route_name())
	_check("retour boutique garde le chemin", _path_of(hangar) == save_path, _path_of(hangar))

	hangar.call("_on_settings_requested")
	await _frames(2)
	var settings := _route()
	_check("hangar ouvre les reglages", _route_name() == "settings", _route_name())
	_check("reglages gardent le profil", _state_of(settings) == state)
	_check("reglages gardent le chemin", _path_of(settings) == save_path, _path_of(settings))
	settings.call("_on_back_requested")
	await _frames(2)
	hangar = _route()
	_check("reglages reviennent au hangar", _route_name() == "hangar", _route_name())
	_check("retour reglages garde le chemin", _path_of(hangar) == save_path, _path_of(hangar))

	hangar.call("_on_map_requested")
	await _frames(2)
	var map := _route()
	_check("hangar ouvre la carte", _route_name() == "map", _route_name())
	_check("carte garde le profil", _state_of(map) == state)
	_check("carte garde le chemin", _path_of(map) == save_path, _path_of(map))
	map.call("_on_details_requested", 0, 0)
	await _frames(2)
	var details := _route()
	_check("carte ouvre la fiche", _route_name() == "details", _route_name())
	_check("fiche garde le profil", _state_of(details) == state)
	_check("fiche garde le chemin", _path_of(details) == save_path, _path_of(details))
	details.call("handle_back")
	await _frames(2)
	map = _route()
	_check("fiche revient a la carte", _route_name() == "map", _route_name())
	_check("retour fiche garde le chemin", _path_of(map) == save_path, _path_of(map))
	map.call("handle_back")
	await _frames(2)
	hangar = _route()
	_check("carte revient au hangar", _route_name() == "hangar", _route_name())

	hangar.call("_on_map_requested")
	await _frames(2)
	map = _route()
	var overlay = map.get("overlay")
	_check("carte prete avec un niveau disponible", overlay != null
		and bool(overlay.call("button_visibility").get("ok", false)))
	overlay.call("_confirm")
	await _frames(2)
	hangar = _route()
	state = _state_of(hangar)
	_check("confirmation carte revient au hangar", _route_name() == "hangar", _route_name())
	_check("niveau 0 choisi", state != null and state.current_level == Vector2i.ZERO)
	_check("hangar post-carte garde le chemin", _path_of(hangar) == save_path, _path_of(hangar))
	hangar.call("_on_launch_requested")
	await _frames(2)
	var game := _route()
	_check("lancement ouvre la partie", _route_name() == "game", _route_name())
	_check("partie sur le niveau 0", game != null and game.get("controller") != null
		and int(game.get("controller").state.level_x) == 0)
	game.set_process(false)
	var profile := game.get("controller").ship.source_state as ShipState
	_check("compteur d'essais incremente", profile != null and profile.tries == 1,
		str(profile.tries if profile != null else -1))
	_check("partie sauvegarde le niveau courant",
		_saved_profile().current_level == Vector2i.ZERO)
	game.get("controller").state.win()
	await _frames(1)
	_check("victoire prepare la recompense",
		not profile.pending_reward.is_empty()
		and (game.get("_reward_options") as Array).size() == 2)
	_check("victoire sauvee avant le choix", profile.is_level_completed(0, 0))
	_check("recompense sauvee avant le choix",
		not _saved_profile().pending_reward.is_empty())
	var crystals_before := profile.crystals
	game.call("_claim_reward", 0)
	await _frames(4)
	hangar = _route()
	state = _state_of(hangar)
	_check("choix de recompense revient au hangar", _route_name() == "hangar", _route_name())
	_check("recompense creditee et effacee", state != null
		and state.pending_reward.is_empty() and state.crystals > crystals_before,
		"%d -> %d" % [crystals_before, state.crystals if state != null else -1])
	_check("niveau 0 termine et sauvegarde",
		state != null and state.is_level_completed(0, 0)
		and _saved_profile().is_level_completed(0, 0))
	_check("hangar apres victoire garde le chemin", _path_of(hangar) == save_path, _path_of(hangar))
	_open_pending_containers(hangar)
	hangar.call("_on_launch_requested")
	await _frames(2)
	_check("relancer apres victoire ouvre la carte", _route_name() == "map", _route_name())
	map = _route()
	overlay = map.get("overlay")
	var next_node: Dictionary = {}
	for value in overlay.get("model").get("nodes", []):
		var node: Dictionary = value
		if bool(node.get("available", false)):
			next_node = node
			break
	_check("niveau suivant disponible dans le modele", not next_node.is_empty())
	var next_level := int(next_node.get("level", 1))
	var next_y := int(next_node.get("yLevel", 0))
	if not next_node.is_empty():
		overlay.call("_select", next_node)
		overlay.call("_confirm")
	await _frames(2)
	hangar = _route()
	state = _state_of(hangar)
	_check("choix du niveau suivant revient au hangar", _route_name() == "hangar", _route_name())
	_check("niveau suivant courant", state != null
		and state.current_level == Vector2i(next_level, next_y),
		str(state.current_level) if state != null else "sans etat")
	_open_pending_containers(hangar)
	hangar.call("_on_launch_requested")
	await _frames(2)
	game = _route()
	_check("partie du niveau suivant ouverte", _route_name() == "game" and game != null
		and int(game.get("controller").state.level_x) == next_level)
	game.set_process(false)
	profile = game.get("controller").ship.source_state as ShipState
	game.get("controller").state.lose("test")
	await _frames(1)
	game.call("_return_to_hangar")
	await _frames(4)
	hangar = _route()
	state = _state_of(hangar)
	_check("defaite revient au hangar", _route_name() == "hangar", _route_name())
	_check("defaite ne marque pas le niveau", state != null
		and not state.is_level_completed(next_level, next_y))
	_check("defaite garde le niveau courant", state != null
		and state.current_level == Vector2i(next_level, next_y))


func _walk_farm_and_annexes() -> void:
	var hangar := _route()
	if _route_name() != "hangar":
		Router.goto("main_menu", {"savePath": save_path})
		await _frames(2)
		Router.current_screen.call("_on_continue_requested")
		await _frames(2)
		hangar = _route()
	var hangar_state := _state_of(hangar)
	_open_pending_containers(hangar)
	var expected_level := hangar_state.current_level if hangar_state != null else Vector2i.ZERO
	hangar.call("_on_farm_requested")
	await _frames(2)
	var farm := _route()
	var state := _state_of(farm)
	_check("hangar ouvre la Faille", _route_name() == "farm", _route_name())
	_check("Faille garde le profil", state != null and hangar_state != null
		and state == hangar_state and state.current_level == expected_level)
	_check("Faille garde le chemin", _path_of(farm) == save_path, _path_of(farm))
	var farm_runs_before := state.farm_runs
	farm.call("_launch")
	await _frames(2)
	var game := _route()
	_check("Faille lance sa partie", _route_name() == "game" and game != null
		and bool(game.get("_farm_mode")))
	game.set_process(false)
	var profile := game.get("controller").ship.source_state as ShipState
	game.get("controller").state.extract()
	await _frames(1)
	_check("extraction Faille compte un run",
		profile.farm_runs == farm_runs_before + 1
		and bool(game.get("_farm_finished")))
	game.call("_return_to_hangar")
	await _frames(4)
	farm = _route()
	_check("fin de Faille revient au portail", _route_name() == "farm", _route_name())
	_check("Faille garde le chemin apres run", _path_of(farm) == save_path, _path_of(farm))
	_check("run Faille sauvegarde", _saved_profile().farm_runs == farm_runs_before + 1)
	farm.call("handle_back")
	await _frames(2)
	hangar = _route()
	_check("portail Faille revient au hangar", _route_name() == "hangar", _route_name())
	_open_pending_containers(hangar)

	state = _state_of(hangar)
	if state != null:
		state.engineers = 4
		state.crystals_r = 2
		state.crystals_g = 2
		state.crystals_b = 2
		hangar.get("overlay").set_state(state)
		await _frames(1)
	_check("atelier visible avec quatre ingenieurs",
		hangar.get("overlay") != null and bool(hangar.get("overlay").call("lab_visible")))
	hangar.call("_on_craft_requested")
	await _frames(2)
	var craft := _route()
	_check("hangar ouvre l'atelier", _route_name() == "craft", _route_name())
	_check("atelier garde le chemin", _path_of(craft) == save_path, _path_of(craft))
	craft.call("handle_back")
	await _frames(2)
	hangar = _route()
	_check("atelier revient au hangar", _route_name() == "hangar", _route_name())
	_open_pending_containers(hangar)
	state = _state_of(hangar)
	if state != null:
		state.crystals = 999
	hangar.call("_on_settings_requested")
	await _frames(2)
	var settings := _route()
	settings.call("_on_reset_requested")
	await _frames(2)
	hangar = _route()
	state = _state_of(hangar)
	_check("reset reglages revient au hangar", _route_name() == "hangar", _route_name())
	_check("reset reglages restaure le profil neuf",
		state != null and state.crystals != 999 and state.max_completed_level == 0)
	_check("reset reglages garde le chemin", _path_of(hangar) == save_path, _path_of(hangar))
	_check("reset reglages sauvegarde", _saved_profile().crystals != 999)
	_check("reset reglages relance le tutoriel",
		hangar.call("get_tutorial_overlay") != null)
	hangar.call("_on_tutorial_skipped")
	_open_pending_containers(hangar)

	hangar.call("handle_back")
	await _frames(2)
	var menu := _route()
	_check("retour hangar ouvre le menu", _route_name() == "main_menu", _route_name())
	_check("menu apres hangar garde le chemin", _path_of(menu) == save_path, _path_of(menu))
	menu.call("_on_trophies_requested")
	await _frames(2)
	var trophies := _route()
	_check("menu ouvre les trophees", _route_name() == "trophies", _route_name())
	_check("trophees gardent le chemin", _path_of(trophies) == save_path, _path_of(trophies))
	trophies.call("handle_back")
	await _frames(2)
	menu = _route()
	_check("trophees reviennent au menu", _route_name() == "main_menu", _route_name())
	_check("retour trophees garde le chemin", _path_of(menu) == save_path, _path_of(menu))
	menu.call("_on_records_requested")
	await _frames(2)
	var records := _route()
	_check("menu ouvre les records", _route_name() == "records", _route_name())
	_check("records gardent le chemin", _path_of(records) == save_path, _path_of(records))
	records.call("_on_back_requested")
	await _frames(2)
	menu = _route()
	_check("records reviennent au menu", _route_name() == "main_menu", _route_name())
	_check("retour records garde le chemin", _path_of(menu) == save_path, _path_of(menu))
	menu.call("_on_settings_requested")
	await _frames(2)
	settings = _route()
	_check("menu ouvre les reglages", _route_name() == "settings", _route_name())
	_check("reglages menu gardent le chemin", _path_of(settings) == save_path, _path_of(settings))
	settings.call("_on_back_requested")
	await _frames(2)
	menu = _route()
	_check("reglages menu reviennent au menu", _route_name() == "main_menu", _route_name())
	_check("retour reglages menu garde le chemin", _path_of(menu) == save_path, _path_of(menu))


func _walk_pending_reward_recovery() -> void:
	var pending_path := test_dir.path_join("pending.json")
	var state := ShipState.create_default(catalog)
	state.crystals = 10
	_check("lancement direct pour preparer une recompense",
		Router.goto("game", {"state": state, "savePath": pending_path,
			"level": 0, "levelY": 0, "returnRoute": "hangar"}))
	await _frames(2)
	var game := _route()
	game.set_process(false)
	game.get("controller").state.win()
	await _frames(1)
	var profile := game.get("controller").ship.source_state as ShipState
	_check("recompense en attente sauvegardee", not profile.pending_reward.is_empty()
		and FileAccess.file_exists(pending_path))
	var before_claim := profile.crystals
	Router.current_screen.queue_free()
	Router.current_screen = null
	await _frames(1)
	_check("menu recharge le profil isole", Router.goto("main_menu", {"savePath": pending_path}))
	await _frames(2)
	var menu := _route()
	_check("continuer detecte la recompense en attente",
		menu != null and str(menu.call("continue_route")) == "game",
		str(menu.call("continue_route")) if menu != null else "menu absent")
	menu.call("_on_continue_requested")
	await _frames(2)
	game = _route()
	_check("continuer rouvre directement la recompense", _route_name() == "game"
		and game != null and game.get("controller").state.phase == GameState.Phase.WON)
	game.set_process(false)
	_check("options de recompense restaurees",
		(game.get("_reward_options") as Array).size() == 2)
	var restored_state = game.get("controller").state
	var restored_report: Dictionary = restored_state.battle_report
	var pending_total := int(restored_state.reward_crystals)
	_check("rapport de combat restaure avec la recompense",
		not restored_report.is_empty() and bool(restored_report.get("won", false))
		and int(restored_report.get("bonus", -1)) >= 0
		and pending_total == int(profile.pending_reward.get("crystals", 0)),
		str(restored_report))
	game.call("_claim_reward", 0)
	await _frames(4)
	var hangar := _route()
	_open_pending_containers(hangar)
	var after := _state_of(hangar)
	_check("reprise de recompense revient au hangar", _route_name() == "hangar", _route_name())
	_check("recompense reprise creditee une fois",
		after != null and after.pending_reward.is_empty()
		and after.crystals == before_claim + pending_total)
	_check("hangar de reprise garde le chemin", _path_of(hangar) == pending_path,
		_path_of(hangar))


func _walk_final_level() -> void:
	var final_path := test_dir.path_join("final.json")
	var state := ShipState.create_default(catalog)
	state.max_completed_level = 126
	for level_x in range(0, 127):
		state.completed_levels[str(level_x) + ":0"] = true
	state.current_level = Vector2i(127, 0)
	state.crystals = 42
	_check("profil final sauvegarde", state.save_to_file(final_path))
	_check("menu final ouvert", Router.goto("main_menu", {"savePath": final_path}))
	await _frames(2)
	var menu := _route()
	menu.call("_on_continue_requested")
	await _frames(2)
	var hangar := _route()
	_check("hangar final ouvert", _route_name() == "hangar")
	_open_pending_containers(hangar)
	hangar.call("_on_launch_requested")
	await _frames(2)
	var game := _route()
	_check("niveau final 127 lance", _route_name() == "game" and game != null
		and int(game.get("controller").state.level_x) == 127,
		_route_name())
	if game == null or game.get("controller") == null:
		return
	game.set_process(false)
	var profile := game.get("controller").ship.source_state as ShipState
	game.get("controller").state.win()
	await _frames(1)
	_check("victoire finale prepare la recompense",
		not profile.pending_reward.is_empty() and bool(game.get("_completed_final")))
	game.call("_claim_reward", 0)
	await _frames(4)
	var winroom := _route()
	_check("victoire finale ouvre la winroom", _route_name() == "winroom", _route_name())
	var reset_state := _state_of(winroom)
	_check("winroom garde le chemin", _path_of(winroom) == final_path, _path_of(winroom))
	_check("winroom applique le reset",
		reset_state != null and reset_state.max_completed_level == 0
		and reset_state.crystals != 42 and reset_state.is_level_completed(0, 0) == false)
	_check("winroom garde le trophee WINNER",
		reset_state != null and reset_state.achievements.has("WINNER"))
	_check("reset final sauvegarde", _saved_profile(final_path).max_completed_level == 0
		and _saved_profile(final_path).achievements.has("WINNER"))
	winroom.call("handle_back")
	await _frames(2)
	hangar = _route()
	_check("winroom revient au hangar", _route_name() == "hangar", _route_name())
	_open_pending_containers(hangar)
	_check("hangar apres reset garde le chemin", _path_of(hangar) == final_path,
		_path_of(hangar))
