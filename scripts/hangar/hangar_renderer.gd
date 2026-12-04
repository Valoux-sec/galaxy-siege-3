extends Node
## Rendu hors écran de plusieurs configurations du hangar.
##
## Lancer :
##   godot --headless --path . -- --render-hangar=docs/renders/hangar
##
## Les images sont des SubViewports 820 x 480, comme les références de l'étape
## 1. Aucun état utilisateur n'est lu ni écrit.

const HANGAR_SCENE := preload("res://scenes/hangar.tscn")


func _ready() -> void:
	_run()


func _run() -> void:
	var output_dir := App.absolute_path(App.hangar_output)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[HangarRender] dossier impossible : %s" % output_dir)
		get_tree().quit(2)
		return

	var viewport := SubViewport.new()
	viewport.size = App.STAGE_SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var screen := HANGAR_SCENE.instantiate() as Control
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	screen.call("setup", {"renderMode": true})
	await get_tree().process_frame

	var catalog := ModuleCatalog.new()
	# `hangar-craft-button` : quatre ingénieurs, donc `labBtn` visible dans le
	# décor (les autres configurations restent à trois, atelier masqué).
	var lab_state := ShipState.create_demo(catalog)
	lab_state.engineers = 4
	var configs: Array = [
		{"name": "hangar-default", "state": ShipState.create_default(catalog), "selected": ""},
		{"name": "hangar-demo", "state": ShipState.create_demo(catalog), "selected": ""},
		{"name": "hangar-catalogue", "state": ShipState.create_catalog_demo(catalog), "selected": ""},
		{"name": "hangar-craft-button", "state": lab_state, "selected": ""},
	]
	var frozen_failures: Array = []
	for config in configs:
		var state: ShipState = config["state"]
		var selected := _selected_for(str(config["name"]), state)
		screen.call("set_preview_state", state, selected)
		var interactive: Node = screen.get("overlay")
		if str(config["name"]) == "hangar-craft-button":
			# Reproduit le retour visuel du déblocage (message + cadre animé).
			if interactive != null:
				interactive.call("announce_lab_unlock")
		# Les captures doivent être reproductibles : si l'horloge du hangar
		# tournait, chaque rendu donnerait une flamme et un cadre différents.
		if interactive == null or not bool(interactive.get("time_frozen")) \
				or not is_zero_approx(float(interactive.get("flame_clock"))):
			frozen_failures.append(str(config["name"]))
			push_error("[HangarRender] temps du hangar non figé : %s" % config["name"])
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image == null or image.is_empty():
			push_error("[HangarRender] image vide : %s" % config["name"])
			continue
		var path := output_dir.path_join("%s.png" % config["name"])
		var save_error := image.save_png(path)
		if save_error != OK:
			push_error("[HangarRender] écriture impossible : %s" % path)
			continue
		print("[HangarRender] %s -> %s (%dx%d)" % [
			config["name"], path, image.get_width(), image.get_height()])

	var report := {
		"ok": frozen_failures.is_empty(),
		"frozenFailures": frozen_failures,
		"viewport": [App.STAGE_SIZE.x, App.STAGE_SIZE.y],
		"configurations": [],
		"catalog": catalog.report(),
	}
	for config in configs:
		var state: ShipState = config["state"]
		report["configurations"].append({
			"name": config["name"],
			"modules": state.get_ship_modules().size(),
			"stored": state.get_store_modules().size(),
			"valid": state.is_valid(),
			"portSize": state.port_size,
			"totals": state.totals(),
		})
	var report_path := output_dir.path_join("hangar-render-report.json")
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false))
		file.close()
	print("HANGAR_RENDER_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if frozen_failures.is_empty() else 1)


func _selected_for(name: String, state: ShipState) -> String:
	if name == "hangar-demo":
		for module in state.get_ship_modules():
			if module.type_id == 15:
				return module.id
	elif name == "hangar-catalogue":
		for module in state.get_ship_modules():
			if module.type_id == 50:
				return module.id
	else:
		for module in state.get_ship_modules():
			if module.type_id == 0:
				return module.id
	return ""
