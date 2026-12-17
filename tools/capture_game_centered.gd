extends SceneTree
## Captures de jeu pour docs/renders/responsive.
##
## Le mode `--game --capture-ui` photographie la vue de départ réelle : le
## vaisseau est au bord bas du niveau. Pour les captures de présentation, on
## reprend le cadrage des rendus de référence (`game_renderer._center`) :
## vaisseau de démonstration placé sous le cœur, caméra centrée.
##
## Lancer avec le binaire Godot du projet, sans `--headless` :
##   godot --path . --script res://tools/capture_game_centered.gd

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SPECS := [
	{"size": Vector2i(1600, 720), "path": "docs/renders/responsive/mobile/game.png"},
	{"size": Vector2i(1180, 820), "path": "docs/renders/responsive/tablet/game.png"},
	{"size": Vector2i(1600, 900), "path": "docs/renders/responsive/desktop/game.png"},
]

var started := false


func _process(_delta: float) -> bool:
	if started:
		return false
	started = true
	_run()
	return false


func _run() -> void:
	var catalog = load("res://scripts/ship/module_catalog.gd").new()
	for spec in SPECS:
		# La capture mobile simule le cadrage mobile (pleine largeur).
		STAGE_LAYOUT.force_fill_width = spec["size"] == Vector2i(1600, 720)
		var viewport := SubViewport.new()
		viewport.size = spec["size"]
		viewport.transparent_bg = false
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var state = load("res://scripts/ship/ship_state.gd").create_demo(catalog)
		var screen = load("res://scripts/game/game_screen.gd").new()
		screen.size = Vector2(spec["size"])
		viewport.add_child(screen)
		screen.setup({"state": state, "renderMode": true})
		screen.set_process(false)
		if screen.controller == null:
			print("CAPTURE_FAIL setup ", spec["path"])
			viewport.free()
			continue
		screen.controller.debug_place_ship(
			screen.controller.level.lair_position() + Vector2(0, 450))
		for _index in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image == null or image.is_empty():
			print("CAPTURE_FAIL image ", spec["path"])
		else:
			var output := ProjectSettings.globalize_path("res://" + str(spec["path"]))
			var save_error := image.save_png(output)
			print("CAPTURE_OK ", spec["path"], " ", image.get_size(), " err=", save_error)
		viewport.remove_child(screen)
		screen.free()
		viewport.free()
	STAGE_LAYOUT.force_fill_width = false
	quit()
