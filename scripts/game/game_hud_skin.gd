## Dessin du HUD de partie et du panneau de fin (`gameHud`).
##
## Toutes les méthodes sont statiques et reçoivent le `Control` à dessiner :
## le skin ne garde aucun état. Les seules valeurs animées (`_flash`,
## `_fuel_alert_timer`, `_win_time`) sont passées en paramètre par `game_ui.gd`,
## qui reste propriétaire du temps : elles suivent les frames de simulation
## (`state.time_frames`), donc les captures `--render-game` sont reproductibles.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
## Geometrie du panneau de victoire : valeurs du JSON quand la scene
## editable `scenes/game_win_panel.tscn` n'est pas dans l'arbre.
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")


## Calque décalé : ajoute un offset horizontal aux primitives du HUD sans
## toucher aux fonctions de dessin. Les transformations locales (textures
## tournées) reçoivent l'offset une seule fois ; le retour à l'identité remet
## la cible à zéro.
class ShiftedCanvas extends RefCounted:
	var target
	var offset := Vector2.ZERO
	var _local := false

	func _init(p_target, p_offset: Vector2) -> void:
		target = p_target
		offset = p_offset

	func _at(position: Vector2) -> Vector2:
		return position if _local else position + offset

	func _rect(rect: Rect2) -> Rect2:
		return rect if _local else Rect2(rect.position + offset, rect.size)

	func draw_set_transform(position: Vector2, rotation: float = 0.0,
			scale: Vector2 = Vector2.ONE) -> void:
		if position.is_zero_approx() and is_zero_approx(rotation) \
				and scale.is_equal_approx(Vector2.ONE):
			_local = false
			target.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		_local = true
		target.draw_set_transform(position + offset, rotation, scale)

	func draw_string(font: Font, position: Vector2, text: String,
			alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
			font_size: int = 16, modulate: Color = Color.WHITE) -> void:
		target.draw_string(font, _at(position), text, alignment, width,
			font_size, modulate)

	func draw_string_outline(font: Font, position: Vector2, text: String,
			alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
			font_size: int = 16, size: int = 1,
			modulate: Color = Color.WHITE) -> void:
		target.draw_string_outline(font, _at(position), text, alignment, width,
			font_size, size, modulate)

	func draw_multiline_string(font: Font, position: Vector2, text: String,
			alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
			font_size: int = 16, max_lines: int = -1,
			modulate: Color = Color.WHITE) -> void:
		target.draw_multiline_string(font, _at(position), text, alignment, width,
			font_size, max_lines, modulate)

	func draw_rect(rect: Rect2, color: Color, filled: bool = true,
			width: float = -1.0, antialiased: bool = false) -> void:
		if width < 0.0 and not antialiased:
			target.draw_rect(_rect(rect), color, filled)
		else:
			target.draw_rect(_rect(rect), color, filled, width, antialiased)

	func draw_circle(position: Vector2, radius: float, color: Color,
			filled: bool = true, width: float = -1.0,
			antialiased: bool = false) -> void:
		if filled and width < 0.0 and not antialiased:
			target.draw_circle(_at(position), radius, color)
		else:
			target.draw_circle(_at(position), radius, color, filled, width,
				antialiased)

	func draw_arc(center: Vector2, radius: float, start_angle: float,
			end_angle: float, point_count: int, color: Color,
			width: float = -1.0, antialiased: bool = false) -> void:
		if width < 0.0 and not antialiased:
			target.draw_arc(_at(center), radius, start_angle, end_angle,
				point_count, color)
		else:
			target.draw_arc(_at(center), radius, start_angle, end_angle,
				point_count, color, width, antialiased)

	func draw_texture_rect(texture: Texture2D, rect: Rect2, tile: bool,
			modulate: Color = Color.WHITE) -> void:
		if modulate == Color.WHITE:
			target.draw_texture_rect(texture, _rect(rect), tile)
		else:
			target.draw_texture_rect(texture, _rect(rect), tile, modulate)

	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		if _local:
			target.draw_colored_polygon(points, color)
			return
		var shifted_points := PackedVector2Array()
		shifted_points.resize(points.size())
		for index in range(points.size()):
			shifted_points[index] = points[index] + offset
		target.draw_colored_polygon(shifted_points, color)


static func shifted(canvas, offset: Vector2):
	## Calque décalé horizontalement pour ancrer un groupe du HUD ; le canvas
	## d'origine est rendu tel quel quand le décalage est nul (cadrage 820).
	if canvas == null or offset.is_zero_approx():
		return canvas
	return ShiftedCanvas.new(canvas, offset)


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


static func draw(overlay, controller: GameController, mouse_position: Vector2,
		flash: float, fuel_alert_timer: float, win_time: float,
		reward_options: Array, reward_error: String,
		back_pressed: bool = false, win_panel = null,
		stage_size: Vector2 = Vector2.ZERO) -> void:
	## Point d'entrée unique appelé par `GameUI._draw()`.
	## `win_panel` : géométrie du panneau de victoire lue dans
	## `scenes/game_win_panel.tscn` (éditable). `null` (tests, captures en code)
	## fait garder les valeurs du JSON.
	## `stage_size` : largeur logique étendue (partie 20:9) ; zéro = 820 x 480.
	if controller == null:
		return
	if stage_size.x < 1.0:
		stage_size = Vector2(App.STAGE_SIZE)
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	var right = shifted(overlay, Vector2(extra, 0.0))
	var center = shifted(overlay, Vector2(extra * 0.5, 0.0))
	_draw_hud(overlay, right, center, controller, mouse_position, flash,
		back_pressed, extra)
	_draw_wave_banner(center, controller)
	if fuel_alert_timer > 0.0:
		_draw_fuel_alert(center, fuel_alert_timer)
	if controller.state.is_finished() and not controller.farm_mode:
		_draw_end_panel(overlay, center, controller, mouse_position, win_time,
			reward_options, reward_error, win_panel, stage_size)


