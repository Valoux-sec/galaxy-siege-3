class_name MapOverlay
extends Control

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")
## Couche interactive de mapScene : étoiles, liens, sélection, description et
## confirmation. Le décor statique (fond, grille, cadre de description) reste
## rendu par SceneView ; cette couche reprend les comportements de MapScene.as.
##
## DÉFILEMENT CONTINU : plus de navigation par colonnes discrètes.
## La carte est une surface continue de 128 * 210 = 26880 px.
## view_offset.x va de 0 à MAP_WIDTH (centré sur l'écran : -410 à MAP_WIDTH-410).

signal state_changed
signal launch_requested(level_x: int, level_y: int)
## MapScene.details : ouvre PlanetDetails pour la planète sélectionnée.
signal details_requested(level_x: int, level_y: int)
signal back_requested
## Décalage visuel signé de la grille de fond, en tours de texture. Le rendu
## ramène chaque axe dans [0, 1) ; la valeur peut donc dépasser ces bornes.
signal grid_shift_changed(value: Vector2)

const GEOMETRY := preload("res://scripts/progression/map_geometry.gd")
const SKIN := preload("res://scripts/progression/map_skin.gd")

## Rectangles de la scène, adaptés à la largeur logique courante.
static var _ok_rect := GEOMETRY.ok_rect()
static var _cancel_rect := GEOMETRY.cancel_rect()
static var _info_rect := GEOMETRY.info_rect()
static func ok_rect() -> Rect2:
	return _ok_rect
static func cancel_rect() -> Rect2:
	return _cancel_rect
static func info_rect() -> Rect2:
	return _info_rect

## Constantes de comportement (deplacement, clic) : elles restent ici parce
## qu elles gouvernent l entree, pas le dessin.
const CLICK_THRESHOLD := GEOMETRY.CLICK_THRESHOLD
## Rayon nominal d'une planète, aussi utilisé par la détection de clic.
const NODE_RADIUS := GEOMETRY.NODE_RADIUS
const PAN_FRICTION := GEOMETRY.PAN_FRICTION
const PAN_MIN_SPEED := GEOMETRY.PAN_MIN_SPEED
const PAN_MAX_SPEED := GEOMETRY.PAN_MAX_SPEED
const PAN_VERTICAL := GEOMETRY.PAN_VERTICAL
const GRID_PARALLAX_DIVISOR := GEOMETRY.GRID_PARALLAX_DIVISOR
const MAP_WIDTH := GEOMETRY.MAP_WIDTH
const SCREEN_CENTER_X := GEOMETRY.SCREEN_CENTER_X
const KEY_SCROLL_SPEED := GEOMETRY.KEY_SCROLL_SPEED
const WHEEL_SCROLL_SPEED := GEOMETRY.WHEEL_SCROLL_SPEED

