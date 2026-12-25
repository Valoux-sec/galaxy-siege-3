class_name GameScreen
extends "res://scripts/ui/safe_area_screen.gd"
## Écran de jeu interactif, route `game`.
##
## La scène de référence est `level1` (820 x 480) ; elle est cadrée par
## `StageLayout.fit_extended()` : sur les formats proches du stage (16:9 sur
## bureau), toute la largeur est utilisée avec un étirement horizontal d'au
## plus 8 % ; au-delà (mobile 20:9, ultra-large), l'échelle reste uniforme et
## la largeur logique s'étend (1067 x 480 sur 20:9) : le cadre de jeu
## 820 x 480 reste centré, le décor déborde dans les marges et le HUD s'ancre
## aux bords réels du stage ; les formats plus étroits conservent leurs
## proportions. Sur Android, le monde reste plein stage ; le HUD (jauges,
## boutons, panneaux de fin, pause) est replié dans la zone sûre (encoche,
## coins arrondis). Les commandes sont :
##   - clavier : flèches ou ZQSD/WASD ;
##   - souris : maintenir le bouton, direction par rapport au vaisseau ;
##   - tactile : poser le doigt sur le terrain puis glisser, avec un joystick
##     virtuel libre centré sur le point de contact ou fixe selon les
##     préférences ; les boutons du HUD (pause, retour, modules) restent
##     prioritaires et utilisables avec un autre doigt ;
##   - clavier/joypad des panneaux de fin : flèches ou croix/stick gauche pour
##     choisir une carte, Entrée/Espace ou A pour valider ; B comme Échap.
## Aucun de ces chemins ne déplace directement le vaisseau : tous alimentent
## les mêmes entrées de poussée que Ship.as.

const SAVE_PATH := ShipState.PROFILE_PATH
const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
## Modèle du panneau de fin : télémétrie réelle, récompenses et états des cartes.
const WIN_MODEL := preload("res://scripts/game/win_panel_model.gd")
const FIXED_STEP := 1.0 / 60.0
const MAX_CATCHUP := 6
const NAV_STICK_DEADZONE := 0.55
const NAV_STICK_RELEASE := 0.30
const PAD_MOVE_DEADZONE := 0.30
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
## FarmRun est chargé par `preload`, pas par `class_name` : une classe globale
## Godot n'est enregistrée que dans `.godot/global_script_class_cache.cfg`,
## absent d'un export PCK, donc introuvable au chargement (même piège que
## `docs/UI-SCREEN-PATTERN.md`).
const FARM_RUN := preload("res://scripts/game/farm_run.gd")
const DAILY_CHALLENGE := preload("res://scripts/progression/daily_challenge.gd")
const BATTLE_REPORT := preload("res://scripts/game/battle_report.gd")
const HAPTICS := preload("res://scripts/game/game_haptics.gd")
## Seul le monitoring (debug, F3) est chargé au premier usage : son script
## n'entre plus dans la compilation de la première partie.
const PERF_MONITOR_PATH := "res://scripts/game/perf_monitor.gd"
static var _perf_monitor_cache: Script = null


static func perf_monitor_script() -> Script:
	if _perf_monitor_cache == null:
		_perf_monitor_cache = load(PERF_MONITOR_PATH) as Script
	return _perf_monitor_cache


## Calque au-dessus du stage : le joystick tactile libre suit le doigt même
## dans les bandes noires d'un écran plus large que le stage (mobile 20:9).
class JoystickLayer:
	extends Control
	var painter: Callable

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var controller: GameController = null
var view: GameView = null
var ui: GameUI = null
var effects_node: Effects = null
var _stage: Control = null
var _background: ColorRect = null
## Le monde et ses VFX de combat sont rendus dans un SubViewport dimensionné sur
## la taille réelle du stage, puis affichés sans perte : à 1920 x 1080 le monde
## est donc rendu nativement en 1920 x 1080, et non plus dans un render target
## 1,4x agrandi et flou. Le HUD, les pièces et les cris restent dessinés à la
## résolution du stage.
##
## La campagne et la Faille (portail de farm) utilisent le même rendu natif :
## aucun agrandissement flou du monde, y compris en 1440p et 4K. Le plafond
## 5,0 couvre 4K (échelle 4,5) avec une petite marge.
const WORLD_RENDER_SCALE_CAP := 5.0
var _world_viewport: SubViewport = null
var _world_display: TextureRect = null
var _render_mode := false
var _configured := false
var _accumulator := 0.0
var _keyboard_input: Dictionary = {
	"up": false, "down": false, "left": false, "right": false,
}
var _escape_down := false
var _mouse_position := Vector2.ZERO
var _touch_index := -1
var _joystick_layer: JoystickLayer = null
var _save_path := SAVE_PATH
var _profile: ShipState = null
var _reward_options: Array = []
var _outcome_claimed := false
var _loot_applied := false
var _metadata_applied := false
var _leaving := false
var _ui_hover := ""
var _reward_focus := 0
## Focus clavier/manette sur le bouton de confirmation (sinon sur une carte).
var _confirm_focused := false
## Index de la carte sélectionnée (-1 = aucune).
var _reward_selected := -1
## Verrou anti-double appui : une récompense ne peut être engagée qu'une fois.
var _claim_in_progress := false
var _nav_stick_axes := Vector2.ZERO
var _nav_stick_direction := Vector2i.ZERO
## Focus clavier/manette des commandes HUD en partie (modules 55/56/57 et
## bouton retour). Vide quand le joueur utilise la souris ou le tactile.
var _hud_focus_key := ""
## Navigation manette dans la pause (un cran par passage de seuil).
var _pause_stick_axes := Vector2.ZERO
var _pause_stick_direction := Vector2i.ZERO
var _boss_music_started := false
## Dernier pas de jeu dont les files audio ont été lues.
var _audio_frame := -1
var _completed_final := false
var _victory_saved := false
## Le rapport de combat n'est enregistré qu'une fois par fin de niveau.
var _battle_recorded := false
var _paused := false
## Mode Faille : le retour, la banque et l'écran de fin sont distincts de la
## campagne. Aucun `complete_level` ni choix de module n'est appelé.
var _farm_mode := false
var _daily_mode := false
var _daily_date := ""
var _farm_finished := false
var _farm_abandoning := false
var _farm_confirm_frames := 0
## Horloge de confirmation en secondes : la minuterie ne dépend plus du nombre
## de frames rendues, et elle est gelée par la pause.
var _farm_confirm_elapsed := 0.0
var _farm_result: Dictionary = {}
## Taille logique du stage : 820 x 480 au cadrage commun, plus large sur
## mobile 20:9 (largeur logique étendue, échelle uniforme).
## Marge de décor de chaque côté du cadre de jeu 820 x 480 centré.
var _world_gutter := 0.0
var _frame: ColorRect = null
var _pause_panel: PanelContainer = null
var _pause_layer: Control = null
var _pause_title: Label = null
var _pause_resume: Button = null
var _pause_quit: Button = null
var _pause_touch_section: Label = null
## Boutons tactiles de la pause, indexés par réglage (`mode`, `handed`,
## `anchor`, `scale`, `opacity`, `sensitivity`, `effects`).
var _pause_touch_buttons: Dictionary = {}
const PAUSE_TOUCH_SETTINGS := ["mode", "handed", "anchor", "scale", "opacity",
	"sensitivity", "effects", "fps", "haptics"]
## Overlay de performance : visible uniquement en build de développement via F3.
var _perf_layer: JoystickLayer = null
var _perf_visible := false
var _perf_delta_ms := 0.0
## Route mémorisée avec la récompense en attente (galaxy-siege sauvegarde
## `returnRoute`) : elle est relue au rechargement mais la fin de partie
## revient toujours au hangar.
var _return_route := "hangar"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	set_process(true)


func _build() -> void:
	_background = ColorRect.new()
	_background.color = Color("05070c")
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage.clip_contents = true
	add_child(_stage)

	_frame = ColorRect.new()
	_frame.color = Color("101724")
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.position = Vector2(-2, -2)
	_frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	_stage.add_child(_frame)

	_world_viewport = SubViewport.new()
	_world_viewport.size = App.STAGE_SIZE
	_world_viewport.size_2d_override = App.STAGE_SIZE
	_world_viewport.size_2d_override_stretch = true
	_world_viewport.transparent_bg = false
	_world_viewport.disable_3d = true
	_world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage.add_child(_world_viewport)
	_world_display = TextureRect.new()
	_world_display.texture = _world_viewport.get_texture()
	_world_display.position = Vector2.ZERO
	_world_display.size = Vector2(App.STAGE_SIZE)
	_world_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_world_display.stretch_mode = TextureRect.STRETCH_SCALE
	_world_display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_world_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_world_display)
	view = GameView.new()
	view.position = Vector2.ZERO
	view.size = Vector2(App.STAGE_SIZE)
	_world_viewport.add_child(view)

	ui = GameUI.new()
	ui.position = Vector2.ZERO
	ui.size = Vector2(App.STAGE_SIZE)
	_stage.add_child(ui)
	# Les rectangles éditables du HUD vivent dans les nœuds du layout :
	# le jeu les lit puis cache le layout, donc un seul overlay dessine.
	ui.sync_game_hud_layout(self.get_node_or_null("GameHudLayout"))
	# Le panneau de victoire de `scenes/game_win_panel.tscn` : ses marqueurs
	# remplacent la géométrie du JSON. Absent (tests, captures en code), le HUD
	# garde les valeurs du JSON.
	if ui.has_method("set_win_panel_layout"):
		ui.set_win_panel_layout(self.get_node_or_null("WinPanel"))
	
	# Effects system (Coin.spawn, LosedDetail, Scream)
	effects_node = Effects.new()
	_stage.add_child(effects_node)
	# Effets sous le HUD : ils restent au-dessus du décor mais ne doivent
	# jamais recouvrir les jauges, boutons ni panneaux de fin.
	if ui != null:
		_stage.move_child(effects_node, ui.get_index())
	_build_pause_layer()
	_joystick_layer = JoystickLayer.new()
	_joystick_layer.name = "JoystickLayer"
	_joystick_layer.painter = Callable(self, "_draw_joystick_overlay")
	_joystick_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joystick_layer)
	_joystick_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_perf_layer = JoystickLayer.new()
	_perf_layer.name = "PerfLayer"
	_perf_layer.painter = Callable(self, "_draw_perf_overlay")
	_perf_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perf_layer.visible = false
	add_child(_perf_layer)
	_perf_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.is_debug_build() and ("--perf-hud" in OS.get_cmdline_args()
			or "--perf-hud" in OS.get_cmdline_user_args()):
		_set_perf_visible(true)


