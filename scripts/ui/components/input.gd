class_name RetroInput
extends Control
## Champ de saisie / Slider / Toggle retro-gaming HD
##
## Types : TEXT (champ texte), SLIDER (curseur), TOGGLE (interrupteur)

const DESIGN := preload("res://scripts/ui/design_system.gd")

enum InputType { TEXT, SLIDER, TOGGLE }

@export var input_type: int = 0
@export var label: String = ""
@export var placeholder: String = ""
@export var min_value: float = 0.0
@export var max_value: float = 1.0
@export var step: float = 0.01
@export var initial_value: String = ""
@export var initial_float: float = 0.0
@export var disabled: bool = false
@export var show_value: bool = true

signal value_changed(new_value: Variant)
signal text_submitted(text: String)

var _hovered := false
var _focused := false
var _editing := false
var _text := ""
var _float_value := 0.0
var _drag_active := false
var _cursor_timer := 0.0
var _show_cursor := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	set_process(true)

	if input_type == InputType.SLIDER or input_type == InputType.TOGGLE:
		_float_value = clampf(initial_float, min_value, max_value)
	else:
		_text = initial_value

	if input_type == InputType.TOGGLE:
		custom_minimum_size = Vector2(60, 36)
	else:
		custom_minimum_size = Vector2(200, 36)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER:
			_focused = true
			queue_redraw()
		NOTIFICATION_FOCUS_EXIT:
			_focused = false
			_editing = false
			_drag_active = false
			queue_redraw()


func _process(delta: float) -> void:
	if not _editing:
		return
	_cursor_timer += delta
	if _cursor_timer >= 0.5:
		_cursor_timer = 0.0
		_show_cursor = not _show_cursor
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return

	if event is InputEventMouseMotion:
		_on_pointer_motion(event.position)
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			_on_pointer_press(event.position)
		else:
			_on_pointer_release()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_on_pointer_press(event.position)
		else:
			_on_pointer_release()
	elif event is InputEventScreenDrag:
		_on_pointer_motion(event.position)
	elif event is InputEventKey:
		_on_key(event)


func _on_pointer_motion(pos: Vector2) -> void:
	var was_hovered := _hovered
	_hovered = Rect2(Vector2.ZERO, size).has_point(pos)
	if _drag_active and input_type == InputType.SLIDER:
		_update_from_mouse(pos)
	if _hovered != was_hovered or _drag_active:
		queue_redraw()


func _on_pointer_press(pos: Vector2) -> void:
	if not Rect2(Vector2.ZERO, size).has_point(pos):
		return
	grab_focus()
	if input_type == InputType.TOGGLE:
		_set_float_value(1.0 - _float_value)
	elif input_type == InputType.SLIDER:
		_drag_active = true
		_update_from_mouse(pos)
	else:
		_editing = true
	Audio.play_sfx(2)
	queue_redraw()


func _on_pointer_release() -> void:
	if _drag_active:
		_drag_active = false
		queue_redraw()


func _on_key(event: InputEventKey) -> void:
	if not event.pressed:
		return

	if not _editing:
		if event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			if input_type == InputType.TOGGLE:
				_set_float_value(1.0 - _float_value)
				Audio.play_sfx(2)
				queue_redraw()
			else:
				_editing = true
			return
		if input_type == InputType.SLIDER:
			match event.keycode:
				KEY_LEFT, KEY_DOWN:
					_set_float_value(_float_value - step)
				KEY_RIGHT, KEY_UP:
					_set_float_value(_float_value + step)
		return

	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_editing = false
			release_focus()
			text_submitted.emit(_text)
			Audio.play_sfx(2)
		KEY_ESCAPE:
			_editing = false
			release_focus()
		KEY_BACKSPACE:
			if not _text.is_empty():
				_text = _text.left(_text.length() - 1)
				value_changed.emit(_text)
		_:
			# Caractères imprimables uniquement (pas de contrôle ni de DEL).
			if event.unicode >= 32 and event.unicode != 127:
				_text += char(event.unicode)
				value_changed.emit(_text)
	queue_redraw()


