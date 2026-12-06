class_name GameUI
extends Control
## Interface de partie et écrans de fin.
##
## Le HUD reprend les éléments réellement présents dans l'objet `UIpanel` de la
## scène `level1` : compteur de cristaux (750/18), bouton retour (780/447),
## jauge de carburant (801/386, 801/400, 804/383) et joystick (70/412).
## La vie n'est PAS une barre globale dans l'original : chaque module porte sa
## barre de PV, dessinée par GameView. Les boucliers sont des modules et sont
## donc représentés par leurs propres PV.
##
## Le panneau de victoire reproduit `LevelCongrats` / `win_panel` (objet 133)
## extrait de l'APK : fond MSlice9, titre, deux récompenses avec modules
## tournés (-90°), flèches, boutons de choix et OK.

const BACK_RECT := Rect2(748, 421, 64, 52)
const POINTER_TEXTURE := 98
const CRYSTAL_TEXTURE := 131
const BACK_TEXTURE := 100
const JOYSTICK_TEXTURE := 32
const FUEL_TOP := 114
const FUEL_BAR := 112
const FUEL_CAP := 113

# LevelCongrats / win_panel constants (from extracted APK object)
const WIN_PANEL_CENTER := Vector2(375, 230)
const WIN_PANEL_SCALE_X := 8.0
const WIN_PANEL_SCALE_Y := 5.0
const WIN_TITLE_POS := Vector2(375, 101)
const WIN_OK_POS := Vector2(375, 336)
const WIN_OK_RECT := Rect2(345, 310, 60, 52)
const WIN_REWARD_BTN_LEFT := Vector2(250, 336)
const WIN_REWARD_BTN_RIGHT := Vector2(500, 336)
const WIN_REWARD_BTN_RECT_SIZE := Vector2(60, 52)
const WIN_MODULE_LEFT_POS := Vector2(200, 266)
const WIN_MODULE_RIGHT_POS := Vector2(450, 266)
const WIN_MODULE_SCALE := 0.8
const WIN_MODULE_ROTATION := -PI / 2.0  # -90°
const WIN_ARROW_LEFT_POS := Vector2(300, 266)
const WIN_ARROW_RIGHT_POS := Vector2(550, 266)
const WIN_HIGHLIGHT_LEFT_POS := Vector2(250, 266)
const WIN_HIGHLIGHT_RIGHT_POS := Vector2(500, 266)
const WIN_SLICE9_ANIM := 10
const WIN_TITLE_ANIM := 5
const WIN_BTN_ANIM := 144
const WIN_ARROW_ANIM := 1
const WIN_HIGHLIGHT_ANIM := 1

var controller: GameController = null
var mouse_position := Vector2.ZERO
var reward_options: Array = []
var reward_error := ""
var _flash := 0.0
var _fuel_alert_timer := 0.0

# LevelCongrats animation state
var _win_time := 0.0
var _win_module_anims := [0, 0]  # frame index for mb1/mb2
var _win_highlight_anims := [0, 0]  # frame index for a1/a2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	set_process(true)


func set_controller(value: GameController) -> void:
	controller = value
	queue_redraw()


func set_reward_options(options: Array) -> void:
	reward_options = options.duplicate(true)
	queue_redraw()


func set_reward_error(message: String) -> void:
	reward_error = message
	queue_redraw()


func reset_win_time() -> void:
	_win_time = 0.0


func show_fuel_alert() -> void:
	_fuel_alert_timer = 4.0
	queue_redraw()


func _process(delta: float) -> void:
	_flash += delta
	if _fuel_alert_timer > 0.0:
		_fuel_alert_timer = maxf(0.0, _fuel_alert_timer - delta)
	if controller != null:
		queue_redraw()


func _draw() -> void:
	if controller == null:
		return
	_draw_hud()
	_draw_wave_banner()
	if _fuel_alert_timer > 0.0:
		_draw_fuel_alert()
	if controller.state.is_finished():
		_draw_end_panel()


func _draw_hud() -> void:
	_draw_crystals()
	_draw_fuel()
	_draw_back_button()
	if OS.has_feature("mobile"):
		_draw_joystick()
	_draw_objective_pointer()


func _draw_crystals() -> void:
	var icon := HangarAssets.texture(CRYSTAL_TEXTURE)
	if icon != null:
		_draw_centered(icon, Vector2(750, 18), 0.0, Vector2.ONE, Color(1, 1, 1, 0.95))
	draw_string(HangarAssets.font(), Vector2(735, 23),
		str(controller.crystals_display()), HORIZONTAL_ALIGNMENT_RIGHT, 62, 13,
		Color(0.6, 0.74, 1.0, 1.0))


