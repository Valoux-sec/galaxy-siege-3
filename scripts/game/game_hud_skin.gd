## Dessin du HUD de partie et du panneau de fin (`gameHud`).
##
## Toutes les méthodes sont statiques et reçoivent le `Control` à dessiner :
## le skin ne garde aucun état. Les seules valeurs animées (`_flash`,
## `_fuel_alert_timer`, `_win_time`, `_win_module_anims`,
## `_win_highlight_anims`) sont passées en paramètre par `game_ui.gd`, qui reste
## propriétaire du temps : elles suivent les frames de simulation
## (`state.time_frames`), donc les captures `--render-game` sont reproductibles.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
## Geometrie du panneau de victoire : valeurs du JSON quand la scene
## editable `scenes/game_win_panel.tscn` n'est pas dans l'arbre.
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


static func draw(overlay, controller: GameController, mouse_position: Vector2,
		flash: float, fuel_alert_timer: float, win_time: float,
		win_module_anims: Array, win_highlight_anims: Array,
		reward_options: Array, reward_error: String,
		back_pressed: bool = false, win_panel = null) -> void:
	## Point d'entrée unique appelé par `GameUI._draw()`.
	## `win_panel` : géométrie du panneau de victoire lue dans
	## `scenes/game_win_panel.tscn` (éditable). `null` (tests, captures en code)
	## fait garder les valeurs du JSON.
	if controller == null:
		return
	_draw_hud(overlay, controller, mouse_position, flash, back_pressed)
	_draw_wave_banner(overlay, controller)
	if fuel_alert_timer > 0.0:
		_draw_fuel_alert(overlay, fuel_alert_timer)
	if controller.state.is_finished() and not controller.farm_mode:
		_draw_end_panel(overlay, controller, mouse_position, win_time,
			win_module_anims, win_highlight_anims, reward_options, reward_error,
			win_panel)


static func _draw_hud(overlay, controller: GameController,
		mouse_position: Vector2, flash: float, back_pressed: bool) -> void:
	_draw_crystals(overlay, controller)
	_draw_fuel(overlay, controller, flash)
	_draw_back_button(overlay, mouse_position, back_pressed)
	# Repère discret du joystick sur mobile ; pendant un glissement, l'overlay
	# de GameScreen dessine le joystick libre par-dessus tout l'écran.
	if OS.has_feature("mobile") and not controller.joystick_active:
		_draw_joystick(overlay, controller)
	# La Faille n'a aucun objectif de campagne : pas de flèche ni de distance.
	if not controller.farm_mode:
		_draw_objective_pointer(overlay, controller)


static func _draw_crystals(overlay, controller: GameController) -> void:
	var icon := HangarAssets.texture(GEOMETRY.CRYSTAL_TEXTURE)
	if icon != null:
		_draw_centered(overlay, icon, GEOMETRY.CRYSTAL_ICON_POSITION, 0.0, Vector2.ONE,
			Color(1, 1, 1, 0.95))
	overlay.draw_string(HangarAssets.font(), GEOMETRY.CRYSTAL_TEXT_POSITION,
		str(controller.crystals_display()), HORIZONTAL_ALIGNMENT_RIGHT,
		GEOMETRY.CRYSTAL_TEXT_WIDTH, GEOMETRY.CRYSTAL_TEXT_SIZE,
		GEOMETRY.CRYSTAL_TEXT_COLOR)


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


static func _draw_fuel(overlay, controller: GameController, flash: float) -> void:
	var frame := HangarAssets.fuel_reserve_art()
	if frame == null:
		return
	var ship := controller.ship
	var total := float(maxi(1, ship.total_fuel))
	var ratio := clampf(ship.current_fuel / total, 0.0, 1.0)
	# La fenêtre du cadre est semi-transparente : un fond sombre rend le
	# niveau lisible sur le terrain, puis le carburant est dessiné dessous.
	var window := GEOMETRY.fuel_reserve_inner_window()
	overlay.draw_rect(window, GEOMETRY.FUEL_RESERVE_BACK_COLOR, true)
	if ratio > 0.0:
		var fill := GEOMETRY.fuel_reserve_fill_rect(ratio)
		var fill_color := fuel_reserve_fill_color(ratio, flash)
		overlay.draw_rect(fill, fill_color, true)
		overlay.draw_rect(Rect2(fill.position.x, fill.position.y, fill.size.x,
			GEOMETRY.FUEL_RESERVE_SURFACE_HEIGHT),
			GEOMETRY.FUEL_RESERVE_FILL_TOP_COLOR, true)
	var frame_size := HangarAssets.display_size(frame)
	if frame_size.x > 0.0 and frame_size.y > 0.0:
		_draw_centered(overlay, frame, GEOMETRY.FUEL_RESERVE_CENTER, 0.0,
			GEOMETRY.FUEL_RESERVE_IMAGE_SIZE / frame_size, Color(1, 1, 1, 1))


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


