class_name GameUI
extends Control
## Interface de partie et écrans de fin.
##
## Le HUD reprend les éléments réellement présents dans l'objet `UIpanel` de la
## scène `level1` : compteur de cristaux (750/18), bouton retour (780/447),
## jauge de carburant et joystick (70/412). La petite jauge d'origine est
## remplacée par le grand cadre fourni `fuelreserve.png`, à droite.
## La vie n'est PAS une barre globale dans l'original : chaque module porte sa
## barre de PV, dessinée par GameView. Les boucliers sont des modules et sont
## donc représentés par leurs propres PV.
##
## Le panneau de victoire reproduit `LevelCongrats` / `win_panel` (objet 133)
## extrait de l'APK : fond MSlice9, titre, deux récompenses avec modules
## tournés (-90°), flèches, boutons de choix et OK.
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   game_hud_geometry.gd : nombres et accès au JSON Data/ui/gameHud.json
##   game_hud_skin.gd     : tout le dessin
##   game_ui.gd           : ce fichier — état, temps, et l'API utilisée par
##                          game_screen.gd (positions de clic du panneau)

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const SKIN := preload("res://scripts/game/game_hud_skin.gd")
const FARM_ALERTS := preload("res://scripts/game/farm_alerts.gd")
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")

static var BACK_RECT := GEOMETRY.back_rect()
static var WIN_OK_RECT := GEOMETRY.win_ok_rect()
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image.
var draw_target = null
static var WIN_REWARD_BTN_LEFT := GEOMETRY.win_reward_btn_left()
static var WIN_REWARD_BTN_RIGHT := GEOMETRY.win_reward_btn_right()
static var WIN_REWARD_BTN_RECT_SIZE := GEOMETRY.win_reward_btn_rect_size()


func sync_game_hud_layout(layout: Node, hide_layout: bool = true) -> void:
	## Le bouton retour vient du nœud du layout de la scène : l'éditeur le
	## montre et le déplace, le jeu lit sa position avant de dessiner. Sans
	## nœud (tests, captures), la valeur du JSON reste. Le bouton OK du panneau
	## de fin a une seule source : `set_win_panel_layout` (`WinPanel/OK_RECT`).
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
	if layout == null:
		return
	var origin := Vector2.ZERO
	if layout is Control:
		origin = (layout as Control).position
	for value in layout.get_children():
		var control := value as Control
		if control == null:
			continue
		var rect := Rect2(control.position + origin, control.size)
		match String(control.name):
			"BACK_RECT": BACK_RECT = rect
	if hide_layout:
		layout.visible = false
	queue_redraw()

const FARM_EXTRACT_RECT := Rect2(536, 12, 112, 34)
const WIN_PANEL_RECT := Rect2(158, 70, 504, 340)
const WIN_SLICE9_ANIM := 10
const WIN_BTN_ANIM := 144
const WIN_CARD_SIZE := Vector2(210, 160)
const WIN_CARD_TOP_LEFT := Vector2(182, 220)
const WIN_CARD_TOP_RIGHT := Vector2(428, 220)
const WIN_CARD_BUTTON_Y := 122.0

var controller: GameController = null
var mouse_position := Vector2.ZERO
var reward_options: Array = []
var reward_error := ""
var farm_confirm := false
## État visuel du bouton retour. Le clic réel déclenche le retour au hangar :
## ce drapeau sert aux captures et aux tests de l'état « appui ».
var back_pressed := false
var _flash := 0.0
var _fuel_alert_timer := 0.0

# LevelCongrats animation state
## Les temps animés suivent `state.time_frames` (un pas fixe par frame de
## simulation), pas le delta réel : `_process(delta)` avançait l'animation du
## panneau de victoire selon l'horloge murale, donc une image sur deux
## différait dans les captures `--render-game`.
const ANIM_STEP := 1.0 / 60.0
var _win_start_frame := -1
var _alert_start_frame := -1
## Géométrie du panneau de victoire, lue dans `scenes/game_win_panel.tscn`.
## `null` = valeurs du JSON (tests et captures en code).
var _win_panel = null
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
	_win_start_frame = -1
	_alert_start_frame = -1
	_sync_animations()
	queue_redraw()


func set_win_panel_layout(layout: Node) -> void:
	## Panneau de victoire : `scenes/game_win_panel.tscn` porte des marqueurs
	## éditables. Sans layout (tests, captures en code), `null` fait garder la
	## géométrie du JSON.
	_win_panel = WIN_PANEL.from_layout(layout) if layout != null else null
	## Le clic et le survol du bouton OK lisent le rectangle dessiné
	## (`geom.ok`), même quand la scène déplace le marqueur OK_RECT.
	WIN_OK_RECT = _win_panel.ok if _win_panel != null else GEOMETRY.win_ok_rect()
	queue_redraw()