func _build_pause_layer() -> void:
	# Panneau de pause : il gèle la simulation, propose de reprendre ou de
	# quitter vers le hangar et porte les neuf réglages persistants (tactile,
	# qualité graphique, limite FPS, vibrations).
	# Il s'ouvre par le bouton pause du HUD ou à la mise en arrière-plan. La
	# flèche rouge et Échap reviennent directement au hangar.
	_pause_layer = Control.new()
	_pause_layer.name = "PauseLayer"
	_pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_layer.visible = false
	_stage.add_child(_pause_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_layer.add_child(dim)

	_pause_panel = PanelContainer.new()
	_pause_panel.theme = UX_THEME.build()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("08172bf9")
	panel_style.border_color = Color("4588ab")
	panel_style.set_border_width_all(1)
	panel_style.border_width_top = 3
	panel_style.shadow_color = Color("00050e99")
	panel_style.shadow_size = 12
	_pause_panel.add_theme_stylebox_override("panel", panel_style)
	_pause_panel.position = Vector2(110, 40)
	_pause_panel.size = Vector2(600, 400)
	_pause_layer.add_child(_pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_panel.add_child(box)
	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 22)
	box.add_child(_pause_title)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	_pause_resume = Button.new()
	UX_THEME.apply_primary(_pause_resume)
	_pause_resume.add_theme_font_size_override("font_size", 12)
	_pause_resume.focus_mode = Control.FOCUS_ALL
	_pause_resume.custom_minimum_size = Vector2(220, 34)
	_pause_resume.pressed.connect(_set_paused.bind(false))
	actions.add_child(_pause_resume)
	_pause_quit = Button.new()
	_pause_quit.theme = UX_THEME.build()
	_pause_quit.add_theme_font_size_override("font_size", 12)
	_pause_quit.focus_mode = Control.FOCUS_ALL
	_pause_quit.custom_minimum_size = Vector2(220, 34)
	_pause_quit.pressed.connect(_return_to_hangar)
	actions.add_child(_pause_quit)
	_pause_touch_section = Label.new()
	_pause_touch_section.add_theme_color_override("font_color", Color("6fe4ff"))
	_pause_touch_section.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_touch_section.add_theme_font_size_override("font_size", 12)
	box.add_child(_pause_touch_section)
	var grid_center := CenterContainer.new()
	box.add_child(grid_center)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	grid_center.add_child(grid)
	var pause_theme := UX_THEME.build()
	_pause_touch_buttons.clear()
	for setting in PAUSE_TOUCH_SETTINGS:
		var button := Button.new()
		button.theme = pause_theme
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = Vector2(250, 30)
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(_activate_pause_setting.bind(str(setting)))
		grid.add_child(button)
		_pause_touch_buttons[str(setting)] = button
	_refresh_pause_text()
	Localizer.language_changed.connect(_refresh_pause_text)


func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func _reward_error_reason(granted: Dictionary) -> String:
	match str(granted.get("code", "")):
		"invalid":
			return _t("UI_WIN_ERR_INVALID_AWARD")
		"missing_catalog":
			return _t("UI_WIN_ERR_MISSING_CATALOG")
	return _t("UI_WIN_ERR_INVALID_AWARD")


func _current_touch_settings() -> Dictionary:
	if _profile != null:
		return _profile.touch_settings()
	if controller != null:
		return {"touchMode": controller.touch_mode,
			"leftHanded": controller.touch_left_handed,
			"anchorSlot": controller.touch_anchor_slot,
			"scale": controller.touch_scale,
			"opacity": controller.touch_opacity,
			"sensitivity": controller.touch_sensitivity,
			"reducedEffects": controller.reduced_effects,
			"effectsQuality": controller.effects_quality,
			"fpsCap": controller.fps_cap,
			"haptics": _haptics_enabled()}
	return {"touchMode": "float", "leftHanded": false, "anchorSlot": 0,
		"scale": 1.0, "opacity": 1.0, "sensitivity": 1.0, "reducedEffects": false,
		"effectsQuality": "high", "fpsCap": 60, "haptics": true}


func _refresh_pause_text() -> void:
	if _pause_title != null:
		var title := _t("UI_PAUSE_TITLE")
		_pause_title.text = title if not title.is_empty() else "PAUSE"
	if _pause_resume != null:
		var resume := _t("UI_PAUSE_RESUME")
		_pause_resume.text = resume if not resume.is_empty() else "CONTINUE"
	if _pause_quit != null:
		if _farm_mode:
			var quit_farm := _t("UI_PAUSE_QUIT_FARM")
			_pause_quit.text = quit_farm if not quit_farm.is_empty() else "QUIT (50% LOOT)"
		else:
			var back := _t("UI_BACK")
			_pause_quit.text = back if not back.is_empty() else "BACK"
	if _pause_touch_section != null:
		_pause_touch_section.text = _t("UI_PAUSE_SECTION_TOUCH")
	if _pause_touch_buttons.is_empty():
		return
	var settings := _current_touch_settings()
	var mode := str(settings.get("touchMode", "float"))
	var handed := bool(settings.get("leftHanded", false))
	var anchor := int(settings.get("anchorSlot", 0))
	var mode_key := "UI_PAUSE_STICK_FLOAT"
	if mode == "fixed":
		mode_key = "UI_PAUSE_STICK_FIXED"
	elif mode == "dynamic":
		mode_key = "UI_PAUSE_STICK_DYNAMIC"
	_set_pause_button_text("mode", _t(mode_key))
	_set_pause_button_text("handed", _t("UI_PAUSE_HAND_LEFT" if handed
		else "UI_PAUSE_HAND_RIGHT"))
	_set_pause_button_text("anchor", _t("UI_PAUSE_ANCHOR_MIDDLE" if anchor == 1
		else "UI_PAUSE_ANCHOR_BOTTOM"))
	_set_pause_button_text("scale", _t("UI_PAUSE_SIZE") % int(round(
		float(settings.get("scale", 1.0)) * 100.0)))
	_set_pause_button_text("opacity", _t("UI_PAUSE_OPACITY") % int(round(
		float(settings.get("opacity", 1.0)) * 100.0)))
	_set_pause_button_text("sensitivity", _t("UI_PAUSE_SENS") % int(round(
		float(settings.get("sensitivity", 1.0)) * 100.0)))
	var quality := str(settings.get("effectsQuality", "high"))
	var quality_key := "UI_PAUSE_FX_FULL"
	if quality == "low":
		quality_key = "UI_PAUSE_FX_REDUCED"
	elif quality == "medium":
		quality_key = "UI_PAUSE_FX_MEDIUM"
	_set_pause_button_text("effects", _t(quality_key))
	_set_pause_button_text("fps", _t("UI_PAUSE_FPS_30"
		if int(settings.get("fpsCap", 60)) == 30 else "UI_PAUSE_FPS_60"))
	_set_pause_button_text("haptics", _t("UI_PAUSE_HAPTICS_ON"
		if bool(settings.get("haptics", true)) else "UI_PAUSE_HAPTICS_OFF"))


func _set_pause_button_text(setting: String, text: String) -> void:
	var button := _pause_touch_buttons.get(setting) as Button
	if button != null:
		button.text = text


func _activate_pause_setting(setting: String) -> void:
	## Applique un réglage tactile immédiatement : le contrôleur et le profil
	## sont mis à jour ensemble, puis la sauvegarde est écrite pour que le
	## choix survive à la fermeture de l'application.
	var settings := ShipState.cycled_touch_settings(_current_touch_settings(), setting)
	if _profile != null:
		_profile.apply_touch_settings(settings)
		_save_profile()
	if controller != null:
		controller.apply_touch_settings(settings)
	if not _render_mode:
		_apply_fps_cap(int(settings.get("fpsCap", 60)))
	_refresh_pause_text()
	_refresh_joystick_layer()
	if not _render_mode:
		Audio.play_sfx(2)
	if setting == "haptics":
		# Confirmation courte au moment où l'option vient d'être activée.
		HAPTICS.pulse(bool(settings.get("haptics", true)), "light")


func _apply_fps_cap(value: int) -> void:
	## Limite réelle du moteur : 30 FPS pour les appareils modestes, 60 sinon.
	Engine.max_fps = 30 if value == 30 else 60


func _haptics_enabled() -> bool:
	if _profile != null:
		return _profile.touch_haptics_enabled
	if controller != null and "haptics_enabled" in controller:
		return bool(controller.haptics_enabled)
	return true


func haptic_feedback(kind: String) -> bool:
	## Point d'entrée unique des déclencheurs de vibration du jeu : respecte
	## l'option du profil et le délai minimal par type.
	return HAPTICS.pulse(_haptics_enabled(), kind)


func _layout_stage() -> void:
	if _stage == null:
		return
	## Cadrage à largeur logique étendue (comme le hangar) : sur mobile 20:9,
	## le stage s'élargit à échelle uniforme au lieu d'étirer l'image de 30 %.
	var logical := STAGE_LAYOUT.fit_extended(_stage, Rect2(Vector2.ZERO, size))
	_stage_logical_size = logical
	_world_gutter = maxf(0.0, (logical.x - App.STAGE_SIZE.x) * 0.5)
	if _frame != null:
		_frame.position = Vector2(-2, -2)
		_frame.size = logical + Vector2(4, 4)
	if view != null:
		## Le cadre de jeu 820 x 480 reste centré ; le décor déborde dans les
		## marges de `_world_gutter` de chaque côté.
		view.backdrop_margin = _world_gutter
		view.position = Vector2(_world_gutter, 0.0)
		view.queue_redraw()
	if ui != null:
		## Le monde reste plein stage ; le HUD (jauges, boutons, panneaux) est
		## replié dans la zone sûre Android.
		_layout_hud_in_safe_area(logical, _safe_stage_local(_stage, logical))
	_update_world_resolution()
	_sync_effects_position()
	_refresh_joystick_layer()


func _layout_hud_in_safe_area(stage_logical: Vector2, safe_local: Rect2) -> void:
	## Replie le HUD dans le stage sûr (cadrage étendu : largeur logique
	## étendue sur mobile 20:9) et recentre la pause dans la même zone.
	if ui == null:
		return
	var ui_logical := _layout_overlay_in_safe_area(ui, _stage, stage_logical,
		safe_local, true)
	ui.set_stage_size(ui_logical)
	if _pause_panel != null:
		var safe_stage := SAFE_AREA.stage_rect(safe_local, _stage.position,
			_stage.scale, stage_logical)
		_pause_panel.position = safe_stage.get_center() - _pause_panel.size * 0.5


func _update_world_resolution() -> void:
	## Résolution logique du stage conservée : seule la résolution du render
	## target change. On suit l'échelle RÉELLE de chaque axe du stage pour que
	## le render target tombe pile sur les pixels affichés (1920 x 1080 à
	## 1080p, étirement horizontal compris), donc aucun agrandissement flou.
	## Le plafond n'est qu'une borne de sécurité pour les écrans démesurés.
	if _world_viewport == null:
		return
	var logical := Vector2(_stage_logical_size.x, App.STAGE_SIZE.y)
	var scale_x := clampf(_stage.scale.x, 0.1, _world_scale_cap())
	var scale_y := clampf(_stage.scale.y, 0.1, _world_scale_cap())
	var target := Vector2i(
		roundi(logical.x * scale_x),
		roundi(logical.y * scale_y))
	## `size` est la résolution du render target ; `size_2d_override` est la
	## résolution logique du stage (820 x 480 au cadrage commun), sinon le
	## monde est réduit dans un coin.
	var override := Vector2i(roundi(logical.x), roundi(logical.y))
	if _world_viewport.size != target:
		_world_viewport.size = target
	if _world_viewport.size_2d_override != override:
		_world_viewport.size_2d_override = override
	if _world_display != null:
		_world_display.position = Vector2.ZERO
		_world_display.size = logical


func debug_render_info() -> Dictionary:
	## Lecture seule pour le banc de performance : résolution logique du stage,
	## render target réel du monde et plafond courant.
	var stage_scale := Vector2.ONE
	if _stage != null:
		stage_scale = _stage.scale
	var world_size := Vector2i.ZERO
	if _world_viewport != null:
		world_size = _world_viewport.size
	return {
		"stageScale": [snappedf(stage_scale.x, 0.001), snappedf(stage_scale.y, 0.001)],
		"stageLogical": [_stage_logical_size.x, _stage_logical_size.y],
		"worldGutter": _world_gutter,
		"worldSize": [world_size.x, world_size.y],
		"worldScaleCap": _world_scale_cap(),
	}


func _world_scale_cap() -> float:
	return WORLD_RENDER_SCALE_CAP


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_farm_mode = bool(params.get("farm", false))
	_daily_mode = _farm_mode and bool(params.get("daily", false))
	_daily_date = str(params.get("dailyDate", "")) if _daily_mode else ""
	if _daily_mode and _daily_date.is_empty():
		_daily_date = DAILY_CHALLENGE.today_key()
	if _daily_mode and not DAILY_CHALLENGE.is_valid_date_key(_daily_date):
		push_warning("[Daily] date locale invalide : %s" % _daily_date)
		return
	# Recalculer la résolution du monde après avoir appris le mode et les
	# paramètres d'affichage.
	_update_world_resolution()
	# Quelle que soit l'origine du lancement (carte ou hangar), la fin de partie
	# ramène au hangar ; seule la dernière planète ouvre la winroom.
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	_return_route = "farm" if _farm_mode else str(params.get("returnRoute", "hangar"))
	var level_x := int(params.get("level", 0))
	var level_y := int(params.get("levelY", 0))
	var catalog := ModuleCatalog.new()
	var state: ShipState
	if params.has("state") and params["state"] is ShipState:
		state = params["state"]
	elif bool(params.get("demo", false)):
		state = ShipState.create_demo(catalog)
	else:
		state = ShipState.new(catalog)
		if not state.load_from_file(_save_path):
			state = ShipState.create_default(catalog)
		if state.modules.is_empty():
			state = ShipState.create_default(catalog)
	if _farm_mode:
		if not state.pending_reward.is_empty():
			push_error("[Farm] récompense de campagne en attente : Faille refusée")
			return
		if _daily_mode and state.daily_attempted_for(_daily_date):
			push_warning("[Daily] tentative déjà enregistrée pour %s" % _daily_date)
			return
		controller = GameController.new()
		var farm_seed := DAILY_CHALLENGE.seed_for_date(_daily_date) if _daily_mode \
			else int(params.get("farmSeed", 1337 + state.farm_runs * 7919))
		if not controller.setup_farm(state, farm_seed):
			push_error("[Farm] chargement impossible : %s" % controller.level.error)
			return
	elif params.has("controller") and params["controller"] is GameController:
		controller = params["controller"]
	else:
		if not state.pending_reward.is_empty():
			level_x = int(state.pending_reward["levelX"])
			level_y = int(state.pending_reward["levelY"])
		elif not params.has("level"):
			level_x = state.current_level.x
			level_y = state.current_level.y
		controller = GameController.new()
		var defer_appearances := not _render_mode and not App.test_mode
		if not controller.setup(state, level_x, level_y,
				state.pending_reward.is_empty(), defer_appearances):
			push_error("[Game] chargement impossible : %s" % controller.level.error)
			return
	_profile = controller.ship.source_state
	if _profile != null and not _render_mode:
		_apply_fps_cap(_profile.fps_cap)
	if _farm_mode:
		_refresh_pause_text()
	if _profile != null and not _farm_mode:
		# GameplayScene.currentLevelX/Y : le niveau lancé devient le point
		# courant, y compris lorsqu'on rejoue une étoile accessible.
		_profile.current_level = Vector2i(level_x, level_y)
		if not _render_mode and App.capture_ui.is_empty() and _profile.pending_reward.is_empty():
			# Hangar.launch incrémente triesCounter avant de sauvegarder.
			_profile.mark_try()
			_save_profile()
	# GameplayScene.onShow : la scène de niveau choisit sa musique selon
	# `getCurrentLevelNum() % 3` (9/8, 61/60 ou 58/8).
	Audio.enter_level(controller.state.level_number)
	view.set_controller(controller)
	ui.set_controller(controller)
	ui.set_render_mode(_render_mode)
	# Connect Effects node to controller. Le contrôleur crée un Effects de
	# secours pour les tests sans écran ; ici il est remplacé par le nœud de
	# l'écran, et l'ancien doit être libéré pour ne pas rester au exit.
	var previous_effects := controller.effects
	controller.effects = effects_node
	controller.enemies.effects = effects_node
	if previous_effects != null and previous_effects != effects_node \
			and not previous_effects.is_inside_tree():
		previous_effects.free()
	_sync_effects_position()
	controller.phase_changed.connect(_on_phase_changed)
	if _profile != null and not _farm_mode and not _profile.pending_reward.is_empty():
		_restore_pending_reward()
	if not _render_mode and is_inside_tree():
		_grab_initial_focus.call_deferred()
	_accumulator = 0.0
	queue_redraw()


func _exit_tree() -> void:
	if not _render_mode:
		Audio.stop_music()
	if controller != null:
		# GameController.cleanup() déconnecte `state.phase_changed` mais pas
		# `controller.phase_changed` : couper la connexion inverse ici sinon
		# le contrôleur garde une référence vers un écran en voie de destruction.
		var phase_cb := Callable(self, "_on_phase_changed")
		if controller.phase_changed.is_connected(phase_cb):
			controller.phase_changed.disconnect(phase_cb)
		controller.cleanup()
		controller = null
	if effects_node != null:
		effects_node.clear()
		effects_node = null


func _sync_effects_position() -> void:
	## Effects dessine des positions monde dans l'espace du stage : on
	## compense la caméra et la marge du cadrage étendu (20:9) pour que
	## pièces, cris et éclats restent sur l'entité qui les a créés.
	if effects_node == null or controller == null:
		return
	effects_node.position = Vector2(_world_gutter - controller.camera.x,
		-controller.camera.y)


func _process(delta: float) -> void:
	_poll_safe_area(delta)
	if controller == null or _render_mode:
		return
	_sync_effects_position()
	if _perf_visible and _perf_layer != null:
		_perf_delta_ms = delta * 1000.0 if _perf_delta_ms <= 0.0 \
			else lerpf(_perf_delta_ms, delta * 1000.0, 0.2)
		_perf_layer.queue_redraw()
	_handle_keyboard_state()
	if _paused:
		return
	_tick_farm_confirm(delta)
	_keyboard_input["up"] = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z)
	_keyboard_input["down"] = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	_keyboard_input["left"] = Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q)
	_keyboard_input["right"] = Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	_apply_gamepad_movement()
	controller.set_input(_keyboard_input)
	if not _hud_focus_key.is_empty():
		_refresh_hud_focus()
		_refresh_joystick_layer()
	_accumulator += delta
	var steps := 0
	while _accumulator >= FIXED_STEP and steps < MAX_CATCHUP:
		controller.step()
		_consume_audio()
		_accumulator -= FIXED_STEP
		steps += 1
	if steps == MAX_CATCHUP:
		_accumulator = 0.0


