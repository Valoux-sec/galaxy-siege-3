extends "res://scripts/game/game_view_core.gd"


## Décor, terrain, environnement et ressources du monde de jeu.
##
## Hérite de l'état, des constantes et des helpers de `game_view_core.gd`.




func _draw_background() -> void:
	# Le fond parallaxe ne subit pas le décalage du rebase de la Faille.
	var camera := controller.background_camera()
	var level_number := int(controller.state.level_number)
	var palette := PALETTES.zone_palette(level_number)
	var primary_tint: Color = palette["primary"] as Color
	var accent_tint: Color = palette["accent"] as Color
	_draw_space_layer(camera * 0.018, HangarAssets.NEBULA_TILE_SIZE, primary_tint)
	# Deuxième nébuleuse, plus lente et plus large, teintée par l'ambiance du
	# secteur : deux niveaux voisins n'ont plus le même fond même quand ils
	# partagent la même image de base.
	var accent_offset := camera * 0.042 \
		+ Vector2(float(level_number % 7) * 73.0, float(level_number % 5) * 61.0)
	_draw_nebula_layer(_space_accent_texture, accent_offset,
		HangarAssets.NEBULA_TILE_SIZE * 1.35,
		Color(accent_tint.r, accent_tint.g, accent_tint.b, 0.34))
	var detail_level := ambient_detail_level(controller)
	if detail_level >= 1:
		_draw_star_dust(camera, level_number, palette)
	if detail_level >= 2:
		_draw_aurora_bands(camera, palette)
		_draw_background_meteors(camera, level_number, palette)
	_ensure_planets()
	for value in _planets:
		var planet := value as Dictionary
		var base := planet["base"] as Vector2
		var scale_value := float(planet["scale"])
		var size := (planet["size"] as Vector2) * scale_value
		var drift := camera * 0.18
		var position := _wrap_screen(base - drift, size)
		var texture := HangarAssets.texture(int(planet["texture"]))
		if texture != null:
			var tint: Color = planet["tint"]
			_draw_texture_centered(texture, position, 0.0,
				Vector2(scale_value, scale_value), tint)
	# Bande de sol lointaine : `bgGround` est une texture 1 x 1 teintée dans
	# Background/Galaxy. On garde son défilement vertical d'origine, avec la
	# couleur de l'ambiance du secteur.
	var ground_y := fposmod(camera.y * 0.8, 600.0) + 540.0
	if ground_y < 520.0:
		var ground: Color = palette["ground"] as Color
		draw_rect(Rect2(-backdrop_margin, ground_y, _frame_width(),
			480 - ground_y + 40), Color(ground.r, ground.g, ground.b, 0.40))


func _draw_space_layer(offset: Vector2, tile_size: float,
		tint: Color = Color.WHITE) -> void:
	## Fond principal du niveau : une nébuleuse copiée en grille. Les textures
	## sont seamless, donc aucun raccord ne se voit entre les tuiles.
	_ensure_space_texture()
	_draw_nebula_layer(_space_texture, offset, tile_size, tint)


func _draw_nebula_layer(texture: Texture2D, offset: Vector2, tile_size: float,
		tint: Color) -> void:
	if texture == null:
		return
	var phase_x := -fposmod(offset.x, tile_size)
	# La grille de tuiles reste calée sur la même phase dans les marges du
	# décor : aucun raccord visible au bord du cadre 820 x 480.
	var start_x := phase_x + floorf((-backdrop_margin - phase_x) / tile_size) * tile_size
	var start_y := -fposmod(offset.y, tile_size)
	var columns := int(ceil((820.0 + backdrop_margin - start_x) / tile_size)) + 1
	var rows := int(ceil(480.0 / tile_size)) + 1
	for column in range(columns):
		for row in range(rows):
			draw_texture_rect(texture,
				Rect2(start_x + column * tile_size, start_y + row * tile_size,
					tile_size, tile_size), false, tint)


