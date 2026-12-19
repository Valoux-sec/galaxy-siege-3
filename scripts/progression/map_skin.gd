## Dessin de la carte (`mapScene`) : aucune état dedans.
##
## Méthodes statiques recevant le `Control` à dessiner et les valeurs d'état.
## `selected_node` / `described_node` sont calculés par l'overlay (ils
## dépendent de la sélection) et passés en paramètre.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/progression/map_geometry.gd")
const PALETTES := preload("res://scripts/generators/palettes.gd")
const MAP_MODEL := preload("res://scripts/progression/map_model.gd")
## Marge de culling : au-delà du stage, aucun décor, lien ou planète (texte et
## halo compris) ne peut atteindre la zone visible. Sans ce filtre, la carte
## dessinait les 640 planètes et tous les liens à chaque image. 260 px couvre
## la demi-longueur maximale d'un lien étiré (≈ 250 px mesurés).
const CULL_MARGIN := 260.0
## Fonds de carte : une nébuleuse principale et une nébuleuse d'accent par
## secteur, en fondu aux frontières des tranches de 16 niveaux.
const MAP_BG_TILE := 576.0
const MAP_BG_ACCENT_TILE := 760.0
const MAP_BG_PRIMARY_ALPHA := 0.36
const MAP_BG_ACCENT_ALPHA := 0.28
const MAP_BG_WASH_ALPHA := 0.14
const MAP_BG_SOURCE_MAX := 1024
const MAP_BG_STAR_COUNT := 52
const MAP_BG_SHOOTING_PERIOD := 7.0
const MAP_BG_SHOOTING_WINDOW := 0.12
static var _nebula_cache: Dictionary = {}


static func _map_hash(first: int, second: int) -> int:
	var value := (first * 73856093) ^ (second * 19349663)
	return absi(value)


static func map_star_twinkle(pulse_time: float, index: int,
		speed: float = 1.4) -> float:
	## Scintillement d'étoile de carte entre 0 et 1, piloté par le temps de
	## l'overlay pour une animation reproductible.
	return 0.5 + 0.5 * sin(maxf(pulse_time, 0.0) * speed + float(index) * 1.7)


static func shooting_star_state(pulse_time: float, index: int) -> Dictionary:
	## État d'une étoile filante de carte : active pendant une courte fenêtre
	## de chaque cycle, puis absente. Déterministe pour les rendus.
	var period := MAP_BG_SHOOTING_PERIOD + float(index) * 3.5
	var phase := fposmod(maxf(pulse_time, 0.0) + float(index) * 2.7 + 1.3,
		period) / period
	var active := phase < MAP_BG_SHOOTING_WINDOW
	return {
		"active": active,
		"progress": clampf(phase / MAP_BG_SHOOTING_WINDOW, 0.0, 1.0) if active else 1.0,
		"cycle": phase,
	}


