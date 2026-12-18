extends RefCounted
## Kit de dessin de l'expérience joueur : fond spatial, panneaux, barres,
## icônes vectorielles, badges et infobulles. Tout est déterministe (aucune
## horloge) pour des captures reproductibles.

const HANGAR_ASSETS := preload("res://scripts/hangar/hangar_assets.gd")

const BG_PANEL := Color("#0a1220")
const BORDER := Color("#1d3a52")
const CYAN := Color("#00ffe1")
const AMBER := Color("#ffcc00")
const GREEN := Color("#4fe3a1")
const TEXT := Color("#d8f3ff")


static func font() -> Font:
	return HANGAR_ASSETS.font()


static func draw_panel(canvas: Control, rect: Rect2, fill: Color = BG_PANEL,
		border: Color = BORDER, radius: int = 10, glow: bool = false) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	## Coins vifs : le design system du jeu est une borne terminale (aucun arrondi).
	style.set_corner_radius_all(0)
	style.anti_aliasing = true
	canvas.draw_style_box(style, rect)
	if glow:
		canvas.draw_line(rect.position + Vector2(float(radius), 1.0),
			rect.position + Vector2(rect.size.x - float(radius), 1.0),
			Color(border.r, border.g, border.b, 0.65), 1.0)


static func draw_text(canvas: Control, text_font: Font, pos: Vector2, text: String,
		size: int, color: Color, width: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(text_font, pos, text, align, width, size, color)


static func text_width(text_font: Font, text: String, size: int) -> float:
	return text_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func fit_text(text_font: Font, text: String, max_width: float, size: int) -> String:
	if max_width <= 0.0 or text_width(text_font, text, size) <= max_width:
		return text
	var clipped := text
	while clipped.length() > 1:
		clipped = clipped.left(clipped.length() - 1)
		if text_width(text_font, clipped + "...", size) <= max_width:
			return clipped + "..."
	return "..."


static func wrap_text(text_font: Font, text: String, max_width: float, size: int) -> Array:
	var lines: Array = []
	if text.is_empty():
		return lines
	var current := ""
	for word in text.split(" ", false):
		var candidate := word if current.is_empty() else current + " " + word
		if text_width(text_font, candidate, size) <= max_width:
			current = candidate
		else:
			if not current.is_empty():
				lines.append(current)
			current = word
	if not current.is_empty():
		lines.append(current)
	return lines


static func draw_wrapped(canvas: Control, text_font: Font, pos: Vector2, text: String,
		size: int, color: Color, max_width: float, max_lines: int = 3,
		line_height: float = 0.0) -> float:
	var step := line_height if line_height > 0.0 else float(size) + 3.0
	var lines := wrap_text(text_font, text, max_width, size)
	var y := pos.y
	for index in range(mini(lines.size(), max_lines)):
		var line := str(lines[index])
		if index == max_lines - 1 and lines.size() > max_lines:
			line = fit_text(text_font, line + "...", max_width, size)
		canvas.draw_string(text_font, Vector2(pos.x, y), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		y += step
	return y


static func draw_badge(canvas: Control, center: Vector2, text: String, color: Color = AMBER) -> void:
	if text.is_empty():
		return
	canvas.draw_circle(center, 8.5, Color(0.03, 0.05, 0.09, 0.98), true, -1.0, true)
	canvas.draw_arc(center, 8.5, 0.0, TAU, 20, color, 1.5, true)
	var text_font := font()
	canvas.draw_string(text_font, center + Vector2(-8.0, 3.0), text,
		HORIZONTAL_ALIGNMENT_CENTER, 16.0, 8, color)


static func tooltip_layout(anchor: Rect2, tip: Dictionary,
		stage_size: Vector2 = Vector2(820, 480)) -> Dictionary:
	## Calcule la mise en page d'une infobulle sans la dessiner : le même
	## rectangle sert au rendu et au hit-test qui empêche un clic de traverser
	## l'infobulle épinglée jusqu'à la grille.
	if tip.is_empty():
		return {}
	var text_font := font()
	var width := 256.0
	var pad := 10.0
	var inner := width - pad * 2.0
	var title := str(tip.get("title", ""))
	var sections := [
		[UX_TEXTS.t("UX_TIP_LABEL_USE"), str(tip.get("use", "")), CYAN],
		[UX_TEXTS.t("UX_TIP_LABEL_WHEN"), str(tip.get("when", "")), AMBER],
		[UX_TEXTS.t("UX_TIP_LABEL_GAIN"), str(tip.get("gain", "")), GREEN],
	]
	var wrapped: Array = []
	var height := pad + 15.0
	for section in sections:
		var lines := wrap_text(text_font, str(section[1]), inner, 8)
		wrapped.append(lines)
		height += 12.0 + float(lines.size()) * 10.0 + 4.0
	height += pad - 4.0
	var x := clampf(anchor.get_center().x - width / 2.0, 8.0, maxf(8.0, stage_size.x - width - 8.0))
	var y := anchor.position.y - height - 8.0
	if y < 8.0:
		y = anchor.end.y + 8.0
	y = clampf(y, 8.0, maxf(8.0, stage_size.y - height - 8.0))
	return {
		"font": text_font,
		"rect": Rect2(Vector2(x, y), Vector2(width, height)),
		"pad": pad,
		"inner": inner,
		"title": title,
		"sections": sections,
		"wrapped": wrapped,
	}


static func tooltip_rect(anchor: Rect2, tip: Dictionary,
		stage_size: Vector2 = Vector2(820, 480)) -> Rect2:
	var layout := tooltip_layout(anchor, tip, stage_size)
	if layout.is_empty():
		return Rect2()
	var rect: Rect2 = layout["rect"]
	return rect


static func draw_tooltip(canvas: Control, anchor: Rect2, tip: Dictionary,
		stage_size: Vector2 = Vector2(820, 480)) -> Rect2:
	var layout := tooltip_layout(anchor, tip, stage_size)
	if layout.is_empty():
		return Rect2()
	var text_font: Font = layout["font"]
	var rect: Rect2 = layout["rect"]
	var pad: float = layout["pad"]
	var inner: float = layout["inner"]
	var title := str(layout["title"])
	var sections: Array = layout["sections"]
	var wrapped: Array = layout["wrapped"]
	draw_panel(canvas, rect, Color(0.025, 0.05, 0.095, 0.985), Color(CYAN.r, CYAN.g, CYAN.b, 0.75), 8, true)
	canvas.draw_rect(Rect2(rect.position + Vector2(0.0, 8.0), Vector2(2.0, rect.size.y - 16.0)), CYAN)
	var cursor := rect.position + Vector2(pad, pad + 10.0)
	draw_text(canvas, text_font, cursor, fit_text(text_font, title, inner, 10), 10, TEXT)
	cursor.y += 15.0
	for index in range(sections.size()):
		var section: Array = sections[index]
		var accent: Color = section[2]
		draw_text(canvas, text_font, cursor, str(section[0]), 7, accent)
		cursor.y += 10.0
		for line in wrapped[index]:
			draw_text(canvas, text_font, cursor, str(line), 8, Color(0.82, 0.92, 0.98, 0.95))
			cursor.y += 10.0
		cursor.y += 4.0
	return rect


const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
