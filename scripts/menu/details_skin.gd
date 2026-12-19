## Dessin de l'écran `details` (aucun état, aucune entrée).
##
## Fiche de planète de `PlanetDetails.as` : nom généré, danger, vidéo
## archivée, types d'ennemis présents avec leur corps généré, PV et dégâts,
## puis pilotes et ingénieurs. Le décor et la planète générée restent visibles
## à droite.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/details_geometry.gd")


static func draw(overlay, details: Dictionary, hover_key: String,
		back_rect: Rect2, icon_rect: Rect2) -> void:
	var font := HangarAssets.font()
	if not details.is_empty():
		_draw_card(overlay, font, details)
	draw_button(overlay, font, back_rect, icon_rect, "back",
		GEOMETRY.back_label(), hover_key)


static func _draw_card(overlay, font: Font, details: Dictionary) -> void:
	overlay.draw_rect(GEOMETRY.PANEL_RECT, GEOMETRY.PANEL_FILL, true)
	overlay.draw_rect(GEOMETRY.PANEL_RECT, GEOMETRY.PANEL_BORDER, false, 1.5)
	var title := str(details.get("name", ""))
	# Un nom composé peut dépasser le panneau : réduire la taille plutôt que
	# laisser le texte sortir du cadre.
	var title_size := GEOMETRY.TITLE_SIZE
	var measured := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	if measured > GEOMETRY.TITLE_WIDTH:
		title_size = maxi(12, int(float(title_size) * GEOMETRY.TITLE_WIDTH / measured))
	overlay.draw_string(font, GEOMETRY.TITLE_POSITION, title,
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.TITLE_WIDTH, title_size,
		GEOMETRY.TITLE_COLOR)
	overlay.draw_string(font, GEOMETRY.DANGER_POSITION,
		"%s %d" % [DataStore.get_text("DANGERLEVEL", "default"), int(details.get("danger", 0))],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.TITLE_WIDTH, GEOMETRY.DANGER_SIZE,
		GEOMETRY.DANGER_COLOR)
	overlay.draw_string(font, GEOMETRY.VIDEO_POSITION,
		"%s %s" % [DataStore.get_text("ARHVIDEON", "default"), str(details.get("video", ""))],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.TITLE_WIDTH, GEOMETRY.VIDEO_SIZE,
		GEOMETRY.VIDEO_COLOR)
	overlay.draw_string(font, GEOMETRY.OCCUPANTS_POSITION,
		DataStore.get_text("LIVERS", "default"),
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.TITLE_WIDTH, GEOMETRY.OCCUPANTS_SIZE,
		GEOMETRY.OCCUPANTS_COLOR)
	overlay.draw_line(Vector2(GEOMETRY.SEPARATOR_LEFT, GEOMETRY.SEPARATOR_Y),
		Vector2(GEOMETRY.SEPARATOR_RIGHT, GEOMETRY.SEPARATOR_Y),
		GEOMETRY.PANEL_ACCENT, 1.0)
	if not bool(details.get("ok", true)):
		var error_text := str(details.get("error", ""))
		if error_text == "base d'ennemis indisponible" or error_text.is_empty():
			error_text = DataStore.get_text("UI_DETAILS_ENEMY_UNAVAILABLE", "default")
		overlay.draw_string(font, GEOMETRY.EMPTY_POSITION,
			error_text, HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.EMPTY_WIDTH, GEOMETRY.EMPTY_SIZE, GEOMETRY.EMPTY_COLOR)
	else:
		_draw_enemies(overlay, font, details.get("enemies", []))
	_draw_crew(overlay, font, details)