func _apply_gamepad_movement() -> void:
	## Manette en partie : stick gauche ou croix pour piloter. Le tir reste
	## automatique (pas de bouton de tir séparé dans le jeu d'origine).
	if controller == null or not controller.state.is_playing():
		return
	var axis_x := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var axis_y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if axis_x < -PAD_MOVE_DEADZONE or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		_keyboard_input["left"] = true
	if axis_x > PAD_MOVE_DEADZONE or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		_keyboard_input["right"] = true
	if axis_y < -PAD_MOVE_DEADZONE or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		_keyboard_input["up"] = true
	if axis_y > PAD_MOVE_DEADZONE or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		_keyboard_input["down"] = true


func _handle_keyboard_state() -> void:
	var escape_now := Input.is_key_pressed(KEY_ESCAPE)
	if escape_now and not _escape_down:
		_escape_down = true
		_handle_escape()
		return
	if not escape_now:
		_escape_down = false


func _handle_escape() -> void:
	if _leaving:
		return
	if _paused:
		_set_paused(false)
	elif _farm_mode and controller != null and controller.farm_can_extract():
		## En Faille, Échap/retour suit le même garde-fou que la flèche :
		## premier appui = confirmation, second appui = extraction.
		_toggle_farm_extract()
	else:
		Audio.play_sfx(2)
		_return_to_hangar()


func _tick_farm_confirm(delta: float) -> void:
	## Fait avancer la confirmation d'extraction au temps simulé (60 pas/s) :
	## à 30 ou 120 images par seconde, la fenêtre reste de 2,5 secondes.
	if _farm_confirm_frames <= 0:
		_farm_confirm_elapsed = 0.0
		return
	_farm_confirm_elapsed += maxf(0.0, delta)
	var elapsed_steps := int(floor(_farm_confirm_elapsed / FIXED_STEP))
	if elapsed_steps <= 0:
		return
	_farm_confirm_elapsed -= float(elapsed_steps) * FIXED_STEP
	_farm_confirm_frames = maxi(0, _farm_confirm_frames - elapsed_steps)
	if _farm_confirm_frames <= 0:
		_farm_confirm_elapsed = 0.0
		if ui != null:
			ui.set_farm_confirm(false)


func _toggle_farm_extract() -> void:
	if _farm_confirm_frames <= 0:
		_farm_confirm_frames = 150
		_farm_confirm_elapsed = 0.0
		if ui != null:
			ui.set_farm_confirm(true)
		Audio.play_sfx(2)
		return
	_farm_confirm_frames = 0
	_farm_confirm_elapsed = 0.0
	if ui != null:
		ui.set_farm_confirm(false)
	Audio.play_sfx(2)
	controller.farm_extract()


