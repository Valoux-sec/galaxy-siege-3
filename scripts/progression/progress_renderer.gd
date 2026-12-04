extends Node
## Captures de contrôle de l'étape 6 : carte (début, parallaxe, progression,
## fin) et boutique. Lancer sans --headless pour que
## RenderingServer.frame_post_draw produise les PNG :
##   godot --path . -- --render-progress=docs/renders/progress

const MAP_SCENE := preload("res://scenes/map.tscn")
const SHOP_SCENE := preload("res://scenes/shop.tscn")

var output_dir := "docs/renders/progress"
var _viewport: SubViewport
var _captures: Array = []
var _failures := 0


func _ready() -> void:
	_run()


func _run() -> void:
	output_dir = App.absolute_path(App.progress_output)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[ProgressRender] dossier impossible : %s (%s)" %
			[output_dir, error_string(mkdir_error)])
		get_tree().quit(2)
		return
	var catalog := ModuleCatalog.new()
	if not catalog.loaded:
		push_error("[ProgressRender] catalogue indisponible : %s" % catalog.error)
		get_tree().quit(2)
		return
	_viewport = SubViewport.new()
	_viewport.size = App.STAGE_SIZE
	_viewport.transparent_bg = false
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	var start := ShipState.create_default(catalog)
	await _capture_map("map-start", start)
	# Décalage fixe : couvre le tracé non nul sans dépendre du temps ni d'un
	# glissement réel.
	await _capture_map("map-parallax", start, Vector2(0.37, 0.62))
	if not _images_differ("map-start", "map-parallax"):
		push_error("[ProgressRender] map-parallax est identique à map-start")
		_failures += 1

	var early := ShipState.create_default(catalog)
	_complete_until(early, 29)
	early.current_level = _mid_position(early, 29)
	await _capture_map("map-level30", early)

	var late := ShipState.create_default(catalog)
	late.crystals = 245
	late.crystals_r = 12
	late.crystals_g = 9
	late.crystals_b = 6
	_complete_until(late, 99)
	late.current_level = _mid_position(late, 99)
	await _capture_map("map-level100", late)

	var end := ShipState.create_default(catalog)
	_complete_until(end, 127)
	end.current_level = _mid_position(end, 127)
	await _capture_map("map-final", end)

	var shop_state := ShipState.create_default(catalog)
	shop_state.crystals = 90
	ProgressRules.unlock_module(shop_state, 10, 2)
	ProgressRules.unlock_module(shop_state, 5, 2)
	await _capture_shop("shop", shop_state)

	var report := {
		"ok": _failures == 0,
		"version": App.VERSION,
		"viewport": [App.STAGE_SIZE.x, App.STAGE_SIZE.y],
		"captures": _captures,
		"failures": _failures,
	}
	var path := output_dir.path_join("progress-render-report.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("PROGRESS_RENDER_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if _failures == 0 else 1)


func _complete_until(state: ShipState, last_level: int) -> void:
	for level_x in range(last_level + 1):
		var node := _mid_node(state, level_x)
		var level_y := int(node.get("yLevel", 0))
		state.complete_level(level_x, level_y)
		if level_x == last_level:
			state.completed_level = Vector2i(level_x, level_y)
	state.max_completed_level = last_level


func _mid_node(state: ShipState, level_x: int) -> Dictionary:
	var map := MapModel.build(state, level_x)
	for node in map.get("nodes", []):
		if int(node["level"]) == level_x and bool(node["isMid"]):
			return node
	return {}


func _mid_position(state: ShipState, level_x: int) -> Vector2i:
	var node := _mid_node(state, level_x)
	return Vector2i(level_x, int(node.get("yLevel", 0)))


func _capture_map(name: String, state: ShipState,
		grid_shift: Vector2 = Vector2.ZERO) -> void:
	var screen := MAP_SCENE.instantiate() as Control
	_viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	screen.call("setup", {"renderMode": true})
	screen.call("set_preview_state", state)
	screen.call("set_preview_shift", state.current_level.x)
	screen.call("set_preview_grid_shift", grid_shift)
	await _save(name)
	_viewport.remove_child(screen)
	screen.queue_free()


func _capture_shop(name: String, state: ShipState) -> void:
	var screen := SHOP_SCENE.instantiate() as Control
	_viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	screen.call("setup", {"renderMode": true})
	screen.call("set_preview_state", state)
	await _save(name)
	_viewport.remove_child(screen)
	screen.queue_free()


func _images_differ(first: String, second: String) -> bool:
	## Une grille non décalée rendrait les deux captures identiques : c'est le
	## seul oracle automatique du tracé non nul.
	var first_image := Image.new()
	var second_image := Image.new()
	if first_image.load(output_dir.path_join("%s.png" % first)) != OK:
		return false
	if second_image.load(output_dir.path_join("%s.png" % second)) != OK:
		return false
	if first_image.get_size() != second_image.get_size():
		return false
	return first_image.get_data() != second_image.get_data()


func _save(name: String) -> void:
	for _index in range(3):
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("[ProgressRender] image vide : %s" % name)
		_failures += 1
		return
	var path := output_dir.path_join("%s.png" % name)
	var save_error := image.save_png(path)
	if save_error != OK:
		push_error("[ProgressRender] écriture impossible : %s" % path)
		_failures += 1
		return
	var report_path := path.replace("\\", "/")
	var project_root := ProjectSettings.globalize_path("res://").replace("\\", "/")
	if report_path.begins_with(project_root):
		report_path = report_path.trim_prefix(project_root)
	_captures.append({
		"name": name,
		"path": report_path,
		"width": image.get_width(),
		"height": image.get_height(),
	})
	print("[ProgressRender] %s -> %s" % [name, path])