func set_reward_options(options: Array) -> void:
	reward_options = options.duplicate(true)
	queue_redraw()


func set_reward_error(message: String) -> void:
	reward_error = message
	queue_redraw()


func reset_win_time() -> void:
	# Repère la frame de victoire : l'animation du panneau se recalcule ensuite
	# à partir de `state.time_frames`, donc identique à chaque partie et à
	# chaque capture.
	_win_start_frame = _anim_frame()
	_sync_animations()


func show_fuel_alert() -> void:
	_alert_start_frame = _anim_frame()
	_fuel_alert_timer = GEOMETRY.ALERT_DURATION
	queue_redraw()


func _process(_delta: float) -> void:
	# Aucun temps réel ici : `_draw()` et `_process()` doivent donner la même
	# image pour une même frame de simulation, sinon les captures de référence
	# varient d'un lancement à l'autre.
	if controller != null:
		_sync_animations()
	queue_redraw()


func _anim_frame() -> int:
	return int(controller.state.time_frames) if controller != null else 0


func _sync_animations() -> void:
	if controller == null:
		return
	var frames := _anim_frame()
	_flash = float(frames) * ANIM_STEP
	if _win_start_frame >= 0:
		_win_time = float(frames - _win_start_frame) * GEOMETRY.WIN_TIME_STEP
		_win_module_anims[0] = int(_win_time * GEOMETRY.WIN_MODULE_FRAME_RATE) % 8
		_win_module_anims[1] = int(_win_time * GEOMETRY.WIN_MODULE_FRAME_RATE
			+ GEOMETRY.WIN_MODULE_FRAME_OFFSET) % 8
		_win_highlight_anims[0] = int(_win_time * GEOMETRY.WIN_HIGHLIGHT_FRAME_RATE) % 8
		_win_highlight_anims[1] = int(_win_time * GEOMETRY.WIN_HIGHLIGHT_FRAME_RATE
			+ GEOMETRY.WIN_HIGHLIGHT_FRAME_OFFSET) % 8
	if _alert_start_frame >= 0:
		_fuel_alert_timer = maxf(0.0, GEOMETRY.ALERT_DURATION
			- float(frames - _alert_start_frame) * ANIM_STEP)


func _draw() -> void:
	var canvas = draw_target if draw_target != null else self
	if controller != null and controller.farm_mode:
		# La Faille a son propre HUD et son propre panneau de fin : ne pas
		# laisser le panneau de campagne recouvrir le bonus de risque.
		if controller.state.is_finished():
			_draw_farm_end_panel(canvas)
		else:
			# Les alertes restent au-dessus du monde réduit, sous le HUD de la
			# Faille : leurs bandeaux évitent les zones du HUD.
			FARM_ALERTS.draw(canvas, controller, Vector2(App.STAGE_SIZE))
			SKIN.draw(canvas, controller, mouse_position, _flash, _fuel_alert_timer,
				_win_time, _win_module_anims, _win_highlight_anims,
				reward_options, reward_error, back_pressed, _win_panel)
			_draw_farm_hud(canvas)
		return
	SKIN.draw(canvas, controller, mouse_position, _flash, _fuel_alert_timer, _win_time,
		_win_module_anims, _win_highlight_anims, reward_options, reward_error,
		back_pressed, _win_panel)


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func _draw_farm_hud(canvas) -> void:
	var farm := controller.enemies.farm if controller.enemies != null else null
	if farm == null:
		return
	var panel := Rect2(12, 12, 286, 54)
	canvas.draw_rect(panel, Color(0.035, 0.07, 0.11, 0.9), true)
	canvas.draw_rect(panel, Color(0.38, 0.9, 0.78, 0.55), false, 1.0)
	var font := HangarAssets.font()
	var headline := _t("UI_FARM_HEADLINE_PREP")
	if farm.wave > 0:
		headline = _t("UI_FARM_HEADLINE_WAVE") % farm.wave
	canvas.draw_string(font, Vector2(22, 30), headline,
		HORIZONTAL_ALIGNMENT_LEFT, 266, 12, Color(0.78, 0.98, 0.9, 0.98))
	canvas.draw_string(font, Vector2(22, 47),
		_t("UI_FARM_COMBO_LOOT") % [farm.combo,
			int(farm.pending_crystals) + controller.environment.crystals_collected],
		HORIZONTAL_ALIGNMENT_LEFT, 266, 10, Color(0.72, 0.86, 0.92, 0.9))
	if farm.phase == "prep":
		canvas.draw_string(font, Vector2(22, 59),
			_t("UI_FARM_START_IN") % ceili(farm.timer / 60.0),
			HORIZONTAL_ALIGNMENT_LEFT, 266, 8, Color(1.0, 0.78, 0.46, 0.86))
	elif farm.phase == "intermission":
		canvas.draw_string(font, Vector2(22, 59), _t("UI_FARM_READY_NEXT"),
			HORIZONTAL_ALIGNMENT_LEFT, 266, 8, Color(0.48, 0.92, 0.72, 0.86))
	var risk_rect := Rect2(12, 70, 286, 20)
	var has_risk := farm.risk_bonus > 0
	canvas.draw_rect(risk_rect, Color(0.14, 0.07, 0.02, 0.92) if has_risk
		else Color(0.035, 0.055, 0.075, 0.74), true)
	canvas.draw_rect(risk_rect, Color(1.0, 0.58, 0.22, 0.72) if has_risk
		else Color(0.38, 0.45, 0.48, 0.42), false, 1.0)
	var risk_text := _t("UI_FARM_RISK_IDLE")
	var risk_color := Color(0.72, 0.72, 0.66, 0.7)
	if has_risk:
		risk_text = _t("UI_FARM_RISK_ACTIVE") % farm.risk_bonus
		risk_color = Color(1.0, 0.78, 0.42, 0.96)
	canvas.draw_string(font, Vector2(20, 84), risk_text,
		HORIZONTAL_ALIGNMENT_LEFT, 270, 8, risk_color)
	_draw_farm_extract_button(canvas)



