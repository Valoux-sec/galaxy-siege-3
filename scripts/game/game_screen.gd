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
##     virtuel libre centré sur le point de contact ; les boutons du HUD et des
##     modules restent prioritaires ;
##   - clavier/joypad des panneaux de fin : flèches ou croix/stick gauche pour
##     choisir une carte, Entrée/Espace ou A pour valider ; B comme Échap.
## Aucun de ces chemins ne déplace directement le vaisseau : tous alimentent
## les mêmes entrées de poussée que Ship.as.

const SAVE_PATH := ShipState.PROFILE_PATH
const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
const FIXED_STEP := 1.0 / 60.0
const MAX_CATCHUP := 6
const NAV_STICK_DEADZONE := 0.55
const NAV_STICK_RELEASE := 0.30
## FarmRun est chargé par `preload`, pas par `class_name` : une classe globale
## Godot n'est enregistrée que dans `.godot/global_script_class_cache.cfg`,
## absent d'un export PCK, donc introuvable au chargement (même piège que
## `docs/UI-SCREEN-PATTERN.md`).
const FARM_RUN := preload("res://scripts/game/farm_run.gd")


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
## La Faille enchaîne des centaines d'effets (98 impacts simultanés mesurés par
## `--bench-farm`) : sur le GPU de référence, un monde natif y descend sous le
## budget p99. Elle garde donc un plafond réduit (1,6x, mesuré au banc),
## tandis que la campagne, beaucoup plus légère, profite du rendu natif.
const WORLD_RENDER_SCALE_CAP := 4.0
const FARM_WORLD_RENDER_SCALE_CAP := 1.6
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
var _end_focus_active := false
var _nav_stick_axes := Vector2.ZERO
var _nav_stick_direction := Vector2i.ZERO
var _boss_music_started := false
## Dernier pas de jeu dont les files audio ont été lues.
var _audio_frame := -1
var _completed_final := false
var _victory_saved := false
var _paused := false
## Mode Faille : le retour, la banque et l'écran de fin sont distincts de la
## campagne. Aucun `complete_level` ni choix de module n'est appelé.
var _farm_mode := false
var _farm_finished := false
var _farm_abandoning := false
var _farm_confirm_frames := 0
var _farm_result: Dictionary = {}
## Taille logique du stage : 820 x 480 au cadrage commun, plus large sur
## mobile 20:9 (largeur logique étendue, échelle uniforme).
var _stage_logical_size: Vector2 = Vector2(App.STAGE_SIZE)
## Marge de décor de chaque côté du cadre de jeu 820 x 480 centré.
var _world_gutter := 0.0
var _frame: ColorRect = null
var _pause_panel: PanelContainer = null
var _pause_layer: Control = null
var _pause_title: Label = null
var _pause_resume: Button = null
var _pause_quit: Button = null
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
	_build_pause_layer()
	_joystick_layer = JoystickLayer.new()
	_joystick_layer.name = "JoystickLayer"
	_joystick_layer.painter = Callable(self, "_draw_joystick_overlay")
	_joystick_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joystick_layer)
	_joystick_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_pause_layer() -> void:
	# Pause minimale affichée après une mise en arrière-plan de l'application :
	# elle gèle la simulation et propose de reprendre ou de quitter vers le
	# hangar. La flèche rouge et Échap reviennent directement au hangar.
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
	_pause_panel.position = Vector2(260, 140)
	_pause_panel.size = Vector2(300, 200)
	_pause_layer.add_child(_pause_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_panel.add_child(box)
	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 24)
	box.add_child(_pause_title)
	_pause_resume = Button.new()
	_pause_resume.custom_minimum_size = Vector2(220, 42)
	_pause_resume.pressed.connect(_set_paused.bind(false))
	box.add_child(_pause_resume)
	_pause_quit = Button.new()
	_pause_quit.custom_minimum_size = Vector2(220, 42)
	_pause_quit.pressed.connect(_return_to_hangar)
	box.add_child(_pause_quit)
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
		var raw_safe := _read_safe_area()
		_last_safe_area = raw_safe
		var full_height := SAFE_AREA.stage_full_height(self, _stage, logical)
		_layout_hud_in_safe_area(logical,
			SAFE_AREA.stage_safe_pixels(self, _stage, logical, raw_safe, full_height))
	_update_world_resolution()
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
	return FARM_WORLD_RENDER_SCALE_CAP if _farm_mode else WORLD_RENDER_SCALE_CAP


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_farm_mode = bool(params.get("farm", false))
	# Le plafond du monde dépend du mode (la Faille garde 1,6x) : recalculer la
	# résolution tout de suite, `_ready` ayant configuré le monde sans savoir
	# encore qu'il s'agit de la Faille.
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
		controller = GameController.new()
		var farm_seed := int(params.get("farmSeed", 1337 + state.farm_runs * 7919))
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
		if not controller.setup(state, level_x, level_y, state.pending_reward.is_empty()):
			push_error("[Game] chargement impossible : %s" % controller.level.error)
			return
	_profile = controller.ship.source_state
	if _farm_mode:
		_refresh_pause_text()
	if _profile != null and not _farm_mode:
		# GameplayScene.currentLevelX/Y : le niveau lancé devient le point
		# courant, y compris lorsqu'on rejoue une étoile accessible.
		_profile.current_level = Vector2i(level_x, level_y)
		if not _render_mode and _profile.pending_reward.is_empty():
			# Hangar.launch incrémente triesCounter avant de sauvegarder.
			_profile.mark_try()
			_save_profile()
	# GameplayScene.onShow : la scène de niveau choisit sa musique selon
	# `getCurrentLevelNum() % 3` (9/8, 61/60 ou 58/8).
	Audio.enter_level(controller.state.level_number)
	view.set_controller(controller)
	ui.set_controller(controller)
	# Connect Effects node to controller. Le contrôleur crée un Effects de
	# secours pour les tests sans écran ; ici il est remplacé par le nœud de
	# l'écran, et l'ancien doit être libéré pour ne pas rester au exit.
	var previous_effects := controller.effects
	controller.effects = effects_node
	controller.enemies.effects = effects_node
	if previous_effects != null and previous_effects != effects_node \
			and not previous_effects.is_inside_tree():
		previous_effects.free()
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


