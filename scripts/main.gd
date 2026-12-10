extends Control
## Point d'entrée : vérification des données, rendu CLI, ou jeu jouable.
##
## Les modes CLI restent disponibles pour les contrôles de régression. Une
## exécution normale (Windows/Android) démarre sur le hangar ; le viewer de
## référence reste accessible avec `--viewer`.

const RENDER_SCENE := preload("res://scenes/render.tscn")
const GENERATOR_BATCH := preload("res://scripts/generators/generator_batch.gd")
const SHIP_TESTS := preload("res://scripts/ship/ship_tests.gd")
const HANGAR_RENDERER := preload("res://scripts/hangar/hangar_renderer.gd")
const SCREENS_RENDERER := preload("res://scripts/menu/screens_renderer.gd")
const MODULE_LAB_RENDERER := preload("res://scripts/viewer/module_lab_renderer.gd")
const MODULE_LAB_TESTS := preload("res://scripts/viewer/module_lab_tests.gd")
const HANGAR_INTERACTION_TESTS := preload("res://scripts/hangar/hangar_interaction_tests.gd")
const FARM_TESTS := preload("res://scripts/farm/farm_tests.gd")
const FARM_BENCH := preload("res://scripts/farm/farm_bench.gd")
const GAME_TESTS := preload("res://scripts/game/game_tests.gd")
const GAME_RENDERER := preload("res://scripts/game/game_renderer.gd")
const ENEMY_TESTS := preload("res://scripts/game/enemy_tests.gd")
const ENEMY_RENDERER := preload("res://scripts/game/enemy_renderer.gd")
const PROGRESS_TESTS := preload("res://scripts/progression/progress_tests.gd")
const PROGRESS_RENDERER := preload("res://scripts/progression/progress_renderer.gd")
const AUDIO_TESTS := preload("res://scripts/audio/audio_tests.gd")
const LEVEL_AUDIT := preload("res://scripts/audit/level_audit.gd")
const MENU_TESTS := preload("res://scripts/menu/menu_tests.gd")
const MAP_NAVIGATION_TESTS := preload("res://scripts/progression/map_navigation_tests.gd")
const CRYSTAL_RETURN_TESTS := preload("res://scripts/game/crystal_return_tests.gd")
const REWARD_RECOVERY_TESTS := preload("res://scripts/game/reward_recovery_tests.gd")
const UI_GEOMETRY_TESTS := preload("res://scripts/ui/ui_geometry_tests.gd")
const BACK_DEBOUNCE_MSEC := 250

var _last_back_msec := -100000
var _app_paused := false


