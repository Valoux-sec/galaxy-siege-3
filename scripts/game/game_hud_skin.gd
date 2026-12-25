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
## Rapport de combat : construit depuis la télémétrie réelle de `GameState`.
const BATTLE_REPORT := preload("res://scripts/game/battle_report.gd")
## Dessin du panneau de fin de campagne refondu (le HUD de combat disparaît
## derrière la fenêtre).
const WIN_SKIN := preload("res://scripts/game/game_win_skin.gd")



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

	func draw_line(from: Vector2, to: Vector2, color: Color,
			width: float = -1.0, antialiased: bool = false) -> void:
		if width < 0.0 and not antialiased:
			target.draw_line(_at(from), _at(to), color)
		else:
			target.draw_line(_at(from), _at(to), color, width, antialiased)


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
		stage_size: Vector2 = Vector2.ZERO, reward_selected: int = -1) -> void:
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
	var center = shifted(overlay, Vector2(extra * 0.5, 0.0))
	# Mission de campagne terminée : le HUD de combat (cristaux, carburant,
	# pause, retour, environnement, bannière, alerte) n'est plus dessiné du
	# tout, seul le voile sombre et la fenêtre de fin restent visibles.
	if controller.state.is_finished() and not controller.farm_mode:
		_draw_end_panel(overlay, center, controller, mouse_position, win_time,
			reward_options, reward_error, win_panel, stage_size, reward_selected)
		return
	var right = shifted(overlay, Vector2(extra, 0.0))
	_draw_hud(overlay, right, center, controller, mouse_position, flash,
		back_pressed, extra)
	_draw_environment(overlay, center, controller)
	_draw_wave_banner(center, controller)
	if fuel_alert_timer > 0.0:
		_draw_fuel_alert(center, fuel_alert_timer)


static func shows_fuel_gauge(controller: GameController) -> bool:
	## Le carburant est infini en Faille : la jauge de campagne n'a pas de sens.
	return controller != null and not controller.farm_mode


static func _draw_hud(overlay, right, center, controller: GameController,
		mouse_position: Vector2, flash: float, back_pressed: bool,
		extra: float) -> void:
	## `right` : bord droit (cristaux, carburant, retour) ; `center` : bandeau
	## et pointeur centrés ; `overlay` : repère du joystick, ancré à gauche.
	_draw_crystals(right, controller)
	if not controller.farm_mode and (controller.level_environment == null \
			or not controller.level_environment.hud_visible()):
		_draw_sector(overlay, controller)
	if shows_fuel_gauge(controller):
		_draw_fuel(right, controller, flash)
	_draw_pause_button(right, mouse_position - Vector2(extra, 0.0), false)
	_draw_back_button(right, mouse_position - Vector2(extra, 0.0), back_pressed)
	# La Faille n'a aucun objectif de campagne : pas de flèche ni de distance.
	if not controller.farm_mode:
		_draw_objective_pointer(center, controller)


static func _draw_sector(canvas, controller: GameController) -> void:
	var panel := Rect2(8, 6, 136, 27)
	canvas.draw_rect(panel, GEOMETRY.CRYSTAL_PANEL_FILL)
	canvas.draw_rect(panel, GEOMETRY.CRYSTAL_PANEL_BORDER, false, 1)
	canvas.draw_rect(Rect2(panel.position, Vector2(2, panel.size.y)), Color("66deff"))
	var pos := panel.position + Vector2(16, 13)
	for i in range(2):
		var arrow := pos + Vector2(5 * i, 0)
		canvas.draw_line(arrow - Vector2(4, 5), arrow, Color("65eaff"), 1.8, true)
		canvas.draw_line(arrow + Vector2(-4, 5), arrow, Color("65eaff"), 1.8, true)
	var label := "%s  %02d" % [_t("LEVEL"), controller.state.level_x + 1]
	var font := HangarAssets.font()
	canvas.draw_string(font, panel.position + Vector2(31, 18), label,
		HORIZONTAL_ALIGNMENT_LEFT, 98, fit_font_size(font, label, 98, 11, 8), Color("e9faff"))


