class_name GameUI
extends Control
## Interface de partie et écrans de fin.
##
## Le HUD reprend les éléments de l'objet `UIpanel` de la scène `level1` :
## compteur de cristaux (750/18), bouton retour (780/447), jauge de carburant
## et joystick (70/412). Le compteur, la jauge, le bouton rouge d'extraction et
## le panneau de fin sont dessinés en vectoriel à coins vifs, sans changer les
## informations affichées.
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
static var PAUSE_RECT := GEOMETRY.pause_rect()
static var WIN_OK_RECT := GEOMETRY.WIN_END_CONFIRM_RECT
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image.
var draw_target = null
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
			"PAUSE_RECT": PAUSE_RECT = rect
	if hide_layout:
		layout.visible = false
	queue_redraw()

const WIN_PANEL_RECT := Rect2(158, 70, 504, 340)
## Bande basse du panneau de Faille : le bouton OK est centré dans le panneau
## (`farm_ok_rect`) et la bande commence au-dessus de la consigne.
const WIN_PANEL_FOOTER_HEIGHT := 110.0
## Cartes d'amélioration refondues : toute la carte est tactile (302 x 80),
## empilées dans la colonne de droite du panneau de campagne.
const WIN_CARD_SIZE := Vector2(302, 80)
const WIN_CARD_TOP_LEFT := Vector2(478, 218)
const WIN_CARD_TOP_RIGHT := Vector2(478, 304)
const WIN_CARD_BUTTON_Y := 0.0

var controller: GameController = null
## Taille logique du stage : 820 x 480 au cadrage commun, plus large sur
## mobile 20:9 (largeur logique étendue, sans étirement).
var stage_size: Vector2 = Vector2(App.STAGE_SIZE)
var mouse_position := Vector2.ZERO
var reward_options: Array = []
var reward_error := ""
## Index de la carte d'amélioration sélectionnée (-1 = aucune). Le clic sur
## une carte ne fait que sélectionner ; seul le bouton de confirmation engage
## la récompense.
var reward_selected := -1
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
## Horloge propre du panneau : avance en temps réel hors mode rendu (pour
## l'animation d'attribution des récompenses) et reste gelée en capture.
var _win_preview_time := -1.0
var _render_mode_ui := false
## Géométrie du panneau de victoire, lue dans `scenes/game_win_panel.tscn`.
## `null` = valeurs du JSON (tests et captures en code).
var _win_panel = null
var _win_time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	set_process(true)


func set_stage_size(value: Vector2) -> void:
	## Largeur logique étendue du stage (partie 20:9) : le HUD ancre ses
	## groupes aux bords réels et le voile de fin couvre tout le stage.
	var logical := Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	if logical.is_equal_approx(stage_size):
		return
	stage_size = logical
	custom_minimum_size = logical
	size = logical
	queue_redraw()


func extra_x() -> float:
	## Largeur logique ajoutée par rapport au stage 820 x 480.
	return maxf(0.0, stage_size.x - App.STAGE_SIZE.x)


func back_rect() -> Rect2:
	## Bouton retour (extraction en Faille) ancré au bord droit du stage.
	return Rect2(BACK_RECT.position + Vector2(extra_x(), 0.0), BACK_RECT.size)


func pause_rect() -> Rect2:
	## Bouton pause du HUD, ancré au bord droit avec le bouton retour.
	return Rect2(PAUSE_RECT.position + Vector2(extra_x(), 0.0), PAUSE_RECT.size)


static func farm_ok_rect() -> Rect2:
	## Bouton OK du panneau de fin de la Faille : centré horizontalement dans
	## le panneau, même hauteur et même taille que le bouton de campagne.
	var base := GEOMETRY.win_ok_rect()
	return Rect2(Vector2(WIN_PANEL_RECT.get_center().x - base.size.x * 0.5,
		base.position.y), base.size)


