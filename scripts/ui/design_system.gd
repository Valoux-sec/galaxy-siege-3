class_name DesignSystem
extends RefCounted
## Icônes HUD vectorielles du jeu, dessinées sans agrandir les PNG du SWF.
## Le HUD du hangar et de la Faille les appelle via `hud_skin.gd`.


static func _draw_hud_icon(canvas, kind: String, center: Vector2, radius: float, color: Color) -> void:
	## Dessine les icônes HUD vectorielles (style retro-gaming)
	match kind:
		"fuel":
			_icon_fuel(canvas, center, radius, color)
		"capacity":
			_icon_capacity(canvas, center, radius, color)
		"crew":
			_icon_crew(canvas, center, radius, color)
		"planet":
			_icon_planet(canvas, center, radius, color)
		"crystal":
			_icon_crystal(canvas, center, radius, color)
		"settings":
			_icon_gear(canvas, center, radius, color)
		"shop":
			_icon_shop(canvas, center, radius, color)
		"map":
			_icon_map(canvas, center, radius, color)
		"rift":
			_icon_rift(canvas, center, radius, color)
		"craft":
			_icon_flask(canvas, center, radius, color)
		"rocket":
			_icon_rocket(canvas, center, radius, color)
		"star":
			_icon_star(canvas, center, radius, color)


static func _icon_fuel(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.38, -r * 0.4),
		center + Vector2(r * 0.62, r * 0.08),
		center + Vector2(r * 0.46, r * 0.56),
		center + Vector2(0.0, r * 0.78),
		center + Vector2(-r * 0.46, r * 0.56),
		center + Vector2(-r * 0.62, r * 0.08),
		center + Vector2(-r * 0.38, -r * 0.4),
	]), color)


static func _icon_capacity(canvas, center: Vector2, r: float, color: Color) -> void:
	## Trois plaques empilées : la capacité de soute.
	for index in range(3):
		var width := r * (1.5 - index * 0.2)
		var height := r * 0.3
		var y := center.y - r * 0.55 + index * r * 0.5
		canvas.draw_rect(Rect2(center.x - width / 2.0, y - height / 2.0, width, height), color)
		canvas.draw_circle(Vector2(center.x - width / 2.0, y), height / 2.0, color, true, -1.0, true)
		canvas.draw_circle(Vector2(center.x + width / 2.0, y), height / 2.0, color, true, -1.0, true)


static func _icon_crew(canvas, center: Vector2, r: float, color: Color) -> void:
	## Tête et épaules : l'équipage / les modules embarqués.
	canvas.draw_circle(center + Vector2(0.0, -r * 0.38), r * 0.3, color, true, -1.0, true)
	var width := r * 1.3
	var height := r * 0.55
	var y := center.y + r * 0.45
	canvas.draw_rect(Rect2(center.x - width / 2.0, y - height / 2.0, width, height), color)
	canvas.draw_circle(Vector2(center.x - width / 2.0, y), height / 2.0, color, true, -1.0, true)
	canvas.draw_circle(Vector2(center.x + width / 2.0, y), height / 2.0, color, true, -1.0, true)


static func _icon_planet(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_set_transform(center, -0.35, Vector2(1.55, 0.5))
	canvas.draw_arc(Vector2.ZERO, r * 0.95, 0.0, TAU, 32, color, r * 0.14, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_circle(center, r * 0.55, color, true, -1.0, true)


static func _icon_crystal(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.62, -r * 0.12),
		center + Vector2(0.0, r * 0.82),
		center + Vector2(-r * 0.62, -r * 0.12),
	]), color)
	canvas.draw_line(center + Vector2(0.0, -r), center + Vector2(0.0, r * 0.82), Color(1, 1, 1, 0.35), 1.0, true)
	canvas.draw_line(center + Vector2(-r * 0.62, -r * 0.12), center + Vector2(r * 0.62, -r * 0.12), Color(1, 1, 1, 0.22), 1.0, true)


