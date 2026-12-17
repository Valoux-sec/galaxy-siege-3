extends Button
## Bouton d'action natif (Button + Theme) avec icône vectorielle et badge
## dessinés par un enfant ignoré par la souris. Le bouton garde le focus
## clavier, le survol, l'appui et le tactile natifs de Godot.

const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_KIT := preload("res://scripts/ux/ux_kit.gd")

var icon_kind := ""
var badge_text := ""
var accent := Color("#00ffe1")
var _decor: Control = null
var _base_font_size := 0


func _ready() -> void:
	theme = UX_THEME.build()
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ensure_decor()
	if not resized.is_connected(_layout_decor):
		resized.connect(_layout_decor)
	_layout_decor()


func setup(kind: String, badge: String = "", accent_color: Color = Color("#00ffe1"),
		primary: bool = false) -> void:
	icon_kind = kind
	badge_text = badge
	accent = accent_color
	theme = UX_THEME.build()
	if primary:
		UX_THEME.apply_primary(self)
	if not kind.is_empty():
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		UX_THEME.apply_icon_margin(self, 34.0)
	else:
		alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ensure_decor()
	_layout_decor()


func set_badge(text: String) -> void:
	badge_text = text
	if _decor != null:
		_decor.queue_redraw()


func set_icon(kind: String) -> void:
	icon_kind = kind
	if _decor != null:
		_decor.queue_redraw()


func _ensure_decor() -> void:
	if _decor != null:
		return
	_decor = Control.new()
	_decor.name = "Decor"
	_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor.position = Vector2.ZERO
	_decor.size = size
	add_child(_decor)
	_decor.draw.connect(_draw_decor)


func _layout_decor() -> void:
	if _decor == null:
		return
	_decor.position = Vector2.ZERO
	_decor.size = size
	_fit_label()
	_decor.queue_redraw()


func _fit_label() -> void:
	## Réduit la police du libellé si nécessaire : les traductions FR/RU sont
	## plus longues que l'anglais et ne doivent jamais déborder du bouton.
	if icon_kind.is_empty() or text.is_empty() or size.x <= 1.0:
		return
	if _base_font_size <= 0:
		_base_font_size = get_theme_font_size("font_size")
	var available := maxf(1.0, size.x - 34.0 - 10.0)
	var chosen := _base_font_size
	while chosen > 6 and UX_KIT.text_width(UX_KIT.font(), text, chosen) > available:
		chosen -= 1
	if chosen != get_theme_font_size("font_size"):
		add_theme_font_size_override("font_size", chosen)


func _draw_decor() -> void:
	if _decor == null:
		return
	if not icon_kind.is_empty():
		UX_KIT.draw_icon(_decor, icon_kind, Vector2(17.0, size.y / 2.0), 8.0, accent)
	if not badge_text.is_empty():
		UX_KIT.draw_badge(_decor, Vector2(size.x - 9.0, 9.0), badge_text, Color("#ffcc00"))
