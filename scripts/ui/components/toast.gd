class_name RetroToast
extends Control
## Toast/Notification retro-gaming HD
##
## Apparaît en bas de l'écran, glisse depuis le bas, reste 3s, puis fondu.
## Types : INFO (cyan), SUCCESS (vert), WARNING (ambre), ERROR (rouge)

const DESIGN := preload("res://scripts/ui/design_system.gd")
const LAYER_NAME := "RetroToastLayer"

signal dismissed

enum ToastType { INFO, SUCCESS, WARNING, ERROR }

@export var message: String = ""
@export var toast_type: int = 0
@export var duration: float = 3.0
@export var action_text: String = ""
@export var action_callback: Callable = Callable()

var _phase := 0  # 0=entering, 1=visible, 2=exiting
var _timer := 0.0
var _slide_offset := 100.0
var _alpha := 0.0
var _action_hovered := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)
	_slide_offset = 100.0
	_alpha = 0.0
	_phase = 0
	visible = false


func _process(delta: float) -> void:
	match _phase:
		0:  # Entrée (slide up + fade in)
			_timer += delta
			var enter := minf(1.0, _timer / 0.4)
			enter = 1.0 - pow(1.0 - enter, 3.0)
			_slide_offset = lerpf(100.0, 0.0, enter)
			_alpha = enter
			if _timer >= 0.4:
				_phase = 1
				_timer = 0.0
		1:  # Visible
			_timer += delta
			_alpha = 1.0
			if _timer >= duration:
				_phase = 2
				_timer = 0.0
		2:  # Sortie (fade out)
			_timer += delta
			var exit := minf(1.0, _timer / 0.3)
			_alpha = 1.0 - exit
			if _timer >= 0.3:
				dismissed.emit()
				queue_free()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if not action_text.is_empty() and action_callback.is_valid():
			_action_hovered = _get_action_rect().has_point(event.position)
			queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if _get_action_rect().has_point(event.position) and action_callback.is_valid():
				action_callback.call()
				_phase = 2
				_timer = 0.0
				queue_redraw()


func _get_action_rect() -> Rect2:
	if action_text.is_empty() or not action_callback.is_valid():
		return Rect2(-100, -100, 0, 0)
	var font := DesignSystem.get_font()
	if font == null:
		return Rect2(-100, -100, 0, 0)
	var text_size := font.get_string_size(action_text, HORIZONTAL_ALIGNMENT_LEFT, -1, DESIGN.FONT_SMALL)
	var btn_w := text_size.x + 24.0
	var btn_h := 20.0
	return Rect2((size.x - btn_w) / 2.0, size.y - btn_h - 8.0, btn_w, btn_h)


func _draw() -> void:
	if _alpha <= 0.0:
		return

	var rect := Rect2(Vector2(20, size.y - 70 - _slide_offset), Vector2(size.x - 40, 60))

	var colors := _get_type_colors()
	var bg: Color = colors[0]
	var border: Color = colors[1]
	var accent: Color = colors[2]

	var draw_bg := Color(bg.r, bg.g, bg.b, bg.a * _alpha)
	var draw_border := Color(border.r, border.g, border.b, border.a * _alpha)
	draw_rect(rect, draw_bg)
	draw_rect(rect, draw_border, false, DESIGN.BORDER_WIDTH)

	# Barre d'accent à gauche
	var accent_rect := Rect2(rect.position, Vector2(4.0, rect.size.y))
	draw_rect(accent_rect, Color(accent.r, accent.g, accent.b, _alpha))

	# Icône + message
	var font := DesignSystem.get_font()
	if font != null:
		var text_pos := Vector2(rect.position.x + 52, rect.position.y + 14)
		var text_col := Color(DESIGN.FG_TEXT.r, DESIGN.FG_TEXT.g, DESIGN.FG_TEXT.b, _alpha)
		draw_string(font, text_pos, message, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 60,
			DESIGN.FONT_NORMAL, text_col)

	# Bouton d'action
	if not action_text.is_empty() and action_callback.is_valid():
		var action_rect := _get_action_rect()
		var btn_alpha := _alpha * (1.0 if _action_hovered else 0.7)
		var btn_col := Color(accent.r, accent.g, accent.b, btn_alpha)
		draw_rect(action_rect, Color(accent.r, accent.g, accent.b, 0.2 * btn_alpha))
		draw_rect(action_rect, btn_col, false, DESIGN.BORDER_WIDTH)
		if font != null:
			var btn_pos := action_rect.position + Vector2(
				(action_rect.size.x - font.get_string_size(action_text, HORIZONTAL_ALIGNMENT_LEFT,
					-1, DESIGN.FONT_SMALL).x) / 2.0,
				(action_rect.size.y + DESIGN.FONT_SMALL * 0.35) / 2.0)
			draw_string(font, btn_pos, action_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				DESIGN.FONT_SMALL, btn_col)


func _get_type_colors() -> Array:
	match toast_type:
		1:  # SUCCESS - Vert
			return [Color("#002211"), Color("#004422"), Color("#00ff44")]
		2:  # WARNING - Ambre
			return [Color("#221a00"), Color("#554400"), Color("#ffcc00")]
		3:  # ERROR - Rouge
			return [Color("#220008"), Color("#441111"), Color("#ff2244")]
	# INFO - Cyan
	return [Color("#001822"), Color("#003344"), Color("#00ffe1")]


# --- API statique -------------------------------------------------------------

static func spawn(message: String, toast_type: int = 0, duration: float = 3.0,
		action_text: String = "", action: Callable = Callable()) -> RetroToast:
	## Affiche un toast au-dessus de la scène courante. Les fonctions statiques
	## n'ont pas de `get_viewport()` : on passe par l'arbre principal.
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null

	var layer := tree.root.get_node_or_null(LAYER_NAME) as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = LAYER_NAME
		layer.layer = 1000
		tree.root.add_child(layer)

	var toast := RetroToast.new()
	toast.message = message
	toast.toast_type = toast_type
	toast.duration = duration
	toast.action_text = action_text
	toast.action_callback = action
	toast.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(toast)
	toast.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast.visible = true
	return toast


static func info(message: String, duration: float = 3.0) -> RetroToast:
	return spawn(message, ToastType.INFO, duration)


static func success(message: String, duration: float = 3.0) -> RetroToast:
	return spawn(message, ToastType.SUCCESS, duration)


static func warning(message: String, duration: float = 4.0) -> RetroToast:
	return spawn(message, ToastType.WARNING, duration)


static func error(message: String, duration: float = 5.0) -> RetroToast:
	return spawn(message, ToastType.ERROR, duration)
