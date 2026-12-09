class_name WinRoomOverlay
extends Control
## Textes et bouton de `winroom` ; le décor et la planète viennent de la scène.

signal close_requested

const CLOSE_RECT := Rect2(752, 4, 64, 52)

var mouse_position := Vector2.ZERO
var _hover_close := false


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


func _draw() -> void:
	var font := HangarAssets.font()
	draw_string(font, Vector2(0, 84), DataStore.get_text("CONGRATULATIONS", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 820, 26, Color(0.95, 0.9, 1.0, 0.98))
	draw_string(font, Vector2(0, 112), DataStore.get_text("GALAXYFREE", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 820, 14, Color(0.55, 1.0, 0.78, 0.96))
	draw_string(font, Vector2(0, 444), DataStore.get_text("THANKSFP", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 820, 11, Color(0.72, 0.84, 0.92, 0.82))
	if _hover_close:
		draw_circle(CLOSE_RECT.get_center(), 30, Color(0.4, 0.92, 0.72, 0.28))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_set_hover(CLOSE_RECT.has_point(motion.position))
		accept_event()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed \
				and CLOSE_RECT.has_point(mouse.position):
			Audio.play_sfx(2)
			close_requested.emit()
			accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and CLOSE_RECT.has_point(touch.position):
			Audio.play_sfx(2)
			close_requested.emit()
			accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			close_requested.emit()
			accept_event()


func _set_hover(value: bool) -> void:
	if value == _hover_close:
		return
	_hover_close = value
	if value:
		Audio.play_sfx(3)
	queue_redraw()
