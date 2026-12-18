## Dessin de la carte (`mapScene`) : aucune état dedans.
##
## Méthodes statiques recevant le `Control` à dessiner et les valeurs d'état.
## `selected_node` / `described_node` sont calculés par l'overlay (ils
## dépendent de la sélection) et passés en paramètre.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/progression/map_geometry.gd")
## Marge de culling : au-delà du stage, aucun décor, lien ou planète (texte et
## halo compris) ne peut atteindre la zone visible. Sans ce filtre, la carte
## dessinait les 640 planètes et tous les liens à chaque image. 260 px couvre
## la demi-longueur maximale d'un lien étiré (≈ 250 px mesurés).
const CULL_MARGIN := 260.0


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
		button_rects: Dictionary = {}) -> void:
	## Point d'entrée unique appelé par `MapOverlay._draw()`.
	_draw_decorations(overlay, model, view_offset, center_offset, stage_size)
	_draw_links(overlay, model, view_offset, center_offset, stage_size)
	_draw_nodes(overlay, model, view_offset, pulse_time, center_offset, stage_size)
	_draw_focus(overlay, selected_node_data, view_offset, center_offset)
	_draw_description(overlay, described_node_data)
	_draw_buttons(overlay, state, view_offset, mouse_position, mouse_inside,
		selected_node_data, button_rects)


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
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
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
		overlay.draw_set_transform(center,
			float(link["rotation"]), Vector2(link_scale, 1.0))
		overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			GEOMETRY.LINK_COLOR)
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
		center_offset: Vector2 = Vector2.ZERO) -> void:
	if node.is_empty():
		return
	var center := Vector2(float(node["x"]), float(node["y"])) + view_offset + center_offset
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
		selected_node_data: Dictionary, button_rects: Dictionary = {}) -> void:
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
