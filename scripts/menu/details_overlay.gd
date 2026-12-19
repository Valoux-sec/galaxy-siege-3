class_name DetailsOverlay
extends Control
## Couche interactive de l'écran `details`.
##
## Bouton retour : flèche HD en bas à droite, libellé cliquable en bas à gauche.
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   details_geometry.gd : nombres et accès au JSON
##   details_skin.gd     : tout le dessin
##   details_overlay.gd  : ce fichier — état et entrées

const GEOMETRY := preload("res://scripts/menu/details_geometry.gd")
const SKIN := preload("res://scripts/menu/details_skin.gd")

signal back_requested

## Géométrie locale : deux overlays ne partagent jamais le dernier layout lu.
var back_rect := GEOMETRY.back_rect()
var label_rect := GEOMETRY.back_label_rect()
var icon_rect := GEOMETRY.icon_rect()
var _base_icon_rect := GEOMETRY.icon_rect()
var stage_size := Vector2(App.STAGE_SIZE)
var draw_target = null


func sync_details_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## On repart toujours du JSON pour ne pas garder les rectangles d'un
	## autre écran, puis le libellé suit le rectangle réel de la flèche.
	back_rect = GEOMETRY.back_rect()
	_base_icon_rect = GEOMETRY.icon_rect()
	if layout != null:
		var origin := Vector2.ZERO
		if layout is Control:
			origin = (layout as Control).position
		for value in layout.get_children():
			var control := value as Control
			if control == null:
				continue
			var rect := Rect2(control.position + origin, control.size)
			match String(control.name):
				"BACK_RECT": back_rect = rect
				"ICON_RECT": _base_icon_rect = rect
		if hide_layout:
			layout.visible = false
	label_rect = GEOMETRY.back_label_rect(back_rect)
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : la fiche et le retour restent à
	## gauche, l'icône de retour s'ancre au bord droit.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	icon_rect = Rect2(_base_icon_rect.position + Vector2(extra, 0.0),
		_base_icon_rect.size)


## Fiche construite par PlanetDetails : nom, danger, ennemis, équipage.
const NAV_STICK_DEADZONE := 0.5
const NAV_STICK_RELEASE := 0.25

var details: Dictionary = {}
var _hover_key := ""
var _pressed_key := ""
var _focus_key := "back"
var _focus_visible := false
var _touch_active := false
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	mouse_exited.connect(_clear_hover)
	if not Engine.is_editor_hint() \
			and not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func set_details(value: Dictionary) -> void:
	details = value
	queue_redraw()


func _draw() -> void:
	## Les contrôles headless remplacent la cible pour enregistrer les appels
	## du vrai `_draw`, sans dupliquer le chemin de dessin.
	var target = draw_target if draw_target != null else self
	SKIN.draw(target, details, _visual_key(), back_rect, icon_rect)


func _visual_key() -> String:
	if not _hover_key.is_empty():
		return _hover_key
	return _focus_key if _focus_visible else ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_touch_active = false
		_focus_visible = false
		var motion := event as InputEventMouseMotion
		_update_hover(motion.position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		_focus_visible = false
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_press(mouse.position)
		else:
			_end_press(mouse.position)
		queue_redraw()
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		_focus_visible = false
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		_focus_visible = false
		var drag := event as InputEventScreenDrag
		_update_hover(drag.position)
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and _handle_key(key):
			accept_event()
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and _handle_joypad_button(button.button_index):
			accept_event()
	elif event is InputEventJoypadMotion:
		if _handle_joypad_motion(event as InputEventJoypadMotion):
			accept_event()


func _handle_key(key: InputEventKey) -> bool:
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	match key.keycode:
		KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_TAB:
			_focus_visible = true
			_focus_key = "back"
			_hover_key = ""
			queue_redraw()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_focus_visible = true
			_trigger_back()
		KEY_ESCAPE:
			_trigger_back()
		_:
			return false
	return true


func _handle_joypad_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_A, JOY_BUTTON_B:
			_focus_visible = true
			_trigger_back()
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, \
				JOY_BUTTON_DPAD_DOWN:
			_focus_visible = true
			_focus_key = "back"
			_hover_key = ""
			queue_redraw()
		_:
			return false
	return true


func _handle_joypad_motion(motion: InputEventJoypadMotion) -> bool:
	if motion.axis == JOY_AXIS_LEFT_X:
		_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_stick_axes.y = motion.axis_value
	else:
		return false
	var strength := _stick_axes.length()
	if strength < NAV_STICK_RELEASE:
		_stick_direction = Vector2i.ZERO
		return true
	if strength < NAV_STICK_DEADZONE:
		return true
	var horizontal := absf(_stick_axes.x) >= absf(_stick_axes.y)
	var sign_value := 1 if (_stick_axes.x if horizontal else _stick_axes.y) > 0.0 else -1
	var next := Vector2i(sign_value, 0) if horizontal else Vector2i(0, sign_value)
	if next == _stick_direction:
		return true
	_stick_direction = next
	_focus_visible = true
	_focus_key = "back"
	_hover_key = ""
	Audio.play_sfx(3)
	queue_redraw()
	return true


func _trigger_back() -> void:
	Audio.play_sfx(2)
	back_requested.emit()
	queue_redraw()


func _on_language_changed(_language: String) -> void:
	queue_redraw()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			_focus_key = key
			Audio.play_sfx(3)


func _clear_hover() -> void:
	if _hover_key.is_empty():
		return
	_hover_key = ""
	queue_redraw()


func _key_at(position: Vector2) -> String:
	if back_rect.has_point(position) or label_rect.has_point(position) \
			or icon_rect.has_point(position):
		return "back"
	return ""


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	_focus_visible = false
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
		_focus_key = _pressed_key
		Audio.play_sfx(2)


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	match pressed:
		"back":
			back_requested.emit()
	queue_redraw()