class_name RecordsOverlay
extends Control
## Couche interactive de la scène `recordsRoom` extraite.
##
## Affiche les records locaux (score max, niveau max, etc.)
## Bouton retour.

signal back_requested

const BACK_RECT := Rect2(36, 404, 58, 52)

var state: ShipState = null
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func set_state(value: ShipState) -> void:
	state = value
	queue_redraw()


func _draw() -> void:
	var font := HangarAssets.font()
	# Titre
	draw_string(font, Vector2(310, 101), DataStore.get_text("RECORDS", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Color(0.86, 0.9, 1.0, 0.98))
	# Records affichés
	if state != null:
		var y := 160
		draw_string(font, Vector2(120, y), "Score max: %d" % state.score,
			HORIZONTAL_ALIGNMENT_LEFT, 580, 18, Color(0.86, 0.94, 1.0, 0.94))
		y += 30
		draw_string(font, Vector2(120, y), "Niveau max: %d" % (state.max_completed_level + 1),
			HORIZONTAL_ALIGNMENT_LEFT, 580, 18, Color(0.86, 0.94, 1.0, 0.94))
		y += 30
		draw_string(font, Vector2(120, y), "Essais: %d" % state.tries,
			HORIZONTAL_ALIGNMENT_LEFT, 580, 18, Color(0.86, 0.94, 1.0, 0.94))
		# Note Google Play
		draw_string(font, Vector2(120, 380),
			"Classement Google Play non disponible",
			HORIZONTAL_ALIGNMENT_LEFT, 580, 11, Color(1.0, 0.72, 0.52, 0.9))
	# Bouton retour
	_draw_button(font, BACK_RECT, "back", DataStore.get_text("BACK", "default"))


func _draw_button(font: Font, rect: Rect2, key: String, label: String) -> void:
	var hovered := _hover_key == key
	if hovered:
		draw_circle(rect.get_center(), rect.size.y * 0.62,
			Color(0.32, 0.92, 0.72, 0.24))
	draw_string(font, Vector2(rect.position.x - 24, rect.position.y - 12),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 48, 9,
		Color(0.86, 0.94, 1.0, 0.94 if hovered else 0.72))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_touch_active = false
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_update_hover(motion.position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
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
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		var drag := event as InputEventScreenDrag
		mouse_position = drag.position
		_update_hover(drag.position)
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			back_requested.emit()
			accept_event()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _key_at(position: Vector2) -> String:
	if BACK_RECT.has_point(position):
		return "back"
	return ""


func _begin_press(position: Vector2) -> void:
	grab_focus()
	mouse_position = position
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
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