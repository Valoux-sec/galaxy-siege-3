extends "res://scripts/ui/safe_area_screen.gd"
## Socle bas niveau de `GameScreen` : constantes, état, géométrie du HUD,
## focus, récompenses et sauvegarde. Voir `game_screen.gd` pour l'API publique.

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


func _set_pause_button_text(setting: String, text: String) -> void:
	var button := _pause_touch_buttons.get(setting) as Button
	if button != null:
		button.text = text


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


func _sync_effects_position() -> void:
	## Effects dessine des positions monde dans l'espace du stage : on
	## compense la caméra et la marge du cadrage étendu (20:9) pour que
	## pièces, cris et éclats restent sur l'entité qui les a créés.
	if effects_node == null or controller == null:
		return
	effects_node.position = Vector2(_world_gutter - controller.camera.x,
		-controller.camera.y)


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


func _grab_initial_focus() -> void:
	if _render_mode or _paused or not is_inside_tree():
		return
	grab_focus()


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


func _pause_focused_button() -> Button:
	if is_inside_tree() and get_viewport().gui_get_focus_owner() == _pause_quit:
		return _pause_quit
	return _pause_resume


func _toggle_pause_focus() -> void:
	var target := _pause_quit if _pause_focused_button() == _pause_resume else _pause_resume
	if target != null and target.is_inside_tree():
		target.grab_focus()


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


func _start_victory_presentation() -> void:
	## GameplayScene.playWinMusic : Mus_win ne boucle pas. Le panneau repart de
	## sa première image, y compris quand un choix de récompense est restauré.
	if _render_mode:
		return
	Audio.play_music(AudioCatalog.WIN_MUSIC_ID, 0, 1.0, true)
	if ui != null:
		ui.reset_win_time()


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
