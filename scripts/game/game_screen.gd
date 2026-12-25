class_name GameScreen
extends "res://scripts/game/game_screen_state.gd"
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


func _notification(what: int) -> void:
	## Une perte de focus peut interrompre le flux de relâchement du bouton :
	## couper le pilotage évite que le vaisseau continue dans la dernière
	## direction après un changement de fenêtre.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_pointer()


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
