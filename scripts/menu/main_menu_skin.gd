## Dessin de l'écran `mainMenu` (aucun état, aucune entrée).
##
## Les cinq boutons sont décrits en données dans `main_menu_geometry.gd` ; le
## bouton Records a son propre panneau bordé pour rester lisible en haut à
## gauche.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")


static func draw(overlay, state: ShipState, hover_key: String,
		notice: String, status_active: bool, rects: Dictionary = {},
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
	var font := HangarAssets.font()
	_draw_logo(overlay, font, stage_size)
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		var rect: Rect2 = rects.get(key, GEOMETRY.rect_for(key))
		var label := GEOMETRY.label_of(str(button["label"]))
		if key == "records":
			_draw_records_button(overlay, font, rect, label, hover_key)
		else:
			_draw_label(overlay, font, rect, key, label, hover_key)
	if state != null:
		overlay.draw_string(font, GEOMETRY.LEVEL_POSITION,
			"%s %d / %d" % [DataStore.get_text("LEVEL", "default"),
				state.current_level.x + 1, ProgressRules.FINAL_LEVEL + 1],
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.LEVEL_WIDTH, GEOMETRY.LEVEL_SIZE,
			GEOMETRY.LEVEL_COLOR)
	# La notice pousse le bandeau d'une ligne vers le bas.
	var message_y := GEOMETRY.NOTICE_POSITION.y
	if not notice.is_empty():
		overlay.draw_string(font, GEOMETRY.NOTICE_POSITION, notice,
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.NOTICE_WIDTH, GEOMETRY.NOTICE_SIZE,
			GEOMETRY.NOTICE_COLOR)
		message_y = GEOMETRY.NOTICE_Y_WITH_STATUS
	if status_active:
		overlay.draw_string(font, Vector2(GEOMETRY.NOTICE_POSITION.x, message_y),
			GEOMETRY.STATUS_TEXT, HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.NOTICE_WIDTH, GEOMETRY.NOTICE_SIZE, GEOMETRY.STATUS_COLOR)


static func _draw_label(overlay, font: Font, rect: Rect2, key: String,
		label: String, hover_key: String) -> void:
	var hovered := hover_key == key
	if hovered:
		overlay.draw_circle(rect.get_center(), rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.LABEL_MARGIN_X, rect.position.y + GEOMETRY.LABEL_MARGIN_Y),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + GEOMETRY.LABEL_WIDTH_PAD,
		GEOMETRY.LABEL_SIZE,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)


static func _draw_logo(overlay, font: Font,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
	## Titre de l'accueil (voir main_menu_geometry.LOGO_TEXT) : texte TTF centré,
	## avec une ombre portée d'un pixel pour la densité.
	var logo_position := GEOMETRY.LOGO_POSITION
	if stage_size.x > App.STAGE_SIZE.x + 0.5:
		logo_position.x = (stage_size.x - GEOMETRY.LOGO_WIDTH) * 0.5
	overlay.draw_string(font,
		logo_position + GEOMETRY.LOGO_SHADOW_OFFSET, GEOMETRY.LOGO_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LOGO_WIDTH, GEOMETRY.LOGO_SIZE,
		GEOMETRY.LOGO_SHADOW_COLOR)
	overlay.draw_string(font, logo_position, GEOMETRY.LOGO_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LOGO_WIDTH, GEOMETRY.LOGO_SIZE,
		GEOMETRY.LOGO_COLOR)


static func _draw_records_button(overlay, font: Font, rect: Rect2,
		label: String, hover_key: String) -> void:
	## Bouton Scores : panneau carré et libellé centré, toujours lisible.
	var hovered := hover_key == "records"
	if hovered:
		overlay.draw_circle(rect.get_center(), rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	overlay.draw_rect(rect, GEOMETRY.RECORDS_FILL_COLOR, true)
	overlay.draw_rect(rect,
		GEOMETRY.RECORDS_BORDER_COLOR_HOVERED if hovered else GEOMETRY.RECORDS_BORDER_COLOR,
		false, GEOMETRY.RECORDS_BORDER_WIDTH)
	var size := GEOMETRY.RECORDS_LABEL_SIZE
	var baseline := rect.position.y + rect.size.y * 0.5 \
		+ (font.get_ascent(size) - font.get_descent(size)) * 0.5
	overlay.draw_string(font, Vector2(rect.position.x, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)
