extends Control
## Point d'entrée : vérification des données, rendu CLI, ou jeu jouable.
##
## Les modes CLI restent disponibles pour les contrôles de régression dans les
## builds de développement ; en release, les drapeaux de développement sont
## refusés avec un message et un code de sortie 1. Une exécution normale
## (Windows/Android) affiche l'écran de chargement puis ouvre le menu principal ;
## le viewer de référence reste accessible avec `--viewer`.

const BACK_DEBOUNCE_MSEC := 250
## Échéance du rendu enfant : un pilote figé ne doit pas bloquer le parent.
const RENDER_GAME_TIMEOUT_MSEC := 600000
const RENDER_GAME_POLL_MSEC := 200

var _last_back_msec := -100000
var _app_paused := false


func _ready() -> void:
	# Le noeud doit rester actif lorsque l'arbre est mis en pause par le
	# passage en arrière-plan, afin de recevoir la reprise et le bouton retour.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	if not App.development_flag_refused.is_empty():
		get_tree().quit(1)
		return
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
		add_child(load("res://scripts/hangar/hangar_interaction_tests.gd").new())
		return

	if App.verify_farm:
		## Suite asynchrone : elle construit un vrai GameScreen, avance la boucle
		## fixe puis vérifie la banque et la sauvegarde de la Faille.
		add_child(load("res://scripts/farm/farm_tests.gd").new())
		return

	if App.verify_map_nav:
		## La suite carte -> hangar pilote de vrais clics et se termine seule
		## (rapport puis `quit`) : on l'instancie dans l'arbre et on la laisse
		## dérouler son `_run` asynchrone.
		add_child(load("res://scripts/progression/map_navigation_tests.gd").new())
		return

	if App.verify_crystal_return:
		## Retour au hangar en partie (cristaux, victoire, défaite, équipage) :
		## suite asynchrone qui écrit ses rapport puis quitte.
		add_child(load("res://scripts/game/crystal_return_tests.gd").new())
		return

	if App.verify_reward_recovery:
		## Récupération des récompenses non encaissées : même schéma.
		add_child(load("res://scripts/game/reward_recovery_tests.gd").new())
		return

	if App.verify_user_path:
		## Parcours utilisateur complet sur un profil isolé : suite asynchrone.
		add_child(load("res://scripts/progression/user_path_tests.gd").new())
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
		## Après `_ready`, les fixtures peuvent ajouter des noeuds à l'arbre.
		call_deferred("_verify_screens_and_quit")
		return

	if App.verify_ui_geometry:
		## Synchronous (aucun noeud dans l'arbre) : on peut quitter tout de suite.
		_verify_ui_geometry_and_quit()
		return

	if App.audit_levels:
		_audit_levels_and_quit()
		return

	if App.balance_sim:
		_balance_sim_and_quit()
		return

	if App.render_progress:
		add_child(load("res://scripts/progression/progress_renderer.gd").new())
		return

	if App.render_game:
		if App.render_game_worker:
			add_child(load("res://scripts/game/game_renderer.gd").new())
		else:
			_render_game_with_log_check()
		return

	if App.render_enemies:
		add_child(load("res://scripts/game/enemy_renderer.gd").new())
		return

	if App.bench_farm:
		add_child(load("res://scripts/farm/farm_bench.gd").new())
		return

	if App.render_hangar:
		add_child(load("res://scripts/hangar/hangar_renderer.gd").new())
		return

	if App.render_screens:
		add_child(load("res://scripts/menu/screens_renderer.gd").new())
		return

	if App.render_modules:
		add_child(load("res://scripts/viewer/module_lab_renderer.gd").new())
		return

	if App.verify_modules:
		_verify_modules_and_quit()
		return

	if App.render_generators:
		var report: Dictionary = load("res://scripts/generators/generator_batch.gd").render_validation(App.generator_output)
		print("GENERATOR_RENDER " + JSON.stringify({
			"ok": int(report.get("failures", 1)) == 0,
			"entries": int(report.get("entries", 0)),
			"failures": int(report.get("failures", 0)),
			"output": str(report.get("output", "")),
		}))
		get_tree().quit(0 if int(report.get("failures", 1)) == 0 else 1)
		return

	if App.render_all:
		var render: Node = load("res://scenes/render.tscn").instantiate()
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
	if App.language_select:
		if not Router.goto("language_select"):
			push_error("[Main] impossible d'ouvrir le choix de langue")
		if not App.capture_ui.is_empty():
			_capture_ui.call_deferred()
		return
	if App.loading:
		if not Router.goto("loading"):
			push_error("[Main] impossible d'ouvrir l'écran de chargement")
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
	# Exécution normale : au tout premier lancement, l'écran de choix de langue
	# précède l'écran de chargement ; au plus tard après 2 s, le menu s'ouvre.
	# Continuer ouvre le hangar (ou le jeu si une récompense attend), avec la
	# sauvegarde ou une progression neuve.
	# Sur ordinateur, ouvrir la fenêtre agrandie : le cadrage remplit alors
	# l'écran au lieu de rester une fenêtre 1280 x 720. Les modes CLI et les
	# captures gardent leur résolution demandée.
	if OS.has_feature("pc") and App.capture_ui.is_empty() \
			and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	if Localizer.needs_language_prompt(App.test_mode or App.fixed_language):
		if Router.goto("language_select"):
			if not App.capture_ui.is_empty():
				_capture_ui.call_deferred()
			return
	if not Router.goto("loading"):
		push_error("[Main] impossible d'ouvrir l'écran de chargement")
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
	var report: Dictionary = load("res://scripts/ship/ship_tests.gd").new().run()
	var output := App.report_path("hangar/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false))
		file.close()
	print("SHIP_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _render_game_with_log_check() -> void:
	## Le rendu tourne dans un processus enfant : ses erreurs moteur (dont
	## « resources still in use at exit ») ne sont visibles qu'après sa sortie.
	## Le parent suit le journal du `--log-file` enfant, l'affiche au fil de
	## l'eau, et échoue sur toute ligne d'erreur, sur un délai dépassé, sur un
	## journal absent ou sur un rapport absent/incomplet. L'enfant reste
	## fenêtré : le pilote « headless » n'émet pas `frame_post_draw` (le rendu
	## attendrait sans fin) et ne produit aucune image. Sa fenêtre est petite
	## et ne sert qu'à donner un contexte graphique.
	var log_path := OS.get_temp_dir().path_join(
		"galaxy-siege-render-%d.log" % OS.get_process_id())
	var report_path := App.absolute_path(App.game_output).path_join(
		"render-report.json")
	# Le rapport de comparaison ne doit jamais survivre à ce lancement : un
	# rapport périmé ferait croire à un contrôle frais.
	var golden_path := App.absolute_path(App.game_output).path_join(
		"golden-report.json")
	if FileAccess.file_exists(golden_path):
		DirAccess.remove_absolute(golden_path)
	# Un rapport d'une exécution précédente ne doit pas faire passer un enfant
	# mort trop tôt : seul un rapport réécrit pendant ce lancement compte.
	var report_mtime := 0
	if FileAccess.file_exists(report_path):
		report_mtime = FileAccess.get_modified_time(report_path)
	if FileAccess.file_exists(log_path):
		DirAccess.remove_absolute(log_path)
	var args := ["--path", ProjectSettings.globalize_path("res://"),
		"--log-file", log_path, "--resolution", "480x270",
		"--position", "0,0", "--"]
	if OS.is_stdout_verbose():
		args.append("--verbose")
	args.append("--render-game-worker=" + App.game_output)
	var pid := OS.create_process(OS.get_executable_path(), args, false)
	if pid <= 0:
		printerr("[GameRender] lancement du processus enfant impossible.")
		get_tree().quit(1)
		return
	var deadline := Time.get_ticks_msec() + RENDER_GAME_TIMEOUT_MSEC
	var lines_read := 0
	var first_error := ""
	var timed_out := false
	while true:
		var step := _read_new_log_lines(log_path, lines_read)
		lines_read = int(step["next"])
		if first_error.is_empty():
			first_error = str(step["error"])
		if not OS.is_process_running(pid):
			break
		if Time.get_ticks_msec() >= deadline:
			OS.kill(pid)
			timed_out = true
			await get_tree().create_timer(0.2).timeout
			break
		await get_tree().create_timer(RENDER_GAME_POLL_MSEC / 1000.0).timeout
	# Dernières lignes écrites entre le dernier sondage et la sortie.
	var tail := _read_new_log_lines(log_path, lines_read)
	lines_read = int(tail["next"])
	if first_error.is_empty():
		first_error = str(tail["error"])
	var log_present := FileAccess.file_exists(log_path)
	var report_fresh := FileAccess.file_exists(report_path) \
		and FileAccess.get_modified_time(report_path) != report_mtime
	var report_ok := false
	var capture_names: Array = []
	if report_fresh:
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string(report_path))
		if parsed is Dictionary:
			var report_data := parsed as Dictionary
			report_ok = bool(report_data.get("ok", false))
			for value in report_data.get("captures", []):
				if value is Dictionary and value.has("name"):
					capture_names.append(str(value["name"]))
	if log_present:
		DirAccess.remove_absolute(log_path)
	var compare_ok := true
	if App.game_compare and report_ok:
		var compared := _compare_game_captures(capture_names)
		compare_ok = bool(compared.get("ok", false))
	var reason := ""
	if timed_out:
		reason = "délai de %d s dépassé" % (RENDER_GAME_TIMEOUT_MSEC / 1000)
	elif not first_error.is_empty():
		reason = "ligne d'erreur : " + first_error
	elif not log_present:
		reason = "journal enfant absent"
	elif not report_ok:
		reason = "rapport absent ou incomplet"
	elif not compare_ok:
		reason = "comparaison pixel en échec (seuil %.2f %%)" \
			% (App.game_compare_threshold * 100.0)
	if not reason.is_empty():
		printerr("[GameRender] échec : %s" % reason)
		get_tree().quit(1)
		return
	print("[GameRender] rendu enfant terminé, journal sans erreur.")
	get_tree().quit(0)


func _read_new_log_lines(path: String, from_index: int) -> Dictionary:
	## Imprime les lignes déjà écrites et renvoie l'index suivant avec la
	## première ligne d'erreur trouvée (chaîne vide s'il n'y en a pas).
	var lines := _read_text_lines(path)
	var next := from_index
	var error := ""
	while next < lines.size():
		var line := str(lines[next])
		next += 1
		print(line)
		if error.is_empty() and _is_error_line(line):
			error = line.strip_edges()
	return {"next": next, "error": error}


func _read_text_lines(path: String) -> PackedStringArray:
	if not FileAccess.file_exists(path):
		return PackedStringArray()
	return FileAccess.get_file_as_string(path).split("\n", false)


func _compare_game_captures(names: Array) -> Dictionary:
	## Compare les captures écrites par l'enfant à la référence figée. Le
	## rapport est écrit à côté des PNG, dans le dossier de sortie demandé.
	var output_dir := App.absolute_path(App.game_output)
	var golden: GDScript = load("res://scripts/game/game_render_golden.gd")
	if golden == null:
		return {"ok": false, "failures": [{"name": "*", "reason": "script de comparaison absent de cet export"}], "captures": {}}
	var result: Dictionary = golden.compare(output_dir, names,
		App.absolute_path(golden.BASELINE_DIR),
		App.game_compare_threshold)
	var file := FileAccess.open(output_dir.path_join("golden-report.json"),
		FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(result, "  ", false) + "\n")
		file.close()
	var captures: Dictionary = result["captures"]
	if not captures.is_empty():
		print("[GameRender] comparaison pixel, seuil %.2f %% :" %
			(App.game_compare_threshold * 100.0))
		var worst := 0.0
		for value in captures.keys():
			var name := str(value)
			var entry: Dictionary = captures[name]
			var diff := float(entry.get("diff", 1.0))
			worst = maxf(worst, diff)
			print("  %-24s %.4f %s" % [name, diff,
				"OK" if bool(entry.get("ok", false)) else "ÉCART"])
		print("[GameRender] écart maximal %.4f / seuil %.4f" % [worst,
			App.game_compare_threshold])
	for value in result.get("failures", []):
		var failure := value as Dictionary
		if failure == null:
			continue
		var detail := str(failure.get("reason", ""))
		var failure_name := str(failure.get("name", "?"))
		if failure_name == "*":
			printerr("[GameRender] comparaison pixel impossible : %s" % detail)
		elif detail.is_empty():
			printerr("[GameRender] capture %s : écart %.4f > seuil %.4f" % [
				failure_name, float(failure.get("diff", 1.0)),
				App.game_compare_threshold])
		else:
			printerr("[GameRender] capture %s : %s" % [failure_name, detail])
	return result


static func _is_error_line(line: String) -> bool:
	## Godot écrit ses erreurs en tête de ligne ; un chemin nommé « ERROR-case »
	## ne doit pas faire échouer un rendu propre.
	var stripped := line.strip_edges()
	for prefix in ["ERROR:", "USER ERROR:", "SCRIPT ERROR:"]:
		if stripped.begins_with(prefix):
			return true
	return false


func _verify_game_and_quit() -> void:
	var tests: Node = load("res://scripts/game/game_tests.gd").new()
	add_child(tests)
	var report: Dictionary = await tests.run()
	tests.queue_free()
	var output := App.report_path("game/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("GAME_REPORT " + JSON.stringify(report))
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_enemies_and_quit() -> void:
	var tests: Node = load("res://scripts/game/enemy_tests.gd").new()
	var report: Dictionary = tests.run()
	# Suite synchrone : le nœud n'est jamais ajouté à l'arbre ; sans free()
	# explicite, le nœud, son script et ses données restent vivants à la sortie.
	tests.free()
	var output := App.report_path("enemies/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("ENEMY_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_audio_and_quit() -> void:
	var report: Dictionary = await load("res://scripts/audio/audio_tests.gd").new().run()
	var output := App.report_path("audio/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("AUDIO_REPORT " + JSON.stringify(report))
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_progress_and_quit() -> void:
	var report: Dictionary = load("res://scripts/progression/progress_tests.gd").new().run()
	var output := App.report_path("progress/verify-report.json")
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
	var report: Dictionary = load("res://scripts/menu/menu_tests.gd").new().run()
	var output := App.report_path("screens/verify-report.json")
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
	var report: Dictionary = load("res://scripts/ui/ui_geometry_tests.gd").new().run()
	var output := App.report_path("screens/ui-geometry-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("UI_GEOMETRY_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_modules_and_quit() -> void:
	var report: Dictionary = load("res://scripts/viewer/module_lab_tests.gd").new().run()
	var output := App.report_path("modules/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("MODULE_VERIFY " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _verify_generators_and_quit() -> void:
	var report: Dictionary = load("res://scripts/generators/generator_batch.gd").verify()
	var output := App.report_path("generators/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false))
		file.close()
	print("GENERATOR_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _audit_levels_and_quit() -> void:
	var report: Dictionary = load("res://scripts/audit/level_audit.gd").new().run()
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


func _balance_sim_and_quit() -> void:
	var report: Dictionary = load("res://scripts/audit/balance_simulation.gd").new().run()
	var output := App.absolute_path("docs/balance-simulations.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	var summary := {
		"ok": bool(report.get("ok", false)),
		"levels": (report.get("levels", []) as Array).size(),
		"strategies": (report.get("strategies", []) as Array).size(),
		"errors": (report.get("errors", []) as Array).size(),
	}
	print("BALANCE_SIM_REPORT " + JSON.stringify(summary))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)


func _capture_ui() -> void:
	# Le routeur affiche un voile de fondu opaque pendant 0,16 s. Sans cette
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
