extends "res://scripts/game/game_world_env_tests.gd"
## Variété des fonds et environnements de niveau.

func _test_background_variety() -> void:
	_start("variété des fonds et du terrain")
	_check("huit ambiances de secteur", TILESETS.ZONE_PALETTES.size() == 8,
		str(TILESETS.ZONE_PALETTES.size()))
	var accents: Dictionary = {}
	var terrains: Dictionary = {}
	for palette_value in TILESETS.ZONE_PALETTES:
		var palette := palette_value as Dictionary
		var accent := palette.get("accent", Color.BLACK) as Color
		accents[accent.to_html()] = true
		var terrain_color := palette.get("terrain", Color.BLACK) as Color
		terrains[terrain_color.to_html()] = true
	_check("ambiances de couleurs distinctes",
		accents.size() == 8 and terrains.size() == 8,
		"%d accents" % accents.size())
	_check("ambiance par tranche de 16 niveaux",
		TILESETS.zone_index(0) == 0 and TILESETS.zone_index(15) == 0
		and TILESETS.zone_index(16) == 1 and TILESETS.zone_index(127) == 7
		and (TILESETS.zone_palette(0)["accent"] as Color)
			!= (TILESETS.zone_palette(16)["accent"] as Color))
	var second_ok := true
	for level_value in range(128):
		if HangarAssets.nebula_index(GAME_VIEW.accent_nebula_key(level_value)) \
				== HangarAssets.nebula_index(level_value):
			second_ok = false
	_check("nébuleuse secondaire différente de la principale", second_ok)
	var deterministic := true
	var uniform_ok := true
	for level_value in [0, 15, 16, 47, 48, 95, 112, 127]:
		var expected := TILESETS.zone_palette(level_value)["terrain"] as Color
		var first: Color = GAME_VIEW.terrain_tint(level_value)
		var again: Color = GAME_VIEW.terrain_tint(level_value)
		if first != expected or first != again:
			deterministic = false
		if first.r > 0.999 and first.g > 0.999 and first.b > 0.999:
			uniform_ok = false
	_check("terrain : teinte stable et unie par secteur",
		deterministic and uniform_ok)
	var single_ok := true
	for zone_index in range(TILESETS.ZONE_PALETTES.size()):
		var zone_tint := GAME_VIEW.terrain_tint(zone_index * TILESETS.ZONE_LEVELS)
		for offset in range(TILESETS.ZONE_LEVELS):
			if GAME_VIEW.terrain_tint(
					zone_index * TILESETS.ZONE_LEVELS + offset) != zone_tint:
				single_ok = false
	_check("terrain : une seule couleur pour tout le secteur", single_ok)
	var zone_a: Color = GAME_VIEW.terrain_tint(0)
	var zone_b: Color = GAME_VIEW.terrain_tint(16)
	_check("terrain : couleur différente selon le secteur", zone_a != zone_b)
	var readable_ok := true
	for palette_value in TILESETS.ZONE_PALETTES:
		var tint := (palette_value as Dictionary).get("terrain", Color.BLACK) as Color
		if tint.get_luminance() < 0.35 or tint.get_luminance() > 0.92:
			readable_ok = false
	_check("terrain : teintes lisibles et bornées", readable_ok)
	var pure_tint: Color = GAME_VIEW.terrain_tint(32)
	_check("terrain : couleur pleine sans contour ajouté",
		pure_tint.a == 1.0 and pure_tint != Color.WHITE
		and pure_tint != Color.BLACK)
	var probe_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	probe_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	probe_image.set_pixel(0, 0, Color(1.0, 0.0, 0.0, 1.0))
	probe_image.set_pixel(1, 0, Color(0.35, 0.08, 0.08, 1.0))
	probe_image.set_pixel(0, 1, Color(0.0, 1.0, 0.0, 0.0))
	var probe_texture := ImageTexture.create_from_image(probe_image)
	var view := GAME_VIEW.new()
	var varied := view._variation_atlas(probe_texture)
	var varied_again := view._variation_atlas(probe_texture)
	var neutral_atlas := false
	var alpha_atlas := false
	if varied != null:
		var result := varied.get_image()
		if result != null and not result.is_empty():
			var bright := result.get_pixel(0, 0)
			var dark := result.get_pixel(1, 0)
			var clear := result.get_pixel(0, 1)
			neutral_atlas = is_equal_approx(bright.r, bright.g) \
				and is_equal_approx(bright.g, bright.b) \
				and bright.r > dark.r and bright.r > 0.6 and dark.r > 0.05
			alpha_atlas = clear.a < 0.01 and bright.a > 0.99 \
				and is_equal_approx(clear.r, clear.g) \
				and is_equal_approx(clear.g, clear.b)
	_check("atlas de variation : luminance neutre", neutral_atlas)
	_check("atlas de variation : alpha gardé et cache",
		alpha_atlas and varied != null and varied == varied_again)
	view.free()
	var pulse_values: Dictionary = {}
	var pulse_ok := true
	for frame_value in range(0, 240, 15):
		var pulse_value := GAME_VIEW.sparkle_alpha(frame_value, 0.7, 0.09)
		if pulse_value < 0.0 or pulse_value > 1.0:
			pulse_ok = false
		pulse_values[snappedf(pulse_value, 0.001)] = true
	_check("animations : pulsation bornée et variée",
		pulse_ok and pulse_values.size() >= 6
		and GAME_VIEW.sparkle_alpha(42, 0.7, 0.09)
			== GAME_VIEW.sparkle_alpha(42, 0.7, 0.09),
		"%d valeurs" % pulse_values.size())
	_check("animations : alerte coque et carburant",
		GAME_VIEW.danger_strength(1.0, 1.0) == 0.0
		and GAME_VIEW.danger_strength(0.5, 1.0) > 0.0
		and GAME_VIEW.danger_strength(1.0, 0.1) > 0.0
		and GAME_VIEW.danger_strength(0.0, 1.0) == 1.0
		and GAME_VIEW.danger_strength(1.0, 0.0)
			< GAME_VIEW.danger_strength(0.0, 1.0))
	_end()


