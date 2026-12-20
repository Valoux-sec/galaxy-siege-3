## Effets visuels légers et déterministes partagés par le hangar, la boutique
## et l'atelier : impulsions, éclats et dialogue de confirmation. Aucun état,
## aucune texture : uniquement des primitives vectorielles bornées (quelques
## traits et arcs par image), pour rester léger sur mobile.
##
## Les fonctions reçoivent une phase ou une progression : à 0, aucune n'ajoute
## de pixels. Les captures en mode rendu (horloge figée à 0, animations
## éteintes) restent donc identiques.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const CONFIRM_PANEL_SIZE := Vector2(340.0, 140.0)
const CONFIRM_BUTTON_SIZE := Vector2(112.0, 30.0)
const CONFIRM_BUTTON_MARGIN := 28.0
const CONFIRM_BUTTON_BOTTOM := 14.0


static func pulse(phase: float) -> float:
	## Onde lente 0..1, exactement nulle en phase 0 (mode rendu figé).
	return 0.5 - 0.5 * cos(phase)


static func burst_progress(timer: float, duration: float) -> float:
	## 0 au début et à la fin : rien n'est dessiné hors animation.
	if duration <= 0.0 or timer <= 0.0:
		return 0.0
	return clampf(1.0 - timer / duration, 0.0, 1.0)


static func delta_color(better: bool) -> Color:
	## Vert pour un gain, rouge-orangé pour une perte (même paire partout).
	return Color(0.42, 0.95, 0.62, 0.98) if better else Color(1.0, 0.5, 0.42, 0.98)


static func draw_burst(canvas, center: Vector2, progress: float, color: Color,
		radius: float, count: int = 8, width: float = 2.0) -> void:
	## Éclats courts qui s'écartent et s'effacent : un anneau et des traits
	## radiaux. `progress` va de 0 (rien) à 1 (rien).
	if progress <= 0.0 or progress >= 1.0 or radius <= 0.0:
		return
	var fade := 1.0 - progress
	var inner := radius * (0.35 + progress * 0.65)
	var outer := radius * (0.66 + progress * 0.52)
	canvas.draw_arc(center, inner, 0.0, TAU, 24,
		Color(color.r, color.g, color.b, 0.7 * fade * fade), width, true)
	var steps := clampi(count, 4, 12)
	for index in range(steps):
		var angle := TAU * float(index) / float(steps) + 0.35
		var direction := Vector2(cos(angle), sin(angle))
		canvas.draw_line(center + direction * inner, center + direction * outer,
			Color(color.r, color.g, color.b, 0.9 * fade * fade), width, true)


static func confirm_panel_rect(stage: Vector2) -> Rect2:
	## Panneau centré sur la largeur logique du stage (mobile 20:9 compris).
	var width := maxf(App.STAGE_SIZE.x, stage.x)
	return Rect2((width - CONFIRM_PANEL_SIZE.x) * 0.5, 150.0,
		CONFIRM_PANEL_SIZE.x, CONFIRM_PANEL_SIZE.y)


static func confirm_button_rects(stage: Vector2) -> Dictionary:
	var panel := confirm_panel_rect(stage)
	var y := panel.end.y - CONFIRM_BUTTON_BOTTOM - CONFIRM_BUTTON_SIZE.y
	return {
		"yes": Rect2(panel.position.x + CONFIRM_BUTTON_MARGIN, y,
			CONFIRM_BUTTON_SIZE.x, CONFIRM_BUTTON_SIZE.y),
		"no": Rect2(panel.end.x - CONFIRM_BUTTON_MARGIN - CONFIRM_BUTTON_SIZE.x, y,
			CONFIRM_BUTTON_SIZE.x, CONFIRM_BUTTON_SIZE.y),
	}


