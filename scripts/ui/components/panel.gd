class_name RetroPanel
extends Control
## Panneau retro-gaming HD unifié
##
## Variantes : DEFAULT, HIGHLIGHTED, FOCUSED, ERROR
## Coins vifs avec accents aux 4 coins

const DESIGN := preload("res://scripts/ui/design_system.gd")

@export var title: String = ""
@export var variant: int = 0  # 0=DEFAULT, 1=HIGHLIGHTED, 2=FOCUSED, 3=ERROR
@export var show_corners: bool = true
@export var padding: float = DESIGN.PANEL_PADDING
@export var content_margin: float = 8.0

var _hovered := false
var _focused := false
var _anim_progress := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_ALL
	set_process(true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER:
			_focused = true
			queue_redraw()
		NOTIFICATION_FOCUS_EXIT:
			_focused = false
			queue_redraw()


func _process(delta: float) -> void:
	var target := 1.0 if (_hovered or _focused) else 0.0
	_anim_progress = lerpf(_anim_progress, target, delta * 10.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hovered = Rect2(Vector2.ZERO, size).has_point(event.position)
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var font := DesignSystem.get_font()
	var colors := _get_colors()
	var bg: Color = colors[0]
	var border: Color = colors[1]
	var accent: Color = colors[2]

	draw_rect(rect, bg)
	draw_rect(rect, border, false, DESIGN.BORDER_WIDTH)

	# Coins d'accent avec animation
	if show_corners:
		var corner_size := 6.0
		var corner_col := Color(accent.r, accent.g, accent.b, 0.4 + 0.6 * _anim_progress)
		draw_rect(Rect2(Vector2.ZERO, Vector2(corner_size, corner_size)), corner_col)
		draw_rect(Rect2(Vector2(size.x - corner_size, 0), Vector2(corner_size, corner_size)), corner_col)
		draw_rect(Rect2(Vector2(0, size.y - corner_size), Vector2(corner_size, corner_size)), corner_col)
		draw_rect(Rect2(size - Vector2(corner_size, corner_size), Vector2(corner_size, corner_size)), corner_col)

	# Titre
	if not title.is_empty() and font != null:
		var title_pos := Vector2(DESIGN.PANEL_PADDING, DESIGN.PANEL_PADDING + DESIGN.FONT_MEDIUM * 0.35)
		draw_string(font, title_pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_MEDIUM, DESIGN.FG_ACCENT)


func _get_colors() -> Array:
	match variant:
		1:  # HIGHLIGHTED
			return [DESIGN.BG_PANEL_HOVER, DESIGN.FG_SECONDARY, DESIGN.FG_SECONDARY]
		2:  # FOCUSED
			return [Color("#121a2e"), DESIGN.FG_PRIMARY, DESIGN.FG_PRIMARY]
		3:  # ERROR
			return [Color("#1a0808"), DESIGN.FG_DANGER, DESIGN.FG_DANGER]
	return [DESIGN.BG_PANEL, DESIGN.BORDER_DIM, DESIGN.FG_ACCENT]


func get_content_rect() -> Rect2:
	return Rect2(
		Vector2(DESIGN.PANEL_PADDING, DESIGN.PANEL_PADDING + DESIGN.FONT_MEDIUM + 8),
		size - Vector2(DESIGN.PANEL_PADDING * 2, DESIGN.PANEL_PADDING * 2 + DESIGN.FONT_MEDIUM + 8)
	)


func set_title(new_title: String) -> void:
	if title != new_title:
		title = new_title
		queue_redraw()


func set_variant(new_variant: int) -> void:
	if variant != new_variant:
		variant = new_variant
		queue_redraw()
