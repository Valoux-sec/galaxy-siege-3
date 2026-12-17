extends RefCounted
## Alertes de bord de la Faille.
##
## Le monde est rendu dans un viewport réduit puis agrandi : les aliens et les
## tirs ennemis peuvent donc être hors champ sans que le joueur les voie. Ce
## module les compte par bord et dessine un seul bandeau compact par bord,
## au-dessus du monde mais sous le HUD de la Faille.
##
## Le modèle `collect()` est pur : il ne dessine rien et peut être testé. Le
## rendu n'utilise que des primitives et une police existante, sans nouvelle
## texture ni node.

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const EDGES := ["top", "right", "bottom", "left"]
const ALERT_MARGIN := 0.0
const PILL_HEIGHT := 20.0
const PILL_PADDING := 8.0
const PILL_GAP := 10.0
const ICON_WIDTH := 7.0
const ICON_GAP := 3.0
const LABEL_SIZE := 10
const MIN_PILL_WIDTH := 78.0
const MAX_COUNT := 99
## Positions réservées, hors des panneaux du HUD, de la jauge de carburant,
## du bouton retour et du joystick tactile.
const TOP_Y := 112.0
const BOTTOM_Y := 414.0
const LEFT_X := 20.0
## Amplitude du bandeau haut autour du centre du stage (330..490 à 820).
const TOP_HALF_RANGE := 80.0
## Décalage minimal du bandeau bas par rapport au centre (230 à 820).
const BOTTOM_CENTER_OFFSET := 180.0
const LEFT_MIN_Y := 130.0
const LEFT_MAX_Y := 340.0
const EDGE_INSET := 10.0
const ENEMY_COLOR := Color(1.0, 0.36, 0.26, 1.0)
const SHOT_COLOR := Color(1.0, 0.79, 0.3, 1.0)
const ENEMY_TEXT := Color(1.0, 0.68, 0.55, 1.0)
const SHOT_TEXT := Color(1.0, 0.89, 0.56, 1.0)
const PILL_FILL := Color(0.02, 0.035, 0.05, 0.92)
const PILL_SHADOW := Color(0.0, 0.0, 0.0, 0.5)


static func collect(controller: GameController, screen_size: Vector2,
		view_origin: Vector2 = Vector2.ZERO) -> Dictionary:
	## Compte les aliens vivants et les tirs ennemis entrants qui sont hors
	## champ, par bord. `sum` sert à placer le bandeau du côté moyen.
	## `view_origin` décale la fenêtre visible dans le repère du stage (partie
	## à largeur logique étendue) ; nul pour le cadrage 820 x 480 d'origine.
	var result := {}
	for edge in EDGES:
		result[edge] = {"enemies": 0, "shots": 0, "sum": Vector2.ZERO}
	if controller == null or screen_size.x <= 0.0 or screen_size.y <= 0.0:
		return result
	var camera := controller.camera
	var center := screen_size * 0.5
	# Le tir est une menace s'il se dirige vers le vaisseau, pas seulement vers
	# le centre géométrique de l'écran.
	var aim_point := camera + center - view_origin
	if controller.ship != null:
		aim_point = controller.ship.position
	if controller.enemies != null:
		for value in controller.enemies.enemies:
			var alien := value as EnemyAlien
			if alien == null or not alien.alive():
				continue
			_add(result, alien.position - camera + view_origin, screen_size, "enemies")
		for value in controller.enemies.spies:
			var spy := value as EnemySpy
			if spy == null or not spy.alive():
				continue
			_add(result, spy.position - camera + view_origin, screen_size, "enemies")
	if controller.projectiles != null:
		for value in controller.projectiles.projectiles:
			var projectile := value as GameProjectile
			if projectile == null or projectile.finished or not projectile.is_enemy:
				continue
			if projectile.kind == "laser_beam" or projectile.reflected:
				continue
			# Un tir qui s'éloigne n'est pas une menace pour le vaisseau.
			if projectile.velocity.dot(aim_point - projectile.position) <= 0.0:
				continue
			_add(result, projectile.position - camera + view_origin, screen_size, "shots")
	return result


static func _add(result: Dictionary, screen: Vector2,
		screen_size: Vector2, category: String) -> void:
	if not _is_outside(screen, screen_size):
		return
	var edge := edge_for(screen, screen_size)
	var entry: Dictionary = result[edge]
	entry[category] = int(entry.get(category, 0)) + 1
	var sum: Vector2 = entry["sum"]
	entry["sum"] = sum + screen


