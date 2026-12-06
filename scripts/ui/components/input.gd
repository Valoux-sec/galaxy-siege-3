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
	
	if input_type == InputType.SLIDER:
		_float_value = clampf(initial_float, min_value, max_value)
	else:
		_text = initial_value
	
	custom_minimum_size = Vector2(200, 36)
	if input_type == InputType.TOGGLE:
		custom_minimum_size = Vector2(60, 36)


func _process(delta: float) -> void:
	_cursor_timer += delta
	if _cursor_timer >= 0.5:
		_show_cursor = not _show_cursor
		_cursor_timer = 0.0
		if _editing:
			queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	
	if event is InputEventMouseMotion:
		var was_hovered := _hovered
		_hovered = get_rect().has_point(event.position)
		if _hovered != was_hovered:
			queue_redraw()
	
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		
		if input_type == InputType.TOGGLE:
			if event.pressed and get_rect().has_point(event.position):
				_set_float_value(1.0 - _float_value)
				Audio.play_sfx(2)
				queue_redraw()
			return
		
		if event.pressed:
			if get_rect().has_point(event.position):
				if input_type == InputType.TEXT:
					_editing = true
					grab_focus()
				elif input_type == InputType.SLIDER:
					_drag_active = true
					_update_from_mouse(event.position)
				Audio.play_sfx(2)
				queue_redraw()
		else:
			if _drag_active:
				_drag_active = false
				queue_redraw()
	
	elif event is InputEventMouseMotion:
		if _drag_active and input_type == InputType.SLIDER:
			_update_from_mouse(event.position)
			queue_redraw()
	
	elif event is InputEventKey:
		if not _editing:
			if event.pressed and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
				if input_type == InputType.TOGGLE:
					_set_float_value(1.0 - _float_value)
					Audio.play_sfx(2)
					queue_redraw()
			return
		
		if event.pressed:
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
					if _text.length() > 0:
						_text = _text.left(_text.length() - 1)
						value_changed.emit(_text)
				KEY_LEFT:
					if input_type == InputType.SLIDER:
						_set_float_value(_float_value - step)
				KEY_RIGHT:
					if input_type == InputType.SLIDER:
						_set_float_value(_float_value + step)
				KEY_UP:
					if input_type == InputType.SLIDER:
						_set_float_value(_float_value + step)
				KEY_DOWN:
					if input_type == InputType.SLIDER:
						_set_float_value(_float_value - step)
		
		if event is InputEventKey and _editing and event.unicode != 0 and event.pressed:
			var char := char(event.unicode)
			if char.is_printable():
				_text += char
				value_changed.emit(_text)
				queue_redraw()
	
	elif event is InputEventFocus:
		_focused = event.is_focused()
		if not _focused:
			_editing = false
		queue_redraw()
	
	elif event is InputEventScreenTouch:
		if input_type == InputType.TOGGLE:
			if event.pressed and get_rect().has_point(event.position):
				_set_float_value(1.0 - _float_value)
				Audio.play_sfx(2)
				queue_redraw()
		elif event.pressed:
			if get_rect().has_point(event.position):
				if input_type == InputType.TEXT:
					_editing = true
					grab_focus()
				elif input_type == InputType.SLIDER:
					_drag_active = true
					_update_from_mouse(event.position)
				Audio.play_sfx(2)
				queue_redraw()
		else:
			if _drag_active:
				_drag_active = false
				queue_redraw()
	
	elif event is InputEventScreenDrag:
		if _drag_active and input_type == InputType.SLIDER:
			_update_from_mouse(event.position)
			queue_redraw()


func _update_from_mouse(pos: Vector2) -> void:
	if input_type != InputType.SLIDER:
		return
	var track_rect := _get_track_rect()
	var local_x := clampf(pos.x - track_rect.position.x, 0.0, track_rect.size.x)
	var ratio := local_x / track_rect.size.x
	_set_float_value(lerpf(min_value, max_value, ratio))


func _get_track_rect() -> Rect2:
	if input_type == InputType.TOGGLE:
		return Rect2(4, 8, size.x - 36, 20)
	return Rect2(Vector2(4, size.y / 2.0 - 2.0), Vector2(size.x - 8, 4.0))


