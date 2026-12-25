@tool
extends Control
## Palette et helpers du HUD HD, partagés par le hangar et la Faille.
##
## Les deux écrans dessinent le même HUD : panneaux à coins vifs, chips de
## ressources, boutons d'action et bouton LANCER carré. Ce socle ne garde aucun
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

const HUD_FILL := Color("081529f5")
## Variante plus transparente des chips de localisation.
const HUD_FILL_DIM := Color("081529d9")
const HUD_FILL_SOFT := Color("0e2239f5")
const HUD_FILL_RAISED := Color("193e58")
const HUD_BORDER := Color("3c6280cf")
const HUD_BORDER_BRIGHT := Color("6de5ff")
const HUD_TEXT := Color("f0f9ff")
const HUD_MUTED := Color("afc9df")
const HUD_ACCENT := Color("66e5ff")
const HUD_FUEL := Color("ffb950")
const HUD_CAPACITY := Color("8bc3ff")
const HUD_CREW := Color("70efbe")
const HUD_GOLD := Color("ffcb6b")
const HUD_DANGER := Color("ff8078")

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


func _panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	## StyleBoxFlat à coins vifs, mis en cache : les panneaux restent nets à toute
	## taille de fenêtre, sans dépendre de l'agrandissement des PNG du SWF. Le
	## design system impose des angles droits, sans paramètre de rayon.
	var key := "%s|%s|square" % [fill.to_html(), border.to_html()]
	var cached: Variant = _styles.get(key)
	if cached is StyleBoxFlat:
		return cached as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.anti_aliasing = true
	_styles[key] = style
	return style


func _draw_panel(rect: Rect2, fill: Color, border: Color) -> void:
	## Tous les panneaux du HUD et des boutons gardent des coins vifs.
	_paint_canvas().draw_style_box(_panel_style(fill, border), rect)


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
	_draw_panel(rect, HUD_FILL_SOFT, Color(accent.r, accent.g, accent.b, 0.28))
	_draw_hud_icon(icon, rect.position + Vector2(15, rect.size.y / 2.0), 7.0, accent)
	_hud_text(Vector2(rect.position.x + 27, rect.position.y + 19), value, 13,
		HUD_TEXT, rect.size.x - 33)


func _draw_action_button(rect: Rect2, hovered: bool, icon: String, label: String) -> void:
	if hovered:
		_draw_panel(rect.grow(2.0), _hud_tint(HUD_ACCENT, 0.09),
			Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_RAISED if hovered else HUD_FILL,
		HUD_BORDER_BRIGHT if hovered else HUD_BORDER)
	var canvas = _paint_canvas()
	var center := rect.get_center()
	canvas.draw_rect(Rect2(center.x - 10, rect.position.y + 1, 20, 1.5),
		HUD_ACCENT if hovered else HUD_BORDER)
	_draw_hud_icon(icon, Vector2(center.x, center.y - 7), 11.5,
		HUD_TEXT if hovered else HUD_ACCENT)
	var label_size := 9
	if HangarAssets.font().get_string_size(label, 0, -1, label_size).x > rect.size.x - 3:
		label_size = 8
	_hud_text(Vector2(rect.position.x, rect.end.y - 7), label, label_size,
		HUD_TEXT, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_launch_button(rect: Rect2, label: String, hovered: bool) -> void:
	var canvas = _paint_canvas()
	var ink := Color("0b1930")
	var gold := Color("ffd580") if hovered else Color("ffb24c")
	if hovered:
		_draw_panel(rect.grow(3), Color("ffbd5344"), HUD_GOLD)
	_draw_panel(rect, gold, Color("ffe6ac"))
	canvas.draw_rect(Rect2(rect.position.x, rect.end.y - 3, rect.size.x, 3),
		Color("bf6e21"))
	var center := rect.get_center()
	_draw_hud_icon("rocket", center + Vector2(0, -10), 17, ink)
	for i in range(3):
		var a := rect.position + Vector2(6 + i * 5, 11)
		canvas.draw_line(a, a + Vector2(3, -6), Color("9b651f"), 2, true)
	var label_size := 11
	while label_size > 8 and HangarAssets.font().get_string_size(
			label, 0, -1, label_size).x > rect.size.x - 6:
		label_size -= 1
	_hud_text(Vector2(rect.position.x, center.y + 28), label, label_size,
		ink, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