func win_ok_rect() -> Rect2:
	## Bouton OK du panneau de fin, centré dans le panneau courant.
	var rect := farm_ok_rect() if controller != null and controller.farm_mode else WIN_OK_RECT
	return Rect2(rect.position + Vector2(extra_x() * 0.5, 0.0), rect.size)


func reward_card_screen_rect(index: int, count: int) -> Rect2:
	## Carte de récompense dans le repère du stage (panneau centré), en
	## suivant les marqueurs de la scène quand elle est présente.
	var shift := Vector2(extra_x() * 0.5, 0.0)
	var local := _reward_card_slot_button(index, count)
	return Rect2(local.position + shift, local.size)


func set_controller(value: GameController) -> void:
	controller = value
	_win_start_frame = -1
	_alert_start_frame = -1
	_fuel_alert_timer = 0.0
	_win_time = 0.0
	_win_preview_time = -1.0
	back_pressed = false
	farm_confirm = false
	_sync_animations()
	queue_redraw()


func set_win_panel_layout(layout: Node) -> void:
	## Panneau de victoire : `scenes/game_win_panel.tscn` porte des marqueurs
	## éditables. Sans layout (tests, captures en code), `null` fait garder la
	## géométrie par défaut (nouveau bouton de confirmation).
	_win_panel = WIN_PANEL.from_layout(layout) if layout != null else null
	## Le clic et le survol du bouton de confirmation lisent le rectangle dessiné
	## (`geom.ok`), même quand la scène déplace le marqueur OK_RECT.
	WIN_OK_RECT = _win_panel.ok if _win_panel != null else GEOMETRY.WIN_END_CONFIRM_RECT
	queue_redraw()


func set_render_mode(enabled: bool) -> void:
	## En capture, l'horloge du panneau est gelée : `set_win_preview_time`
	## choisit l'instant exact pour un rendu reproductible.
	_render_mode_ui = enabled
	if not enabled:
		_win_preview_time = -1.0


func set_win_preview_time(value: float) -> void:
	_win_preview_time = maxf(0.0, value)
	_win_time = _win_preview_time
	queue_redraw()


func set_reward_options(options: Array) -> void:
	reward_options = options.duplicate(true)
	if reward_selected >= reward_options.size():
		reward_selected = -1
	queue_redraw()


func set_reward_selection(index: int) -> void:
	if reward_selected == index:
		return
	reward_selected = index
	queue_redraw()


func set_reward_error(message: String) -> void:
	reward_error = message
	queue_redraw()


func reset_win_time() -> void:
	# Départ de l'animation du panneau : l'horloge propre avance ensuite avec
	# `delta` hors mode rendu (les captures utilisent `set_win_preview_time`).
	_win_start_frame = _anim_frame()
	_win_preview_time = -1.0
	_win_time = 0.0
	queue_redraw()


func show_fuel_alert() -> void:
	_alert_start_frame = _anim_frame()
	_fuel_alert_timer = GEOMETRY.ALERT_DURATION
	queue_redraw()


func _process(delta: float) -> void:
	# Le HUD reste calé sur les frames de simulation (captures reproductibles).
	# Seule l'horloge du panneau de fin avance en temps réel hors mode rendu
	# pour l'animation d'attribution des récompenses.
	if controller != null:
		_sync_animations(delta)
	queue_redraw()


func _anim_frame() -> int:
	return int(controller.state.time_frames) if controller != null else 0


func _sync_animations(delta: float = 0.0) -> void:
	if controller == null:
		return
	var frames := _anim_frame()
	_flash = float(frames) * ANIM_STEP
	if _win_preview_time >= 0.0:
		_win_time = _win_preview_time
	elif _win_start_frame >= 0 and not _render_mode_ui and delta > 0.0:
		_win_time += delta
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
			# Faille : leurs bandeaux évitent les zones du HUD. La fenêtre
			# visible est centrée dans le stage étendu (marge `extra_x()/2`).
			FARM_ALERTS.draw(canvas, controller, stage_size,
				Vector2(extra_x() * 0.5, 0.0), back_rect())
			SKIN.draw(canvas, controller, mouse_position, _flash, _fuel_alert_timer,
				_win_time, reward_options, reward_error, back_pressed, _win_panel,
				stage_size, reward_selected)
			_draw_farm_hud(canvas)
		return
	SKIN.draw(canvas, controller, mouse_position, _flash, _fuel_alert_timer, _win_time,
		reward_options, reward_error, back_pressed, _win_panel, stage_size,
		reward_selected)


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


