extends Node
## Vérifie la sortie de l'écran carte par de vrais événements de clic : taper
## une planète disponible puis le bouton OK doit ouvrir le hangar (et non la
## partie), en transmettant le profil et le `savePath`.
## Lancer : godot --headless --path . -- --verify-map-nav

const TEST_ROOT := "user://map-navigation-test-%d"

var checks := 0
var failures: Array[String] = []
var test_dir := ""
var host: Control
var catalog: ModuleCatalog


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool, detail := "") -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("[MapNavigation] %s %s" % [label, detail])


func _run() -> void:
	test_dir = TEST_ROOT % Time.get_ticks_usec()
	var error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(test_dir))
	_check("répertoire de test créé", error == OK, error_string(error))
	catalog = ModuleCatalog.new()
	_check("catalogue disponible", catalog.loaded)
	if catalog.loaded:
		host = Control.new()
		host.size = Vector2(App.STAGE_SIZE)
		add_child(host)
		Router.set_host(host)
		await _test_map_pan()
		await _test_planet_click()
	await _finish()


func _touch(at: Vector2) -> void:
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = pressed
		touch.position = at
		get_viewport().push_input(touch, true)


func _press(at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = at
	get_viewport().push_input(touch, true)


func _release(at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = false
	touch.position = at
	get_viewport().push_input(touch, true)


func _drag_to(at: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = at
	get_viewport().push_input(drag, true)


func _key(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	get_viewport().push_input(event)


func _wheel(button: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = Vector2(400, 300)
	get_viewport().push_input(event, true)


func _free_point(overlay: MapOverlay) -> Vector2:
	## Point de carte loin des planètes et des boutons, pour démarrer un
	## glissement sans sélectionner ni confirmer quoi que ce soit.
	for y in range(60, 400, 20):
		for x in range(40, 780, 20):
			var point := Vector2(x, y)
			if MapOverlay.OK_RECT.has_point(point) or MapOverlay.INFO_RECT.has_point(point) \
					or MapOverlay.CANCEL_RECT.has_point(point):
				continue
			var free := true
			for value in overlay.model.get("nodes", []):
				var node: Dictionary = value
				var center := Vector2(float(node["x"]), float(node["y"])) + overlay.view_offset
				if point.distance_to(center) < 60.0:
					free = false
					break
			if free:
				return point
	return Vector2(410, 60)


func _settle_wait(overlay: MapOverlay) -> bool:
	## Attend la fin de l'élan et du recalage (borné à deux secondes).
	for _index in range(40):
		await get_tree().create_timer(0.05).timeout
		if overlay.view_offset.is_zero_approx():
			return true
	return false


func _vertical_pair(overlay: MapOverlay) -> Array:
	for value in overlay.model.get("nodes", []):
		var first: Dictionary = value
		if not _clickable(first):
			continue
		for other_value in overlay.model.get("nodes", []):
			var second: Dictionary = other_value
			if int(second["level"]) != int(first["level"]) \
					or int(second["yLevel"]) != int(first["yLevel"]) + 1:
				continue
			if _clickable(second):
				return [first, second]
	return []


func _clickable(node: Dictionary) -> bool:
	## Planète atteignable par un clic : dans la scène et hors des boutons du
	## bas (une étoile de colonne ±4 peut sortir de l'écran).
	var point := Vector2(float(node["x"]), float(node["y"]))
	if point.x < 60.0 or point.x > 760.0 or point.y < 60.0 or point.y > 380.0:
		return false
	for rect in [MapOverlay.OK_RECT, MapOverlay.INFO_RECT, MapOverlay.CANCEL_RECT]:
		if (rect as Rect2).grow(40.0).has_point(point):
			return false
	return true


func _test_map_pan() -> void:
	var path := test_dir.path_join("pan.json")
	var profile := ShipState.create_default(catalog)
	profile.completed_levels["1:0"] = true
	_check("carte ouverte pour le déplacement",
		Router.goto("map", {"state": profile, "savePath": path}))
	var screen := Router.current_screen
	await get_tree().process_frame
	var overlay: MapOverlay = screen.get("overlay") if screen != null else null
	_check("overlay de carte présent (déplacement)", overlay != null)
	if overlay == null:
		return
	_check("grille de fond immobile à l'ouverture", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	await get_tree().process_frame
	_check("grille de fond stable sans glissement", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	var base_view := screen.get("_base_view") as SceneView
	_check("scène de fond de la carte présente", base_view != null)
	var focus := overlay.get_global_transform_with_canvas()
	await get_tree().process_frame
	# Sans focus, les flèches n'atteignent jamais _gui_input : la carte doit
	# être pilotable dès son ouverture, sans clic préalable.
	_check("carte pilotable au clavier dès l'ouverture", overlay.has_focus())
	var start_shift := overlay.shift_x
	_key(KEY_RIGHT)
	await get_tree().process_frame
	_check("flèche droite décale d'une colonne", overlay.shift_x == start_shift + 1,
		"%d -> %d" % [start_shift, overlay.shift_x])
	_check("flèche droite entraîne la grille",
		is_equal_approx(overlay.grid_shift.x, -210.0 / 128.0), str(overlay.grid_shift))
	_key(KEY_LEFT)
	await get_tree().process_frame
	_check("flèche gauche revient en arrière", overlay.shift_x == start_shift,
		str(overlay.shift_x))
	_check("flèche gauche ramène la grille", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Molette : une colonne par cran, comme dans la boutique.
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await get_tree().process_frame
	_check("molette vers le bas avance d'une colonne", overlay.shift_x == start_shift + 1,
		str(overlay.shift_x))
	_check("molette vers le bas entraîne la grille",
		is_equal_approx(overlay.grid_shift.x, -210.0 / 128.0), str(overlay.grid_shift))
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await get_tree().process_frame
	_check("molette vers le haut recule d'une colonne", overlay.shift_x == start_shift,
		str(overlay.shift_x))
	_check("molette vers le haut ramène la grille", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Échap/Annuler : la carte revient à la colonne courante, la grille aussi.
	_key(KEY_RIGHT)
	await get_tree().process_frame
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	_check("Échap recale la carte", overlay.shift_x == start_shift, str(overlay.shift_x))
	_check("Échap recale la grille", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Panneau d'information modal : la molette ne déplace pas la carte dessous.
	overlay.show_info = true
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await get_tree().process_frame
	_check("molette bloquée par le panneau d'information",
		overlay.shift_x == start_shift, str(overlay.shift_x))
	overlay.show_info = false
	# Flèches haut/bas : planète voisine dans la même colonne, sans souris.
	# La colonne courante peut n'avoir qu'une étoile : on cherche une fenêtre
	# qui en contient deux, sinon le test se contenterait d'un saut silencieux.
	var vertical_pair := []
	var vertical_shift := -1
	for candidate in range(0, 6):
		overlay.set_shift(candidate)
		await get_tree().process_frame
		vertical_pair = _vertical_pair(overlay)
		if not vertical_pair.is_empty():
			vertical_shift = candidate
			break
	_check("paire verticale disponible dans la fenêtre", vertical_shift >= 0,
		"colonnes 0 à 5")
	if not vertical_pair.is_empty():
		var first: Dictionary = vertical_pair[0]
		var second: Dictionary = vertical_pair[1]
		var first_point := Vector2(float(first["x"]), float(first["y"])) + overlay.view_offset
		_press(focus * first_point)
		_release(focus * first_point)
		_check("planète choisie pour le clavier",
			overlay.selected_key == str(first["key"]), overlay.selected_key)
		_key(KEY_DOWN)
		await get_tree().process_frame
		_check("flèche bas change de planète dans la colonne",
			overlay.selected_key == str(second["key"]),
			"%s / %s" % [overlay.selected_key, second["key"]])
	overlay.set_shift(start_shift)
	await get_tree().process_frame
	# Après un défilement au-delà de la fenêtre, les flèches repartent d'une
	# planète visible au lieu de rester sans effet.
	overlay.set_shift(start_shift + 12)
	await get_tree().process_frame
	_check("sélection hors fenêtre après défilement",
		overlay.selected_node().is_empty(), overlay.selected_key)
	_key(KEY_DOWN)
	await get_tree().process_frame
	_check("flèche haut/bas repart d'une planète visible",
		not overlay.selected_node().is_empty(), overlay.selected_key)
	overlay.set_shift(start_shift)
	await get_tree().process_frame
	# Glissement : la carte suit le doigt sans seuil ni saut de colonne.
	var origin := _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-30, 0)))
	_check("la carte suit le doigt", is_equal_approx(overlay.view_offset.x, -30.0),
		str(overlay.view_offset))
	_check("aucune colonne sautée à 30 px", overlay.shift_x == start_shift)
	_check("la grille suit le glissement en parallaxe",
		is_equal_approx(overlay.grid_shift.x, -30.0 / 128.0), str(overlay.grid_shift))
	var rendered_shift := Vector2.ZERO
	if base_view != null and base_view.fill_shifts.has("grid"):
		rendered_shift = base_view.fill_shifts["grid"]
	_check("le décalage atteint le rendu de la grille",
		is_equal_approx(rendered_shift.x, fposmod(-30.0 / 128.0, 1.0)),
		str(rendered_shift))
	# Une pause avant de lâcher annule l'élan : on vérifie le recalage seul.
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-30, 0)))
	_check("la carte se recale au repos", await _settle_wait(overlay),
		str(overlay.view_offset))
	_check("la grille revient au repos avec la carte", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	if base_view != null:
		_check("la grille revient au tracé statique des captures",
			not base_view.fill_shifts.has("grid"), str(base_view.fill_shifts))
	# Le glissement vertical suit aussi le doigt, puis revient en place.
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(0, -40)))
	_check("la carte suit le doigt verticalement",
		is_equal_approx(overlay.view_offset.y, -40.0), str(overlay.view_offset))
	_check("la grille suit le glissement vertical en parallaxe",
		is_equal_approx(overlay.grid_shift.y, -40.0 / 128.0), str(overlay.grid_shift))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(0, -40)))
	_check("la carte se recale verticalement", await _settle_wait(overlay),
		str(overlay.view_offset))
	_check("la grille revient au repos verticalement", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Clic sur une planète : la zone sensible suit le décalage de la carte.
	var target := {}
	for value in overlay.model.get("nodes", []):
		var node: Dictionary = value
		if bool(node.get("available", false)) and bool(node.get("isMid", false)):
			target = node
			break
	if not target.is_empty():
		var target_point := Vector2(float(target["x"]), float(target["y"])) + overlay.view_offset
		_press(focus * target_point)
		_release(focus * target_point)
		_check("clic sur une planète avec la carte décalée",
			overlay.selected_key == str(target["key"]), overlay.selected_key)
	# Glissement amorcé sur une planète : la carte doit suivre quand même.
	if not target.is_empty():
		var planet_point := Vector2(float(target["x"]), float(target["y"])) + overlay.view_offset
		_press(focus * planet_point)
		_drag_to(focus * (planet_point + Vector2(-50, 0)))
		_check("glissement amorcé sur une planète",
			is_equal_approx(overlay.view_offset.x, -50.0), str(overlay.view_offset))
		await get_tree().create_timer(0.12).timeout
		_release(focus * (planet_point + Vector2(-50, 0)))
		_check("la carte revient en place après un glissement sur planète",
			await _settle_wait(overlay), str(overlay.view_offset))
	# Appuyer sur une planète ne la sélectionne qu'au relâchement : un
	# glissement amorcé dessus ne change pas la planète décrite.
	var other := {}
	for value in overlay.model.get("nodes", []):
		var node: Dictionary = value
		if str(node["key"]) != overlay.selected_key:
			other = node
			break
	if not other.is_empty():
		var other_point := Vector2(float(other["x"]), float(other["y"])) + overlay.view_offset
		var pressed_key := overlay.selected_key
		_press(focus * other_point)
		_check("un appui ne sélectionne pas encore",
			overlay.selected_key == pressed_key, overlay.selected_key)
		_release(focus * other_point)
		_check("le relâchement sélectionne la planète",
			overlay.selected_key == str(other["key"]), overlay.selected_key)
	# Un seul geste traverse une colonne entière, sans sauter de sélection.
	var kept_key := overlay.selected_key
	var described_before := str(overlay.described_node().get("key", ""))
	origin = _free_point(overlay)
	_press(focus * origin)
	for step in range(1, 9):
		_drag_to(focus * (origin + Vector2(-30.0 * step, 0)))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-240, 0)))
	_check("un geste traverse une colonne", overlay.shift_x == start_shift + 1,
		"%d -> %d" % [start_shift, overlay.shift_x])
	_check("sélection conservée pendant le glissement",
		overlay.selected_key == kept_key, "%s / %s" % [overlay.selected_key, kept_key])
	# Le cadre de description garde la dernière planète décrite même quand sa
	# colonne sort de la fenêtre (MapScene.as ne vide pas descFrame).
	_check("description conservée pendant le défilement",
		str(overlay.described_node().get("key", "")) == described_before,
		"%s / %s" % [overlay.described_node().get("key", ""), described_before])
	_check("colonne recollée après l'élan", await _settle_wait(overlay),
		str(overlay.view_offset))
	_check("la grille avance d'une colonne en parallaxe",
		is_equal_approx(overlay.grid_shift.x, -210.0 / 128.0), str(overlay.grid_shift))
	# Élan : un geste rapide continue sur sa lancée, puis se recale.
	var fling_shift := overlay.shift_x
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-90, 0)))
	var fling_grid := overlay.grid_shift
	_release(focus * (origin + Vector2(-90, 0)))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("l'élan continue de faire défiler la grille dans le sens du geste",
		overlay.grid_shift.x < fling_grid.x - 1.0 / 128.0,
		"%s / %s" % [fling_grid, overlay.grid_shift])
	_check("la carte se recale après un geste rapide", await _settle_wait(overlay),
		str(overlay.view_offset))
	_check("un geste rapide fait défiler la carte", overlay.shift_x != fling_shift,
		"%d -> %d" % [fling_shift, overlay.shift_x])
	# Un toucher puis une souris : la souris reprend la main, sinon clic et
	# molette resteraient morts sur un portable tactile.
	origin = _free_point(overlay)
	_press(focus * origin)
	_release(focus * origin)
	var mouse_press := InputEventMouseButton.new()
	mouse_press.button_index = MOUSE_BUTTON_LEFT
	mouse_press.pressed = true
	mouse_press.position = focus * origin
	get_viewport().push_input(mouse_press, true)
	var mouse_move := InputEventMouseMotion.new()
	mouse_move.position = focus * (origin + Vector2(-40, 0))
	get_viewport().push_input(mouse_move, true)
	_check("la souris reprend la main après un toucher",
		is_equal_approx(overlay.view_offset.x, -40.0), str(overlay.view_offset))
	var mouse_release := InputEventMouseButton.new()
	mouse_release.button_index = MOUSE_BUTTON_LEFT
	mouse_release.pressed = false
	mouse_release.position = focus * (origin + Vector2(-40, 0))
	get_viewport().push_input(mouse_release, true)
	_check("relâchement souris : carte recalée", await _settle_wait(overlay),
		str(overlay.view_offset))
	# Bords de la carte : aucune colonne fantôme avant 0 ni après 127.
	overlay.set_shift(start_shift)
	overlay.set_grid_shift(Vector2.ZERO)
	await get_tree().process_frame
	_check("retour à la colonne de départ", overlay.shift_x == start_shift, str(overlay.shift_x))
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(60, 0)))
	_check("pas de colonne avant le niveau 0",
		overlay.shift_x == start_shift and is_zero_approx(overlay.view_offset.x),
		"%d / %s" % [overlay.shift_x, overlay.view_offset])
	_check("la grille ne défile pas avant le niveau 0", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(60, 0)))
	await get_tree().create_timer(0.25).timeout
	overlay.set_shift(ProgressRules.FINAL_LEVEL)
	overlay.set_grid_shift(Vector2.ZERO)
	await get_tree().process_frame
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-60, 0)))
	_check("pas de colonne après le niveau 127",
		overlay.shift_x == ProgressRules.FINAL_LEVEL and is_zero_approx(overlay.view_offset.x),
		"%d / %s" % [overlay.shift_x, overlay.view_offset])
	_check("la grille ne défile pas après le niveau 127", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-60, 0)))
	await get_tree().create_timer(0.25).timeout
	overlay.set_shift(start_shift)
	await get_tree().process_frame