var state: ShipState = null
var selected_key := ""
var model: Dictionary = {}
var hover_key := ""
var mouse_position := Vector2.ZERO
var mouse_inside := false
var view_offset := Vector2.ZERO
var grid_shift := Vector2.ZERO
var _press_position := Vector2.ZERO
var _press_key := ""
var _touch_active := false
var _time := 0.0
## Dernière image d'animation (anneau de surbrillance / vaisseau, 8 img/s) :
## la carte ne se redessine plus à chaque image quand rien ne bouge, seulement
## pendant un glissement, son élan ou un changement de frame animée.
var _last_animation_frame := -1
## 24 images/s : les étoiles filantes, les orbites et les éclats de liens
## restent fluides sans redessiner toute la carte à 60 Hz.
const ANIMATION_FRAME_RATE := 24.0
var _panning := false
var _pan_last := Vector2.ZERO
var _pan_velocity := Vector2.ZERO
var _last_motion := 0.0
## Bouton de l'overlay ciblé par Tab / les goupilles / la manette.
var _button_focus := ""
## Stick gauche de la manette : direction déjà traitée pour ne pas répéter.
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
## Position de repos de la vue sur la planète courante.
var _home_offset := Vector2.ZERO
## Dernière planète décrite : le cadre de description reste rempli pendant
## le défilement, même quand l'étoile sort de la fenêtre.
var _described: Dictionary = {}
var stage_size := Vector2(App.STAGE_SIZE)
## Décalage du centre de la carte pour la largeur logique étendue.
var center_offset := Vector2.ZERO


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : la carte reste centrée, OK et
	## Annuler s'ancrent au bord droit, Info reste centré en bas.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	center_offset = Vector2(gutter, 0.0)
	var base_ok := GEOMETRY.ok_rect()
	var base_cancel := GEOMETRY.cancel_rect()
	var base_info := GEOMETRY.info_rect()
	_ok_rect = Rect2(base_ok.position + Vector2(extra, 0.0), base_ok.size)
	_cancel_rect = Rect2(base_cancel.position + Vector2(extra, 0.0), base_cancel.size)
	if extra > 0.5:
		_info_rect = Rect2(Vector2((stage_size.x - base_info.size.x) * 0.5,
			base_info.position.y), base_info.size)
	else:
		_info_rect = base_info
	queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(func() -> void:
		mouse_inside = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		mouse_inside = false
		hover_key = ""
		queue_redraw())
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	if not Engine.is_editor_hint() and not Localizer.language_changed.is_connected(
			_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	set_process(true)
	queue_redraw()


func _on_language_changed(_language: String) -> void:
	if state != null:
		# La signature du modèle inclut la langue : reconstruire régénère les
		# noms de planètes sans changer le défilement courant.
		_described = {}
		model = MapModel.build(state)
	queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	_described = {}
	# Générer la carte complète une seule fois
	model = MapModel.build(state)
	_recenter_on_current(true)
	queue_redraw()
	# Sans focus, les flèches ne font rien : la carte doit pouvoir se déplacer
	# au clavier dès son ouverture, sans clic préalable.
	if is_inside_tree() and not Engine.is_editor_hint():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	## L'overlay peut avoir quitté l'arbre avant l'appel différé.
	if not is_inside_tree() or Engine.is_editor_hint() or focus_mode == Control.FOCUS_NONE:
		return
	grab_focus()


func _recenter_on_current(reset_selection := false) -> void:
	## Centre la vue sur la planète courante (défilement continu).
	_panning = false
	_pan_velocity = Vector2.ZERO
	var current_x := state.current_level.x if state != null else 0
	var current := _node_at_level(current_x, state.current_level.y) if state != null else {}
	if not current.is_empty():
		# Centrer l'étoile au milieu de l'écran
		view_offset = MapModel.CENTER - Vector2(float(current["x"]), float(current["y"]))
	else:
		view_offset = Vector2.ZERO
	_clamp_view()
	_home_offset = view_offset
	set_grid_shift(Vector2.ZERO)
	if reset_selection:
		selected_key = ""
	if selected_node().is_empty():
		selected_key = ""
		_choose_default()
	queue_redraw()


func set_grid_shift(value: Vector2) -> void:
	## Décalage forcé, utilisé par les rendus reproductibles. Le déplacement
	## normal passe par `_advance_grid_shift` pour rester solidaire de la carte.
	grid_shift = value
	grid_shift_changed.emit(grid_shift)


func restore_context(key: String, offset: Vector2) -> void:
	## Retour de `details` : la carte doit retrouver la planète consultée et
	## son défilement, comme la scène AS3 conservée sous PlanetDetails.
	var node := _node_by_key(key)
	if node.is_empty():
		return
	view_offset = offset
	_clamp_view()
	selected_key = key
	_described = node
	# La grille suit le déplacement total depuis le point de repos.
	grid_shift = (view_offset - _home_offset) / GRID_PARALLAX_DIVISOR
	grid_shift_changed.emit(grid_shift)
	queue_redraw()


func _scroll_continuous(delta_x: float) -> void:
	## Défilement continu horizontal (flèches, molette, drag).
	var before := _scroll_position()
	view_offset.x += delta_x
	_clamp_view()
	_advance_grid_shift(before)
	queue_redraw()


func _choose_default() -> void:
	if state == null:
		selected_key = ""
		return
	var current := _node_at_level(state.current_level.x, state.current_level.y)
	if not current.is_empty() and bool(current["available"]):
		_select(current)
		return
	var available := _first_available()
	if not available.is_empty():
		_select(available)
		return
	if not current.is_empty():
		_select(current)
		return
	selected_key = ""


func _select(node: Dictionary) -> void:
	selected_key = str(node["key"])
	_described = node


func described_node() -> Dictionary:
	## Planète décrite : la sélection si elle est à l'écran, sinon la dernière
	## planète décrite (le cadre de description reste rempli pendant le
	## défilement, comme dans MapScene.as).
	var node := selected_node()
	return node if not node.is_empty() else _described


func _first_available() -> Dictionary:
	# MapScene.availableLevel n'est affecté que par les étoiles `isMid`.
	# Les leurres d'un même niveau restent cliquables si LevelSelector les
	# déclare disponibles, mais ne servent jamais de sélection par défaut.
	for node in model.get("nodes", []):
		if bool(node.get("available", false)) and bool(node.get("isMid", false)):
			return node
	return {}


func _node_at_level(level_x: int, level_y: int) -> Dictionary:
	for node in model.get("nodes", []):
		if int(node["level"]) == level_x and int(node["yLevel"]) == level_y:
			return node
	return {}


func _node_by_key(key: String) -> Dictionary:
	if key.is_empty():
		return {}
	for node in model.get("nodes", []):
		if str(node["key"]) == key:
			return node
	return {}


func selected_node() -> Dictionary:
	return _node_by_key(selected_key)


func _process(delta: float) -> void:
	# La capture de référence doit être indépendante du temps d'initialisation
	# du pilote. Le glissement reste testable et la carte du jeu reste animée.
	if not App.render_screens:
		_time += delta
	var dirty := false
	if not _panning:
		var before := _scroll_position()
		if _pan_velocity.length() > PAN_MIN_SPEED:
			view_offset += _pan_velocity * delta
			_pan_velocity *= exp(-PAN_FRICTION * delta)
			_clamp_view()
			dirty = true
		else:
			_pan_velocity = Vector2.ZERO
		_advance_grid_shift(before)
	var animation_frame := int(_time * ANIMATION_FRAME_RATE)
	if animation_frame != _last_animation_frame:
		_last_animation_frame = animation_frame
		dirty = true
	if dirty:
		queue_redraw()


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _maybe_start_pan(position: Vector2) -> void:
	## Un glissement commencé sur une planète bascule en déplacement de carte :
	## la sélection se fait au relâchement, donc rien n'est confirmé.
	if _panning or _press_key != "node":
		return
	if position.distance_to(_press_position) <= CLICK_THRESHOLD:
		return
	_press_key = ""
	_panning = true
	_pan_last = _press_position
	_pan_velocity = Vector2.ZERO
	_last_motion = _now()


func _pan_step(position: Vector2) -> void:
	var step := position - _pan_last
	_pan_last = position
	if step.is_zero_approx():
		return
	var now := _now()
	var elapsed := maxf(0.008, now - _last_motion)
	var measured := step / elapsed
	_pan_velocity = Vector2(
		clampf(lerpf(_pan_velocity.x, measured.x, 0.5), -PAN_MAX_SPEED, PAN_MAX_SPEED),
		clampf(lerpf(_pan_velocity.y, measured.y, 0.5), -PAN_MAX_SPEED, PAN_MAX_SPEED))
	_last_motion = now
	var before := _scroll_position()
	view_offset += step
	_clamp_view()
	_advance_grid_shift(before)


func _scroll_position() -> Vector2:
	## Position visuelle continue de la carte (centre de l'écran en coordonnées monde).
	return view_offset + MapModel.CENTER


func _advance_grid_shift(before: Vector2) -> void:
	var delta := _scroll_position() - before
	if delta.is_zero_approx():
		return
	grid_shift += delta / GRID_PARALLAX_DIVISOR
	if grid_shift.is_zero_approx():
		grid_shift = Vector2.ZERO
	grid_shift_changed.emit(grid_shift)


func _clamp_view() -> void:
	# `view_offset` est un DÉCALAGE ajouté à la position de chaque étoile pour
	# la dessiner : étoile_x + view_offset.x = position à l'écran. Les bornes ne
	# peuvent donc pas être « -410 à MAP_WIDTH - 410 » (cette plage mettrait la
	# dernière étoile du niveau 127 à 26 260 px, hors écran, et le recentrage sur
	# le bord échouait). Les bornes utiles sont celles qui permettent de centrer
	# n'importe quelle étoile : de -MAP_WIDTH (étoile 0 au centre) à SCREEN_CENTER_X
	# (étoile 127 au centre, puisque x_127 = MAP_WIDTH - X_STEP et que centrer
	# demande view_offset.x = CENTER.x - x_127 ≈ -MAP_WIDTH).
	var min_x := -MAP_WIDTH
	var max_x := SCREEN_CENTER_X
	view_offset.x = clampf(view_offset.x, min_x, max_x)
	view_offset.y = clampf(view_offset.y, -PAN_VERTICAL, PAN_VERTICAL)


# --- Dessin -----------------------------------------------------------------

func _draw() -> void:
	var visibility := button_visibility()
	if not _button_focus.is_empty() and not bool(visibility.get(_button_focus, false)):
		_button_focus = ""
	SKIN.draw(self, model, state, view_offset, hover_key, mouse_position,
		mouse_inside, _time, selected_node(), described_node(),
		center_offset, stage_size,
		{"ok": ok_rect(), "info": info_rect(), "cancel": cancel_rect()},
		_button_focus, visibility)


func button_visibility() -> Dictionary:
	## Visibilite des boutons, calculee par l overlay (elle depend de
	## `_panning` et `_is_at_home`, qui sont de l entree).
	if state == null:
		return {"ok": false, "info": false, "cancel": false}
	var node := selected_node()
	## « Au départ » ne peut pas se mesurer avec `view_offset.x == -SCREEN_CENTER_X` :
	## à l'ouverture la carte CENTRE la planète courante (`_recenter_on_current`),
	## donc cette position extrême n'est jamais atteinte sans déplacement — le
	## bouton Annuler restait visible alors que rien n'avait bougé. Le point de
	## départ est celui de l'ouverture : `_home_offset`, que `_is_at_home()`
	## vérifie (et atteint à nouveau au retour après un déplacement).
	return {
		"ok": not node.is_empty() and bool(node["available"]),
		"info": not node.is_empty() and not bool(node["completed"]),
		"cancel": _panning or not _is_at_home() \
			or not state.is_level_completed(state.current_level.x, state.current_level.y),
	}


func set_preview_home() -> void:
	## Rendus reproductibles : la position choisie par le rendu devient le point
	## de départ, pour que Annuler suive la même règle qu'en jeu.
	_panning = false
	_pan_velocity = Vector2.ZERO
	_home_offset = view_offset


func _is_at_home() -> bool:
	## La vue est-elle revenue au point de départ ? (bouton ANNULER inutile)
	return view_offset.distance_to(_home_offset) <= 0.5

# --- Interactions -----------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# `pointing/emulate_mouse_from_touch` est désactivé : une vraie souris
		# reprend la main après un toucher, sinon clic et molette resteraient
		# morts pour toute la session sur un portable tactile.
		_touch_active = false
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		mouse_inside = true
		_maybe_start_pan(motion.position)
		if _panning:
			_pan_step(motion.position)
		else:
			_set_hover_key(str(_node_at_point(motion.position).get("key", "")))
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
			# Molette : défilement continu (120 px par cran).
			var direction := -1.0 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			_scroll_continuous(direction * WHEEL_SCROLL_SPEED)
			accept_event()
			return
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_press(mouse.position)
		else:
			_end_press(mouse.position)
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		var drag := event as InputEventScreenDrag
		mouse_position = drag.position
		mouse_inside = true
		_maybe_start_pan(drag.position)
		if _panning:
			_pan_step(drag.position)
		else:
			_set_hover_key(str(_node_at_point(drag.position).get("key", "")))
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo or key.alt_pressed:
			return
		# Seules les touches traitées sont consommées : F11 et Alt+Entrée
		# (plein écran, `main.gd`) doivent continuer à passer.
		var handled := true
		match key.keycode:
			KEY_ESCAPE:
				Audio.play_sfx(2)
				_cancel()
			KEY_LEFT:
				_button_focus = ""
				_scroll_continuous(-KEY_SCROLL_SPEED)
				_select_neighbor_column(-1)
			KEY_RIGHT:
				_button_focus = ""
				_scroll_continuous(KEY_SCROLL_SPEED)
				_select_neighbor_column(1)
			KEY_A, KEY_G:
				_button_focus = ""
				_select_neighbor_column(-1)
			KEY_D:
				_button_focus = ""
				_select_neighbor_column(1)
			KEY_UP, KEY_W, KEY_H:
				_button_focus = ""
				_select_vertical(-1)
			KEY_DOWN, KEY_S, KEY_B:
				_button_focus = ""
				_select_vertical(1)
			KEY_TAB:
				_cycle_button_focus(-1 if key.shift_pressed else 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if _button_focus.is_empty():
					_confirm()
				else:
					_activate_button(_button_focus)
			_:
				handled = false
		if handled:
			accept_event()
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if not button.pressed:
			return
		var handled := true
		match button.button_index:
			JOY_BUTTON_DPAD_LEFT:
				_button_focus = ""
				_select_neighbor_column(-1)
			JOY_BUTTON_DPAD_RIGHT:
				_button_focus = ""
				_select_neighbor_column(1)
			JOY_BUTTON_DPAD_UP:
				_button_focus = ""
				_select_vertical(-1)
			JOY_BUTTON_DPAD_DOWN:
				_button_focus = ""
				_select_vertical(1)
			JOY_BUTTON_A:
				if _button_focus.is_empty():
					_confirm()
				else:
					_activate_button(_button_focus)
			JOY_BUTTON_B:
				Audio.play_sfx(2)
				_cancel()
			JOY_BUTTON_LEFT_SHOULDER:
				_cycle_button_focus(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_cycle_button_focus(1)
			JOY_BUTTON_Y:
				_activate_button("info")
			_:
				handled = false
		if handled:
			accept_event()
	elif event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if motion.axis == JOY_AXIS_LEFT_X or motion.axis == JOY_AXIS_LEFT_Y:
			_handle_stick_motion(motion)
			accept_event()


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	mouse_position = position
	var visible_buttons := button_visibility()
	if bool(visible_buttons["ok"]) and ok_rect().has_point(position):
		_press_key = "ok"
		_button_focus = "ok"
		Audio.play_sfx(2)
		return
	if bool(visible_buttons["info"]) and info_rect().has_point(position):
		_press_key = "info"
		_button_focus = "info"
		Audio.play_sfx(2)
		return
	if bool(visible_buttons["cancel"]) and cancel_rect().has_point(position):
		_press_key = "cancel"
		_button_focus = "cancel"
		Audio.play_sfx(2)
		return
	_button_focus = ""
	var node := _node_at_point(position)
	if not node.is_empty():
		# La sélection se fait au relâchement : un glissement amorcé sur une
		# planète ne doit pas changer la planète décrite (MapScene.planetClick).
		_press_key = "node"
		_press_position = position
		Audio.play_sfx(2)
		queue_redraw()
		return
	_press_key = ""
	_press_position = position
	_panning = true
	_pan_last = position
	_pan_velocity = Vector2.ZERO
	_last_motion = _now()
	queue_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	var pressed := _press_key
	_press_key = ""
	if _panning:
		# Le glissement peut avoir commencé sur une planète (`_press_key` déjà
		# vidé) : c'est `_panning` qui porte l'état, pas la touche pressée.
		_panning = false
		# Un appui immobile ne doit pas partir en glissement : l'élan ne compte
		# que si le doigt bougeait encore à l'instant du relâchement.
		if _now() - _last_motion > 0.08:
			_pan_velocity = Vector2.ZERO
	match pressed:
		"ok":
			if ok_rect().has_point(position):
				_confirm()
		"info":
			if info_rect().has_point(position):
				var node := selected_node()
				if not node.is_empty():
					details_requested.emit(int(node["level"]), int(node["yLevel"]))
		"cancel":
			if cancel_rect().has_point(position):
				_cancel()
		"node":
			if position.distance_to(_press_position) <= CLICK_THRESHOLD:
				var node := _node_at_point(position)
				if not node.is_empty():
					_select(node)
	queue_redraw()


func _node_at_point(position: Vector2) -> Dictionary:
	var best := {}
	var best_distance := INF
	for value in model.get("nodes", []):
		var node: Dictionary = value
		var center := Vector2(float(node["x"]), float(node["y"])) + view_offset + center_offset
		var radius := maxf(18.0, NODE_RADIUS * float(node["planetScale"]))
		var distance := position.distance_to(center)
		if distance <= radius and distance < best_distance:
			best = node
			best_distance = distance
	return best


func _set_hover_key(key: String) -> void:
	if key == hover_key:
		return
	hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _window_mid() -> Dictionary:
	## Étoile centrale la plus proche du centre de l'écran (défilement continu).
	var screen_center_world := view_offset + MapModel.CENTER
	var best := {}
	var best_dist := INF
	for value in model.get("nodes", []):
		var candidate: Dictionary = value
		if not bool(candidate["isMid"]):
			continue
		var dist := absf(float(candidate["x"]) - screen_center_world.x)
		if dist < best_dist:
			best_dist = dist
			best = candidate
	return best


func _visible_button_keys() -> Array:
	var visible := button_visibility()
	var keys: Array = []
	for key in ["info", "ok", "cancel"]:
		if bool(visible.get(key, false)):
			keys.append(key)
	return keys


func _cycle_button_focus(direction: int) -> void:
	## Tab / goupilles / Shift+Tab : cycle entre les boutons visibles, puis
	## revient à la carte quand aucun bouton n'est ciblé.
	var keys := _visible_button_keys()
	if keys.is_empty():
		_button_focus = ""
		return
	var index := keys.find(_button_focus)
	if index < 0:
		_button_focus = str(keys[0] if direction > 0 else keys[keys.size() - 1])
	else:
		_button_focus = str(keys[posmod(index + direction, keys.size())])
	Audio.play_sfx(3)
	queue_redraw()


func _activate_button(key: String) -> void:
	if not _visible_button_keys().has(key):
		_button_focus = ""
		return
	match key:
		"info":
			var node := selected_node()
			if not node.is_empty():
				Audio.play_sfx(2)
				details_requested.emit(int(node["level"]), int(node["yLevel"]))
		"ok":
			_confirm()
		"cancel":
			Audio.play_sfx(2)
			_cancel()


func _select_neighbor_column(direction: int) -> void:
	## Multi-colonnes cohérent : choisit la planète la plus proche en hauteur
	## dans la colonne voisine, puis garde la sélection visible à l'écran.
	var node := selected_node()
	if node.is_empty():
		node = _window_mid()
	if node.is_empty():
		_choose_default()
		node = selected_node()
	if node.is_empty():
		return
	var target_level := int(node["level"]) + direction
	if target_level < 0 or target_level >= MapModel.TOTAL_LEVELS:
		return
	var best := {}
	var best_score := INF
	for value in model.get("nodes", []):
		var candidate: Dictionary = value
		if int(candidate["level"]) != target_level:
			continue
		var score := absf(float(candidate["y"]) - float(node["y"]))
		if not bool(candidate["isMid"]):
			score += 1.0
		if score < best_score:
			best_score = score
			best = candidate
	if best.is_empty():
		return
	_select(best)
	_ensure_selected_visible()
	Audio.play_sfx(3)
	queue_redraw()


func _ensure_selected_visible() -> void:
	var node := selected_node()
	if node.is_empty():
		return
	var before := _scroll_position()
	var point := Vector2(float(node["x"]), float(node["y"])) + view_offset + center_offset
	var margin_x := 30.0
	var max_x := maxf(margin_x, stage_size.x - margin_x)
	if point.x < margin_x:
		view_offset.x += margin_x - point.x
	elif point.x > max_x:
		view_offset.x -= point.x - max_x
	if point.y < 40.0:
		view_offset.y += 40.0 - point.y
	elif point.y > 440.0:
		view_offset.y -= point.y - 440.0
	_clamp_view()
	_advance_grid_shift(before)


func _handle_stick_motion(motion: InputEventJoypadMotion) -> void:
	if motion.axis == JOY_AXIS_LEFT_X:
		_stick_axes.x = motion.axis_value
	else:
		_stick_axes.y = motion.axis_value
	var direction := Vector2i.ZERO
	if absf(_stick_axes.x) >= 0.5:
		direction.x = 1 if _stick_axes.x > 0.0 else -1
	if absf(_stick_axes.y) >= 0.5:
		direction.y = 1 if _stick_axes.y > 0.0 else -1
	if direction == _stick_direction:
		return
	_stick_direction = direction
	if direction.x != 0:
		_button_focus = ""
		_select_neighbor_column(direction.x)
	elif direction.y != 0:
		_button_focus = ""
		_select_vertical(direction.y)


func _select_vertical(direction: int) -> void:
	## Flèches haut/bas : planète la plus proche dans la colonne sélectionnée, pour
	## parcourir la carte sans souris (les flèches gauche/droite changent de
	## colonne, les leurres d'une colonne restant cliquables).
	var node := selected_node()
	if node.is_empty():
		# Sélection sortie de la fenêtre après un défilement : on repart de
		# l'étoile centrale de la colonne affichée, sinon les flèches
		# resteraient sans effet.
		node = _window_mid()
	if node.is_empty():
		_choose_default()
		node = selected_node()
	if node.is_empty() or direction == 0:
		return
	var best := {}
	var best_distance := INF
	for value in model.get("nodes", []):
		var candidate: Dictionary = value
		if int(candidate["level"]) != int(node["level"]):
			continue
		var delta_y := float(candidate["y"]) - float(node["y"])
		if (direction < 0 and delta_y >= -1.0) or (direction > 0 and delta_y <= 1.0):
			continue
		var distance := absf(delta_y) + absf(float(candidate["x"]) - float(node["x"])) * 0.25
		if distance < best_distance:
			best_distance = distance
			best = candidate
	if best.is_empty():
		return
	_select(best)
	Audio.play_sfx(3)
	queue_redraw()


func _confirm() -> void:
	var node := selected_node()
	if node.is_empty() or not bool(node["available"]):
		return
	if state == null:
		return
	Audio.play_sfx(27)
	state.current_level = Vector2i(int(node["level"]), int(node["yLevel"]))
	state_changed.emit()
	launch_requested.emit(state.current_level.x, state.current_level.y)


func _cancel() -> void:
	_button_focus = ""
	# Esc ramène d'abord la vue sur la planète courante, puis sort au second
	# appui. Le recentrage est explicite : un simple relâchement de glissement
	# ne déplace plus la carte.
	if _panning or not _is_at_home():
		_recenter_on_current()
		# MapScene.cancel() recentre puis décrit la planète courante, même si
		# elle est terminée et n'est donc pas la sélection par défaut.
		var current_x := state.current_level.x if state != null else 0
		var current := _node_at_level(current_x, state.current_level.y) \
			if state != null else {}
		if not current.is_empty():
			_select(current)
		return
	back_requested.emit()