func _grab_initial_focus() -> void:
	if _render_mode or _paused or not is_inside_tree():
		return
	grab_focus()


func _notification(what: int) -> void:
	## Une perte de focus peut interrompre le flux de relâchement du bouton :
	## couper le pilotage évite que le vaisseau continue dans la dernière
	## direction après un changement de fenêtre.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_pointer()


func _refresh_joystick_layer() -> void:
	if _joystick_layer != null:
		_joystick_layer.queue_redraw()
	if _perf_visible and _perf_layer != null:
		_perf_layer.queue_redraw()


func _set_perf_visible(value: bool) -> void:
	var shown: bool = perf_monitor_script().should_show(OS.is_debug_build(), value)
	_perf_visible = shown
	if _perf_layer != null:
		_perf_layer.visible = shown
		_perf_layer.queue_redraw()


func toggle_perf_overlay() -> bool:
	## Retourne vrai si la touche a été traitée (build de développement).
	if not OS.is_debug_build():
		return false
	_set_perf_visible(not _perf_visible)
	return true


func perf_overlay_lines() -> PackedStringArray:
	var monitor := perf_monitor_script()
	if not monitor.should_show(OS.is_debug_build(), _perf_visible):
		return PackedStringArray()
	var metrics: Dictionary = monitor.collect(controller if controller != null else null,
		Engine.get_frames_per_second(), -1.0, _perf_delta_ms)
	return monitor.lines(metrics)


func _draw_perf_overlay(canvas: Control) -> void:
	var lines := perf_overlay_lines()
	if lines.is_empty() or canvas == null:
		return
	var font := ThemeDB.fallback_font
	var font_size := 13
	var box := Rect2(12.0, 10.0, 356.0, 18.0 + float(lines.size()) * 17.0)
	canvas.draw_rect(box, Color(0.02, 0.04, 0.07, 0.82))
	canvas.draw_rect(box, Color(0.32, 0.9, 1.0, 0.7), false, 1.0)
	for index in range(lines.size()):
		canvas.draw_string(font, Vector2(22.0, 28.0 + float(index) * 17.0), lines[index],
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.76, 0.95, 1.0, 0.96))


func _cancel_pointer() -> void:
	## Une perte de focus, une mise en pause ou un relâchement hors fenêtre
	## doivent toujours couper le pilotage, quel que soit le périphérique.
	_touch_index = -1
	_nav_stick_axes = Vector2.ZERO
	_nav_stick_direction = Vector2i.ZERO
	_pause_stick_axes = Vector2.ZERO
	_pause_stick_direction = Vector2i.ZERO
	if ui != null:
		# L'état visuel d'appui ne doit jamais rester collé après une pause.
		ui.back_pressed = false
	if controller != null:
		controller.cancel_pointer()
	_refresh_joystick_layer()


func _input(event: InputEvent) -> void:
	## F3 bascule le monitoring de performance en build de développement.
	if not _leaving and event is InputEventKey:
		var perf_key := event as InputEventKey
		if perf_key.pressed and not perf_key.echo and perf_key.keycode == KEY_F3:
			if toggle_perf_overlay():
				get_viewport().set_input_as_handled()
			return
	## Tactile de la pause : `emulate_mouse_from_touch` est désactivé, donc les
	## Button natifs ne reçoivent pas les touchers. On teste leurs rectangles
	## réels dans l'événement brut avant l'interface.
	if _leaving or not _paused:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		if handle_pause_touch((event as InputEventScreenTouch).position):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	## B reste actif même quand un bouton de la pause a le focus : le bouton
	## consomme Entrée/A, pas B.
	if _leaving or controller == null:
		return
	if _paused:
		if event is InputEventJoypadButton:
			var pad := event as InputEventJoypadButton
			if pad.pressed and _handle_pause_joy_button(pad.button_index):
				get_viewport().set_input_as_handled()
		elif event is InputEventJoypadMotion:
			if _handle_pause_joy_motion(event as InputEventJoypadMotion):
				get_viewport().set_input_as_handled()
		elif event is InputEventKey:
			var pause_key := event as InputEventKey
			if pause_key.pressed and not pause_key.echo and _handle_pause_key(pause_key):
				get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if not button.pressed:
			return
		match button.button_index:
			JOY_BUTTON_B:
				_handle_escape()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_A:
				if not _hud_focus_key.is_empty():
					_activate_hud_focus()
					get_viewport().set_input_as_handled()
			JOY_BUTTON_RIGHT_SHOULDER:
				if _cycle_hud_focus(1):
					get_viewport().set_input_as_handled()
			JOY_BUTTON_LEFT_SHOULDER:
				if _cycle_hud_focus(-1):
					get_viewport().set_input_as_handled()


func handle_pause_touch(viewport_position: Vector2) -> bool:
	## Toucher sur Reprendre / Quitter / réglages : rectangles réels des
	## boutons natifs, testés dans l'événement brut (pas de souris émulée).
	if _pause_resume != null and _pause_resume.is_visible_in_tree() \
			and _pause_resume.get_global_rect().has_point(viewport_position):
		_set_paused(false)
		return true
	if _pause_quit != null and _pause_quit.is_visible_in_tree() \
			and _pause_quit.get_global_rect().has_point(viewport_position):
		Audio.play_sfx(2)
		_return_to_hangar()
		return true
	for setting in PAUSE_TOUCH_SETTINGS:
		var button := _pause_touch_buttons.get(setting) as Button
		if button != null and button.is_visible_in_tree() \
				and button.get_global_rect().has_point(viewport_position):
			_activate_pause_setting(str(setting))
			return true
	return false


func _pause_focused_button() -> Button:
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == _pause_quit:
		return _pause_quit
	return _pause_resume


func _toggle_pause_focus() -> void:
	var target := _pause_quit if _pause_focused_button() == _pause_resume else _pause_resume
	if target != null and target.is_inside_tree():
		target.grab_focus()


func _confirm_pause_focus() -> void:
	var target := _pause_focused_button()
	if target == _pause_quit:
		Audio.play_sfx(2)
		_return_to_hangar()
	else:
		_set_paused(false)


func _handle_pause_joy_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_B:
			_set_paused(false)
			return true
		JOY_BUTTON_A:
			_confirm_pause_focus()
			return true
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
			_toggle_pause_focus()
			return true
		_:
			return false


func _handle_pause_joy_motion(motion: InputEventJoypadMotion) -> bool:
	if motion.axis == JOY_AXIS_LEFT_X:
		_pause_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_pause_stick_axes.y = motion.axis_value
	else:
		return false
	var strength := _pause_stick_axes.length()
	if strength < NAV_STICK_RELEASE:
		_pause_stick_direction = Vector2i.ZERO
		return true
	if strength < NAV_STICK_DEADZONE:
		return true
	var direction := Vector2i.ZERO
	if absf(_pause_stick_axes.x) >= absf(_pause_stick_axes.y):
		direction = Vector2i(1 if _pause_stick_axes.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if _pause_stick_axes.y > 0.0 else -1)
	if direction == _pause_stick_direction:
		return true
	_pause_stick_direction = direction
	_toggle_pause_focus()
	return true


func _handle_pause_key(key: InputEventKey) -> bool:
	match key.keycode:
		KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT:
			_toggle_pause_focus()
			return true
		_:
			return false