static func _draw_back_button(overlay, mouse_position: Vector2,
		pressed: bool) -> void:
	var texture := HangarAssets.texture(GEOMETRY.BACK_TEXTURE)
	if texture == null:
		return
	var rect := GEOMETRY.back_rect()
	var hovered := rect.has_point(mouse_position)
	if hovered or pressed:
		overlay.draw_circle(rect.get_center(), back_halo_radius(rect),
			GEOMETRY.BACK_HALO_PRESSED_COLOR if pressed else GEOMETRY.BACK_HALO_COLOR)
	var alpha := GEOMETRY.BACK_ALPHA_IDLE
	if pressed:
		alpha = GEOMETRY.BACK_ALPHA_PRESSED
	elif hovered:
		alpha = GEOMETRY.BACK_ALPHA_HOVER
	draw_button(overlay, texture, back_press_rect(rect) if pressed else rect,
		Color(1, 1, 1, alpha))


static func draw_joystick_knob(overlay, at: Vector2, scale_value: float = 1.0) -> void:
	## Bouton du joystick, partagé par le repère fixe du HUD et le joystick
	## tactile libre dessiné par GameScreen.
	var radius := GEOMETRY.JOYSTICK_KNOB_RADIUS * scale_value
	overlay.draw_circle(at, radius, GEOMETRY.JOYSTICK_KNOB_FILL)
	overlay.draw_arc(at, radius, 0.0, TAU, GEOMETRY.JOYSTICK_ARC_POINTS,
		GEOMETRY.JOYSTICK_KNOB_EDGE,
		maxf(1.0, GEOMETRY.JOYSTICK_KNOB_WIDTH * scale_value))


static func draw_joystick_base(overlay, at: Vector2, scale_value: Vector2 = Vector2.ONE,
		tint: Color = Color.WHITE) -> void:
	var texture := HangarAssets.texture(GEOMETRY.JOYSTICK_TEXTURE)
	if texture == null:
		return
	_draw_centered(overlay, texture, at, 0.0, scale_value, tint)


static func _draw_joystick(overlay, controller: GameController) -> void:
	var center := GEOMETRY.JOYSTICK_CENTER
	# Repère d'aide en retrait : le joystick libre naît sous le doigt, n'importe
	# où sur l'écran, et remplace ce repère dès que le doigt se pose.
	draw_joystick_base(overlay, center, Vector2.ONE, Color(1, 1, 1, 0.55))
	if controller.pointer_down and controller.pointer.x < GEOMETRY.JOYSTICK_TOUCH_X \
			and controller.pointer.y > GEOMETRY.JOYSTICK_TOUCH_Y:
		var offset := (controller.pointer - center).limit_length(GEOMETRY.JOYSTICK_LIMIT)
		draw_joystick_knob(overlay, center + offset)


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


static func _draw_end_panel(overlay, controller: GameController,
		mouse_position: Vector2, win_time: float, win_module_anims: Array,
		win_highlight_anims: Array, reward_options: Array, reward_error: String,
		win_panel = null) -> void:
	## `win_panel` : géométrie lue dans `scenes/game_win_panel.tscn` (éditable)
	## ; `null` garde les valeurs du JSON.
	var won := controller.state.phase == GameState.Phase.WON
	var geom = win_panel if win_panel != null else WIN_PANEL.defaults()

	# Fond semi-transparent
	overlay.draw_rect(geom.scrim, GEOMETRY.END_SCRIM_COLOR, true)

	# Panneau central MSlice9 (animation 10) - cadre et échelle du win_panel
	var slice9_tex := HangarAssets.texture(GEOMETRY.WIN_SLICE9_ANIM)
	if slice9_tex != null:
		var natural := slice9_tex.get_size()
		if natural.x > 0.0 and natural.y > 0.0:
			overlay.draw_set_transform(geom.panel.get_center(), 0.0,
				Vector2(geom.panel.size.x / natural.x, geom.panel.size.y / natural.y))
			overlay.draw_texture_rect(slice9_tex, Rect2(-natural / 2.0, natural), false,
				Color(1, 1, 1, 0.88))
			overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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
			int(win_module_anims[0]), int(win_highlight_anims[0]), mouse_position)
		_draw_win_reward_slot(overlay, controller, geom, reward_options, 1, win_time,
			int(win_module_anims[1]), int(win_highlight_anims[1]), mouse_position)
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