static func farm_extract_caption_rect() -> Rect2:
	## Légende collée à gauche du bouton pause, entre lui et le bouton rouge :
	## elle suit `BACK_RECT` quand le layout éditable le déplace, puis passe
	## au-dessus s'il manque de place.
	return _caption_rect(BACK_RECT, Vector2(App.STAGE_SIZE))


func farm_extract_caption_screen_rect() -> Rect2:
	## Même légende dans le repère du stage étendu (bouton ancré à droite).
	return _caption_rect(back_rect(), stage_size)


static func _caption_rect(back: Rect2, stage: Vector2) -> Rect2:
	var width := 124.0
	var height := 42.0
	## Réserve la largeur du bouton pause et son espacement à gauche du retour.
	var x := back.position.x - 12.0 - PAUSE_RECT.size.x - 12.0 - width
	var y := back.get_center().y - height * 0.5
	if x < 8.0:
		x = clampf(back.get_center().x - width * 0.5, 8.0, stage.x - width - 8.0)
		y = back.position.y - 8.0 - height
	return Rect2(x, clampf(y, 8.0, stage.y - height - 8.0), width, height)


func _draw_farm_hud(canvas) -> void:
	var farm := controller.enemies.farm if controller.enemies != null else null
	if farm == null:
		return
	var panel := Rect2(12, 12, 286, 54)
	canvas.draw_rect(panel, Color("08172aee"), true)
	canvas.draw_rect(panel, Color("387995"), false, 1.0)
	canvas.draw_rect(Rect2(panel.position, Vector2(2, panel.size.y)), Color("68e9ff"))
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
	_draw_farm_extract_caption(canvas)



func _draw_farm_extract_caption(canvas) -> void:
	## L'extraction se fait avec le bouton rouge en bas à droite : cette
	## légende rappelle son action et l'état de confirmation. Elle n'apparaît
	## que pendant une vague, quand l'extraction est ouverte.
	if not controller.farm_can_extract():
		return
	var hovered := back_rect().has_point(mouse_position)
	var active := farm_confirm or hovered
	var caption := farm_extract_caption_screen_rect()
	canvas.draw_rect(caption,
		Color(0.16, 0.11, 0.05, 0.95) if not active else Color(0.32, 0.22, 0.08, 0.98), true)
	canvas.draw_rect(caption,
		Color(1.0, 0.72, 0.34, 0.95 if active else 0.65), false, 1.0)
	canvas.draw_string(HangarAssets.font(), caption.position + Vector2(0, 17),
		_t("UI_FARM_CONFIRM") if farm_confirm else _t("UI_FARM_EXTRACT"),
		HORIZONTAL_ALIGNMENT_CENTER, caption.size.x, 10,
		Color(1.0, 0.9, 0.66, 0.98))
	var farm = controller.enemies.farm if controller.enemies != null else null
	var hint := _t("UI_FARM_FULL_LOOT")
	if farm != null and farm.risk_bonus > 0:
		hint = _t("UI_FARM_LOOT_PLUS_BONUS") % farm.risk_bonus
	canvas.draw_string(HangarAssets.font(), caption.position + Vector2(0, 33),
		_t("UI_FARM_CLICK_AGAIN") if farm_confirm else hint,
		HORIZONTAL_ALIGNMENT_CENTER, caption.size.x, 7,
		Color(1.0, 0.78, 0.46, 0.78))



func set_farm_confirm(value: bool) -> void:
	if farm_confirm == value:
		return
	farm_confirm = value
	queue_redraw()