static func _draw_hud(overlay, right, center, controller: GameController,
		mouse_position: Vector2, flash: float, back_pressed: bool,
		extra: float) -> void:
	## `right` : bord droit (cristaux, carburant, retour) ; `center` : bandeau
	## et pointeur centrés ; `overlay` : repère du joystick, ancré à gauche.
	_draw_crystals(right, controller)
	_draw_fuel(right, controller, flash)
	_draw_pause_button(right, mouse_position - Vector2(extra, 0.0), false)
	_draw_back_button(right, mouse_position - Vector2(extra, 0.0), back_pressed)
	# La Faille n'a aucun objectif de campagne : pas de flèche ni de distance.
	if not controller.farm_mode:
		_draw_objective_pointer(center, controller)


static func draw_corner_accents(overlay, rect: Rect2, size: float,
		color: Color) -> void:
	## Coins vifs du design system : quatre carrés d'accent, sans arrondi.
	var corner := minf(size, minf(rect.size.x, rect.size.y) * 0.5)
	if corner <= 0.0:
		return
	overlay.draw_rect(Rect2(rect.position, Vector2(corner, corner)), color, true)
	overlay.draw_rect(Rect2(rect.position + Vector2(rect.size.x - corner, 0.0),
		Vector2(corner, corner)), color, true)
	overlay.draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y - corner),
		Vector2(corner, corner)), color, true)
	overlay.draw_rect(Rect2(rect.end - Vector2(corner, corner),
		Vector2(corner, corner)), color, true)


static func _polygon(center: Vector2, points: Array,
		scale_value: float = 1.0) -> PackedVector2Array:
	var result := PackedVector2Array()
	for value in points:
		result.append(center + (value as Vector2) * scale_value)
	return result


static func _draw_crystal_icon(overlay, at: Vector2) -> void:
	## Gemme à facettes, entièrement polygonale et à angles droits.
	var shape := [Vector2(0, -8), Vector2(6, -3), Vector2(6, 4),
		Vector2(0, 8), Vector2(-6, 4), Vector2(-6, -3)]
	overlay.draw_colored_polygon(_polygon(at, shape, 1.0),
		GEOMETRY.CRYSTAL_ICON_OUTLINE)
	overlay.draw_colored_polygon(_polygon(at, shape, 0.78),
		GEOMETRY.CRYSTAL_ICON_FILL)
	overlay.draw_colored_polygon(_polygon(at, [Vector2(0, -8),
		Vector2(6, -3), Vector2(0, -1), Vector2(-6, -3)], 0.78),
		GEOMETRY.CRYSTAL_ICON_LIGHT)
	overlay.draw_colored_polygon(_polygon(at, [Vector2(0, -1),
		Vector2(6, -3), Vector2(6, 4), Vector2(0, 8)], 0.78),
		GEOMETRY.CRYSTAL_ICON_DARK)


static func draw_crystal_counter(overlay, value: String) -> void:
	## Compteur de cristaux : panneau rectangulaire, icône gemme et valeur à
	## droite (même position, même largeur et même couleur de texte).
	var rect := GEOMETRY.CRYSTAL_PANEL_RECT
	overlay.draw_rect(rect, GEOMETRY.CRYSTAL_PANEL_FILL, true)
	overlay.draw_rect(Rect2(rect.position.x + 28.0, rect.position.y + 3.0, 1.0,
		rect.size.y - 6.0), GEOMETRY.CRYSTAL_PANEL_DIVIDER, true)
	_draw_crystal_icon(overlay, GEOMETRY.CRYSTAL_ICON_POSITION)
	draw_corner_accents(overlay, rect, 3.0, GEOMETRY.CRYSTAL_PANEL_ACCENT)
	overlay.draw_rect(rect, GEOMETRY.CRYSTAL_PANEL_BORDER, false, 1.0)
	overlay.draw_string(HangarAssets.font(), GEOMETRY.CRYSTAL_TEXT_POSITION, value,
		HORIZONTAL_ALIGNMENT_RIGHT, GEOMETRY.CRYSTAL_TEXT_WIDTH,
		GEOMETRY.CRYSTAL_TEXT_SIZE, GEOMETRY.CRYSTAL_TEXT_COLOR)


static func _draw_crystals(overlay, controller: GameController) -> void:
	draw_crystal_counter(overlay, str(controller.crystals_display()))