static func _draw_enemies(overlay, font: Font, enemies: Array) -> void:
	var health := DataStore.get_text("HEALTH", "default")
	var damage := DataStore.get_text("DAMAGE", "default")
	for index in range(mini(enemies.size(), 3)):
		var row: Dictionary = enemies[index]
		var y := GEOMETRY.ROW_FIRST_Y + float(index) * GEOMETRY.ROW_STEP
		_draw_alien_body(overlay, row, y)
		var marker: Color = GEOMETRY.ROW_MARKER_COLORS.get(str(row.get("size", "")),
			GEOMETRY.ROW_NAME_COLOR)
		overlay.draw_rect(Rect2(Vector2(GEOMETRY.ROW_MARKER_OFFSET.x, y
			+ GEOMETRY.ROW_MARKER_OFFSET.y), Vector2.ONE * GEOMETRY.ROW_MARKER_SIZE),
			marker, true)
		overlay.draw_string(font, Vector2(GEOMETRY.SEPARATOR_LEFT, y),
			str(row.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.ROW_WIDTH, GEOMETRY.ROW_NAME_SIZE, GEOMETRY.ROW_NAME_COLOR)
		overlay.draw_string(font, Vector2(GEOMETRY.SEPARATOR_LEFT,
			y + GEOMETRY.ROW_STAT_OFFSET_Y),
			"%s %d    %s %d" % [health, int(row.get("hp", 0)), damage,
				int(row.get("damage", 0))],
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.ROW_WIDTH, GEOMETRY.ROW_STAT_SIZE,
			GEOMETRY.ROW_STAT_COLOR)
		overlay.draw_string(font, Vector2(GEOMETRY.SEPARATOR_LEFT,
			y + GEOMETRY.ROW_ROLE_OFFSET_Y),
			str(row.get("role", "")), HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.ROW_WIDTH, GEOMETRY.ROW_ROLE_SIZE, GEOMETRY.ROW_ROLE_COLOR)


static func _draw_alien_body(overlay, row: Dictionary, y: float) -> void:
	## Texture générée du niveau, à droite du texte. Le grand alien dessine
	## d'abord la chaîne complète de ses bras `enemyHand_*` (Data/objects.json,
	## pièces 42/40, reflet et transformations AS3), puis le corps par-dessus,
	## comme les enfants d'alien_B dans l'original. Comme dans MDisplayObject,
	## chaque texture est centrée sur (x + midX, y + midY) : la racine des bras
	## et le clip du corps partagent donc l'origine (0, 0) du repère du clip
	## corps, au centre de son canevas 128 px.
	var appearance: Dictionary = row.get("appearance", {})
	var texture := appearance.get("texture", null) as Texture2D
	if texture == null:
		return
	var body_size := int(appearance.get("size", 0))
	var body_scale := float(GEOMETRY.ROW_BODY_SCALES.get(body_size, 0.0))
	if body_scale <= 0.0:
		return
	var natural := HangarAssets.display_size(texture)
	if natural.x <= 0.0 or natural.y <= 0.0:
		return
	var opaque_rect := _opaque_rect(texture, natural)
	if opaque_rect.size.y <= 0.0:
		return
	var arm_items: Array = []
	if body_size == GEOMETRY.ALIEN_BIG_SIZE:
		arm_items = _arm_items(appearance)
	# Repère local du clip corps : origine au centre du canevas logique.
	var content_rect := Rect2(opaque_rect.position - natural * 0.5,
		opaque_rect.size)
	for value in arm_items:
		content_rect = content_rect.merge(_item_bounds(value as Dictionary))
	if content_rect.size.y <= 0.0:
		return
	body_scale = minf(body_scale, GEOMETRY.ROW_BODY_MAX_HEIGHT / content_rect.size.y)
	var body_center := Vector2(GEOMETRY.PANEL_RECT.end.x - GEOMETRY.ROW_BODY_RIGHT_MARGIN
		- natural.x * body_scale / 2.0, y + GEOMETRY.ROW_BODY_CENTER_Y_OFFSET)
	if not arm_items.is_empty():
		# Composition corps + bras : centrée verticalement dans la ligne et
		# alignée sur la marge droite, pour tenir sans empiéter sur le texte
		# ni sur les lignes voisines. Les positions relatives restent celles
		# de la chaîne AS3 autour de l'origine du corps.
		body_center = Vector2(
			GEOMETRY.PANEL_RECT.end.x - GEOMETRY.ROW_BODY_RIGHT_MARGIN
				- content_rect.end.x * body_scale,
			y + GEOMETRY.ROW_BODY_CENTER_Y_OFFSET
				- content_rect.get_center().y * body_scale)
	if not arm_items.is_empty():
		var part_tint: Color = appearance.get("tint", Color.WHITE) as Color
		var part_color := Color(part_tint.r, part_tint.g, part_tint.b,
			GEOMETRY.ROW_BODY_ALPHA)
		for value in arm_items:
			var item: Dictionary = value
			_draw_part(overlay, item.get("texture", null) as Texture2D,
				body_center + (item.get("center", Vector2.ZERO) as Vector2) * body_scale,
				float(item.get("rotation", 0.0)),
				(item.get("scale", Vector2.ONE) as Vector2) * body_scale,
				part_color)
	_draw_part(overlay, texture, body_center, 0.0, Vector2.ONE * body_scale,
		Color(1.0, 1.0, 1.0, GEOMETRY.ROW_BODY_ALPHA))


static func _arm_items(appearance: Dictionary) -> Array:
	## Chaîne complète des bras du grand alien, dans l'ordre de rendu AS3.
	## Chaque paire ajoute le bras réfléchi puis le bras droit en tête
	## d'alien_B (addChildAt 0) : les paires ajoutées en dernier passent devant.
	## Le corps, dernier enfant, est dessiné après tous les bras.
	var items: Array = []
	var arms: Array = appearance.get("arms", [])
	for arm_index in range(arms.size() - 1, -1, -1):
		var arm: Dictionary = arms[arm_index]
		var chain: Dictionary = arm.get("chain", {})
		if chain.is_empty():
			continue
		var hand_frame := int(arm.get("handFrame", 0))
		var mirrored := _reflected_node(chain)
		_collect_arm_items(mirrored, Vector2.ZERO, 0.0, 1.0, hand_frame, items)
		_collect_arm_items(chain.duplicate(true), Vector2.ZERO, 0.0, 1.0,
			hand_frame, items)
	return items


static func _collect_arm_items(node: Dictionary, parent_position: Vector2,
		parent_rotation: float, parent_scale: float, hand_frame: int,
		items: Array) -> void:
	## Transformations globales de MDisplayObject.recalcGlobals : la position
	## et la rotation du parent s'appliquent à ses enfants, avec son échelle
	## uniforme seulement (scaleX/scaleY n'étirent que la texture du parent).
	var local := Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0)))
	var parent_cos := cos(parent_rotation)
	var parent_sin := sin(parent_rotation)
	var position := parent_position + Vector2(
		parent_cos * local.x - parent_sin * local.y,
		parent_sin * local.x + parent_cos * local.y) * parent_scale
	var rotation: float = parent_rotation + float(node.get("r", 0.0))
	var uniform_scale: float = parent_scale * float(node.get("scale", 1.0))
	var scale_x := float(node.get("scaleX", 1.0))
	var scale_y := float(node.get("scaleY", 1.0))
	var animation := int(node.get("animation", 0))
	var frame := hand_frame if animation == GEOMETRY.ROW_ARM_HAND_TEXTURE else 0
	var piece := HangarAssets.texture(animation, frame)
	if piece != null:
		var natural := HangarAssets.display_size(piece)
		if natural.x > 0.0 and natural.y > 0.0:
			# MDisplayObject : le centre du canevas logique power-of-two est
			# décalé de (midX, midY) dans le repère local, avant rotation et
			# échelle uniforme. Le PNG HD, calé en haut à gauche de ce canevas
			# dans l'AS3 (64×32 pour 42, 32×32 pour 40), est donc décentré de
			# (natural - canevas) / 2, étiré par scaleX/scaleY.
			var canvas := _arm_canvas_size(animation)
			if canvas.x <= 0.0 or canvas.y <= 0.0:
				canvas = natural
			var local_center := Vector2(
				float(node.get("midX", 0.0)) + scale_x * (natural.x - canvas.x) * 0.5,
				float(node.get("midY", 0.0)) + scale_y * (natural.y - canvas.y) * 0.5)
			var cos_r := cos(rotation)
			var sin_r := sin(rotation)
			var center := position + Vector2(
				cos_r * local_center.x - sin_r * local_center.y,
				sin_r * local_center.x + cos_r * local_center.y) * uniform_scale
			items.append({
				"texture": piece,
				"center": center,
				"rotation": rotation,
				"scale": Vector2(uniform_scale * scale_x, uniform_scale * scale_y),
				"size": natural,
				"animation": animation,
				"frame": frame,
			})
	for value in node.get("children", []):
		if typeof(value) == TYPE_DICTIONARY:
			_collect_arm_items(value as Dictionary, position, rotation,
				uniform_scale, hand_frame, items)