func _draw_farm_end_panel(canvas) -> void:
	## Panneau de fin dédié : aucune planète, aucun choix de module, aucune
	## récompense de campagne. Le joueur voit exactement ce qui a été bancarisé.
	canvas.draw_rect(Rect2(0, 0, stage_size.x, stage_size.y),
		Color(0.015, 0.025, 0.045, 0.86))
	canvas = SKIN.shifted(canvas, Vector2(extra_x() * 0.5, 0.0))
	SKIN.draw_end_panel_frame(canvas, WIN_PANEL_RECT, WIN_PANEL_FOOTER_HEIGHT)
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
	var daily_reward := int(result.get("dailyReward", 0))
	var lines := [
		_t("UI_FARM_WAVE_REACHED") % wave_value,
		_t("UI_FARM_BEST_STREAK") % best_combo,
		_t("UI_FARM_BANKED") % banked,
		_t("UI_FARM_LOOT_KEPT") % salvage,
	]
	for index in range(lines.size()):
		canvas.draw_string(font, Vector2(240, 176 + index * 18), lines[index],
			HORIZONTAL_ALIGNMENT_CENTER, 340, 13, Color(0.86, 0.94, 0.96, 0.95))
	var cursor_y := 250.0
	if daily_reward > 0:
		canvas.draw_string(font, Vector2(214, cursor_y),
			_t("UI_FARM_DAILY_REWARD") % daily_reward,
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.84, 0.36, 0.96))
		cursor_y += 14.0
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
		canvas.draw_string(font, Vector2(240, cursor_y), risk_text,
			HORIZONTAL_ALIGNMENT_CENTER, 340, 10, risk_color)
		cursor_y += 14.0
	var message_y := cursor_y + 2.0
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
		canvas.draw_string(font, Vector2(214, message_y + 14.0), _t("UI_FARM_SAVE_FAILED"),
			HORIZONTAL_ALIGNMENT_CENTER, 392, 8, Color(1.0, 0.55, 0.42, 0.95))
	_draw_end_button(font, _t("UI_FARM_BACK"), canvas)



func _draw_end_button(font: Font, label := "", canvas = null) -> void:
	## Bouton unique du panneau de fin de la Faille : même géométrie que le clic
	## (`win_ok_rect()` en mode Faille).
	var target = canvas if canvas != null else (draw_target if draw_target != null else self)
	if label.is_empty():
		label = _t("UI_WIN_CONTINUE")
	var rect := farm_ok_rect()
	var hovered := win_ok_rect().has_point(mouse_position)
	SKIN.draw_win_button(target, rect, hovered)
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
	## Carte entièrement tactile : avec une seule option, elle occupe la
	## première carte (haut) ; avec deux, la première en haut et la seconde
	## en dessous.
	var slot_index := 0 if count <= 1 else clampi(index, 0, 1)
	return WIN_PANEL.card_rect(slot_index)


static func reward_button_rect(index: int, count: int) -> Rect2:
	## La carte elle-même est la zone tactile de sélection.
	return reward_card_rect(index, count)


func _reward_card_slot_button(index: int, count: int) -> Rect2:
	if _win_panel != null:
		var slots: Array = _win_panel.slots
		var slot_index := 0 if count <= 1 else clampi(index, 0, 1)
		if slot_index >= 0 and slot_index < slots.size():
			var slot: Dictionary = slots[slot_index]
			if not slot.is_empty() and slot.has("button"):
				var rect: Rect2 = slot["button"]
				if rect.size.x > 0.0 and rect.size.y > 0.0:
					return rect
	return reward_card_rect(index, count)


func reward_button_center(index: int, count: int) -> Vector2:
	## Centre de la carte réellement dessinée, y compris quand la scène a
	## déplacé les marqueurs. Sert au focus clavier/joypad. Repère du stage
	## (panneau centré décalé de `extra_x()/2`).
	var shift := Vector2(extra_x() * 0.5, 0.0)
	return _reward_card_slot_button(index, count).get_center() + shift