func _set_float_value(val: float) -> void:
	var old := _float_value
	_float_value = clampf(val, min_value, max_value)
	if abs(_float_value - old) > 0.001:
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
	# Fond
	var bg := _focused ? DESIGN.BG_PANEL_HOVER : (_hovered ? DESIGN.BG_PANEL_HOVER : DESIGN.BG_PANEL)
	var border := _focused ? DESIGN.FG_PRIMARY : (_hovered ? DESIGN.FG_SECONDARY : DESIGN.BORDER_DIM)
	
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	draw_rect(Rect2(Vector2.ZERO, size), border, false, DESIGN.BORDER_WIDTH)
	
	# Coins
	if _focused or _hovered:
		var accent := DESIGN.FG_PRIMARY if _focused else DESIGN.FG_SECONDARY
		var a := 0.6
		draw_rect(Rect2(Vector2.ZERO, Vector2(4, 4)), Color(accent.r, accent.g, accent.b, a))
		draw_rect(Rect2(Vector2(size.x - 4, 0), Vector2(4, 4)), Color(accent.r, accent.g, accent.b, a))
		draw_rect(Rect2(Vector2(0, size.y - 4), Vector2(4, 4)), Color(accent.r, accent.g, accent.b, a))
		draw_rect(Rect2(size - Vector2(4, 4), Vector2(4, 4)), Color(accent.r, accent.g, accent.b, a))
	
	# Label
	if not label.is_empty() and DesignSystem.get_font() != null:
		draw_string(DesignSystem.get_font(), Vector2(8, 14), label, DESIGN.FG_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL)
	
	# Texte ou placeholder
	var display_text := _text if _text != "" else placeholder
	var text_color := DESIGN.FG_TEXT if _text != "" else DESIGN.FG_MUTED
	if _editing:
		text_color = DESIGN.FG_ACCENT
	
	if font != null:
		var text_pos := Vector2(8, size.y / 2.0 + DESIGN.FONT_NORMAL * 0.35)
		draw_string(font, text_pos, display_text, text_color, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, DESIGN.FONT_NORMAL)
	
	# Curseur clignotant
	if _editing and _show_cursor and font != null:
		var cursor_x := 8 + font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_NORMAL).x + 2
		draw_line(Vector2(cursor_x, 8), Vector2(cursor_x, size.y - 8), DESIGN.FG_ACCENT, 1.5)


func _draw_slider(rect: Rect2, font: Font) -> void:
	# Label
	if not label.is_empty() and font != null:
		draw_string(font, Vector2(4, 12), label, DESIGN.FG_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL)
	
	# Track
	var track_rect := _get_track_rect()
	var track_bg := _hovered or _focused ? DESIGN.BG_PANEL_HOVER : DESIGN.BG_PANEL
	draw_rect(track_rect, track_bg)
	draw_rect(track_rect, DESIGN.BORDER_DIM, false, DESIGN.BORDER_WIDTH)
	
	# Fill
	var ratio := (_float_value - min_value) / max(max_value - min_value, 0.001)
	var fill_rect := Rect2(track_rect.position, Vector2(track_rect.size.x * ratio, track_rect.size.y))
	var fill_color := _focused ? DESIGN.FG_PRIMARY : (_hovered ? DESIGN.FG_SECONDARY : DESIGN.FG_ACCENT)
	draw_rect(fill_rect, fill_color)
	
	# Handle (poignée)
	var handle_x := track_rect.position.x + track_rect.size.x * ratio
	var handle_rect := Rect2(Vector2(handle_x - 8, track_rect.position.y - 4), Vector2(16, track_rect.size.y + 8))
	var handle_bg := _focused or _hovered ? DESIGN.FG_PRIMARY : DESIGN.FG_ACCENT
	draw_rect(handle_rect, handle_bg)
	draw_rect(handle_rect, DESIGN.FG_TEXT, false, 1.0)
	
	# Valeur
	if show_value and font != null:
		var val_text := str(int(_float_value)) if step >= 1.0 else str(_float_value)
		var val_pos := Vector2(size.x - 8 - font.get_string_size(val_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL).x, 14)
		draw_string(font, val_pos, val_text, DESIGN.FG_TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, -1, DESIGN.FONT_SMALL)


func _draw_toggle(rect: Rect2, font: Font) -> void:
	# Label
	if not label.is_empty() and font != null:
		draw_string(font, Vector2(4, 18), label, DESIGN.FG_TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL)
	
	# Track
	var track_rect := _get_track_rect()
	var track_bg := _float_value > 0.5 ? DESIGN.FG_PRIMARY : (_hovered or _focused ? DESIGN.BG_PANEL_HOVER : DESIGN.BG_PANEL)
	var track_border := _focused ? DESIGN.FG_PRIMARY : (_hovered ? DESIGN.FG_SECONDARY : DESIGN.BORDER_DIM)
	
	draw_rect(track_rect, track_bg)
	draw_rect(track_rect, track_border, false, DESIGN.BORDER_WIDTH)
	
	# Knob
	var knob_x := track_rect.position.x + (_float_value > 0.5 ? track_rect.size.x - 20 : 4)
	var knob_rect := Rect2(Vector2(knob_x, track_rect.position.y + 2), Vector2(18, track_rect.size.y - 4))
	var knob_color := DESIGN.FG_TEXT
	draw_rect(knob_rect, knob_color)
	draw_rect(knob_rect, DESIGN.BORDER_DIM, false, 1.0)
	
	# Label ON/OFF
	if font != null:
		var state_text := "ON" if _float_value > 0.5 else "OFF"
		var state_col := _float_value > 0.5 ? DESIGN.FG_PRIMARY : DESIGN.FG_MUTED
		var state_pos := Vector2(knob_rect.position.x + (knob_rect.size.x - font.get_string_size(state_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL).x) / 2.0, 
			track_rect.position.y + track_rect.size.y / 2.0 + DESIGN.FONT_SMALL * 0.35)
		draw_string(font, state_pos, state_text, state_col, HORIZONTAL_ALIGNMENT_CENTER, -1, DESIGN.FONT_SMALL)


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
		_float_value = clampf(float(val), min_value, max_value)
	queue_redraw()


func set_disabled(is_disabled: bool) -> void:
	if disabled != is_disabled:
		disabled = is_disabled
		if disabled:
			release_focus()
		queue_redraw()