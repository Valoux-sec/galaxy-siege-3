extends Node
## Vérifie la sortie de l'écran carte par de vrais événements de clic : taper
## une planète disponible puis le bouton OK doit ouvrir le hangar (et non la
## partie), en transmettant le profil et le `savePath`.
## Lancer : godot --headless --path . -- --verify-map-nav

const TEST_ROOT := "user://map-navigation-test-%d"
const MAP_SKIN := preload("res://scripts/progression/map_skin.gd")


class ButtonDrawProbe extends RefCounted:
	var centers: Array = []

	func draw_set_transform(position: Vector2, _rotation: float = 0.0,
			_scale: Vector2 = Vector2.ONE) -> void:
		if not position.is_zero_approx():
			centers.append(position)

	func draw_texture_rect(_texture: Texture2D, _rect: Rect2, _tile: bool,
			_modulate: Color = Color.WHITE) -> void:
		pass

	func draw_rect(_rect: Rect2, _color: Color, _filled: bool = true,
			_width: float = -1.0, _antialiased: bool = false) -> void:
		pass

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
		await _test_map_reopen()
		await _test_map_edges()
		await _test_cancel_button()
		await _test_info_button()
		_test_map_background()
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
			if MapOverlay.ok_rect().has_point(point) or MapOverlay.info_rect().has_point(point) \
					or MapOverlay.cancel_rect().has_point(point):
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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _vertical_pair(overlay: MapOverlay) -> Array:
	for value in overlay.model.get("nodes", []):
		var first: Dictionary = value
		if not _clickable(first, overlay.view_offset):
			continue
		for other_value in overlay.model.get("nodes", []):
			var second: Dictionary = other_value
			if int(second["level"]) != int(first["level"]) \
					or int(second["yLevel"]) != int(first["yLevel"]) + 1:
				continue
			if _clickable(second, overlay.view_offset):
				return [first, second]
	return []


