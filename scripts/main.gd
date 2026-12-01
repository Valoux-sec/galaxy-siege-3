extends Control
## Point d'entrée : vérification des données, rendu CLI, ou viewer interactif.

const RENDER_SCENE := preload("res://scenes/render.tscn")
const GENERATOR_BATCH := preload("res://scripts/generators/generator_batch.gd")
const SHIP_TESTS := preload("res://scripts/ship/ship_tests.gd")
const HANGAR_RENDERER := preload("res://scripts/hangar/hangar_renderer.gd")
const HANGAR_INTERACTION_TESTS := preload("res://scripts/hangar/hangar_interaction_tests.gd")
const GAME_TESTS := preload("res://scripts/game/game_tests.gd")
const GAME_RENDERER := preload("res://scripts/game/game_renderer.gd")
const ENEMY_TESTS := preload("res://scripts/game/enemy_tests.gd")
const ENEMY_RENDERER := preload("res://scripts/game/enemy_renderer.gd")
const PROGRESS_TESTS := preload("res://scripts/progression/progress_tests.gd")
const PROGRESS_RENDERER := preload("res://scripts/progression/progress_renderer.gd")
const AUDIO_TESTS := preload("res://scripts/audio/audio_tests.gd")


func _ready() -> void:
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

	if App.verify_game:
		_verify_game_and_quit()
		return

	if App.verify_enemies:
		_verify_enemies_and_quit()
		return

	if App.verify_progress:
		_verify_progress_and_quit()
		return

	if App.verify_audio:
		_verify_audio_and_quit()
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

	if App.render_hangar:
		add_child(HANGAR_RENDERER.new())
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
	if App.settings:
		if not Router.goto("settings"):
			push_error("[Main] impossible d'ouvrir les réglages")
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
	var params: Dictionary = {}
	if not App.startup_scene.is_empty():
		params["scene"] = App.startup_scene
	if not Router.goto("viewer", params):
		push_error("[Main] impossible d'ouvrir le viewer")

	if not App.capture_ui.is_empty():
		_capture_ui.call_deferred()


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


func _capture_ui() -> void:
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