func _draw_wave_banner() -> void:
	if controller.enemies == null:
		return
	if controller.enemies.wave_banner_frames <= 0:
		return
	var alpha := minf(1.0, float(controller.enemies.wave_banner_frames) / 30.0)
	draw_string(HangarAssets.font(), Vector2(410, 94),
		controller.enemies.wave_banner, HORIZONTAL_ALIGNMENT_CENTER, 220, 15,
		Color(1, 0.62, 0.5, alpha))


func _draw_fuel() -> void:
	var ship := controller.ship
	var total := float(maxi(1, ship.total_fuel))
	var ratio := clampf(ship.current_fuel / total, 0.0, 1.0)
	var top := HangarAssets.texture(FUEL_TOP, controller.state.time_frames / 5 % 8)
	var bar := HangarAssets.texture(FUEL_BAR)
	var cap := HangarAssets.texture(FUEL_CAP)
	if ratio > 0.0:
		if top != null:
			_draw_centered(top, Vector2(801, 412.0 - 58.0 * ratio), 0.0,
				Vector2(1, minf(1.0, ratio * 10.0)), Color(1, 1, 1, 1))
		if bar != null:
			_draw_centered(bar, Vector2(801, 412.0 - 27.0 * ratio), 0.0,
				Vector2(1, 13.5 * ratio), Color(1, 1, 1, 0.9))
	if cap != null:
		_draw_centered(cap, Vector2(804, 383), 0.0, Vector2.ONE, Color(1, 1, 1, 1))
	if ratio < 0.18:
		var alpha := 0.35 + 0.35 * sin(_flash * 7.0)
		draw_string(HangarAssets.font(), Vector2(782, 430), "FUEL",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.55, 0.3, alpha))


func _draw_fuel_alert() -> void:
	var alpha := minf(1.0, _fuel_alert_timer / 0.4)
	draw_rect(Rect2(190, 158, 440, 84), Color(0.04, 0.07, 0.1, 0.94 * alpha), true)
	draw_rect(Rect2(190, 158, 440, 84), Color(1.0, 0.48, 0.3, 0.65 * alpha), false, 1.0)
	draw_string(HangarAssets.font(), Vector2(206, 180),
		DataStore.get_text("MECHANIC", "default"), HORIZONTAL_ALIGNMENT_LEFT, 408, 14,
		Color(1.0, 0.78, 0.48, alpha))
	draw_multiline_string(HangarAssets.font(), Vector2(206, 202),
		DataStore.get_text("MECHANIC_F", "default"), HORIZONTAL_ALIGNMENT_LEFT, 408, 11, 2,
		Color(0.9, 0.9, 0.86, alpha))


func _draw_back_button() -> void:
	var texture := HangarAssets.texture(BACK_TEXTURE)
	if texture == null:
		return
	var hovered := BACK_RECT.has_point(mouse_position)
	if hovered:
		draw_circle(BACK_RECT.get_center(), 29.0, Color(0.32, 0.9, 0.7, 0.25))
	_draw_centered(texture, BACK_RECT.get_center(), 0.0,
		Vector2.ONE * (1.06 if hovered else 1.0),
		Color(1, 1, 1, 1.0 if hovered else 0.82))


func _draw_joystick() -> void:
	var texture := HangarAssets.texture(JOYSTICK_TEXTURE)
	if texture == null:
		return
	var tint := Color(1, 1, 1, 1.0)
	var center := Vector2(70, 412)
	_draw_centered(texture, center, 0.0, Vector2.ONE, tint)
	if controller.pointer_down and controller.pointer.x < 210.0 and controller.pointer.y > 330.0:
		var offset := (controller.pointer - center).limit_length(46.0)
		draw_circle(center + offset, 14, Color(0.4, 0.92, 0.7, 0.42))
		draw_arc(center + offset, 14, 0.0, TAU, 24, Color(0.7, 1, 0.85, 0.9), 1.5)


func _draw_objective_pointer() -> void:
	var objective := controller.objective
	if objective.activated and objective.hp <= 0:
		return
	var screen := objective.position - controller.camera
	var direction := (screen - Vector2(410, 240))
	if direction.length_squared() < 0.001:
		direction = Vector2.UP
	var inside := screen.x > 30 and screen.x < 790 and screen.y > 40 and screen.y < 430
	var marker := screen if inside else Vector2(410, 240) + direction.normalized() * 190.0
	marker.x = clampf(marker.x, 30, 790)
	marker.y = clampf(marker.y, 42, 426)
	var texture := HangarAssets.texture(POINTER_TEXTURE)
	if texture != null:
		_draw_centered(texture, marker, direction.angle(),
			Vector2(0.75, 0.75), Color(1, 0.45, 0.38, 0.74))
	var distance := int(controller.ship.position.distance_to(objective.position) / 50.0)
	draw_string(HangarAssets.font(), marker + Vector2(-18, 30), str(distance),
		HORIZONTAL_ALIGNMENT_CENTER, 36, 10, Color(1, 0.76, 0.62, 0.82))


