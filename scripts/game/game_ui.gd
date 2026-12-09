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

static var BACK_RECT := GEOMETRY.back_rect()
static var WIN_OK_RECT := GEOMETRY.win_ok_rect()
static var WIN_REWARD_BTN_LEFT := GEOMETRY.win_reward_btn_left()
static var WIN_REWARD_BTN_RIGHT := GEOMETRY.win_reward_btn_right()
static var WIN_REWARD_BTN_RECT_SIZE := GEOMETRY.win_reward_btn_rect_size()


func sync_game_hud_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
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
			"WIN_OK_RECT": WIN_OK_RECT = rect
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
	_fuel_alert_timer = GEOMETRY.ALERT_DURATION
	queue_redraw()


func _process(delta: float) -> void:
	_flash += delta
	if _fuel_alert_timer > 0.0:
		_fuel_alert_timer = maxf(0.0, _fuel_alert_timer - delta)
	# Les animations du panneau de fin avançaient ici, dans le dessin : un
	# `_draw()` ne devrait pas avoir d'effet de bord sur l'état.
	if controller != null and controller.state.is_finished() and not reward_options.is_empty():
		_advance_win_animation()
	if controller != null:
		queue_redraw()


func _advance_win_animation() -> void:
	_win_time += GEOMETRY.WIN_TIME_STEP
	_win_module_anims[0] = int(_win_time * GEOMETRY.WIN_MODULE_FRAME_RATE) % 8
	_win_module_anims[1] = int(_win_time * GEOMETRY.WIN_MODULE_FRAME_RATE
		+ GEOMETRY.WIN_MODULE_FRAME_OFFSET) % 8
	_win_highlight_anims[0] = int(_win_time * GEOMETRY.WIN_HIGHLIGHT_FRAME_RATE) % 8
	_win_highlight_anims[1] = int(_win_time * GEOMETRY.WIN_HIGHLIGHT_FRAME_RATE
		+ GEOMETRY.WIN_HIGHLIGHT_FRAME_OFFSET) % 8


func _draw() -> void:
	SKIN.draw(self, controller, mouse_position, _flash, _fuel_alert_timer, _win_time,
		_win_module_anims, _win_highlight_anims, reward_options, reward_error)


func _draw_farm_hud() -> void:
	var farm := controller.enemies.farm if controller.enemies != null else null
	if farm == null:
		return
	var panel := Rect2(12, 12, 286, 54)
	draw_rect(panel, Color(0.035, 0.07, 0.11, 0.9), true)
	draw_rect(panel, Color(0.38, 0.9, 0.78, 0.55), false, 1.0)
	var font := HangarAssets.font()
	var headline := "FAILLE  ·  PRÉPARATION"
	if farm.wave > 0:
		headline = "FAILLE  ·  VAGUE %02d" % farm.wave
	draw_string(font, Vector2(22, 30), headline,
		HORIZONTAL_ALIGNMENT_LEFT, 266, 12, Color(0.78, 0.98, 0.9, 0.98))
	draw_string(font, Vector2(22, 47), "SÉRIE x%d  ·  BUTIN %d" % [farm.combo,
		int(farm.pending_crystals) + controller.environment.crystals_collected],
		HORIZONTAL_ALIGNMENT_LEFT, 266, 10, Color(0.72, 0.86, 0.92, 0.9))
	if farm.phase == "prep":
		draw_string(font, Vector2(22, 59), "DÉPART DANS %d" % ceili(farm.timer / 60.0),
			HORIZONTAL_ALIGNMENT_LEFT, 266, 8, Color(1.0, 0.78, 0.46, 0.86))
	elif farm.phase == "intermission":
		draw_string(font, Vector2(22, 59), "PRÊT POUR LA VAGUE SUIVANTE",
			HORIZONTAL_ALIGNMENT_LEFT, 266, 8, Color(0.48, 0.92, 0.72, 0.86))
	_draw_farm_extract_button()