func _clickable(node: Dictionary, offset: Vector2 = Vector2.ZERO) -> bool:
	## Planète atteignable par un clic : dans la scène et hors des boutons du
	## bas (une étoile de colonne ±4 peut sortir de l'écran).
	var point := Vector2(float(node["x"]), float(node["y"])) + offset
	if point.x < 60.0 or point.x > 760.0 or point.y < 60.0 or point.y > 380.0:
		return false
	for rect in [MapOverlay.ok_rect(), MapOverlay.info_rect(), MapOverlay.cancel_rect()]:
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
	var home := overlay.view_offset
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
	var start_x := overlay.view_offset.x
	var start_column := _column_of(overlay)
	_key(KEY_RIGHT)
	await get_tree().process_frame
	_check("flèche droite avance de 60 px",
		is_equal_approx(overlay.view_offset.x, start_x + MapOverlay.KEY_SCROLL_SPEED),
		str(overlay.view_offset.x))
	_check("flèche droite entraîne la grille",
		is_equal_approx(overlay.grid_shift.x,
			MapOverlay.KEY_SCROLL_SPEED / MapOverlay.GRID_PARALLAX_DIVISOR),
		str(overlay.grid_shift))
	_key(KEY_LEFT)
	await get_tree().process_frame
	_check("flèche gauche revient en arrière",
		is_equal_approx(overlay.view_offset.x, start_x), str(overlay.view_offset.x))
	_check("flèche gauche ramène la grille", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Molette : défilement continu de 120 px par cran.
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await get_tree().process_frame
	_check("molette vers le bas avance de 120 px",
		is_equal_approx(overlay.view_offset.x, start_x + MapOverlay.WHEEL_SCROLL_SPEED),
		str(overlay.view_offset.x))
	_check("molette vers le bas entraîne la grille",
		is_equal_approx(overlay.grid_shift.x,
			MapOverlay.WHEEL_SCROLL_SPEED / MapOverlay.GRID_PARALLAX_DIVISOR),
		str(overlay.grid_shift))
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await get_tree().process_frame
	_check("molette vers le haut recule d'un cran",
		is_equal_approx(overlay.view_offset.x, start_x), str(overlay.view_offset.x))
	_check("molette vers le haut ramène la grille", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Échap/Annuler : la carte revient à la colonne courante, la grille aussi.
	_key(KEY_RIGHT)
	await get_tree().process_frame
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	_check("Échap recale la carte",
		overlay.view_offset.distance_to(home) <= 0.5, str(overlay.view_offset))
	_check("Échap recale la grille", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	# Flèches haut/bas : planète voisine dans la même colonne, sans souris.
	# La colonne courante peut n'avoir qu'une étoile : on cherche une fenêtre
	# qui en contient deux, sinon le test se contenterait d'un saut silencieux.
	var vertical_pair := []
	for candidate in range(0, 6):
		_set_column(overlay, candidate)
		await get_tree().process_frame
		vertical_pair = _vertical_pair(overlay)
		if not vertical_pair.is_empty():
			break
	_check("paire verticale disponible dans la fenêtre", not vertical_pair.is_empty(),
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
	_set_column(overlay, start_column)
	await get_tree().process_frame
	# Après un défilement au-delà de la fenêtre, les flèches repartent d'une
	# planète visible au lieu de rester sans effet.
	_set_column(overlay, start_column + 12)
	await get_tree().process_frame
	_key(KEY_DOWN)
	await get_tree().process_frame
	_check("flèche haut/bas repart d'une planète visible",
		not overlay.selected_node().is_empty(), overlay.selected_key)
	_set_column(overlay, start_column)
	await get_tree().process_frame
	# Glissement : la carte suit le doigt sans seuil ni saut de colonne.
	var drag_start := overlay.view_offset
	var origin := _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-30, 0)))
	_check("la carte suit le doigt",
		is_equal_approx(overlay.view_offset.x, drag_start.x - 30.0),
		str(overlay.view_offset))
	_check("la grille suit le glissement en parallaxe",
		is_equal_approx(overlay.grid_shift.x, -30.0 / 128.0), str(overlay.grid_shift))
	var rendered_shift := Vector2.ZERO
	if base_view != null and base_view.fill_shifts.has("grid"):
		rendered_shift = base_view.fill_shifts["grid"]
	_check("le décalage atteint le rendu de la grille",
		is_equal_approx(rendered_shift.x, fposmod(-30.0 / 128.0, 1.0)),
		str(rendered_shift))
	# Une pause avant de lâcher annule l'élan : la carte doit rester là où le
	# joueur l'a laissée, sans revenir au centre de la colonne.
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-30, 0)))
	await _wait(0.3)
	_check("la carte reste où le joueur la laisse",
		is_equal_approx(overlay.view_offset.x, drag_start.x - 30.0), str(overlay.view_offset))
	_check("la grille reste solidaire du déplacement",
		is_equal_approx(overlay.grid_shift.x, -30.0 / 128.0), str(overlay.grid_shift))
	if base_view != null:
		_check("la grille reste décalée dans le rendu",
			base_view.fill_shifts.has("grid"), str(base_view.fill_shifts))
	# Le glissement vertical suit aussi le doigt et reste en place.
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(0, -40)))
	_check("la carte suit le doigt verticalement",
		is_equal_approx(overlay.view_offset.y, home.y - 40.0), str(overlay.view_offset))
	_check("la grille suit le glissement vertical en parallaxe",
		is_equal_approx(overlay.grid_shift.y, -40.0 / 128.0), str(overlay.grid_shift))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(0, -40)))
	await _wait(0.3)
	_check("la carte reste décalée verticalement",
		is_equal_approx(overlay.view_offset.y, home.y - 40.0), str(overlay.view_offset))
	_check("la grille reste décalée verticalement",
		is_equal_approx(overlay.grid_shift.y, -40.0 / 128.0), str(overlay.grid_shift))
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
		var planet_before := overlay.view_offset
		_press(focus * planet_point)
		_drag_to(focus * (planet_point + Vector2(-50, 0)))
		_check("glissement amorcé sur une planète",
			is_equal_approx(overlay.view_offset.x, planet_before.x - 50.0),
			str(overlay.view_offset))
		await get_tree().create_timer(0.12).timeout
		_release(focus * (planet_point + Vector2(-50, 0)))
		await _wait(0.3)
		_check("la carte reste déplacée après un glissement sur planète",
			is_equal_approx(overlay.view_offset.x, planet_before.x - 50.0),
			str(overlay.view_offset))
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
	var gesture_grid_before := overlay.grid_shift
	var gesture_start_x := overlay.view_offset.x
	origin = _free_point(overlay)
	_press(focus * origin)
	for step in range(1, 9):
		_drag_to(focus * (origin + Vector2(-30.0 * step, 0)))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-240, 0)))
	_check("un geste déplace librement la carte",
		is_equal_approx(overlay.view_offset.x, gesture_start_x - 240.0),
		str(overlay.view_offset.x))
	_check("sélection conservée pendant le glissement",
		overlay.selected_key == kept_key, "%s / %s" % [overlay.selected_key, kept_key])
	# Le cadre de description garde la dernière planète décrite même quand sa
	# colonne sort de la fenêtre (MapScene.as ne vide pas descFrame).
	_check("description conservée pendant le défilement",
		str(overlay.described_node().get("key", "")) == described_before,
		"%s / %s" % [overlay.described_node().get("key", ""), described_before])
	await _wait(0.3)
	_check("la carte ne revient pas à la position d'arrivée après un grand geste",
		not is_equal_approx(overlay.view_offset.x, home.x), str(overlay.view_offset))
	_check("la grille suit tout le grand geste en parallaxe",
		is_equal_approx(overlay.grid_shift.x, gesture_grid_before.x - 240.0 / 128.0),
		str(overlay.grid_shift))
	# Élan : un geste rapide continue sur sa lancée, sans revenir au centre.
	var fling_offset := overlay.view_offset.x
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
	_check("un geste rapide fait défiler la carte",
		not is_equal_approx(overlay.view_offset.x, fling_offset),
		"%s -> %s" % [str(fling_offset), str(overlay.view_offset.x)])
	await _wait(0.6)
	_check("la carte ne se recentre pas après un geste rapide",
		not overlay.view_offset.is_zero_approx(), str(overlay.view_offset))
	# Échap recentre explicitement la vue sur la planète courante.
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	_check("Échap recentre la carte sur la planète courante",
		overlay.view_offset.distance_to(home) <= 0.5,
		str(overlay.view_offset))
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
		is_equal_approx(overlay.view_offset.x, home.x - 40.0), str(overlay.view_offset))
	await get_tree().create_timer(0.12).timeout
	var mouse_release := InputEventMouseButton.new()
	mouse_release.button_index = MOUSE_BUTTON_LEFT
	mouse_release.pressed = false
	mouse_release.position = focus * (origin + Vector2(-40, 0))
	get_viewport().push_input(mouse_release, true)
	await _wait(0.3)
	_check("relâchement souris : la carte reste déplacée",
		is_equal_approx(overlay.view_offset.x, home.x - 40.0), str(overlay.view_offset))
	# Bords de la carte : le défilement s'arrête aux limites continues.
	overlay.view_offset.x = MapOverlay.SCREEN_CENTER_X
	overlay._clamp_view()
	overlay.set_grid_shift(Vector2.ZERO)
	await get_tree().process_frame
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(60, 0)))
	_check("pas de défilement au bord gauche",
		is_equal_approx(overlay.view_offset.x, MapOverlay.SCREEN_CENTER_X),
		str(overlay.view_offset))
	_check("la grille ne défile pas au bord gauche", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(60, 0)))
	await get_tree().create_timer(0.25).timeout
	overlay.view_offset.x = -MapOverlay.MAP_WIDTH
	overlay._clamp_view()
	overlay.set_grid_shift(Vector2.ZERO)
	await get_tree().process_frame
	origin = _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-60, 0)))
	_check("pas de défilement au bord droit",
		is_equal_approx(overlay.view_offset.x, -MapOverlay.MAP_WIDTH),
		str(overlay.view_offset))
	_check("la grille ne défile pas au bord droit", overlay.grid_shift.is_zero_approx(),
		str(overlay.grid_shift))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-60, 0)))
	await get_tree().create_timer(0.25).timeout
	_set_column(overlay, start_column)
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
	var target_point := Vector2(float(target["x"]), float(target["y"])) + overlay.view_offset
	_touch(focus * target_point)
	await get_tree().process_frame
	_check("planète sélectionnée par le clic",
		overlay.selected_key == str(target["key"]),
		"%s / %s" % [overlay.selected_key, target["key"]])
	_check("bouton OK visible après sélection",
		bool(overlay.button_visibility()["ok"]))
	_check("la carte n'a pas encore quitté son écran", Router.current_route == "map",
		Router.current_route)
	_touch(focus * MapOverlay.ok_rect().get_center())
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