static func _draw_wave_banner(overlay, controller: GameController) -> void:
	if controller.enemies == null:
		return
	if controller.enemies.wave_banner_frames <= 0:
		return
	var alpha := minf(1.0, float(controller.enemies.wave_banner_frames) / GEOMETRY.WAVE_FADE_FRAMES)
	var font := HangarAssets.font()
	var label := str(controller.enemies.wave_banner)
	var font_size: int = GEOMETRY.WAVE_SIZE
	while font_size > GEOMETRY.WAVE_MIN_SIZE and font.get_string_size(label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > GEOMETRY.WAVE_WIDTH:
		font_size -= 1
	overlay.draw_string(font, GEOMETRY.WAVE_POSITION,
		label, HORIZONTAL_ALIGNMENT_CENTER,
		GEOMETRY.WAVE_WIDTH, font_size, GEOMETRY.WAVE_COLOR)


## Couleur du carburant : ambre normal, rouge pulsé sous le seuil d'alerte.
## Isolée pour être testable sans rendu.
static func fuel_reserve_fill_color(ratio: float, flash: float) -> Color:
	if ratio < GEOMETRY.FUEL_RESERVE_LOW_RATIO:
		var pulse := 0.7 + 0.3 * sin(flash * GEOMETRY.FUEL_RESERVE_LOW_SPEED)
		return Color(GEOMETRY.FUEL_RESERVE_LOW_COLOR.r,
			GEOMETRY.FUEL_RESERVE_LOW_COLOR.g, GEOMETRY.FUEL_RESERVE_LOW_COLOR.b,
			GEOMETRY.FUEL_RESERVE_LOW_COLOR.a * pulse)
	return GEOMETRY.FUEL_RESERVE_FILL_COLOR


static func _draw_fuel_pump_icon(overlay, at: Vector2, color: Color) -> void:
	## Pictogramme de pompe à essence à angles droits (corps, socle, pistolet).
	overlay.draw_rect(Rect2(at.x - 7.0, at.y - 7.0, 9.0, 14.0), color, true)
	overlay.draw_rect(Rect2(at.x - 5.0, at.y - 4.0, 5.0, 4.0),
		GEOMETRY.FUEL_RESERVE_FRAME_RAISED, true)
	overlay.draw_rect(Rect2(at.x - 10.0, at.y + 6.0, 12.0, 2.0), color, true)
	overlay.draw_rect(Rect2(at.x + 2.0, at.y - 4.0, 2.0, 7.0), color, true)
	overlay.draw_rect(Rect2(at.x + 2.0, at.y - 4.0, 5.0, 2.0), color, true)


static func draw_fuel_gauge(overlay, ratio: float, flash: float) -> void:
	## Jauge de carburant à coins vifs : cadre rectangulaire, bandeau avec pompe
	## et repère F, fenêtre graduée avec repère E et remplissage montant inchangé.
	## Sous le seuil d'alerte, le remplissage et les accents passent au rouge pulsé.
	ratio = clampf(ratio, 0.0, 1.0)
	var rect := GEOMETRY.fuel_reserve_visible_rect()
	var window := GEOMETRY.fuel_reserve_window()
	var inner := GEOMETRY.fuel_reserve_inner_window()
	var low := ratio < GEOMETRY.FUEL_RESERVE_LOW_RATIO
	var accent := fuel_reserve_fill_color(ratio, flash) if low \
		else GEOMETRY.FUEL_RESERVE_FRAME_ACCENT
	var border := GEOMETRY.FUEL_RESERVE_FRAME_LOW_BORDER if low \
		else GEOMETRY.FUEL_RESERVE_FRAME_BORDER
	overlay.draw_rect(rect, GEOMETRY.FUEL_RESERVE_FRAME_FILL, true)
	var header := Rect2(rect.position + Vector2(6.0, 6.0),
		Vector2(rect.size.x - 12.0, 22.0))
	overlay.draw_rect(header, GEOMETRY.FUEL_RESERVE_FRAME_RAISED, true)
	overlay.draw_rect(header, Color(border.r, border.g, border.b, 0.55), false, 1.0)
	_draw_fuel_pump_icon(overlay, header.position + Vector2(22.0, 11.0), accent)
	overlay.draw_string(HangarAssets.font(),
		header.position + Vector2(34.0, 15.5), "F", HORIZONTAL_ALIGNMENT_LEFT,
		GEOMETRY.FUEL_RESERVE_LETTER_WIDTH, GEOMETRY.FUEL_RESERVE_LETTER_SIZE,
		Color(accent.r, accent.g, accent.b, 0.95))
	var bars_x := header.end.x - 31.0
	for index in range(3):
		overlay.draw_rect(Rect2(bars_x + float(index) * 9.0,
			header.position.y + 8.0, 5.0, 6.0),
			Color(accent.r, accent.g, accent.b, 0.9), true)
	overlay.draw_rect(Rect2(rect.position.x + 18.0, rect.end.y - 10.0,
		rect.size.x - 36.0, 3.0), accent, true)
	# Fenêtre : fond sombre, remplissage montant, séparateurs de quart.
	overlay.draw_rect(window, GEOMETRY.FUEL_RESERVE_BACK_COLOR, true)
	if ratio > 0.0:
		var fill := GEOMETRY.fuel_reserve_fill_rect(ratio)
		overlay.draw_rect(fill, fuel_reserve_fill_color(ratio, flash), true)
		var surface := GEOMETRY.FUEL_RESERVE_FILL_TOP_COLOR if not low \
			else Color(1.0, 0.82, 0.66, 0.78)
		overlay.draw_rect(Rect2(fill.position.x, fill.position.y, fill.size.x,
			GEOMETRY.FUEL_RESERVE_SURFACE_HEIGHT), surface, true)
	for index in range(1, 4):
		var line_y := inner.position.y + inner.size.y * float(index) / 4.0
		overlay.draw_rect(Rect2(inner.position.x, line_y - 0.5, inner.size.x, 1.0),
			GEOMETRY.FUEL_RESERVE_GRID_COLOR, true)
	overlay.draw_rect(window, Color(border.r, border.g, border.b, 0.85), false, 1.0)
	# Graduations à gauche de la fenêtre.
	for index in range(5):
		var fraction := float(index) / 4.0
		var tick_y := inner.end.y - inner.size.y * fraction
		var tick_color := accent if (low or fraction <= ratio + 0.001) \
			else GEOMETRY.FUEL_RESERVE_TICK_COLOR
		overlay.draw_rect(Rect2(inner.position.x - 10.0, tick_y - 1.0, 6.0, 2.0),
			tick_color, true)
	# Repère E en bas à droite de la fenêtre, lisible sur le carburant ou le fond.
	var letter_pos := Vector2(window.end.x - 4.0, window.end.y - 4.0)
	overlay.draw_string_outline(HangarAssets.font(), letter_pos, "E",
		HORIZONTAL_ALIGNMENT_RIGHT, GEOMETRY.FUEL_RESERVE_LETTER_WIDTH,
		GEOMETRY.FUEL_RESERVE_LETTER_SIZE, 2, Color(0.03, 0.06, 0.09, 0.9))
	overlay.draw_string(HangarAssets.font(), letter_pos, "E",
		HORIZONTAL_ALIGNMENT_RIGHT, GEOMETRY.FUEL_RESERVE_LETTER_WIDTH,
		GEOMETRY.FUEL_RESERVE_LETTER_SIZE, Color(0.95, 0.97, 1.0, 0.94))
	overlay.draw_rect(rect, border, false, 1.0)
	draw_corner_accents(overlay, rect, 4.0, accent)


static func _draw_fuel(overlay, controller: GameController, flash: float) -> void:
	var ship := controller.ship
	var total := float(maxi(1, ship.total_fuel))
	draw_fuel_gauge(overlay, ship.current_fuel / total, flash)


static func _draw_fuel_alert(overlay, timer: float) -> void:
	var alpha := minf(1.0, timer / GEOMETRY.ALERT_FADE_TIME)
	overlay.draw_rect(GEOMETRY.ALERT_RECT,
		Color(GEOMETRY.ALERT_FILL.r, GEOMETRY.ALERT_FILL.g, GEOMETRY.ALERT_FILL.b,
			GEOMETRY.ALERT_FILL.a * alpha), true)
	overlay.draw_rect(GEOMETRY.ALERT_RECT,
		Color(GEOMETRY.ALERT_BORDER.r, GEOMETRY.ALERT_BORDER.g, GEOMETRY.ALERT_BORDER.b,
			GEOMETRY.ALERT_BORDER.a * alpha), false, 1.0)
	overlay.draw_string(HangarAssets.font(), GEOMETRY.ALERT_TITLE_POSITION,
		_t("UI_HUD_FUEL_ALERT_TITLE"), HORIZONTAL_ALIGNMENT_LEFT,
		GEOMETRY.ALERT_TITLE_WIDTH, GEOMETRY.ALERT_TITLE_SIZE,
		Color(GEOMETRY.ALERT_TITLE_COLOR.r, GEOMETRY.ALERT_TITLE_COLOR.g,
			GEOMETRY.ALERT_TITLE_COLOR.b, GEOMETRY.ALERT_TITLE_COLOR.a * alpha))
	overlay.draw_multiline_string(HangarAssets.font(), GEOMETRY.ALERT_TEXT_POSITION,
		_t("UI_HUD_FUEL_ALERT_TEXT"), HORIZONTAL_ALIGNMENT_LEFT,
		GEOMETRY.ALERT_TEXT_WIDTH, GEOMETRY.ALERT_TEXT_SIZE, GEOMETRY.ALERT_TEXT_LINES,
		Color(GEOMETRY.ALERT_TEXT_COLOR.r, GEOMETRY.ALERT_TEXT_COLOR.g,
			GEOMETRY.ALERT_TEXT_COLOR.b, GEOMETRY.ALERT_TEXT_COLOR.a * alpha))


static func back_button_rect(rect: Rect2, pressed: bool = false) -> Rect2:
	## Corps réellement dessiné : le rectangle d'origine, réduit à l'appui.
	return back_press_rect(rect) if pressed else rect


static func back_icon_rect(rect: Rect2) -> Rect2:
	## Boîte de l'icône de sortie, centrée dans le bouton.
	return Rect2(rect.get_center() - GEOMETRY.BACK_ICON_SIZE * 0.5,
		GEOMETRY.BACK_ICON_SIZE)


static func _draw_back_icon(overlay, center: Vector2, color: Color) -> void:
	## Flèche de sortie à angles droits : support en U, hampe et pointe.
	overlay.draw_rect(Rect2(center.x - 14.0, center.y - 11.0, 3.0, 22.0), color, true)
	overlay.draw_rect(Rect2(center.x - 14.0, center.y - 11.0, 9.0, 3.0), color, true)
	overlay.draw_rect(Rect2(center.x - 14.0, center.y + 8.0, 9.0, 3.0), color, true)
	overlay.draw_rect(Rect2(center.x - 7.0, center.y - 1.5, 13.0, 3.0), color, true)
	overlay.draw_colored_polygon(PackedVector2Array([
		center + Vector2(3, -8), center + Vector2(14, 0), center + Vector2(3, 8),
	]), color)


static func _draw_pause_button(overlay, mouse_position: Vector2,
		pressed: bool) -> void:
	## Bouton pause du HUD : panneau sombre à coins vifs et deux barres.
	var rect := GEOMETRY.pause_rect()
	var hovered := rect.has_point(mouse_position)
	if hovered or pressed:
		overlay.draw_rect(rect.grow(2.0), GEOMETRY.PAUSE_BUTTON_GLOW, true)
	var fill := GEOMETRY.PAUSE_BUTTON_FILL_PRESSED if pressed \
		else (GEOMETRY.PAUSE_BUTTON_FILL_HOVER if hovered else GEOMETRY.PAUSE_BUTTON_FILL)
	var border := GEOMETRY.PAUSE_BUTTON_BORDER_HOVER if hovered or pressed \
		else GEOMETRY.PAUSE_BUTTON_BORDER
	var body := rect.grow(-1.0) if pressed else rect
	overlay.draw_rect(body, fill, true)
	overlay.draw_rect(body, border, false, 1.0)
	draw_corner_accents(overlay, body, 4.0,
		GEOMETRY.PAUSE_BUTTON_ACCENT if not pressed else Color(0.55, 1.0, 0.86, 0.6))
	var center := body.get_center()
	var bar_height := 20.0 if not pressed else 18.0
	var bar_width := 5.0
	var gap := 7.0
	var left_bar := Rect2(center.x - gap * 0.5 - bar_width,
		center.y - bar_height * 0.5, bar_width, bar_height)
	var right_bar := Rect2(center.x + gap * 0.5,
		center.y - bar_height * 0.5, bar_width, bar_height)
	overlay.draw_rect(left_bar, GEOMETRY.PAUSE_BUTTON_ICON, true)
	overlay.draw_rect(right_bar, GEOMETRY.PAUSE_BUTTON_ICON, true)


static func _draw_back_button(overlay, mouse_position: Vector2,
		pressed: bool) -> void:
	## Bouton rouge d'extraction (et retour au hangar) : rectangle à coins vifs,
	## halo rectangulaire au survol et corps réduit à l'appui.
	var rect := GEOMETRY.back_rect()
	var hovered := rect.has_point(mouse_position)
	var body := back_button_rect(rect, pressed)
	if hovered or pressed:
		overlay.draw_rect(rect.grow(2.0), GEOMETRY.BACK_BUTTON_GLOW, true)
	var fill := GEOMETRY.BACK_BUTTON_FILL_PRESSED if pressed \
		else (GEOMETRY.BACK_BUTTON_FILL_HOVER if hovered else GEOMETRY.BACK_BUTTON_FILL)
	var border := GEOMETRY.BACK_BUTTON_BORDER_PRESSED if pressed \
		else (GEOMETRY.BACK_BUTTON_BORDER_HOVER if hovered else GEOMETRY.BACK_BUTTON_BORDER)
	overlay.draw_rect(body, fill, true)
	overlay.draw_rect(body.grow(-4.0), Color(border.r, border.g, border.b, 0.32), false, 1.0)
	overlay.draw_rect(body, border, false, 1.0)
	var accent := Color(GEOMETRY.BACK_BUTTON_ACCENT.r, GEOMETRY.BACK_BUTTON_ACCENT.g,
		GEOMETRY.BACK_BUTTON_ACCENT.b,
		0.75 if pressed else GEOMETRY.BACK_BUTTON_ACCENT.a)
	draw_corner_accents(overlay, body, 4.0, accent)
	_draw_back_icon(overlay, body.get_center(), GEOMETRY.BACK_BUTTON_ICON)


static func draw_joystick_knob(overlay, at: Vector2, scale_value: float = 1.0,
		tint: Color = Color.WHITE) -> void:
	## Bouton du joystick, partagé par le repère fixe du HUD et le joystick
	## tactile libre dessiné par GameScreen. `tint` porte l'opacité réglable.
	var radius := GEOMETRY.JOYSTICK_KNOB_RADIUS * scale_value
	var fill := GEOMETRY.JOYSTICK_KNOB_FILL
	var edge := GEOMETRY.JOYSTICK_KNOB_EDGE
	overlay.draw_circle(at, radius, Color(fill.r, fill.g, fill.b, fill.a * tint.a))
	overlay.draw_arc(at, radius, 0.0, TAU, GEOMETRY.JOYSTICK_ARC_POINTS,
		Color(edge.r, edge.g, edge.b, edge.a * tint.a),
		maxf(1.0, GEOMETRY.JOYSTICK_KNOB_WIDTH * scale_value))


static func draw_joystick_base(overlay, at: Vector2, scale_value: Vector2 = Vector2.ONE,
		tint: Color = Color.WHITE) -> void:
	var texture := HangarAssets.texture(GEOMETRY.JOYSTICK_TEXTURE)
	if texture == null:
		return
	_draw_centered(overlay, texture, at, 0.0, scale_value, tint)


static func _draw_objective_pointer(overlay, controller: GameController) -> void:
	var objective := controller.objective
	if objective.activated and objective.hp <= 0:
		return
	var screen := objective.position - controller.camera
	var direction := (screen - GEOMETRY.POINTER_CENTER)
	if direction.length_squared() < GEOMETRY.POINTER_MIN_DIRECTION_SQ:
		direction = Vector2.UP
	var inside := screen.x > GEOMETRY.POINTER_EDGE_LEFT \
		and screen.x < GEOMETRY.POINTER_EDGE_RIGHT \
		and screen.y > GEOMETRY.POINTER_EDGE_TOP \
		and screen.y < GEOMETRY.POINTER_EDGE_BOTTOM
	var marker := screen if inside \
		else GEOMETRY.POINTER_CENTER + direction.normalized() * GEOMETRY.POINTER_RANGE
	marker.x = clampf(marker.x, GEOMETRY.POINTER_EDGE_LEFT, GEOMETRY.POINTER_EDGE_RIGHT)
	marker.y = clampf(marker.y, GEOMETRY.POINTER_MARGIN_Y.x, GEOMETRY.POINTER_MARGIN_Y.y)
	var texture := HangarAssets.texture(GEOMETRY.POINTER_TEXTURE)
	if texture != null:
		_draw_centered(overlay, texture, marker, direction.angle(),
			GEOMETRY.POINTER_SCALE, GEOMETRY.POINTER_TINT)
	var distance := int(controller.ship.position.distance_to(objective.position)
		/ GEOMETRY.POINTER_DISTANCE_DIVISOR)
	overlay.draw_string(HangarAssets.font(), marker + GEOMETRY.POINTER_DISTANCE_OFFSET,
		str(distance), HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.POINTER_DISTANCE_WIDTH,
		GEOMETRY.POINTER_DISTANCE_SIZE, GEOMETRY.POINTER_DISTANCE_COLOR)


static func _draw_end_panel(overlay, center, controller: GameController,
		mouse_position: Vector2, win_time: float, reward_options: Array,
		reward_error: String, win_panel = null,
		stage_size: Vector2 = Vector2.ZERO) -> void:
	## `win_panel` : géométrie lue dans `scenes/game_win_panel.tscn` (éditable)
	## ; `null` garde les valeurs du JSON. `overlay` : canvas du stage (voile
	## plein écran) ; `center` : canvas décalé du panneau centré.
	var won := controller.state.phase == GameState.Phase.WON
	var geom = win_panel if win_panel != null else WIN_PANEL.defaults()
	if stage_size.x < 1.0:
		stage_size = Vector2(App.STAGE_SIZE)
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	mouse_position -= Vector2(extra * 0.5, 0.0)
	# Fond semi-transparent : couvre toute la largeur logique du stage.
	overlay.draw_rect(Rect2(geom.scrim.position,
		Vector2(stage_size.x, geom.scrim.size.y)), GEOMETRY.END_SCRIM_COLOR, true)
	overlay = center

	# Panneau central à coins vifs, partagé avec la Faille et l'aperçu éditeur.
	draw_end_panel_frame(overlay, end_panel_frame_rect(geom))

	# Titre réel : MTextField `title` de win_panel. La texture 5 est un aplat
	# noir (`Pic_fill_black`) : la dessiner cachait le panneau et le décor.
	var title := _t("UI_WIN_TITLE_WON" if won else "UI_WIN_TITLE_LOST")
	var font := HangarAssets.font()
	# `y` du champ d'origine sert d'ancrage : la ligne de base descend de la
	# demi-hauteur des capitales pour poser le texte sous le cadre du panneau.
	var title_pos := Vector2(
		geom.title.x - GEOMETRY.END_TITLE_WIDTH / 2.0,
		geom.title.y + font.get_ascent(GEOMETRY.END_TITLE_SIZE) * 0.5)
	overlay.draw_string_outline(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER,
		GEOMETRY.END_TITLE_WIDTH, GEOMETRY.END_TITLE_SIZE,
		GEOMETRY.END_TITLE_OUTLINE_SIZE, GEOMETRY.END_TITLE_OUTLINE_COLOR)
	overlay.draw_string(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER,
		GEOMETRY.END_TITLE_WIDTH, GEOMETRY.END_TITLE_SIZE, GEOMETRY.END_TITLE_COLOR)

	if not won:
		# La défaite n'a pas de récompense à choisir : le bouton OK ramène au
		# hangar (même rectangle que la victoire sans choix).
		_draw_win_ok_button(overlay, geom, mouse_position)
		return

	_draw_win_story(overlay, controller, geom, reward_error)
	if reward_options.size() > 1:
		# Deux choix : slot gauche puis droit, et consigne de choix.
		_draw_win_reward_slot(overlay, controller, geom, reward_options, 0, win_time,
			mouse_position)
		_draw_win_reward_slot(overlay, controller, geom, reward_options, 1, win_time,
			mouse_position)
		overlay.draw_string(HangarAssets.font(), geom.pick.position,
			_t("UI_WIN_PICK"), HORIZONTAL_ALIGNMENT_LEFT,
			geom.pick.size.x, GEOMETRY.END_PICK_SIZE, GEOMETRY.END_PICK_COLOR)
	elif reward_options.size() == 1:
		# Une seule récompense : pas de choix, le bouton OK la valide.
		_draw_win_single_reward(overlay, controller, reward_options[0], geom,
			mouse_position)
	else:
		_draw_win_ok_button(overlay, geom, mouse_position)


static func _draw_win_story(overlay, controller: GameController,
		geom, reward_error: String) -> void:
	## Infos de base (secteur, temps, modules, ressources, cristaux).
	var font := HangarAssets.font()
	overlay.draw_string(font, geom.sector.position,
		_t("UI_WIN_SECTOR") % [controller.state.level_number, _format_time(controller)],
		HORIZONTAL_ALIGNMENT_CENTER, geom.sector.size.x,
		GEOMETRY.END_SECTOR_SIZE, GEOMETRY.END_SECTOR_COLOR)

	var alive := controller.ship.alive_modules().size()
	## Trois lignes au plus pour rester au-dessus des slots de récompense.
	var lines := [
		_t("UI_WIN_MODULES") % [
			alive, controller.ship.modules.size(), controller.environment.resources_stored],
		_t("UI_WIN_CRYSTALS") % [
			controller.crystals_display(), controller.state.reward_crystals],
	]
	var grabber_level := 0
	if controller.ship.source_state != null:
		grabber_level = int(controller.ship.source_state.pending_reward.get("grabber", 0))
	if grabber_level > 0:
		lines.append(_t("UI_WIN_GRABBER_UNLOCKED") % [
			ProgressRules.module_name(25, 0), grabber_level])
	else:
		lines.append(_t("UI_WIN_CORE_DESTROYED"))

	var index := 0
	for line in lines:
		overlay.draw_string(font, Vector2(geom.lines.position.x,
			geom.lines.position.y + index * GEOMETRY.END_LINES_STEP), line,
			HORIZONTAL_ALIGNMENT_CENTER, geom.lines.size.x,
			GEOMETRY.END_LINES_SIZE, GEOMETRY.END_LINES_COLOR)
		index += 1
	if not reward_error.is_empty():
		overlay.draw_string(font, geom.error.position, reward_error,
			HORIZONTAL_ALIGNMENT_LEFT, geom.error.size.x,
			GEOMETRY.END_ERROR_SIZE, GEOMETRY.END_ERROR_COLOR)


static func end_panel_frame_rect(geom) -> Rect2:
	## Le cadre du panneau s'arrête au-dessus des noms de modules, dessinés
	## sous le panneau comme dans l'original.
	var rect: Rect2 = geom.panel
	var height := maxf(60.0, rect.size.y - GEOMETRY.END_PANEL_BOTTOM_TRIM)
	return Rect2(rect.position, Vector2(rect.size.x, height))


static func draw_end_panel_frame(overlay, rect: Rect2,
		footer_height: float = GEOMETRY.END_PANEL_FOOTER_HEIGHT) -> void:
	## Cadre du panneau de fin : fond, bandeau de titre, bande basse, accolades
	## de coins et bordure, tout en rectangles à coins vifs.
	overlay.draw_rect(rect, GEOMETRY.END_PANEL_FILL, true)
	var header_height := minf(GEOMETRY.END_PANEL_HEADER_HEIGHT, rect.size.y * 0.25)
	overlay.draw_rect(Rect2(rect.position, Vector2(rect.size.x, header_height)),
		GEOMETRY.END_PANEL_HEADER_FILL, true)
	var footer := clampf(footer_height, 24.0,
		maxf(24.0, rect.size.y - header_height - 12.0))
	var footer_top := rect.end.y - footer
	overlay.draw_rect(Rect2(rect.position.x, footer_top, rect.size.x, footer),
		GEOMETRY.END_PANEL_FOOTER_FILL, true)
	overlay.draw_rect(Rect2(rect.position.x + 12.0, rect.position.y + header_height,
		rect.size.x - 24.0, 1.0), GEOMETRY.END_PANEL_SEPARATOR, true)
	overlay.draw_rect(Rect2(rect.position.x + 12.0, footer_top,
		rect.size.x - 24.0, 1.0), GEOMETRY.END_PANEL_SEPARATOR, true)
	overlay.draw_rect(rect.grow(-6.0), GEOMETRY.END_PANEL_INNER_BORDER, false, 1.0)
	draw_corner_accents(overlay, rect, GEOMETRY.END_PANEL_CORNER_SIZE,
		GEOMETRY.END_PANEL_ACCENT)
	overlay.draw_rect(rect, GEOMETRY.END_PANEL_BORDER, false, 1.0)


static func draw_win_arrow(overlay, at: Vector2, alpha: float) -> void:
	## Flèche de récompense à coins vifs : rectangle pour la hampe, triangle pour
	## la pointe, contour sombre d'un pixel.
	if alpha <= 0.0:
		return
	var outline := Color(GEOMETRY.WIN_ARROW_OUTLINE.r, GEOMETRY.WIN_ARROW_OUTLINE.g,
		GEOMETRY.WIN_ARROW_OUTLINE.b, GEOMETRY.WIN_ARROW_OUTLINE.a * alpha)
	var fill := Color(GEOMETRY.WIN_ARROW_FILL.r, GEOMETRY.WIN_ARROW_FILL.g,
		GEOMETRY.WIN_ARROW_FILL.b, GEOMETRY.WIN_ARROW_FILL.a * alpha)
	overlay.draw_rect(Rect2(at.x - 15.0, at.y - 6.0, 17.0, 12.0), outline, true)
	overlay.draw_colored_polygon(PackedVector2Array([
		at + Vector2(1, -11), at + Vector2(16, 0), at + Vector2(1, 11),
	]), outline)
	overlay.draw_rect(Rect2(at.x - 14.0, at.y - 5.0, 15.0, 10.0), fill, true)
	overlay.draw_colored_polygon(PackedVector2Array([
		at + Vector2(1, -9.5), at + Vector2(14, 0), at + Vector2(1, 9.5),
	]), fill)


static func _draw_check_icon(overlay, center: Vector2, color: Color) -> void:
	## Coche pleine à angles vifs, tracée en un seul polygone concave.
	overlay.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-14.77, 0.77), center + Vector2(-2.91, 12.63),
		center + Vector2(15.86, -8.33), center + Vector2(12.14, -11.67),
		center + Vector2(-3.11, 5.35), center + Vector2(-11.23, -2.77),
	]), color)


