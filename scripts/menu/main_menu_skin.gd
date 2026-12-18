## Dessin de l'écran `mainMenu` (aucun état, aucune entrée).
##
## Les quatre boutons sont décrits en données dans `main_menu_geometry.gd`.
## Les anciens boutons rouges de la scène étant masqués, l'overlay dessine
## ici des panneaux sombres à coins vifs avec une icône vectorielle : accent
## or pour Continuer, teal pour Trophées, Réglages et Records.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
const DESIGN := preload("res://scripts/ui/design_system.gd")


static func draw(overlay, state: ShipState, hover_key: String,
		notice: String, rects: Dictionary = {},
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
			_draw_button(overlay, rect, key, hover_key)
			_draw_label(overlay, font, rect, key, label, hover_key)
	if state != null:
		overlay.draw_string(font, GEOMETRY.LEVEL_POSITION,
			"%s %d / %d" % [DataStore.get_text("LEVEL", "default"),
				state.current_level.x + 1, ProgressRules.FINAL_LEVEL + 1],
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.LEVEL_WIDTH, GEOMETRY.LEVEL_SIZE,
			GEOMETRY.LEVEL_COLOR)
	if not notice.is_empty():
		overlay.draw_string(font, GEOMETRY.NOTICE_POSITION, notice,
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.NOTICE_WIDTH, GEOMETRY.NOTICE_SIZE,
			GEOMETRY.NOTICE_COLOR)


static func _label_color(key: String, hovered: bool) -> Color:
	if key == "continue":
		return GEOMETRY.CONTINUE_LABEL_COLOR_HOVERED if hovered \
			else GEOMETRY.CONTINUE_LABEL_COLOR_IDLE
	return GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE


static func _draw_label(overlay, font: Font, rect: Rect2, key: String,
		label: String, hover_key: String) -> void:
	var hovered := hover_key == key
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.LABEL_MARGIN_X, rect.position.y + GEOMETRY.LABEL_MARGIN_Y),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + GEOMETRY.LABEL_WIDTH_PAD,
		GEOMETRY.LABEL_SIZE, _label_color(key, hovered))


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
	## Bouton Records : même panneau sombre à coins vifs que les autres,
	## petite icône de liste à gauche et libellé centré (11 px) pour rester
	## lisible dans toutes les langues.
	var hovered := hover_key == "records"
	var accent := _accent_color("records", hovered)
	_draw_panel(overlay, rect, "records", hovered)
	if hovered:
		_draw_focus_frame(overlay, rect, accent)
	_draw_records_icon(overlay,
		Vector2(rect.position.x + GEOMETRY.RECORDS_ICON_OFFSET_X, rect.get_center().y),
		GEOMETRY.ICON_COLOR_HOVERED if hovered else GEOMETRY.ICON_COLOR_IDLE)
	var size := GEOMETRY.RECORDS_LABEL_SIZE
	var baseline := rect.position.y + rect.size.y * 0.5 \
		+ (font.get_ascent(size) - font.get_descent(size)) * 0.5
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.RECORDS_LABEL_OFFSET_X, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - GEOMETRY.RECORDS_LABEL_RIGHT_PAD,
		size, _label_color("records", hovered))


static func _draw_button(overlay, rect: Rect2, key: String, hover_key: String) -> void:
	## Nouveau bouton du menu (Continuer, Trophées, Réglages) : panneau sombre
	## à coins vifs et icône vectorielle, à la place des boutons rouges
	## d'origine masqués dans la scène.
	var hovered := hover_key == key
	var accent := _accent_color(key, hovered)
	_draw_panel(overlay, rect, key, hovered)
	var icon_color := accent if key == "continue" \
		else (GEOMETRY.ICON_COLOR_HOVERED if hovered else GEOMETRY.ICON_COLOR_IDLE)
	_draw_button_icon(overlay, key, rect.get_center(), icon_color)
	if hovered:
		_draw_focus_frame(overlay, rect, accent)