func _test_map_reopen() -> void:
	var path := test_dir.path_join("reopen.json")
	var profile := ShipState.create_default(catalog)
	profile.completed_levels["0:0"] = true
	profile.current_level = Vector2i(1, 1)
	_check("carte rouverte pour le retour",
		Router.goto("map", {"state": profile, "savePath": path}))
	await get_tree().process_frame
	var screen := Router.current_screen
	var overlay: MapOverlay = screen.get("overlay") if screen != null else null
	_check("overlay présent à la réouverture", overlay != null)
	if overlay == null:
		return
	var current := overlay._node_at_level(1, 1)
	_check("planète d'arrivée présente", not current.is_empty())
	var home := overlay.view_offset
	var current_point := Vector2(float(current.get("x", 0.0)), float(current.get("y", 0.0))) + home
	_check("planète d'arrivée cadrée au centre",
		is_equal_approx(current_point.x, MapModel.CENTER.x)
		and current_point.distance_to(MapModel.CENTER) <= 1.0,
		str(current_point))
	_check("planète d'arrivée sélectionnée",
		overlay.selected_key == MapModel.node_key(1, 1), overlay.selected_key)
	_check("ouverture sur la colonne d'arrivée", _column_of(overlay) == 1,
		str(_column_of(overlay)))
	var focus := overlay.get_global_transform_with_canvas()
	var origin := _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-70, 0)))
	_check("déplacement libre dans la carte",
		is_equal_approx(overlay.view_offset.x, home.x - 70.0), str(overlay.view_offset))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-70, 0)))
	await _wait(0.3)
	_check("le déplacement reste visible dans la session",
		overlay.view_offset.x < home.x, str(overlay.view_offset))
	# Quitter puis revenir : la nouvelle ouverture repart de la planète où le
	# joueur est arrivé, pas de la dernière position consultée.
	_check("sortie de la carte",
		Router.goto("hangar", {"state": profile, "savePath": path}))
	await get_tree().process_frame
	_check("retour vers la carte",
		Router.goto("map", {"state": profile, "savePath": path}))
	await get_tree().process_frame
	var reopened_screen := Router.current_screen
	var reopened: MapOverlay = reopened_screen.get("overlay") \
		if reopened_screen != null else null
	_check("overlay présent après le retour", reopened != null)
	if reopened != null:
		var reopened_home := reopened._home_offset
		var reopened_current := reopened._node_at_level(1, 1)
		var reopened_point := Vector2(float(reopened_current.get("x", 0.0)),
			float(reopened_current.get("y", 0.0))) + reopened_home
		_check("retour sur la planète d'arrivée",
			_column_of(reopened) == 1
			and reopened_home.distance_to(home) <= 0.01,
			"%s / %s" % [str(_column_of(reopened)), str(reopened.view_offset)])
		_check("planète d'arrivée recadrée après le retour",
			is_equal_approx(reopened_point.x, MapModel.CENTER.x)
			and reopened_point.distance_to(MapModel.CENTER) <= 1.0,
			str(reopened_point))
		_check("sélection remise sur la planète d'arrivée",
			reopened.selected_key == MapModel.node_key(1, 1), reopened.selected_key)
		_check("déplacement précédent non conservé",
			reopened.grid_shift.is_zero_approx(), str(reopened.grid_shift))