static func draw_win_button(overlay, rect: Rect2, hovered: bool = false) -> void:
	## Bouton OK / choix à coins vifs : carré vert, accents de coins et coche.
	if hovered:
		overlay.draw_rect(rect.grow(3.0), GEOMETRY.WIN_BUTTON_GLOW, true)
	overlay.draw_rect(rect, GEOMETRY.WIN_BUTTON_FILL_HOVER if hovered
		else GEOMETRY.WIN_BUTTON_FILL, true)
	overlay.draw_rect(rect.grow(-4.0), GEOMETRY.WIN_BUTTON_INNER_BORDER, false, 1.0)
	overlay.draw_rect(rect, GEOMETRY.WIN_BUTTON_BORDER_HOVER if hovered
		else GEOMETRY.WIN_BUTTON_BORDER, false, 1.0)
	draw_corner_accents(overlay, rect, 4.0, GEOMETRY.WIN_BUTTON_ACCENT)
	_draw_check_icon(overlay, rect.get_center(), GEOMETRY.WIN_BUTTON_CHECK)


static func _draw_win_ok_button(overlay, geom, mouse_position: Vector2) -> void:
	## Pas de choix à faire : bouton OK centré.
	var rect: Rect2 = geom.ok
	draw_win_button(overlay, rect, rect.has_point(mouse_position))