static func _is_outside(screen: Vector2, screen_size: Vector2) -> bool:
	return screen.x < -ALERT_MARGIN or screen.y < -ALERT_MARGIN \
		or screen.x > screen_size.x + ALERT_MARGIN \
		or screen.y > screen_size.y + ALERT_MARGIN


static func edge_for(screen: Vector2, screen_size: Vector2) -> String:
	## Choisit le bord le plus proche en normalisant par la taille de l'écran :
	## un ennemi au-dessus reste « haut » même si l'écran est large.
	var delta := screen - screen_size * 0.5
	var nx := absf(delta.x) / maxf(1.0, screen_size.x * 0.5)
	var ny := absf(delta.y) / maxf(1.0, screen_size.y * 0.5)
	if nx >= ny:
		return "right" if delta.x > 0.0 else "left"
	return "bottom" if delta.y > 0.0 else "top"


static func total(entry: Dictionary) -> int:
	return int(entry.get("enemies", 0)) + int(entry.get("shots", 0))


static func alert_anchor(edge: String, entry: Dictionary, screen_size: Vector2,
		width: float, back_rect: Rect2 = Rect2()) -> Vector2:
	## Le bandeau reste dans une zone libre du HUD. Le côté droit est au-dessus
	## du bouton retour et sous la jauge de carburant ; le bas évite le joystick.
	## `back_rect` : bouton retour dans le repère du stage (vide = cadrage 820).
	var average := screen_size * 0.5
	var count := total(entry)
	if count > 0:
		var sum: Vector2 = entry["sum"]
		average = sum / float(count)
	var center_x := screen_size.x * 0.5
	match edge:
		"top":
			return Vector2(clampf(average.x, center_x - TOP_HALF_RANGE,
				center_x + TOP_HALF_RANGE), TOP_Y)
		"bottom":
			# Le bord droit du bandeau reste à gauche du halo du bouton retour.
			var back := back_rect if back_rect.size.x > 0.0 else GEOMETRY.back_rect()
			var min_x := maxf(0.0, center_x - BOTTOM_CENTER_OFFSET)
			var max_x := maxf(min_x, back.position.x - 10.0 - width * 0.5)
			return Vector2(clampf(average.x, min_x, max_x), BOTTOM_Y)
		"left":
			return Vector2(LEFT_X, clampf(average.y, LEFT_MIN_Y, LEFT_MAX_Y))
		_:
			# La jauge de carburant occupe le milieu du bord droit : le bandeau
			# passe au-dessus ou en dessous selon la hauteur moyenne des menaces.
			var fuel := GEOMETRY.fuel_reserve_visible_rect()
			var y := fuel.end.y + 28.0
			if average.y < fuel.get_center().y:
				y = fuel.position.y - 34.0
			return Vector2(screen_size.x - width * 0.5 - EDGE_INSET, y)


static func draw(overlay, controller: GameController,
		screen_size: Vector2, view_origin: Vector2 = Vector2.ZERO,
		back_rect: Rect2 = Rect2()) -> void:
	if controller == null or overlay == null:
		return
	var font := HangarAssets.font()
	if font == null:
		return
	var data := collect(controller, screen_size, view_origin)
	var pulse := 0.82 + 0.18 * sin(float(controller.state.time_frames) * 0.22)
	for edge in EDGES:
		var entry: Dictionary = data[edge]
		var enemies := int(entry.get("enemies", 0))
		var shots := int(entry.get("shots", 0))
		if enemies + shots <= 0:
			continue
		_draw_edge(overlay, font, edge, entry, enemies, shots, screen_size, pulse,
			back_rect)