static func _environment_color(kind_name: String) -> Color:
	match kind_name:
		"asteroids":
			return Color(1.0, 0.68, 0.36)
		"turbulence":
			return Color(0.48, 0.86, 1.0)
		"gravity":
			return Color(0.72, 0.58, 1.0)
	return Color(0.7, 0.85, 0.9)


static func fit_font_size(font: Font, text: String, width: float,
		size_value: int, min_size: int) -> int:
	## Réduit la police au lieu de déborder la colonne, comme le bandeau de
	## vague : les libellés longs FR/RU restent lisibles sur mobile.
	var result := size_value
	while result > min_size and font.get_string_size(text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, result).x > width:
		result -= 1
	return result


static func _draw_environment(overlay, center, controller: GameController) -> void:
	if controller == null or controller.farm_mode \
			or controller.level_environment == null:
		return
	var env: LevelEnvironment = controller.level_environment
	if not env.hud_visible():
		return
	_draw_environment_badge(overlay, controller, env)
	_draw_environment_intro(center, controller, env)


static func _draw_environment_badge(overlay, controller: GameController,
		env: LevelEnvironment) -> void:
	var accent := _environment_color(env.kind_name)
	var alert := env.hud_alert()
	var pulse := 0.7 + 0.3 * sin(float(controller.state.time_frames) * 0.18)
	overlay.draw_rect(GEOMETRY.ENV_BADGE_RECT, Color(0.035, 0.07, 0.105, 0.84), true)
	overlay.draw_rect(GEOMETRY.ENV_BADGE_RECT, Color(accent.r, accent.g, accent.b,
		0.65 + 0.35 * pulse if alert else 0.62), false, 1.0)
	draw_corner_accents(overlay, GEOMETRY.ENV_BADGE_RECT, 3.0,
		Color(accent.r, accent.g, accent.b, 0.92))
	_draw_environment_icon(overlay, GEOMETRY.ENV_BADGE_ICON, env.kind_name, accent)
	var font := HangarAssets.font()
	var title := _t(env.name_key())
	var status := _t(env.hud_status_key())
	overlay.draw_string(font, Vector2(GEOMETRY.ENV_BADGE_TEXT_X, 20), title,
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.ENV_BADGE_TEXT_WIDTH, GEOMETRY.ENV_BADGE_NAME_SIZE,
		Color(0.88, 0.96, 1.0, 0.96))
	var status_color := Color(accent.r, accent.g, accent.b, 0.95) if alert \
		else Color(0.68, 0.8, 0.86, 0.88)
	overlay.draw_string(font, Vector2(GEOMETRY.ENV_BADGE_TEXT_X, 32), status,
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.ENV_BADGE_TEXT_WIDTH,
		GEOMETRY.ENV_BADGE_STATUS_SIZE, status_color)


