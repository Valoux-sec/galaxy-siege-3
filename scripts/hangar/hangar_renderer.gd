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
	var default_state := ShipState.create_default(catalog)
	# Fiche vide + statut temporaire : vérifie la ligne d'information quand
	# aucune sélection n'existe (vente confirmée, conteneur, atelier).
	var notice_state := ShipState.create_default(catalog)
	notice_state.engineers = 4
	notice_state.containers.append(10)
	notice_state.containers.append(-30)
	var configs: Array = [
		{"name": "hangar-default", "state": default_state, "selected": ""},
		# Même état que `hangar-default`, flamme figée à mi-pulsation : prouve que
		# le mode rendu peut viser une autre pose sans laisser filer le temps.
		{"name": "hangar-flame-pulse", "state": default_state, "selected": "",
			"flameFrames": 29.0},
		{"name": "hangar-demo", "state": ShipState.create_demo(catalog), "selected": ""},
		{"name": "hangar-catalogue", "state": ShipState.create_catalog_demo(catalog), "selected": ""},
		{"name": "hangar-craft-button", "state": lab_state, "selected": ""},
		{"name": "hangar-no-selection", "state": notice_state, "selected": ""},
	]
	var frozen_failures: Array = []
	for config in configs:
		var state: ShipState = config["state"]
		var selected := _selected_for(str(config["name"]), state)
		if str(config["name"]) == "hangar-no-selection":
			selected = ""
		screen.call("set_preview_state", state, selected)
		var interactive: Node = screen.get("overlay")
		if str(config["name"]) == "hangar-no-selection" and interactive != null:
			interactive.call("announce_lab_unlock")
		if str(config["name"]) == "hangar-craft-button":
			# Reproduit le retour visuel du déblocage (message + cadre animé).
			if interactive != null:
				interactive.call("announce_lab_unlock")
		if config.has("flameFrames") and interactive != null:
			interactive.call("freeze_flame", float(config["flameFrames"]))
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		# Les captures doivent être reproductibles : si l'horloge du hangar
		# tournait, chaque rendu donnerait une flamme et un cadre différents.
		# Contrôle après les attentes, juste avant la capture, pour qu'aucun
		# `_process` tardif ne sépare la vérification de l'image enregistrée.
		var expected_frame := float(config.get("flameFrames", 0.0))
		if interactive == null or not bool(interactive.call("is_frozen_at", expected_frame)):
			frozen_failures.append(str(config["name"]))
			push_error("[HangarRender] temps du hangar non figé : %s" % config["name"])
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

	var flame_pulse := _flame_pulse_difference(output_dir)
	if int(flame_pulse.get("changedPixels", 0)) <= 0:
		push_error("[HangarRender] capture de pulsation identique à la pose de repos")
	var fuel_tank := _fuel_tank_art_check(output_dir,
		screen.get("overlay") as Node, default_state)
	if not bool(fuel_tank.get("ok", false)):
		push_error("[HangarRender] le réservoir ne dessine pas l'art du tank : %s" % JSON.stringify(fuel_tank))
	var report := {
		"ok": frozen_failures.is_empty() and int(flame_pulse.get("changedPixels", 0)) > 0 \
			and bool(fuel_tank.get("ok", false)),
		"frozenFailures": frozen_failures,
		"flamePulse": flame_pulse,
		"fuelTank": fuel_tank,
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
	get_tree().quit(0 if bool(report["ok"]) else 1)


func _fuel_tank_art_check(output_dir: String, overlay: Node,
		state: ShipState) -> Dictionary:
	## Vérifie dans l'image rendue que le réservoir du vaisseau dessine bien
	## l'art du tank, pas seulement le remplissage. Deux preuves : au centre,
	## le verre semi-transparent de l'art éclaircit le marron ; sur le chapeau,
	## la lampe rouge de l'art apparaît. Sans la couche d'art, le centre reste
	## le marron pur et aucune lampe rouge n'existe.
	var image := _load_image(output_dir.path_join("hangar-default.png"))
	var fuel_module: ShipModule = null
	for value in state.get_ship_modules():
		var module := value as ShipModule
		if module != null and int(module.type_id) == 5:
			fuel_module = module
			break
	if image == null or fuel_module == null or overlay == null:
		return {"ok": false, "reason": "image, réservoir ou overlay absent"}
	var fuel: Dictionary = HangarAssets.fuel_tank_art(fuel_module.level)
	var art: Texture2D = fuel.get("art", null)
	if art == null:
		return {"ok": false, "reason": "art du tank absent"}
	var art_image := art.get_image()
	if art_image == null or art_image.is_empty():
		return {"ok": false, "reason": "art sans image"}
	var center: Vector2 = overlay.call("cell_center", fuel_module.cell)
	var scale: Vector2 = fuel.get("scale", Vector2.ONE)
	var art_size := art.get_size()
	var drawn := art_size * scale
	var top_left := center - drawn / 2.0
	var fill_color: Color = HangarAssets.FUEL_TANK_LIQUID_COLOR
	var center_pixel := _sample_art_pixel(image, top_left, drawn, art_size,
		art_size * 0.5)
	# Le verre de l'art (alpha ~0.27) éclaircit le marron opaque du remplissage.
	var glass_ok := center_pixel.r > fill_color.r + 0.04 \
		and center_pixel.g > fill_color.g + 0.04 \
		and center_pixel.b > fill_color.b + 0.04
	var red_pixel := _reddest_art_pixel(art_image)
	var red_ok := false
	if red_pixel.x >= 0:
		var point := _art_screen_point(top_left, drawn, art_size,
			Vector2(red_pixel))
		red_ok = _red_near(image, point, 3)
	return {
		"ok": glass_ok and red_ok,
		"glassOk": glass_ok,
		"redOk": red_ok,
		"center": center_pixel.to_html(false),
		"fill": fill_color.to_html(false),
		"redPixel": [red_pixel.x, red_pixel.y],
		"centerOnScreen": [center.x, center.y],
		"artDrawn": [drawn.x, drawn.y],
	}


func _sample_art_pixel(image: Image, top_left: Vector2, drawn: Vector2,
		art_size: Vector2, art_pixel: Vector2) -> Color:
	var point := _art_screen_point(top_left, drawn, art_size, art_pixel)
	var x := clampi(int(round(point.x)), 0, image.get_width() - 1)
	var y := clampi(int(round(point.y)), 0, image.get_height() - 1)
	return image.get_pixel(x, y)


func _art_screen_point(top_left: Vector2, drawn: Vector2, art_size: Vector2,
		art_pixel: Vector2) -> Vector2:
	## Position écran d'un pixel de l'art : même rect que la couche dessinée.
	var uv := (art_pixel + Vector2(0.5, 0.5)) / art_size
	return top_left + uv * drawn


func _reddest_art_pixel(image: Image) -> Vector2i:
	## Pixel le plus rouge du chapeau : la lampe du tank. Le remplissage n'a
	## aucun rouge, donc ce pixel prouve l'art.
	var best := Vector2i(-1, -1)
	var best_score := 0.0
	for y in range(0, int(float(image.get_height()) * 0.4)):
		for x in range(image.get_width()):
			var color := image.get_pixel(x, y)
			if color.a < 0.9:
				continue
			var score := color.r - maxf(color.g, color.b)
			if score > best_score:
				best_score = score
				best = Vector2i(x, y)
	return best


func _red_near(image: Image, point: Vector2, radius: int) -> bool:
	## La lampe est petite à 50 x 48 : on tolère quelques pixels d'écart.
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var x := clampi(int(round(point.x)) + dx, 0,
				image.get_width() - 1)
			var y := clampi(int(round(point.y)) + dy, 0,
				image.get_height() - 1)
			var color := image.get_pixel(x, y)
			if color.r > 0.7 and color.r > color.g + 0.25 \
					and color.r > color.b + 0.25:
				return true
	return false


func _flame_pulse_difference(output_dir: String) -> Dictionary:
	## `hangar-flame-pulse` reprend l'état de `hangar-default` : seuls les pixels
	## de la flamme doivent changer. Le compte et la boîte englobante prouvent
	## que la pose de pulsation est réellement rendue, et non recopiée du repos.
	var rest := _load_image(output_dir.path_join("hangar-default.png"))
	var pulse := _load_image(output_dir.path_join("hangar-flame-pulse.png"))
	if rest == null or pulse == null or rest.get_size() != pulse.get_size():
		return {"changedPixels": -1, "totalPixels": 0, "bounds": []}
	var rest_data := rest.get_data()
	var pulse_data := pulse.get_data()
	if rest.get_format() != pulse.get_format():
		return {"changedPixels": -1, "totalPixels": 0, "bounds": []}
	var width := rest.get_width()
	var height := rest.get_height()
	var changed := 0
	var min_x := width
	var min_y := height
	var max_x := -1
	var max_y := -1
	for index in range(0, rest_data.size(), 4):
		if rest_data[index] == pulse_data[index] \
				and rest_data[index + 1] == pulse_data[index + 1] \
				and rest_data[index + 2] == pulse_data[index + 2] \
				and rest_data[index + 3] == pulse_data[index + 3]:
			continue
		changed += 1
		var pixel := index / 4
		var x := pixel % width
		var y := pixel / width
		min_x = mini(min_x, x)
		min_y = mini(min_y, y)
		max_x = maxi(max_x, x)
		max_y = maxi(max_y, y)
	var bounds: Array = []
	if changed > 0:
		bounds = [min_x, min_y, max_x - min_x + 1, max_y - min_y + 1]
	return {"changedPixels": changed, "totalPixels": width * height, "bounds": bounds}


func _load_image(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		return null
	return image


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