func _gui_input(event: InputEvent) -> void:
	if _paused:
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			var local_touch := event as InputEventScreenTouch
			var viewport_pos := get_global_transform_with_canvas() * local_touch.position
			if handle_pause_touch(viewport_pos):
				accept_event()
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and _handle_navigation_key(key):
			accept_event()
		return
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and _handle_navigation_button(button.button_index):
			accept_event()
		return
	if event is InputEventJoypadMotion:
		if _handle_navigation_motion(event as InputEventJoypadMotion):
			accept_event()
		return
	# Sur un appareil qui émet aussi des événements souris (tablette, souris
	# Bluetooth), le doigt posé garde la priorité jusqu'à son relâchement.
	if controller != null and controller.joystick_active and not (event is InputEventScreenTouch) \
			and not (event is InputEventScreenDrag):
		return
	if event is InputEventMouseMotion:
		_clear_hud_focus()
		var motion := event as InputEventMouseMotion
		_mouse_position = motion.position
		var stage_position := _to_stage(motion.position)
		ui.mouse_position = _to_ui(stage_position)
		_update_ui_hover(stage_position)
		# Le bouton ne fait que commencer le glissement : la direction doit
		# suivre chaque mouvement tant que le bouton reste enfoncé. Un relâchement
		# hors de la fenêtre est déduit du masque du mouvement suivant.
		if controller != null and controller.pointer_down:
			var held := (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
			controller.set_pointer(_playfield_position(stage_position), held)
		accept_event()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_clear_hud_focus()
			_begin_pointer(_to_stage(mouse.position))
		else:
			_end_pointer(_to_stage(mouse.position))
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_clear_hud_focus()
			# Un seul doigt pilote, mais un second doigt peut encore activer
			# un bouton de module ou un bouton de récompense.
			if touch.index == _touch_index:
				# Relâchement perdu (interruption système) : le même doigt
				# recommence un geste propre au lieu de rester bloqué.
				_end_pointer(_to_stage(touch.position), true)
				_touch_index = -1
			if _touch_index == -1:
				if _begin_pointer(_to_stage(touch.position), true, true):
					_touch_index = touch.index
			else:
				_begin_pointer(_to_stage(touch.position), false)
		elif touch.index == _touch_index:
			_touch_index = -1
			_end_pointer(_to_stage(touch.position), true)
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		var stage_position := _to_stage(drag.position)
		if ui != null:
			ui.mouse_position = _to_ui(stage_position)
		_update_ui_hover(stage_position)
		if drag.index == _touch_index:
			controller.move_joystick(_playfield_position(stage_position))
			_refresh_joystick_layer()
		accept_event()


func _begin_pointer(stage_position: Vector2, allow_move := true,
		touch_joystick := false) -> bool:
	if controller == null:
		return false
	if is_inside_tree():
		grab_focus()
	if ui != null:
		ui.mouse_position = _to_ui(stage_position)
	_update_ui_hover(stage_position)
	if controller.state.is_finished():
		if _farm_mode:
			if _win_ok_rect().has_point(stage_position):
				Audio.play_sfx(2)
				_return_to_hangar()
			return false
		if controller.state.phase == GameState.Phase.WON:
			var count := _reward_options.size()
			# Un clic sur une carte ne fait que la sélectionner ; aucune
			# récompense n'est engagée avant le bouton de confirmation.
			for index in range(mini(2, count)):
				if _reward_card_rect(index, count).has_point(stage_position):
					if _is_reward_selectable(index):
						_select_reward(index)
					return false
			if _win_ok_rect().has_point(stage_position):
				_confirm_reward_selection()
			return false
		if _win_ok_rect().has_point(stage_position):
			Audio.play_sfx(2)
			_return_to_hangar()
		return false
	if _pause_rect().has_point(stage_position) and controller.state.is_playing():
		Audio.play_sfx(2)
		_set_paused(true)
		return false
	if _farm_mode and controller.farm_can_extract() \
			and _back_rect().has_point(stage_position):
		_toggle_farm_extract()
		return false
	if _back_rect().has_point(stage_position):
		Audio.play_sfx(2)
		_return_to_hangar()
		return false
	# Module.addBtn : les boutons 55/56/57 sont des MButton posés au centre du
	# module. Le clic les active et ne devient pas un ordre de déplacement ;
	# le son est mis en file et joué au pas suivant.
	var playfield := _playfield_position(stage_position)
	var pressed := controller.pressed_module_button(
		playfield + controller.camera)
	if pressed != null:
		controller.activate_module_button(pressed.id)
		return false
	if not allow_move:
		return false
	if touch_joystick:
		# En mode fixe, seul le toucher dans la large zone autour de la base
		# engage le joystick : ailleurs, le toucher reste libre pour le HUD.
		if controller.touch_mode == "fixed" \
				and not controller.inside_fixed_stick_zone(playfield):
			return false
		controller.begin_joystick(playfield)
	else:
		controller.set_pointer(playfield, true)
	_refresh_joystick_layer()
	return true


func _end_pointer(stage_position: Vector2, touch_joystick := false) -> void:
	if controller == null:
		return
	if touch_joystick:
		controller.end_joystick()
	else:
		controller.set_pointer(_playfield_position(stage_position), false)
	_refresh_joystick_layer()


func _playfield_to_overlay(point: Vector2) -> Vector2:
	## Repère de jeu 820 x 480 -> pixels du calque plein écran : tient compte
	## de la gouttière du stage étendu, de sa position et de son échelle.
	if _stage == null:
		return point
	return _stage.position + (point + Vector2(_world_gutter, 0.0)) * _stage.scale


func joystick_base_overlay_position() -> Vector2:
	## Position dessinée de la base du joystick, dans le repère du calque.
	return _playfield_to_overlay(controller.stick_center()) if controller != null else Vector2.ZERO


func _draw_joystick_overlay(canvas: Control) -> void:
	if controller == null or _stage == null:
		return
	_draw_hud_focus(canvas)
	var stage_scale := _stage.scale
	var size_scale: float = controller.touch_scale
	var opacity: float = controller.touch_opacity
	var average_scale := (stage_scale.x + stage_scale.y) * 0.5
	if not controller.joystick_active:
		## Repère discret du joystick sur mobile, dessiné dans le même repère
		## que le joystick actif : la base reste alignée sur la zone tactile
		## même sur 20:9 avec gouttière et zone sûre Android.
		if OS.has_feature("mobile"):
			var base_alpha := opacity * (0.82 if controller.touch_mode == "fixed" else 0.55)
			HUD_SKIN.draw_joystick_base(canvas, joystick_base_overlay_position(),
				stage_scale * size_scale, Color(1, 1, 1, base_alpha))
		return
	var origin := _playfield_to_overlay(controller.joystick_origin)
	var knob := _playfield_to_overlay(controller.joystick_origin + controller.joystick_offset)
	var limit_px: float = controller.stick_limit() * average_scale
	# Anneau de course et flèche de direction : le joueur voit d'un coup d'œil
	# où est la base, jusqu'où le pouce peut aller et dans quel sens il pousse.
	canvas.draw_arc(origin, limit_px, 0.0, TAU, 32,
		Color(0.7, 1.0, 0.85, 0.22 * opacity), maxf(1.0, 1.5 * size_scale), true)
	HUD_SKIN.draw_joystick_base(canvas, origin, stage_scale * size_scale,
		Color(1, 1, 1, 0.94 * opacity))
	var deadzone: float = controller.stick_deadzone()
	if controller.joystick_offset.length() > deadzone:
		var direction := controller.joystick_offset.normalized()
		var arrow_start := origin + direction * limit_px * 0.28
		var arrow_tip := origin + direction * limit_px * 1.16
		var arrow_color := Color(0.55, 1.0, 0.82, 0.92 * opacity)
		canvas.draw_line(arrow_start, arrow_tip, arrow_color,
			maxf(2.0, 2.5 * average_scale), true)
		var side := Vector2(-direction.y, direction.x) * maxf(5.0, 7.0 * size_scale * average_scale)
		var arrow_base := arrow_tip - direction * maxf(6.0, 9.0 * size_scale * average_scale)
		canvas.draw_colored_polygon(PackedVector2Array([arrow_tip,
			arrow_base + side, arrow_base - side]), arrow_color)
	HUD_SKIN.draw_joystick_knob(canvas, knob, average_scale * size_scale,
		Color(1, 1, 1, opacity))


func _draw_hud_focus(canvas: Control) -> void:
	## Anneau de focus clavier/manette sur le contrôle HUD sélectionné.
	if _hud_focus_key.is_empty() or controller == null or _stage == null:
		return
	var stage_scale := _stage.scale
	var focus_color := Color(0.0, 1.0, 0.88, 0.95)
	if _hud_focus_key.begins_with("module:"):
		var module_id := _hud_focus_key.trim_prefix("module:")
		var module = controller.ship.module_by_id(module_id) if controller.ship != null else null
		if module == null or not module.can_use_button():
			return
		var stage_pos: Vector2 = module.position - controller.camera + Vector2(_world_gutter, 0.0)
		var center: Vector2 = _stage.position + stage_pos * stage_scale
		var radius := 25.0 * maxf(stage_scale.x, stage_scale.y)
		canvas.draw_arc(center, radius, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.65), 4.0, true)
		canvas.draw_arc(center, radius, 0.0, TAU, 32, focus_color, 2.0, true)
	elif _hud_focus_key == "back":
		var rect := _back_rect()
		var screen_rect := Rect2(_stage.position + rect.position * stage_scale,
			rect.size * stage_scale)
		canvas.draw_rect(screen_rect.grow(4.0), Color(0.0, 0.0, 0.0, 0.6), false, 4.0)
		canvas.draw_rect(screen_rect.grow(3.0), focus_color, false, 2.0)


func _hud_focus_keys() -> Array:
	var keys: Array = []
	if controller == null or controller.ship == null or controller.state.is_finished():
		return keys
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.can_use_button():
			keys.append("module:" + module.id)
	keys.append("back")
	return keys


func _cycle_hud_focus(step: int) -> bool:
	var keys := _hud_focus_keys()
	if keys.is_empty():
		_set_hud_focus("")
		return false
	var index_now := keys.find(_hud_focus_key)
	var next_index := 0
	if index_now < 0:
		next_index = 0 if step > 0 else keys.size() - 1
	else:
		next_index = posmod(index_now + step, keys.size())
	_set_hud_focus(str(keys[next_index]))
	return true


func _set_hud_focus(key: String) -> void:
	if key == _hud_focus_key:
		_sync_hud_focus_hover()
		return
	_hud_focus_key = key
	if not key.is_empty() and not _render_mode:
		Audio.play_sfx(3)
	_sync_hud_focus_hover()
	_refresh_joystick_layer()


func _clear_hud_focus() -> void:
	if _hud_focus_key.is_empty():
		return
	_hud_focus_key = ""
	if _ui_hover == "back" or _ui_hover == "farm_extract" or _ui_hover == "pause":
		_ui_hover = ""
	_refresh_joystick_layer()


func _sync_hud_focus_hover() -> void:
	if ui == null:
		return
	if _hud_focus_key == "back":
		_ui_hover = "farm_extract" if _farm_mode and controller != null \
			and controller.farm_can_extract() else "back"
		ui.mouse_position = ui.back_rect().get_center()
	elif _hud_focus_key.begins_with("module:"):
		if _ui_hover == "back" or _ui_hover == "farm_extract" or _ui_hover == "pause":
			_ui_hover = ""
		ui.mouse_position = Vector2(-1000.0, -1000.0)
	elif _ui_hover == "back" or _ui_hover == "farm_extract" or _ui_hover == "pause":
		_ui_hover = ""
	ui.queue_redraw()


func _refresh_hud_focus() -> void:
	if _hud_focus_key.is_empty():
		return
	# Cas courant (focus sur Retour ou un module disponible) : valider sans
	# construire la liste complète des touches à chaque image.
	if controller != null and controller.ship != null \
			and not controller.state.is_finished():
		if _hud_focus_key == "back":
			_sync_hud_focus_hover()
			return
		if _hud_focus_key.begins_with("module:"):
			var module = controller.ship.module_by_id(
				_hud_focus_key.trim_prefix("module:"))
			if module != null and module.can_use_button():
				_sync_hud_focus_hover()
				return
			# La liste contient toujours "back" quand la partie n'est pas finie.
			_hud_focus_key = ""
			_set_hud_focus("back")
			return
	var keys := _hud_focus_keys()
	if keys.has(_hud_focus_key):
		_sync_hud_focus_hover()
		return
	var fallback := "back" if _hud_focus_key.begins_with("module:") and keys.has("back") \
		else (str(keys[0]) if not keys.is_empty() else "")
	_hud_focus_key = ""
	_set_hud_focus(fallback)


func _activate_hud_focus() -> void:
	if controller == null or _hud_focus_key.is_empty():
		return
	if _hud_focus_key.begins_with("module:"):
		var module_id := _hud_focus_key.trim_prefix("module:")
		var module = controller.ship.module_by_id(module_id) if controller.ship != null else null
		if module == null or not module.can_use_button():
			_refresh_hud_focus()
			return
		controller.activate_module_button(module_id)
		_hud_focus_key = ""
		_cycle_hud_focus(1)
		_refresh_joystick_layer()
	elif _hud_focus_key == "back":
		Audio.play_sfx(2)
		_begin_pointer(_back_rect().get_center(), false)


func _to_stage(global_position: Vector2) -> Vector2:
	if _stage == null or _stage.scale.x <= 0.0 or _stage.scale.y <= 0.0:
		return global_position
	var local := global_position - _stage.position
	return Vector2(local.x / _stage.scale.x, local.y / _stage.scale.y)


func _playfield_position(stage_position: Vector2) -> Vector2:
	## Repère du cadre de jeu 820 x 480 centré dans le stage étendu : la
	## simulation et la caméra gardent leurs coordonnées d'origine.
	return stage_position - Vector2(_world_gutter, 0.0)


func _back_rect() -> Rect2:
	return _ui_rect_to_stage(ui.back_rect()) if ui != null else GameUI.BACK_RECT


func _pause_rect() -> Rect2:
	return _ui_rect_to_stage(ui.pause_rect()) if ui != null else GameUI.PAUSE_RECT


func _win_ok_rect() -> Rect2:
	return _ui_rect_to_stage(ui.win_ok_rect()) if ui != null else GameUI.WIN_OK_RECT