static func _offscreen(center: Vector2,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> bool:
	return center.x < -CULL_MARGIN or center.y < -CULL_MARGIN \
		or center.x > stage_size.x + CULL_MARGIN or center.y > stage_size.y + CULL_MARGIN


static func draw(overlay: Control, model: Dictionary, state: ShipState,
		view_offset: Vector2, hover_key: String, mouse_position: Vector2,
		mouse_inside: bool, pulse_time: float,
		selected_node_data: Dictionary, described_node_data: Dictionary,
		center_offset: Vector2 = Vector2.ZERO,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		button_rects: Dictionary = {},
		focus_button: String = "") -> void:
	## Point d'entrée unique appelé par `MapOverlay._draw()`.
	_draw_background(overlay, view_offset, center_offset, stage_size, pulse_time)
	_draw_decorations(overlay, model, view_offset, center_offset, stage_size)
	_draw_links(overlay, model, view_offset, center_offset, stage_size, pulse_time)
	_draw_nodes(overlay, model, view_offset, pulse_time, center_offset, stage_size)
	_draw_focus(overlay, selected_node_data, view_offset, center_offset, pulse_time)
	_draw_description(overlay, described_node_data)
	_draw_buttons(overlay, state, view_offset, mouse_position, mouse_inside,
		selected_node_data, button_rects, focus_button)


static func background_level_at(view_offset: Vector2, center_offset: Vector2,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> float:
	## Niveau (0..127) placé au centre de l'écran : le fond de la carte suit
	## ainsi le défilement continu, sans dépendre de la planète sélectionnée.
	var map_x := stage_size.x * 0.5 - view_offset.x - center_offset.x \
		- MAP_MODEL.CENTER.x
	return clampf(map_x / MAP_MODEL.X_STEP, 0.0,
		float(MAP_MODEL.TOTAL_LEVELS - 1))


static func background_state_at(level_position: float) -> Dictionary:
	## Ambiance du secteur sous le centre de l'écran, avec un fondu entre deux
	## secteurs voisins pour éviter un saut de couleur pendant le glissement.
	var max_zone := PALETTES.ZONE_PALETTES.size() - 1
	var zone_pos := clampf(level_position, 0.0,
		float(MAP_MODEL.TOTAL_LEVELS - 1)) / float(PALETTES.ZONE_LEVELS)
	var base_zone := int(floor(zone_pos))
	var zone_a := clampi(base_zone, 0, max_zone)
	var zone_b := clampi(zone_a + 1, 0, max_zone)
	var blend := smoothstep(0.0, 1.0, zone_pos - float(base_zone))
	var palette_a := PALETTES.zone_palette(zone_a * PALETTES.ZONE_LEVELS)
	var palette_b := PALETTES.zone_palette(zone_b * PALETTES.ZONE_LEVELS)
	return {
		"levelPosition": level_position,
		"zoneA": zone_a,
		"zoneB": zone_b,
		"blend": blend,
		"nebulaA": zone_a * 3 + 1,
		"nebulaB": zone_b * 3 + 1,
		"accentNebulaA": zone_a * 3 + 6,
		"accentNebulaB": zone_b * 3 + 6,
		"primaryA": palette_a["primary"],
		"primaryB": palette_b["primary"],
		"accentA": palette_a["accent"],
		"accentB": palette_b["accent"],
	}


static func _nebula_texture(key: int) -> Texture2D:
	if _nebula_cache.has(key):
		return _nebula_cache[key] as Texture2D
	var source := HangarAssets.nebula_art(key)
	var texture: Texture2D = null
	if source != null:
		var image := source.get_image()
		if image != null and not image.is_empty():
			image = image.duplicate()
			if image.is_compressed():
				image.decompress()
			if image.get_width() > MAP_BG_SOURCE_MAX:
				var ratio := float(MAP_BG_SOURCE_MAX) / float(image.get_width())
				image.resize(MAP_BG_SOURCE_MAX,
					maxi(1, roundi(float(image.get_height()) * ratio)),
					Image.INTERPOLATE_LANCZOS)
			if not image.has_mipmaps():
				image.generate_mipmaps()
			texture = ImageTexture.create_from_image(image)
	_nebula_cache[key] = texture
	return texture


static func _draw_nebula_tiles(overlay: Control, key: int, offset: Vector2,
		tile_size: float, stage_size: Vector2, tint: Color, alpha: float) -> void:
	if alpha <= 0.004:
		return
	var texture := _nebula_texture(key)
	if texture == null:
		return
	var color := Color(tint.r, tint.g, tint.b, alpha)
	var start_x := -fposmod(offset.x, tile_size)
	var start_y := -fposmod(offset.y, tile_size)
	var columns := maxi(1, int(ceil((stage_size.x - start_x) / tile_size)))
	var rows := maxi(1, int(ceil((stage_size.y - start_y) / tile_size)))
	for column in range(columns):
		for row in range(rows):
			overlay.draw_texture_rect(texture,
				Rect2(start_x + column * tile_size, start_y + row * tile_size,
					tile_size, tile_size), false, color)


static func _draw_background(overlay: Control, view_offset: Vector2,
		center_offset: Vector2 = Vector2.ZERO,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		pulse_time: float = 0.0) -> void:
	var level_position := background_level_at(view_offset, center_offset, stage_size)
	var state := background_state_at(level_position)
	var blend := float(state["blend"])
	var alpha_a := 1.0 - blend
	# Voile de couleur du secteur : marque la différence d'ambiance même
	# quand la nébuleuse sous-jacente garde la même image sombre.
	var wash_a := state["accentA"] as Color
	var wash_b := state["accentB"] as Color
	overlay.draw_rect(Rect2(Vector2.ZERO, stage_size),
		Color(wash_a.r, wash_a.g, wash_a.b, MAP_BG_WASH_ALPHA * alpha_a))
	overlay.draw_rect(Rect2(Vector2.ZERO, stage_size),
		Color(wash_b.r, wash_b.g, wash_b.b, MAP_BG_WASH_ALPHA * blend))
	var default_offset := view_offset * 0.045 \
		+ Vector2(pulse_time * 5.0, sin(pulse_time * 0.25) * 9.0)
	_draw_nebula_tiles(overlay, int(state["nebulaA"]), default_offset,
		MAP_BG_TILE, stage_size, state["primaryA"] as Color,
		MAP_BG_PRIMARY_ALPHA * alpha_a)
	_draw_nebula_tiles(overlay, int(state["nebulaB"]), default_offset,
		MAP_BG_TILE, stage_size, state["primaryB"] as Color,
		MAP_BG_PRIMARY_ALPHA * blend)
	var accent_offset := view_offset * 0.028 + Vector2(137.0, 61.0) \
		+ Vector2(-pulse_time * 3.0, pulse_time * 2.4 + cos(pulse_time * 0.2) * 7.0)
	_draw_nebula_tiles(overlay, int(state["accentNebulaA"]), accent_offset,
		MAP_BG_ACCENT_TILE, stage_size, state["accentA"] as Color,
		MAP_BG_ACCENT_ALPHA * alpha_a)
	_draw_nebula_tiles(overlay, int(state["accentNebulaB"]), accent_offset,
		MAP_BG_ACCENT_TILE, stage_size, state["accentB"] as Color,
		MAP_BG_ACCENT_ALPHA * blend)
	_draw_twinkling_stars(overlay, view_offset, center_offset, stage_size,
		state, pulse_time)
	_draw_shooting_stars(overlay, view_offset, stage_size, state, pulse_time)


static func _draw_twinkling_stars(overlay: Control, view_offset: Vector2,
		center_offset: Vector2, stage_size: Vector2, state: Dictionary,
		pulse_time: float) -> void:
	## Étoiles de fond en parallaxe : elles dérivent lentement et scintillent.
	var accent := (state["accentA"] as Color).lerp(state["accentB"] as Color,
		float(state["blend"]))
	var light := accent.lerp(Color.WHITE, 0.72)
	var span_x := stage_size.x + 40.0
	var span_y := stage_size.y + 40.0
	for index in range(MAP_BG_STAR_COUNT):
		var hash_a := _map_hash(index + 11, index * 7 + 3)
		var depth := 0.06 + float(hash_a % 100) / 100.0 * 0.12
		var base_x := float((hash_a >> 7) % 10000) / 10000.0 * span_x
		var base_y := float((hash_a >> 13) % 10000) / 10000.0 * 480.0
		var x := fposmod(base_x - view_offset.x * depth
			- center_offset.x * 0.35 + pulse_time * (2.0 + depth * 18.0) - 20.0,
			span_x) - 20.0
		var y := fposmod(base_y - view_offset.y * depth
			+ pulse_time * (0.6 + depth * 4.0) - 20.0, span_y) - 20.0
		var speed := 0.9 + float((hash_a >> 3) % 100) / 100.0 * 2.0
		var twinkle := map_star_twinkle(pulse_time, index, speed)
		var radius := 0.5 + float((hash_a >> 21) % 3) * 0.35
		var alpha_value := clampf((0.20 + depth * 1.8) * (0.3 + 0.7 * twinkle),
			0.0, 0.9)
		overlay.draw_circle(Vector2(x, y), radius,
			Color(light.r, light.g, light.b, alpha_value), true, -1.0, true)
		if index % 11 == 0 and twinkle > 0.85:
			var arm := radius * 3.2
			overlay.draw_line(Vector2(x - arm, y), Vector2(x + arm, y),
				Color(light.r, light.g, light.b, 0.34), 1.0, true)
			overlay.draw_line(Vector2(x, y - arm), Vector2(x, y + arm),
				Color(light.r, light.g, light.b, 0.34), 1.0, true)


static func _draw_shooting_stars(overlay: Control, view_offset: Vector2,
		stage_size: Vector2, state: Dictionary, pulse_time: float) -> void:
	var accent := (state["accentA"] as Color).lerp(state["accentB"] as Color,
		float(state["blend"]))
	var light := accent.lerp(Color.WHITE, 0.65)
	for index in range(2):
		var streak := shooting_star_state(pulse_time, index)
		if not bool(streak["active"]):
			continue
		var progress := float(streak["progress"])
		var start := Vector2(stage_size.x * (0.35 + 0.3 * float(index))
			- view_offset.x * 0.03, 40.0 + float(index) * 90.0)
		var head := start + Vector2(150.0, 62.0) * progress
		var direction := Vector2(150.0, 62.0).normalized()
		var fade := sin(PI * progress)
		var tail := 38.0 + 22.0 * progress
		overlay.draw_line(head - direction * tail, head,
			Color(accent.r, accent.g, accent.b, 0.24 * fade), 3.0, true)
		overlay.draw_line(head - direction * (tail * 0.55), head,
			Color(light.r, light.g, light.b, 0.68 * fade), 1.6, true)
		overlay.draw_circle(head, 2.4,
			Color(1.0, 1.0, 1.0, 0.9 * fade), true, -1.0, true)


static func _draw_decorations(overlay: Control, model: Dictionary,
		view_offset: Vector2, center_offset: Vector2 = Vector2.ZERO,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
	var texture := HangarAssets.texture(GEOMETRY.DECOR_TEXTURE, 0)
	if texture == null:
		return
	var size := HangarAssets.display_size(texture)
	for value in model.get("decorations", []):
		var item: Dictionary = value
		var center := Vector2(float(item["x"]), float(item["y"])) + view_offset + center_offset
		if _offscreen(center, stage_size):
			continue
		overlay.draw_set_transform(center,
			float(item["rotation"]), Vector2.ONE * float(item["scale"]))
		overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, GEOMETRY.DECOR_ALPHA))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_links(overlay: Control, model: Dictionary,
		view_offset: Vector2, center_offset: Vector2 = Vector2.ZERO,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		pulse_time: float = 0.0) -> void:
	var texture := HangarAssets.texture(GEOMETRY.LINK_TEXTURE, 0)
	if texture == null:
		return
	var size := HangarAssets.display_size(texture)
	for value in model.get("links", []):
		var link: Dictionary = value
		var center := Vector2(float(link["x"]), float(link["y"])) + view_offset + center_offset
		if _offscreen(center, stage_size):
			continue
		var link_scale := float(link["scaleX"])
		var rotation := float(link["rotation"])
		overlay.draw_set_transform(center, rotation, Vector2(link_scale, 1.0))
		overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			GEOMETRY.LINK_COLOR)
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Éclat d'énergie qui parcourt le lien : la route semble vivante.
		var length := size.x * link_scale
		if length > 8.0:
			var level_pos := clampf((float(link["x"]) - MAP_MODEL.CENTER.x)
				/ MAP_MODEL.X_STEP, 0.0, float(MAP_MODEL.TOTAL_LEVELS - 1))
			var spark: Color = PALETTES.zone_palette(int(level_pos))["accent"] as Color
			var along := fposmod(pulse_time * 0.35 + float(link["x"]) * 0.001, 1.0)
			var local := Vector2((along - 0.5) * length, 0.0).rotated(rotation)
			var spark_at := center + local
			var alpha_value := 0.42 + 0.34 * sin(pulse_time * 6.0 + float(link["x"]))
			overlay.draw_circle(spark_at, 5.0,
				Color(spark.r, spark.g, spark.b, alpha_value * 0.25),
				true, -1.0, true)
			overlay.draw_circle(spark_at, 2.2,
				Color(spark.r, spark.g, spark.b, alpha_value),
				true, -1.0, true)