func _draw_star_dust(camera: Vector2, level_number: int, palette: Dictionary) -> void:
	## Poussière d'étoiles colorée propre au niveau, en parallaxe lente. Les
	## positions sont déterministes : un rendu hors écran reste reproductible.
	var star_seed := level_number * 7919 + 1337
	if controller.level != null:
		star_seed = star_seed * 31 + int(controller.level.current.get("seed", 0))
	if _star_dust_seed != star_seed:
		var accent: Color = palette["accent"] as Color
		var light := accent.lerp(Color.WHITE, 0.55)
		var stars: Array = []
		for index in range(26):
			var hash_a := _variety_hash(star_seed + index * 19, index * 7, 5)
			var hash_b := _variety_hash(star_seed + index * 43, index * 13, 11)
			var fraction_x := float(hash_a % 10000) / 10000.0
			var base_y := float(hash_b % 10000) / 10000.0 * 480.0
			var star_alpha := 0.22 + float((hash_a >> 5) % 45) / 100.0
			var radius := 0.7 + float((hash_b >> 4) % 3) * 0.25
			stars.append([fraction_x, base_y, float(index) * 1.7, light,
				star_alpha, radius])
		_star_dust_seed = star_seed
		_star_dust_stars = stars
	var frames := float(controller.state.time_frames)
	var margin := backdrop_margin
	var span_x := 820.0 + margin * 2.0
	var drift_x := frames * 0.012
	var drift_y := frames * 0.025
	var time_base := frames * 0.035
	var scroll_x := camera.x * 0.06
	var scroll_y := camera.y * 0.06
	for value in _star_dust_stars:
		var star := value as Array
		var base_x := float(star[0]) * span_x - margin
		var base_y := float(star[1])
		var x := -margin + fposmod(base_x + margin - scroll_x - drift_x, span_x)
		var y := fposmod(base_y - scroll_y - drift_y, 480.0)
		var pulse := 0.55 + 0.45 * sin(time_base + float(star[2]))
		var light := star[3] as Color
		var alpha_value := float(star[4]) * pulse
		# Même géométrie que `draw_circle(..., antialiased = true)` : disque à
		# 64 segments et couronne de feather, mais le maillage est construit une
		# fois par rayon puis réutilisé avec translation et modulate.
		draw_mesh(_star_dust_mesh(float(star[5])), null,
			Transform2D(0.0, Vector2(x, y)),
			Color(light.r, light.g, light.b, alpha_value))


func _draw_aurora_bands(camera: Vector2, palette: Dictionary) -> void:
	## Rubans translucides lentement ondulants dans la nébuleuse : une touche
	## d'ambiance par secteur, derrière les planètes et le terrain.
	var frames := float(controller.state.time_frames)
	var accent: Color = palette["accent"] as Color
	var primary: Color = palette["primary"] as Color
	var span := 820.0 + backdrop_margin * 2.0
	for band in range(2):
		var color := accent.lerp(primary, 0.22 + 0.15 * float(band))
		var points := PackedVector2Array()
		var phase := frames * 0.006 + float(band) * 1.9
		var base_y := 95.0 + float(band) * 58.0 - camera.y * 0.018
		for step in range(25):
			var x := -backdrop_margin - 20.0 + (span + 40.0) * float(step) / 24.0
			var world_x := x + camera.x * 0.025
			var y := base_y + sin(world_x * 0.0085 + phase) * 22.0 \
				+ sin(world_x * 0.021 - phase * 1.7) * 9.0
			points.append(Vector2(x, y))
		draw_polyline(points,
			Color(color.r, color.g, color.b, 0.055 - 0.015 * float(band)),
			20.0 - float(band) * 8.0, true)