static func _draw_win_single_reward(overlay, controller: GameController,
		option: Dictionary, geom, mouse_position: Vector2) -> void:
	## Une seule récompense : le module est centré au-dessus du bouton OK.
	## Le clic et le survol lisent le même rectangle que ce dessin
	## (`GameUI.WIN_OK_RECT`, aligné sur `geom.ok` par `set_win_panel_layout`).
	var ok_rect: Rect2 = geom.ok
	var module_y: float = GEOMETRY.win_module_left_pos().y
	if not geom.slots.is_empty() and not geom.slots[0].is_empty():
		module_y = geom.slots[0]["module"].y
	_draw_win_module(overlay, controller, option,
		Vector2(ok_rect.get_center().x, module_y))
	_draw_win_ok_button(overlay, geom, mouse_position)
	var font := HangarAssets.font()
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	overlay.draw_string(font, ok_rect.get_center() + GEOMETRY.WIN_NAME_OFFSET,
		ProgressRules.module_name(type_id, level), HORIZONTAL_ALIGNMENT_CENTER,
		GEOMETRY.WIN_NAME_WIDTH, GEOMETRY.WIN_NAME_SIZE, GEOMETRY.WIN_NAME_COLOR)


static func _draw_win_reward_slot(overlay, controller: GameController,
		geom, reward_options: Array, index: int, win_time: float,
		mouse_position: Vector2) -> void:
	## Dessine un slot de récompense LevelCongrats :
	## - Module tourné -90° (scale 0.8)
	## - Flèches vectorielles à coins vifs, la seconde pulsée
	## - Bouton de choix à coins vifs
	if index < 0 or index >= geom.slots.size() or index >= reward_options.size():
		return
	var slot: Dictionary = geom.slots[index]
	if slot.is_empty():
		return
	var option: Dictionary = reward_options[index]
	var btn_rect: Rect2 = slot["button"]
	var hovered_btn := btn_rect.has_point(mouse_position)

	# Module preview (comme mb1/mb2 dans win_panel)
	_draw_win_module(overlay, controller, option, slot["module"])

	# Flèches vectorielles : direction de la récompense, puis repère pulsé.
	draw_win_arrow(overlay, slot["arrow"], GEOMETRY.WIN_ARROW_TINT.a)
	var pulse_alpha := GEOMETRY.WIN_HIGHLIGHT_PULSE_BASE \
		+ GEOMETRY.WIN_HIGHLIGHT_PULSE_AMPLITUDE * sin(win_time * GEOMETRY.WIN_HIGHLIGHT_PULSE_SPEED + float(index))
	draw_win_arrow(overlay, slot["highlight"], pulse_alpha)

	# Bouton de choix à coins vifs.
	draw_win_button(overlay, btn_rect, hovered_btn)

	# Nom du module sous le bouton
	var font := HangarAssets.font()
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	overlay.draw_string(font, slot["name"].position,
		ProgressRules.module_name(type_id, level), HORIZONTAL_ALIGNMENT_CENTER,
		slot["name"].size.x, GEOMETRY.WIN_NAME_SIZE, GEOMETRY.WIN_NAME_COLOR)


