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
var _base_close_rect := GEOMETRY.close_rect()
var stage_size := Vector2(App.STAGE_SIZE)
## Décalage des textes : ils suivent le décor étendu, pas le centre du stage.
var text_x := 0.0


func sync_winroom_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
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
				"CLOSE_RECT": _base_close_rect = rect
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : la croix s'ancre au bord droit,
	## les textes restent centrés sur le décor étiré.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	text_x = maxf(0.0, (stage_size.x - GEOMETRY.TEXT_WIDTH) * 0.5)
	CLOSE_RECT = Rect2(_base_close_rect.position + Vector2(extra, 0.0),
		_base_close_rect.size)


const FOCUS_KEY := "close"

var mouse_position := Vector2.ZERO
var _hover_close := false
var _focus_visible := false
var _stick_axes := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	if not Engine.is_editor_hint() \
			and not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func _draw() -> void:
	SKIN.draw(self, _hover_close or (_focus_visible and FOCUS_KEY == "close"),
		CLOSE_RECT, text_x)



func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_focus_visible = false
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_set_hover(CLOSE_RECT.has_point(motion.position))
		accept_event()
	elif event is InputEventMouseButton:
		_focus_visible = false
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed \
				and CLOSE_RECT.has_point(mouse.position):
			_trigger_close()
			accept_event()
	elif event is InputEventScreenTouch:
		_focus_visible = false
		var touch := event as InputEventScreenTouch
		if touch.pressed and CLOSE_RECT.has_point(touch.position):
			_trigger_close()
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
		KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_focus_visible = true
			_trigger_close()
		KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_TAB:
			_focus_visible = true
			_hover_close = false
			Audio.play_sfx(3)
			queue_redraw()
		_:
			return false
	return true


func _handle_joypad_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_A, JOY_BUTTON_B:
			_focus_visible = true
			_trigger_close()
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, \
				JOY_BUTTON_DPAD_DOWN:
			_focus_visible = true
			_hover_close = false
			Audio.play_sfx(3)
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
	if motion.axis_value != 0.0:
		_focus_visible = true
		_hover_close = false
		queue_redraw()
	return true


func _trigger_close() -> void:
	Audio.play_sfx(2)
	close_requested.emit()


func _on_language_changed(_language: String) -> void:
	queue_redraw()


func _set_hover(value: bool) -> void:
	if value == _hover_close:
		return
	_hover_close = value
	if value:
		Audio.play_sfx(3)
	queue_redraw()