func _draw_background_meteors(camera: Vector2, level_number: int,
		palette: Dictionary) -> void:
	## Étoiles filantes : trois cycles déterministes par niveau, en parallaxe
	## lente dans le fond.
	var frames := float(controller.state.time_frames)
	var accent: Color = palette["accent"] as Color
	var light := accent.lerp(Color.WHITE, 0.65)
	var span := 820.0 + backdrop_margin * 2.0
	for index in range(3):
		var period := 340.0 + float(index) * 137.0
		var seed_base := level_number * 97 + index * 53
		var offset := float((seed_base * 37) % int(period))
		var phase := fposmod(frames + offset, period) / period
		if phase > 0.26:
			continue
		var travel := phase / 0.26
		var hash_a := _variety_hash(seed_base, index, 17)
		var start_x := -backdrop_margin - 80.0 \
			+ float(hash_a % 1000) / 1000.0 * (span * 0.55)
		var start_y := 20.0 + float((hash_a >> 7) % 1000) / 1000.0 * 170.0
		var angle := 0.24 + float(index) * 0.07
		var direction := Vector2(cos(angle), sin(angle))
		var travel_distance := 170.0 + float(index) * 50.0
		var head := Vector2(start_x, start_y) - camera * 0.03 \
			+ direction * (travel * travel_distance)
		if head.x < -backdrop_margin - 120.0 \
				or head.x > 940.0 + backdrop_margin or head.y > 520.0:
			continue
		var fade := sin(PI * travel)
		var tail_len := 46.0 + travel * 30.0
		draw_line(head - direction * tail_len, head,
			Color(accent.r, accent.g, accent.b, 0.22 * fade), 3.5, true)
		draw_line(head - direction * (tail_len * 0.55), head,
			Color(light.r, light.g, light.b, 0.65 * fade), 1.8, true)
		draw_line(head - direction * (tail_len * 0.28), head,
			Color(1.0, 1.0, 1.0, 0.85 * fade), 0.9, true)
		draw_circle(head, 4.8, Color(accent.r, accent.g, accent.b, 0.16 * fade),
			true, -1.0, true)
		draw_circle(head, 2.2 + 0.8 * fade,
			Color(light.r, light.g, light.b, 0.9 * fade), true, -1.0, true)


func _draw_danger_vignette() -> void:
	## Voile d'alerte sur les bords de l'écran : rouge quand la coque est
	## abîmée, ambre quand le carburant manque. Il pulse avec les frames de jeu.
	if controller == null or controller.ship == null or controller.state == null:
		return
	if not controller.state.is_playing():
		return
	var total_max := 0.0
	var total_hp := 0.0
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null:
			continue
		total_max += float(module.max_hp)
		if module.alive:
			total_hp += float(maxi(0, module.hp))
	var hull_ratio := total_hp / maxf(1.0, total_max)
	var fuel_ratio := _player_fuel_ratio()
	var strength := danger_strength(hull_ratio, fuel_ratio)
	if strength <= 0.01:
		return
	var hull_risk := clampf((0.55 - hull_ratio) / 0.55, 0.0, 1.0)
	var fuel_risk := clampf((0.25 - fuel_ratio) / 0.25, 0.0, 1.0) * 0.75
	var base_color := Color(1.0, 0.16, 0.14) if hull_risk >= fuel_risk \
		else Color(1.0, 0.62, 0.12)
	var pulse := 0.68 + 0.32 * sin(float(controller.state.time_frames) * 0.16)
	var left := -backdrop_margin
	var full_width := _frame_width()
	for band in range(3):
		var thickness := 12.0 + float(band) * 14.0
		var alpha_value := strength * pulse * (0.22 - float(band) * 0.06)
		var color := Color(base_color.r, base_color.g, base_color.b, alpha_value)
		draw_rect(Rect2(left, 0.0, full_width, thickness), color, true)
		draw_rect(Rect2(left, 480.0 - thickness, full_width, thickness), color, true)
		var side := thickness * 0.62
		draw_rect(Rect2(left, 0.0, side, 480.0), color, true)
		draw_rect(Rect2(left + full_width - side, 0.0, side, 480.0), color, true)