func _draw_farm_extract_button(canvas) -> void:
	## Le bouton n'apparaît que pendant une vague : on ne peut pas extraire
	## depuis l'écran de fin, et un clic ne doit pas doubler la sortie.
	if not controller.farm_can_extract():
		return
	var hovered := FARM_EXTRACT_RECT.has_point(mouse_position)
	canvas.draw_rect(FARM_EXTRACT_RECT, Color(0.16, 0.11, 0.05, 0.95) if not hovered
		else Color(0.32, 0.22, 0.08, 0.98), true)
	canvas.draw_rect(FARM_EXTRACT_RECT, Color(1.0, 0.72, 0.34, 0.95 if hovered else 0.65),
		false, 1.0)
	canvas.draw_string(HangarAssets.font(), FARM_EXTRACT_RECT.position + Vector2(0, 22),
		_t("UI_FARM_CONFIRM") if farm_confirm else _t("UI_FARM_EXTRACT"),
		HORIZONTAL_ALIGNMENT_CENTER, FARM_EXTRACT_RECT.size.x, 11,
		Color(1.0, 0.9, 0.66, 0.98))
	var farm = controller.enemies.farm if controller.enemies != null else null
	var hint := _t("UI_FARM_FULL_LOOT")
	if farm != null and farm.risk_bonus > 0:
		hint = _t("UI_FARM_LOOT_PLUS_BONUS") % farm.risk_bonus
	canvas.draw_string(HangarAssets.font(), FARM_EXTRACT_RECT.position + Vector2(0, 32),
		_t("UI_FARM_CLICK_AGAIN") if farm_confirm else hint,
		HORIZONTAL_ALIGNMENT_CENTER, FARM_EXTRACT_RECT.size.x, 6,
		Color(1.0, 0.78, 0.46, 0.78))



func set_farm_confirm(value: bool) -> void:
	if farm_confirm == value:
		return
	farm_confirm = value
	queue_redraw()