func _test_level_environments() -> void:
	## Environnements de niveau : attribution distincte, télégraphes lisibles,
	## effets de jeu réels et budget visuel mobile borné.
	_start("environnements de niveau")
	var levels := LevelManager.new()
	_check("environnements : 128 niveaux chargés",
		levels.load_data() and int(levels.data.get("count", 0)) == 128,
		levels.error)
	var tutorial_clear := true
	for level_x in range(LevelEnvironment.TUTORIAL_LEVELS):
		if LevelEnvironment.kind_for_level(level_x) != LevelEnvironment.Kind.NONE:
			tutorial_clear = false
	_check("environnements : niveaux 0 à 2 neutres", tutorial_clear)
	var kind_counts := {"asteroids": 0, "turbulence": 0, "gravity": 0}
	var triples_distinct := true
	for level_x in range(LevelEnvironment.TUTORIAL_LEVELS, 128):
		var kind := LevelEnvironment.kind_for_level(level_x)
		var kind_name := LevelEnvironment.kind_name_for(kind)
		kind_counts[kind_name] = int(kind_counts.get(kind_name, 0)) + 1
		if level_x >= LevelEnvironment.TUTORIAL_LEVELS + 2:
			var first := LevelEnvironment.kind_for_level(level_x - 2)
			var second := LevelEnvironment.kind_for_level(level_x - 1)
			if first == second or second == kind or first == kind:
				triples_distinct = false
	_check("environnements : trois types répartis sur 125 niveaux",
		int(kind_counts["asteroids"]) >= 30 and int(kind_counts["turbulence"]) >= 30
		and int(kind_counts["gravity"]) >= 30
		and int(kind_counts["asteroids"]) + int(kind_counts["turbulence"])
			+ int(kind_counts["gravity"]) == 125,
		str(kind_counts))
	_check("environnements : trois niveaux consécutifs distincts",
		triples_distinct)
	var det_a := LevelEnvironment.new()
	det_a.setup(levels.load_level(42))
	var det_b := LevelEnvironment.new()
	det_b.setup(levels.load_level(42))
	_check("environnements : attribution déterministe",
		det_a.kind == det_b.kind
		and det_a.kind == LevelEnvironment.kind_for_level(42)
		and LevelEnvironment.kind_for_level(3) == LevelEnvironment.Kind.ASTEROIDS
		and LevelEnvironment.kind_for_level(4) == LevelEnvironment.Kind.TURBULENCE
		and LevelEnvironment.kind_for_level(5) == LevelEnvironment.Kind.GRAVITY
		and LevelEnvironment.kind_for_level(6) == LevelEnvironment.Kind.ASTEROIDS)

	# Isolation : Faille et tests de boss gardent l'environnement neutre.
	var farm_controller := GameController.new()
	_controllers.append(farm_controller)
	_check("environnements : Faille chargée",
		farm_controller.setup_farm(_default_state(), 999))
	_check("environnements : Faille neutre",
		farm_controller.level_environment.kind == LevelEnvironment.Kind.NONE
		and farm_controller.level_environment.kind_name == "none")
	var disabled_controller := GameController.new()
	disabled_controller.environments_enabled = false
	_controllers.append(disabled_controller)
	_check("environnements : désactivation pour les tests de boss",
		disabled_controller.setup(_default_state(), 5)
		and disabled_controller.level_environment.kind == LevelEnvironment.Kind.NONE)
	var far_environment := LevelEnvironment.new()
	far_environment.setup(levels.load_level(127))
	var near_environment := LevelEnvironment.new()
	near_environment.setup(levels.load_level(3))
	_check("environnements : intensité bornée et croissante",
		near_environment.intensity >= LevelEnvironment.INTENSITY_MIN
		and near_environment.intensity <= LevelEnvironment.INTENSITY_MAX
		and far_environment.intensity > near_environment.intensity
		and far_environment.intensity <= LevelEnvironment.INTENSITY_MAX,
		"%.2f -> %.2f" % [near_environment.intensity,
			far_environment.intensity])

	# Astéroïdes : annonce, entrée, plafond, impact, tir et tir ennemi.
	var rock_controller := _controller(_default_state(), 3)
	var rocks := rock_controller.level_environment
	var env_camera := Vector2(40.0, 400.0)
	_check("astéroïdes : niveau 3 configuré",
		rocks.kind == LevelEnvironment.Kind.ASTEROIDS
		and rocks.kind_name == "asteroids"
		and rocks.asteroid_phase == "wait")
	var telegraph_steps := 0
	var rock_callback := Callable(rock_controller, "damage_ship_module")
	while rocks.asteroid_phase == "wait" and telegraph_steps < 1000:
		rocks.update(rock_controller.ship, env_camera, rock_callback)
		telegraph_steps += 1
	var telegraph_lane := float(rocks.asteroid_telegraph.get("lane_y", 0.0))
	var telegraph_direction := float(rocks.asteroid_telegraph.get("direction", 0.0))
	var expected_wave := int(rocks.asteroid_telegraph.get("count", 0))
	_check("astéroïdes : vague annoncée avant l'entrée",
		rocks.asteroid_phase == "telegraph"
		and telegraph_steps == LevelEnvironment.ASTEROID_FIRST_DELAY
		and expected_wave >= 1
		and telegraph_lane > env_camera.y and telegraph_lane < env_camera.y + 480.0,
		"%d pas, couloir %.0f" % [telegraph_steps, telegraph_lane])
	var entry_steps := 0
	while rocks.asteroids.is_empty() and entry_steps < 300:
		rocks.update(rock_controller.ship, env_camera, rock_callback)
		entry_steps += 1
	var entry_ok := rocks.asteroids.size() == expected_wave and not rocks.asteroids.is_empty()
	for value in rocks.asteroids:
		var rock := value as Dictionary
		if absf((rock["position"] as Vector2).y - telegraph_lane) > 60.0:
			entry_ok = false
		if signf((rock["velocity"] as Vector2).x) != signf(telegraph_direction):
			entry_ok = false
	_check("astéroïdes : entrée par le bord annoncé",
		entry_ok and entry_steps == LevelEnvironment.ASTEROID_TELEGRAPH,
		"%d pas, %d rochers" % [entry_steps, rocks.asteroids.size()])
	_check("astéroïdes : télégraphe retiré après l'entrée",
		rocks.asteroid_telegraph.is_empty()
		and rocks.asteroid_phase == "wait"
		and rocks.asteroid_wave == 1)
	var snapshot := rock_controller.snapshot()
	var snapshot_env: Dictionary = snapshot.get("levelEnvironment", {}) as Dictionary
	_check("environnements : résumé sérialisable",
		str(snapshot_env.get("kind", "")) == "asteroids"
		and int(snapshot_env.get("asteroidSpawned", 0)) == expected_wave)
	var margin_env := LevelEnvironment.new()
	margin_env.setup(levels.load_level(3))
	margin_env.view_margin = 123.0
	margin_env._begin_asteroid_telegraph(env_camera)
	margin_env._spawn_asteroid_wave(env_camera)
	var margin_ok := not margin_env.asteroids.is_empty()
	for value in margin_env.asteroids:
		var margin_rock := value as Dictionary
		var screen_x := (margin_rock["position"] as Vector2).x - env_camera.x
		var margin_radius := float(margin_rock["radius"])
		if signf((margin_rock["velocity"] as Vector2).x) > 0.0:
			margin_ok = margin_ok and screen_x <= -123.0 - margin_radius \
				- LevelEnvironment.ASTEROID_EDGE_MARGIN + 0.01
		else:
			margin_ok = margin_ok and screen_x >= 820.0 + 123.0 + margin_radius \
				+ LevelEnvironment.ASTEROID_EDGE_MARGIN - 0.01
	_check("astéroïdes : départ hors du cadre visible 20:9", margin_ok)
	var cap_env := LevelEnvironment.new()
	cap_env.setup(levels.load_level(3))
	for _index in range(12):
		cap_env._begin_asteroid_telegraph(env_camera)
		cap_env._spawn_asteroid_wave(env_camera)
	_check("astéroïdes : plafond mobile de 8 rochers",
		cap_env.asteroids.size() == LevelEnvironment.MAX_ASTEROIDS
		and LevelEnvironment.MAX_ASTEROIDS <= 8,
		str(cap_env.asteroids.size()))
	var impact_env := LevelEnvironment.new()
	impact_env.setup(levels.load_level(3))
	impact_env._begin_asteroid_telegraph(env_camera)
	impact_env._spawn_asteroid_wave(env_camera)
	impact_env.asteroids.resize(1)
	var impact_ship := _controller(_default_state(), 0).ship
	var impact_module: GameShipModule = null
	for value in impact_ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive:
			impact_module = module
			break
	var impact_ok := false
	var module_hp_before := 0
	if impact_module != null:
		module_hp_before = impact_module.hp
		var impact_rock := impact_env.asteroids[0] as Dictionary
		impact_rock["position"] = impact_module.position
		impact_rock["velocity"] = Vector2.ZERO
		impact_env.update(impact_ship, env_camera,
			Callable(_controllers[_controllers.size() - 1], "damage_ship_module"))
		impact_ok = impact_module.hp < module_hp_before \
			and impact_env.asteroid_hits == 1 \
			and impact_env.asteroids.is_empty() \
			and impact_env.events.size() == 1
	_check("astéroïdes : impact retire des PV au module", impact_ok,
		"%d -> %d" % [module_hp_before,
			impact_module.hp if impact_module != null else 0])
	var shot_env := LevelEnvironment.new()
	shot_env.setup(levels.load_level(3))
	shot_env._begin_asteroid_telegraph(env_camera)
	shot_env._spawn_asteroid_wave(env_camera)
	shot_env.asteroids.resize(1)
	var shot_rock := shot_env.asteroids[0] as Dictionary
	shot_rock["hp"] = 1
	var shot_position := shot_rock["position"] as Vector2
	var shot_system := ProjectileSystem.new()
	var shot_bullet := shot_system.spawn_test_bullet(shot_position - Vector2(10, 0),
		0.0, 4, 0, null)
	shot_bullet.previous_position = shot_position - Vector2(8, 0)
	shot_bullet.position = shot_position
	var shot_effects: Array = []
	shot_env.resolve_projectile_hits(shot_system, shot_effects)
	_check("astéroïdes : un tir allié détruit le rocher",
		shot_env.asteroid_shots == 1 and shot_env.asteroid_destroyed == 1
		and shot_env.asteroids.is_empty() and shot_bullet.finished
		and shot_effects.size() == 1)
	var shot_env_enemy := LevelEnvironment.new()
	shot_env_enemy.setup(levels.load_level(3))
	shot_env_enemy._begin_asteroid_telegraph(env_camera)
	shot_env_enemy._spawn_asteroid_wave(env_camera)
	shot_env_enemy.asteroids.resize(1)
	var enemy_rock := shot_env_enemy.asteroids[0] as Dictionary
	var enemy_rock_position := enemy_rock["position"] as Vector2
	var enemy_system := ProjectileSystem.new()
	var enemy_bullet := enemy_system.spawn_enemy_projectile(enemy_rock_position,
		0.0, 1, 0, null)
	enemy_bullet.previous_position = enemy_rock_position - Vector2(6, 0)
	enemy_bullet.position = enemy_rock_position
	shot_env_enemy.resolve_projectile_hits(enemy_system, [])
	_check("astéroïdes : les tirs ennemis traversent",
		shot_env_enemy.asteroids.size() == 1 and not enemy_bullet.finished
		and shot_env_enemy.asteroid_destroyed == 0)

	# Turbulence : calme, annonce sans poussée, rafale le long du vent.
	var wind_controller := _controller(_default_state(), 4)
	var wind := wind_controller.level_environment
	_check("turbulence : niveau 4 configuré",
		wind.kind == LevelEnvironment.Kind.TURBULENCE
		and wind.kind_name == "turbulence"
		and wind.turbulence_phase == "calm")
	var wind_ship := wind_controller.ship
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	_check("turbulence : calme sans force",
		wind_ship.velocity == Vector2.ZERO and not wind.turbulence_forced)
	var wind_steps := 0
	var wind_callback := Callable(wind_controller, "damage_ship_module")
	while wind.turbulence_phase == "calm" and wind_steps < 600:
		wind.update(wind_ship, env_camera, wind_callback)
		wind_steps += 1
	var warned_direction := wind.turbulence_direction
	_check("turbulence : rafale annoncée avant de pousser",
		wind.turbulence_phase == "warning"
		and wind_steps == LevelEnvironment.TURBULENCE_FIRST_CALM
		and warned_direction.length() > 0.99)
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	_check("turbulence : annonce sans poussée",
		wind_ship.velocity == Vector2.ZERO and not wind.turbulence_forced)
	var warning_steps := 0
	while wind.turbulence_phase == "warning" and warning_steps < 300:
		wind.update(wind_ship, env_camera, wind_callback)
		warning_steps += 1
	_check("turbulence : rafale trois secondes après l'annonce",
		wind.turbulence_phase == "gust"
		and warning_steps == LevelEnvironment.TURBULENCE_TELEGRAPH
		and wind.turbulence_direction.is_equal_approx(warned_direction)
		and wind.turbulence_cycles == 1)
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	var expected_push := warned_direction * (LevelEnvironment.TURBULENCE_FORCE
		* wind.intensity)
	_check("turbulence : poussée lisible le long du vent",
		wind.turbulence_forced and wind_ship.velocity.is_equal_approx(expected_push),
		str(wind_ship.velocity))
	var gust_steps := 0
	while wind.turbulence_phase == "gust" and gust_steps < 300:
		wind.update(wind_ship, env_camera, wind_callback)
		gust_steps += 1
	_check("turbulence : retour au calme",
		wind.turbulence_phase == "calm"
		and gust_steps == LevelEnvironment.TURBULENCE_GUST
		and wind.turbulence_cycles == 1)
	var wind_step_controller := _controller(_default_state(), 4)
	wind_step_controller.set_input({})
	_check("turbulence : compteur initial à zéro",
		wind_step_controller.level_environment.frames == 0)
	wind_step_controller.step()
	_check("turbulence : le pas de jeu avance l'environnement",
		wind_step_controller.level_environment.frames == 1)

	# Gravité : deux puits alignés, attraction dans le rayon, nulle dehors.
	var grav_controller := _controller(_default_state(), 5)
	var grav := grav_controller.level_environment
	_check("gravité : niveau 5 configuré",
		grav.kind == LevelEnvironment.Kind.GRAVITY
		and grav.kind_name == "gravity")
	var wells_ok := grav.gravity_wells.size() == LevelEnvironment.GRAVITY_WELL_COUNT
	for value in grav.gravity_wells:
		var well := value as Dictionary
		var well_position := well["position"] as Vector2
		if absf(well_position.x - grav.world_center_x) > 0.1:
			wells_ok = false
		if float(well["radius"]) != LevelEnvironment.GRAVITY_RADIUS:
			wells_ok = false
		if well_position.y <= 0.0 or well_position.y >= grav.world_size.y:
			wells_ok = false
	_check("gravité : deux puits alignés dans le couloir central", wells_ok)
	var first_well := grav.gravity_wells[0] as Dictionary
	var well_center := first_well["position"] as Vector2
	var grav_ship := grav_controller.ship
	grav_ship.position = well_center + Vector2(LevelEnvironment.GRAVITY_RADIUS * 0.5, 0.0)
	grav_ship.update_module_positions()
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	var expected_pull := (well_center - grav_ship.position).normalized() \
		* (LevelEnvironment.GRAVITY_FORCE * grav.intensity)
	_check("gravité : attraction constante vers le puits",
		grav.gravity_in_field and grav.gravity_field_index == 0
		and grav_ship.velocity.is_equal_approx(expected_pull),
		str(grav_ship.velocity))
	grav_ship.position = well_center \
		+ Vector2(LevelEnvironment.GRAVITY_RADIUS + 30.0, 0.0)
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	_check("gravité : nulle hors du rayon",
		not grav.gravity_in_field and grav_ship.velocity == Vector2.ZERO)
	grav_ship.position = well_center
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	_check("gravité : centre du puits actif sans force nulle",
		grav.gravity_in_field and grav.gravity_field_index == 0
		and grav_ship.velocity == Vector2.ZERO)
	grav_ship.position = well_center + Vector2(LevelEnvironment.GRAVITY_RADIUS * 0.5, 0.0)
	grav_ship.update_module_positions()
	grav_ship.velocity = Vector2.ZERO
	grav_controller.set_input({})
	var toward_well := (well_center - grav_ship.position).normalized()
	grav_controller.step()
	_check("gravité : le pas de jeu attire le vaisseau",
		grav_controller.ship.velocity.dot(toward_well) > 0.0)

	# Budget visuel mobile, HUD et libellés EN/FR/RU.
	_check("environnements : repères visibles dans tous les profils",
		GAME_VIEW.environment_cue_visible("low")
		and GAME_VIEW.environment_cue_visible("medium")
		and GAME_VIEW.environment_cue_visible("high"))
	_check("environnements : traînées de rafale bornées",
		GAME_VIEW.environment_streak_count("low")
			<= GAME_VIEW.environment_streak_count("medium")
		and GAME_VIEW.environment_streak_count("medium")
			<= GAME_VIEW.environment_streak_count("high")
		and GAME_VIEW.environment_streak_count("low") >= 4
		and GAME_VIEW.environment_streak_count("low")
			< GAME_VIEW.environment_streak_count("high")
		and GAME_VIEW.environment_streak_count("high") <= 12)
	var hud_env := LevelEnvironment.new()
	hud_env.setup(levels.load_level(4))
	var hud_keys_ok := hud_env.hud_visible() \
		and hud_env.name_key() == "UI_ENV_TURBULENCE" \
		and hud_env.intro_key() == "UI_ENV_INTRO_TURBULENCE" \
		and hud_env.intro_visible() \
		and hud_env.hud_status_key() == "UI_ENV_STATUS_CLEAR" \
		and not hud_env.hud_alert()
	hud_env.turbulence_phase = "warning"
	hud_keys_ok = hud_keys_ok and hud_env.hud_alert() \
		and hud_env.hud_status_key() == "UI_ENV_STATUS_GUST_INCOMING"
	hud_env.turbulence_phase = "gust"
	hud_keys_ok = hud_keys_ok and hud_env.hud_status_key() == "UI_ENV_STATUS_GUST_ACTIVE"
	hud_env.frames = LevelEnvironment.INTRO_FRAMES
	hud_keys_ok = hud_keys_ok and not hud_env.intro_visible()
	var hud_rocks := LevelEnvironment.new()
	hud_rocks.setup(levels.load_level(3))
	hud_rocks.asteroid_phase = "wait"
	hud_rocks.asteroids.append({"position": Vector2.ZERO})
	hud_keys_ok = hud_keys_ok and hud_rocks.hud_alert() \
		and hud_rocks.hud_status_key() == "UI_ENV_STATUS_ASTEROIDS_ACTIVE"
	_check("environnements : états du bandeau HUD", hud_keys_ok)
	var localized_keys := [
		"UI_ENV_ASTEROIDS", "UI_ENV_TURBULENCE", "UI_ENV_GRAVITY",
		"UI_ENV_STATUS_CLEAR", "UI_ENV_STATUS_ASTEROIDS_INCOMING",
		"UI_ENV_STATUS_ASTEROIDS_ACTIVE",
		"UI_ENV_STATUS_GUST_INCOMING", "UI_ENV_STATUS_GUST_ACTIVE",
		"UI_ENV_STATUS_PULL", "UI_ENV_INTRO_ASTEROIDS",
		"UI_ENV_INTRO_TURBULENCE", "UI_ENV_INTRO_GRAVITY",
	]
	var font := HangarAssets.font()
	var labels_complete := true
	var labels_bounded := true
	for language in ["default", "fr", "ru"]:
		for key_value in localized_keys:
			var key := str(key_value)
			var text := DataStore.get_text(key, language)
			if text.is_empty():
				labels_complete = false
			var max_width := GAME_HUD_GEOMETRY.ENV_BADGE_TEXT_WIDTH
			var font_size: int = GAME_HUD_GEOMETRY.ENV_BADGE_STATUS_SIZE
			if key in ["UI_ENV_ASTEROIDS", "UI_ENV_TURBULENCE", "UI_ENV_GRAVITY"]:
				font_size = GAME_HUD_GEOMETRY.ENV_BADGE_NAME_SIZE
			elif key.begins_with("UI_ENV_INTRO_"):
				max_width = GAME_HUD_GEOMETRY.ENV_INTRO_WIDTH
				font_size = GAME_HUD_GEOMETRY.ENV_INTRO_MIN_SIZE
			if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
					font_size).x > max_width + 0.01:
				labels_bounded = false
	_check("environnements : libellés EN/FR/RU complets", labels_complete)
	_check("environnements : libellés bornés dans le HUD (3 langues)",
		labels_bounded)
	_end()
