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