func _draw_environment() -> void:
	if controller == null or controller.level_environment == null:
		return
	var env: LevelEnvironment = controller.level_environment
	# Le décor connaît sa marge 20:9 : les rochers naissent hors de la zone
	# réellement visible et les repères couvrent les marges.
	env.view_margin = backdrop_margin
	if env.kind == LevelEnvironment.Kind.NONE:
		return
	var quality := str(controller.effects_quality)
	if quality.is_empty():
		quality = "low" if controller.reduced_effects else "high"
	if not environment_cue_visible(quality):
		return
	var detail := ambient_detail_level(controller)
	match env.kind:
		LevelEnvironment.Kind.ASTEROIDS:
			_draw_asteroid_telegraph(env)
			_draw_asteroids(env, detail)
		LevelEnvironment.Kind.TURBULENCE:
			_draw_turbulence(env, detail)
		LevelEnvironment.Kind.GRAVITY:
			_draw_gravity_wells(env, detail)


func _draw_asteroid_telegraph(env: LevelEnvironment) -> void:
	## Annonce d'une vague : ligne de couloir pointillée et balise pulsée sur
	## le bord d'où les rochers vont entrer. Toujours dessinée, quel que soit
	## le profil graphique.
	if env.asteroid_phase != "telegraph" or env.asteroid_telegraph.is_empty():
		return
	var info := env.asteroid_telegraph
	var lane_y := float(info.get("lane_y", controller.camera.y + 240.0)) \
		- controller.camera.y
	if lane_y < -20.0 or lane_y > 500.0:
		return
	var direction := float(info.get("direction", 1.0))
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.28)
	var warn := Color(1.0, 0.56, 0.24)
	var guide_alpha := 0.14 + 0.10 * pulse
	var x := -backdrop_margin + 12.0
	var right := 820.0 + backdrop_margin - 12.0
	while x < right:
		draw_line(Vector2(x, lane_y), Vector2(minf(x + 22.0, right), lane_y),
			Color(warn.r, warn.g, warn.b, guide_alpha), 1.2, true)
		x += 46.0
	var left_edge := -backdrop_margin + 4.0
	var right_edge := 820.0 + backdrop_margin - 14.0
	var edge_x := left_edge if direction > 0.0 else right_edge
	draw_rect(Rect2(edge_x, lane_y - 38.0, 10.0, 76.0),
		Color(1.0, 0.5, 0.2, 0.30 + 0.35 * pulse), true)
	draw_rect(Rect2(edge_x, lane_y - 38.0, 10.0, 76.0),
		Color(1.0, 0.72, 0.4, 0.9), false, 1.0)
	var chevron_x := (left_edge + 18.0) if direction > 0.0 \
		else (right_edge - 8.0)
	for index in range(2):
		var base := Vector2(chevron_x + direction * float(index) * 13.0, lane_y)
		var tip := base + Vector2(direction * 9.0, 0.0)
		var arrow_color := Color(1.0, 0.76, 0.42, 0.5 + 0.4 * pulse)
		draw_line(base + Vector2(0.0, -10.0), tip, arrow_color, 2.2, true)
		draw_line(base + Vector2(0.0, 10.0), tip, arrow_color, 2.2, true)


