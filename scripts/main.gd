extends Control
## Point d'entrée : vérification des données, rendu CLI, ou viewer interactif.

const RENDER_SCENE := preload("res://scenes/render.tscn")


func _ready() -> void:
	if App.verify_mode:
		_verify_and_quit()
		return

	if App.render_all:
		var render := RENDER_SCENE.instantiate()
		add_child(render)
		return

	Router.set_host($ScreenHost)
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