func _test_map_edges() -> void:
	var first_profile := ShipState.create_default(catalog)
	first_profile.current_level = Vector2i(0, 0)
	first_profile.completed_levels["0:0"] = true
	_check("carte ouverte au bord 0",
		Router.goto("map", {"state": first_profile, "savePath": test_dir.path_join("edge-0.json")}))
	await get_tree().process_frame
	var first_screen := Router.current_screen
	var first_overlay: MapOverlay = first_screen.get("overlay") \
		if first_screen != null else null
	_check("overlay au bord 0", first_overlay != null)
	if first_overlay != null:
		_check_edge_planet("bord 0", first_overlay, 0, 0)
	var final_profile := ShipState.create_default(catalog)
	var final_model := MapModel.build(final_profile)
	var final_row := -999
	for value in final_model.get("nodes", []):
		var node: Dictionary = value
		if int(node["level"]) == ProgressRules.FINAL_LEVEL and bool(node["isMid"]):
			final_row = int(node["yLevel"])
			break
	_check("planète finale présente", final_row != -999, str(final_row))
	if final_row == -999:
		return
	final_profile.current_level = Vector2i(ProgressRules.FINAL_LEVEL, final_row)
	final_profile.completed_levels["%d:%d" % [ProgressRules.FINAL_LEVEL, final_row]] = true
	_check("carte ouverte au bord 127",
		Router.goto("map", {"state": final_profile,
			"savePath": test_dir.path_join("edge-127.json")}))
	await get_tree().process_frame
	var final_screen := Router.current_screen
	var final_overlay: MapOverlay = final_screen.get("overlay") \
		if final_screen != null else null
	_check("overlay au bord 127", final_overlay != null)
	if final_overlay != null:
		_check_edge_planet("bord 127", final_overlay, ProgressRules.FINAL_LEVEL, final_row)