static func draw_confirm(canvas, stage: Vector2, title: String, text: String,
		focus_key: String, hover_key: String, accent: Color) -> void:
	## Dialogue modal commun : voile, panneau à coins vifs, titre, question
	## (taille réduite pour tenir sur une ligne) et boutons YES / NO localisés.
	var width := maxf(App.STAGE_SIZE.x, stage.x)
	canvas.draw_rect(Rect2(0.0, 0.0, width, App.STAGE_SIZE.y),
		Color(0.01, 0.02, 0.04, 0.72), true)
	var panel := confirm_panel_rect(stage)
	canvas.draw_rect(Rect2(panel.position + Vector2(0.0, 3.0), panel.size),
		Color(0, 0, 0, 0.4), true)
	canvas.draw_rect(panel, Color(0.03, 0.06, 0.095, 0.99), true)
	canvas.draw_rect(Rect2(panel.position, Vector2(panel.size.x, 2.0)),
		Color(accent.r, accent.g, accent.b, 0.85), true)
	canvas.draw_rect(panel, Color(0.2, 0.44, 0.5, 0.92), false, 1.5)
	var font := HangarAssets.font()
	var inner_width := panel.size.x - 28.0
	var title_size := 12
	while title_size > 9 and font.get_string_size(title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > inner_width:
		title_size -= 1
	canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 30.0),
		title, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, title_size,
		Color(0.93, 0.89, 1.0, 0.98))
	# Question sur une ou deux lignes : le montant ou le nom du module en fin de
	# phrase ne doit jamais être coupé par l'ellipse.
	var lines: Array = []
	var text_size := 10
	while text_size >= 8:
		lines = _wrap_lines(font, text, text_size, inner_width)
		if lines.size() <= 2 and _lines_fit(font, lines, text_size, inner_width):
			break
		lines = []
		text_size -= 1
	if lines.is_empty():
		text_size = 8
		lines = [_fit(text, text_size, inner_width)]
	var base_y := panel.position.y + (56.0 if lines.size() == 1 else 48.0)
	for index in range(lines.size()):
		canvas.draw_string(font, Vector2(panel.position.x, base_y + index * 14.0),
			str(lines[index]), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, text_size,
			Color(0.78, 0.87, 0.92, 0.95))
	var rects := confirm_button_rects(stage)
	for entry in [["yes", DataStore.get_text("YES", "default"), Color(0.28, 0.9, 0.58)],
			["no", DataStore.get_text("NO", "default"), Color(1.0, 0.45, 0.38)]]:
		var key := str(entry[0])
		var rect: Rect2 = rects[key]
		var color: Color = entry[2]
		var active := focus_key == key or hover_key == key
		canvas.draw_rect(rect, Color(color.r, color.g, color.b, 0.24 if active else 0.1), true)
		canvas.draw_rect(rect, Color(color.r, color.g, color.b, 0.95 if active else 0.6),
			false, 1.5 if active else 1.0)
		if active:
			canvas.draw_rect(rect.grow(-3.0), Color(1.0, 1.0, 1.0, 0.22), false, 1.0)
		canvas.draw_string(font, Vector2(rect.position.x, rect.position.y + 20.0),
			str(entry[1]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10,
			Color(0.94, 0.98, 1.0, 0.97))


static func _wrap_lines(font, value: String, size: int, width: float) -> Array:
	## Coupe une question en deux lignes équilibrées autour d'un espace ;
	## renvoie la ligne seule si elle tient déjà.
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
		return [value]
	var words := value.split(" ", false)
	var best: Array = []
	var best_width := INF
	for cut in range(1, words.size()):
		var left := " ".join(words.slice(0, cut))
		var right := " ".join(words.slice(cut))
		var widest := maxf(
			font.get_string_size(left, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x,
			font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if widest < best_width:
			best_width = widest
			best = [left, right]
	return best if not best.is_empty() else [value]


static func _lines_fit(font, lines: Array, size: int, width: float) -> bool:
	for value in lines:
		if font.get_string_size(str(value), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			return false
	return true


static func _fit(value: String, size: int, width: float) -> String:
	## Dernier recours si une traduction dépasse : ellipse propre, jamais de
	## débordement hors du panneau.
	var font := HangarAssets.font()
	if font == null or width <= 0.0:
		return value
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
		return value
	var clipped := value
	while clipped.length() > 1:
		clipped = clipped.left(clipped.length() - 1)
		if font.get_string_size(clipped.strip_edges() + "...",
				HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
			return clipped.strip_edges() + "..."
	return "..."
