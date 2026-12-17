extends RefCounted
## Thème natif Godot (Theme + StyleBoxFlat) partagé par les boutons des nouveaux
## écrans : états normal, survol, appui, focus clavier et désactivé.

const HANGAR_ASSETS := preload("res://scripts/hangar/hangar_assets.gd")

const TEXT := Color("#d8f3ff")
const MUTED := Color("#7f9bb0")
const CYAN := Color("#00ffe1")
const AMBER := Color("#ffcc00")
const DARK_TEXT := Color("#061018")

static var _theme: Theme = null


static func _box(bg: Color, border: Color, radius: int = 8, border_width: int = 1,
		margin_left: float = 10.0, expand: float = 0.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	## Coins vifs, comme le design system du jeu (terminale rétro, sans arrondi).
	box.set_corner_radius_all(0)
	if expand > 0.0:
		box.set_expand_margin_all(expand)
	box.content_margin_left = margin_left
	box.content_margin_right = 10.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	box.anti_aliasing = true
	return box


static func build() -> Theme:
	if _theme != null:
		return _theme
	var theme := Theme.new()
	theme.default_font = HANGAR_ASSETS.font()
	theme.default_font_size = 10
	theme.set_stylebox("normal", "Button", _box(Color("#0c1626"), Color("#24445c")))
	theme.set_stylebox("hover", "Button", _box(Color("#12263c"), CYAN))
	theme.set_stylebox("pressed", "Button", _box(Color("#0a1a2a"), AMBER))
	theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), CYAN, 8, 2, 10.0, 2.5))
	theme.set_stylebox("disabled", "Button", _box(Color("#080d16"), Color("#162230")))
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", CYAN)
	theme.set_color("font_pressed_color", "Button", AMBER)
	theme.set_color("font_focus_color", "Button", CYAN)
	theme.set_color("font_disabled_color", "Button", Color("#7f9bb0"))
	theme.set_font_size("font_size", "Button", 10)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_font_size("font_size", "Label", 10)
	_theme = theme
	return theme


static func apply_primary(button: Button) -> void:
	if button == null:
		return
	button.theme = build()
	button.add_theme_stylebox_override("normal", _box(AMBER, Color("#ffe680"), 8, 1, 12.0))
	button.add_theme_stylebox_override("hover", _box(Color("#ffe066"), Color("#ffffff"), 8, 1, 12.0))
	button.add_theme_stylebox_override("pressed", _box(Color("#e0b400"), Color("#ffffff"), 8, 1, 12.0))
	## Anneau de focus dessiné à l'extérieur du bloc ambre : le cyan reste
	## lisible sur le fond sombre au lieu de se perdre sur le jaune.
	button.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), CYAN, 8, 2, 12.0, 2.5))
	button.add_theme_stylebox_override("disabled", _box(Color("#241f12"), Color("#3a3320"), 8, 1, 12.0))
	button.add_theme_color_override("font_color", DARK_TEXT)
	button.add_theme_color_override("font_hover_color", DARK_TEXT)
	button.add_theme_color_override("font_pressed_color", DARK_TEXT)
	button.add_theme_color_override("font_focus_color", DARK_TEXT)
	button.add_theme_color_override("font_disabled_color", Color("#b8aa7c"))


static func apply_icon_margin(button: Button, left: float = 34.0) -> void:
	if button == null:
		return
	button.theme = build()
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var source: StyleBox = button.get_theme_stylebox(state)
		if source is StyleBoxFlat:
			var copy := (source as StyleBoxFlat).duplicate() as StyleBoxFlat
			copy.content_margin_left = left
			button.add_theme_stylebox_override(state, copy)


static func make_button(text: String, primary: bool = false,
		min_size: Vector2 = Vector2(0.0, 34.0)) -> Button:
	var button := Button.new()
	button.theme = build()
	button.text = text
	button.custom_minimum_size = min_size
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primary:
		apply_primary(button)
	return button