func _check_edge_planet(label: String, overlay: MapOverlay, level_x: int, level_y: int) -> void:
	var node := overlay._node_at_level(level_x, level_y)
	_check("%s : planète présente" % label, not node.is_empty())
	if node.is_empty():
		return
	_check("%s : planète d'arrivée marquée courante" % label,
		bool(node.get("current", false)), str(node.get("current", false)))
	_check("%s : une planète reste sélectionnée" % label,
		not overlay.selected_node().is_empty(), overlay.selected_key)
	var point := Vector2(float(node["x"]), float(node["y"])) + overlay.view_offset
	_check("%s : planète visible" % label,
		point.x >= 0.0 and point.x <= App.STAGE_SIZE.x
		and point.y >= 0.0 and point.y <= App.STAGE_SIZE.y, str(point))
	_check("%s : planète proche du centre" % label,
		absf(point.x - MapModel.CENTER.x) <= 70.0
		and absf(point.y - MapModel.CENTER.y) <= 1.0, str(point))


func _test_cancel_button() -> void:
	var path := test_dir.path_join("cancel.json")
	var profile := ShipState.create_default(catalog)
	profile.completed_levels["0:0"] = true
	profile.current_level = Vector2i(0, 0)
	_check("carte ouverte pour Annuler",
		Router.goto("map", {"state": profile, "savePath": path}))
	await get_tree().process_frame
	var screen := Router.current_screen
	var overlay: MapOverlay = screen.get("overlay") if screen != null else null
	_check("overlay présent pour Annuler", overlay != null)
	if overlay == null:
		return
	_check("Annuler caché sans déplacement",
		not bool(overlay.button_visibility()["cancel"])
		and _map_draw_matches_visibility(overlay))
	var focus := overlay.get_global_transform_with_canvas()
	var origin := _free_point(overlay)
	_press(focus * origin)
	_drag_to(focus * (origin + Vector2(-40, 0)))
	await get_tree().create_timer(0.12).timeout
	_release(focus * (origin + Vector2(-40, 0)))
	_check("Annuler visible après un déplacement",
		bool(overlay.button_visibility()["cancel"])
		and _map_draw_matches_visibility(overlay))
	_touch(focus * MapOverlay.cancel_rect().get_center())
	await get_tree().process_frame
	_check("Annuler recentre la carte",
		overlay.view_offset.distance_to(overlay._home_offset) <= 0.5,
		str(overlay.view_offset))
	_check("Annuler sélectionne la planète courante",
		overlay.selected_key == MapModel.node_key(0, 0), overlay.selected_key)
	_check("Annuler décrit la planète courante",
		str(overlay.described_node().get("key", "")) == MapModel.node_key(0, 0),
		str(overlay.described_node().get("key", "")))
	_check("Annuler disparaît une fois la carte recalée",
		not bool(overlay.button_visibility()["cancel"])
		and _map_draw_matches_visibility(overlay))
	_check("Annuler ne quitte pas la carte au premier appui",
		Router.current_route == "map", Router.current_route)