func _update_from_mouse(pos: Vector2) -> void:
	if input_type != InputType.SLIDER:
		return
	var track_rect := _get_track_rect()
	var local_x := clampf(pos.x - track_rect.position.x, 0.0, track_rect.size.x)
	var ratio := local_x / maxf(track_rect.size.x, 0.001)
	_set_float_value(lerpf(min_value, max_value, ratio))


func _get_track_rect() -> Rect2:
	if input_type == InputType.TOGGLE:
		return Rect2(Vector2(4, 8), Vector2(size.x - 36, 20))
	return Rect2(Vector2(4, size.y / 2.0 - 2.0), Vector2(size.x - 8, 4.0))


func _set_float_value(val: float) -> void:
	var old := _float_value
	_float_value = clampf(val, min_value, max_value)
	if absf(_float_value - old) > 0.001:
		value_changed.emit(_float_value)


func get_value() -> Variant:
	if input_type == InputType.TEXT:
		return _text
	elif input_type == InputType.SLIDER:
		return _float_value
	return _float_value > 0.5


func set_value(val: Variant) -> void:
	if input_type == InputType.TEXT:
		_text = str(val)
	else:
		_set_float_value(float(val))
	queue_redraw()


func set_disabled(is_disabled: bool) -> void:
	if disabled != is_disabled:
		disabled = is_disabled
		if disabled:
			release_focus()
			_editing = false
			_drag_active = false
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var font := DesignSystem.get_font()

	match input_type:
		InputType.TEXT:
			_draw_text_field(rect, font)
		InputType.SLIDER:
			_draw_slider(rect, font)
		InputType.TOGGLE:
			_draw_toggle(rect, font)


func _draw_text_field(rect: Rect2, font: Font) -> void:
	var bg := DESIGN.BG_PANEL_HOVER if (_focused or _hovered) else DESIGN.BG_PANEL
	var border := DESIGN.FG_PRIMARY if _focused else (DESIGN.FG_SECONDARY if _hovered else DESIGN.BORDER_DIM)

	draw_rect(rect, bg)
	draw_rect(rect, border, false, DESIGN.BORDER_WIDTH)

	# Coins
	if _focused or _hovered:
		var accent := DESIGN.FG_PRIMARY if _focused else DESIGN.FG_SECONDARY
		var accent_col := Color(accent.r, accent.g, accent.b, 0.6)
		draw_rect(Rect2(Vector2.ZERO, Vector2(4, 4)), accent_col)
		draw_rect(Rect2(Vector2(size.x - 4, 0), Vector2(4, 4)), accent_col)
		draw_rect(Rect2(Vector2(0, size.y - 4), Vector2(4, 4)), accent_col)
		draw_rect(Rect2(size - Vector2(4, 4), Vector2(4, 4)), accent_col)

	if font == null:
		return

	if not label.is_empty():
		draw_string(font, Vector2(8, 14), label, HORIZONTAL_ALIGNMENT_LEFT, -1,
			DESIGN.FONT_SMALL, DESIGN.FG_TEXT_DIM)

	# Texte ou placeholder
	var display_text := _text if not _text.is_empty() else placeholder
	var text_color := DESIGN.FG_TEXT if not _text.is_empty() else DESIGN.FG_MUTED
	if _editing:
		text_color = DESIGN.FG_ACCENT

	var text_pos := Vector2(8, size.y / 2.0 + DESIGN.FONT_NORMAL * 0.35)
	draw_string(font, text_pos, display_text, HORIZONTAL_ALIGNMENT_LEFT,
		size.x - 16, DESIGN.FONT_NORMAL, text_color)

	# Curseur clignotant
	if _editing and _show_cursor:
		var cursor_x := 8 + font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			DESIGN.FONT_NORMAL).x + 2
		draw_line(Vector2(cursor_x, 8), Vector2(cursor_x, size.y - 8), DESIGN.FG_ACCENT, 1.5)