func _reward_card_rect(index: int, count: int) -> Rect2:
	return _ui_rect_to_stage(ui.reward_card_screen_rect(index, count)) \
		if ui != null else GameUI.reward_card_rect(index, count)


func _to_ui(stage_position: Vector2) -> Vector2:
	## Repère du HUD replié dans la zone sûre ; identique au stage sans repli.
	if ui == null or ui.scale.x <= 0.0 or ui.scale.y <= 0.0:
		return stage_position
	return (stage_position - ui.position) / ui.scale


func _ui_rect_to_stage(rect: Rect2) -> Rect2:
	## Rectangle du HUD (repère local) converti en repère logique du stage.
	if ui == null:
		return rect
	return Rect2(ui.position + rect.position * ui.scale, rect.size * ui.scale)


func _handle_navigation_key(key: InputEventKey) -> bool:
	if controller == null:
		return false
	## Alt+Entrée (plein écran) et les raccourcis modifiés restent au jeu.
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	if not controller.state.is_finished():
		## En partie, Tab parcourt les commandes HUD (modules 55/56/57 et
		## retour) ; Entrée/Espace valide la commande sélectionnée. Les flèches
		## restent le pilotage du vaisseau.
		if key.keycode == KEY_TAB:
			return _cycle_hud_focus(-1 if key.shift_pressed else 1)
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE:
			if not _hud_focus_key.is_empty():
				_activate_hud_focus()
				return true
		return false
	match key.keycode:
		KEY_LEFT:
			return _move_end_focus(Vector2i.LEFT)
		KEY_RIGHT:
			return _move_end_focus(Vector2i.RIGHT)
		KEY_UP:
			return _move_end_focus(Vector2i.UP)
		KEY_DOWN:
			return _move_end_focus(Vector2i.DOWN)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm_end_focus()
			return true
		_:
			return false