static func _draw_environment_icon(overlay, at: Vector2, kind_name: String,
		accent: Color) -> void:
	match kind_name:
		"asteroids":
			var rock := [Vector2(-7, 1), Vector2(-4, -5), Vector2(2, -7),
				Vector2(7, -2), Vector2(5, 5), Vector2(-2, 6)]
			overlay.draw_colored_polygon(_polygon(at, rock, 1.0),
				Color(accent.r * 0.55, accent.g * 0.5, accent.b * 0.5, 0.96))
			var facet := [Vector2(-2, -3), Vector2(2, -4), Vector2(4, 0),
				Vector2(1, 2), Vector2(-3, 1)]
			overlay.draw_colored_polygon(_polygon(at + Vector2(-1, -1),
				facet, 1.0), Color(accent.r, accent.g, accent.b, 0.95))
		"turbulence":
			overlay.draw_line(at + Vector2(-8, -4), at + Vector2(5, -4),
				accent, 1.8, true)
			overlay.draw_line(at + Vector2(-6, 0), at + Vector2(9, 0),
				Color(0.86, 0.97, 1.0, 0.95), 1.8, true)
			overlay.draw_line(at + Vector2(-8, 4), at + Vector2(5, 4),
				accent, 1.8, true)
			overlay.draw_line(at + Vector2(9, 0), at + Vector2(5, -3),
				accent, 1.6, true)
			overlay.draw_line(at + Vector2(9, 0), at + Vector2(5, 3),
				accent, 1.6, true)
		"gravity":
			overlay.draw_arc(at, 8.0, 0.0, TAU, 20,
				Color(accent.r, accent.g, accent.b, 0.88), 1.5, true)
			overlay.draw_arc(at, 4.0, 0.0, TAU, 14,
				Color(0.88, 0.82, 1.0, 0.92), 1.2, true)
			var core := [Vector2(0, -2.5), Vector2(2.5, 0), Vector2(0, 2.5),
				Vector2(-2.5, 0)]
			overlay.draw_colored_polygon(_polygon(at, core, 1.0),
				Color(0.94, 0.9, 1.0, 0.98))