func _process(delta: float) -> void:
	_poll_safe_area(delta)
	if controller == null or _render_mode:
		return
	if _farm_confirm_frames > 0:
		_farm_confirm_frames -= 1
		if _farm_confirm_frames <= 0 and ui != null:
			ui.set_farm_confirm(false)
	_handle_keyboard_state()
	if _paused:
		return
	_keyboard_input["up"] = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z)
	_keyboard_input["down"] = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	_keyboard_input["left"] = Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q)
	_keyboard_input["right"] = Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	controller.set_input(_keyboard_input)
	_accumulator += delta
	var steps := 0
	while _accumulator >= FIXED_STEP and steps < MAX_CATCHUP:
		controller.step()
		_consume_audio()
		_accumulator -= FIXED_STEP
		steps += 1
	if steps == MAX_CATCHUP:
		_accumulator = 0.0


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
	else:
		Audio.play_sfx(2)
		_return_to_hangar()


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


func _cancel_pointer() -> void:
	## Une perte de focus, une mise en pause ou un relâchement hors fenêtre
	## doivent toujours couper le pilotage, quel que soit le périphérique.
	_touch_index = -1
	_nav_stick_axes = Vector2.ZERO
	_nav_stick_direction = Vector2i.ZERO
	if ui != null:
		# L'état visuel d'appui ne doit jamais rester collé après une pause.
		ui.back_pressed = false
	if controller != null:
		controller.cancel_pointer()
	_refresh_joystick_layer()