func _map_draw_matches_visibility(overlay: MapOverlay) -> bool:
	var probe := ButtonDrawProbe.new()
	var rects := {"ok": MapOverlay.ok_rect(), "info": MapOverlay.info_rect(),
		"cancel": MapOverlay.cancel_rect()}
	var visibility := overlay.button_visibility()
	MAP_SKIN._draw_buttons(probe, overlay.state, overlay.view_offset, Vector2(-1, -1),
		false, overlay.selected_node(), rects, "", visibility)
	var drawn := {"ok": false, "info": false, "cancel": false}
	for center_value in probe.centers:
		var center: Vector2 = center_value
		for key in rects.keys():
			if center.distance_to((rects[key] as Rect2).get_center()) <= 0.5:
				drawn[key] = true
	for key in drawn.keys():
		if bool(drawn[key]) != bool(visibility.get(key, false)):
			return false
	return true


func _test_info_button() -> void:
	## MapScene.details : le bouton info ouvre PlanetDetails sur la planète
	## décrite, avec ses données, puis le retour ramène à la carte.
	var path := test_dir.path_join("info.json")
	var profile := ShipState.create_default(catalog)
	profile.completed_levels["1:0"] = true
	_check("carte ouverte pour la fiche",
		Router.goto("map", {"state": profile, "savePath": path}))
	await get_tree().process_frame
	var screen := Router.current_screen
	var overlay: MapOverlay = screen.get("overlay") if screen != null else null
	_check("overlay présent pour la fiche", overlay != null)
	if overlay == null:
		return
	var target := {}
	for value in overlay.model.get("nodes", []):
		var node: Dictionary = value
		if bool(node.get("available", false)) and not bool(node.get("completed", false)):
			target = node
			break
	_check("planète non terminée disponible", not target.is_empty())
	if target.is_empty():
		return
	var focus := overlay.get_global_transform_with_canvas()
	var target_point := Vector2(float(target["x"]), float(target["y"])) + overlay.view_offset
	_touch(focus * target_point)
	await get_tree().process_frame
	_check("planète sélectionnée pour la fiche",
		overlay.selected_key == str(target["key"]), overlay.selected_key)
	_check("bouton info visible", bool(overlay.button_visibility()["info"]))
	var before_key := overlay.selected_key
	var before_offset := overlay.view_offset
	_touch(focus * MapOverlay.info_rect().get_center())
	await get_tree().process_frame
	_check("le bouton info ouvre la fiche",
		Router.current_route == "details", Router.current_route)
	var fiche_screen := Router.current_screen
	var fiche: Dictionary = fiche_screen.get("details") \
		if fiche_screen != null else {}
	_check("la fiche reçoit la planète",
		int(fiche.get("level", -1)) == int(target["level"])
		and int(fiche.get("levelY", -999)) == int(target["yLevel"]),
		"%s / %s" % [str(fiche.get("level", -1)), str(fiche.get("levelY", -999))])
	_check("la fiche a un contenu",
		not (fiche.get("enemies", []) as Array).is_empty()
		or int(fiche.get("pilots", 0)) + int(fiche.get("engineers", 0)) > 0,
		str(fiche.get("enemies", [])))
	if fiche_screen != null:
		var handled: bool = fiche_screen.call("handle_back")
		await get_tree().process_frame
		_check("retour de la fiche vers la carte",
			handled and Router.current_route == "map", Router.current_route)
		var back_screen := Router.current_screen
		var back_overlay: MapOverlay = back_screen.get("overlay") \
			if back_screen != null else null
		_check("la carte retrouve la planète consultée",
			back_overlay != null and back_overlay.selected_key == before_key,
			back_overlay.selected_key if back_overlay != null else "sans carte")
		_check("la carte retrouve son défilement",
			back_overlay != null
			and back_overlay.view_offset.distance_to(before_offset) <= 0.5,
			str(back_overlay.view_offset) if back_overlay != null else "sans carte")


