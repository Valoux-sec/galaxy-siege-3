extends RefCounted
## Kit de dessin de l'expérience joueur : fond spatial, panneaux, barres,
## icônes vectorielles, badges et infobulles. Tout est déterministe (aucune
## horloge) pour des captures reproductibles.

const HANGAR_ASSETS := preload("res://scripts/hangar/hangar_assets.gd")
const DESIGN := preload("res://scripts/ui/design_system.gd")

const BG_DEEP := Color("#05070d")
const BG_PANEL := Color("#0a1220")
const BG_PANEL_RAISED := Color("#0e1a2c")
const BORDER := Color("#1d3a52")
const BORDER_BRIGHT := Color("#2f6a86")
const CYAN := Color("#00ffe1")
const MAGENTA := Color("#ff4fd8")
const AMBER := Color("#ffcc00")
const GREEN := Color("#4fe3a1")
const RED := Color("#ff5a6e")
const TEXT := Color("#d8f3ff")
const MUTED := Color("#7f9bb0")
const DIM := Color("#7893a8")
const CRYSTAL_R := Color("#ff6b7a")
const CRYSTAL_G := Color("#5fe38f")
const CRYSTAL_B := Color("#5aa8ff")


static func font() -> Font:
	return HANGAR_ASSETS.font()


static func draw_backdrop(canvas: Control, accent: Color = CYAN, seed_value: int = 20261216) -> void:
	var stage := Vector2(App.STAGE_SIZE)
	canvas.draw_rect(Rect2(Vector2.ZERO, stage), BG_DEEP)
	# Dégradé vertical en bandes discrètes (pas de shader).
	for band in range(16):
		var t := float(band) / 15.0
		var color := Color(0.02 + 0.025 * t, 0.035 + 0.05 * t, 0.07 + 0.09 * t, 1.0)
		canvas.draw_rect(Rect2(0.0, t * stage.y, stage.x, stage.y / 15.0 + 1.0), color)
	# Nébuleuses très discrètes.
	canvas.draw_circle(Vector2(120, 90), 150.0, Color(accent.r, accent.g, accent.b, 0.035))
	canvas.draw_circle(Vector2(720, 380), 190.0, Color(0.35, 0.25, 0.85, 0.05))
	canvas.draw_circle(Vector2(420, 470), 120.0, Color(0.95, 0.35, 0.65, 0.025))
	# Étoiles déterministes.
	var state := seed_value & 0x7fffffff
	for index in range(84):
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var x := float(state % 820)
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var y := float(state % 480)
		state = (state * 1103515245 + 12345) & 0x7fffffff
		var brightness := 0.25 + float(state % 60) / 100.0
		var radius := 0.6 + float(state % 3) * 0.35
		canvas.draw_circle(Vector2(x, y), radius, Color(0.75, 0.9, 1.0, brightness))
	# Planète d'horizon en bas à droite.
	canvas.draw_circle(Vector2(760, 520), 170.0, Color(0.05, 0.12, 0.2, 0.9))
	canvas.draw_arc(Vector2(760, 520), 170.0, PI * 1.05, PI * 1.95, 48, Color(accent.r, accent.g, accent.b, 0.25), 1.5, true)
	canvas.draw_arc(Vector2(760, 520), 186.0, PI * 1.15, PI * 1.85, 48, Color(0.45, 0.65, 0.95, 0.16), 1.0, true)
	# Lignes de repère horizontales très faibles.
	for row in range(1, 6):
		var y := float(row) * 80.0
		canvas.draw_line(Vector2(0, y), Vector2(stage.x, y), Color(0.3, 0.6, 0.8, 0.035), 1.0)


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