static func _draw_environment_intro(overlay, controller: GameController,
		env: LevelEnvironment) -> void:
	if not env.intro_visible():
		return
	var alpha := clampf(float(LevelEnvironment.INTRO_FRAMES - env.frames)
		/ GEOMETRY.ENV_INTRO_FADE_FRAMES, 0.0, 1.0)
	var accent := _environment_color(env.kind_name)
	overlay.draw_rect(GEOMETRY.ENV_INTRO_PANEL,
		Color(0.035, 0.065, 0.095, 0.72 * alpha), true)
	overlay.draw_rect(GEOMETRY.ENV_INTRO_PANEL,
		Color(accent.r, accent.g, accent.b, 0.55 * alpha), false, 1.0)
	var font := HangarAssets.font()
	var text := _t(env.intro_key())
	var font_size := fit_font_size(font, text, GEOMETRY.ENV_INTRO_WIDTH, GEOMETRY.ENV_INTRO_SIZE,
		GEOMETRY.ENV_INTRO_MIN_SIZE)
	overlay.draw_string(font, GEOMETRY.ENV_INTRO_POSITION, text,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.ENV_INTRO_WIDTH, font_size,
		Color(0.9, 0.97, 1.0, 0.96 * alpha))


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
	overlay.draw_rect(Rect2(rect.position, Vector2(2, rect.size.y)), GEOMETRY.CRYSTAL_PANEL_ACCENT)
	overlay.draw_rect(Rect2(rect.position + Vector2(2, 1), Vector2(25, 24)), Color(0.3, 0.8, 1, 0.09))
	overlay.draw_rect(rect, GEOMETRY.CRYSTAL_PANEL_BORDER, false, 1.0)
	overlay.draw_string(HangarAssets.font(), GEOMETRY.CRYSTAL_TEXT_POSITION, value,
		HORIZONTAL_ALIGNMENT_RIGHT, GEOMETRY.CRYSTAL_TEXT_WIDTH,
		fit_font_size(HangarAssets.font(), value, GEOMETRY.CRYSTAL_TEXT_WIDTH,
			GEOMETRY.CRYSTAL_TEXT_SIZE, 8), GEOMETRY.CRYSTAL_TEXT_COLOR)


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
	var wave_position := GEOMETRY.WAVE_POSITION
	if not controller.farm_mode:
		wave_position.y = GEOMETRY.WAVE_CAMPAIGN_Y
	if label.is_empty():
		return
	var width := minf(GEOMETRY.WAVE_WIDTH, font.get_string_size(label, 0, -1, font_size).x) + 32
	var rect := Rect2(410 - width * 0.5, wave_position.y - 17, width, 23)
	overlay.draw_rect(rect, Color(0.03, 0.06, 0.12, alpha * 0.9))
	for edge in [rect.position.x, rect.end.x - 2]:
		overlay.draw_rect(Rect2(edge, rect.position.y, 2, rect.size.y),
			Color(1.0, 0.65, 0.25, alpha))
	overlay.draw_string(font, wave_position, label, HORIZONTAL_ALIGNMENT_CENTER,
		GEOMETRY.WAVE_WIDTH, font_size, Color(GEOMETRY.WAVE_COLOR, alpha))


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
	ratio = clampf(ratio, 0.0, 1.0)
	var rect := GEOMETRY.fuel_reserve_rect()
	var window := GEOMETRY.fuel_reserve_window()
	var inner := GEOMETRY.fuel_reserve_inner_window()
	var low := ratio < GEOMETRY.FUEL_RESERVE_LOW_RATIO
	var ink := fuel_reserve_fill_color(ratio, flash)
	var accent := Color("ff775c") if low else GEOMETRY.FUEL_RESERVE_FRAME_ACCENT
	var border := GEOMETRY.FUEL_RESERVE_FRAME_LOW_BORDER if low \
		else GEOMETRY.FUEL_RESERVE_FRAME_BORDER
	overlay.draw_rect(rect, GEOMETRY.FUEL_RESERVE_FRAME_FILL)
	overlay.draw_rect(rect, border, false, 1.0)
	overlay.draw_rect(Rect2(rect.position, Vector2(2, rect.size.y)), ink)
	_draw_fuel_pump_icon(overlay, rect.position + Vector2(16, 18), accent)
	overlay.draw_rect(window, Color("2c3949"))
	overlay.draw_rect(inner, GEOMETRY.FUEL_RESERVE_BACK_COLOR)
	if ratio > 0.0:
		var fill := GEOMETRY.fuel_reserve_fill_rect(ratio)
		overlay.draw_rect(fill, ink)
		overlay.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 1)),
			Color("ffaba0") if low else GEOMETRY.FUEL_RESERVE_FILL_TOP_COLOR)
	for index in range(1, 10):
		var x := inner.position.x + inner.size.x * index / 10.0
		overlay.draw_rect(Rect2(x - 0.5, inner.position.y, 1, inner.size.y),
			GEOMETRY.FUEL_RESERVE_GRID_COLOR)
	var font := HangarAssets.font()
	var caption := _t("UI_HANGAR_FUEL")
	overlay.draw_string(font, Vector2(window.position.x, rect.position.y + 15), caption,
		HORIZONTAL_ALIGNMENT_LEFT, 49, fit_font_size(font, caption, 49, 8, 6), accent)
	var percent := clampi(roundi(ratio * 100), 1 if ratio > 0 else 0, 100)
	overlay.draw_string(font, Vector2(window.end.x - 39, rect.position.y + 16),
		"%d%%" % percent, HORIZONTAL_ALIGNMENT_RIGHT, 39, 11, Color("fff3db"))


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
	if marker.x > GEOMETRY.CRYSTAL_PANEL_RECT.position.x - 20:
		marker.y = clampf(marker.y, GEOMETRY.FUEL_PANEL.end.y + 14, GEOMETRY.pause_rect().position.y - 40)
	# Le bandeau d'environnement occupe le coin haut gauche : le pointeur
	# d'objectif glisse sous lui au lieu de le recouvrir.
	if marker.x < GEOMETRY.ENV_BADGE_RECT.end.x + 14.0 \
			and marker.y < GEOMETRY.ENV_BADGE_RECT.end.y + 16.0:
		marker.y = GEOMETRY.ENV_BADGE_RECT.end.y + 18.0
	# L'introduction de zone est centrée comme le pointeur, y compris en 20:9.
	if controller.level_environment != null and controller.level_environment.intro_visible() \
			and GEOMETRY.ENV_INTRO_PANEL.grow(12.0).has_point(marker):
		marker.y = GEOMETRY.ENV_INTRO_PANEL.end.y + 14.0
	# Flèche vectorielle lisible, quelle que soit la nébuleuse en arrière-plan.
	var aim := direction.normalized()
	var across := aim.orthogonal()
	var arrow := PackedVector2Array([marker + aim * 8, marker - aim * 6 + across * 8,
		marker - aim * 3, marker - aim * 6 - across * 8])
	overlay.draw_colored_polygon(arrow, Color("ffbf53"))
	var badge := Rect2(marker + Vector2(-17, 17), Vector2(34, 17))
	overlay.draw_rect(badge, Color("071529eb"))
	overlay.draw_rect(badge, Color("bb8847"), false, 1)
	var distance := int(controller.ship.position.distance_to(objective.position)
		/ GEOMETRY.POINTER_DISTANCE_DIVISOR)
	overlay.draw_string(HangarAssets.font(), marker + GEOMETRY.POINTER_DISTANCE_OFFSET,
		str(distance), HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.POINTER_DISTANCE_WIDTH,
		GEOMETRY.POINTER_DISTANCE_SIZE, GEOMETRY.POINTER_DISTANCE_COLOR)