func _draw_end_panel() -> void:
	var won := controller.state.phase == GameState.Phase.WON
	
	# Fond semi-transparent
	draw_rect(Rect2(0, 0, 820, 480), Color(0.015, 0.025, 0.045, 0.82))
	
	# Panel central MSlice9 (animation 10) - position et échelle exactes du win_panel
	var slice9_tex := HangarAssets.texture(WIN_SLICE9_ANIM)
	if slice9_tex != null:
		var size := slice9_tex.get_size()
		draw_set_transform(WIN_PANEL_CENTER, 0.0, Vector2(WIN_PANEL_SCALE_X, WIN_PANEL_SCALE_Y))
		draw_texture_rect(slice9_tex, Rect2(-size / 2.0, size), false, Color(1, 1, 1, 0.88))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	# Titre (animation 5, grande échelle)
	var title_tex := HangarAssets.texture(WIN_TITLE_ANIM)
	if title_tex != null:
		var size := title_tex.get_size()
		draw_set_transform(WIN_TITLE_POS, 0.0, Vector2(64.0, 32.0))
		draw_texture_rect(title_tex, Rect2(-size / 2.0, size), false,
			Color(0.61, 0.81, 1.0, 1.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	if won:
		# ---- VICTOIRE : LevelCongrats complet ----
		
		# Infos de base (secteur, temps, modules, ressources, cristaux)
		var font := HangarAssets.font()
		draw_string(font, Vector2(260, 181),
			"SECTEUR %02d  ·  %s" % [controller.state.level_number, _format_time()],
			HORIZONTAL_ALIGNMENT_CENTER, 300, 11, Color(0.65, 0.78, 0.88, 0.9))
		
		var alive := controller.ship.alive_modules().size()
		var lines := [
			"Modules : %d / %d" % [alive, controller.ship.modules.size()],
			"Ressources récupérées : %d" % controller.environment.resources_stored,
			"Cristaux : %d" % controller.crystals_display(),
			"Récompense : %d cristaux" % controller.state.reward_crystals,
		]
		var grabber_level := 0
		if controller.ship.source_state != null:
			grabber_level = int(controller.ship.source_state.pending_reward.get("grabber", 0))
		if grabber_level > 0:
			lines.append("%s %d débloqué (à acheter)" % [
				ProgressRules.module_name(25, 0), grabber_level])
		else:
			lines.append("Cœur alien détruit")
		
		var index := 0
		for line in lines:
			draw_string(font, Vector2(260, 220 + index * 17), line,
				HORIZONTAL_ALIGNMENT_CENTER, 300, 11, Color(0.82, 0.9, 0.95, 0.92))
			index += 1
		
		# Deux récompenses module (layout exact win_panel)
		if not reward_options.is_empty():
			_win_time += 1.0 / 60.0  # avance animations
			
			# Mettre à jour les frames d'animation
			_win_module_anims[0] = int(_win_time * 8.0) % 8
			_win_module_anims[1] = int(_win_time * 8.0 + 4) % 8
			_win_highlight_anims[0] = int(_win_time * 6.0) % 8
			_win_highlight_anims[1] = int(_win_time * 6.0 + 3) % 8
			
			# Récompense gauche (index 0)
			_draw_win_reward_slot(0, WIN_MODULE_LEFT_POS, WIN_ARROW_LEFT_POS, WIN_HIGHLIGHT_LEFT_POS,
				WIN_REWARD_BTN_LEFT, _win_module_anims[0], _win_highlight_anims[0])
			
			# Récompense droite (index 1 si disponible)
			if reward_options.size() > 1:
				_draw_win_reward_slot(1, WIN_MODULE_RIGHT_POS, WIN_ARROW_RIGHT_POS, WIN_HIGHLIGHT_RIGHT_POS,
					WIN_REWARD_BTN_RIGHT, _win_module_anims[1], _win_highlight_anims[1])
			
			# Label "Choisissez une amélioration"
			draw_string(font, Vector2(252, 306), "Choisissez une amélioration :",
				HORIZONTAL_ALIGNMENT_LEFT, 316, 10, Color(0.7, 0.96, 0.82, 0.9))
		else:
			# Pas de choix : bouton OK centré
			var btn_tex := HangarAssets.texture(WIN_BTN_ANIM)
			if btn_tex != null:
				var hovered := WIN_OK_RECT.has_point(mouse_position)
				if hovered:
					draw_rect(WIN_OK_RECT.grow(3.0), Color(0.35, 1.0, 0.7, 0.35), true)
				_draw_centered(btn_tex, WIN_OK_RECT.get_center(), 0.0,
					Vector2.ONE * (1.05 if hovered else 1.0),
					Color(1, 1, 1, 1.0 if hovered else 0.92))
		
		if not reward_error.is_empty():
			draw_string(font, Vector2(252, 393), reward_error,
				HORIZONTAL_ALIGNMENT_LEFT, 316, 9, Color(1.0, 0.62, 0.45, 0.9))


func _draw_win_reward_slot(index: int, module_pos: Vector2, arrow_pos: Vector2,
		highlight_pos: Vector2, btn_pos: Vector2, module_frame: int, highlight_frame: int) -> void:
	## Dessine un slot de récompense LevelCongrats :
	## - Module tourné -90° à module_pos (scale 0.8)
	## - Flèche (animation 1) à arrow_pos
	## - Highlight pulsé (animation 1) à highlight_pos
	## - Bouton de choix (animation 144) à btn_pos
	var option := reward_options[index]
	var hovered_btn := Rect2(btn_pos - WIN_REWARD_BTN_RECT_SIZE / 2.0, WIN_REWARD_BTN_RECT_SIZE).has_point(mouse_position)
	
	# Module preview (comme mb1/mb2 dans win_panel)
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	if controller != null and controller.ship.source_state != null:
		var module := controller.ship.source_state.catalog.make_module(type_id, level)
		if module != null:
			for value in HangarAssets.module_layers(module):
				var layer: Dictionary = value
				var texture: Texture2D = layer.get("texture", null)
				if texture == null:
					continue
				var texture_size := texture.get_size()
				var layer_scale: Vector2 = layer.get("scale", Vector2.ONE)
				var icon_offset: Vector2 = layer.get("offset", Vector2.ZERO)
				var layer_rotation: float = float(layer.get("rotation", 0.0))
				# Ignorer la barre de PV statique (même logique que _draw_reward_choice)
				if icon_offset == Vector2(-18, 0) and layer_scale == Vector2(1, 1.5):
					continue
				# Dans LevelCongrats, le module est tourné de -90° (r = -1.57)
				draw_set_transform(module_pos, WIN_MODULE_ROTATION,
					Vector2(WIN_MODULE_SCALE, WIN_MODULE_SCALE) * layer_scale)
				draw_texture_rect(texture, Rect2(-texture_size / 2.0, texture_size), false,
					Color(1, 1, 1, 0.95))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	# Flèche animée (animation 1, frame variable)
	var arrow_tex := HangarAssets.texture(WIN_ARROW_ANIM, module_frame)
	if arrow_tex != null:
		var size := arrow_tex.get_size()
		draw_set_transform(arrow_pos, 0.0, Vector2.ONE)
		draw_texture_rect(arrow_tex, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, 0.7))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	# Highlight pulsé (animation 1, frame variable, alpha pulsé)
	var highlight_tex := HangarAssets.texture(WIN_HIGHLIGHT_ANIM, highlight_frame)
	if highlight_tex != null:
		var size := highlight_tex.get_size()
		var pulse_alpha := 0.57 + 0.2 * sin(_win_time * 4.0 + float(index))
		draw_set_transform(highlight_pos, 0.0, Vector2.ONE)
		draw_texture_rect(highlight_tex, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, pulse_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	# Bouton de choix (animation 144)
	var btn_tex := HangarAssets.texture(WIN_BTN_ANIM)
	if btn_tex != null:
		var btn_rect := Rect2(btn_pos - WIN_REWARD_BTN_RECT_SIZE / 2.0, WIN_REWARD_BTN_RECT_SIZE)
		if hovered_btn:
			draw_rect(btn_rect.grow(3.0), Color(0.35, 1.0, 0.7, 0.35), true)
		_draw_centered(btn_tex, btn_pos, 0.0,
			Vector2.ONE * (1.05 if hovered_btn else 1.0),
			Color(1, 1, 1, 1.0 if hovered_btn else 0.92))
	
	# Nom du module sous le bouton
	var font := HangarAssets.font()
	var title := ProgressRules.module_name(type_id, level)
	draw_string(font, btn_pos + Vector2(-90, 55), title,
		HORIZONTAL_ALIGNMENT_CENTER, 180, 9, Color(0.94, 0.96, 1.0, 0.96))
	draw_string(font, btn_pos + Vector2(-90, 69),
		"Niveau %d" % level, HORIZONTAL_ALIGNMENT_CENTER, 180, 8,
		Color(0.58, 0.82, 0.74, 0.9))
		var title_tex := HangarAssets.texture(WIN_TITLE_ANIM)
		if title_tex != null:
			var size := title_tex.get_size()
			draw_set_transform(WIN_TITLE_POS, 0.0, Vector2(64.0, 32.0))
			draw_texture_rect(title_tex, Rect2(-size / 2.0, size), false,
				Color(1.0, 0.44, 0.4, 1.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		
		draw_string(font, Vector2(260, 181),
			"SECTEUR %02d  ·  %s" % [controller.state.level_number, _format_time()],
			HORIZONTAL_ALIGNMENT_CENTER, 300, 11, Color(0.65, 0.78, 0.88, 0.9))
		
		var lines := [
			"Dernière cabine détruite",
		]
		var index := 0
		for line in lines:
			draw_string(font, Vector2(260, 220 + index * 17), line,
				HORIZONTAL_ALIGNMENT_CENTER, 300, 11, Color(0.82, 0.9, 0.95, 0.92))
			index += 1
		
		# Bouton OK centré
		var btn_tex := HangarAssets.texture(WIN_BTN_ANIM)
		if btn_tex != null:
			var hovered := WIN_OK_RECT.has_point(mouse_position)
			if hovered:
				draw_rect(WIN_OK_RECT.grow(3.0), Color(0.35, 1.0, 0.7, 0.35), true)
			_draw_centered(btn_tex, WIN_OK_RECT.get_center(), 0.0,
				Vector2.ONE * (1.05 if hovered else 1.0),
				Color(1, 1, 1, 1.0 if hovered else 0.92))


func _draw_reward_choice(index: int, option: Dictionary) -> void:
	var rect: Rect2 = REWARD_RECTS[index]
	var hovered := rect.has_point(mouse_position)
	var pulse := 0.5 + 0.25 * sin(_flash * 6.0 + float(index))
	if hovered:
		draw_rect(rect.grow(3.0), Color(0.35, 1.0, 0.7, 0.3), true)
	draw_rect(rect, Color(0.09, 0.16, 0.2, 0.92), true)
	draw_rect(rect, Color(0.3, 0.92, 0.68, 0.95 if hovered else pulse * 0.7), false,
		2.0 if hovered else 1.0)
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	var title := ProgressRules.module_name(type_id, level)
	draw_string(HangarAssets.font(), rect.position + Vector2(12, 16), title,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24, 11,
		Color(0.9, 0.92, 1.0, 0.96))
	draw_string(HangarAssets.font(), rect.position + Vector2(12, 30),
		"Niveau %d" % level, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24, 9,
		Color(0.58, 0.82, 0.74, 0.9))
	var module: ShipModule = null
	if controller != null and controller.ship.source_state != null:
		module = controller.ship.source_state.catalog.make_module(type_id, level)
	if module != null:
		for value in HangarAssets.module_layers(module):
			var layer: Dictionary = value
			var texture: Texture2D = layer.get("texture", null)
			if texture == null:
				continue
			var texture_size := texture.get_size()
			var layer_scale: Vector2 = layer.get("scale", Vector2.ONE)
			var icon_offset: Vector2 = layer.get("offset", Vector2.ZERO)
			# Comme la boutique et la vue en vol, la carte de récompense
			# n'affiche pas la barre de PV statique du module.
			if icon_offset == Vector2(-18, 0) and layer_scale == Vector2(1, 1.5):
				continue
			var icon_scale := 0.42
			# Dans cette carte, les modules sont dessinés à plat (sans la
			# rotation -90° du hangar) : l'offset de couche suit donc le même
			# repère. Sans lui, le canon HD dépassait à gauche de son icône.
			draw_set_transform(rect.position + Vector2(rect.size.x - 28, 17)
				+ icon_offset * icon_scale, float(layer.get("rotation", 0.0)),
				Vector2(icon_scale, icon_scale) * layer_scale)
			draw_texture_rect(texture, Rect2(-texture_size / 2.0, texture_size), false,
				Color(1, 1, 1, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _format_time() -> String:
	var seconds := int(controller.state.time_frames / 60.0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func _draw_centered(texture: Texture2D, at: Vector2, rotation: float,
		scale_value: Vector2, tint: Color) -> void:
	if texture == null:
		return
	var natural := texture.get_size()
	draw_set_transform(at, rotation, scale_value)
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