static func draw_bar(canvas: Control, rect: Rect2, ratio: float, color: Color,
		bg: Color = Color(0.04, 0.08, 0.13, 0.95), progress_scale: float = 1.0) -> void:
	var clamped := clampf(ratio, 0.0, 1.0) * clampf(progress_scale, 0.0, 1.0)
	var radius := 0
	var back := StyleBoxFlat.new()
	back.bg_color = bg
	back.border_color = Color(0.25, 0.42, 0.55, 0.55)
	back.set_border_width_all(1)
	back.set_corner_radius_all(radius)
	back.anti_aliasing = true
	canvas.draw_style_box(back, rect)
	if clamped > 0.0:
		var fill_width := maxf(2.0, (rect.size.x - 2.0) * clamped)
		var fill := StyleBoxFlat.new()
		fill.bg_color = color
		fill.set_corner_radius_all(radius)
		fill.anti_aliasing = true
		canvas.draw_style_box(fill, Rect2(rect.position + Vector2(1.0, 1.0),
			Vector2(fill_width, rect.size.y - 2.0)))
		canvas.draw_line(rect.position + Vector2(3.0, 2.0),
			rect.position + Vector2(maxf(3.0, fill_width), 2.0),
			Color(1, 1, 1, 0.28), 1.0)


static func draw_icon(canvas: Control, kind: String, center: Vector2, radius: float, color: Color) -> void:
	if kind == "back":
		canvas.draw_line(center + Vector2(radius * 0.55, 0), center + Vector2(-radius * 0.45, 0), color, 2.0, true)
		canvas.draw_line(center + Vector2(-radius * 0.45, 0), center + Vector2(0, -radius * 0.55), color, 2.0, true)
		canvas.draw_line(center + Vector2(-radius * 0.45, 0), center + Vector2(0, radius * 0.55), color, 2.0, true)
		return
	if kind == "check":
		canvas.draw_polyline(PackedVector2Array([
			center + Vector2(-radius * 0.55, 0.0),
			center + Vector2(-radius * 0.1, radius * 0.45),
			center + Vector2(radius * 0.6, -radius * 0.45),
		]), color, 2.0, true)
		return
	if kind == "lock":
		canvas.draw_rect(Rect2(center + Vector2(-radius * 0.55, -radius * 0.1),
			Vector2(radius * 1.1, radius * 0.85)), color, false, 1.5)
		canvas.draw_arc(center + Vector2(0, -radius * 0.1), radius * 0.4, PI, TAU, 12, color, 1.5, true)
		return
	DESIGN._draw_hud_icon(canvas, kind, center, radius, color)


static func draw_badge(canvas: Control, center: Vector2, text: String, color: Color = AMBER) -> void:
	if text.is_empty():
		return
	canvas.draw_circle(center, 8.5, Color(0.03, 0.05, 0.09, 0.98), true, -1.0, true)
	canvas.draw_arc(center, 8.5, 0.0, TAU, 20, color, 1.5, true)
	var text_font := font()
	canvas.draw_string(text_font, center + Vector2(-8.0, 3.0), text,
		HORIZONTAL_ALIGNMENT_CENTER, 16.0, 8, color)


static func draw_check(canvas: Control, center: Vector2, radius: float, done: bool, color: Color) -> void:
	canvas.draw_circle(center, radius, Color(0.04, 0.08, 0.13, 0.95), true, -1.0, true)
	canvas.draw_arc(center, radius, 0.0, TAU, 24, color if done else DIM, 1.5, true)
	if done:
		draw_icon(canvas, "check", center, radius * 0.75, color)
	else:
		canvas.draw_circle(center, radius * 0.28, DIM)


static func draw_chip(canvas: Control, rect: Rect2, icon: String, label: String,
		value: String, accent: Color) -> void:
	draw_panel(canvas, rect, Color(0.05, 0.09, 0.15, 0.95), Color(accent.r, accent.g, accent.b, 0.3), 8)
	draw_icon(canvas, icon, rect.position + Vector2(18.0, rect.size.y / 2.0), 7.0, accent)
	var text_font := font()
	draw_text(canvas, text_font, rect.position + Vector2(32.0, 15.0), label, 7, MUTED, rect.size.x - 36.0)
	draw_text(canvas, text_font, rect.position + Vector2(32.0, 30.0), value, 11, TEXT, rect.size.x - 36.0)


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
