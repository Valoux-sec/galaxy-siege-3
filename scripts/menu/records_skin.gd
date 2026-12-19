## Dessin de l'écran `recordsRoom` (aucun état, aucune entrée).
##
## Les trois valeurs affichées sont décrites en données dans
## `records_geometry.gd` : le skin ne fait que les mettre en forme, donc
## ajouter une ligne de records ne touche pas ce fichier.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/records_geometry.gd")


static func draw(overlay, state: ShipState, hover_key: String,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		back_rect: Rect2 = Rect2(), close_rect: Rect2 = Rect2()) -> void:
	var font := HangarAssets.font()
	var close := close_rect if close_rect.size.x > 0.0 else GEOMETRY.close_rect()
	if hover_key == "close":
		overlay.draw_circle(close.get_center(), GEOMETRY.CLOSE_HALO_RADIUS,
			GEOMETRY.CLOSE_HALO_COLOR)
	var title_x := (stage_size.x - GEOMETRY.TITLE_WIDTH) * 0.5
	var content_width := maxf(GEOMETRY.ROW_WIDTH,
		stage_size.x - GEOMETRY.ROW_X * 2.0)
	overlay.draw_string(font, Vector2(title_x, GEOMETRY.TITLE_POSITION.y),
		DataStore.get_text("UI_RECORDS_TITLE", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.TITLE_WIDTH, GEOMETRY.TITLE_SIZE,
		GEOMETRY.TITLE_COLOR)
	if state != null:
		for row in GEOMETRY.ROWS:
			var y := GEOMETRY.ROW_FIRST_Y + float(row["offset"])
			var label := DataStore.get_text(str(row["labelKey"]), "default")
			overlay.draw_string(font, Vector2(GEOMETRY.ROW_X, y),
				label % _row_value(state, str(row["value"])),
				HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.ROW_SIZE,
				GEOMETRY.ROW_COLOR)
		_draw_career(overlay, font, state, content_width)
	overlay.draw_string(font, GEOMETRY.NOTE_POSITION,
		DataStore.get_text(GEOMETRY.NOTE_KEY, "default"),
		HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.NOTE_SIZE,
		GEOMETRY.NOTE_COLOR)
	var button_rect := back_rect if back_rect.size.x > 0.0 else GEOMETRY.back_rect()
	_draw_button(overlay, font, button_rect, "back", GEOMETRY.back_label(), hover_key)


static func career_lines(state: ShipState) -> Array:
	## Objectifs à long terme, calculés depuis la progression réelle : aucun
	## compteur inventé, aucune récompense fictive. Exposé pour les tests.
	if state == null:
		return []
	var cleared := clampi(state.completed_levels.size(), 0, 128)
	var catalog_types := 20
	if state.catalog != null and not state.catalog.type_order.is_empty():
		catalog_types = state.catalog.type_order.size()
	var seen_types := {}
	for pair in state.unlocked_modules:
		if typeof(pair) == TYPE_ARRAY and (pair as Array).size() >= 2:
			seen_types[int((pair as Array)[0])] = true
	var unlocked_types := seen_types.size()
	return [
		DataStore.get_text("UI_RECORDS_CAREER_LEVELS", "default") % cleared,
		DataStore.get_text("UI_RECORDS_CAREER_MODULES", "default")
			% [unlocked_types, catalog_types],
		DataStore.get_text("UI_RECORDS_CAREER_TROPHIES", "default") % state.achievements.size(),
		DataStore.get_text("UI_RECORDS_CAREER_FLEET", "default")
			% [state.ship_level, ShipState.MAX_SHIP_LEVEL, state.get_ship_modules().size()],
		DataStore.get_text("UI_RECORDS_CAREER_RIFT", "default")
			% [state.farm_best_wave, state.farm_runs, state.farm_total_crystals],
	]


static func _draw_career(overlay, font: Font, state: ShipState,
		content_width: float) -> void:
	## Objectifs à long terme, calculés depuis la progression réelle : aucun
	## compteur inventé, aucune récompense fictive.
	overlay.draw_string(font, Vector2(GEOMETRY.ROW_X, GEOMETRY.CAREER_TITLE_Y),
		DataStore.get_text(GEOMETRY.CAREER_TITLE_KEY, "default"),
		HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.CAREER_TITLE_SIZE,
		GEOMETRY.CAREER_TITLE_COLOR)
	var lines := career_lines(state)
	for index in range(lines.size()):
		var line_y := GEOMETRY.CAREER_FIRST_Y + float(index) * GEOMETRY.CAREER_ROW_STEP
		overlay.draw_string(font, Vector2(GEOMETRY.ROW_X, line_y), str(lines[index]),
			HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.CAREER_SIZE,
			GEOMETRY.CAREER_COLOR)


static func _row_value(state: ShipState, name: String) -> int:
	match name:
		"score":
			return state.score
		"level_plus_one":
			return state.max_completed_level + 1
		"tries":
			return state.tries
	return 0


static func _draw_button(overlay, font: Font, rect: Rect2, key: String,
		label: String, hover_key: String) -> void:
	var hovered := hover_key == key
	if hovered:
		overlay.draw_circle(rect.get_center(), rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	overlay.draw_rect(rect, GEOMETRY.BUTTON_FILL_COLOR, true)
	overlay.draw_rect(rect,
		GEOMETRY.BUTTON_BORDER_COLOR_HOVERED if hovered
			else GEOMETRY.BUTTON_BORDER_COLOR,
		false, GEOMETRY.BUTTON_BORDER_WIDTH)
	var size := GEOMETRY.LABEL_SIZE
	var baseline := rect.position.y + rect.size.y * 0.5 \
		+ (font.get_ascent(size) - font.get_descent(size)) * 0.5
	overlay.draw_string(font, Vector2(rect.position.x, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)