func _draw_farm_end_panel(canvas) -> void:
	## Panneau de fin dédié : aucune planète, aucun choix de module, aucune
	## récompense de campagne. Le joueur voit exactement ce qui a été bancarisé.
	canvas.draw_rect(Rect2(0, 0, 820, 480), Color(0.015, 0.025, 0.045, 0.86))
	var slice9_tex := HangarAssets.texture(WIN_SLICE9_ANIM)
	if slice9_tex != null:
		canvas.draw_texture_rect(slice9_tex, WIN_PANEL_RECT, false,
			Color(1, 1, 1, 0.94))
	var font := HangarAssets.font()
	var result := controller.farm_result
	var extracted := bool(result.get("extracted", false))
	var abandoned := bool(result.get("abandoned", false))
	var title := _t("UI_FARM_SHIP_DESTROYED")
	if extracted:
		title = _t("UI_FARM_EXTRACTED")
	elif abandoned:
		title = _t("UI_FARM_LEFT")
	var title_color := Color(0.55, 1.0, 0.78) if extracted else Color(1.0, 0.55, 0.42)
	canvas.draw_string(font, Vector2(210, 120), title, HORIZONTAL_ALIGNMENT_CENTER, 400, 23,
		title_color)
	canvas.draw_string(font, Vector2(210, 142), _t("UI_FARM_SUBTITLE"),
		HORIZONTAL_ALIGNMENT_CENTER, 400, 9, Color(0.56, 0.72, 0.8, 0.9))
	var wave_value := int(result.get("wave", 0))
	var banked := int(result.get("crystals", 0))
	var salvage := int(result.get("salvage", 100))
	var best_combo := int(result.get("maxCombo", 0))
	var risk_bonus := int(result.get("riskBonus", 0))
	var risk_lost := int(result.get("riskBonusLost", 0))
	var risk_secured := int(result.get("riskBonusSecured", 0))
	var lines := [
		_t("UI_FARM_WAVE_REACHED") % wave_value,
		_t("UI_FARM_BEST_STREAK") % best_combo,
		_t("UI_FARM_BANKED") % banked,
		_t("UI_FARM_LOOT_KEPT") % salvage,
	]
	for index in range(lines.size()):
		canvas.draw_string(font, Vector2(240, 176 + index * 20), lines[index],
			HORIZONTAL_ALIGNMENT_CENTER, 340, 13, Color(0.86, 0.94, 0.96, 0.95))
	var unsecured := risk_bonus if not extracted else 0
	var lost := risk_lost
	if unsecured > 0:
		lost = unsecured
	var has_risk_line := risk_secured > 0 or lost > 0
	if has_risk_line:
		var risk_text := _t("UI_FARM_RISK_LOST") % lost
		var risk_color := Color(1.0, 0.55, 0.4, 0.95)
		if risk_secured > 0:
			risk_text = _t("UI_FARM_RISK_SECURED") % risk_secured
			risk_color = Color(0.55, 0.96, 0.72, 0.96)
		canvas.draw_string(font, Vector2(240, 256), risk_text,
			HORIZONTAL_ALIGNMENT_CENTER, 340, 11, risk_color)
	var message_y := 276 if has_risk_line else 268
	if abandoned:
		canvas.draw_string(font, Vector2(214, message_y), _t("UI_FARM_ABANDON_MSG"),
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.65, 0.48, 0.9))
	elif not extracted:
		canvas.draw_string(font, Vector2(214, message_y), _t("UI_FARM_LOSS_MSG"),
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.65, 0.48, 0.9))
	else:
		canvas.draw_string(font, Vector2(214, message_y), _t("UI_FARM_SAFE_MSG"),
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(0.55, 0.92, 0.72, 0.9))
	if bool(result.get("saveFailed", false)):
		canvas.draw_string(font, Vector2(214, message_y + 18), _t("UI_FARM_SAVE_FAILED"),
			HORIZONTAL_ALIGNMENT_CENTER, 392, 8, Color(1.0, 0.55, 0.42, 0.95))
	_draw_end_button(font, _t("UI_FARM_BACK"), canvas)



func _draw_end_button(font: Font, label := "", canvas = null) -> void:
	## Bouton unique quand il n'y a rien à choisir (défaite, niveau sans
	## récompense, sortie de Faille). Même géométrie que le clic (WIN_OK_RECT).
	var target = canvas if canvas != null else (draw_target if draw_target != null else self)
	if label.is_empty():
		label = _t("UI_WIN_CONTINUE")
	var hovered := WIN_OK_RECT.has_point(mouse_position)
	var btn := HangarAssets.texture(WIN_BTN_ANIM, 1 if hovered else 0)
	if hovered:
		target.draw_rect(WIN_OK_RECT, Color(0.35, 1.0, 0.7, 0.22), true)
	if btn != null:
		SKIN.draw_button(target, btn, WIN_OK_RECT, Color.WHITE)
	target.draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 376), label,
		HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 9,
		Color(0.72, 0.88, 0.94, 0.92))



func _draw_centered(texture: Texture2D, at: Vector2, rotation: float,
		scale_value: Vector2, tint: Color) -> void:
	if texture == null:
		return
	var natural := HangarAssets.display_size(texture)
	draw_set_transform(at, rotation, scale_value)
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func reward_card_rect(index: int, count: int) -> Rect2:
	var origin := WIN_CARD_TOP_LEFT
	if count <= 1:
		origin = Vector2(WIN_PANEL_RECT.get_center().x - WIN_CARD_SIZE.x / 2.0,
			WIN_CARD_TOP_LEFT.y)
	elif index > 0:
		origin = WIN_CARD_TOP_RIGHT
	return Rect2(origin, WIN_CARD_SIZE)


static func reward_button_rect(index: int, count: int) -> Rect2:
	## Une seule carte : le bouton est le bouton OK dessiné par le SKIN.
	if count == 1 and index == 0:
		return WIN_OK_RECT
	var card := reward_card_rect(index, count)
	return Rect2(card.get_center().x - WIN_REWARD_BTN_RECT_SIZE.x / 2.0,
		card.position.y + WIN_CARD_BUTTON_Y - WIN_REWARD_BTN_RECT_SIZE.y / 2.0,
		WIN_REWARD_BTN_RECT_SIZE.x, WIN_REWARD_BTN_RECT_SIZE.y)
