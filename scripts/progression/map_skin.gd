## Dessin de la carte (`mapScene`) : aucune état dedans.
##
## Méthodes statiques recevant le `Control` à dessiner et les valeurs d'état.
## `selected_node` / `described_node` sont calculés par l'overlay (ils
## dépendent de la sélection) et passés en paramètre.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/progression/map_geometry.gd")


static func draw(overlay: Control, model: Dictionary, state: ShipState,
		view_offset: Vector2, hover_key: String, mouse_position: Vector2,
		mouse_inside: bool, pulse_time: float, show_info: bool,
		selected_node_data: Dictionary, described_node_data: Dictionary) -> void:
	## Point d'entrée unique appelé par `MapOverlay._draw()`.
	_draw_decorations(overlay, model, view_offset)
	_draw_links(overlay, model, view_offset)
	_draw_nodes(overlay, model, view_offset, pulse_time)
	_draw_focus(overlay, selected_node_data, view_offset)
	_draw_description(overlay, described_node_data)
	_draw_buttons(overlay, state, view_offset, mouse_position, mouse_inside,
		selected_node_data)
	if show_info:
		_draw_info_panel(overlay, selected_node_data)


static func _draw_decorations(overlay: Control, model: Dictionary,
		view_offset: Vector2) -> void:
	var texture := HangarAssets.texture(GEOMETRY.DECOR_TEXTURE, 0)
	if texture == null:
		return
	for value in model.get("decorations", []):
		var item: Dictionary = value
		var size := HangarAssets.display_size(texture)
		overlay.draw_set_transform(Vector2(float(item["x"]), float(item["y"])) + view_offset,
			float(item["rotation"]), Vector2.ONE * float(item["scale"]))
		overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, GEOMETRY.DECOR_ALPHA))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_links(overlay: Control, model: Dictionary,
		view_offset: Vector2) -> void:
	var texture := HangarAssets.texture(GEOMETRY.LINK_TEXTURE, 0)
	if texture == null:
		return
	for value in model.get("links", []):
		var link: Dictionary = value
		var size := HangarAssets.display_size(texture)
		var link_scale := float(link["scaleX"])
		overlay.draw_set_transform(Vector2(float(link["x"]), float(link["y"])) + view_offset,
			float(link["rotation"]), Vector2(link_scale, 1.0))
		overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			GEOMETRY.LINK_COLOR)
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_nodes(overlay: Control, model: Dictionary, view_offset: Vector2,
		pulse_time: float) -> void:
	var font := HangarAssets.font()
	var planet_texture := HangarAssets.texture(GEOMETRY.PLANET_TEXTURE, 0)
	var lock_texture := HangarAssets.texture(GEOMETRY.LOCK_TEXTURE, 0)
	var highlight_texture := HangarAssets.texture(GEOMETRY.HIGHLIGHT_TEXTURE, 0)
	if planet_texture == null:
		return
	for value in model.get("nodes", []):
		var node: Dictionary = value
		var center := Vector2(float(node["x"]), float(node["y"])) + view_offset
		var planet_scale := float(node["planetScale"])
		var modulate: Color = GEOMETRY.PLANET_MODULE_DEFAULT
		if bool(node["locked"]):
			modulate = GEOMETRY.PLANET_MODULE_LOCKED
		elif bool(node["completed"]):
			modulate = GEOMETRY.PLANET_MODULE_COMPLETED
		_draw_texture_centered(overlay, planet_texture,
			HangarAssets.texture(GEOMETRY.PLANET_TEXTURE, int(node["planetFrame"])), center,
			planet_scale, modulate)
		if bool(node["highlight"]) and highlight_texture != null:
			var highlight_frame := int(pulse_time * GEOMETRY.HIGHLIGHT_FRAME_RATE) \
				% maxi(1, GEOMETRY.frame_count(GEOMETRY.HIGHLIGHT_TEXTURE))
			var ring := HangarAssets.texture(GEOMETRY.HIGHLIGHT_TEXTURE, highlight_frame)
			if ring != null:
				_draw_texture_centered(overlay, planet_texture, ring, center,
					planet_scale * GEOMETRY.HIGHLIGHT_SCALE, Color(1, 1, 1, GEOMETRY.HIGHLIGHT_ALPHA))
		if bool(node["locked"]) and lock_texture != null:
			_draw_texture_centered(overlay, planet_texture, lock_texture,
				center + GEOMETRY.LOCK_OFFSET, GEOMETRY.LOCK_SCALE, GEOMETRY.LOCK_TINT)
		var label_scale := float(node["labelScale"])
		var label_position := center + GEOMETRY.LABEL_OFFSET * label_scale
		var label := str(node["name"])
		overlay.draw_string(font, label_position + GEOMETRY.LABEL_SHADOW, label,
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LABEL_WIDTH,
			maxi(GEOMETRY.LABEL_MIN_SIZE, int(GEOMETRY.LABEL_BASE_SIZE * label_scale)),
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


static func _draw_focus(overlay: Control, node: Dictionary, view_offset: Vector2) -> void:
	if node.is_empty():
		return
	var center := Vector2(float(node["x"]), float(node["y"])) + view_offset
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
		var target: Vector2 = center + (pair[0] as Vector2)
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
		selected_node_data: Dictionary) -> void:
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
		_draw_button(overlay, GEOMETRY.rect_for(name), texture_id,
			bool(buttons[name]), mouse_position, mouse_inside)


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
		visible_button: bool, mouse_position: Vector2, mouse_inside: bool) -> void:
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