func _draw_slider(rect: Rect2, font: Font) -> void:
	if font != null and not label.is_empty():
		draw_string(font, Vector2(4, 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1,
			DESIGN.FONT_SMALL, DESIGN.FG_TEXT_DIM)

	var track_rect := _get_track_rect()
	var track_bg := DESIGN.BG_PANEL_HOVER if (_hovered or _focused) else DESIGN.BG_PANEL
	draw_rect(track_rect, track_bg)
	draw_rect(track_rect, DESIGN.BORDER_DIM, false, DESIGN.BORDER_WIDTH)

	var ratio := (_float_value - min_value) / maxf(max_value - min_value, 0.001)
	var fill_rect := Rect2(track_rect.position, Vector2(track_rect.size.x * ratio, track_rect.size.y))
	var fill_color := DESIGN.FG_PRIMARY if _focused else (DESIGN.FG_SECONDARY if _hovered else DESIGN.FG_ACCENT)
	draw_rect(fill_rect, fill_color)

	# Poignée
	var handle_x := track_rect.position.x + track_rect.size.x * ratio
	var handle_rect := Rect2(Vector2(handle_x - 8, track_rect.position.y - 4),
		Vector2(16, track_rect.size.y + 8))
	var handle_bg := DESIGN.FG_PRIMARY if (_focused or _hovered) else DESIGN.FG_ACCENT
	draw_rect(handle_rect, handle_bg)
	draw_rect(handle_rect, DESIGN.FG_TEXT, false, 1.0)

	if show_value and font != null:
		var val_text := str(int(_float_value)) if step >= 1.0 else str(_float_value)
		var val_pos := Vector2(size.x - 8 - font.get_string_size(val_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL).x, 14)
		draw_string(font, val_pos, val_text, HORIZONTAL_ALIGNMENT_RIGHT, -1,
			DESIGN.FONT_SMALL, DESIGN.FG_TEXT_DIM)


func _draw_toggle(rect: Rect2, font: Font) -> void:
	if font != null and not label.is_empty():
		draw_string(font, Vector2(4, 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1,
			DESIGN.FONT_SMALL, DESIGN.FG_TEXT_DIM)

	var track_rect := _get_track_rect()
	var track_bg := DESIGN.FG_PRIMARY if _float_value > 0.5 else (DESIGN.BG_PANEL_HOVER if (_hovered or _focused) else DESIGN.BG_PANEL)
	var track_border := DESIGN.FG_PRIMARY if _focused else (DESIGN.FG_SECONDARY if _hovered else DESIGN.BORDER_DIM)

	draw_rect(track_rect, track_bg)
	draw_rect(track_rect, track_border, false, DESIGN.BORDER_WIDTH)

	# Curseur
	var knob_x := track_rect.position.x + ((track_rect.size.x - 20.0) if _float_value > 0.5 else 4.0)
	var knob_rect := Rect2(Vector2(knob_x, track_rect.position.y + 2),
		Vector2(18, track_rect.size.y - 4))
	draw_rect(knob_rect, DESIGN.FG_TEXT)
	draw_rect(knob_rect, DESIGN.BORDER_DIM, false, 1.0)

	# Label ON/OFF
	if font != null:
		var state_text := "ON" if _float_value > 0.5 else "OFF"
		var state_col := DESIGN.FG_PRIMARY if _float_value > 0.5 else DESIGN.FG_MUTED
		var state_pos := Vector2(
			knob_rect.position.x + (knob_rect.size.x - font.get_string_size(state_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL).x) / 2.0,
			track_rect.position.y + track_rect.size.y / 2.0 + DESIGN.FONT_SMALL * 0.35)
		draw_string(font, state_pos, state_text, HORIZONTAL_ALIGNMENT_CENTER, -1,
			DESIGN.FONT_SMALL, state_col)