static func _draw_nodes(overlay: Control, model: Dictionary, view_offset: Vector2,
		pulse_time: float, center_offset: Vector2 = Vector2.ZERO,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
	var font := HangarAssets.font()
	var planet_texture := HangarAssets.texture(GEOMETRY.PLANET_TEXTURE, 0)
	var lock_texture := HangarAssets.texture(GEOMETRY.LOCK_TEXTURE, 0)
	var highlight_texture := HangarAssets.texture(GEOMETRY.HIGHLIGHT_TEXTURE, 0)
	if planet_texture == null:
		return
	for value in model.get("nodes", []):
		var node: Dictionary = value
		var center := Vector2(float(node["x"]), float(node["y"])) + view_offset + center_offset
		if _offscreen(center, stage_size):
			continue
		var planet_scale := float(node["planetScale"])
		var level := int(node["level"])
		var render_scale := planet_scale
		if bool(node["current"]) or bool(node["highlight"]):
			render_scale *= 1.0 + 0.02 * sin(pulse_time * 2.6 + float(level))
		var modulate: Color = GEOMETRY.PLANET_MODULE_DEFAULT
		if bool(node["locked"]):
			modulate = GEOMETRY.PLANET_MODULE_LOCKED
		elif bool(node["completed"]):
			modulate = GEOMETRY.PLANET_MODULE_COMPLETED
		_draw_texture_centered(overlay, planet_texture,
			HangarAssets.texture(GEOMETRY.PLANET_TEXTURE, int(node["planetFrame"])), center,
			render_scale, modulate)
		var palette := PALETTES.zone_palette(level)
		var accent: Color = palette["accent"] as Color
		if bool(node["available"]):
			var halo := 0.5 + 0.5 * sin(pulse_time * 3.2 + float(level) * 0.7)
			overlay.draw_arc(center, 21.0 * render_scale + 3.0 * halo, 0.0, TAU, 28,
				Color(accent.r, accent.g, accent.b, 0.14 + 0.20 * halo),
				1.4, true)
		if bool(node["highlight"]) and highlight_texture != null:
			var highlight_frame := int(pulse_time * GEOMETRY.HIGHLIGHT_FRAME_RATE) \
				% maxi(1, GEOMETRY.frame_count(GEOMETRY.HIGHLIGHT_TEXTURE))
			var ring := HangarAssets.texture(GEOMETRY.HIGHLIGHT_TEXTURE, highlight_frame)
			if ring != null:
				_draw_texture_centered(overlay, planet_texture, ring, center,
					render_scale * GEOMETRY.HIGHLIGHT_SCALE,
					Color(1, 1, 1, GEOMETRY.HIGHLIGHT_ALPHA))
		if bool(node["current"]):
			# Deux éclats orbitent autour de la planète courante.
			for orbit in range(2):
				var angle := pulse_time * (1.1 + float(orbit) * 0.35) \
					+ float(level) * 1.3 + float(orbit) * PI
				var orbit_at := center \
					+ Vector2(cos(angle), sin(angle) * 0.55) \
					* (27.0 * render_scale + 4.0)
				overlay.draw_circle(orbit_at, 4.2,
					Color(accent.r, accent.g, accent.b, 0.22), true, -1.0, true)
				overlay.draw_circle(orbit_at, 1.9,
					Color(0.92, 1.0, 0.9, 0.88), true, -1.0, true)
		if bool(node["locked"]) and lock_texture != null:
			_draw_texture_centered(overlay, planet_texture, lock_texture,
				center + GEOMETRY.LOCK_OFFSET, GEOMETRY.LOCK_SCALE, GEOMETRY.LOCK_TINT)
		var label_scale := float(node["labelScale"])
		var label_position := center + GEOMETRY.LABEL_OFFSET * label_scale
		var label := str(node["name"])
		var label_size := maxi(GEOMETRY.LABEL_MIN_SIZE, int(GEOMETRY.LABEL_BASE_SIZE * label_scale))
		## Un libellé coupé par le bord du plateau n'est pas dessiné : la planète
		## peut entrer par le bord, mais jamais un fragment de texte.
		var text_half := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1,
			label_size).x * 0.5
		if label_position.x - text_half >= 0.0 and label_position.x + text_half <= stage_size.x:
			overlay.draw_string(font, label_position + GEOMETRY.LABEL_SHADOW, label,
				HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LABEL_WIDTH, label_size,
				GEOMETRY.LABEL_COLOR)
		if bool(node["current"]):
			var ship_texture := HangarAssets.texture(GEOMETRY.SHIP_TEXTURE,
				int(pulse_time * GEOMETRY.SHIP_FRAME_RATE) % 8)
			if ship_texture != null:
				_draw_texture_centered(overlay, planet_texture, ship_texture,
					center + GEOMETRY.SHIP_OFFSET, GEOMETRY.SHIP_SCALE, GEOMETRY.SHIP_TINT,
					GEOMETRY.SHIP_ROTATION)