func _test_map_background() -> void:
	var start_level := MAP_SKIN.background_level_at(Vector2.ZERO, Vector2.ZERO)
	var end_level := MAP_SKIN.background_level_at(Vector2(-MapModel.MAP_WIDTH, 0), Vector2.ZERO)
	_check("fond de carte : niveau au centre au départ",
		start_level >= 0.0 and start_level <= 0.5, str(start_level))
	_check("fond de carte : niveau au centre en fin de carte",
		end_level >= 126.5, str(end_level))
	var boundary_level := MAP_SKIN.background_level_at(
		Vector2(-32.0 * MapModel.X_STEP, 0), Vector2.ZERO)
	_check("fond de carte : niveau 32 à la frontière de secteur",
		absf(boundary_level - 32.0) <= 0.01, str(boundary_level))
	var start_state := MAP_SKIN.background_state_at(0.0)
	var mid_state := MAP_SKIN.background_state_at(47.0)
	_check("fond de carte : ambiance différente selon le secteur",
		int(start_state["zoneA"]) == 0 and int(mid_state["zoneA"]) == 2
		and (start_state["accentA"] as Color) != (mid_state["accentA"] as Color),
		"%d / %d" % [int(start_state["zoneA"]), int(mid_state["zoneA"])])
	var blend_state := MAP_SKIN.background_state_at(31.5)
	_check("fond de carte : fondu entre deux secteurs",
		int(blend_state["zoneA"]) == 1 and int(blend_state["zoneB"]) == 2
		and float(blend_state["blend"]) > 0.0 and float(blend_state["blend"]) < 1.0,
		"%s" % str(blend_state["blend"]))
	_check("fond de carte : nébuleuses distinctes par secteur",
		int(start_state["nebulaA"]) != int(mid_state["nebulaA"])
		and int(start_state["accentNebulaA"]) != int(start_state["nebulaA"]))
	_check("fond de carte : teintes principales variées",
		(start_state["primaryA"] as Color) != (mid_state["primaryA"] as Color))
	var twinkle_a := MAP_SKIN.map_star_twinkle(1.0, 3, 1.4)
	var twinkle_b := MAP_SKIN.map_star_twinkle(2.5, 3, 1.4)
	_check("fond de carte : étoiles scintillantes animées",
		twinkle_a >= 0.0 and twinkle_a <= 1.0
		and twinkle_b >= 0.0 and twinkle_b <= 1.0
		and not is_equal_approx(twinkle_a, twinkle_b)
		and MAP_SKIN.map_star_twinkle(1.0, 3, 1.4) == twinkle_a)
	var streak_rest := MAP_SKIN.shooting_star_state(0.0, 0)
	var streak_active := MAP_SKIN.shooting_star_state(6.0, 0)
	_check("fond de carte : étoiles filantes par cycle",
		not bool(streak_rest["active"]) and bool(streak_active["active"])
		and float(streak_active["progress"]) > 0.0
		and float(streak_active["progress"]) <= 1.0
		and streak_active == MAP_SKIN.shooting_star_state(6.0, 0),
		"%s / %s" % [str(streak_rest["active"]), str(streak_active["active"])])
	_check("fond de carte : animation fluide à 24 images/s",
		MapOverlay.ANIMATION_FRAME_RATE >= 24.0, str(MapOverlay.ANIMATION_FRAME_RATE))


func _set_column(overlay: MapOverlay, column: int) -> void:
	overlay.view_offset.x = -float(column) * MapModel.X_STEP
	overlay._clamp_view()
	overlay.set_grid_shift(Vector2.ZERO)
	overlay.queue_redraw()


func _column_of(overlay: MapOverlay) -> int:
	return int(roundf(-overlay.view_offset.x / MapModel.X_STEP))


func _finish() -> void:
	if is_instance_valid(Router.current_screen):
		Router.current_screen.queue_free()
		Router.current_screen = null
	await get_tree().process_frame
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	await get_tree().create_timer(0.2).timeout
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.report_path("progress/map-navigation-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("MAP_NAVIGATION_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
