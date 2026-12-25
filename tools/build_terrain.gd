extends Node
## Six jeux de 16 masques par secteur. Seuls les PNG entrent dans le jeu.
const DEST := "res://assets/sprites/terrain/"

func _ready() -> void:
	call_deferred("_render")


func _render() -> void:
	if not App.test_mode or DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(1024,1536)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var panel := ColorRect.new()
	panel.size = vp.size
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string("res://tools/terrain_bake.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	panel.material = material
	vp.add_child(panel)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	for i in range(4):
		material.set_shader_parameter("mineral",i)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := vp.get_texture().get_image()
		if image.get_pixel(0,0).a>.1 or image.get_pixel(64,64).a<.95:
			push_error("Échec du masque de terrain")
			get_tree().quit(1)
			return
		image.fix_alpha_edges()
		var result := image.save_png(DEST+"strata_%d.png"%i)
		if result!=OK:
			get_tree().quit(3)
			return
		print("TERRAIN ",i," / 96 cadres")
	vp.queue_free()
	await get_tree().process_frame
	get_tree().quit()