static func _draw_end_panel(overlay, center, controller: GameController,
		mouse_position: Vector2, win_time: float, reward_options: Array,
		reward_error: String, win_panel = null,
		stage_size: Vector2 = Vector2.ZERO, reward_selected: int = -1) -> void:
	## Délègue au skin de campagne refondu (`game_win_skin.gd`). La signature
	## garde les paramètres historiques pour les tests et les aperçus.
	WIN_SKIN.draw(overlay, center, controller, mouse_position, win_time,
		reward_options, reward_error, win_panel, stage_size, reward_selected)


static func _report_for(controller: GameController) -> Dictionary:
	## Rapport déjà calculé par l'écran (bonus et record compris), sinon
	## reconstruit à la volée depuis la télémétrie (rendus et tests isolés).
	var won := controller.state.phase == GameState.Phase.WON
	var raw: Variant = controller.state.battle_report
	if typeof(raw) == TYPE_DICTIONARY and not (raw as Dictionary).is_empty() \
			and bool((raw as Dictionary).get("won", false)) == won:
		return raw as Dictionary
	var profile: ShipState = controller.ship.source_state if controller.ship != null else null
	return BATTLE_REPORT.build(controller.state, profile, won)


static func _win_status_text(controller: GameController) -> String:
	## Statut de fin de niveau : grappin débloqué (à acheter en boutique) ou
	## cœur alien détruit. Ligne secondaire, séparée du titre des cartes.
	var grabber_level := 0
	if controller.ship != null and controller.ship.source_state != null:
		grabber_level = int(controller.ship.source_state.pending_reward.get("grabber", 0))
	if grabber_level > 0:
		return _t("UI_WIN_GRABBER_BONUS") % [ProgressRules.module_name(25, 0),
			grabber_level]
	return _t("UI_WIN_CORE_DESTROYED")


static func end_panel_frame_rect(geom) -> Rect2:
	## Fenêtre de campagne refondue : le cadre occupe tout le panneau (les
	## cartes et le bouton de confirmation sont à l'intérieur).
	return geom.panel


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


static func _format_time(controller: GameController) -> String:
	## Durée réelle de la dernière mission : `report.frames`, pas
	## `state.time_frames` (remis à zéro en reprenant une récompense en attente).
	var frames := int(controller.state.battle_report.get("frames", 0)) \
		if typeof(controller.state.battle_report) == TYPE_DICTIONARY else 0
	if frames <= 0 and controller.state.phase == GameState.Phase.WON:
		var profile = controller.ship.source_state if controller.ship != null else null
		frames = int(BATTLE_REPORT.build(controller.state, profile, true).get("frames", 0))
	var seconds := int(maxi(0, frames) / 60.0)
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