static func _accent_color(key: String, hovered: bool) -> Color:
	if key == "continue":
		return GEOMETRY.CONTINUE_BORDER_COLOR_HOVERED if hovered \
			else GEOMETRY.CONTINUE_ACCENT_COLOR
	return GEOMETRY.BUTTON_BORDER_COLOR_HOVERED if hovered \
		else GEOMETRY.BUTTON_BORDER_COLOR


static func _draw_panel(overlay, rect: Rect2, key: String, hovered: bool) -> void:
	## Ombre discrète, fond sombre, liseré d'accent en haut et bordure fine :
	## même construction pour les quatre boutons du menu.
	var accent := _accent_color(key, hovered)
	overlay.draw_rect(Rect2(rect.position + GEOMETRY.BUTTON_SHADOW_OFFSET, rect.size),
		GEOMETRY.BUTTON_SHADOW_COLOR, true)
	overlay.draw_rect(rect,
		GEOMETRY.BUTTON_FILL_HOVERED if hovered else GEOMETRY.BUTTON_FILL_COLOR, true)
	var inset := GEOMETRY.BUTTON_ACCENT_INSET
	overlay.draw_rect(Rect2(rect.position + Vector2(inset, inset),
		Vector2(maxf(0.0, rect.size.x - inset * 2.0), GEOMETRY.BUTTON_ACCENT_HEIGHT)),
		accent, true)
	overlay.draw_rect(rect, accent, false, GEOMETRY.BUTTON_BORDER_WIDTH)


static func _draw_button_icon(overlay, key: String, center: Vector2, color: Color) -> void:
	match key:
		"continue":
			var s := GEOMETRY.PLAY_ICON_SIZE
			overlay.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-s * 0.55, -s),
				center + Vector2(-s * 0.55, s),
				center + Vector2(s * 0.95, 0.0),
			]), color)
		"trophies":
			_draw_trophy_icon(overlay, center, GEOMETRY.TROPHY_ICON_SIZE, color)
		"settings":
			DESIGN._draw_hud_icon(overlay, "settings", center,
				GEOMETRY.SETTINGS_ICON_RADIUS, color)


static func _draw_records_icon(overlay, center: Vector2, color: Color) -> void:
	## Icône de liste du bouton Records : trois lignes à puce.
	for index in range(3):
		var y := center.y - 5.0 + index * 5.0
		overlay.draw_rect(Rect2(center.x - 8.0, y - 1.0, 3.0, 2.0), color, true)
		overlay.draw_rect(Rect2(center.x - 3.0, y - 1.0, 11.0, 2.0), color, true)


static func _draw_trophy_icon(overlay, center: Vector2, s: float, color: Color) -> void:
	## Coupe de trophée vectorielle : coupe, deux anses, pied et socle.
	overlay.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-s * 0.62, -s * 0.72),
		center + Vector2(s * 0.62, -s * 0.72),
		center + Vector2(s * 0.46, -s * 0.12),
		center + Vector2(s * 0.16, s * 0.2),
		center + Vector2(-s * 0.16, s * 0.2),
		center + Vector2(-s * 0.46, -s * 0.12),
	]), color)
	var stroke := maxf(1.5, s * 0.14)
	overlay.draw_rect(Rect2(center.x - s * 1.0, center.y - s * 0.62,
		s * 0.36, s * 0.5), color, false, stroke)
	overlay.draw_rect(Rect2(center.x + s * 0.64, center.y - s * 0.62,
		s * 0.36, s * 0.5), color, false, stroke)
	overlay.draw_rect(Rect2(center.x - s * 0.1, center.y + s * 0.18,
		s * 0.2, s * 0.44), color, true)
	overlay.draw_rect(Rect2(center.x - s * 0.46, center.y + s * 0.56,
		s * 0.92, s * 0.2), color, true)


static func _draw_focus_frame(overlay, rect: Rect2, color: Color) -> void:
	## Cadre carré à coins vifs autour du bouton sélectionné (survol, clavier
	## ou joypad), dans la teinte d'accent du bouton.
	overlay.draw_rect(rect.grow(GEOMETRY.FOCUS_MARGIN), color, false, GEOMETRY.FOCUS_WIDTH)
