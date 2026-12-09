## Dessin de l'écran `mainMenu` (aucun état, aucune entrée).
##
## Les cinq boutons sont décrits en données dans `main_menu_geometry.gd`, donc
## le skin est une boucle : ajouter un bouton ne touche pas ce fichier.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")


static func draw(overlay: Control, state: ShipState, hover_key: String,
		notice: String, status_active: bool, language_label: String) -> void:
	var font := HangarAssets.font()
	_draw_logo(overlay, font)
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		_draw_label(overlay, font, GEOMETRY.rect_for(key), key,
			GEOMETRY.label_of(str(button["label"])), hover_key)
	_draw_lang_button(overlay, font, hover_key, language_label)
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


static func _draw_label(overlay: Control, font: Font, rect: Rect2, key: String,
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


static func _draw_logo(overlay: Control, font: Font) -> void:
	## Titre de l'accueil (voir main_menu_geometry.LOGO_TEXT) : texte TTF centré,
	## avec une ombre portée d'un pixel pour la densité.
	overlay.draw_string(font,
		GEOMETRY.LOGO_POSITION + GEOMETRY.LOGO_SHADOW_OFFSET, GEOMETRY.LOGO_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LOGO_WIDTH, GEOMETRY.LOGO_SIZE,
		GEOMETRY.LOGO_SHADOW_COLOR)
	overlay.draw_string(font, GEOMETRY.LOGO_POSITION, GEOMETRY.LOGO_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LOGO_WIDTH, GEOMETRY.LOGO_SIZE,
		GEOMETRY.LOGO_COLOR)


static func _draw_lang_button(overlay: Control, font: Font, hover_key: String,
		language_label: String) -> void:
	var rect := GEOMETRY.lang_rect()
	var lang := language_label
	var hovered := hover_key == "lang"
	if hovered:
		overlay.draw_circle(rect.get_center(), rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.LABEL_MARGIN_X, rect.position.y + GEOMETRY.LABEL_MARGIN_Y),
		lang, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + GEOMETRY.LABEL_WIDTH_PAD,
		GEOMETRY.LANG_LABEL_SIZE,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)