func _unhandled_input(event: InputEvent) -> void:
	## B reste actif même quand un bouton de la pause a le focus : le bouton
	## consomme Entrée/A, pas B.
	if _leaving or controller == null:
		return
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and button.button_index == JOY_BUTTON_B:
			_handle_escape()
			get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if _paused:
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
		var motion := event as InputEventMouseMotion
		_end_focus_active = false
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
			_begin_pointer(_to_stage(mouse.position))
		else:
			_end_pointer(_to_stage(mouse.position))
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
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
		_end_focus_active = false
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
	_end_focus_active = false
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
			if count == 1:
				# Une seule récompense : le bouton OK dessiné est la zone
				# cliquable (même rectangle).
				if _win_ok_rect().has_point(stage_position):
					_claim_reward(0)
				return false
			if count > 1:
				# Les deux cartes de récompense restent cliquables en entier.
				for index in range(mini(2, count)):
					if _reward_card_rect(index, count).has_point(stage_position):
						_claim_reward(index)
						return false
				return false
			if _win_ok_rect().has_point(stage_position):
				_claim_reward(-1)
			return false
		if _win_ok_rect().has_point(stage_position):
			Audio.play_sfx(2)
			_return_to_hangar()
		return false
	if _farm_mode and controller.farm_can_extract() \
			and _back_rect().has_point(stage_position):
		if _farm_confirm_frames <= 0:
			_farm_confirm_frames = 150
			if ui != null:
				ui.set_farm_confirm(true)
			Audio.play_sfx(2)
			return false
		_farm_confirm_frames = 0
		if ui != null:
			ui.set_farm_confirm(false)
		Audio.play_sfx(2)
		controller.farm_extract()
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


func _draw_joystick_overlay(canvas: Control) -> void:
	if controller == null or not controller.joystick_active or _stage == null:
		return
	var stage_scale := _stage.scale
	var gutter := Vector2(_world_gutter, 0.0)
	var origin := _stage.position + (controller.joystick_origin + gutter) * stage_scale
	var knob := _stage.position \
		+ (controller.joystick_origin + controller.joystick_offset + gutter) * stage_scale
	HUD_SKIN.draw_joystick_base(canvas, origin, stage_scale, Color(1, 1, 1, 0.94))
	var knob_scale := (stage_scale.x + stage_scale.y) * 0.5
	HUD_SKIN.draw_joystick_knob(canvas, knob, knob_scale)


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
	if controller == null or not controller.state.is_finished():
		return false
	## Alt+Entrée (plein écran) et les raccourcis modifiés restent au jeu.
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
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
	if controller == null or not controller.state.is_finished():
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


func _ensure_reward_focus() -> int:
	var count := _reward_choice_count()
	if count <= 0:
		_reward_focus = 0
		return 0
	_reward_focus = clampi(_reward_focus, 0, count - 1)
	return _reward_focus


func _end_focus_key() -> String:
	if controller == null or not controller.state.is_finished():
		return ""
	if _farm_mode:
		return "end"
	if controller.state.phase == GameState.Phase.WON:
		if _reward_options.size() > 1:
			return "reward:%d" % _ensure_reward_focus()
		if _reward_options.size() == 1:
			return "reward:0"
	return "end"


func _sync_end_focus_visual() -> void:
	if controller == null or not controller.state.is_finished() or ui == null:
		return
	_end_focus_active = true
	_ui_hover = _end_focus_key()
	if not _farm_mode and controller.state.phase == GameState.Phase.WON \
			and _reward_options.size() > 1:
		ui.mouse_position = ui.reward_button_center(_ensure_reward_focus(),
			_reward_options.size())
	else:
		ui.mouse_position = ui.win_ok_rect().get_center()
	ui.queue_redraw()


func _move_end_focus(direction: Vector2i) -> bool:
	if controller == null or not controller.state.is_finished():
		return false
	var count := _reward_choice_count()
	if count > 1:
		var step := 0
		if direction.x < 0 or direction.y < 0:
			step = -1
		elif direction.x > 0 or direction.y > 0:
			step = 1
		if step != 0:
			var previous := _ensure_reward_focus()
			_reward_focus = posmod(previous + step, count)
			if _reward_focus != previous:
				Audio.play_sfx(3)
	_sync_end_focus_visual()
	return true