func _handle_navigation_button(button_index: int) -> bool:
	if controller == null:
		return false
	if not controller.state.is_finished():
		## En partie : A valide le focus HUD, les gâchettes gauche/droite
		## parcourent les commandes. Le stick et la croix pilotent le vaisseau.
		match button_index:
			JOY_BUTTON_A:
				if not _hud_focus_key.is_empty():
					_activate_hud_focus()
					return true
				return false
			JOY_BUTTON_RIGHT_SHOULDER:
				return _cycle_hud_focus(1)
			JOY_BUTTON_LEFT_SHOULDER:
				return _cycle_hud_focus(-1)
			_:
				return false
	match button_index:
		JOY_BUTTON_DPAD_LEFT:
			return _move_end_focus(Vector2i.LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			return _move_end_focus(Vector2i.RIGHT)
		JOY_BUTTON_DPAD_UP:
			return _move_end_focus(Vector2i.UP)
		JOY_BUTTON_DPAD_DOWN:
			return _move_end_focus(Vector2i.DOWN)
		JOY_BUTTON_A:
			_confirm_end_focus()
			return true
		_:
			return false


func _handle_navigation_motion(motion: InputEventJoypadMotion) -> bool:
	if motion.axis == JOY_AXIS_LEFT_X:
		_nav_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_nav_stick_axes.y = motion.axis_value
	else:
		return false
	if controller == null or not controller.state.is_finished():
		return false
	var direction := _consume_nav_stick_direction()
	if direction != Vector2i.ZERO:
		_move_end_focus(direction)
	return true


func _consume_nav_stick_direction() -> Vector2i:
	## Un cran par passage de seuil : maintenir le stick ne répète pas.
	var strength := _nav_stick_axes.length()
	if strength < NAV_STICK_RELEASE:
		_nav_stick_direction = Vector2i.ZERO
		return Vector2i.ZERO
	if strength < NAV_STICK_DEADZONE:
		return Vector2i.ZERO
	var direction := Vector2i.ZERO
	if absf(_nav_stick_axes.x) >= absf(_nav_stick_axes.y):
		direction = Vector2i(1 if _nav_stick_axes.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if _nav_stick_axes.y > 0.0 else -1)
	if direction == _nav_stick_direction:
		return Vector2i.ZERO
	_nav_stick_direction = direction
	return direction


func _reward_choice_count() -> int:
	if _farm_mode or controller == null or controller.state.phase != GameState.Phase.WON:
		return 0
	return mini(2, _reward_options.size())


func _selectable_reward_indices() -> Array:
	## Index des cartes réellement sélectionnables (déblocage gratuit ; les
	## cartes déjà possédées ou absentes du catalogue sont exclues).
	var result: Array = []
	if _farm_mode or controller == null or controller.state.phase != GameState.Phase.WON:
		return result
	for index in range(mini(2, _reward_options.size())):
		if _is_reward_selectable(index):
			result.append(index)
	return result


func _is_reward_selectable(index: int) -> bool:
	if index < 0 or index >= _reward_options.size() or controller == null:
		return false
	if _farm_mode or controller.state.phase != GameState.Phase.WON:
		return false
	var raw: Variant = _reward_options[index]
	if typeof(raw) != TYPE_DICTIONARY:
		return false
	var report := WIN_MODEL.report_for(controller)
	var breakdown := WIN_MODEL.rewards(controller, report)
	var info := WIN_MODEL.card(controller, raw as Dictionary, index,
		int(breakdown.get("final", 0)))
	return bool(info.get("selectable", false))


func _sync_reward_selection_default() -> void:
	var selectable := _selectable_reward_indices()
	if not selectable.has(_reward_selected):
		_reward_selected = int(selectable[0]) if not selectable.is_empty() else -1
	if ui != null:
		ui.set_reward_selection(_reward_selected)


func _select_reward(index: int) -> void:
	if not _is_reward_selectable(index):
		return
	if _reward_selected != index:
		Audio.play_sfx(3)
	_reward_selected = index
	_reward_focus = index
	_confirm_focused = false
	if ui != null:
		ui.set_reward_selection(index)
		if not ui.reward_error.is_empty():
			ui.set_reward_error("")


func _ensure_reward_focus() -> int:
	var count := _reward_choice_count()
	if count <= 0:
		_reward_focus = 0
		return 0
	var selectable := _selectable_reward_indices()
	if not selectable.is_empty():
		if not selectable.has(_reward_focus):
			_reward_focus = int(selectable[0])
	else:
		_reward_focus = clampi(_reward_focus, 0, count - 1)
	return _reward_focus


func _end_focus_key() -> String:
	if controller == null or not controller.state.is_finished():
		return ""
	if _farm_mode:
		return "end"
	if controller.state.phase == GameState.Phase.WON:
		var selectable := _selectable_reward_indices()
		if not selectable.is_empty() and not _confirm_focused:
			return "reward:%d" % _ensure_reward_focus()
		return "confirm"
	return "end"


func _sync_end_focus_visual() -> void:
	if controller == null or not controller.state.is_finished() or ui == null:
		return
	_ui_hover = _end_focus_key()
	if not _farm_mode and controller.state.phase == GameState.Phase.WON \
			and _ui_hover.begins_with("reward:"):
		ui.mouse_position = ui.reward_button_center(_ensure_reward_focus(),
			_reward_options.size())
	else:
		ui.mouse_position = ui.win_ok_rect().get_center()
	ui.queue_redraw()


func _move_end_focus(direction: Vector2i) -> bool:
	if controller == null or not controller.state.is_finished():
		return false
	if not _farm_mode and controller.state.phase == GameState.Phase.WON:
		# Parcours clavier/manette : cartes sélectionnables puis bouton de
		# confirmation (jamais une carte indisponible).
		var keys: Array = []
		for index in _selectable_reward_indices():
			keys.append("reward:%d" % int(index))
		keys.append("confirm")
		var step := 0
		if direction.x < 0 or direction.y < 0:
			step = -1
		elif direction.x > 0 or direction.y > 0:
			step = 1
		if step != 0:
			var current_key := _end_focus_key()
			var position := keys.find(current_key)
			if position < 0:
				position = 0 if step > 0 else 0
			else:
				position = posmod(position + step, keys.size())
			var next_key := str(keys[position])
			if next_key == "confirm":
				_confirm_focused = true
			else:
				_confirm_focused = false
				_reward_focus = int(next_key.trim_prefix("reward:"))
				_reward_selected = _reward_focus
				if ui != null:
					ui.set_reward_selection(_reward_focus)
			Audio.play_sfx(3)
	_sync_end_focus_visual()
	return true


func _confirm_reward_selection() -> void:
	## Seul chemin d'engagement depuis l'interface : un appui sur le bouton
	## de confirmation (ou A/Entrée sur celui-ci).
	if controller == null or _farm_mode or controller.state.phase != GameState.Phase.WON:
		return
	if _claim_in_progress or _outcome_claimed:
		return
	var selectable := _selectable_reward_indices()
	if selectable.is_empty():
		# Aucune carte sélectionnable : continuer crédite la récompense.
		_claim_reward(-1)
		return
	if not selectable.has(_reward_selected):
		_sync_reward_selection_default()
	if not selectable.has(_reward_selected):
		if ui != null:
			ui.set_reward_error(_t("UI_WIN_REWARD_REQUIRED"))
		return
	_claim_reward(_reward_selected)


func _confirm_end_focus() -> void:
	if controller == null or not controller.state.is_finished():
		return
	_sync_end_focus_visual()
	if _farm_mode:
		Audio.play_sfx(2)
		_return_to_hangar()
		return
	if controller.state.phase == GameState.Phase.WON:
		var selectable := _selectable_reward_indices()
		if selectable.is_empty() or _confirm_focused:
			_confirm_reward_selection()
			return
		# Premier appui sur une carte : la sélectionner puis déplacer le focus
		# sur le bouton de confirmation ; le second appui confirme.
		var index := _ensure_reward_focus()
		if _is_reward_selectable(index):
			_select_reward(index)
			_confirm_focused = true
			Audio.play_sfx(3)
			_sync_end_focus_visual()
		return
	Audio.play_sfx(2)
	_return_to_hangar()


func _update_ui_hover(stage_position: Vector2) -> void:
	var key := ""
	if controller == null:
		return
	if controller.state.is_finished():
		if _farm_mode:
			if _win_ok_rect().has_point(stage_position):
				key = "end"
		else:
			if controller.state.phase == GameState.Phase.WON:
				var count := _reward_options.size()
				for index in range(mini(2, count)):
					if _reward_card_rect(index, count).has_point(stage_position):
						if _is_reward_selectable(index):
							key = "reward:%d" % index
						break
				if key.is_empty() and _win_ok_rect().has_point(stage_position):
					key = "confirm"
			elif _win_ok_rect().has_point(stage_position):
				key = "end"
	elif _pause_rect().has_point(stage_position) and controller.state.is_playing():
		key = "pause"
	elif _farm_mode and controller.farm_can_extract() \
			and _back_rect().has_point(stage_position):
		key = "farm_extract"
	elif _back_rect().has_point(stage_position):
		key = "back"
	if key == _ui_hover:
		return
	_ui_hover = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _consume_audio() -> void:
	if _render_mode or controller == null:
		return
	# Un seul passage par pas de jeu : après la fin, `time_frames` reste figé
	# et les files du dernier pas ne doivent pas être rejouées à chaque frame.
	var frame := controller.state.time_frames
	if frame == _audio_frame:
		return
	_audio_frame = frame
	# AlienHeart.init : l'intro de boss ne démarre qu'à l'activation réelle
	# de la base (started == 2), pas dès la simple détection du cœur.
	if controller.enemies.boss.phase == 2 and not _boss_music_started:
		_boss_music_started = true
		Audio.play_music(AudioCatalog.boss_intro(controller.state.level_number),
			AudioCatalog.BOSS_LOOP_ID, 1.0, true)
	for cue in controller.audio_events:
		_play_cue(cue)
		if int((cue as Dictionary).get("id", 0)) == 25 and controller.ship.current_fuel <= 0.0:
			ui.show_fuel_alert()
	for cue in controller.enemies.audio_events:
		_play_cue(cue)
	for pickup in controller.environment.pickup_events:
		var kind := str((pickup as Dictionary).get("kind", ""))
		Audio.play_sfx(14 if kind == "res_C" else 17)
	for event in controller.objective_events:
		if str((event as Dictionary).get("type", "")) == "destroyed":
			haptic_feedback("strong")
	for shot in controller.weapons.shot_events:
		var entry := shot as Dictionary
		var type_id := int(entry.get("type", 0))
		var damage := int(entry.get("damage", 1))
		var ids := AudioCatalog.weapon_sound_ids(type_id)
		Audio.play_sfx_variant(ids, AudioCatalog.weapon_volume(type_id, damage))
	for hit in controller.projectiles.hits:
		var info := hit as Dictionary
		if str(info.get("kind", "")) == "rocket":
			Audio.play_sfx_variant([43, 44], minf(0.7,
				0.3 + float(info.get("damage", 1)) / 10.0))


func _play_cue(cue: Variant) -> void:
	if typeof(cue) != TYPE_DICTIONARY:
		return
	var entry := cue as Dictionary
	var id := int(entry.get("id", 0))
	var volume := float(entry.get("volume", 1.0))
	var delay := float(entry.get("delay", 0.0))
	if delay > 0.0:
		Audio.schedule_sfx(id, delay, volume)
	else:
		Audio.play_sfx(id, volume)


func advance_frames(count: int) -> void:
	if controller == null:
		return
	for _index in range(count):
		controller.step()
		_consume_audio()
	_sync_effects_position()
	view.queue_redraw()
	ui.queue_redraw()


func _start_victory_presentation() -> void:
	## GameplayScene.playWinMusic : Mus_win ne boucle pas. Le panneau repart de
	## sa première image, y compris quand un choix de récompense est restauré.
	if _render_mode:
		return
	Audio.play_music(AudioCatalog.WIN_MUSIC_ID, 0, 1.0, true)
	if ui != null:
		ui.reset_win_time()


func _on_phase_changed(phase: int) -> void:
	queue_redraw()
	if phase == GameState.Phase.WON:
		haptic_feedback("strong")
	elif phase == GameState.Phase.LOST:
		haptic_feedback("medium")
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		_reward_focus = 0
		_confirm_focused = false
		if phase == GameState.Phase.WON:
			_reward_selected = -1
	if not _render_mode:
		if phase == GameState.Phase.WON:
			_start_victory_presentation()
		elif phase == GameState.Phase.LOST:
			Audio.stop_music()
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		if _paused:
			_set_paused(false)
		_cancel_pointer()
		controller.set_input({})
		if not _render_mode:
			_grab_initial_focus.call_deferred()
	if _farm_mode:
		if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
			_finish_farm(phase == GameState.Phase.WON, _farm_abandoning)
		return
	if phase == GameState.Phase.WON and _profile != null:
		if _profile.give_achievement("KILL3BOSS"):
			Audio.play_sfx(1)
		_completed_final = controller.state.level_x >= ProgressRules.FINAL_LEVEL
		_apply_game_metadata()
		var first_clear := _profile.complete_level(controller.state.level_x,
			controller.state.level_y)
		var grabber_unlocked := ProgressRules.auto_unlock_grabber(_profile, first_clear)
		_reward_options = ProgressRules.award_choices(
			_profile, controller.state.level_number, controller.state.seed, 2)
		# Sauvegarder le butin et les choix avec la victoire avant toute sélection.
		# Le solde d'avant mission est mémorisé pour la ventilation exacte des
		# récompenses (butin crédité par `_apply_loot`, récompense plus tard).
		var crystals_before := int(_profile.crystals)
		_apply_loot()
		var loot_crystals := maxi(0, int(_profile.crystals) - crystals_before)
		_finalize_battle_report(true)
		var performance_bonus := int(controller.state.battle_report.get("bonus", 0))
		var boss_bonus := maxi(0, controller.state.boss_reward_bonus)
		var total_reward := maxi(0, controller.state.reward_crystals)
		_profile.pending_reward = {
			"levelX": controller.state.level_x,
			"levelY": controller.state.level_y,
			"crystals": total_reward,
			"baseCrystals": maxi(0, total_reward - performance_bonus - boss_bonus),
			"performanceBonus": performance_bonus,
			"bossBonus": boss_bonus,
			"bossStages": maxi(0, controller.state.boss_stage_reached),
			"crystalsBefore": crystals_before,
			"lootCrystals": loot_crystals,
			"modulesAlive": controller.ship.alive_modules().size(),
			"modulesTotal": controller.ship.modules.size(),
			"report": controller.state.battle_report.duplicate(true),
			"options": _reward_options.duplicate(true),
			"grabber": grabber_unlocked,
			"returnRoute": _return_route,
			"stored": controller.environment.resources_stored,
		}
		ui.set_reward_options(_reward_options)
		ui.set_reward_error("")
		_sync_reward_selection_default()
		_victory_saved = _save_profile()
		if not _victory_saved:
			ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
	elif phase == GameState.Phase.LOST and _profile != null:
		_finalize_battle_report(false)
		_save_profile()


func _finalize_battle_report(won: bool) -> void:
	## Construit le rapport depuis la télémétrie réelle, compare au record du
	## niveau, puis enregistre les totaux de carrière. En victoire, le bonus de
	## performance est ajouté à la récompense avant la sauvegarde en attente.
	if _battle_recorded or _profile == null or controller == null:
		return
	_battle_recorded = true
	var report := BATTLE_REPORT.build(controller.state, _profile, won)
	controller.state.battle_report = report
	_profile.record_battle(controller.state.level_x, controller.state.level_y, report)
	if won:
		controller.state.reward_crystals = maxi(0, controller.state.reward_crystals) \
			+ maxi(0, int(report.get("bonus", 0)))


func _finish_farm(extracted: bool, abandoned: bool = false) -> void:
	## Banque unique de la Faille. Une extraction garde 100 % du butin ; une
	## destruction n'en garde que la moitié. Le bonus de risque, lui, n'est
	## versé qu'à l'extraction : destruction et abandon le perdent en entier.
	## Aucun appel à `complete_level`, à `award_choices` ou à un trophée de
	## campagne n'est fait ici.
	if _farm_finished or _profile == null or controller == null:
		return
	_farm_finished = true
	_apply_game_metadata()
	var farm := controller.enemies.farm if controller.enemies != null else null
	if farm != null:
		farm.finished = true
	var items: Array = []
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive:
			continue
		for kind in module.loaded_items:
			items.append(str(kind))
		module.loaded_items.clear()
	if extracted:
		# Une extraction réussie récupère aussi les derniers cristaux tombés
		# au sol, comme la victoire d'une planète. Une destruction, elle, les
		# perd : c'est le coût du risque.
		items.append_array(controller.environment.claim_remaining_items())
	var wave_value := farm.wave if farm != null else 0
	var combo_value := farm.max_combo if farm != null else 0
	var bonus := int(farm.pending_crystals) if farm != null else 0
	var risk_bonus := int(farm.risk_bonus) if farm != null else 0
	var risk_bonus_lost := int(farm.risk_bonus_lost) if farm != null else 0
	var base_crystals := items.count("res_C") + bonus
	var salvage := FARM_RUN.EXTRACTION_SALVAGE if extracted else FARM_RUN.LOSS_SALVAGE
	base_crystals = maxi(0,
		int(floor(float(base_crystals) * float(salvage) / 100.0)))
	# Le bonus de risque passe APRÈS la décote : il vaut 100 % à l'extraction
	# et 0 % après une destruction ou un abandon.
	var secured_risk := risk_bonus if extracted else 0
	var crystals := base_crystals + secured_risk
	var kept_items := items if extracted else _halve_items(items)
	_profile.credit_crystals(crystals, "farm", {"wave": wave_value})
	_profile.apply_collected_resources(kept_items)
	_profile.farm_runs += 1
	_profile.farm_best_wave = maxi(_profile.farm_best_wave, wave_value)
	_profile.farm_best_combo = maxi(_profile.farm_best_combo, combo_value)
	_profile.farm_total_crystals += crystals
	var daily_result: Dictionary = {}
	if _daily_mode:
		daily_result = _profile.record_daily_attempt(_daily_date, wave_value,
			combo_value, extracted)
	controller.environment.crystals_collected = 0
	controller.environment.resources_stored = 0
	controller.environment.resources.clear()
	_loot_applied = true
	_metadata_applied = true
	_farm_result = {
		"extracted": extracted,
		"abandoned": abandoned,
		"wave": wave_value,
		"maxCombo": combo_value,
		"crystals": crystals,
		"salvage": salvage,
		"items": kept_items.size(),
		"pendingCrystals": bonus,
		"riskBonus": risk_bonus,
		"riskBonusLost": 0 if extracted else risk_bonus_lost,
		"riskBonusSecured": secured_risk,
	}
	if _daily_mode:
		_farm_result["daily"] = daily_result.duplicate(true)
		_farm_result["dailyDate"] = _daily_date
		_farm_result["dailyReward"] = int(daily_result.get("reward", 0))
	var saved := _save_profile()
	if not saved:
		_farm_result["saveFailed"] = true
	controller.farm_result = _farm_result.duplicate(true)
	ui.queue_redraw()


func _halve_items(items: Array) -> Array:
	## Conserve la moitié de chaque type, arrondie vers le bas. Les cristaux
	## ordinaires sont déjà comptés séparément, mais les garder ici serait
	## inoffensif : `apply_collected_resources` ignore `res_C`.
	var counts: Dictionary = {}
	for value in items:
		var kind := str(value)
		counts[kind] = int(counts.get(kind, 0)) + 1
	var result: Array = []
	for kind in counts:
		var count := int(floor(float(counts[kind]) / 2.0))
		for _index in range(count):
			result.append(str(kind))
	return result


func _restore_pending_reward() -> void:
	var pending := _profile.pending_reward
	_return_route = str(pending["returnRoute"])
	_completed_final = int(pending["levelX"]) >= ProgressRules.FINAL_LEVEL
	_reward_options = (pending["options"] as Array).duplicate(true)
	controller.state.phase = GameState.Phase.WON
	controller.state.reason = "objective_destroyed"
	controller.state.objective_destroyed = true
	controller.state.reward_crystals = int(pending["crystals"])
	var saved_report: Variant = pending.get("report", {})
	controller.state.battle_report = BATTLE_REPORT.from_saved(
		saved_report if typeof(saved_report) == TYPE_DICTIONARY else {},
		controller.state, _profile, true)
	var restored_report: Dictionary = controller.state.battle_report
	controller.state.boss_reward_bonus = maxi(0, int(pending.get("bossBonus",
		restored_report.get("bossBonus", 0))))
	controller.state.boss_reward_base = maxi(0, int(restored_report.get("bossBase", 0)))
	controller.state.boss_stage_bonus = maxi(0, int(restored_report.get("bossStageBonus", 0)))
	controller.state.boss_stage_reached = maxi(0, int(pending.get("bossStages",
		restored_report.get("bossStages", 0))))
	_battle_recorded = true
	# Le panneau doit retrouver le total de la victoire, même si l'environnement
	# vient d'être régénéré et a remis son compteur à zéro.
	controller.environment.resources_stored = maxi(0, int(pending.get("stored", 0)))
	_loot_applied = true
	_metadata_applied = true
	_victory_saved = true
	ui.set_reward_options(_reward_options)
	_reward_focus = 0
	_confirm_focused = false
	_reward_selected = -1
	_sync_reward_selection_default()
	if ui != null:
		ui.set_reward_error("")
	# La reprise d'un choix en attente passe directement en phase WON, sans
	# transition : il faut rejouer la musique de victoire et le panneau.
	_start_victory_presentation()


func _claim_reward(index: int) -> void:
	## Engage réellement la récompense (déblocage gratuit ou continuation sans
	## achat). Bloqué par `_claim_in_progress` : deux appuis rapides ne peuvent
	## pas créditer deux fois ni débloquer deux modules.
	if _claim_in_progress or _outcome_claimed or controller == null \
			or _profile == null or _profile.pending_reward.is_empty():
		return
	var valid_choice := index >= 0 and index < _reward_options.size()
	var skip_allowed := index == -1 and _selectable_reward_indices().is_empty()
	if not (valid_choice or skip_allowed):
		return
	# Une carte déjà possédée ou absente du catalogue ne peut jamais être
	# créditée, même par un appel direct ou un ancien chemin d'interface.
	if valid_choice and not _is_reward_selectable(index):
		return
	_claim_in_progress = true
	if not _victory_saved:
		_victory_saved = _save_profile()
		if not _victory_saved:
			_claim_in_progress = false
			ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
			return
	Audio.play_sfx(2)
	var before := _profile.to_dict()
	if index >= 0:
		var chosen: Dictionary = _reward_options[index]
		var granted := _profile.grant_award(int(chosen.get("type", -1)),
			int(chosen.get("level", 1)))
		if not bool(granted.get("ok", false)):
			_claim_in_progress = false
			ui.set_reward_error(_t("UI_WIN_REWARD_FAILED") % _reward_error_reason(granted))
			return
	var campaign_level := int(_profile.pending_reward.get("levelX", 0)) + 1
	_profile.credit_crystals(int(_profile.pending_reward["crystals"]), "reward",
		{"level": campaign_level})
	_profile.pending_reward.clear()
	if not _save_profile():
		if not _profile.from_dict(before):
			push_error("[Game] restauration de la récompense impossible : %s" % _profile.error)
		_claim_in_progress = false
		ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
		return
	_outcome_claimed = true
	_leave_game()


func _apply_game_metadata() -> void:
	## GameplayScene.score est cumulatif ; triesCounter repart à zéro sur une
	## victoire (GameplayScene.win, juste après le suivi analytique).
	if _metadata_applied or _render_mode or _profile == null or controller == null:
		return
	_metadata_applied = true
	# La Faille a ses propres records (vagues, série, butin) et ne doit pas
	# gonfler le score de campagne affiché dans les records locaux.
	if _farm_mode:
		return
	_profile.score += controller.state.score
	if controller.state.phase == GameState.Phase.WON and not _farm_mode:
		_profile.tries = 0


func _apply_loot() -> void:
	if _loot_applied or _profile == null or controller == null:
		return
	_loot_applied = true
	var items: Array = []
	for module in controller.ship.modules:
		if module == null or not module.alive:
			continue
		for kind in module.loaded_items:
			items.append(str(kind))
		module.loaded_items.clear()
	# Une victoire récupère aussi les matériaux restés au sol : sans cela,
	# terminer le niveau les perd définitivement. L'APK les sauvegardait pour
	# une reprise, mais ne les créditait jamais.
	if controller.state.phase == GameState.Phase.WON:
		# L'environnement compte aussi ces restes dans resources_stored.
		items.append_array(controller.environment.claim_remaining_items())
	# Les cristaux ordinaires sont comptés en partie, puis crédités avec le
	# butin à la victoire ou au retour ; les ressources tombées ne figurent
	# plus dans les modules.
	_profile.credit_crystals(items.count("res_C"), "loot")
	controller.environment.crystals_collected = 0
	_profile.apply_collected_resources(items)


func _save_profile() -> bool:
	if _profile == null:
		return false
	if _render_mode:
		return true
	if not _profile.save_to_file(_save_path):
		push_warning("[Game] sauvegarde impossible : %s" % _profile.error)
		return false
	return true


func handle_back() -> bool:
	if _render_mode or controller == null:
		return false
	if _paused:
		_set_paused(false)
		return true
	if _farm_mode and controller.farm_can_extract():
		## Retour Android : même confirmation en deux appuis que la flèche
		## et Échap, pour ne pas perdre 50 % du butin sur un appui unique.
		_toggle_farm_extract()
		return true
	_return_to_hangar()
	return true


func handle_app_pause() -> void:
	# La partie en cours reste en mémoire lors d'une simple mise en pause ;
	# le profil est sauvegardé pour ne pas perdre la progression déjà acquise
	# si Android tue le processus en arrière-plan. Le pointeur est coupé et le
	# menu de pause est affiché au retour dans l'application.
	_cancel_pointer()
	if controller != null and controller.state.phase == GameState.Phase.PLAYING:
		# `_set_paused` sauvegarde aussi ; ne pas écrire deux fois.
		_set_paused(true)
	elif not _render_mode:
		_save_profile()


func _set_paused(value: bool) -> void:
	if _paused == value or _pause_layer == null:
		return
	if value and (controller == null or controller.state.phase != GameState.Phase.PLAYING):
		return
	_paused = value
	_pause_layer.visible = value
	# Le monde et le HUD sont figés pendant la pause : inutile de les
	# redessiner à chaque image derrière le panneau. La reprise relance le
	# traitement et redessine immédiatement l'état courant.
	if view != null:
		view.set_process(not value)
		if not value:
			view.queue_redraw()
	if ui != null:
		ui.set_process(not value)
		if not value:
			ui.queue_redraw()
	if effects_node != null:
		effects_node.set_process(not value)
		if not value:
			effects_node.queue_redraw()
	if value and not _render_mode:
		# Une pause manuelle doit protéger la progression comme la pause
		# Android : un kill pendant que le menu est ouvert ne doit pas perdre
		# les cristaux, les modules ou le butin encore au sol.
		if controller != null:
			controller.environment.persist_level_resources()
		_save_profile()
	_cancel_pointer()
	if controller != null:
		controller.set_input({})
		controller.set_pointer(Vector2.ZERO, false)
	_accumulator = 0.0
	_pause_stick_axes = Vector2.ZERO
	_pause_stick_direction = Vector2i.ZERO
	if value:
		_refresh_pause_text()
		if _pause_resume != null and _pause_resume.is_inside_tree():
			_pause_resume.grab_focus()
	elif is_inside_tree():
		grab_focus()


func _return_to_hangar() -> void:
	if controller == null:
		return
	if _farm_mode:
		if not _farm_finished:
			var farm := controller.enemies.farm if controller.enemies != null else null
			if farm != null and farm.phase == "prep":
				# Avant le départ, quitter ne risque aucun butin : retour direct
				# au portail, sans panneau de fin ni run compté.
				if _paused:
					_set_paused(false)
				_leave_game()
				return
			# Quitter en cours de partie est un abandon : on termine le run et on
			# laisse le panneau de fin s'afficher. Le joueur ne retourne au
			# portail qu'après avoir vu son butin conservé.
			_farm_abandoning = true
			if controller.state.is_playing():
				controller.state.lose("farm_abandoned")
			_finish_farm(false, true)
			if _paused:
				_set_paused(false)
			return
		if _paused:
			_set_paused(false)
		_apply_game_metadata()
		_apply_loot()
		_save_profile()
		_leave_game()
		return
	if _paused:
		_set_paused(false)
	if controller.state.phase == GameState.Phase.WON and not _outcome_claimed:
		# Continuer sans acheter n'est permis que s'il n'y a aucune carte
		# sélectionnable (aucune option ou toutes déjà possédées/indisponibles).
		if _selectable_reward_indices().is_empty():
			_confirm_reward_selection()
		else:
			ui.set_reward_error(_t("UI_WIN_REWARD_REQUIRED"))
		return
	_apply_game_metadata()
	_apply_loot()
	if not _render_mode and _profile != null and controller.state.phase != GameState.Phase.WON:
		controller.environment.persist_level_resources()
	_save_profile()
	_leave_game()


func _leave_game() -> void:
	if _leaving:
		return
	_leaving = true
	if not _render_mode:
		Audio.stop_music()
	controller.set_pointer(Vector2.ZERO, false)
	controller.set_input({})
	if _render_mode:
		return
	var state: ShipState = null
	if controller != null and controller.ship != null:
		state = controller.ship.source_state
	var route := "farm" if _farm_mode else ("winroom" if _completed_final else "hangar")
	call_deferred("_deferred_return", state, route)


func _deferred_return(state: ShipState, route: String = "hangar") -> void:
	if Router != null and Router.has_method("goto"):
		if route == "farm":
			Router.goto("farm", {"state": state, "savePath": _save_path})
		elif route == "winroom":
			Router.goto("winroom", {"state": state, "savePath": _save_path})
		# La fin de partie revient toujours au hangar, jamais à la carte.
		else:
			Router.goto("hangar", {"state": state, "savePath": _save_path})