func _draw_farm_extract_button() -> void:
	## Le bouton n'apparaît que pendant une vague : on ne peut pas extraire
	## depuis l'écran de fin, et un clic ne doit pas doubler la sortie.
	if not controller.farm_can_extract():
		return
	var hovered := FARM_EXTRACT_RECT.has_point(mouse_position)
	draw_rect(FARM_EXTRACT_RECT, Color(0.16, 0.11, 0.05, 0.95) if not hovered
		else Color(0.32, 0.22, 0.08, 0.98), true)
	draw_rect(FARM_EXTRACT_RECT, Color(1.0, 0.72, 0.34, 0.95 if hovered else 0.65),
		false, 1.0)
	draw_string(HangarAssets.font(), FARM_EXTRACT_RECT.position + Vector2(0, 22),
		"CONFIRMER" if farm_confirm else "EXTRAIRE",
		HORIZONTAL_ALIGNMENT_CENTER, FARM_EXTRACT_RECT.size.x, 11,
		Color(1.0, 0.9, 0.66, 0.98))
	draw_string(HangarAssets.font(), FARM_EXTRACT_RECT.position + Vector2(0, 32),
		"CLIQUER À NOUVEAU" if farm_confirm else "100 % DU BUTIN",
		HORIZONTAL_ALIGNMENT_CENTER, FARM_EXTRACT_RECT.size.x, 6,
		Color(1.0, 0.78, 0.46, 0.78))



func set_farm_confirm(value: bool) -> void:
	if farm_confirm == value:
		return
	farm_confirm = value
	queue_redraw()



func _draw_farm_end_panel() -> void:
	## Panneau de fin dédié : aucune planète, aucun choix de module, aucune
	## récompense de campagne. Le joueur voit exactement ce qui a été bancarisé.
	draw_rect(Rect2(0, 0, 820, 480), Color(0.015, 0.025, 0.045, 0.86))
	var slice9_tex := HangarAssets.texture(WIN_SLICE9_ANIM)
	if slice9_tex != null:
		draw_texture_rect(slice9_tex, WIN_PANEL_RECT, false,
			Color(1, 1, 1, 0.94))
	var font := HangarAssets.font()
	var result := controller.farm_result
	var extracted := bool(result.get("extracted", false))
	var abandoned := bool(result.get("abandoned", false))
	var title := "VAISSEAU DÉTRUIT"
	if extracted:
		title = "EXTRACTION RÉUSSIE"
	elif abandoned:
		title = "FAILLE QUITTÉE"
	var title_color := Color(0.55, 1.0, 0.78) if extracted else Color(1.0, 0.55, 0.42)
	draw_string(font, Vector2(210, 120), title, HORIZONTAL_ALIGNMENT_CENTER, 400, 23,
		title_color)
	draw_string(font, Vector2(210, 142), "FAILLE DE CRISTAUX  ·  HORS CAMPAGNE",
		HORIZONTAL_ALIGNMENT_CENTER, 400, 9, Color(0.56, 0.72, 0.8, 0.9))
	var wave_value := int(result.get("wave", 0))
	var banked := int(result.get("crystals", 0))
	var salvage := int(result.get("salvage", 100))
	var best_combo := int(result.get("maxCombo", 0))
	var lines := [
		"Vague atteinte : %d" % wave_value,
		"Meilleure série : x%d" % best_combo,
		"Cristaux encaissés : %d" % banked,
		"Butin conservé : %d %%" % salvage,
	]
	for index in range(lines.size()):
		draw_string(font, Vector2(240, 176 + index * 20), lines[index],
			HORIZONTAL_ALIGNMENT_CENTER, 340, 13, Color(0.86, 0.94, 0.96, 0.95))
	if abandoned:
		draw_string(font, Vector2(214, 268),
			"Abandon : la moitié du butin non extrait est perdue.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.65, 0.48, 0.9))
	elif not extracted:
		draw_string(font, Vector2(214, 268),
			"La moitié du butin non extrait est perdue.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.65, 0.48, 0.9))
	else:
		draw_string(font, Vector2(214, 268),
			"Le butin est à l'abri. Reviens quand tu veux.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(0.55, 0.92, 0.72, 0.9))
	if bool(result.get("saveFailed", false)):
		draw_string(font, Vector2(214, 286),
			"Sauvegarde impossible : le butin reste affiché mais n'est pas garanti.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 8, Color(1.0, 0.55, 0.42, 0.95))
	_draw_end_button(font, "RETOUR À LA FAILLE")



func _draw_end_button(font: Font, label := "CONTINUER") -> void:
	## Bouton unique quand il n'y a rien à choisir (défaite, niveau sans
	## récompense, sortie de Faille). Même géométrie que le clic (WIN_OK_RECT).
	var hovered := WIN_OK_RECT.has_point(mouse_position)
	var btn := HangarAssets.texture(WIN_BTN_ANIM, 1 if hovered else 0)
	if hovered:
		draw_rect(WIN_OK_RECT.grow(4.0), Color(0.35, 1.0, 0.7, 0.22), true)
	if btn != null:
		_draw_centered(btn, WIN_OK_RECT.get_center(), 0.0,
			Vector2.ONE * (1.05 if hovered else 1.0), Color.WHITE)
	draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 376), label,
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