static func _draw_edge(overlay, font: Font, edge: String,
		entry: Dictionary, enemies: int, shots: int, screen_size: Vector2,
		pulse: float, back_rect: Rect2 = Rect2()) -> void:
	var segments: Array = []
	if enemies > 0:
		segments.append({
			"icon": "enemy",
			"text": "%s %s" % [
				DataStore.get_text("UI_ALERT_ENEMY" if enemies == 1 else "UI_ALERT_ENEMIES", "default"),
				_count_text(enemies)],
			"color": ENEMY_TEXT,
		})
	if shots > 0:
		segments.append({
			"icon": "shot",
			"text": "%s %s" % [
				DataStore.get_text("UI_ALERT_SHOT" if shots == 1 else "UI_ALERT_SHOTS", "default"),
				_count_text(shots)],
			"color": SHOT_TEXT,
		})
	var width := PILL_PADDING * 2.0
	for index in range(segments.size()):
		var segment: Dictionary = segments[index]
		var text_width := font.get_string_size(str(segment["text"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
		segment["textWidth"] = text_width
		width += ICON_WIDTH + ICON_GAP + text_width
		if index < segments.size() - 1:
			width += PILL_GAP
	width = maxf(width, MIN_PILL_WIDTH)
	var center := alert_anchor(edge, entry, screen_size, width, back_rect)
	var rect := Rect2(center - Vector2(width, PILL_HEIGHT) * 0.5,
		Vector2(width, PILL_HEIGHT))
	rect.position.x = clampf(rect.position.x, 6.0, screen_size.x - width - 6.0)
	var border := ENEMY_COLOR if enemies > 0 else SHOT_COLOR
	var border_alpha := 0.62 + 0.28 * pulse
	overlay.draw_rect(Rect2(rect.position + Vector2(1, 2), rect.size),
		PILL_SHADOW, true)
	overlay.draw_rect(rect, PILL_FILL, true)
	overlay.draw_rect(rect, Color(border.r, border.g, border.b, border_alpha),
		false, 1.2)
	_draw_pointer(overlay, edge, rect, border, border_alpha)
	var x := rect.position.x + PILL_PADDING
	var baseline := rect.position.y + 13.5
	for index in range(segments.size()):
		var segment: Dictionary = segments[index]
		var icon_center := Vector2(x + ICON_WIDTH * 0.5, rect.get_center().y)
		var segment_color: Color = segment["color"]
		_draw_icon(overlay, icon_center, str(segment["icon"]), segment_color)
		x += ICON_WIDTH + ICON_GAP
		overlay.draw_string(font, Vector2(x, baseline), str(segment["text"]),
			HORIZONTAL_ALIGNMENT_LEFT, float(segment["textWidth"]), LABEL_SIZE,
			segment_color)
		x += float(segment["textWidth"])
		if index < segments.size() - 1:
			x += PILL_GAP


static func _draw_pointer(overlay, edge: String, rect: Rect2,
		color: Color, alpha: float) -> void:
	var tip: Vector2
	var base_a: Vector2
	var base_b: Vector2
	var center := rect.get_center()
	match edge:
		"top":
			tip = Vector2(center.x, rect.position.y - 5.0)
			base_a = Vector2(center.x - 4.0, rect.position.y)
			base_b = Vector2(center.x + 4.0, rect.position.y)
		"bottom":
			tip = Vector2(center.x, rect.end.y + 5.0)
			base_a = Vector2(center.x - 4.0, rect.end.y)
			base_b = Vector2(center.x + 4.0, rect.end.y)
		"left":
			tip = Vector2(rect.position.x - 5.0, center.y)
			base_a = Vector2(rect.position.x, center.y - 4.0)
			base_b = Vector2(rect.position.x, center.y + 4.0)
		_:
			tip = Vector2(rect.end.x + 5.0, center.y)
			base_a = Vector2(rect.end.x, center.y - 4.0)
			base_b = Vector2(rect.end.x, center.y + 4.0)
	overlay.draw_colored_polygon(PackedVector2Array([tip, base_a, base_b]),
		Color(color.r, color.g, color.b, alpha))


static func _draw_icon(overlay, center: Vector2, kind: String,
		color: Color) -> void:
	if kind == "enemy":
		overlay.draw_colored_polygon(PackedVector2Array([
			center + Vector2(-4, 3),
			center + Vector2(4, 3),
			center + Vector2(0, -4),
		]), color)
	else:
		# Petit losange : les tirs se distinguent des aliens même sans couleur
		# et ne ressemblent pas à un séparateur entre les deux compteurs.
		overlay.draw_colored_polygon(PackedVector2Array([
			center + Vector2(0, -4),
			center + Vector2(3, 0),
			center + Vector2(0, 4),
			center + Vector2(-3, 0),
		]), color)


static func _count_text(value: int) -> String:
	return "99+" if value > MAX_COUNT else str(value)