static func _draw_win_module(overlay, controller: GameController,
		option: Dictionary, at: Vector2) -> void:
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	if controller == null or controller.ship.source_state == null:
		return
	var module := controller.ship.source_state.catalog.make_module(type_id, level)
	if module == null:
		return
	for value in HangarAssets.module_layers(module,
			controller.ship.source_state.ship_level):
		var layer: Dictionary = value
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		# Taille LOGIQUE du PNG : les modules à bouton (55/56/57) et leur
		# châssis sont des PNG HD de 328 x 328 à 416 x 400. Les dessiner à leur
		# taille de fichier faisait déborder l'icône du slot de récompense.
		var texture_size := HangarAssets.display_size(texture)
		var layer_scale: Vector2 = layer.get("scale", Vector2.ONE)
		var icon_offset: Vector2 = layer.get("offset", Vector2.ZERO)
		# Ignorer la barre de PV statique (même logique que _draw_reward_choice)
		if icon_offset == GEOMETRY.HEALTH_BAR_OFFSET and layer_scale == GEOMETRY.HEALTH_BAR_SCALE:
			continue
		# Dans LevelCongrats, le module est tourné de -90° (r = -1.57).
		# Les arts fournis (réservoir, cabine) portent leur propre rotation de
		# compensation : elle doit être ajoutée ici aussi, sinon ils sont couchés.
		var layer_rotation := float(layer.get("rotation", 0.0))
		overlay.draw_set_transform(at, GEOMETRY.WIN_MODULE_ROTATION + layer_rotation,
			Vector2(GEOMETRY.WIN_MODULE_SCALE, GEOMETRY.WIN_MODULE_SCALE) * layer_scale)
		overlay.draw_texture_rect(texture, Rect2(-texture_size / 2.0, texture_size), false,
			GEOMETRY.WIN_SLOT_TINT)
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _format_time(controller: GameController) -> String:
	var seconds := int(controller.state.time_frames / 60.0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


static func back_press_rect(rect: Rect2) -> Rect2:
	## Cadre réduit de l'appui : le corps reste centré dans le cadre d'origine
	## et plus petit que le bouton au repos.
	var inset := minf(GEOMETRY.BACK_PRESS_INSET,
		minf(rect.size.x, rect.size.y) * 0.25)
	return rect.grow(-inset)


static func centered_rect(texture: Texture2D, at: Vector2,
		scale_value: Vector2 = Vector2.ONE) -> Rect2:
	## Rectangle réellement dessiné, à la taille logique de la texture.
	var size := HangarAssets.display_size(texture) * scale_value
	return Rect2(at - size / 2.0, size)


static func _draw_centered(overlay, texture: Texture2D, at: Vector2,
		rotation: float, scale_value: Vector2, tint: Color) -> void:
	if texture == null:
		return
	var size := centered_rect(texture, at, scale_value).size
	overlay.draw_set_transform(at, rotation, Vector2.ONE)
	overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false, tint)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