static func _draw_win_ok_button(overlay, geom, mouse_position: Vector2) -> void:
	## Pas de choix à faire : bouton OK centré.
	var btn_tex := HangarAssets.texture(GEOMETRY.WIN_BTN_ANIM)
	if btn_tex == null:
		return
	var rect: Rect2 = geom.ok
	var hovered := rect.has_point(mouse_position)
	if hovered:
		overlay.draw_rect(rect, GEOMETRY.WIN_BUTTON_HOVER_FILL, true)
	draw_button(overlay, btn_tex, rect,
		Color(1, 1, 1, GEOMETRY.WIN_BUTTON_ALPHA_HOVER if hovered else GEOMETRY.WIN_BUTTON_ALPHA_IDLE))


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
		geom, reward_options: Array, index: int, win_time: float, module_frame: int,
		highlight_frame: int, mouse_position: Vector2) -> void:
	## Dessine un slot de récompense LevelCongrats :
	## - Module tourné -90° (scale 0.8)
	## - Flèche (animation 1) à frame variable
	## - Highlight pulsé (animation 1, frame variable, alpha pulsé)
	## - Bouton de choix (animation 144)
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

	# Flèche animée (animation 1, frame variable)
	var arrow_tex := HangarAssets.texture(GEOMETRY.WIN_ARROW_ANIM, module_frame)
	if arrow_tex != null:
		_draw_transformed(overlay, arrow_tex, slot["arrow"], 0.0, Vector2.ONE,
			GEOMETRY.WIN_ARROW_TINT)

	# Highlight pulsé (animation 1, frame variable, alpha pulsé)
	var highlight_tex := HangarAssets.texture(GEOMETRY.WIN_HIGHLIGHT_ANIM, highlight_frame)
	if highlight_tex != null:
		var pulse_alpha := GEOMETRY.WIN_HIGHLIGHT_PULSE_BASE \
			+ GEOMETRY.WIN_HIGHLIGHT_PULSE_AMPLITUDE * sin(win_time * GEOMETRY.WIN_HIGHLIGHT_PULSE_SPEED + float(index))
		_draw_transformed(overlay, highlight_tex, slot["highlight"], 0.0, Vector2.ONE,
			Color(1, 1, 1, pulse_alpha))

	# Bouton de choix (animation 144)
	var btn_tex := HangarAssets.texture(GEOMETRY.WIN_BTN_ANIM)
	if btn_tex != null:
		if hovered_btn:
			overlay.draw_rect(btn_rect, GEOMETRY.WIN_BUTTON_HOVER_FILL, true)
		draw_button(overlay, btn_tex, btn_rect,
			Color(1, 1, 1, GEOMETRY.WIN_BUTTON_ALPHA_HOVER if hovered_btn else GEOMETRY.WIN_BUTTON_ALPHA_IDLE))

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


static func back_halo_radius(rect: Rect2) -> float:
	## Le halo de survol reste dans le cadre, même si le rayon de base est
	## plus grand que la demi-hauteur du rectangle.
	return minf(GEOMETRY.BACK_HALO_RADIUS, minf(rect.size.x, rect.size.y) * 0.5)


static func back_press_rect(rect: Rect2) -> Rect2:
	## Cadre réduit de l'appui : l'image reste centrée dans le cadre d'origine
	## et plus petite que l'image au repos.
	var inset := minf(GEOMETRY.BACK_PRESS_INSET,
		minf(rect.size.x, rect.size.y) * 0.25)
	return rect.grow(-inset)


static func button_image_rect(texture: Texture2D, rect: Rect2) -> Rect2:
	## Ajuste un PNG de bouton à son rectangle, avec une échelle uniforme.
	## Le bouton retour et les boutons du panneau de fin utilisent ce même
	## contrat : la taille logique du PNG ne peut plus déborder du cadre.
	var natural := HangarAssets.display_size(texture)
	if natural.x <= 0.0 or natural.y <= 0.0:
		return rect
	var fit := minf(rect.size.x / natural.x, rect.size.y / natural.y)
	return centered_rect(texture, rect.get_center(), Vector2.ONE * fit)


static func draw_button(overlay, texture: Texture2D, rect: Rect2,
		tint: Color) -> void:
	## Dessine un bouton ajusté à son rectangle, sans dépasser le cadre.
	if texture == null:
		return
	var image := button_image_rect(texture, rect)
	overlay.draw_set_transform(image.get_center(), 0.0, Vector2.ONE)
	overlay.draw_texture_rect(texture, Rect2(-image.size / 2.0, image.size), false, tint)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


static func _draw_transformed(overlay, texture: Texture2D, at: Vector2,
		rotation: float, scale_value: Vector2, tint: Color) -> void:
	## Alias conservé pour les appels existants : une seule conversion de taille.
	_draw_centered(overlay, texture, at, rotation, scale_value, tint)