func _confirm_end_focus() -> void:
	if controller == null or not controller.state.is_finished():
		return
	_sync_end_focus_visual()
	if _farm_mode:
		Audio.play_sfx(2)
		_return_to_hangar()
		return
	if controller.state.phase == GameState.Phase.WON:
		var count := _reward_choice_count()
		if count > 1:
			_claim_reward(_ensure_reward_focus())
		elif _reward_options.size() == 1:
			_claim_reward(0)
		else:
			_claim_reward(-1)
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
				if count == 1:
					if _win_ok_rect().has_point(stage_position):
						key = "reward:0"
				elif count > 1:
					for index in range(mini(2, count)):
						if _reward_card_rect(index, count).has_point(stage_position):
							key = "reward:%d" % index
							break
				elif _win_ok_rect().has_point(stage_position):
					key = "end"
			elif _win_ok_rect().has_point(stage_position):
				key = "end"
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
	for shot in controller.weapons.shot_events:
		var entry := shot as Dictionary
		var type_id := int(entry.get("type", 0))
		var damage := int(entry.get("damage", 1))
		var ids := AudioCatalog.weapon_sound_ids(type_id)
		Audio.play_sfx_variant(ids, AudioCatalog.weapon_volume(type_id, damage))
		if type_id != 30:
			var module := controller.ship.module_by_id(str(entry.get("module", "")))
			if module != null and module.gun != null:
				controller.projectiles.effects.append(GameEffect.create_muzzle(
					module.gun.flash_position(), float(entry.get("angle", 0.0)),
					damage, int(entry.get("muzzleFrame",
						entry.get("bulletType", 0)))))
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
	view.queue_redraw()
	ui.queue_redraw()


func _on_phase_changed(phase: int) -> void:
	queue_redraw()
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		_reward_focus = 0
		_end_focus_active = false
	if not _render_mode:
		if phase == GameState.Phase.WON:
			# GameplayScene.playWinMusic : Mus_win ne boucle pas.
			Audio.play_music(AudioCatalog.WIN_MUSIC_ID, 0, 1.0, true)
			# Reset win panel animation time for new victory
			if ui != null:
				ui.reset_win_time()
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
		_apply_loot()
		_profile.pending_reward = {
			"levelX": controller.state.level_x,
			"levelY": controller.state.level_y,
			"crystals": controller.state.reward_crystals,
			"options": _reward_options.duplicate(true),
			"grabber": grabber_unlocked,
			"returnRoute": _return_route,
			"stored": controller.environment.resources_stored,
		}
		ui.set_reward_options(_reward_options)
		_victory_saved = _save_profile()
		if not _victory_saved:
			ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))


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
	_profile.crystals += crystals
	_profile.apply_collected_resources(kept_items)
	_profile.farm_runs += 1
	_profile.farm_best_wave = maxi(_profile.farm_best_wave, wave_value)
	_profile.farm_best_combo = maxi(_profile.farm_best_combo, combo_value)
	_profile.farm_total_crystals += crystals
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
	# Le panneau doit retrouver le total de la victoire, même si l'environnement
	# vient d'être régénéré et a remis son compteur à zéro.
	controller.environment.resources_stored = maxi(0, int(pending.get("stored", 0)))
	_loot_applied = true
	_metadata_applied = true
	_victory_saved = true
	ui.set_reward_options(_reward_options)
	_reward_focus = 0
	_end_focus_active = false


func _claim_reward(index: int) -> void:
	if _outcome_claimed or controller == null or _profile == null \
			or _profile.pending_reward.is_empty():
		return
	if not ((index >= 0 and index < _reward_options.size()) \
			or (index == -1 and _reward_options.is_empty())):
		return
	if not _victory_saved:
		_victory_saved = _save_profile()
		if not _victory_saved:
			ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
			return
	Audio.play_sfx(2)
	var before := _profile.to_dict()
	if index >= 0:
		var chosen: Dictionary = _reward_options[index]
		var granted := _profile.grant_award(int(chosen.get("type", -1)),
			int(chosen.get("level", 1)))
		if not bool(granted.get("ok", false)):
			ui.set_reward_error(_t("UI_WIN_REWARD_FAILED") % _reward_error_reason(granted))
			return
	_profile.crystals += int(_profile.pending_reward["crystals"])
	_profile.pending_reward.clear()
	if not _save_profile():
		if not _profile.from_dict(before):
			push_error("[Game] restauration de la récompense impossible : %s" % _profile.error)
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
	_profile.crystals += items.count("res_C")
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
	if value:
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
		if _reward_options.is_empty():
			_claim_reward(-1)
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
