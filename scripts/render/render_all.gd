extends Node
## Rendu hors écran des 11 scènes dans des PNG 820 x 480.
##
## Lancer :
##   godot --path . -- --render-all=docs/renders/godot
##   godot --path . -- --render-all=docs/renders/godot --scene=hangar
##
## Chaque PNG est produit par un SubViewport de taille exacte, indépendant de
## la taille de la fenêtre. Sert de base à tools/compare_renders.py.

const SceneViewScript := preload("res://scripts/viewer/scene_view.gd")


func _ready() -> void:
	_run()


func _run() -> void:
	var output_dir := App.absolute_path(App.render_output)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[Render] dossier de sortie impossible : %s (%s)" %
			[output_dir, error_string(mkdir_error)])
		get_tree().quit(2)
		return

	var viewport := SubViewport.new()
	viewport.size = App.STAGE_SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var scene_view := SceneViewScript.new()
	scene_view.size = Vector2(App.STAGE_SIZE)
	viewport.add_child(scene_view)

	var names: Array = DataStore.scene_names()
	if not App.startup_scene.is_empty() and not DataStore.get_scene(App.startup_scene).is_empty():
		names = [App.startup_scene]

	var failures := 0
	print("[Render] %d scène(s) -> %s" % [names.size(), output_dir])
	for scene_name in names:
		scene_view.call("set_scene", str(scene_name))
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw

		var image := viewport.get_texture().get_image()
		if image == null or image.is_empty():
			push_error("[Render] image vide : %s" % scene_name)
			failures += 1
			continue
		var path := output_dir.path_join("%s.png" % scene_name)
		var save_error := image.save_png(path)
		if save_error != OK:
			push_error("[Render] écriture impossible : %s (%s)" %
				[path, error_string(save_error)])
			failures += 1
			continue
		print("[Render] %s -> %s (%dx%d)" %
			[scene_name, path, image.get_width(), image.get_height()])

	print("[Render] terminé : %d scène(s), %d échec(s)" % [names.size(), failures])
	get_tree().quit(0 if failures == 0 else 3)
