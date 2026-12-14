## Dessin de l'écran `details` (aucun état, aucune entrée).
##
## Fiche de planète de `PlanetDetails.as` : nom généré, danger, vidéo
## archivée, types d'ennemis présents avec PV et dégâts, puis pilotes et
## ingénieurs. Le décor et la planète générée restent visibles à droite.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/details_geometry.gd")


static func draw(overlay: Control, details: Dictionary, hover_key: String) -> void:
	var font := HangarAssets.font()
	if not details.is_empty():
		_draw_card(overlay, font, details)
	draw_button(overlay, font, GEOMETRY.back_rect(), "back", GEOMETRY.back_label(), hover_key)


static func _draw_card(overlay: Control, font: Font, details: Dictionary) -> void:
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
		overlay.draw_string(font, GEOMETRY.EMPTY_POSITION,
			str(details.get("error", "")), HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.EMPTY_WIDTH, GEOMETRY.EMPTY_SIZE, GEOMETRY.EMPTY_COLOR)
	else:
		_draw_enemies(overlay, font, details.get("enemies", []))
	_draw_crew(overlay, font, details)


static func _draw_enemies(overlay: Control, font: Font, enemies: Array) -> void:
	var health := DataStore.get_text("HEALTH", "default")
	var damage := DataStore.get_text("DAMAGE", "default")
	for index in range(mini(enemies.size(), 3)):
		var row: Dictionary = enemies[index]
		var y := GEOMETRY.ROW_FIRST_Y + float(index) * GEOMETRY.ROW_STEP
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


static func _draw_crew(overlay: Control, font: Font, details: Dictionary) -> void:
	var entries := [
		{"texture": GEOMETRY.CREW_PILOT_TEXTURE, "count": int(details.get("pilots", 0))},
		{"texture": GEOMETRY.CREW_ENGINEER_TEXTURE,
			"count": int(details.get("engineers", 0))},
	]
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		var x := GEOMETRY.CREW_ICON_X + float(index) * GEOMETRY.CREW_ICON_GAP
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
			"× %d" % int(entry["count"]), HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.CREW_ICON_GAP - GEOMETRY.CREW_COUNT_OFFSET.x,
			GEOMETRY.CREW_COUNT_SIZE, GEOMETRY.CREW_COUNT_COLOR)


static func draw_button(overlay: Control, font: Font, rect: Rect2, key: String,
		label: String, hover_key: String) -> void:
	var hovered := hover_key == key
	var icon_rect := GEOMETRY.icon_rect()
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
