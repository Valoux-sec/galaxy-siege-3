class_name EnemyRenderer
extends Node
## Captures de référence de l'étape 5 (820 x 480).
##
## Lancer : godot --path . -- --render-enemies=docs/renders/enemies
## Chaque scène force des positions et des seeds fixes ; les PNG sont
## accompagnés d'un instantané JSON des vagues, ennemis et de la base.

var output_dir := "docs/renders/enemies"
var _viewport: SubViewport
var _captures: Array = []
var _failures := 0


func _ready() -> void:
	_run()


func _run() -> void:
	output_dir = App.absolute_path(App.enemy_output)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[EnemyRender] dossier impossible : %s (%s)" %
			[output_dir, error_string(mkdir_error)])
		get_tree().quit(2)
		return
	var catalog := ModuleCatalog.new()
	if not catalog.loaded:
		push_error("[EnemyRender] catalogue illisible : %s" % catalog.error)
		get_tree().quit(2)
		return
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(App.STAGE_SIZE)
	_viewport.transparent_bg = false
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	await _capture_sizes(catalog)
	await _capture_wave(catalog)
	await _capture_spy(catalog)
	await _capture_boss(catalog, 0, "boss-niveau0")
	await _capture_boss(catalog, 4, "boss-niveau4")
	await _capture_boss(catalog, 30, "boss-niveau30")
	await _capture_boss(catalog, 127, "boss-niveau127")
	await _capture_beam(catalog)
	await _capture_ray(catalog)
	await _capture_shield_rays(catalog)
	await _capture_destruction(catalog)

	var report := {
		"ok": _failures == 0,
		"version": App.VERSION,
		"viewport": [App.STAGE_SIZE.x, App.STAGE_SIZE.y],
		"captures": _captures,
		"failures": _failures,
	}
	var report_path := output_dir.path_join("render-report.json")
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("[EnemyRender] %d capture(s), %d échec(s) -> %s" %
		[_captures.size(), _failures, output_dir])
	get_tree().quit(0 if _failures == 0 else 1)


func _new_screen(state: ShipState, level_x: int = 0) -> GameScreen:
	var screen := GameScreen.new()
	screen.size = Vector2(App.STAGE_SIZE)
	_viewport.add_child(screen)
	screen.setup({
		"state": state,
		"level": level_x,
		"levelY": 0,
		"renderMode": true,
	})
	# Captures contrôlées : on neutralise les déclencheurs de vague pour que
	# les ennemis présents soient exactement ceux placés par la scène.
	screen.controller.enemies.waves.local_waves.clear()
	screen.controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	return screen


func _dispose(screen: GameScreen) -> void:
	_viewport.remove_child(screen)
	screen.queue_free()


func _center(screen: GameScreen, offset := Vector2(0, 450)) -> void:
	screen.controller.debug_place_ship(screen.controller.level.lair_position() + offset)


func _capture_sizes(catalog: ModuleCatalog) -> void:
	var screen := _new_screen(ShipState.create_demo(catalog))
	_center(screen, Vector2(0, 360))
	var camera := screen.controller.camera
	var db := screen.controller.enemies.database
	for item in [
		["alien_small", Vector2(250, 190)],
		["alien_middle", Vector2(390, 205)],
		["alien_big", Vector2(560, 225)],
	]:
		var profile := db.get_profile(str(item[0]))
		var settings := screen.controller.enemies.config.settings_for(
			"small" if item[0] == "alien_small" else
			("middle" if item[0] == "alien_middle" else "big"))
		if settings.is_empty():
			settings = screen.controller.enemies.config.settings_for("small")
		settings["hp"] = 99
		settings["isShoot"] = false
		settings["isCamicadze"] = false
		screen.controller.enemies.spawn_alien(profile, settings,
			camera + (item[1] as Vector2))
	screen.advance_frames(2)
	await _capture(screen, "aliens-sizes", "Alien_L, alien_M et alien_B, bras du grand alien")
	_dispose(screen)