static func _arm_canvas_size(animation: int) -> Vector2:
	## Dimensions logiques du canevas power-of-two de la texture dans l'AS3
	## (`rect` de Data/textures.json) ; zéro si la texture n'a pas de rect.
	var rect: Dictionary = DataStore.get_texture(animation).get("rect", {})
	return Vector2(float(rect.get("w", 0.0)), float(rect.get("h", 0.0)))


static func _reflected_node(node: Dictionary) -> Dictionary:
	## AlienPart.reflect : y, r, scaleY et midY changent de signe, puis
	## récursivement sur les enfants ; x, midX et scale restent inchangés.
	var result: Dictionary = node.duplicate(true)
	result["y"] = -float(result.get("y", 0.0))
	result["r"] = -float(result.get("r", 0.0))
	result["scaleY"] = -float(result.get("scaleY", 1.0))
	result["midY"] = -float(result.get("midY", 0.0))
	var children: Array = result.get("children", [])
	for index in range(children.size()):
		if typeof(children[index]) == TYPE_DICTIONARY:
			children[index] = _reflected_node(children[index] as Dictionary)
	result["children"] = children
	return result


static func _opaque_rect(texture: Texture2D, natural: Vector2) -> Rect2:
	## Emprise opaque en coordonnées du canevas logique (origine en haut à
	## gauche). Les anciennes textures sans méta retombent sur leur canevas.
	if texture.has_meta("opaque_rect"):
		var rect: Rect2 = texture.get_meta("opaque_rect")
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			return rect
	if texture.has_meta("opaque_size"):
		var size: Vector2 = texture.get_meta("opaque_size")
		if size.x > 0.0 and size.y > 0.0:
			return Rect2((natural - size) * 0.5, size)
	return Rect2(Vector2.ZERO, natural)


