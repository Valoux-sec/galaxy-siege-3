class_name RetroButton
extends Control
## Bouton retro-gaming HD unifié
##
## Variantes : PRIMARY (cyan), SECONDARY (magenta), ACCENT (ambre), GHOST (transparent), DANGER (rouge)
## États : normal, hovered, pressed, focused, disabled
## Navigation clavier : Enter/Espace pour activer

const DESIGN := preload("res://scripts/ui/design_system.gd")

@export var text: String = "BUTTON"
@export var variant: int = 0  # DesignSystem.ButtonVariant
@export var size: int = 1     # DesignSystem.ButtonSize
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
	
	# Animation fluide
	set_process(true)


func _process(delta: float) -> void:
	var target := 1.0 if (_hovered or _focused or _pressed_visual) else 0.0
	_anim_progress = lerp(_anim_progress, target, delta * 12.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if disabled:
		return
	
	if event is InputEventMouseMotion:
		var was_hovered := _hovered
		_hovered = get_rect().has_point(event.position)
		if _hovered != was_hovered:
			if _hovered:
				Audio.play_sfx(3)  # hover sound
			queue_redraw()
	
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			_pressed_visual = true
			grab_focus()
			Audio.play_sfx(2)  # click sound
			queue_redraw()
		else:
			if _pressed_visual:
				_pressed_visual = false
				if get_rect().has_point(event.position):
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
	
	elif event is InputEventFocus:
		_focused = event.is_focused()
		queue_redraw()


func _emit_action() -> void:
	if disabled:
		return
	if toggle_mode:
		pressed = not pressed
		toggled.emit(pressed)
	pressed_signal.emit()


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


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var font := DesignSystem.get_font()
	
	# Calculer couleurs selon état
	var (bg, border, txt_col) := _get_colors()
	
	# Fond
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	
	# Bordure 1px
	draw_rect(Rect2(Vector2.ZERO, size), border, false, DESIGN.BORDER_WIDTH)
	
	# Coin accents animés (4px)
	var accent_alpha := 0.6 + 0.4 * _anim_progress
	var accent_col := _get_accent_color()
	accent_col.a = accent_alpha
	var accent_size := 5.0
	
	if _hovered or _focused or _pressed_visual:
		draw_rect(Rect2(Vector2.ZERO, Vector2(5, 5)), Color(accent_col.r, accent_col.g, accent_col.b, accent_alpha))
		draw_rect(Rect2(Vector2(size.x - 5, 0), Vector2(5, 5)), Color(accent_col.r, accent_col.g, accent_col.b, accent_alpha))
		draw_rect(Rect2(Vector2(0, size.y - 5), Vector2(5, 5)), Color(accent_col.r, accent_col.g, accent_col.b, accent_alpha))
		draw_rect(Rect2(size - Vector2(5, 5), Vector2(5, 5)), Color(accent_col.r, accent_col.g, accent_col.b, accent_alpha))
	
	# Texte centré
	if font != null and not text.is_empty():
		var font_size := DESIGN.FONT_NORMAL
		if size == 0:  # SMALL
			font_size = DESIGN.FONT_SMALL
		elif size == 2:  # LARGE
			font_size = DESIGN.FONT_LARGE
		
		var str_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2(
			(size.x - str_size.x) / 2.0,
			(size.y + font_size * 0.35) / 2.0
		)
		
		# Ombre légère pour lisibilité
		draw_string(DesignSystem.get_font(), pos + Vector2(1, 1), text, Color(0, 0, 0, 0.5), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(DesignSystem.get_font(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, txt_col)


func _get_colors() -> Array:
	if disabled:
		return [Color("#080810"), DESIGN.BORDER_DIM, DESIGN.FG_MUTED]
	
	var base_bg := DESIGN.BG_PANEL
	var base_border := DESIGN.BORDER_DIM
	var base_text := DESIGN.FG_TEXT
	
	match variant:
		0: # PRIMARY - Cyan
			var bg := Color("#002218")
			var border := DESIGN.BORDER_COLOR
			var txt := DESIGN.FG_TEXT
			if _hovered or _focused:
				base_bg = Color("#004433")
				base_border = DESIGN.FG_PRIMARY
				base_text = DESIGN.FG_ACCENT
			elif pressed:
				base_bg = Color("#001108")
			return [base_bg, base_border, base_text]
		
		1: # SECONDARY - Magenta
			var bg := Color("#180022")
			var border := DESIGN.FG_SECONDARY
			var txt := DESIGN.FG_TEXT
			if _hovered or _focused:
				base_bg = Color("#330044")
				base_border = DESIGN.FG_SECONDARY
				base_text = DESIGN.FG_ACCENT
			elif pressed:
				base_bg = Color("#080011")
			return [base_bg, base_border, base_text]
		
		2: # ACCENT - Ambre
			var bg := Color("#1a1500")
			var border := Color("#665500")
			var txt := DESIGN.FG_ACCENT
			if _hovered or _focused:
				base_bg = Color("#443300")
				base_border = DESIGN.FG_ACCENT
			return [base_bg, base_border, base_text]
		
		3: # GHOST
			var bg := DESIGN.BG_PANEL
			var border := DESIGN.BORDER_DIM
			var txt := DESIGN.FG_TEXT_DIM
			if _hovered or _focused:
				base_bg = DESIGN.BG_PANEL_HOVER
				base_border = DESIGN.FG_SECONDARY
				base_text = DESIGN.FG_PRIMARY
			return [base_bg, base_border, base_text]
		
		4: # DANGER - Rouge
			var bg := Color("#1a0008")
			var border := Color("#661122")
			var txt := DESIGN.FG_TEXT
			if _hovered or _focused:
				base_bg = Color("#440022")
				base_border = DESIGN.FG_DANGER
				base_text = DESIGN.FG_ACCENT
			elif pressed:
				base_bg = Color("#080004")
			return [base_bg, base_border, base_text]
	
	return [DESIGN.BG_PANEL, DESIGN.BORDER_DIM, DESIGN.FG_TEXT]


func _get_accent_color() -> Color:
	match variant:
		0: return DESIGN.FG_PRIMARY      # Cyan
		1: return DESIGN.FG_SECONDARY    # Magenta
		2: return DESIGN.FG_ACCENT       # Ambre
		3: return DESIGN.FG_SECONDARY    # Magenta
		4: return DESIGN.FG_DANGER       # Rouge
	return DESIGN.FG_PRIMARY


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


func set_variant(new_variant: int) -> void:
	if variant != new_variant:
		variant = new_variant
		queue_redraw()


func set_size_enum(new_size: int) -> void:
	if size != new_size:
		size = new_size
		queue_redraw()


func get_minimum_size() -> Vector2:
	var w := DESIGN.BUTTON_PADDING_X * 2
	if text != "":
		var font := DesignSystem.get_font()
		if font != null:
			w += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_NORMAL).x
	return Vector2(max(w, 80.0), DESIGN.BUTTON_HEIGHT)