static func _draw_texture_centered(overlay: Control, _fallback: Texture2D,
		texture: Texture2D, at: Vector2, scale_value: float, tint: Color,
		rotation: float = 0.0) -> void:
	if texture == null:
		return
	var size := HangarAssets.display_size(texture)
	overlay.draw_set_transform(at, rotation, Vector2.ONE * scale_value)
	overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false, tint)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_focus(overlay: Control, node: Dictionary, view_offset: Vector2,
		center_offset: Vector2 = Vector2.ZERO, pulse_time: float = 0.0) -> void:
	if node.is_empty():
		return
	var center := Vector2(float(node["x"]), float(node["y"])) + view_offset + center_offset
	var breathe := 1.0 + 0.05 * sin(pulse_time * 5.0)
	var texture := HangarAssets.texture(GEOMETRY.FOCUS_TEXTURE, 0)
	if texture == null:
		overlay.draw_arc(center, GEOMETRY.FOCUS_FALLBACK_RADIUS, 0.0, TAU,
			GEOMETRY.FOCUS_FALLBACK_POINTS, GEOMETRY.FOCUS_FALLBACK_COLOR, 1.0)
		return
	var natural := HangarAssets.display_size(texture)
	var half := natural / 2.0
	# Pic_selectCorner est un coin en L orienté vers le bas-droite. Chaque
	# coin du cadre doit recevoir un quart de tour de plus pour refermer le
	# rectangle autour de la planète.
	for corner in GEOMETRY.FOCUS_CORNERS:
		var pair: Array = corner
		var target: Vector2 = center + (pair[0] as Vector2) * breathe
		overlay.draw_set_transform(target, float(pair[1]), Vector2.ONE)
		overlay.draw_texture_rect(texture, Rect2(-half, natural), false,
			GEOMETRY.FOCUS_TINT)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_description(overlay: Control, node: Dictionary) -> void:
	var font := HangarAssets.font()
	if node.is_empty():
		return
	var completed := bool(node["completed"])
	var state_text := DataStore.get_text("COMPLETED", "default") if completed \
		else "%s %d" % [DataStore.get_text("DANGER", "default"), int(node["level"])]
	var state_color: Color = GEOMETRY.DESC_STATE_COMPLETED if completed \
		else GEOMETRY.DESC_STATE_OPEN
	overlay.draw_string(font, GEOMETRY.DESC_NAME_POSITION, str(node["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.DESC_WIDTH, GEOMETRY.DESC_NAME_SIZE,
		GEOMETRY.DESC_NAME_COLOR)
	overlay.draw_string(font, GEOMETRY.DESC_STATE_POSITION, state_text,
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.DESC_WIDTH, GEOMETRY.DESC_STATE_SIZE,
		state_color)
	overlay.draw_string(font, GEOMETRY.DESC_PLACE_POSITION,
		"%s %s" % [DataStore.get_text("G_PLACE", "default"),
			ProgressRules.map_label(int(node["level"]), int(node["yLevel"]))],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.DESC_WIDTH, GEOMETRY.DESC_PLACE_SIZE,
		GEOMETRY.DESC_PLACE_COLOR)


static func _draw_buttons(overlay: Control, state: ShipState, view_offset: Vector2,
		mouse_position: Vector2, mouse_inside: bool,
		selected_node_data: Dictionary, button_rects: Dictionary = {},
		focus_button: String = "") -> void:
	if state == null:
		return
	# La sélection peut avoir quitté la fenêtre : les boutons suivent l'overlay.
	var buttons := button_visibility(state, view_offset, selected_node_data)
	for name in ["ok", "info", "cancel"]:
		var texture_id := GEOMETRY.CANCEL_TEXTURE
		if name == "ok":
			texture_id = GEOMETRY.OK_TEXTURE
		elif name == "info":
			texture_id = GEOMETRY.INFO_TEXTURE
		var rect: Rect2 = button_rects.get(name, GEOMETRY.rect_for(name))
		_draw_button(overlay, rect, texture_id,
			bool(buttons[name]), mouse_position, mouse_inside,
			focus_button == str(name))


static func button_visibility(state: ShipState, view_offset: Vector2,
		selected_node_data: Dictionary) -> Dictionary:
	## Même règle que `MapOverlay.button_visibility()`, exposée pour les tests.
	if state == null:
		return {"ok": false, "info": false, "cancel": false}
	var node := selected_node_data
	var at_start := absf(view_offset.x + GEOMETRY.SCREEN_CENTER_X) <= 1.0
	return {
		"ok": not node.is_empty() and bool(node["available"]),
		"info": not node.is_empty() and not bool(node["completed"]),
		"cancel": not at_start,
	}


static func _draw_button(overlay: Control, rect: Rect2, texture_id: int,
		visible_button: bool, mouse_position: Vector2, mouse_inside: bool,
		focused: bool = false) -> void:
	if not visible_button:
		return
	var texture := HangarAssets.texture(texture_id, 0)
	if texture == null:
		return
	var hovered := rect.has_point(mouse_position) and mouse_inside
	var tint := Color(1, 1, 1, GEOMETRY.BUTTON_ALPHA_HOVER if hovered else GEOMETRY.BUTTON_ALPHA_IDLE)
	# Les boutons HD sont plus grands que leur rectangle : les ajuster, sinon
	# ils recouvrent la carte (même correctif que l'écran réglages).
	var natural := HangarAssets.display_size(texture)
	var fit := minf(rect.size.x / maxf(natural.x, 1.0),
		rect.size.y / maxf(natural.y, 1.0))
	_draw_texture_centered(overlay, texture, texture, rect.get_center(), fit, tint)
	if focused:
		## Focus clavier / manette : cadre net autour du bouton, toujours visible
		## même quand le bouton est dessiné par une texture.
		overlay.draw_rect(rect.grow(4.0), Color(0.55, 1.0, 0.8, 0.95), false, 2.0)