static func _item_bounds(item: Dictionary) -> Rect2:
	## Boîte englobante tournée d'une pièce de bras, dans le repère local du
	## clip corps (origine au centre du canevas, avant l'échelle de la ligne).
	var scale_value: Vector2 = item.get("scale", Vector2.ZERO)
	var size: Vector2 = item.get("size", Vector2.ZERO)
	var rotation := float(item.get("rotation", 0.0))
	var half := Vector2(size.x * absf(scale_value.x),
		size.y * absf(scale_value.y)) * 0.5
	var half_x := absf(cos(rotation)) * half.x + absf(sin(rotation)) * half.y
	var half_y := absf(sin(rotation)) * half.x + absf(cos(rotation)) * half.y
	var center: Vector2 = item.get("center", Vector2.ZERO)
	return Rect2(center - Vector2(half_x, half_y), Vector2(half_x, half_y) * 2.0)


static func _draw_part(overlay, texture: Texture2D, center: Vector2,
		rotation: float, scale_value: Vector2, tint: Color) -> void:
	var natural := HangarAssets.display_size(texture)
	if natural.x <= 0.0 or natural.y <= 0.0:
		return
	overlay.draw_set_transform(center, rotation, scale_value)
	overlay.draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_crew(overlay, font: Font, details: Dictionary) -> void:
	var entries := [
		{"texture": GEOMETRY.CREW_PILOT_TEXTURE, "count": int(details.get("pilots", 0))},
		{"texture": GEOMETRY.CREW_ENGINEER_TEXTURE,
			"count": int(details.get("engineers", 0))},
	]
	var visible_index := 0
	for entry_value in entries:
		var entry: Dictionary = entry_value
		var count := int(entry["count"])
		if count <= 0:
			continue
		var x := GEOMETRY.CREW_ICON_X + float(visible_index) * GEOMETRY.CREW_ICON_GAP
		visible_index += 1
		var texture := HangarAssets.texture(int(entry["texture"]), 0)
		if texture != null:
			var natural := HangarAssets.display_size(texture)
			var fit := GEOMETRY.CREW_ICON_SIZE / maxf(natural.x, natural.y)
			overlay.draw_set_transform(Vector2(x + GEOMETRY.CREW_ICON_SIZE / 2.0,
				GEOMETRY.CREW_ICON_Y + GEOMETRY.CREW_ICON_SIZE / 2.0), 0.0,
				Vector2.ONE * fit)
			overlay.draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 1, 1, GEOMETRY.CREW_ICON_ALPHA))
			overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		overlay.draw_string(font, Vector2(x + GEOMETRY.CREW_COUNT_OFFSET.x,
			GEOMETRY.CREW_ICON_Y + GEOMETRY.CREW_COUNT_OFFSET.y),
			"× %d" % count, HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.CREW_ICON_GAP - GEOMETRY.CREW_COUNT_OFFSET.x,
			GEOMETRY.CREW_COUNT_SIZE, GEOMETRY.CREW_COUNT_COLOR)


static func draw_button(overlay, font: Font, rect: Rect2,
		icon_rect: Rect2, key: String, label: String, hover_key: String) -> void:
	var hovered := hover_key == key
	if hovered:
		overlay.draw_circle(icon_rect.get_center(), icon_rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	# La scène d'origine portait la flèche en bas à droite : elle est dessinée
	# ici, en HD, sur la même zone cliquable.
	var texture := HangarAssets.texture(GEOMETRY.BACK_TEXTURE, 0)
	if texture != null:
		var natural := HangarAssets.display_size(texture)
		var fit := minf(icon_rect.size.x / maxf(natural.x, 1.0),
			icon_rect.size.y / maxf(natural.y, 1.0))
		var icon_scale := fit * (GEOMETRY.ICON_HOVER_SCALE if hovered else 1.0)
		overlay.draw_set_transform(icon_rect.get_center(), 0.0, Vector2.ONE * icon_scale)
		overlay.draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
			Color(1, 1, 1, GEOMETRY.ICON_ALPHA_HOVER if hovered else GEOMETRY.ICON_ALPHA_IDLE))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.LABEL_MARGIN_X, rect.position.y + GEOMETRY.LABEL_MARGIN_Y),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + GEOMETRY.LABEL_WIDTH_PAD,
		GEOMETRY.LABEL_SIZE,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)