func _ready() -> void:
	# Le noeud doit rester actif lorsque l'arbre est mis en pause par le
	# passage en arrière-plan, afin de recevoir la reprise et le bouton retour.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	if App.verify_mode:
		_verify_and_quit()
		return

	if App.verify_generators:
		_verify_generators_and_quit()
		return

	if App.verify_ship:
		_verify_ship_and_quit()
		return

	if App.verify_hangar_ui:
		add_child(HANGAR_INTERACTION_TESTS.new())
		return

	if App.verify_farm:
		## Suite asynchrone : elle construit un vrai GameScreen, avance la boucle
		## fixe puis vérifie la banque et la sauvegarde de la Faille.
		add_child(FARM_TESTS.new())
		return

	if App.verify_map_nav:
		## La suite carte -> hangar pilote de vrais clics et se termine seule
		## (rapport puis `quit`) : on l'instancie dans l'arbre et on la laisse
		## dérouler son `_run` asynchrone.
		add_child(MAP_NAVIGATION_TESTS.new())
		return

	if App.verify_crystal_return:
		## Retour au hangar en partie (cristaux, victoire, défaite, équipage) :
		## suite asynchrone qui écrit ses rapport puis quitte.
		add_child(CRYSTAL_RETURN_TESTS.new())
		return

	if App.verify_reward_recovery:
		## Récupération des récompenses non encaissées : même schéma.
		add_child(REWARD_RECOVERY_TESTS.new())
		return

	if App.verify_game:
		_verify_game_and_quit()
		return

	if App.verify_enemies:
		_verify_enemies_and_quit()
		return

	if App.verify_progress:
		## Après `_ready`, l'arbre n'est plus en cours de construction : les
		## fixtures de la suite peuvent ajouter et retirer leurs noeuds.
		call_deferred("_verify_progress_and_quit")
		return

	if App.verify_audio:
		_verify_audio_and_quit()
		return

	if App.verify_screens:
		_verify_screens_and_quit()
		return

	if App.verify_ui_geometry:
		## Synchronous (aucun noeud dans l'arbre) : on peut quitter tout de suite.
		_verify_ui_geometry_and_quit()
		return

	if App.audit_levels:
		_audit_levels_and_quit()
		return

	if App.render_progress:
		add_child(PROGRESS_RENDERER.new())
		return

	if App.render_game:
		add_child(GAME_RENDERER.new())
		return

	if App.render_enemies:
		add_child(ENEMY_RENDERER.new())
		return

	if App.bench_farm:
		add_child(FARM_BENCH.new())
		return

	if App.render_hangar:
		add_child(HANGAR_RENDERER.new())
		return

	if App.render_screens:
		add_child(SCREENS_RENDERER.new())
		return

	if App.render_modules:
		add_child(MODULE_LAB_RENDERER.new())
		return

	if App.verify_modules:
		_verify_modules_and_quit()
		return

	if App.render_generators:
		var report := GENERATOR_BATCH.render_validation(App.generator_output)
		print("GENERATOR_RENDER " + JSON.stringify({
			"ok": int(report.get("failures", 1)) == 0,
			"entries": int(report.get("entries", 0)),
			"failures": int(report.get("failures", 0)),
			"output": str(report.get("output", "")),
		}))
		get_tree().quit(0 if int(report.get("failures", 1)) == 0 else 1)
		return

	if App.render_all:
		var render := RENDER_SCENE.instantiate()
		add_child(render)
		return

	Router.set_host($ScreenHost)
	if App.map:
		if not Router.goto("map"):
			push_error("[Main] impossible d'ouvrir la carte")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.shop:
		if not Router.goto("shop"):
			push_error("[Main] impossible d'ouvrir la boutique")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.craft:
		if not Router.goto("craft"):
			push_error("[Main] impossible d'ouvrir l'atelier")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.settings:
		if not Router.goto("settings"):
			push_error("[Main] impossible d'ouvrir les réglages")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.trophies:
		if not Router.goto("trophies"):
			push_error("[Main] impossible d'ouvrir les trophées")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.winroom:
		## Route de prévisualisation : ne jamais réinitialiser le profil réel
		## depuis un simple `--winroom`. Le vrai reset passe par le jeu.
		if not Router.goto("winroom", {"renderMode": true}):
			push_error("[Main] impossible d'ouvrir winroom")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.details:
		if not Router.goto("details"):
			push_error("[Main] impossible d'ouvrir details")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.records:
		if not Router.goto("records", {"state": _fresh_state()}):
			push_error("[Main] impossible d'ouvrir records")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.main_menu:
		if not Router.goto("main_menu"):
			push_error("[Main] impossible d'ouvrir le menu principal")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.farm:
		if not Router.goto("farm", {"state": _fresh_state()}):
			push_error("[Main] impossible d'ouvrir la Faille")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.farm_run:
		if not Router.goto("game", {
			"state": _fresh_state(),
			"farm": true,
			"farmSeed": 12345,
			"returnRoute": "farm",
		}):
			push_error("[Main] impossible de lancer la Faille")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.game:
		if not Router.goto("game", {"demo": App.game_demo, "level": App.game_level}):
			push_error("[Main] impossible d'ouvrir la partie")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.hangar:
		if not Router.goto("hangar", {"demo": App.hangar_demo}):
			push_error("[Main] impossible d'ouvrir le hangar")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.generator_lab:
		if not Router.goto("generators"):
			push_error("[Main] impossible d'ouvrir le laboratoire")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.module_lab:
		if not Router.goto("modules"):
			push_error("[Main] impossible d'ouvrir l'atelier des modules")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.viewer or not App.startup_scene.is_empty():
		var params: Dictionary = {}
		if not App.startup_scene.is_empty():
			params["scene"] = App.startup_scene
		if not Router.goto("viewer", params):
			push_error("[Main] impossible d'ouvrir le viewer")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	# Exécution normale : MainMenu.as est le premier écran ; Continuer ouvre le
	# hangar avec la sauvegarde, ou une progression neuve si elle est absente.
	# Sur ordinateur, ouvrir la fenêtre agrandie : le cadrage remplit alors
	# l'écran au lieu de rester une fenêtre 1280 x 720. Les modes CLI et les
	# captures gardent leur résolution demandée.
	if OS.has_feature("pc") and App.capture_ui.is_empty() \
			and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	if not Router.goto("main_menu"):
		push_error("[Main] impossible d'ouvrir le menu principal")

	if not App.capture_ui.is_empty():
		_capture_ui.call_deferred()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back_request()
		NOTIFICATION_APPLICATION_PAUSED:
			_handle_app_pause()
		NOTIFICATION_APPLICATION_RESUMED:
			_handle_app_resume()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
		_toggle_fullscreen()
		get_viewport().set_input_as_handled()


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _handle_back_request() -> void:
	# Godot peut livrer deux notifications pour un seul appui sur certaines
	# versions d'Android : un délai court évite de quitter deux écrans d'un coup.
	var now := Time.get_ticks_msec()
	if now - _last_back_msec < BACK_DEBOUNCE_MSEC:
		return
	_last_back_msec = now
	if _app_paused:
		return
	var screen := Router.current_screen
	if screen != null and screen.has_method("handle_back"):
		if bool(screen.call("handle_back")):
			return
	# Sur le hangar (ou un écran sans retour propre), le bouton retour quitte
	# l'application. Les écrans de jeu, carte, boutique et réglages sauvegardent
	# leur état avant de rejoindre le hangar.
	get_tree().quit()