func _test_planet_click() -> void:
	var path := test_dir.path_join("map.json")
	var profile := ShipState.create_default(catalog)
	# Niveau 1 terminé : la planète suivante est sélectionnable (LevelSelector).
	profile.completed_levels["1:0"] = true
	_check("carte ouverte", Router.goto("map", {"state": profile, "savePath": path}))
	var screen := Router.current_screen
	_check("écran carte instancié", screen != null)
	if screen == null:
		return
	await get_tree().process_frame
	var overlay: MapOverlay = screen.get("overlay")
	_check("overlay de carte présent", overlay != null)
	if overlay == null:
		return
	var target := {}
	for value in overlay.model.get("nodes", []):
		var node: Dictionary = value
		if bool(node.get("available", false)):
			target = node
			break
	_check("planète disponible sur la carte", not target.is_empty())
	if target.is_empty():
		return
	var focus := overlay.get_global_transform_with_canvas()
	_touch(focus * Vector2(float(target["x"]), float(target["y"])))
	await get_tree().process_frame
	_check("planète sélectionnée par le clic",
		overlay.selected_key == str(target["key"]),
		"%s / %s" % [overlay.selected_key, target["key"]])
	_check("bouton OK visible après sélection",
		bool(overlay.button_visibility()["ok"]))
	_check("la carte n'a pas encore quitté son écran", Router.current_route == "map",
		Router.current_route)
	_touch(focus * MapOverlay.OK_RECT.get_center())
	await get_tree().process_frame
	_check("le clic OK ouvre le hangar, pas la partie",
		Router.current_route == "hangar", Router.current_route)
	var hangar := Router.current_screen
	_check("profil transmis au hangar",
		hangar != null and hangar.get("state") == profile)
	_check("savePath transmis au hangar",
		hangar != null and str(hangar.get("_save_path")) == path,
		str(hangar.get("_save_path")) if hangar != null else "sans écran")
	_check("niveau courant mémorisé",
		profile.current_level == Vector2i(int(target["level"]), int(target["yLevel"])),
		str(profile.current_level))


func _finish() -> void:
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.absolute_path("docs/renders/progress/map-navigation-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("MAP_NAVIGATION_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