func _capture_wave(catalog: ModuleCatalog) -> void:
	var screen := _new_screen(ShipState.create_demo(catalog))
	_center(screen, Vector2(0, 470))
	var camera := screen.controller.camera
	var db := screen.controller.enemies.database
	var config := screen.controller.enemies.config
	for index in range(10):
		var kind := "small"
		if index % 4 == 0:
			kind = "middle"
		if index % 7 == 0:
			kind = "big"
		var profile_id := "alien_" + ("small" if kind == "small" else
			("middle" if kind == "middle" else "big"))
		var settings := config.settings_for(kind)
		if settings.is_empty():
			settings = config.settings_for("small")
		settings["hp"] = 99
		settings["isShoot"] = false
		settings["isCamicadze"] = false
		screen.controller.enemies.spawn_alien(db.get_profile(profile_id), settings,
			camera + Vector2(110 + (index % 5) * 145, 130 + (index / 5) * 110))
	screen.advance_frames(3)
	await _capture(screen, "wave-formation", "Formation de vague : types et positions reproductibles")
	_dispose(screen)


func _capture_spy(catalog: ModuleCatalog) -> void:
	var screen := _new_screen(ShipState.create_demo(catalog))
	_center(screen, Vector2(0, 400))
	var camera := screen.controller.camera
	var spy := screen.controller.enemies.spawn_spy(camera + Vector2(570, 170))
	spy.phase = 1
	spy.target = screen.controller.enemies.module_targets[0]
	spy.visual_frame = 0
	screen.advance_frames(1)
	await _capture(screen, "spy", "AlienSpy en phase d'approche, tête 188 et corps 186")
	_dispose(screen)


func _capture_boss(catalog: ModuleCatalog, level_x: int, name: String) -> void:
	var screen := _new_screen(ShipState.create_catalog_demo(catalog), level_x)
	_center(screen, Vector2(0, 170))
	screen.controller.debug_activate_boss()
	screen.controller.camera = screen.controller.objective.position - Vector2(375, 40)
	screen.controller.camera_speed = Vector2.ZERO
	# Le panneau d'intro d'environnement masquerait le cœur : la capture
	# montre l'état de combat établi, après l'intro.
	screen.controller.level_environment.frames = LevelEnvironment.INTRO_FRAMES
	screen.advance_frames(6)
	await _capture(screen, name, "Base alien niveau %d : cœur, œufs, tourelles, blocs, parois et faisceaux" % (level_x + 1))
	_dispose(screen)


func _capture_beam(catalog: ModuleCatalog) -> void:
	var screen := _new_screen(ShipState.create_catalog_demo(catalog), 0)
	_center(screen, Vector2(0, 170))
	screen.controller.debug_activate_boss()
	screen.controller.camera = screen.controller.objective.position - Vector2(375, 40)
	screen.controller.camera_speed = Vector2.ZERO
	for _index in range(36):
		screen.controller.enemies.boss.update(_index + 1,
			screen.controller.enemies._context(_index + 1))
	screen.advance_frames(1)
	await _capture(screen, "beams", "AlienBeamer du cœur (variante lair_i_p2)")
	_dispose(screen)


func _capture_ray(catalog: ModuleCatalog) -> void:
	var screen: GameScreen = null
	for level_x in range(4, 60):
		var candidate := _new_screen(ShipState.create_catalog_demo(catalog), level_x)
		if int(candidate.controller.enemies.boss.plan.get("rayCount", 0)) > 0:
			screen = candidate
			break
		_dispose(candidate)
	if screen == null:
		_failures += 1
		return
	_center(screen, Vector2(0, 170))
	screen.controller.debug_activate_boss()
	screen.controller.camera = screen.controller.objective.position - Vector2(375, 40)
	screen.controller.camera_speed = Vector2.ZERO
	var boss := screen.controller.enemies.boss
	boss._update_rays(1)
	for ray_value in boss.rays:
		var ray := ray_value as Dictionary
		ray["firing"] = true
		ray["timer"] = 160
		ray["damageDelay"] = 0
	boss._update_rays(2)
	await _capture(screen, "base-rays", "AlienBaseRay de la variante latérale 4")
	_dispose(screen)