func _handle_app_pause() -> void:
	if _app_paused:
		return
	_app_paused = true
	var screen := Router.current_screen
	if screen != null and screen.has_method("handle_app_pause"):
		screen.call("handle_app_pause")
	get_tree().paused = true


func _handle_app_resume() -> void:
	if not _app_paused:
		return
	_app_paused = false
	get_tree().paused = false


func _fresh_state() -> ShipState:
	## Profil neuf pour les écrans ouverts seuls en CLI (records).
	var catalog := ModuleCatalog.new()
	var state := ShipState.new(catalog)
	if not state.load_from_file(ShipState.PROFILE_PATH) or state.modules.is_empty():
		state = ShipState.create_default(catalog)
	return state


func _verify_and_quit() -> void:
	var report := DataStore.report()
	print("DATA_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report["ok"]) else 1)


func _verify_ship_and_quit() -> void:
	var report := SHIP_TESTS.new().run()
	var output := App.absolute_path("docs/renders/hangar/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false))
		file.close()
	print("SHIP_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_game_and_quit() -> void:
	var report := GAME_TESTS.new().run()
	var output := App.absolute_path("docs/renders/game/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("GAME_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_enemies_and_quit() -> void:
	var report := ENEMY_TESTS.new().run()
	var output := App.absolute_path("docs/renders/enemies/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("ENEMY_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_audio_and_quit() -> void:
	var report := AUDIO_TESTS.new().run()
	var output := App.absolute_path("docs/renders/audio/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("AUDIO_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_progress_and_quit() -> void:
	var report := PROGRESS_TESTS.new().run()
	var output := App.absolute_path("docs/renders/progress/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("PROGRESS_REPORT " + JSON.stringify(report))
	## Les fixtures de boutique déclenchent de vrais effets audio : on les
	## arrête avant `quit` pour ne pas laisser de lectures en cours.
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	await get_tree().process_frame
	await get_tree().process_frame
	## Laisse au serveur audio le temps de relâcher les lectures arrêtées.
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_screens_and_quit() -> void:
	var report := MENU_TESTS.new().run()
	var output := App.absolute_path("docs/renders/screens/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("SCREEN_REPORT " + JSON.stringify(report))
	## Les écrans de cycle de vie lancent de vraies musiques : laisser au
	## serveur audio le temps de relâcher les lecteurs avant `quit`.
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_ui_geometry_and_quit() -> void:
	var report := UI_GEOMETRY_TESTS.new().run()
	var output := App.absolute_path("docs/renders/screens/ui-geometry-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("UI_GEOMETRY_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_modules_and_quit() -> void:
	var report := MODULE_LAB_TESTS.new().run()
	var output := App.absolute_path("docs/renders/modules/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("MODULE_VERIFY " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_generators_and_quit() -> void:
	var report := GENERATOR_BATCH.verify()
	var output := App.absolute_path("docs/renders/generators/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false))
		file.close()
	print("GENERATOR_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _audit_levels_and_quit() -> void:
	var report := LEVEL_AUDIT.new().run()
	var output := App.absolute_path("docs/audit/levels.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	var summary := {
		"ok": bool(report.get("ok", false)),
		"levelsAudited": int(report.get("levelsAudited", 0)),
		"levelsOk": int(report.get("levelsOk", 0)),
		"failureCount": (report.get("failures", []) as Array).size(),
		"version": str(report.get("version", "")),
	}
	print("LEVEL_AUDIT_REPORT " + JSON.stringify(summary))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _capture_ui() -> void:
	# Le routeur affiche un voile de fondu opaque pendant 0,28 s. Sans cette
	# attente, --capture-ui photographiait le voile et non l'écran demandé.
	await get_tree().create_timer(App.capture_delay).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		push_error("[Main] capture UI vide")
		get_tree().quit(1)
		return
	var output := App.absolute_path(App.capture_ui)
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var save_error := image.save_png(output)
	print("[Main] capture UI -> %s (%s)" % [output, error_string(save_error)])
	get_tree().quit(0 if save_error == OK else 1)