static func _draw_info_panel(overlay: Control, node: Dictionary) -> void:
	if node.is_empty():
		return
	overlay.draw_rect(GEOMETRY.INFO_SCRIM, GEOMETRY.INFO_SCRIM_COLOR, true)
	overlay.draw_rect(GEOMETRY.INFO_PANEL, GEOMETRY.INFO_PANEL_FILL, true)
	overlay.draw_rect(GEOMETRY.INFO_PANEL, GEOMETRY.INFO_PANEL_BORDER, false, 1.5)
	var font := HangarAssets.font()
	overlay.draw_string(font, GEOMETRY.INFO_TITLE_POSITION, str(node["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_TITLE_SIZE,
		GEOMETRY.INFO_TITLE_COLOR)
	overlay.draw_string(font, GEOMETRY.INFO_DANGER_POSITION,
		"%s %d" % [DataStore.get_text("DANGERLEVEL", "default"), int(node["level"])],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_DANGER_SIZE,
		GEOMETRY.INFO_DANGER_COLOR)
	overlay.draw_string(font, GEOMETRY.INFO_VIDEO_POSITION,
		DataStore.get_text("ARHVIDEON", "default"),
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_VIDEO_SIZE,
		GEOMETRY.INFO_VIDEO_COLOR)
	overlay.draw_string(font, GEOMETRY.INFO_SEED_POSITION,
		"mov_%s.avi" % GEOMETRY.hex_seed(int(node["seed"])),
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_SEED_SIZE,
		GEOMETRY.INFO_SEED_COLOR)
	overlay.draw_string(font, GEOMETRY.INFO_PLACE_POSITION,
		"%s %s" % [DataStore.get_text("G_PLACE", "default"),
			ProgressRules.map_label(int(node["level"]), int(node["yLevel"]))],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_PLACE_SIZE,
		GEOMETRY.INFO_PLACE_COLOR)
	overlay.draw_string(font, GEOMETRY.INFO_LEVEL_POSITION,
		"Niveau %d / %d" % [int(node["level"]), GEOMETRY.INFO_LEVEL_TOTAL],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_LEVEL_SIZE,
		GEOMETRY.INFO_PLACE_COLOR)
	var close_texture := HangarAssets.texture(GEOMETRY.INFO_CLOSE_TEXTURE, 0)
	if close_texture != null:
		var close_rect := GEOMETRY.info_close_rect()
		var close_natural := HangarAssets.display_size(close_texture)
		var close_fit := minf(close_rect.size.x / maxf(close_natural.x, 1.0),
			close_rect.size.y / maxf(close_natural.y, 1.0))
		_draw_texture_centered(overlay, close_texture, close_texture,
			close_rect.get_center(), close_fit, GEOMETRY.INFO_CLOSE_TINT)
	overlay.draw_string(font, GEOMETRY.INFO_HINT_POSITION, GEOMETRY.INFO_HINT_TEXT,
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.INFO_WIDTH, GEOMETRY.INFO_HINT_SIZE,
		GEOMETRY.INFO_HINT_COLOR)