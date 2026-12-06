class_name RetroButton
extends Control
## Bouton retro-gaming HD unifié
##
## Variantes : PRIMARY (cyan), SECONDARY (magenta), ACCENT (ambre), GHOST
## (transparent), DANGER (rouge).
## États : normal, survolé, pressé, focus, désactivé.
## Navigation clavier : Entrée/Espace pour activer.

const DESIGN := preload("res://scripts/ui/design_system.gd")

@export var text: String = "BUTTON"
@export var variant: int = 0      # DesignSystem.ButtonVariant
@export var size_enum: int = 1    # DesignSystem.ButtonSize (0=SMALL, 1=NORMAL, 2=LARGE)
@export var disabled: bool = false
@export var toggle_mode: bool = false
@export var pressed: bool = false

signal pressed_signal
signal toggled(is_on: bool)

var _hovered := false
var _focused := false
var _pressed_visual := false
var _anim_progress := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(0, DESIGN.BUTTON_HEIGHT)
	_focused = has_focus()
	set_process(true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER:
			_focused = true
			queue_redraw()
		NOTIFICATION_FOCUS_EXIT:
			_focused = false
			_pressed_visual = false
			queue_redraw()


func _process(delta: float) -> void:
	var target := 1.0 if (_hovered or _focused or _pressed_visual) else 0.0
	_anim_progress = lerpf(_anim_progress, target, delta * 12.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	if event is InputEventMouseMotion:
		var was_hovered := _hovered
		_hovered = Rect2(Vector2.ZERO, size).has_point(event.position)
		if _hovered != was_hovered:
			if _hovered:
				Audio.play_sfx(3)
			queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				_pressed_visual = true
				grab_focus()
				Audio.play_sfx(2)
				queue_redraw()
		elif _pressed_visual:
			_pressed_visual = false
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				_emit_action()
			queue_redraw()
	elif event is InputEventKey:
		if event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			if event.pressed and not event.echo:
				_pressed_visual = true
				Audio.play_sfx(2)
				queue_redraw()
			elif not event.pressed and _pressed_visual:
				_pressed_visual = false
				_emit_action()
				queue_redraw()


func _emit_action() -> void:
	if disabled:
		return
	if toggle_mode:
		pressed = not pressed
		toggled.emit(pressed)
	pressed_signal.emit()


# --- API publique ------------------------------------------------------------

func set_text(new_text: String) -> void:
	if text != new_text:
		text = new_text
		queue_redraw()


func set_disabled(is_disabled: bool) -> void:
	if disabled != is_disabled:
		disabled = is_disabled
		if disabled:
			release_focus()
		queue_redraw()


func set_pressed_state(is_pressed: bool) -> void:
	if toggle_mode and pressed != is_pressed:
		pressed = is_pressed
		queue_redraw()


func set_variant(new_variant: int) -> void:
	if variant != new_variant:
		variant = new_variant
		queue_redraw()


func set_size_enum(new_size: int) -> void:
	if size_enum != new_size:
		size_enum = new_size
		queue_redraw()


func _get_minimum_size() -> Vector2:
	var width := float(DESIGN.BUTTON_PADDING_X * 2)
	var font := DesignSystem.get_font()
	if font != null and not text.is_empty():
		width += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_NORMAL).x
	return Vector2(maxf(width, 80.0), float(DESIGN.BUTTON_HEIGHT))


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var font := DesignSystem.get_font()
	var colors := _get_colors()
	var bg: Color = colors[0]
	var border: Color = colors[1]
	var txt_col: Color = colors[2]

	draw_rect(rect, bg)
	draw_rect(rect, border, false, DESIGN.BORDER_WIDTH)

	# Coins d'accent animés
	var accent_alpha := 0.6 + 0.4 * _anim_progress
	var accent_col := _get_accent_color()
	accent_col.a = accent_alpha
	var accent_size := 5.0
	if _hovered or _focused or _pressed_visual:
		draw_rect(Rect2(Vector2.ZERO, Vector2(accent_size, accent_size)), accent_col)
		draw_rect(Rect2(Vector2(size.x - accent_size, 0), Vector2(accent_size, accent_size)), accent_col)
		draw_rect(Rect2(Vector2(0, size.y - accent_size), Vector2(accent_size, accent_size)), accent_col)
		draw_rect(Rect2(size - Vector2(accent_size, accent_size), Vector2(accent_size, accent_size)), accent_col)

	if font == null or text.is_empty():
		return

	var font_size := DESIGN.FONT_NORMAL
	if size_enum == 0:
		font_size = DESIGN.FONT_SMALL
	elif size_enum == 2:
		font_size = DESIGN.FONT_LARGE

	var str_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((size.x - str_size.x) / 2.0, (size.y + float(font_size) * 0.35) / 2.0)
	draw_string(font, pos + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.5))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, txt_col)


func _get_colors() -> Array:
	if disabled:
		return [Color("#080810"), DESIGN.BORDER_DIM, DESIGN.FG_MUTED]

	var bg := DESIGN.BG_PANEL
	var border := DESIGN.BORDER_DIM
	var text_col := DESIGN.FG_TEXT

	match variant:
		0:  # PRIMARY - Cyan
			bg = Color("#002218")
			border = DESIGN.BORDER_COLOR
			if _hovered or _focused:
				bg = Color("#004433")
				border = DESIGN.FG_PRIMARY
				text_col = DESIGN.FG_ACCENT
			elif pressed:
				bg = Color("#001108")
		1:  # SECONDARY - Magenta
			bg = Color("#180022")
			border = DESIGN.FG_SECONDARY
			if _hovered or _focused:
				bg = Color("#330044")
				text_col = DESIGN.FG_ACCENT
			elif pressed:
				bg = Color("#080011")
		2:  # ACCENT - Ambre
			bg = Color("#1a1500")
			border = Color("#665500")
			text_col = DESIGN.FG_ACCENT
			if _hovered or _focused:
				bg = Color("#443300")
				border = DESIGN.FG_ACCENT
		3:  # GHOST
			bg = DESIGN.BG_PANEL
			text_col = DESIGN.FG_TEXT_DIM
			if _hovered or _focused:
				bg = DESIGN.BG_PANEL_HOVER
				border = DESIGN.FG_SECONDARY
				text_col = DESIGN.FG_PRIMARY
		4:  # DANGER - Rouge
			bg = Color("#1a0008")
			border = Color("#661122")
			if _hovered or _focused:
				bg = Color("#440022")
				border = DESIGN.FG_DANGER
				text_col = DESIGN.FG_ACCENT
			elif pressed:
				bg = Color("#080004")
	return [bg, border, text_col]


func _get_accent_color() -> Color:
	match variant:
		0: return DESIGN.FG_PRIMARY
		1: return DESIGN.FG_SECONDARY
		2: return DESIGN.FG_ACCENT
		3: return DESIGN.FG_SECONDARY
		4: return DESIGN.FG_DANGER
	return DESIGN.FG_PRIMARY
