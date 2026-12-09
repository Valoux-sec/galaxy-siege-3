class_name WinRoomOverlay
extends Control
## Textes et bouton de `winroom` ; le décor et la planète viennent de la scène.
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   winroom_geometry.gd : nombres et accès au JSON
##   winroom_skin.gd     : tout le dessin
##   winroom_overlay.gd  : ce fichier — état et entrées

const GEOMETRY := preload("res://scripts/menu/winroom_geometry.gd")
const SKIN := preload("res://scripts/menu/winroom_skin.gd")

signal close_requested

static var CLOSE_RECT := GEOMETRY.close_rect()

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
	SKIN.draw(self, _hover_close)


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