func _capture_shield_rays(catalog: ModuleCatalog) -> void:
	## Bouclier du vaisseau (type 20) et rayons du boss dans le même cadre :
	## les aliens et les tirs du vaisseau restent visibles autour, pour
	## contrôler que les deux apports cohabitent à l'écran.
	var level_x := -1
	for candidate_level in range(4, 60):
		var probe := _new_screen(ShipState.create_default(catalog), candidate_level)
		var has_rays := int(probe.controller.enemies.boss.plan.get("rayCount", 0)) > 0
		_dispose(probe)
		if has_rays:
			level_x = candidate_level
			break
	if level_x < 0:
		push_error("[EnemyRender] aucun niveau avec rayons pour le bouclier")
		_failures += 1
		return
	# `create_demo` porte déjà le bouclier 20 (5, 2) et le laser 15 (3, 2) :
	# le champ de force et les tirs sont donc visibles sans placement manuel.
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state, level_x)
	_center(screen, Vector2(0, 170))
	screen.controller.debug_activate_boss()
	screen.controller.debug_activate_objective()
	screen.controller.camera = screen.controller.objective.position - Vector2(375, 40)
	screen.controller.camera_speed = Vector2.ZERO
	screen.controller.level_environment.frames = LevelEnvironment.INTRO_FRAMES
	var boss := screen.controller.enemies.boss
	boss._update_rays(1)
	for ray_value in boss.rays:
		var ray := ray_value as Dictionary
		ray["firing"] = true
		ray["timer"] = 160
		ray["damageDelay"] = 0
	# Aliens placés explicitement autour du vaisseau : la vague locale est
	# neutralisée en capture, sans eux le cadre n'en montrerait aucun.
	var camera := screen.controller.camera
	var db := screen.controller.enemies.database
	var config := screen.controller.enemies.config
	for item in [
		["alien_small", Vector2(150, 300)],
		["alien_middle", Vector2(620, 300)],
		["alien_small", Vector2(650, 150)],
	]:
		var kind := "middle" if str(item[0]) == "alien_middle" else "small"
		var settings := config.settings_for(kind)
		if settings.is_empty():
			settings = config.settings_for("small")
		settings["hp"] = 99
		settings["isShoot"] = false
		settings["isCamicadze"] = false
		screen.controller.enemies.spawn_alien(db.get_profile(str(item[0])), settings,
			camera + (item[1] as Vector2))
	screen.advance_frames(40)
	boss._update_rays(2)
	await _capture(screen, "shield-rays", "Bouclier type 20 du vaisseau et rayons du boss, aliens et tirs")
	_dispose(screen)


func _capture_destruction(catalog: ModuleCatalog) -> void:
	var screen := _new_screen(ShipState.create_catalog_demo(catalog), 30)
	_center(screen, Vector2(0, 170))
	screen.controller.debug_activate_boss()
	screen.controller.camera = screen.controller.objective.position - Vector2(375, 40)
	screen.controller.camera_speed = Vector2.ZERO
	screen.controller.level_environment.frames = LevelEnvironment.INTRO_FRAMES
	# Capture de la séquence de destruction sans panneau de fin : le cœur est
	# vidé, le boss passe en défaite, les parties mortes produisent leurs
	# explosions et une explosion finale jaillit au centre. L'état reste PLAYING.
	var objective := screen.controller.objective
	objective.take_damage(objective.hp)
	screen.controller.enemies.boss._defeat()
	objective.active = false
	screen.controller.enemies._cleanup_dead(screen.controller.state.time_frames)
	var effects := screen.controller.projectiles.effects
	effects.append(GameEffect.create_explosion(objective.position, 1.15))
	for _step in range(4):
		for effect_value in effects:
			var effect := effect_value as GameEffect
			if effect != null and not effect.finished:
				effect.update()
	await _capture(screen, "boss-destruction", "Destruction du cœur, explosions et parties détruites")
	_dispose(screen)


func _capture(screen: GameScreen, name: String, description: String) -> void:
	for _index in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("[EnemyRender] image vide : %s" % name)
		_failures += 1
		return
	var path := output_dir.path_join("%s.png" % name)
	var save_error := image.save_png(path)
	if save_error != OK:
		push_error("[EnemyRender] écriture impossible : %s (%s)" %
			[path, error_string(save_error)])
		_failures += 1
		return
	var snapshot := screen.controller.snapshot()
	_captures.append({
		"name": name,
		"file": path.get_file(),
		"description": description,
		"level": screen.controller.state.level_number,
		"phase": screen.controller.state.phase_name(),
		"image": [image.get_width(), image.get_height()],
		"camera": snapshot.get("camera", []),
		"enemies": snapshot.get("enemies", {}),
		"objective": snapshot.get("objective", {}),
	})
	print("[EnemyRender] %s -> %s" % [name, path])