func _draw_asteroids(env: LevelEnvironment, detail: int) -> void:
	for value in env.asteroids:
		var rock := value as Dictionary
		var screen := (rock["position"] as Vector2) - controller.camera
		var radius := float(rock["radius"])
		if screen.x < -60.0 - backdrop_margin \
				or screen.x > 880.0 + backdrop_margin \
				or screen.y < -60.0 or screen.y > 540.0:
			continue
		var rotation := float(rock["rotation"])
		var shape_index := int(rock["shape"])
		var points := _asteroid_polygon(screen, radius, rotation, shape_index)
		draw_colored_polygon(points, ASTEROID_FILL)
		if detail >= 1:
			var facet := _asteroid_polygon(screen
				+ Vector2(-radius * 0.18, -radius * 0.14), radius * 0.52,
				rotation + 0.5, shape_index + 2)
			draw_colored_polygon(facet, ASTEROID_FACET)
		draw_polyline(_closed_polyline(points), ASTEROID_OUTLINE, 1.6, true)
		if detail >= 2:
			var crater := _asteroid_polygon(screen
				+ Vector2(radius * 0.28, radius * 0.18), radius * 0.16, rotation,
				shape_index)
			draw_colored_polygon(crater, ASTEROID_CRATER)


func _draw_turbulence(env: LevelEnvironment, detail: int) -> void:
	## Rafale : quatre flèches pendant l'annonce, puis traînées courtes
	## (5 à 12 selon le profil) qui défilent dans le sens du vent. Aucun voile
	## plein écran : les projectiles restent lisibles.
	if env.turbulence_phase != "warning" and env.turbulence_phase != "gust":
		return
	var direction := env.turbulence_direction
	if direction.length_squared() < 0.01:
		return
	var perp := Vector2(-direction.y, direction.x)
	var active := env.turbulence_phase == "gust"
	var frames := float(controller.state.time_frames)
	if not active:
		var arrow_color := Color(0.66, 0.93, 1.0, 0.5)
		var origin_center := Vector2(410.0, 240.0) - direction * 150.0
		for index in range(4):
			var origin := origin_center + perp * (float(index) - 1.5) * 86.0
			var tip := origin + direction * 70.0
			draw_line(origin, tip, arrow_color, 2.4, true)
			draw_line(tip, tip - direction * 16.0 + perp * 9.0, arrow_color,
				2.4, true)
			draw_line(tip, tip - direction * 16.0 - perp * 9.0, arrow_color,
				2.4, true)
		return
	var quality := str(controller.effects_quality)
	if quality.is_empty():
		quality = "low" if controller.reduced_effects else "high"
	var count := environment_streak_count(quality)
	var base_color := Color(0.55, 0.9, 1.0)
	var span := 820.0 + backdrop_margin * 2.0
	var streak_edge := 120.0
	for index in range(count):
		var hash_a := _variety_hash(index * 37 + 11, 3, 17)
		var hash_b := _variety_hash(index * 53 + 7, 19, 29)
		var speed := 7.0 + float(index % 3) * 2.5
		var travel := fposmod(float(index) * 61.0 + frames * speed,
			span + streak_edge * 2.0)
		var lateral := (float(hash_a % 1000) / 1000.0 - 0.5) * 520.0
		var center := Vector2(410.0, 240.0) + perp * lateral \
			+ direction * (travel - (span * 0.5 + streak_edge))
		var half_length := 14.0 + float(hash_b % 12)
		var alpha := 0.24 + float(hash_a % 24) * 0.004
		draw_line(center - direction * half_length,
			center + direction * half_length,
			Color(base_color.r, base_color.g, base_color.b, alpha), 1.6, true)
		if detail >= 1:
			draw_line(center - direction * half_length,
				center + direction * (half_length - 7.0),
				Color(0.86, 0.97, 1.0, alpha + 0.16), 1.2, true)


