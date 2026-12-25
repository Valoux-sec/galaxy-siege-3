class_name GameTests
extends "res://scripts/game/game_world_tests.gd"


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
		return _report()
	_test_levels()
	_test_level_determinism()
	_test_terrain_tilesets()
	_test_ship_configurations()
	_test_ship_movement()
	_test_pointer_control()
	_test_touch_settings_and_synergies()
	_test_boss_ray_and_pause_hud()
	_test_camera_bounds()
	_test_weapon_differences()
	_test_new_weapon_mechanics()
	_test_turret_kit_progression()
	_test_weapon_shot_colors()
	_test_weapon_cadence()
	_test_fire_rate_bonus()
	_test_charged_laser()
	_test_laser_integration()
	_test_projectile_lifecycle()
	_test_collisions_and_damage()
	_test_shields()
	_test_ignored_hit_consumes_projectile()
	_test_hd_shields()
	_test_hd_protoshields()
	_test_special_modules()
	_test_defeat()
	_test_victory()
	_test_battle_report()
	_test_win_panel_validation()
	_test_state_transitions()
	_test_resources()
	_test_resource_borders()
	_test_container_supply()
	_test_container_persistence()
	_test_assets()
	_test_background_variety()
	_test_level_environments()
	await _test_hud_scaling()
	await _test_world_resolution()
	await _test_wide_panels()
	await _test_reward_navigation()
	_test_render_golden_metric()
	_test_hd_turret_l1_model()
	_test_hd_turret_l2_model()
	_test_hd_turret_l3_model()
	_test_hd_turret_l4_model()
	_test_hd_turret_l5_model()
	_test_aliengun_l1_model()
	_test_aliengun_hd_levels()
	_test_rifle_hd_shot()
	_test_rifle_hd_levels()
	_test_multiple_levels_and_configs()
	_release_controllers()
	_release_runtime_modules()
	return _report()