static func _icon_gear(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_arc(center, r * 0.6, 0.0, TAU, 32, color, r * 0.28, true)
	for index in range(8):
		var angle := index * TAU / 8.0
		var direction := Vector2(cos(angle), sin(angle))
		canvas.draw_line(center + direction * r * 0.72, center + direction * r, color, r * 0.26, true)


static func _icon_shop(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_arc(center + Vector2(0.0, -r * 0.32), r * 0.34, PI, TAU, 20, color, r * 0.13, true)
	var top := center + Vector2(0.0, -r * 0.22)
	canvas.draw_colored_polygon(PackedVector2Array([
		top + Vector2(-r * 0.55, 0.0),
		top + Vector2(r * 0.55, 0.0),
		center + Vector2(r * 0.44, r * 0.62),
		center + Vector2(-r * 0.44, r * 0.62),
	]), color)


static func _icon_map(canvas, center: Vector2, r: float, color: Color) -> void:
	# Carte pliée. Une vraie ligne de pli reste visible à petite taille.
	for i in range(3):
		var start := center + Vector2(-0.96 + 0.66 * i, -0.55 if i != 1 else -0.78) * r
		var tip := start + Vector2(0.55, -0.23 if i != 1 else 0.23) * r
		var down := Vector2(0, 1.29 * r)
		canvas.draw_colored_polygon(PackedVector2Array([start, tip, tip + down, start + down]),
			color if i != 1 else color.darkened(0.32))


static func _icon_rift(canvas, center: Vector2, r: float, color: Color) -> void:
	## Faille : anneau de portail brisé autour d'une déchirure verticale.
	var ring := Color(color.r, color.g, color.b, color.a * 0.62)
	canvas.draw_arc(center, r * 0.88, -2.55, -0.55, 16, ring, r * 0.16, true)
	canvas.draw_arc(center, r * 0.88, 0.6, 2.6, 16, ring, r * 0.16, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(r * 0.05, -r),
		center + Vector2(r * 0.34, -r * 0.15),
		center + Vector2(r * 0.1, r * 0.05),
		center + Vector2(r * 0.28, r),
		center + Vector2(-r * 0.34, r * 0.12),
		center + Vector2(-r * 0.08, -r * 0.05),
	]), color)
	canvas.draw_line(center + Vector2(0.0, -r * 0.5), center + Vector2(0.0, r * 0.5),
		Color(1, 1, 1, 0.32), 1.0, true)


static func _icon_flask(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_rect(Rect2(center.x - r * 0.16, center.y - r * 0.88, r * 0.32, r * 0.5), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.62, r * 0.7),
		center + Vector2(r * 0.62, r * 0.7),
		center + Vector2(0.0, -r * 0.4),
	]), color)


static func _icon_rocket(canvas, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.34, r * 0.12),
		center + Vector2(-r * 0.86, r * 0.78),
		center + Vector2(-r * 0.3, r * 0.6),
	]), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(r * 0.34, r * 0.12),
		center + Vector2(r * 0.86, r * 0.78),
		center + Vector2(r * 0.3, r * 0.6),
	]), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.2, r * 0.58),
		center + Vector2(r * 0.2, r * 0.58),
		center + Vector2(0.0, r * 1.05),
	]), Color(1.0, 0.72, 0.36, 0.95))
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.42, -r * 0.12),
		center + Vector2(r * 0.34, r * 0.5),
		center + Vector2(-r * 0.34, r * 0.5),
		center + Vector2(-r * 0.42, -r * 0.12),
	]), color)
	canvas.draw_circle(center + Vector2(0.0, -r * 0.28), r * 0.18, Color("ffbd5b") if color.get_luminance() < 0.4 else Color("09213a"), true, -1.0, true)


static func _icon_star(canvas, center: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(10):
		var angle := -PI / 2.0 + index * PI / 5.0
		var length := r if index % 2 == 0 else r * 0.45
		points.append(center + Vector2(cos(angle), sin(angle)) * length)
	canvas.draw_colored_polygon(points, color)