func _draw_gravity_wells(env: LevelEnvironment, detail: int) -> void:
	## Puits gravitationnels : anneaux concentriques et cœur en losange. En
	## profil faible, deux anneaux et le cœur restent visibles ; les flèches
	## d'attraction et l'anneau interne s'ajoutent au-dessus.
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.08)
	for index in range(env.gravity_wells.size()):
		var well := env.gravity_wells[index] as Dictionary
		var screen := (well["position"] as Vector2) - controller.camera
		var radius := float(well["radius"])
		if screen.x < -radius - 20.0 - backdrop_margin \
				or screen.x > 840.0 + radius + backdrop_margin \
				or screen.y < -radius - 20.0 or screen.y > 500.0 + radius:
			continue
		var active := env.gravity_in_field and env.gravity_field_index == index
		var base := Color(0.62, 0.48, 1.0)
		var alpha := (0.42 if active else 0.24) + 0.10 * pulse
		draw_arc(screen, radius, 0.0, TAU, 48,
			Color(base.r, base.g, base.b, alpha), 2.0 if active else 1.5, true)
		draw_arc(screen, radius * 0.62, 0.0, TAU, 36,
			Color(base.r, base.g, base.b, alpha * 0.75), 1.2, true)
		if detail >= 1:
			draw_arc(screen, radius * 0.31, 0.0, TAU, 28,
				Color(base.r, base.g, base.b, alpha * 0.65), 1.0, true)
		var core := radius * 0.08 + 2.5 * pulse
		draw_colored_polygon(PackedVector2Array([
			screen + Vector2(0.0, -core), screen + Vector2(core, 0.0),
			screen + Vector2(0.0, core), screen + Vector2(-core, 0.0)]),
			Color(0.88, 0.8, 1.0, 0.94))
		if active and detail >= 1:
			for tick in range(4):
				var angle := TAU * float(tick) / 4.0 + frames * 0.01
				var direction := Vector2(cos(angle), sin(angle))
				var tail := screen + direction * radius * 0.92
				var tip := screen + direction * radius * 0.76
				var side := Vector2(-direction.y, direction.x) * 5.0
				var pull_color := Color(0.84, 0.74, 1.0, 0.55)
				draw_line(tail, tip, pull_color, 1.6, true)
				draw_line(tip, tip + direction * 8.0 + side, pull_color, 1.5, true)
				draw_line(tip, tip + direction * 8.0 - side, pull_color, 1.5, true)