func _test_hud_scaling() -> void:
	_start("HUD à l'échelle")
	var back_rect := HUD_GEOMETRY.back_rect()
	var image := GAME_HUD_SKIN.back_button_rect(back_rect, false)
	var sizes := [
		{"name": "1280x720", "size": Vector2(1280, 720)},
		{"name": "1920x1080", "size": Vector2(1920, 1080)},
		{"name": "mobile 720x1280", "size": Vector2(720, 1280)},
	]
	for spec in sizes:
		var size: Vector2 = spec["size"]
		var stage := Control.new()
		STAGE_LAYOUT.apply(stage, size)
		var frame := Rect2(stage.position + back_rect.position * stage.scale,
			back_rect.size * stage.scale)
		var drawn := Rect2(stage.position + image.position * stage.scale,
			image.size * stage.scale)
		var screen_rect := Rect2(Vector2.ZERO, size)
		_check("bouton retour dans son cadre à %s" % spec["name"],
			frame.grow(0.01).encloses(drawn)
			and drawn.position.is_equal_approx(frame.position)
			and drawn.size.is_equal_approx(frame.size),
			"image %s / cadre %s" % [drawn, frame])
		_check("cadre retour dans l'écran à %s" % spec["name"],
			screen_rect.grow(0.01).encloses(frame),
			"cadre %s / écran %s" % [frame, screen_rect])
		_check("bouton retour centré à %s" % spec["name"],
			drawn.get_center().is_equal_approx(frame.get_center()),
			"%s / %s" % [drawn.get_center(), frame.get_center()])
		var press_frame := GAME_HUD_SKIN.back_button_rect(back_rect, true)
		var press_image := press_frame
		var pressed := Rect2(stage.position + press_image.position * stage.scale,
			press_image.size * stage.scale)
		_check("image appuyée dans son cadre à %s" % spec["name"],
			frame.grow(0.01).encloses(pressed),
			"image appuyée %s / cadre %s" % [pressed, frame])
		_check("appui plus petit que le survol à %s" % spec["name"],
			pressed.size.x < drawn.size.x and pressed.size.y < drawn.size.y,
			"%s / %s" % [pressed.size, drawn.size])
		stage.free()
		# Même contrôle sur un vrai GameScreen : si `_layout_stage()` cessait
		# d'appliquer StageLayout, le test pur resterait vert.
		var host := Control.new()
		host.size = size
		add_child(host)
		var screen := GameScreen.new()
		host.add_child(screen)
		screen.setup({"state": ShipState.create_default(catalog), "renderMode": true})
		screen.set_process(false)
		await get_tree().process_frame
		await get_tree().process_frame
		var real_stage := screen._stage
		if real_stage == null:
			_check("écran HUD réel à %s" % spec["name"], false, "stage absent")
			host.queue_free()
			await get_tree().process_frame
			continue
		var real_frame := Rect2(real_stage.position + back_rect.position * real_stage.scale,
			back_rect.size * real_stage.scale)
		var real_drawn := Rect2(real_stage.position + image.position * real_stage.scale,
			image.size * real_stage.scale)
		_check("bouton retour réel dans son cadre à %s" % spec["name"],
			real_frame.grow(0.01).encloses(real_drawn),
			"image %s / cadre %s" % [real_drawn, real_frame])
		var real_press_frame := GAME_HUD_SKIN.back_button_rect(back_rect, true)
		var real_press_image := real_press_frame
		var real_pressed := Rect2(
			real_stage.position + real_press_image.position * real_stage.scale,
			real_press_image.size * real_stage.scale)
		_check("image appuyée réelle dans son cadre à %s" % spec["name"],
			real_frame.grow(0.01).encloses(real_pressed),
			"image appuyée %s / cadre %s" % [real_pressed, real_frame])
		var motion := InputEventMouseMotion.new()
		motion.position = real_frame.get_center()
		screen._gui_input(motion)
		_check("survol retour réel à %s" % spec["name"],
			screen._ui_hover == "back", screen._ui_hover)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = real_frame.get_center()
		screen._gui_input(click)
		_check("clic retour réel à %s" % spec["name"],
			screen._leaving and not screen._paused,
			"leaving=%s paused=%s" % [screen._leaving, screen._paused])
		host.queue_free()
		await get_tree().process_frame
	# Mobile 20:9 : largeur logique étendue, échelle uniforme, HUD ancré aux
	# bords réels du stage et bouton retour cliquable à sa position dessinée.
	STAGE_LAYOUT.force_fill_width = true
	var wide_host := Control.new()
	wide_host.size = Vector2(2400, 1080)
	add_child(wide_host)
	var wide_screen := GameScreen.new()
	wide_host.add_child(wide_screen)
	wide_screen.setup({"state": ShipState.create_default(catalog), "renderMode": true})
	wide_screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var wide_stage := wide_screen._stage
	var wide_info := wide_screen.debug_render_info()
	var wide_logical: Array = wide_info["stageLogical"]
	var wide_scale: Array = wide_info["stageScale"]
	_check("mobile 20:9 : stage étendu sans étirement",
		wide_stage != null
		and is_equal_approx(float(wide_logical[0]), 2400.0 / 2.25)
		and is_equal_approx(float(wide_logical[1]), 480.0)
		and is_equal_approx(float(wide_scale[0]), float(wide_scale[1]))
		and is_equal_approx(float(wide_scale[0]), 2.25),
		"%s / %s" % [str(wide_logical), str(wide_scale)])
	if wide_stage != null:
		var wide_back: Rect2 = wide_screen.ui.back_rect()
		var wide_frame := Rect2(wide_stage.position + wide_back.position * wide_stage.scale,
			wide_back.size * wide_stage.scale)
		var wide_screen_rect := Rect2(Vector2.ZERO, Vector2(2400, 1080))
		_check("mobile 20:9 : bouton retour ancré au bord droit",
			wide_screen_rect.grow(0.01).encloses(wide_frame)
			and wide_back.end.x <= float(wide_logical[0]) - 4.0
			and wide_back.position.x > 820.0,
			"%s / %s" % [wide_back, str(wide_logical)])
		var wide_ok: Rect2 = wide_screen.ui.win_ok_rect()
		var wide_gutter := (float(wide_logical[0]) - 820.0) * 0.5
		_check("mobile 20:9 : bouton OK centré sur le panneau",
			is_equal_approx(wide_ok.get_center().x,
				GameUI.WIN_OK_RECT.get_center().x + wide_gutter),
			str(wide_ok))
		var wide_motion := InputEventMouseMotion.new()
		wide_motion.position = wide_frame.get_center()
		wide_screen._gui_input(wide_motion)
		_check("mobile 20:9 : survol retour réel",
			wide_screen._ui_hover == "back", wide_screen._ui_hover)
		var wide_click := InputEventMouseButton.new()
		wide_click.button_index = MOUSE_BUTTON_LEFT
		wide_click.pressed = true
		wide_click.position = wide_frame.get_center()
		wide_screen._gui_input(wide_click)
		_check("mobile 20:9 : clic retour réel",
			wide_screen._leaving and not wide_screen._paused,
			"leaving=%s paused=%s" % [wide_screen._leaving, wide_screen._paused])
	wide_host.queue_free()
	await get_tree().process_frame
	# Mobile 21:9 : largeur logique 1120, HUD ancré aux bords réels.
	var ultra_host := Control.new()
	ultra_host.size = Vector2(2520, 1080)
	add_child(ultra_host)
	var ultra_screen := GameScreen.new()
	ultra_host.add_child(ultra_screen)
	ultra_screen.setup({"state": ShipState.create_default(catalog), "renderMode": true})
	ultra_screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var ultra_stage := ultra_screen._stage
	var ultra_info := ultra_screen.debug_render_info()
	var ultra_logical: Array = ultra_info["stageLogical"]
	var ultra_scale: Array = ultra_info["stageScale"]
	_check("mobile 21:9 : stage étendu sans étirement",
		ultra_stage != null
		and is_equal_approx(float(ultra_logical[0]), 2520.0 / 2.25)
		and is_equal_approx(float(ultra_logical[1]), 480.0)
		and is_equal_approx(float(ultra_scale[0]), float(ultra_scale[1]))
		and is_equal_approx(float(ultra_scale[0]), 2.25),
		"%s / %s" % [str(ultra_logical), str(ultra_scale)])
	if ultra_stage != null:
		var ultra_back: Rect2 = ultra_screen.ui.back_rect()
		var ultra_frame := Rect2(ultra_stage.position + ultra_back.position * ultra_stage.scale,
			ultra_back.size * ultra_stage.scale)
		var ultra_screen_rect := Rect2(Vector2.ZERO, Vector2(2520, 1080))
		_check("mobile 21:9 : bouton retour ancré au bord droit",
			ultra_screen_rect.grow(0.01).encloses(ultra_frame)
			and ultra_back.end.x <= float(ultra_logical[0]) - 4.0
			and ultra_back.position.x > 820.0,
			"%s / %s" % [ultra_back, str(ultra_logical)])
		var ultra_ok: Rect2 = ultra_screen.ui.win_ok_rect()
		var ultra_gutter := (float(ultra_logical[0]) - 820.0) * 0.5
		_check("mobile 21:9 : bouton OK centré sur le panneau",
			is_equal_approx(ultra_ok.get_center().x,
				GameUI.WIN_OK_RECT.get_center().x + ultra_gutter),
			str(ultra_ok))
		var ultra_click := InputEventMouseButton.new()
		ultra_click.button_index = MOUSE_BUTTON_LEFT
		ultra_click.pressed = true
		ultra_click.position = ultra_frame.get_center()
		ultra_screen._gui_input(ultra_click)
		_check("mobile 21:9 : clic retour réel",
			ultra_screen._leaving and not ultra_screen._paused,
			"leaving=%s paused=%s" % [ultra_screen._leaving, ultra_screen._paused])
	ultra_host.queue_free()
	await get_tree().process_frame
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_world_resolution() -> void:
	## Le monde doit suivre l'échelle réelle du stage, sans agrandissement : natif
	## en 1080p, 1440p et 4K pour la campagne comme pour la Faille. Le test monte
	## un vrai GameScreen, car `setup()` doit recalculer la taille après avoir
	## appris le mode et la configuration d'affichage.
	_start("résolution du monde")
	var catalog := ModuleCatalog.new()
	var specs := [
		{"name": "campagne 1920 x 1080", "size": Vector2(1920, 1080),
			"farm": false, "world": Vector2i(1920, 1080), "cap": 5.0},
		{"name": "Faille 1920 x 1080", "size": Vector2(1920, 1080),
			"farm": true, "world": Vector2i(1920, 1080), "cap": 5.0},
		{"name": "campagne 2560 x 1440", "size": Vector2(2560, 1440),
			"farm": false, "world": Vector2i(2560, 1440), "cap": 5.0},
		{"name": "Faille 2560 x 1440", "size": Vector2(2560, 1440),
			"farm": true, "world": Vector2i(2560, 1440), "cap": 5.0},
		{"name": "campagne 3840 x 2160", "size": Vector2(3840, 2160),
			"farm": false, "world": Vector2i(3840, 2160), "cap": 5.0},
		{"name": "Faille 3840 x 2160", "size": Vector2(3840, 2160),
			"farm": true, "world": Vector2i(3840, 2160), "cap": 5.0},
		{"name": "campagne mobile 20:9", "size": Vector2(2400, 1080),
			"farm": false, "world": Vector2i(2400, 1080), "cap": 5.0,
			"fill": true, "logical": 2400.0 / 2.25},
		{"name": "Faille mobile 20:9", "size": Vector2(2400, 1080),
			"farm": true, "world": Vector2i(2400, 1080), "cap": 5.0,
			"fill": true, "logical": 2400.0 / 2.25},
		{"name": "campagne mobile 21:9", "size": Vector2(2520, 1080),
			"farm": false, "world": Vector2i(2520, 1080), "cap": 5.0,
			"fill": true, "logical": 2520.0 / 2.25},
		{"name": "Faille mobile 21:9", "size": Vector2(2520, 1080),
			"farm": true, "world": Vector2i(2520, 1080), "cap": 5.0,
			"fill": true, "logical": 2520.0 / 2.25},
	]
	for spec in specs:
		STAGE_LAYOUT.force_fill_width = bool(spec.get("fill", false))
		var host := Control.new()
		host.size = spec["size"]
		add_child(host)
		var screen := GameScreen.new()
		host.add_child(screen)
		var params := {"state": ShipState.create_demo(catalog), "renderMode": true}
		if bool(spec["farm"]):
			params["farm"] = true
			params["farmSeed"] = 12345
		screen.setup(params)
		screen.set_process(false)
		await get_tree().process_frame
		await get_tree().process_frame
		var info := screen.debug_render_info()
		var world: Array = info["worldSize"]
		var world_size := Vector2i(int(world[0]), int(world[1]))
		_check("%s : monde %s" % [spec["name"], spec["world"]],
			world_size == spec["world"], str(world_size))
		_check("%s : plafond %.1f" % [spec["name"], spec["cap"]],
			is_equal_approx(float(info["worldScaleCap"]), float(spec["cap"])),
			str(info["worldScaleCap"]))
		var logical: Array = info["stageLogical"]
		var expected_logical := float(spec.get("logical", 820.0))
		var gutter := maxf(0.0, (expected_logical - 820.0) * 0.5)
		_check("%s : largeur logique %.2f" % [spec["name"], expected_logical],
			is_equal_approx(float(logical[0]), expected_logical)
			and is_equal_approx(float(logical[1]), 480.0)
			and is_equal_approx(float(info["worldGutter"]), gutter)
			and screen.view != null
			and is_equal_approx(screen.view.backdrop_margin, gutter)
			and is_equal_approx(screen.view.position.x, gutter),
			"%s / %s" % [str(logical), str(info["worldGutter"])])
		host.queue_free()
		await get_tree().process_frame
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_wide_panels() -> void:
	## Mobile 20:9 : panneaux de fin, cartes de récompense, extraction Faille et
	## alertes de bord dans le stage étendu (repère décalé du cadre 820).
	_start("panneaux étendus 20:9")
	STAGE_LAYOUT.force_fill_width = true
	var logical := Vector2(2400.0 / 2.25, 480.0)
	var gutter := (logical.x - 820.0) * 0.5
	var wide_save := "user://game_wide_panels_test.json"
	# Campagne : deux cartes de récompense centrées sur le panneau.
	var host := Control.new()
	host.size = Vector2(2400, 1080)
	add_child(host)
	var screen := GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": _default_state(), "renderMode": true, "savePath": wide_save})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller == null:
		_check("écran campagne 20:9 prêt", false, "contrôleur absent")
	else:
		# Joystick fixe dessiné et touché dans le même repère, même avec
		# gouttière 20:9 et repli du HUD dans une zone sûre à encoche.
		screen.controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": false,
			"anchorSlot": 0, "scale": 0.8, "opacity": 1.0, "sensitivity": 1.0})
		screen.set("_forced_safe_local", Rect2(96, 12, 2400 - 192, 1080 - 24))
		screen.call("_layout_stage")
		var drawn_base: Vector2 = screen.call("joystick_base_overlay_position") as Vector2
		var base_stage: Vector2 = screen.call("_to_stage", drawn_base) as Vector2
		var base_playfield: Vector2 = screen.call("_playfield_position", base_stage) as Vector2
		var expected_base := screen.controller.stick_center()
		_check("joystick fixe 20:9 zone sûre : base dessinée sur la zone tactile",
			base_playfield.is_equal_approx(expected_base)
			and screen.controller.inside_fixed_stick_zone(base_playfield),
			"%s / attendu %s" % [base_playfield, expected_base])
		var engaged: bool = screen.call("_begin_pointer", base_stage, true, true)
		_check("joystick fixe 20:9 zone sûre : toucher la base dessinée l'engage",
			engaged and screen.controller.joystick_active
			and screen.controller.joystick_origin.is_equal_approx(expected_base),
			str(screen.controller.joystick_origin))
		screen.call("_end_pointer", base_stage, true)
		screen.set("_forced_safe_local", Rect2())
		screen.call("_layout_stage")
		screen.controller.apply_touch_settings({})
		screen.controller.environment.resources.clear()
		screen.controller.state.win()
		var options: Array = screen.get("_reward_options")
		_check("campagne 20:9 : deux cartes proposées", options.size() == 2, str(options.size()))
		if options.size() == 2:
			var card_left: Rect2 = screen.ui.reward_card_screen_rect(0, 2)
			var card_right: Rect2 = screen.ui.reward_card_screen_rect(1, 2)
			var base_left := GameUI.reward_card_rect(0, 2)
			var base_right := GameUI.reward_card_rect(1, 2)
			_check("campagne 20:9 : cartes décalées avec le panneau",
				is_equal_approx(card_left.position.x, base_left.position.x + gutter)
				and is_equal_approx(card_right.position.x, base_right.position.x + gutter)
				and card_left.position.x >= 0.0 and card_right.end.x <= logical.x,
				"%s / %s" % [card_left, card_right])
			screen._update_ui_hover(card_right.get_center())
			_check("campagne 20:9 : survol carte droite",
				str(screen.get("_ui_hover")) == "reward:1", str(screen.get("_ui_hover")))
			screen._update_ui_hover(card_left.get_center())
			_check("campagne 20:9 : survol carte gauche",
				str(screen.get("_ui_hover")) == "reward:0", str(screen.get("_ui_hover")))
			screen._begin_pointer(card_right.get_center())
			_check("campagne 20:9 : clic carte droite sélectionne sans dépenser",
				not bool(screen.get("_outcome_claimed"))
				and int(screen.ui.reward_selected) == 1
				and screen.controller.ship.source_state.pending_reward.has("crystals"),
				"sélection %d / réclamé %s" % [int(screen.ui.reward_selected),
					str(screen.get("_outcome_claimed"))])
			screen._begin_pointer(screen._win_ok_rect().get_center())
			_check("campagne 20:9 : confirmation réclame la récompense",
				bool(screen.get("_outcome_claimed")), "récompense non réclamée")
	host.queue_free()
	await get_tree().process_frame
	# Faille : extraction, légende, bouton de fin et alertes de bord.
	host = Control.new()
	host.size = Vector2(2400, 1080)
	add_child(host)
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": ShipState.create_demo(catalog), "renderMode": true,
		"savePath": wide_save, "farm": true, "farmSeed": 12345})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller == null or screen.controller.enemies == null \
			or screen.controller.enemies.farm == null:
		_check("écran Faille 20:9 prêt", false, "Faille absente")
	else:
		var farm = screen.controller.enemies.farm
		farm.phase = "active"
		farm.wave = 1
		farm.timer = 60.0
		var back: Rect2 = screen.ui.back_rect()
		var caption: Rect2 = screen.ui.farm_extract_caption_screen_rect()
		_check("Faille 20:9 : légende d'extraction près du bouton",
			caption.position.x >= 0.0 and caption.end.x <= back.position.x
			and not caption.intersects(back) and back.end.x <= logical.x,
			"%s / %s" % [caption, back])
		screen._update_ui_hover(back.get_center())
		_check("Faille 20:9 : survol extraction",
			str(screen.get("_ui_hover")) == "farm_extract", str(screen.get("_ui_hover")))
		screen._begin_pointer(back.get_center())
		_check("Faille 20:9 : premier clic demande confirmation",
			int(screen.get("_farm_confirm_frames")) > 0 and screen.ui.farm_confirm)
		screen._begin_pointer(back.get_center())
		_check("Faille 20:9 : second clic extrait",
			screen.controller.state.is_finished()
			and not screen.controller.farm_result.is_empty(),
			str(screen.controller.farm_result))
		var ok_rect: Rect2 = screen.ui.win_ok_rect()
		var farm_ok := GameUI.farm_ok_rect()
		_check("Faille : bouton OK centré dans le panneau 820x480",
			is_equal_approx(farm_ok.get_center().x,
				GameUI.WIN_PANEL_RECT.get_center().x)
			and GameUI.WIN_PANEL_RECT.encloses(farm_ok),
			"%s / %s" % [farm_ok, GameUI.WIN_PANEL_RECT])
		_check("Faille 20:9 : bouton OK centré dans le panneau",
			is_equal_approx(ok_rect.get_center().x,
				GameUI.WIN_PANEL_RECT.get_center().x + gutter)
			and ok_rect.size.is_equal_approx(farm_ok.size)
			and is_equal_approx(ok_rect.position.x, farm_ok.position.x + gutter),
			"%s / %s" % [ok_rect, GameUI.WIN_PANEL_RECT])
		var farm_canvas := HudDrawRecorder.new()
		screen.ui.set("draw_target", farm_canvas)
		screen.ui.call("_draw")
		screen.ui.set("draw_target", null)
		var drawn_ok := false
		for entry in farm_canvas.rects:
			if (entry["rect"] as Rect2).is_equal_approx(ok_rect):
				drawn_ok = true
				break
		_check("Faille 20:9 : bouton OK dessiné à sa zone cliquable",
			drawn_ok, "%s absent de %d rectangles" % [ok_rect, farm_canvas.rects.size()])
		screen._update_ui_hover(ok_rect.get_center())
		_check("Faille 20:9 : survol bouton de fin",
			str(screen.get("_ui_hover")) == "end", str(screen.get("_ui_hover")))
		screen._begin_pointer(ok_rect.get_center())
		_check("Faille 20:9 : clic bouton de fin quitte",
			bool(screen.get("_leaving")), "sortie non déclenchée")
		# Alertes de bord : fenêtre visible centrée dans le stage étendu.
		var camera: Vector2 = screen.controller.camera
		var profile := {"id": "audit_wide", "bounds": 12.0, "hpBase": 1,
			"role": "alien", "size": 1}
		var above := EnemyAlien.new()
		above.setup_from_profile(profile, camera + Vector2(410, -40), 1)
		screen.controller.enemies.enemies.append(above)
		var alerts := FARM_ALERTS.collect(screen.controller, logical, Vector2(gutter, 0.0))
		var top_entry: Dictionary = alerts["top"]
		var anchor := FARM_ALERTS.alert_anchor("top", top_entry, logical, 120.0)
		var bottom_anchor := FARM_ALERTS.alert_anchor("bottom", top_entry, logical, 120.0, back)
		_check("Faille 20:9 : alerte haute centrée sur le stage",
			int(top_entry["enemies"]) == 1
			and absf(anchor.x - logical.x * 0.5) <= 80.0
			and is_equal_approx(anchor.y, 112.0),
			"%s / %s" % [str(top_entry), str(anchor)])
		_check("Faille 20:9 : alerte basse avant le bouton retour",
			bottom_anchor.x + 60.0 < back.position.x
			and bottom_anchor.x >= logical.x * 0.5 - 180.0,
			"%s / %s" % [str(bottom_anchor), str(back)])
	host.queue_free()
	await get_tree().process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(wide_save + suffix))
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_reward_navigation() -> void:
	## Panneaux de fin : flèches/stick/croix choisissent une carte, Entrée ou A
	## valident ; la souris garde le survol et ne laisse pas un focus clavier.
	_start("navigation des récompenses")
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	var state := _default_state()
	var screen := GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("écran de récompense prêt", screen.controller != null)
	if screen.controller == null:
		host.queue_free()
		await get_tree().process_frame
		_end()
		return
	# B reprend la pause même quand le bouton Continuer a le focus.
	screen.handle_app_pause()
	_check("pause ouverte avec focus sur Continuer",
		bool(screen.get("_paused"))
		and get_viewport().gui_get_focus_owner() == screen.get("_pause_resume"))
	get_viewport().push_input(_nav_joy_button(JOY_BUTTON_B))
	await get_tree().process_frame
	_check("B reprend la pause", not bool(screen.get("_paused"))
		and get_viewport().gui_get_focus_owner() == screen)
	screen.controller.environment.resources.clear()
	screen.controller.state.win()
	var options: Array = screen.get("_reward_options")
	_check("deux cartes proposées", options.size() == 2, str(options.size()))
	if options.size() != 2:
		host.queue_free()
		await get_tree().process_frame
		_end()
		return
	_check("aucun focus clavier avant la saisie",
		str(screen.get("_ui_hover")) == "" and int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_key(KEY_RIGHT, true))
	_check("écho clavier ignoré", int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_key(KEY_RIGHT))
	_check("flèche droite sélectionne la seconde carte",
		int(screen.get("_reward_focus")) == 1 and str(screen.get("_ui_hover")) == "reward:1")
	var second_center := screen.ui.reward_button_center(1, 2)
	var second_button: Rect2 = WIN_PANEL.defaults().slots[1]["button"]
	_check("surbrillance sur le bouton de la seconde carte",
		screen.ui.mouse_position.is_equal_approx(second_center)
		and second_center.is_equal_approx(second_button.get_center())
		and GameUI.reward_button_rect(1, 2) == second_button
		and second_button.has_point(screen.ui.mouse_position)
		and str(screen.get("_ui_hover")) == "reward:1",
		"%s / %s" % [screen.ui.mouse_position, second_center])
	screen._gui_input(_nav_key(KEY_LEFT))
	_check("flèche gauche revient à la première carte", int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 1.0))
	_check("stick droit sélectionne la seconde carte", int(screen.get("_reward_focus")) == 1)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 0.9))
	_check("stick maintenu ne répète pas", int(screen.get("_reward_focus")) == 1)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 0.0))
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, -1.0))
	_check("stick gauche revient à la première carte", int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 0.0))
	var chosen: Dictionary = options[1]
	screen._gui_input(_nav_joy_button(JOY_BUTTON_DPAD_RIGHT))
	_check("croix droite sélectionne la seconde carte", int(screen.get("_reward_focus")) == 1)
	screen._gui_input(_nav_joy_button(JOY_BUTTON_A, false))
	_check("relâchement A sans validation", not bool(screen.get("_outcome_claimed")))
	screen._gui_input(_nav_joy_button(JOY_BUTTON_A))
	_check("A sélectionne la seconde carte et déplace le focus sur CONFIRMER",
		not bool(screen.get("_outcome_claimed"))
		and bool(screen.get("_confirm_focused"))
		and int(screen.ui.reward_selected) == 1
		and str(screen.get("_ui_hover")) == "confirm",
		"focus %s / sélection %d" % [str(screen.get("_ui_hover")),
			int(screen.ui.reward_selected)])
	screen._gui_input(_nav_joy_button(JOY_BUTTON_A))
	_check("A confirme la carte sélectionnée", bool(screen.get("_outcome_claimed")))
	_check("récompense de la seconde carte créditée",
		ProgressRules.is_unlocked(screen.controller.ship.source_state,
			int(chosen["type"]), int(chosen["level"])))
	host.queue_free()
	await get_tree().process_frame
	# Deuxième écran : la souris ne laisse pas de focus clavier et Entrée valide
	# la première carte par défaut.
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	state = _default_state()
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller != null:
		screen.controller.environment.resources.clear()
		screen.controller.state.win()
		var options_default: Array = screen.get("_reward_options")
		if options_default.size() == 2:
			var motion := InputEventMouseMotion.new()
			motion.position = GameUI.reward_card_rect(1, 2).get_center()
			screen._gui_input(motion)
			_check("souris seule : pas de focus clavier",
				int(screen.get("_reward_focus")) == 0
				and str(screen.get("_ui_hover")) == "reward:1")
			var touch := InputEventScreenTouch.new()
			touch.pressed = true
			touch.position = Vector2(20, 20)
			screen._gui_input(touch)
			_check("toucher hors bouton efface la surbrillance",
				int(screen.get("_reward_focus")) == 0
				and str(screen.get("_ui_hover")) == ""
				and screen.ui.mouse_position.is_equal_approx(
					screen._to_stage(Vector2(20, 20))))
			screen._gui_input(_nav_key(KEY_ENTER, true))
			_check("Entrée en écho ignorée", not bool(screen.get("_outcome_claimed")))
			screen._gui_input(_nav_key(KEY_ENTER))
			_check("Entrée sélectionne la première carte et prépare la confirmation",
				not bool(screen.get("_outcome_claimed"))
				and bool(screen.get("_confirm_focused"))
				and int(screen.ui.reward_selected) == 0
				and str(screen.get("_ui_hover")) == "confirm",
				"focus %s" % str(screen.get("_ui_hover")))
			screen._gui_input(_nav_key(KEY_ENTER))
			var first: Dictionary = options_default[0]
			_check("Entrée confirme la première carte par défaut",
				bool(screen.get("_outcome_claimed"))
				and ProgressRules.is_unlocked(screen.controller.ship.source_state,
					int(first["type"]), int(first["level"])))
		else:
			_check("second écran à deux cartes", false, str(options_default.size()))
	else:
		_check("second écran prêt", false)
	host.queue_free()
	await get_tree().process_frame
	# Défaite : le bouton OK unique se valide aussi au joypad.
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	state = _default_state()
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller != null:
		var nav_save := "user://game_nav_focus_test.json"
		screen.set("_save_path", nav_save)
		screen.set("_render_mode", false)
		screen.controller.state.lose("test_navigation")
		await get_tree().process_frame
		_check("défaite : focus rendu au panneau de fin",
			get_viewport().gui_get_focus_owner() == screen)
		screen.set("_render_mode", true)
		screen._gui_input(_nav_joy_button(JOY_BUTTON_A))
		_check("défaite : A valide le bouton OK",
			bool(screen.get("_leaving"))
			and screen.ui.mouse_position.is_equal_approx(GameUI.WIN_OK_RECT.get_center())
			and str(screen.get("_ui_hover")) == "end")
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(nav_save + suffix))
	else:
		_check("écran de défaite prêt", false)
	host.queue_free()
	await get_tree().process_frame
	# B en vol fait la même action qu'Échap.
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	state = _default_state()
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller != null:
		screen.grab_focus()
		get_viewport().push_input(_nav_joy_button(JOY_BUTTON_B))
		_check("B en vol quitte la partie", bool(screen.get("_leaving")))
	else:
		_check("écran de vol prêt", false)
	host.queue_free()
	await get_tree().process_frame
	_end()


