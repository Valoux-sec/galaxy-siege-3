@tool
extends Control
## Palette et helpers du HUD HD, partagés par le hangar et la Faille.
##
## Les deux écrans dessinent le même HUD : panneaux arrondis, chips de
## ressources, boutons d'action et bouton LANCER rond. Ce socle ne garde aucun
## état de jeu : l'écran fournit les rectangles, les couleurs et son cache de
## styles. Les deux écrans héritent de ce script et n'ajoutent que leur contenu.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export) : les écrans
## l'étendent par chemin et continuent d'exposer `HUD_*` aux tests. L'héritage,
## plutôt que des fonctions statiques, garde les points d'accroche du dessin
## (`_draw_panel`, `_hud_text`, `_draw_hud_icon`) substituables :
## `hangar_interaction_tests.gd` les remplace pour vérifier que le HUD peint.

const DESIGN := preload("res://scripts/ui/design_system.gd")

# --- Palette du HUD HD ------------------------------------------------------

const HUD_FILL := Color(0.035, 0.07, 0.105, 0.93)
## Variante plus transparente des chips de localisation.
const HUD_FILL_DIM := Color(0.035, 0.07, 0.105, 0.72)
const HUD_FILL_SOFT := Color(0.06, 0.11, 0.16, 0.9)
const HUD_FILL_RAISED := Color(0.09, 0.16, 0.22, 0.95)
const HUD_BORDER := Color(0.3, 0.68, 0.68, 0.38)
const HUD_BORDER_BRIGHT := Color(0.42, 0.92, 0.78, 0.85)
const HUD_TEXT := Color(0.905, 0.96, 1.0)
const HUD_MUTED := Color(0.55, 0.67, 0.74)
const HUD_ACCENT := Color(0.44, 0.94, 0.78)
const HUD_FUEL := Color(1.0, 0.77, 0.42)
const HUD_CAPACITY := Color(0.46, 0.78, 1.0)
const HUD_CREW := Color(0.49, 0.94, 0.72)
const HUD_GOLD := Color(1.0, 0.84, 0.48)
const HUD_DANGER := Color(1.0, 0.5, 0.4)

## Cache des StyleBoxFlat, propre à l'écran qui dessine.
var _styles := {}
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image. `null` garde le dessin normal.
var draw_target = null


func _paint_canvas():
	return draw_target if draw_target != null else self


func _hud_tint(color: Color, alpha: float) -> Color:
	## Variante alpha d'une couleur de palette : changer `HUD_ACCENT` met ainsi
	## à jour anneaux, séparateurs et bordures ensemble.
	return Color(color.r, color.g, color.b, alpha)


func _panel_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	## StyleBoxFlat antialiasé, mis en cache : les panneaux restent nets à toute
	## taille de fenêtre, sans dépendre de l'agrandissement des PNG du SWF.
	var key := "%s|%s|%d" % [fill.to_html(), border.to_html(), radius]
	var cached: Variant = _styles.get(key)
	if cached is StyleBoxFlat:
		return cached as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.corner_detail = 8
	style.anti_aliasing = true
	_styles[key] = style
	return style


func _draw_panel(rect: Rect2, fill: Color, border: Color, radius: int) -> void:
	_paint_canvas().draw_style_box(_panel_style(fill, border, radius), rect)


func _hud_text(position: Vector2, text: String, size: int, color: Color,
		width: float = -1.0, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_paint_canvas().draw_string(HangarAssets.font(), position, text, alignment,
		width, size, color)


func _fit_text(text: String, max_width: float, size: int) -> String:
	## Tronque proprement une ligne qui déborderait de son panneau. La police
	## embarquée est ASCII : `...` évite un glyphe de secours pour l'ellipse.
	var font_asset := HangarAssets.font()
	if font_asset == null or max_width <= 0.0:
		return text
	if font_asset.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
		return text
	var clipped := text
	while clipped.length() > 1:
		clipped = clipped.left(clipped.length() - 1)
		if font_asset.get_string_size(clipped + "...", HORIZONTAL_ALIGNMENT_LEFT,
				-1, size).x <= max_width:
			break
	return clipped + "..."


func _draw_hud_icon(kind: String, center: Vector2, radius: float, color: Color) -> void:
	## Icônes vectorielles du DesignSystem, sans agrandir les PNG du SWF. La
	## flèche « back » complète la série pour les boutons RETOUR.
	if kind == "back":
		_draw_back_icon(center, radius, color)
		return
	DESIGN._draw_hud_icon(_paint_canvas(), kind, center, radius, color)


func _draw_back_icon(center: Vector2, radius: float, color: Color) -> void:
	var canvas = _paint_canvas()
	var tip := center + Vector2(-radius * 0.55, 0)
	var top := center + Vector2(radius * 0.35, -radius * 0.7)
	var bottom := center + Vector2(radius * 0.35, radius * 0.7)
	canvas.draw_polyline(PackedVector2Array([top, tip, bottom]), color, 2.0, true)
	canvas.draw_line(tip, center + Vector2(radius * 0.8, 0), color, 2.0, true)


func _draw_resource_chip(rect: Rect2, icon: String, value: String, accent: Color) -> void:
	_draw_panel(rect, HUD_FILL_SOFT, Color(accent.r, accent.g, accent.b, 0.28), 9)
	_draw_hud_icon(icon, rect.position + Vector2(15, rect.size.y / 2.0), 7.0, accent)
	_hud_text(Vector2(rect.position.x + 27, rect.position.y + 19), value, 13,
		HUD_TEXT, rect.size.x - 33)


func _draw_action_button(rect: Rect2, hovered: bool, icon: String, label: String) -> void:
	if hovered:
		_draw_panel(rect.grow(2.0), _hud_tint(HUD_ACCENT, 0.09),
			Color(0, 0, 0, 0), 12)
	_draw_panel(rect, HUD_FILL_RAISED if hovered else HUD_FILL,
		HUD_BORDER_BRIGHT if hovered else HUD_BORDER, 10)
	_draw_hud_icon(icon, Vector2(rect.get_center().x, rect.position.y + 18), 8.5,
		HUD_ACCENT if hovered else Color(0.72, 0.87, 0.9))
	_hud_text(Vector2(rect.position.x, rect.position.y + 45), label, 8,
		HUD_TEXT if hovered else HUD_MUTED, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_launch_button(rect: Rect2, label: String, hovered: bool) -> void:
	var canvas = _paint_canvas()
	var center := rect.get_center()
	var radius := rect.size.x * 0.5
	if hovered:
		canvas.draw_circle(center, radius + 2.5, _hud_tint(HUD_ACCENT, 0.12),
			true, -1.0, true)
	canvas.draw_circle(center, radius, Color(0.03, 0.09, 0.14, 0.98), true, -1.0, true)
	canvas.draw_arc(center, radius - 1.0, 0.0, TAU, 64,
		HUD_BORDER_BRIGHT if hovered else Color(0.32, 0.74, 0.76, 0.55), 1.5, true)
	canvas.draw_arc(center, radius - 6.0, -2.6, -0.5, 24, _hud_tint(HUD_ACCENT, 0.35),
		2.0, true)
	_draw_hud_icon("rocket", center + Vector2(0, -4), 12.0,
		Color(0.92, 1.0, 0.98))
	_hud_text(Vector2(rect.position.x, center.y + 28), label, 9,
		HUD_TEXT, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