func _draw_resources(held_only := false) -> void:
	## Deux passes : les ressources libres sous la pince, les ressources tenues
	## au-dessus. Un Taker porte sa cible comme un enfant ; l'objet tenu doit
	## donc rester visible entre les mâchoires, pas disparaître derrière elles.
	## La première passe mémorise les rares ressources tenues : la seconde ne
	## relit pas toute la liste du niveau.
	var camera := controller.camera
	if held_only:
		for value in _held_resources_cache:
			var held := value as ResourceNode
			if held == null:
				continue
			var held_screen := held.position - camera
			if held_screen.x < -50 - backdrop_margin or held_screen.y < -50 \
					or held_screen.x > 870 + backdrop_margin or held_screen.y > 530:
				continue
			var held_texture := HangarAssets.texture(ResourceNode.texture_id(held.kind))
			if held_texture == null:
				continue
			var held_scale := ResourceNode.draw_scale(held.kind)
			_draw_texture_centered(held_texture, held_screen, 0.0,
				Vector2(held_scale, held_scale), Color(1, 1, 1, 0.92))
		_held_resources_cache.clear()
		return
	_held_resources_cache.clear()
	var frames := float(controller.state.time_frames)
	var level_number := int(controller.state.level_number)
	if level_number != _resource_glow_level:
		_resource_glow_level = level_number
		_resource_glow_color = PALETTES.zone_palette(level_number)["accent"] as Color
	var glow_color := _resource_glow_color
	for value in controller.environment.resources:
		var node := value as ResourceNode
		if node == null:
			continue
		if node.state == "tractor":
			_held_resources_cache.append(node)
			continue
		# Une ressource tenue ne flotte pas : le cristal doit rester fixé dans
		# les mâchoires pendant toute la rentrée, sans oscillation verticale.
		var world := node.position + ResourceNode.bob_offset(node.bob_phase)
		var screen := world - camera
		if screen.x < -50 - backdrop_margin or screen.y < -50 \
				or screen.x > 870 + backdrop_margin or screen.y > 530:
			continue
		var texture := HangarAssets.texture(ResourceNode.texture_id(node.kind))
		if texture == null:
			continue
		var scale_value := ResourceNode.draw_scale(node.kind)
		# Halo et éclats en orbite : les ressources flottantes respirent.
		var pulse := sparkle_alpha(controller.state.time_frames,
			node.bob_phase, 0.09)
		draw_circle(screen, 16.0 + 2.0 * pulse,
			Color(glow_color.r, glow_color.g, glow_color.b,
				0.10 + 0.06 * pulse), true, -1.0, true)
		draw_arc(screen, 14.0 + 3.0 * pulse, 0.0, TAU, 20,
			Color(glow_color.r, glow_color.g, glow_color.b,
				0.20 + 0.16 * pulse), 1.2, true)
		for spark_index in range(2):
			var angle := frames * 0.05 + node.bob_phase \
				+ float(spark_index) * PI
			var orbit := Vector2.RIGHT.rotated(angle) \
				* (15.5 + 2.5 * sin(frames * 0.07 + float(spark_index)))
			var sparkle := 0.5 + 0.5 * sin(frames * 0.11
				+ float(spark_index) * 2.1 + node.bob_phase)
			var sparkle_at := screen + orbit
			draw_circle(sparkle_at, 1.4,
				Color(1.0, 1.0, 0.92, 0.35 + 0.5 * sparkle),
				true, -1.0, true)
			draw_line(sparkle_at - Vector2(2.6, 0.0),
				sparkle_at + Vector2(2.6, 0.0),
				Color(1.0, 0.98, 0.85, 0.28 * sparkle), 1.0, true)
			draw_line(sparkle_at - Vector2(0.0, 2.6),
				sparkle_at + Vector2(0.0, 2.6),
				Color(1.0, 0.98, 0.85, 0.28 * sparkle), 1.0, true)
		_draw_texture_centered(texture, screen, 0.0,
			Vector2(scale_value, scale_value), Color(1, 1, 1, 0.92))


func _draw_objective() -> void:
	var target := controller.objective
	if target == null or target.hp <= 0:
		# Cœur détruit : plus de sprite ni d'anneaux, seules restent les
		# explosions de la séquence de destruction.
		return
	var screen := target.position - controller.camera
	if screen.x < -120 - backdrop_margin or screen.y < -120 \
			or screen.x > 940 + backdrop_margin or screen.y > 600:
		return
	var boss_pulse := controller.enemies.boss.heart_pulse if controller.enemies != null else 1.0
	var pulse := boss_pulse * (1.0 + sin(float(controller.state.time_frames) * 0.1) * 0.04)
	var alpha := 0.95 if target.activated else 0.48
	var scale_value := pulse * (1.0 if target.activated else 0.75)
	if target.activated:
		var frames_now := float(controller.state.time_frames)
		for ring in range(2):
			var ring_phase := fposmod(frames_now * 0.012 + float(ring) * 0.5, 1.0)
			var ring_radius := 24.0 + ring_phase * 36.0
			draw_arc(screen, ring_radius, 0.0, TAU, 28,
				Color(1.0, 0.42, 0.3, 0.30 * (1.0 - ring_phase)),
				1.8, true)
	for texture_id in [117, 118]:
		var texture := HangarAssets.texture(texture_id)
		if texture == null:
			continue
		var frame := 0
		if controller.state.is_playing():
			var frames_data := DataStore.get_texture(texture_id)
			var sprite := frames_data.get("sprite", {}) as Dictionary
			var frames := maxi(1, int(sprite.get("frames", 1)))
			frame = int(controller.state.time_frames / 8) % frames
		var selected := HangarAssets.texture(texture_id, frame)
		_draw_texture_centered(selected if selected != null else texture, screen, 0.0,
			Vector2(scale_value, scale_value), Color(1, 1, 1, alpha))