func _nav_key(code: int, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	return event


func _nav_joy_button(button: int, pressed: bool = true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _nav_joy_axis(axis: int, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _test_render_golden_metric() -> void:
	## La métrique de la comparaison pixel est le seul endroit où un zéro
	## constant désactiverait la protection sans bruit : on la contrôle ici.
	_start("comparaison pixel des captures")
	var base := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	base.fill(Color8(51, 102, 153, 255))
	var same := base.duplicate() as Image
	_check("images identiques sans écart",
		GAME_GOLDEN._changed_pixels(base, same) == 0)
	var over := base.duplicate() as Image
	over.set_pixel(1, 0, Color8(68, 102, 153, 255))
	_check("écart de 17 détecté",
		GAME_GOLDEN._changed_pixels(base, over) == 1)
	var edge := base.duplicate() as Image
	edge.set_pixel(1, 0, Color8(67, 102, 153, 255))
	_check("écart de 16 ignoré",
		GAME_GOLDEN._changed_pixels(base, edge) == 0)
	var alpha := base.duplicate() as Image
	alpha.set_pixel(0, 0, Color8(51, 102, 153, 128))
	_check("alpha ignoré", GAME_GOLDEN._changed_pixels(base, alpha) == 0)
	_end()


func _test_hd_turret_l1_model() -> void:
	_start("tourelle laser niveau 1 HD")
	var texture := HangarAssets.hd_turret_art_texture(15, 1)
	_check("modèle HD chargé", texture != null)
	if texture == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_art_metrics(15, 1)
	var used: Rect2 = metrics.get("used", Rect2())
	var scale_value := float(metrics.get("scale", 0.0))
	var layer_offset: Vector2 = metrics.get("layerOffset", Vector2.ZERO)
	var visible_width := float(used.size.x) * scale_value
	_check("largeur du modèle calée sur la cellule",
		visible_width >= 59.5 and visible_width <= 60.5, "%.2f px" % visible_width)
	var pivot: Vector2 = metrics.get("pivot", Vector2.ZERO)
	_check("pivot au centre du carter HD",
		absf(pivot.x - 196.0) <= 1.0 and absf(layer_offset.y) < 0.5,
		"pivot %s / offset %s" % [pivot, layer_offset])
	_check("dépassement avant et arrière du canon HD",
		float(metrics.get("muzzle", 0.0)) >= 45.5
		and float(metrics.get("muzzle", 0.0)) <= 46.5
		and float(metrics.get("rear", 0.0)) >= -14.5
		and float(metrics.get("rear", 0.0)) <= -13.5,
		"bouche %.2f / arrière %.2f" % [metrics.get("muzzle", 0.0),
			metrics.get("rear", 0.0)])
	var level1 := catalog.make_module(15, 1)
	var hd_layer: Dictionary = {}
	for value in HangarAssets.module_layers(level1, level1.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			hd_layer = layer
	_check("tourelle HD dans les couches", not hd_layer.is_empty())
	_check("texture HD utilisée par le niveau 1",
		hd_layer.get("texture", null) == texture)
	_check("position de la tourelle HD",
		(hd_layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(layer_offset)
		and (hd_layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
			Vector2.ONE * scale_value),
		"%s / %s" % [hd_layer.get("offset", Vector2.ZERO),
			hd_layer.get("scale", Vector2.ONE)])
	# Le bout du canon est le bord droit des pixels opaques, projeté depuis le
	# pivot. C'est ce point que le feu de bouche et le projectile doivent viser.
	var art_muzzle := layer_offset.x \
		+ (used.end.x - float(texture.get_width()) / 2.0) * scale_value
	var metric_muzzle := float(metrics.get("muzzle", -1.0))
	_check("bouche mesurée sur l'art",
		is_equal_approx(art_muzzle, metric_muzzle),
		"%.2f / %.2f" % [art_muzzle, metric_muzzle])
	# Mesure indépendante : bord droit des pixels réellement visibles, sans
	# réutiliser le rectangle `used` ni l'algorithme des métriques.
	var image := texture.get_image()
	var right_edge := -1
	if image != null:
		for x in range(image.get_width() - 1, -1, -1):
			for y in range(image.get_height()):
				if image.get_pixel(x, y).a > 0.05:
					right_edge = x
					break
			if right_edge >= 0:
				break
	var measured_edge := layer_offset.x \
		+ (float(right_edge) + 0.5 - float(texture.get_width()) / 2.0) * scale_value
	_check("bouche au bord visible indépendant",
		right_edge > 0 and absf(measured_edge - metric_muzzle) <= 0.6,
		"bord %d, %.2f / %.2f" % [right_edge, measured_edge, metric_muzzle])
	var runtime := _runtime_module(level1)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	_check("point de sortie du canon HD",
		is_equal_approx(runtime.gun.shoot_point, metric_muzzle),
		"%.2f" % runtime.gun.shoot_point)
	var muzzle := runtime.gun.muzzle_position()
	_check("bouche au bout du canon HD",
		muzzle.is_equal_approx(Vector2(120, 200 - metric_muzzle)), str(muzzle))
	_check("feu de bouche devant le canon HD",
		runtime.gun.flash_position().is_equal_approx(
			muzzle + Vector2(0, -GameGun.FLASH_OFFSET)),
		str(runtime.gun.flash_position()))
	# Le Laser fournit désormais ses dix niveaux : les cinq PNG 1344 x 756
	# remplacent les canons générés aux niveaux 6 à 10.
	for level in [6, 7, 8, 9, 10]:
		var other := catalog.make_module(15, level)
		var other_texture: Texture2D = null
		for value in HangarAssets.module_layers(other, other.level):
			var layer := value as Dictionary
			if bool(layer.get("weapon", false)):
				other_texture = layer.get("texture", null)
		var hd_texture := HangarAssets.hd_turret_art_texture(15, level)
		var other_metrics := HangarAssets.hd_turret_art_metrics(15, level)
		_check("laser niveau %d HD chargé" % level,
			other_texture != null and other_texture == hd_texture
			and hd_texture != texture,
			"niveau %d / module %s" % [level, "absent" if other == null else "ok"])
		_check("laser niveau %d : chemin fourni" % level,
			HangarAssets.hd_turret_art_path(15, level) \
				== "res://assets/sprites/laser%d.png" % level)
		_check("laser niveau %d : gabarit 60 px et bouche 46 px" % level,
			not other_metrics.is_empty()
			and is_equal_approx(float(other_metrics.get("visibleWidth", 0.0)), 60.0)
			and is_equal_approx(float(other_metrics.get("muzzle", 0.0)), 46.0)
			and float(other_metrics.get("rear", 0.0)) >= -14.5
			and float(other_metrics.get("rear", 0.0)) <= -13.5,
			str(other_metrics))
	var rifle_texture: Texture2D = null
	for value in HangarAssets.module_layers(catalog.make_module(10, 1), 1):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			rifle_texture = layer.get("texture", null)
	var rifle_art := HangarAssets.hd_turret_art_texture(10, 1)
	_check("riffle a son propre art HD",
		rifle_texture != null and rifle_texture != texture and rifle_texture == rifle_art
		and HangarAssets.hd_turret_art_path(10, 1) == "res://assets/sprites/riffle1.png")
	# Les autres armes gardent leur canon généré : la roquette n'utilise pas
	# les PNG fournis au Riffle et au Laser.
	var rocket_texture: Texture2D = null
	for value in HangarAssets.module_layers(catalog.make_module(30, 1), 1):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			rocket_texture = layer.get("texture", null)
	_check("autres armes inchangées",
		rocket_texture != null and rocket_texture != texture)
	# Tir réel : le LASER HD ne reprend pas le pré-roulement de trois pas de
	# Bullet.as. Après le premier pas de simulation, la queue du trait doit
	# tomber sur la bouche du canon ; on la mesure depuis la position et la
	# demi-longueur réelles du projectile, pas depuis une constante de test.
	var state := _default_state()
	state.add_module(15, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser niveau 1 en jeu", laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.angle = -PI / 2.0
		laser.gun.target = controller.objective
		var origin := laser.gun.muzzle_position()
		controller.weapons._shoot(laser)
		_check("tir HD émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile HD créé", projectile != null)
		if projectile != null:
			_check("orientation du tir HD",
				projectile.velocity.is_equal_approx(Vector2(0, -10.0)),
				str(projectile.velocity))
			var half_length := GameProjectile.laser_beam_half_length(
				projectile.scale, projectile.stretch)
			var direction := projectile.velocity.normalized()
			var spawn_tail := projectile.position - direction * half_length
			# La création compense le premier pas : à cet instant la queue est
			# encore un pas en arrière, puis le pas suivant la pose sur la bouche.
			var expected_spawn_tail := origin - direction * projectile.velocity.length()
			_check("pré-avance du trait pour le premier pas",
				spawn_tail.distance_to(expected_spawn_tail) <= 0.1,
				"queue %s / attendu %s" % [spawn_tail, expected_spawn_tail])
			# Le contrôleur simule un pas juste après la création : c'est cet
			# état qui est dessiné à l'écran.
			controller.projectiles.update([], [])
			var tail := projectile.position - direction * half_length
			_check("queue du laser sur la bouche HD",
				tail.distance_to(origin) <= 0.1,
				"queue %s / bouche %s" % [tail, origin])
	# Les niveaux 6 à 10 ne passent plus par ce tir de balle : ils chargent
	# leur canon puis créent un faisceau continu.
	for other_level in [6, 10]:
		var other_module := catalog.make_module(15, other_level)
		var other_laser := _runtime_module(other_module)
		_check("laser niveau %d passe au faisceau chargé" % other_level,
			other_laser.uses_charged_laser()
			and other_laser.charged_laser_beam_frames() > 0)
	_end()


func _test_aliengun_l1_model() -> void:
	## Complète la boucle des cinq niveaux : géométrie de la texture importée
	## (chemin d'export) et tir réel du niveau 1, dont la balle naît sur la
	## bouche du PNG.
	_start("tourelle ALIENGUN niveau 1 HD")
	var module := catalog.make_module(35, 1)
	_check("ALIENGUN niveau 1 : art HD",
		module != null and HangarAssets.uses_hd_turret_art(module))
	if module == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_override_metrics(module)
	var muzzle := float(metrics.get("muzzle", 0.0))
	var runtime := _runtime_module(module)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	var muzzle_position := runtime.gun.muzzle_position()
	_check("ALIENGUN niveau 1 : bouche au bout du canon",
		muzzle_position.is_equal_approx(runtime.position + Vector2(0, -muzzle)),
		str(muzzle_position))
	# Tir réel : l'ALIENGUN tire des balles, pas des traits, et la balle naît
	# sur la bouche mesurée (aucune pré-avance comme pour le Laser HD).
	var state := _default_state()
	state.add_module(35, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var alien := _module_of_type(controller, 35)
	_check("ALIENGUN niveau 1 en jeu", alien != null)
	if alien != null:
		controller.debug_activate_objective()
		controller.objective.position = alien.position + Vector2(0, -120)
		controller.objective.active = true
		alien.current_delay = 0
		alien.current_bullet = 1
		alien.gun.angle = -PI / 2.0
		alien.gun.target = controller.objective
		var origin := alien.gun.muzzle_position()
		controller.weapons._shoot(alien)
		_check("tir ALIENGUN émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile ALIENGUN créé", projectile != null)
		if projectile != null:
			_check("balle ALIENGUN née sur la bouche",
				projectile.position.distance_to(origin) <= 0.6,
				"%s / %s" % [projectile.position, origin])
	_end()


func _test_hd_turret_l2_model() -> void:
	_check_hd_turret_model(2, 378.0, Rect2(66, 22, 1312, 638), 1374.0)


func _test_hd_turret_l3_model() -> void:
	_check_hd_turret_model(3, 397.0, Rect2(97, 25, 1263, 615), 1356.0)


func _test_hd_turret_l4_model() -> void:
	_check_hd_turret_model(4, 365.0, Rect2(65, 26, 1263, 638), 1324.0)


func _test_hd_turret_l5_model() -> void:
	_check_hd_turret_model(5, 366.0, Rect2(65, 49, 1263, 615), 1324.0)


func _test_aliengun_hd_levels() -> void:
	## Les cinq niveaux de l'ALIENGUN ont chacun leur PNG, avec l'empreinte
	## de la famille et un dessin distinct ; les niveaux 6 à 10 gardent le
	## canon généré. Le cas du niveau 1 ajoute l'import et le tir réel.
	_start("ALIENGUN : tourelles HD niveaux 1 à 5")
	var signatures: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		var module := catalog.make_module(35, level)
		var path := "res://assets/sprites/aliengun%d.png" % level
		var art := HangarAssets.hd_turret_art_texture(35, level)
		var metrics := HangarAssets.hd_turret_override_metrics(module)
		var muzzle := float(metrics.get("muzzle", 0.0))
		var rear := float(metrics.get("rear", 0.0))
		var signature := _hd_turret_art_signature(35, level)
		_check("ALIENGUN niveau %d : son PNG" % level,
			module != null and HangarAssets.uses_hd_turret_art(module)
			and art != null and art.get_size() == Vector2(1024, 1024)
			and HangarAssets.hd_turret_art_path(35, level) == path
			and not signature.is_empty() and not signatures.has(signature),
			path)
		signatures.append(signature)
		_check("ALIENGUN niveau %d : bouche et arrière mesurés" % level,
			absf(muzzle - 46.0) <= 0.6 and absf(rear + 14.0) <= 0.6,
			"bouche %.2f / arrière %.2f" % [muzzle, rear])
		_check("ALIENGUN niveau %d : hauteur visible plausible" % level,
			float(metrics.get("visibleHeight", 0.0)) >= 20.0
			and float(metrics.get("visibleHeight", 0.0)) <= 32.0,
			"%.2f px" % metrics.get("visibleHeight", 0.0))
		var layer: Dictionary = {}
		for value in HangarAssets.module_layers(module, module.level):
			if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
				layer = value
				break
		_check("ALIENGUN niveau %d : couche canon" % level,
			layer.get("texture", null) == art
			and (layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(
				metrics.get("layerOffset", Vector2.ZERO))
			and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
				Vector2.ONE * float(metrics.get("scale", 0.0))))
		# Le chemin d'export charge la texture importée (.ctex) : sa géométrie
		# doit rester identique au PNG source, sinon la bouche bouge du build.
		var imported := load(path) as Texture2D
		_check("ALIENGUN niveau %d : texture importée" % level, imported != null)
		if imported != null:
			var imported_metrics := HangarAssets._hd_turret_metrics(
				imported, 60.0, -1.0, false)
			_check("ALIENGUN niveau %d : géométrie de l'import" % level,
				imported_metrics.get("used") == metrics.get("used")
				and absf(float(imported_metrics.get("muzzle", 0.0)) - muzzle) <= 0.05,
				"%s / bouche %s" % [imported_metrics.get("used"),
					imported_metrics.get("muzzle")])
		var runtime := _runtime_module(module)
		runtime.gun.angle = -PI / 2.0
		_check("ALIENGUN niveau %d : point de sortie sur la bouche" % level,
			is_equal_approx(runtime.gun.shoot_point, muzzle),
			"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle])
	for other_level in [6, 10]:
		var other := catalog.make_module(35, other_level)
		_check("ALIENGUN niveau %d conserve le canon généré" % other_level,
			other != null and not HangarAssets.uses_hd_turret_art(other))
	_end()


func _test_rifle_hd_shot() -> void:
	## Le Riffle a ses cinq tourelles HD (riffle1..5.png) et tire des balles :
	## sa bouche doit être celle du PNG et le projectile doit partir de ce
	## point, sans le pré-roulement de trait du Laser.
	_start("riffle : bouche HD en jeu")
	var rifle := catalog.make_module(10, 1)
	_check("riffle niveau 1 HD",
		rifle != null and HangarAssets.uses_hd_turret_art(rifle))
	var metrics := HangarAssets.hd_turret_override_metrics(rifle)
	var expected_muzzle := float(metrics.get("muzzle", 0.0))
	_check("bouche HD mesurée pour le riffle",
		expected_muzzle >= 45.0 and expected_muzzle <= 46.5)
	var state := _default_state()
	state.add_module(10, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var in_game := _module_of_type(controller, 10)
	_check("riffle niveau 1 en jeu", in_game != null)
	if in_game != null:
		_check("point de sortie du riffle sur la bouche HD",
			is_equal_approx(in_game.gun.shoot_point, expected_muzzle),
			"%.2f / %.2f" % [in_game.gun.shoot_point, expected_muzzle])
		controller.debug_activate_objective()
		controller.objective.position = in_game.position + Vector2(0, -120)
		controller.objective.active = true
		in_game.current_delay = 0
		in_game.gun.angle = -PI / 2.0
		in_game.gun.target = controller.objective
		var origin := in_game.gun.muzzle_position()
		controller.weapons._shoot(in_game)
		_check("tir du riffle HD émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile du riffle HD créé", projectile != null)
		if projectile != null:
			_check("projectile du riffle au bout du canon HD",
				projectile.position.distance_to(origin) <= 0.1,
				"%s / %s" % [projectile.position, origin])
			_check("orientation du tir du riffle HD",
				projectile.velocity.is_equal_approx(Vector2(0, -5.0)),
				str(projectile.velocity))
	_end()


func _test_rifle_hd_levels() -> void:
	## Les niveaux 1 à 5 ont chacun leur PNG Riffle ; chaque tourelle doit
	## garder la même empreinte que celle du Laser (bouche et arrière), avec
	## son propre art.
	_start("riffle : tourelles HD niveaux 1 à 5")
	var rifle_signatures: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		var rifle := catalog.make_module(10, level)
		var metrics := HangarAssets.hd_turret_override_metrics(rifle)
		var muzzle := float(metrics.get("muzzle", 0.0))
		var rear := float(metrics.get("rear", 0.0))
		var rifle_art := HangarAssets.hd_turret_art_texture(10, level)
		var rifle_signature := _hd_turret_art_signature(10, level)
		var laser_art := HangarAssets.hd_turret_art_texture(15, level)
		var rifle_size := rifle_art.get_size() if rifle_art != null else Vector2.ZERO
		var rifle_layer_texture: Texture2D = null
		for value in HangarAssets.module_layers(rifle, rifle.level):
			if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
				rifle_layer_texture = (value as Dictionary).get("texture", null)
		_check("riffle niveau %d : son PNG riffle%d.png" % [level, level],
			rifle != null and HangarAssets.uses_hd_turret_art(rifle)
			and rifle_size == Vector2(1024, 1024) and rifle_art != laser_art
			and rifle_layer_texture == rifle_art
			and HangarAssets.hd_turret_art_path(10, level)
				== "res://assets/sprites/riffle%d.png" % level
			and not rifle_signature.is_empty()
			and not rifle_signatures.has(rifle_signature))
		rifle_signatures.append(rifle_signature)
		_check("riffle niveau %d : bouche et arrière mesurés" % level,
			muzzle >= 45.0 and muzzle <= 46.5
			and rear >= -14.5 and rear <= -13.5,
			"bouche %.2f / arrière %.2f" % [muzzle, rear])
		var runtime := _runtime_module(rifle)
		runtime.gun.angle = -PI / 2.0
		_check("riffle niveau %d : point de sortie sur la bouche" % level,
			is_equal_approx(runtime.gun.shoot_point, muzzle),
			"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle])
	_end()


func _check_hd_turret_model(level: int, pivot_x: float, expected_used: Rect2,
		solid_min_x: float) -> void:
	## Contrôles communs aux tourelles HD du Laser (niveaux 2 à 5) : art,
	## géométrie, couche, bouche indépendante, texture importée, tir réel et
	## non-régression des autres niveaux. Le niveau 1 a son propre cas, plus
	## détaillé (pivot et pré-avance historiques).
	var label := "niveau %d" % level
	_start("tourelle laser %s" % label)
	var texture := HangarAssets.hd_turret_art_texture(15, level)
	_check("modèle du %s chargé" % label, texture != null)
	if texture == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_art_metrics(15, level)
	var used: Rect2 = metrics.get("used", Rect2())
	var scale_value := float(metrics.get("scale", 0.0))
	var layer_offset: Vector2 = metrics.get("layerOffset", Vector2.ZERO)
	var visible_height := float(used.size.y) * scale_value
	_check("hauteur visible du modèle du %s" % label,
		visible_height >= 29.0 and visible_height <= 31.0,
		"%.2f px" % visible_height)
	_check("bornes de l'art du %s" % label,
		absf(used.position.x - expected_used.position.x) <= 0.5
		and absf(used.position.y - expected_used.position.y) <= 0.5
		and absf(used.size.x - expected_used.size.x) <= 0.5
		and absf(used.size.y - expected_used.size.y) <= 0.5,
		"%s / attendu %s" % [used, expected_used])
	var pivot: Vector2 = metrics.get("pivot", Vector2.ZERO)
	_check("pivot au centre du carter du %s" % label,
		absf(pivot.x - pivot_x) <= 1.0 and absf(layer_offset.y) < 2.0,
		"pivot %s / offset %s" % [pivot, layer_offset])
	var muzzle_metric := float(metrics.get("muzzle", 0.0))
	_check("empreinte du canon du %s" % label,
		muzzle_metric >= 45.0 and muzzle_metric <= 46.5
		and float(metrics.get("rear", 0.0)) >= -15.0
		and float(metrics.get("rear", 0.0)) <= -13.5,
		"bouche %.2f / arrière %.2f" % [muzzle_metric,
			metrics.get("rear", 0.0)])
	var level_module := catalog.make_module(15, level)
	var weapon_layer: Dictionary = {}
	for value in HangarAssets.module_layers(level_module, level_module.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			weapon_layer = layer
	_check("tourelle du %s dans les couches" % label, not weapon_layer.is_empty())
	_check("texture du %s utilisée dans la couche" % label,
		weapon_layer.get("texture", null) == texture)
	_check("position de la tourelle du %s" % label,
		(weapon_layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(layer_offset)
		and (weapon_layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
			Vector2.ONE * scale_value),
		"%s / %s" % [weapon_layer.get("offset", Vector2.ZERO),
			weapon_layer.get("scale", Vector2.ONE)])
	# Mesure indépendante de la bouche : dernier bord droit portant au moins
	# 8 pixels franchement opaques, sans réutiliser `_dense_used_rect`.
	var image := texture.get_image()
	var solid_right := -1
	if image != null:
		for x in range(image.get_width() - 1, -1, -1):
			var opaque := 0
			for y in range(image.get_height()):
				if image.get_pixel(x, y).a > 0.5:
					opaque += 1
			if opaque >= 8:
				solid_right = x
				break
	var measured_edge := layer_offset.x \
		+ (float(solid_right) + 0.5 - float(texture.get_width()) / 2.0) * scale_value
	_check("bouche au bord visible indépendant du %s" % label,
		solid_right >= solid_min_x and absf(measured_edge - muzzle_metric) <= 0.6,
		"bord %d, %.2f / %.2f" % [solid_right, measured_edge, muzzle_metric])
	# Chemin export : `load()` renvoie la texture importée, pas le PNG source.
	var imported := load("res://assets/sprites/laserniveau%d.png" % level) as Texture2D
	_check("texture importée du %s chargée" % label, imported != null)
	if imported != null:
		var imported_metrics := HangarAssets._hd_turret_metrics(
			imported, 60.0, pivot_x, true)
		var expected: Rect2i = metrics["used"]
		_check("bornes identiques via la texture importée du %s" % label,
			imported_metrics.get("used") == expected,
			"%s / %s" % [imported_metrics.get("used"), expected])
	var runtime := _runtime_module(level_module)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	_check("point de sortie du canon du %s" % label,
		is_equal_approx(runtime.gun.shoot_point, muzzle_metric),
		"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle_metric])
	var muzzle := runtime.gun.muzzle_position()
	_check("bouche au bout du canon du %s" % label,
		muzzle.is_equal_approx(Vector2(120, 200 - muzzle_metric)), str(muzzle))
	# Tir réel : la queue du trait tombe sur la bouche après le premier pas.
	var state := _default_state()
	state.add_module(15, level, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser %s en jeu" % label, laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.angle = -PI / 2.0
		laser.gun.target = controller.objective
		var origin := laser.gun.muzzle_position()
		controller.weapons._shoot(laser)
		_check("tir du %s émis" % label, controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile du %s créé" % label, projectile != null)
		if projectile != null:
			var half_length := GameProjectile.laser_beam_half_length(
				projectile.scale, projectile.stretch)
			var direction := projectile.velocity.normalized()
			controller.projectiles.update([], [])
			var tail := projectile.position - direction * half_length
			_check("queue du laser du %s sur la bouche" % label,
				tail.distance_to(origin) <= 0.1,
				"queue %s / bouche %s" % [tail, origin])
	# Les cinq niveaux fournis ont chacun leur image (comparaison de contenu,
	# pas d'identité d'objet), et le niveau 6 garde le canon généré.
	var signatures: Array[String] = []
	var arts_ok := true
	for other in [1, 2, 3, 4, 5]:
		var signature := _hd_turret_art_signature(15, other)
		if signature.is_empty() or signatures.has(signature):
			arts_ok = false
		signatures.append(signature)
	_check("les cinq tourelles ont chacune leur image", arts_ok)
	var generated_texture := _hd_turret_weapon_texture(6)
	_check("niveau 6 garde son canon généré",
		generated_texture != null
		and not signatures.has(_texture_signature(generated_texture)))
	_end()


func _hd_turret_weapon_texture(level: int) -> Texture2D:
	for value in HangarAssets.module_layers(catalog.make_module(15, level), level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			return layer.get("texture", null)
	return null


func _hd_turret_art_signature(type_id: int, level: int) -> String:
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_art_hashes.has(key):
		return _hd_turret_art_hashes[key] as String
	var signature := _texture_signature(
		HangarAssets.hd_turret_art_texture(type_id, level))
	_hd_turret_art_hashes[key] = signature
	return signature


func _test_multiple_levels_and_configs() -> void:
	_start("plusieurs niveaux et configurations")
	var states := [_default_state(), _demo_state(), _catalog_state()]
	var levels := [0, 30, 127]
	var expected_weapons := [0, 5, 9]
	var index := 0
	for state in states:
		for level_x in levels:
			var controller := _controller(state, int(level_x))
			_check("niveau %d config %d chargé" % [level_x, index],
				controller.state.is_playing())
			_check("dimensions niveau %d" % level_x,
				controller.level.terrain.width > 0 and controller.level.terrain.height > 0)
			_check("armes config %d" % index,
				controller.weapons.modules.size() == expected_weapons[index],
				str(controller.weapons.modules.size()))
			_check("objectif positionné",
				controller.objective.position == controller.level.lair_position())
			_check("vaisseau dans le monde",
				controller.ship.position.x > 0 and controller.ship.position.y > 0)
		index += 1
	_end()
