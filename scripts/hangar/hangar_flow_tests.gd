extends "res://scripts/hangar/hangar_core_tests.gd"

## Suite du hangar : lancement vers le jeu, écrans, atelier, popups et portée.

func _run_launch_and_screens() -> void:
	_start("bouton LAUNCH")
	var launch_events: Array = []
	_overlay.launch_requested.connect(func() -> void: launch_events.append(true))
	var selected_before := str(_overlay.get("selected_id"))
	_overlay.call("_begin_press", Vector2(757, 422))
	_overlay.call("_end_press", Vector2(757, 422))
	_check("clic LAUNCH émet launch_requested", launch_events.size() == 1,
		str(launch_events.size()))
	_check("clic LAUNCH ne sélectionne pas de module",
		str(_overlay.get("selected_id")) == selected_before)
	_overlay.call("_begin_press", Vector2(757, 422))
	_overlay.call("_end_press", Vector2(650, 380))
	_check("relâchement hors bouton sans lancement", launch_events.size() == 1,
		str(launch_events.size()))

	_start("lancement vers la route game")
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	Router.set_host(host)
	var hangar: Control = HANGAR_SCREEN.new()
	hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(hangar)
	hangar.call("setup", {"demo": true, "savePath": "user://game_launch_test.json"})
	await get_tree().process_frame
	var launch_overlay := hangar.get("overlay") as HangarOverlay
	var launched: Array = []
	launch_overlay.launch_requested.connect(func() -> void: launched.append(true))
	launch_overlay.call("_begin_press", Vector2(757, 422))
	launch_overlay.call("_end_press", Vector2(757, 422))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("signal du bouton reçu", launched.size() == 1, str(launched.size()))
	_check("route game active", Router.current_route == "game", Router.current_route)
	var game := Router.current_screen as GameScreen
	_check("écran de jeu instancié", game != null)
	if game != null:
		var game_stage := game.get("_stage") as Control
		var previous_size := game.size
		game.size = Vector2(1920, 1111)
		game.call("_layout_stage")
		_check("1920x1111 remplit la fenêtre", is_zero_approx(game_stage.position.x)
			and is_equal_approx(game_stage.size.x * game_stage.scale.x, 1920.0)
			and is_equal_approx(game_stage.size.y * game_stage.scale.y, 1111.0))
		_check("étirement horizontal limité", game_stage.scale.x > game_stage.scale.y)
		var stage_point := Vector2(410, 240)
		var screen_point := game_stage.position + stage_point * game_stage.scale
		_check("pointeur remappé sous étirement",
			(game.call("_to_stage", screen_point) as Vector2).is_equal_approx(stage_point))
		# Événement réel dans la fenêtre redimensionnée, pas seulement l'appel
		# direct : vérifie que `_gui_input` reçoit les coordonnées attendues.
		_push_mouse_button(game_stage.get_global_transform_with_canvas() * Vector2(400, 200), true)
		_check("clic réel sous étirement", game.controller.pointer_down)
		_push_mouse_button(game_stage.get_global_transform_with_canvas() * Vector2(400, 200), false)
		_check("relâchement réel sous étirement", not game.controller.pointer_down)
		_start("contrôle souris en jeu")
		# Placer le vaisseau dans une zone ouverte : le point de départ du
		# niveau est proche du sol et un glissement vers le bas y provoquerait
		# une collision, indépendamment du contrôle souris.
		game.controller.debug_place_ship(
			game.controller.level.lair_position() + Vector2(0, 450))
		var stage_transform := game_stage.get_global_transform_with_canvas()
		var ship_stage: Vector2 = game.controller.screen_ship_position()
		var drag_start_stage := ship_stage + Vector2(0, -120)
		var drag_end_stage := ship_stage + Vector2(0, 120)
		# Survol sans bouton : il ne doit ni mémoriser le point ni piloter.
		var pointer_before := game.controller.pointer
		_push_mouse_motion(stage_transform * drag_end_stage)
		_check("survol sans bouton ne pilote pas",
			not game.controller.pointer_down
			and game.controller.pointer.is_equal_approx(pointer_before))
		_push_mouse_button(stage_transform * drag_start_stage, true)
		_check("glisser : pression réelle", game.controller.pointer_down)
		_push_mouse_motion(stage_transform * drag_end_stage, true)
		var expected_pointer := game.call("_to_stage", stage_transform * drag_end_stage) as Vector2
		_check("glisser maintenu met à jour le pointeur",
			game.controller.pointer.is_equal_approx(expected_pointer),
			"%s / %s" % [game.controller.pointer, expected_pointer])
		# Attendre la boucle `_process` réelle de GameScreen (pas advance_frames)
		# pour couvrir événement GUI -> entrée -> pas fixe.
		await _wait_game_steps(game, 3)
		_check("glisser maintenu change la direction du vaisseau",
			bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("up", false))
			and game.controller.ship.velocity.y > 0.0,
			"input=%s vitesse=%s" % [game.controller.input,
				game.controller.ship.velocity])
		# Second mouvement, toujours bouton enfoncé : la direction horizontale
		# doit elle aussi suivre, sans relâchement intermédiaire.
		var side_stage := game.controller.screen_ship_position() + Vector2(120, 0)
		_push_mouse_motion(stage_transform * side_stage, true)
		var expected_side := game.call("_to_stage", stage_transform * side_stage) as Vector2
		_check("second glissement met à jour le pointeur",
			game.controller.pointer.is_equal_approx(expected_side),
			"%s / %s" % [game.controller.pointer, expected_side])
		await _wait_game_steps(game, 3)
		_check("second glissement change la direction du vaisseau",
			bool(game.controller.input.get("right", false))
			and not bool(game.controller.input.get("left", false)),
			"input=%s down=%s pointer=%s phase=%s" % [game.controller.input,
				game.controller.pointer_down, game.controller.pointer,
				game.controller.state.phase_name()])
		# Relâchement hors fenêtre : un mouvement sans bouton doit couper le
		# pilotage sans attendre un événement release.
		_push_mouse_motion(stage_transform * side_stage)
		_check("mouvement sans bouton coupe le pilotage",
			not game.controller.pointer_down)
		await _wait_game_steps(game, 2)
		_check("mouvement sans bouton arrête la direction",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_push_mouse_button(stage_transform * side_stage, false)
		_check("glisser : relâchement réel", not game.controller.pointer_down)
		await _wait_game_steps(game, 2)
		_check("relâchement arrête la direction",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		# Perte de focus pendant un glissement : couper immédiatement, même si
		# aucun relâchement n'est ensuite livré.
		_push_mouse_button(stage_transform * drag_start_stage, true)
		_push_mouse_motion(stage_transform * drag_end_stage, true)
		_check("glissement réactivé avant la perte de focus",
			game.controller.pointer_down)
		game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check("perte de focus coupe le pilotage",
			not game.controller.pointer_down)
		await _wait_game_steps(game, 2)
		_check("perte de focus arrête la direction",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_start("joystick tactile libre en jeu")
		var touch_origin := Vector2(640, 140)
		var touch_left := touch_origin + Vector2(-70, 0)
		_push_touch(0, stage_transform * touch_origin, true)
		_check("toucher démarre le joystick libre",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(touch_origin),
			str(game.controller.joystick_origin))
		_push_touch_drag(0, stage_transform * touch_left)
		await _wait_game_steps(game, 3)
		_check("glissement tactile à gauche pousse à gauche",
			bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false))
			and not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false)),
			str(game.controller.input))
		_push_touch_drag(0, stage_transform * (touch_origin + Vector2(-5, 5)))
		await _wait_game_steps(game, 2)
		_check("zone morte du joystick tactile",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_push_touch_drag(0, stage_transform * touch_left)
		# Un mouvement souris parasite (tablette, souris Bluetooth) ne doit pas
		# couper le doigt posé.
		_push_mouse_motion(stage_transform * Vector2(200, 300))
		_check("souris ignorée pendant le joystick tactile",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(touch_origin),
			str(game.controller.joystick_origin))
		_push_touch(1, stage_transform * Vector2(740, 120), true)
		_check("second doigt ne remplace pas le joystick",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(touch_origin),
			str(game.controller.joystick_origin))
		_push_touch(1, stage_transform * Vector2(740, 120), false)
		_push_touch(0, stage_transform * touch_left, false)
		await _wait_game_steps(game, 2)
		_check("relâchement tactile arrête le joystick",
			not game.controller.joystick_active
			and not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_start("joystick fixe et pause tactile en jeu")
		game.controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": false,
			"anchorSlot": 0, "scale": 1.0, "opacity": 1.0, "sensitivity": 1.0})
		var world_gutter := float(game.get("_world_gutter"))
		var gutter_offset := Vector2(world_gutter, 0.0)
		_push_touch(0, stage_transform * (Vector2(400, 200) + gutter_offset), true)
		_check("mode fixe : toucher hors zone n'engage pas le joystick",
			not game.controller.joystick_active)
		_push_touch(0, stage_transform * (Vector2(400, 200) + gutter_offset), false)
		_push_touch(0, stage_transform * (Vector2(100, 412) + gutter_offset), true)
		_check("mode fixe : base ancrée au centre fixe",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(Vector2(70, 412)),
			str(game.controller.joystick_origin))
		_push_touch_drag(0, stage_transform * (Vector2(70, 368) + gutter_offset))
		await _wait_game_steps(game, 3)
		_check("mode fixe : glissement vers le haut",
			bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_push_touch(0, stage_transform * (Vector2(70, 368) + gutter_offset), false)
		await _wait_game_steps(game, 2)
		_check("mode fixe : relâchement arrête le pilotage",
			not game.controller.joystick_active
			and not bool(game.controller.input.get("up", false)), str(game.controller.input))
		var pause_rect: Rect2 = game.call("_pause_rect") as Rect2
		game.call("_update_ui_hover", pause_rect.get_center())
		_check("bouton pause du HUD : survol", str(game.get("_ui_hover")) == "pause",
			str(game.get("_ui_hover")))
		game.call("_begin_pointer", pause_rect.get_center())
		await get_tree().process_frame
		var pause_buttons: Dictionary = game.get("_pause_touch_buttons")
		var mode_button := pause_buttons.get("mode") as Button
		_check("pause tactile : bouton HUD ouvre le panneau et ses réglages",
			bool(game.get("_paused")) and mode_button != null
			and mode_button.is_visible_in_tree())
		if mode_button != null:
			var profile := game.controller.ship.source_state
			var mode_center := mode_button.get_global_rect().get_center()
			var raw_touch := InputEventScreenTouch.new()
			raw_touch.index = 2
			raw_touch.position = mode_center
			raw_touch.pressed = true
			get_viewport().push_input(raw_touch, true)
			_check("pause tactile : événement brut _input bascule vers fixe",
				game.controller.touch_mode == "fixed"
				and profile.touch_mode == "fixed"
				and mode_button.text == DataStore.get_text("UI_PAUSE_STICK_FIXED"),
				"%s / %s" % [game.controller.touch_mode, mode_button.text])
			get_viewport().push_input(raw_touch, true)
			_check("pause tactile : second toucher brut passe au mode dynamique",
				game.controller.touch_mode == "dynamic" and profile.touch_mode == "dynamic"
				and mode_button.text == DataStore.get_text("UI_PAUSE_STICK_DYNAMIC"),
				"%s / %s" % [game.controller.touch_mode, mode_button.text])
			get_viewport().push_input(raw_touch, true)
			_check("pause tactile : troisième toucher brut revient au mode libre",
				game.controller.touch_mode == "float" and profile.touch_mode == "float"
				and mode_button.text == DataStore.get_text("UI_PAUSE_STICK_FLOAT"))
			var haptics_button := pause_buttons.get("haptics") as Button
			if haptics_button != null:
				var haptics_before := profile.touch_haptics_enabled
				game.call("handle_pause_touch", haptics_button.get_global_rect().get_center())
				_check("pause tactile : vibrations désactivables et persistées",
					profile.touch_haptics_enabled != haptics_before
					and haptics_button.text == DataStore.get_text(
						"UI_PAUSE_HAPTICS_ON" if profile.touch_haptics_enabled else "UI_PAUSE_HAPTICS_OFF"),
					"%s / %s" % [str(profile.touch_haptics_enabled), haptics_button.text])
				game.call("handle_pause_touch", haptics_button.get_global_rect().get_center())
			var effects_button := pause_buttons.get("effects") as Button
			var fps_button := pause_buttons.get("fps") as Button
			var perf_ok := effects_button != null and fps_button != null
			if effects_button != null:
				game.call("handle_pause_touch", effects_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.effects_quality == "medium" \
					and effects_button.text == DataStore.get_text("UI_PAUSE_FX_MEDIUM")
				game.call("handle_pause_touch", effects_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.effects_quality == "low" \
					and effects_button.text == DataStore.get_text("UI_PAUSE_FX_REDUCED")
				game.call("handle_pause_touch", effects_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.effects_quality == "high" \
					and effects_button.text == DataStore.get_text("UI_PAUSE_FX_FULL")
			if fps_button != null:
				game.call("handle_pause_touch", fps_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.fps_cap == 30 and Engine.max_fps == 30 \
					and fps_button.text == DataStore.get_text("UI_PAUSE_FPS_30")
				game.call("handle_pause_touch", fps_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.fps_cap == 60 and Engine.max_fps == 60 \
					and fps_button.text == DataStore.get_text("UI_PAUSE_FPS_60")
			_check("pause tactile : qualité graphique et limite FPS persistées", perf_ok)
			var scale_button := pause_buttons.get("scale") as Button
			if scale_button != null:
				game.call("handle_pause_touch", scale_button.get_global_rect().get_center())
				_check("pause tactile : taille réglable et texte mis à jour",
					is_equal_approx(game.controller.touch_scale, 1.2)
					and is_equal_approx(profile.touch_scale, 1.2)
					and scale_button.text == DataStore.get_text("UI_PAUSE_SIZE") % 120,
					"%s / %s" % [str(game.controller.touch_scale), scale_button.text])
				game.call("_activate_pause_setting", "scale")
				game.call("_activate_pause_setting", "scale")
			_check("pause tactile : réglages restaurés",
				is_equal_approx(game.controller.touch_scale, 1.0)
				and is_equal_approx(profile.touch_scale, 1.0))
		game.call("_set_paused", false)
		game.controller.apply_touch_settings({})
		if game.controller.ship.source_state != null:
			game.controller.ship.source_state.apply_touch_settings({})
		Engine.max_fps = 60
		game.size = previous_size
		game.call("_layout_stage")
		_check("partie démarrée", game.controller != null and game.controller.state.is_playing())
		_check("configuration transmise", game.controller.ship.modules.size() == 10,
			str(game.controller.ship.modules.size()) if game.controller != null else "absent")
		_check("armes initialisées", game.controller.weapons.modules.size() == 5,
			str(game.controller.weapons.modules.size()) if game.controller != null else "absent")
		if game.controller != null:
			_start("entrée de jeu et choix de récompense")
			# Ne jamais toucher au profil réel : le scénario gagne volontairement.
			game.set("_save_path", "user://game_launch_test.json")
			var stage := game.get("_stage") as Control
			var pointer := InputEventMouseButton.new()
			pointer.button_index = MOUSE_BUTTON_LEFT
			pointer.pressed = true
			pointer.position = stage.get_global_transform_with_canvas() * Vector2(400, 200)
			get_viewport().push_input(pointer, true)
			_check("clic transmis au jeu", game.controller.pointer_down)
			pointer = InputEventMouseButton.new()
			pointer.button_index = MOUSE_BUTTON_LEFT
			pointer.pressed = false
			pointer.position = stage.get_global_transform_with_canvas() * Vector2(400, 200)
			get_viewport().push_input(pointer, true)
			_check("relâchement transmis au jeu", not game.controller.pointer_down)
			game.controller.state.win()
			var choices: Array = game.get("_reward_options")
			_check("deux récompenses proposées", choices.size() >= 2)
			if choices.size() >= 2:
				var choice: Dictionary = choices[1]
				var profile := game.controller.ship.source_state
				var before := profile.get_store_modules().size()
				var touch := InputEventScreenTouch.new()
				touch.pressed = true
				touch.position = stage.get_global_transform_with_canvas() * GameUI.reward_button_rect(1, 2).get_center()
				get_viewport().push_input(touch, true)
				_check("seconde récompense sélectionnée sans dépense",
					not bool(game.get("_outcome_claimed"))
					and int(game.ui.reward_selected) == 1,
					"sélection %d / réclamé %s" % [int(game.ui.reward_selected),
						str(game.get("_outcome_claimed"))])
				var confirm := InputEventScreenTouch.new()
				confirm.pressed = true
				confirm.position = stage.get_global_transform_with_canvas() * GameUI.WIN_OK_RECT.get_center()
				get_viewport().push_input(confirm, true)
				_check("confirmation valide la seconde récompense",
					bool(game.get("_outcome_claimed")))
				# LevelCongrats ne fait qu'unlockModule : le module reste à acheter.
				_check("aucun module offert par la victoire",
					profile.get_store_modules().size() == before)
				_check("niveau choisi débloqué", ProgressRules.is_unlocked(profile,
					int(choice["type"]), int(choice["level"])))

	_start("réacteurs et orientation du hangar")
	# Module.getNew : `r = 4.71238898`, identique à la vue en vol.
	_check("modules tournés de -90°",
		is_equal_approx(HangarAssets.MODULE_ART_ROTATION, -PI / 2.0)
		and is_equal_approx(HangarAssets.MODULE_ART_ROTATION, GameView.MODULE_ART_ROTATION))
	_check("textures de réacteur", HangarAssets.texture(79) != null
		and HangarAssets.texture(119) != null)
	var engine_state := ShipState.create_catalog_demo(catalog)
	var engine_expected: Array = []
	for module in engine_state.get_ship_modules():
		if engine_state.grid.module_at(module.cell + Vector2i.DOWN).is_empty():
			engine_expected.append(module.id)
	_check("plusieurs réacteurs attendus", engine_expected.size() > 2,
		str(engine_expected.size()))
	var engine_overlay := HangarOverlay.new()
	engine_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(engine_overlay)
	engine_overlay.set_state(engine_state, "")
	var engines: Array = engine_overlay.call("_engine_module_ids")
	var sorted_engines := engines.duplicate()
	sorted_engines.sort()
	var sorted_expected := engine_expected.duplicate()
	sorted_expected.sort()
	_check("un réacteur par module du bas", sorted_engines == sorted_expected,
		"%s / %s" % [engines, engine_expected])
	for module_id in engines:
		var module: ShipModule = engine_state.get_module(str(module_id))
		_check("réacteur sur un module du bas", module != null
			and engine_state.grid.module_at(module.cell + Vector2i.DOWN).is_empty())
	engine_overlay.queue_free()
	# Flammes : la timeline `engine.f.tl` tourne dans le hangar de l'original ;
	# elle doit s'animer, rester collée à la buse et se figer en mode rendu pour
	# garder les captures reproductibles.
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	var rest_flame := _overlay.call("flame_pose") as Vector2
	_overlay.flame_clock = 29.0 / 60.0
	var deep_flame := _overlay.call("flame_pose") as Vector2
	_check("flamme du hangar animée",
		is_equal_approx(rest_flame.x, 0.99) and is_equal_approx(deep_flame.x, 0.58),
		"%s / %s" % [rest_flame, deep_flame])
	# `y` est le centre de la flamme par rapport au module : il doit avancer
	# vers la buse quand la flamme se rétracte. Le contact lui-même est mesuré
	# dans `game_tests` (bord de l'art + demi-plaque).
	_check("flamme du hangar avance vers la buse",
		deep_flame.y > rest_flame.y, "%s / %s" % [rest_flame, deep_flame])
	_overlay.call("_process", 0.5)
	_check("flamme du hangar avance avec le temps",
		is_equal_approx(float(_overlay.get("flame_clock")), 0.5 + 29.0 / 60.0),
		str(_overlay.get("flame_clock")))
	_overlay.set_render_mode(true)
	_overlay.call("_process", 1.0)
	var frozen_flame := _overlay.call("flame_pose") as Vector2
	_check("flamme figée en mode rendu", bool(_overlay.call("is_frozen_at", 0.0))
		and frozen_flame.is_equal_approx(rest_flame), "%s / %s" % [frozen_flame, rest_flame])
	_check("horloge du hangar figée en mode rendu",
		is_zero_approx(float(_overlay.get("flame_clock"))),
		str(_overlay.get("flame_clock")))
	# Une capture de pulsation doit pouvoir viser une frame précise : la pose
	# est alors calculée depuis l'horloge figée, pas forcément la frame 0.
	_overlay.call("freeze_flame", 29.0)
	var pulse_flame := _overlay.call("flame_pose") as Vector2
	_check("pose figée sur une frame de pulsation",
		bool(_overlay.call("is_frozen_at", 29.0))
		and not bool(_overlay.call("is_frozen_at", 0.0))
		and is_equal_approx(pulse_flame.x, 0.58)
		and not pulse_flame.is_equal_approx(frozen_flame),
		"%s / %s" % [pulse_flame, frozen_flame])
	_overlay.call("_process", 1.0)
	_check("pulsation figée stable",
		bool(_overlay.call("is_frozen_at", 29.0)), str(_overlay.get("flame_clock")))
	_overlay.call("set_render_mode", true)
	_check("le mode rendu ramène la flamme au repos",
		bool(_overlay.call("is_frozen_at", 0.0)), str(_overlay.get("flame_clock")))
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	# Le gel vient de l'écran, pas d'un réglage manuel : sans ce câblage, une
	# régression rendrait les captures instables sans qu'aucun test ne bronche.
	var render_host := Control.new()
	render_host.size = Vector2(App.STAGE_SIZE)
	add_child(render_host)
	var render_screen: Control = HANGAR_SCREEN.new()
	render_screen.size = Vector2(App.STAGE_SIZE)
	render_host.add_child(render_screen)
	render_screen.call("setup", {"renderMode": true})
	var render_overlay := render_screen.get("overlay") as HangarOverlay
	_check("écran de rendu fige les flammes", render_overlay != null
		and render_overlay.time_frozen and is_zero_approx(render_overlay.flame_clock))
	var demo_host := Control.new()
	demo_host.size = Vector2(App.STAGE_SIZE)
	add_child(demo_host)
	var demo_screen: Control = HANGAR_SCREEN.new()
	demo_screen.size = Vector2(App.STAGE_SIZE)
	demo_host.add_child(demo_screen)
	demo_screen.call("setup", {"demo": true, "savePath": "user://hangar_flame_test.json"})
	var demo_overlay := demo_screen.get("overlay") as HangarOverlay
	_check("hangar joué anime les flammes", demo_overlay != null
		and not demo_overlay.time_frozen)
	if demo_overlay != null:
		demo_screen.call("set_preview_state", _state, "")
		_check("aperçu des rendus fige les flammes", demo_overlay.time_frozen
			and is_zero_approx(demo_overlay.flame_clock))

	_start("atelier : répartition et fabrication")
	_state.engineers = 4
	_state.crystals_r = 2
	_state.crystals_g = 2
	_state.crystals_b = 2
	var craft := CraftOverlay.new()
	craft.size = Vector2(App.STAGE_SIZE)
	add_child(craft)
	craft.set_state(_state)
	var stage_rect := Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE))
	var command_rects: Array = [CraftOverlay.ok_rect(), CraftOverlay.back_rect()]
	command_rects.append_array(CraftOverlay.add_rects().values())
	command_rects.append_array(CraftOverlay.remove_rects().values())
	command_rects.append_array(CraftOverlay.shop_rects().values())
	var commands_inside := true
	for rect_value in command_rects:
		if not stage_rect.encloses(rect_value):
			commands_inside = false
	_check("commandes de l'atelier dans l'écran", commands_inside)
	var panel_texture := HangarAssets.texture(77)
	var portrait_texture := HangarAssets.texture(156)
	var description_inside := panel_texture != null and portrait_texture != null
	var panel_rect := Rect2()
	if description_inside:
		# Empreinte logique : les textures 77 et 156 sont en HD (8x/3x).
		var panel_size := HangarAssets.display_size(panel_texture)
		var portrait_size := HangarAssets.display_size(portrait_texture)
		panel_rect = Rect2(CraftOverlay.desc_panel_position() - panel_size / 2.0, panel_size)
		description_inside = stage_rect.encloses(panel_rect) \
			and stage_rect.encloses(Rect2(
				CraftOverlay.desc_portrait_position() - portrait_size / 2.0, portrait_size))
	_check("description de l'atelier dans l'écran", description_inside)
	var engineers_rect := Rect2(CraftOverlay.engineers_position() - Vector2(70, 8),
		Vector2(140, 16))
	_check("compteur d'ingénieurs dans l'écran", stage_rect.encloses(engineers_rect))
	_check("compteur d'ingénieurs hors de la description",
		not panel_rect.intersects(engineers_rect))
	var radius := CraftOverlay.max_preview_range()
	_check("cercle de portée borné dans l'écran", stage_rect.encloses(Rect2(
		CraftOverlay.preview_position() - Vector2(radius, radius),
		Vector2(radius * 2.0, radius * 2.0))))
	_check("portée visuelle exacte puis bornée",
		is_equal_approx(craft.preview_range_radius(120.0), 120.0)
			and is_equal_approx(craft.preview_range_radius(420.0), radius))
	_check("répartition initiale vide", craft.red == 0 and craft.green == 0 and craft.blue == 0)
	_check("ajout libre quand la couleur est à zéro", craft.can_increase("R"))
	craft.call("_begin_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	_check("cristal R alloué", craft.red == 1)
	_check("aperçu incomplet", craft.preview_module() == null and craft.error_key() == "NEED_GC")
	for color in ["G", "B"]:
		var add_rect: Rect2 = CraftOverlay.add_rects()[color]
		craft.call("_begin_press", add_rect.get_center())
		craft.call("_end_press", add_rect.get_center())
	_check("un cristal de chaque couleur", craft.red == 1 and craft.green == 1
		and craft.blue == 1)
	var preview: ShipModule = craft.preview_module()
	_check("aperçu type 50 niveau 1", preview != null and preview.type_id == 50
		and preview.level == 1)
	craft.call("_begin_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	_check("second cristal R accepté", craft.red == 2)
	_check("limite d'ingénieurs atteinte", not craft.can_increase("R"))
	craft.call("_begin_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	_check("troisième cristal R refusé", craft.red == 2)
	_check("alerte ingénieurs", float(craft.get("_alert_timer")) > 0.0)
	craft.call("_begin_press", (CraftOverlay.remove_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.remove_rects()["R"] as Rect2).get_center())
	_check("cristal R retiré", craft.red == 1)
	_check("retrait impossible sous un cristal", not craft.remove("R") and craft.red == 1)
	var store_before := _state.get_store_modules().size()
	var ok_center := CraftOverlay.ok_rect().get_center()
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication : confirmation demandée avant débit",
		craft.confirm_open() and _state.get_store_modules().size() == store_before
		and _state.crystals_r == 2 and _state.crystals_g == 2 and _state.crystals_b == 2)
	var craft_no: Vector2 = craft.confirm_no_rect().get_center()
	craft.call("_begin_press", craft_no)
	craft.call("_end_press", craft_no)
	_check("fabrication : annulation sans débit",
		not craft.confirm_open() and _state.get_store_modules().size() == store_before
		and craft.red == 1 and craft.green == 1 and craft.blue == 1)
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication : confirmation réouverte", craft.confirm_open())
	var craft_yes: Vector2 = craft.confirm_yes_rect().get_center()
	craft.call("_begin_press", craft_yes)
	craft.call("_end_press", craft_yes)
	var crafted_module: ShipModule = _state.get_store_modules().back()
	_check("module type 50 dans le stock",
		not craft.confirm_open()
		and _state.get_store_modules().size() == store_before + 1
		and crafted_module.type_id == 50 and crafted_module.level == 1)
	_check("fabrication : éclats de réussite actifs",
		float(craft.get("_craft_fx_timer")) > 0.0)
	craft.call("_process", 0.1)
	_check("fabrication : éclats décroissants",
		float(craft.get("_craft_fx_timer")) < 0.5
		and float(craft.get("_craft_fx_timer")) > 0.0)
	_check("cristaux débités", _state.crystals_r == 1 and _state.crystals_g == 1
		and _state.crystals_b == 1)
	_check("répartition remise à zéro", craft.red == 0 and craft.green == 0
		and craft.blue == 0)
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication sans répartition refusée",
		_state.get_store_modules().size() == store_before + 1
		and craft.error_key() == "NEED_RC")
	var dry_state := ShipState.create_default()
	dry_state.engineers = 4
	dry_state.crystals_r = 1
	var dry := CraftOverlay.new()
	dry.size = Vector2(App.STAGE_SIZE)
	add_child(dry)
	dry.set_state(dry_state)
	dry.call("add", "R")
	dry.call("add", "R")
	_check("cristaux épuisés refusés", dry.red == 1
		and dry.status_message == DataStore.get_text("NOCRYSTALS"))
	dry.queue_free()
	var backs: Array = []
	craft.back_requested.connect(func() -> void: backs.append(true))
	craft.call("_begin_press", CraftOverlay.back_rect().get_center())
	craft.call("_end_press", CraftOverlay.back_rect().get_center())
	_check("retour vers le hangar", backs.size() == 1)
	craft.queue_free()

	_start("atelier : bouton du hangar")
	var craft_events: Array = []
	_overlay.craft_requested.connect(func() -> void: craft_events.append(true))
	_state.engineers = 3
	_overlay.set_state(_state)
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("bouton masqué avec trois ingénieurs", craft_events.is_empty())
	_state.engineers = 4
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("bouton atelier actif", craft_events.size() == 1, str(craft_events.size()))

	_start("description : aide sans sélection")
	var plain_overlay := HangarOverlay.new()
	plain_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(plain_overlay)
	plain_overlay.set_state(ShipState.create_default(), "")
	var plain_hint := plain_overlay.call("status_hint", null) as Dictionary
	_check("fiche vide : conseil de construction sans arme",
		str(plain_hint.get("text", "")) == DataStore.get_text("UI_ADVICE_NO_WEAPON"),
		str(plain_hint))
	var advice_text := str(plain_hint.get("text", ""))
	var advice_fitted := str(plain_overlay.call("_fit_text", advice_text,
		HangarOverlay.DESCRIPTION_HINT_WIDTH, HangarOverlay.DESCRIPTION_HINT_SIZE))
	_check("fiche vide : conseil de construction entièrement lisible",
		advice_fitted == advice_text, advice_fitted)
	# Après l'installation d'une arme, le conseil suivant remplace « sans arme ».
	var advice_state := ShipState.create_default()
	var advice_rifle := advice_state.add_module(10, 1, "store")
	var advice_placed := advice_rifle != null \
		and bool(advice_state.place_from_store(advice_rifle.id, Vector2i(3, 2), 0).get("ok", false))
	plain_overlay.set_state(advice_state, "")
	var advice_stats := SHIP_STATS.evaluate(SHIP_STATS.entries_for_ship(advice_state), catalog)
	var next_advice := SHIP_STATS.recommendation(advice_stats)
	var next_hint := plain_overlay.call("status_hint", null) as Dictionary
	_check("fiche vide : conseil actualisé après ajout d'une arme",
		advice_placed and not next_advice.is_empty()
		and str(next_advice.get("key", "")) != "UI_ADVICE_NO_WEAPON"
		and str(next_hint.get("text", "")) == DataStore.get_text(str(next_advice.get("key", ""))),
		"%s / %s" % [str(next_advice), str(next_hint)])
	var fitted := str(plain_overlay.call("_fit_text",
		"Module expérimental à très longue portée", 34, 9))
	_check("troncature ASCII", fitted.ends_with("...") and not fitted.contains("…"),
		fitted)
	plain_overlay.free()

	_start("atelier : retour visuel au déblocage")
	var unlock_state := ShipState.create_default()
	unlock_state.engineers = 3
	unlock_state.containers.append(-30)
	var unlock_overlay := HangarOverlay.new()
	unlock_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(unlock_overlay)
	unlock_overlay.set_state(unlock_state, "")
	_check("atelier fermé à trois ingénieurs", not unlock_overlay.lab_visible())
	unlock_overlay.call("_begin_press", HangarOverlay.CONTAINER_RECT.get_center())
	unlock_overlay.call("_end_press", HangarOverlay.CONTAINER_RECT.get_center())
	_check("quatre ingénieurs après le conteneur", unlock_state.engineers == 4,
		str(unlock_state.engineers))
	_check("conteneur ouvert par le bouton HD",
		unlock_state.engineers == 4 and unlock_state.containers.is_empty(),
		str(unlock_state.containers))
	_check("message de déblocage",
		str(unlock_overlay.get("_status_message"))
			== DataStore.get_text("UI_HANGAR_LAB_UNLOCKED") % 4,
		str(unlock_overlay.get("_status_message")))
	var unlock_hint := unlock_overlay.call("status_hint", null) as Dictionary
	_check("statut de déblocage lisible sans sélection",
		str(unlock_hint.get("text", "")) == DataStore.get_text("UI_HANGAR_LAB_UNLOCKED") % 4,
		str(unlock_hint))
	_check("cadre animé sur le bouton atelier",
		float(unlock_overlay.get("_lab_flash_timer")) > 0.0)
	unlock_overlay.call("_process", HangarOverlay.LAB_FLASH_DURATION + 0.1)
	_check("cadre éteint après le délai",
		is_zero_approx(float(unlock_overlay.get("_lab_flash_timer"))))
	var again_state := ShipState.create_default()
	again_state.engineers = 4
	again_state.containers.append(-30)
	var again_overlay := HangarOverlay.new()
	again_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(again_overlay)
	again_overlay.set_state(again_state, "")
	again_overlay.call("_open_container")
	_check("pas de cadre quand l'atelier est déjà ouvert",
		is_zero_approx(float(again_overlay.get("_lab_flash_timer"))))
	_check("message d'ingénieur simple",
		str(again_overlay.get("_status_message"))
			== DataStore.get_text("UI_HANGAR_CONTAINER_ENGINEER") % 5,
		str(again_overlay.get("_status_message")))
	unlock_overlay.queue_free()
	again_overlay.queue_free()

	_start("popup conteneurs : ouverture animée")
	var popup_state := ShipState.create_default()
	popup_state.engineers = 3
	popup_state.containers = [-30, -20]
	var popup_port_before := popup_state.port_size
	var popup := CONTAINER_POPUP.new()
	popup.size = Vector2(App.STAGE_SIZE)
	add_child(popup)
	var popup_events: Array = []
	var popup_closed := [0]
	popup.connect("container_opened", func(result: Dictionary) -> void: popup_events.append(result))
	popup.connect("closed", func() -> void: popup_closed[0] += 1)
	popup.call("setup", popup_state)
	var popup_button := popup.get_action_button() as Button
	_check("popup actif avec deux conteneurs",
		bool(popup.call("is_active")) and str(popup.call("current_phase")) == "closed")
	_check("bouton OUVRIR prêt", popup_button != null and popup_button.visible
		and popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN"),
		str(popup_button.text) if popup_button != null else "absent")
	_check("Échap bloqué avant ouverture", bool(popup.call("handle_key", KEY_ESCAPE))
		and str(popup.call("current_phase")) == "closed")
	popup_button.pressed.emit()
	_check("animation d'ouverture démarrée", str(popup.call("current_phase")) == "opening"
		and not popup_button.visible)
	popup.call("_process", 0.2)
	_check("conteneur pas encore ouvert pendant l'animation",
		popup_state.containers.size() == 2 and popup_events.is_empty()
		and popup_state.engineers == 3)
	popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("conteneur ingénieur ouvert par le popup", popup_state.engineers == 4
		and popup_state.containers == [-20], str(popup_state.containers))
	_check("phase récompense et signal émis", str(popup.call("current_phase")) == "revealed"
		and popup_events.size() == 1 and int(popup.call("opened_count")) == 1)
	_check("bouton suivant proposé", popup_button.visible
		and popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_NEXT"), popup_button.text)
	popup.call("_handle_click", Vector2(10, 10))
	_check("conteneur suivant en attente", str(popup.call("current_phase")) == "closed"
		and popup_state.containers == [-20] and popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN"))
	popup.call("_handle_click", Vector2(10, 10))
	popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("conteneur port ouvert par le popup",
		popup_state.port_size == popup_port_before + 1 and popup_state.containers.is_empty(),
		"%d / %s" % [popup_state.port_size, str(popup_state.containers)])
	_check("bouton récupérer proposé", popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_CLOSE"),
		popup_button.text)
	var escape_after_open := bool(popup.call("handle_key", KEY_ESCAPE))
	popup.call("_continue")
	_check("popup fermé après récupération", escape_after_open
		and not bool(popup.call("is_active")) and popup_closed[0] == 1)
	popup.free()

	_start("popup conteneurs : module, erreur et PLUS TARD")
	var module_state := ShipState.create_default()
	module_state.containers = [4]
	var module_popup := CONTAINER_POPUP.new()
	module_popup.size = Vector2(App.STAGE_SIZE)
	add_child(module_popup)
	module_popup.call("setup", module_state)
	module_popup.call("_open")
	module_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	var module_result := module_popup.get("result") as Dictionary
	_check("conteneur module ouvert par le popup",
		bool(module_result.get("ok", false)) and str(module_result.get("kind", "")) == "module"
		and module_state.containers.is_empty(), str(module_result))
	module_popup.free()
	var error_state := ShipState.create_default()
	error_state.port_size = ProgressRules.MAX_PORT_SIZE
	error_state.containers = [-20]
	var error_popup := CONTAINER_POPUP.new()
	error_popup.size = Vector2(App.STAGE_SIZE)
	add_child(error_popup)
	var error_closed := [0]
	error_popup.connect("closed", func() -> void: error_closed[0] += 1)
	error_popup.call("setup", error_state)
	error_popup.call("_open")
	error_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	var error_button := error_popup.get_action_button() as Button
	_check("port complet : phase erreur sans consommer le conteneur",
		str(error_popup.call("current_phase")) == "error"
		and error_state.port_size == ProgressRules.MAX_PORT_SIZE
		and error_state.containers == [-20])
	_check("port complet : bouton PLUS TARD", error_button != null and error_button.visible
		and error_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_LATER"),
		str(error_button.text) if error_button != null else "absent")
	_check("erreur : Échap toujours bloqué", bool(error_popup.call("handle_key", KEY_ESCAPE))
		and bool(error_popup.call("is_active")))
	error_popup.call("_handle_click", Vector2(10, 10))
	_check("erreur : clic hors bouton ne ferme pas", bool(error_popup.call("is_active")))
	error_popup.call("handle_key", KEY_ENTER)
	_check("erreur : PLUS TARD ferme le popup", not bool(error_popup.call("is_active"))
		and error_closed[0] == 1)
	error_popup.free()

	_start("popup conteneurs : entrées réelles")
	var input_state := ShipState.create_default()
	input_state.engineers = 3
	input_state.containers = [-30, -20]
	var input_host := Control.new()
	input_host.size = Vector2(App.STAGE_SIZE)
	add_child(input_host)
	var input_popup := CONTAINER_POPUP.new()
	input_popup.size = Vector2(App.STAGE_SIZE)
	input_host.add_child(input_popup)
	input_popup.call("setup", input_state)
	await get_tree().process_frame
	var input_button := input_popup.get_action_button() as Button
	var input_button_center := input_button.get_global_rect().get_center()
	_push_mouse_button(input_button_center, true)
	_push_mouse_button(input_button_center, false)
	_check("clic souris réel sur OUVRIR lance l'animation",
		str(input_popup.call("current_phase")) == "opening")
	input_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("récompense après clic souris réel", str(input_popup.call("current_phase")) == "revealed"
		and input_state.engineers == 4)
	_push_touch(0, Vector2(12, 12), true)
	_push_touch(0, Vector2(12, 12), false)
	_check("toucher réel hors bouton passe au conteneur suivant",
		str(input_popup.call("current_phase")) == "closed" and input_state.containers == [-20])
	var escape_event := InputEventKey.new()
	escape_event.keycode = KEY_ESCAPE
	escape_event.pressed = true
	get_viewport().push_input(escape_event)
	_check("Échap réel bloqué", str(input_popup.call("current_phase")) == "closed"
		and bool(input_popup.call("is_active")))
	var enter_event := InputEventKey.new()
	enter_event.keycode = KEY_ENTER
	enter_event.pressed = true
	get_viewport().push_input(enter_event)
	_check("Entrée réelle ouvre le conteneur", str(input_popup.call("current_phase")) == "opening")
	input_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	var joy_b := InputEventJoypadButton.new()
	joy_b.button_index = JOY_BUTTON_B
	joy_b.pressed = true
	get_viewport().push_input(joy_b)
	_check("manette B bloquée", str(input_popup.call("current_phase")) == "revealed"
		and bool(input_popup.call("is_active")))
	var joy_a := InputEventJoypadButton.new()
	joy_a.button_index = JOY_BUTTON_A
	joy_a.pressed = true
	get_viewport().push_input(joy_a)
	_check("manette A ferme après récupération", not bool(input_popup.call("is_active")))
	input_host.queue_free()
	await get_tree().process_frame

	_start("popup conteneurs : rouvrir après PLUS TARD")
	var reopen_state := ShipState.create_default()
	reopen_state.port_size = ProgressRules.MAX_PORT_SIZE
	reopen_state.containers = [-20]
	var reopen_host := Control.new()
	reopen_host.size = Vector2(App.STAGE_SIZE)
	add_child(reopen_host)
	var reopen_screen: Control = HANGAR_SCREEN.new()
	reopen_screen.size = Vector2(App.STAGE_SIZE)
	reopen_host.add_child(reopen_screen)
	reopen_screen.call("setup", {"state": reopen_state,
		"savePath": "user://container_popup_reopen_test.json"})
	await get_tree().process_frame
	var reopen_popup := reopen_screen.call("get_container_popup") as Control
	_check("popup présent pour le conteneur en erreur", reopen_popup != null)
	reopen_popup.call("_open")
	reopen_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("port complet : phase erreur", str(reopen_popup.call("current_phase")) == "error")
	reopen_popup.call("_continue")
	await get_tree().process_frame
	_check("PLUS TARD ferme le popup sans consommer",
		reopen_screen.call("get_container_popup") == null and reopen_state.containers == [-20])
	var reopen_overlay := reopen_screen.get("overlay") as HangarOverlay
	reopen_overlay.call("_begin_press", HangarOverlay.CONTAINER_RECT.get_center())
	reopen_overlay.call("_end_press", HangarOverlay.CONTAINER_RECT.get_center())
	await get_tree().process_frame
	var reopened := reopen_screen.call("get_container_popup") as Control
	_check("le bouton CONTENEURS rouvre le popup", reopened != null
		and bool(reopened.call("is_active")) and reopen_state.containers == [-20])
	reopen_screen.queue_free()
	reopen_host.queue_free()
	await get_tree().process_frame

	_start("popup conteneurs : blocage du hangar")
	var modal_state := ShipState.create_default()
	modal_state.containers = [-30]
	var modal_host := Control.new()
	modal_host.size = Vector2(App.STAGE_SIZE)
	add_child(modal_host)
	var modal_save := "user://container_popup_test.json"
	var modal_save_abs := App.absolute_path(modal_save)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(modal_save_abs + suffix):
			DirAccess.remove_absolute(modal_save_abs + suffix)
	var modal_screen: Control = HANGAR_SCREEN.new()
	modal_screen.size = Vector2(App.STAGE_SIZE)
	modal_host.add_child(modal_screen)
	# Laisser les transitions des tests précédents se terminer avant de mesurer
	# le focus du popup : un autre écran ne doit pas voler le focus en plein test.
	await get_tree().process_frame
	await get_tree().process_frame
	modal_screen.call("setup", {"state": modal_state, "savePath": modal_save})
	await get_tree().process_frame
	var route_before_popup := Router.current_route
	var modal_popup := modal_screen.call("get_container_popup") as Control
	var modal_overlay := modal_screen.get("overlay") as HangarOverlay
	_check("popup présent à l'entrée avec un conteneur",
		modal_popup != null and modal_popup.get_parent() == modal_overlay)
	_check("popup au-dessus du reste du hangar",
		modal_popup != null and modal_popup.get_index() == modal_overlay.get_child_count() - 1
		and modal_popup.z_index >= 50)
	_check("overlay ne prend plus le focus", modal_overlay != null
		and modal_overlay.focus_mode == Control.FOCUS_NONE)
	_check("popup prend le focus", modal_popup != null and modal_popup.has_focus())
	_check("retour bloqué par le popup", bool(modal_screen.call("handle_back"))
		and Router.current_route == route_before_popup)
	modal_screen.call("_on_shop_requested")
	await get_tree().process_frame
	_check("navigation boutique bloquée par le popup",
		Router.current_route == route_before_popup)
	modal_screen.call("_on_launch_requested")
	await get_tree().process_frame
	_check("lancement bloqué par le popup", Router.current_route == route_before_popup)
	modal_popup.call("_open")
	modal_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	await get_tree().process_frame
	_check("conteneur ouvert depuis le popup du hangar", modal_state.engineers == 4
		and modal_state.containers.is_empty(), str(modal_state.containers))
	var modal_saved := ShipState.new()
	_check("ouverture sauvegardée par l'écran", modal_saved.load_from_file(modal_save)
		and modal_saved.engineers == 4, modal_saved.error)
	modal_popup.call("_continue")
	await get_tree().process_frame
	var tutorial_after_popup := modal_screen.get("_tutorial_overlay") as Control
	var expected_overlay_focus := Control.FOCUS_NONE if tutorial_after_popup != null 		else Control.FOCUS_ALL
	_check("popup retiré et focus rendu au hangar",
		modal_screen.call("get_container_popup") == null
		and modal_overlay.focus_mode == expected_overlay_focus,
		"focus overlay=%d" % modal_overlay.focus_mode)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(modal_save_abs + suffix):
			DirAccess.remove_absolute(modal_save_abs + suffix)
	modal_screen.queue_free()
	await get_tree().process_frame

	_start("popup conteneurs : absent en mode rendu")
	var preview_state := ShipState.create_default()
	preview_state.containers = [-30]
	var preview_screen: Control = HANGAR_SCREEN.new()
	preview_screen.size = Vector2(App.STAGE_SIZE)
	add_child(preview_screen)
	preview_screen.call("setup", {"renderMode": true, "state": preview_state})
	await get_tree().process_frame
	_check("aucun popup en mode rendu", preview_screen.call("get_container_popup") == null
		and preview_state.containers == [-30])
	preview_screen.call("set_preview_state", preview_state, "")
	_check("aucun popup en aperçu", preview_screen.call("get_container_popup") == null)
	preview_screen.queue_free()
	await get_tree().process_frame

	_start("FAILLE : carte d'entrée")
	var farm_events: Array = []
	_overlay.farm_requested.connect(func() -> void: farm_events.append(true))
	var farm_bottom := Vector2(HangarOverlay.FARM_RECT.position.x + 20.0,
		HangarOverlay.FARM_RECT.end.y - 8.0)
	_overlay.call("_update_hover", farm_bottom)
	_check("la carte FAILLE répond sur toute sa hauteur",
		str(_overlay.get("_hover_key")) == "farm", str(_overlay.get("_hover_key")))
	_overlay.call("_begin_press", farm_bottom)
	_overlay.call("_end_press", farm_bottom)
	_check("un clic dans le bas de la carte ouvre la Faille",
		farm_events.size() == 1, str(farm_events.size()))
	_overlay.call("_begin_press", farm_bottom)
	_overlay.call("_cancel_drag")
	_overlay.call("_end_press", farm_bottom)
	_check("clic droit ou Échap annule l'appui FAILLE",
		not bool(_overlay.get("_farm_down")) and farm_events.size() == 1,
		str(farm_events.size()))
	var former_modules_slot := Rect2(554, 362, 60, 52)
	_overlay.call("_update_hover", former_modules_slot.get_center())
	_check("l'ancien bouton MODULES n'existe plus",
		str(_overlay.get("_hover_key")).is_empty()
		and _overlay.get("_modules_rect") == null
		and _overlay.get("_modules_down") == null
		and not _overlay.has_signal("modules_requested"),
		str(_overlay.get("_hover_key")))
	_overlay.call("_begin_press", former_modules_slot.get_center())
	_overlay.call("_end_press", former_modules_slot.get_center())
	_check("un clic à l'ancienne place MODULES ne déclenche rien",
		farm_events.size() == 1 and str(_overlay.get("selected_id")).is_empty(),
		str(farm_events.size()))
	var pulse_ok := true
	for frame in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.5]:
		_overlay.flame_clock = float(frame)
		var level := int(_overlay.call("_farm_pulse_level"))
		if level < 0 or level >= HangarOverlay.FARM_GLOW_ALPHAS.size():
			pulse_ok = false
	_overlay.set_render_mode(true)
	var frozen_pulse := int(_overlay.call("_farm_pulse_level"))
	_overlay.call("_process", 0.75)
	pulse_ok = pulse_ok and int(_overlay.call("_farm_pulse_level")) == frozen_pulse
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	_check("halo FAILLE borné et figé en mode rendu", pulse_ok)

	_start("atelier : entrée depuis le hangar")
	var lab_state := ShipState.create_default()
	lab_state.engineers = 4
	var lab_hangar: Control = HANGAR_SCREEN.new()
	lab_hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(lab_hangar)
	lab_hangar.call("setup", {"state": lab_state, "savePath": "user://craft_route_test.json"})
	await get_tree().process_frame
	var lab_overlay := lab_hangar.get("overlay") as HangarOverlay
	var lab_view: Node = lab_hangar.get("_base_view")
	var hidden_names: Variant = lab_view.get("hidden_names")
	_check("HUD HD : portrait et cadre de description masqués",
		hidden_names.has("descFrame") and hidden_names.has("defaultAcceptor"))
	var hidden_animations: Variant = lab_view.get("hidden_animations")
	_check("HUD HD : boutons et icônes statiques masqués",
		hidden_animations.has(101) and hidden_animations.has(102)
		and hidden_animations.has(103) and hidden_animations.has(104)
		and hidden_animations.has(131) and hidden_animations.has(148)
		and hidden_animations.has(149) and hidden_animations.has(150)
		and hidden_animations.has(185) and hidden_animations.has(203))
	_check("bouton atelier statique remplacé par le HUD", hidden_names.has("labBtn"))
	_check("bouton atelier HD visible à quatre ingénieurs", lab_overlay.lab_visible())
	lab_state.engineers = 3
	lab_hangar.call("_apply_base_hud_mask")
	hidden_names = lab_view.get("hidden_names")
	_check("bouton atelier HD masqué à trois ingénieurs",
		not lab_overlay.lab_visible() and hidden_names.has("labBtn"))
	lab_state.engineers = 4
	lab_hangar.call("_apply_base_hud_mask")
	lab_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	lab_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	await get_tree().process_frame
	_check("route craft active", Router.current_route == "craft", Router.current_route)
	var craft_screen := Router.current_screen
	_check("écran atelier instancié", craft_screen != null and craft_screen.get("overlay") != null)
	_check("état de l'atelier transmis", craft_screen != null
		and craft_screen.call("get_state") == lab_state)
	for suffix in ["", ".bak", ".tmp"]:
		var path := ProjectSettings.globalize_path("user://craft_route_test.json" + suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

	_start("FAILLE : entrée depuis le hangar")
	var farm_screen_state := ShipState.create_default()
	var farm_hangar: Control = HANGAR_SCREEN.new()
	farm_hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(farm_hangar)
	farm_hangar.call("setup", {"state": farm_screen_state,
		"savePath": "user://farm_route_test.json"})
	await get_tree().process_frame
	var farm_hangar_overlay := farm_hangar.get("overlay") as HangarOverlay
	var farm_click := Vector2(HangarOverlay.FARM_RECT.position.x + 24.0,
		HangarOverlay.FARM_RECT.end.y - 8.0)
	farm_hangar_overlay.call("_begin_press", farm_click)
	farm_hangar_overlay.call("_end_press", farm_click)
	await get_tree().process_frame
	_check("route farm active", Router.current_route == "farm", Router.current_route)
	_check("écran Faille instancié", Router.current_screen != null \
		and Router.current_screen.scene_file_path == "res://scenes/farm.tscn",
		str(Router.current_screen))
	for suffix in ["", ".bak", ".tmp"]:
		var farm_path := ProjectSettings.globalize_path(
			"user://farm_route_test.json" + suffix)
		if FileAccess.file_exists(farm_path):
			DirAccess.remove_absolute(farm_path)
	farm_hangar.queue_free()

	_start("échange sauvegardé par l'écran")
	var screen_state := ShipState.create_default()
	var screen_rifle := _store_module_in(screen_state, 10)
	var screen_grabber := _store_module_in(screen_state, 25)
	_check("modules présents pour la sauvegarde",
		screen_rifle != null and screen_grabber != null)
	if screen_rifle != null and screen_grabber != null:
		var screen_path := "user://hangar_swap_screen_test.json"
		var save_hangar: Control = HANGAR_SCREEN.new()
		save_hangar.size = Vector2(App.STAGE_SIZE)
		host.add_child(save_hangar)
		save_hangar.call("setup", {"state": screen_state, "savePath": screen_path})
		await get_tree().process_frame
		var save_overlay := save_hangar.get("overlay") as HangarOverlay
		var install_cell := save_overlay.call("cell_center", Vector2i(3, 2)) as Vector2
		var install_source := save_overlay.call("_store_position",
			_store_index_in(screen_state, screen_rifle.id),
			screen_state.get_store_modules().size()) as Vector2
		save_overlay.call("_begin_press", install_source)
		save_overlay.call("_move_pointer", install_cell)
		save_overlay.call("_end_press", install_cell)
		var swap_source := save_overlay.call("_store_position",
			_store_index_in(screen_state, screen_grabber.id),
			screen_state.get_store_modules().size()) as Vector2
		save_overlay.call("_begin_press", swap_source)
		save_overlay.call("_move_pointer", install_cell)
		save_overlay.call("_end_press", install_cell)
		var screen_installed := screen_state.get_module(screen_grabber.id)
		var screen_stored := screen_state.get_module(screen_rifle.id)
		_check("échange effectué par l'écran", screen_installed != null
			and screen_installed.location == "ship" and screen_installed.cell == Vector2i(3, 2)
			and screen_stored != null and screen_stored.location == "store")
		var saved_screen := ShipState.new()
		_check("écran : sauvegarde relue", saved_screen.load_from_file(screen_path),
			saved_screen.error)
		var saved_screen_grabber := saved_screen.get_module(screen_grabber.id)
		var saved_screen_rifle := saved_screen.get_module(screen_rifle.id)
		_check("écran : échange présent dans le fichier", saved_screen_grabber != null
			and saved_screen_grabber.location == "ship"
			and saved_screen_grabber.cell == Vector2i(3, 2)
			and saved_screen_rifle != null and saved_screen_rifle.location == "store")
		for suffix in ["", ".bak", ".tmp"]:
			var screen_file := App.absolute_path(screen_path + suffix)
			if FileAccess.file_exists(screen_file):
				DirAccess.remove_absolute(screen_file)
		save_hangar.queue_free()

func _run_weapon_range() -> void:
	_start("portée des armes et fond du hangar")
	var range_state := ShipState.create_catalog_demo(ModuleCatalog.new())
	var range_overlay := HangarOverlay.new()
	range_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(range_overlay)
	range_overlay.set_state(range_state, "")
	var range_layouts: Array[Vector2] = [
		Vector2(App.STAGE_SIZE), Vector2(1066.6667, 480.0),
	]
	var layouts_seen := 0
	var weapons_seen := 0
	var weapons_ok := true
	var weapons_detail := ""
	for range_layout in range_layouts:
		range_overlay.apply_stage_layout(range_layout)
		for module_value in range_state.get_ship_modules():
			var weapon := module_value as ShipModule
			if weapon == null or int(weapon.stat("damage", 0)) <= 0:
				continue
			weapons_seen += 1
			range_overlay.set_state(range_state, weapon.id)
			var range_radius := float(range_overlay.call("range_radius", weapon))
			var range_expected := float(weapon.stat("range", 0))
			var range_scale := float(range_overlay.call("_cell_scale"))
			if range_overlay.selected_module() != weapon \
					or range_radius <= 0.0 \
					or not is_equal_approx(range_radius, range_expected * range_scale):
				weapons_ok = false
				weapons_detail = "type %d (%s) : rayon=%.2f attendu=%.2f" % [weapon.type_id,
					str(range_layout), range_radius, range_expected * range_scale]
				break
		if not weapons_ok:
			break
		layouts_seen += 1
	_check("rayon de portée exact pour chaque arme sélectionnée",
		layouts_seen == range_layouts.size() and weapons_seen >= 6 and weapons_ok,
		"armes=%d %s" % [weapons_seen, weapons_detail])
	range_overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var spy_weapon: ShipModule = null
	for module_value in range_state.get_ship_modules():
		var candidate_weapon := module_value as ShipModule
		if candidate_weapon != null and int(candidate_weapon.stat("damage", 0)) > 0:
			spy_weapon = candidate_weapon
			break
	var range_spy := HudSpy.new()
	range_spy.size = Vector2(App.STAGE_SIZE)
	add_child(range_spy)
	range_spy.set_state(range_state, spy_weapon.id if spy_weapon != null else "")
	range_spy.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var spy_ok := false
	if spy_weapon != null and not spy_weapon.id.is_empty():
		var badge_text_found := false
		for text_value in range_spy.texts:
			if str(text_value).begins_with(
					DataStore.get_text("UI_HANGAR_STAT_RANGE") + " "):
				badge_text_found = true
		spy_ok = not badge_text_found
	_check("anneau de portée renforcé sans pastille hors HUD", spy_ok \
		and HangarOverlay.RANGE_LINE_COLOR.a >= 0.9 \
		and HangarOverlay.RANGE_GLOW_COLOR.a >= 0.2 \
		and HangarOverlay.RANGE_FILL_COLOR.a >= 0.08 \
		and HangarOverlay.RANGE_LINE_WIDTH >= 2.0 \
		and HangarOverlay.RANGE_GLOW_WIDTH >= 6.0)
	range_spy.queue_free()
	range_overlay.queue_free()
	var shade_screen: Control = HANGAR_SCREEN.new()
	shade_screen.size = Vector2(App.STAGE_SIZE)
	add_child(shade_screen)
	await get_tree().process_frame
	var background_rect := shade_screen.get("_background") as TextureRect
	var base_view := shade_screen.get("_base_view") as Control
	var shade_rect := shade_screen.get("_background_shade") as ColorRect
	var screen_overlay := shade_screen.get("overlay") as Control
	_check("arrière-plan du hangar assombri sous le HUD",
		background_rect != null and base_view != null and shade_rect != null
		and screen_overlay != null and shade_rect.visible
		and shade_rect.color.a >= 0.5 and shade_rect.color.get_luminance() < 0.1
		and shade_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and background_rect.get_index() < base_view.get_index()
		and base_view.get_index() < shade_rect.get_index()
		and shade_rect.get_index() < screen_overlay.get_index(),
		"voile=%s" % str(shade_rect != null))
	shade_screen.size = Vector2(1920, 1080)
	shade_screen.call("_layout_stage")
	var hd_background: Texture2D = background_rect.texture if background_rect != null else null
	_check("fond de hangar HD utilisé en 1920 x 1080",
		hd_background != null and hd_background.get_width() >= 1600
		and hd_background.get_height() >= 900 and hd_background.get_image().has_mipmaps()
		and background_rect.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		str(hd_background.get_size()) if hd_background != null else "absent")
	shade_screen.queue_free()
	await get_tree().process_frame
