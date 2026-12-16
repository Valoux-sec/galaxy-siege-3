## Dessin de l'écran `recordsRoom` (aucun état, aucune entrée).
##
## Les trois valeurs affichées sont décrites en données dans
## `records_geometry.gd` : le skin ne fait que les mettre en forme, donc
## ajouter une ligne de records ne touche pas ce fichier.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/records_geometry.gd")


static func draw(overlay, state: ShipState, hover_key: String) -> void:
	var font := HangarAssets.font()
	overlay.draw_string(font, GEOMETRY.TITLE_POSITION,
		DataStore.get_text("UI_RECORDS_TITLE", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.TITLE_WIDTH, GEOMETRY.TITLE_SIZE,
		GEOMETRY.TITLE_COLOR)
	if state != null:
		for row in GEOMETRY.ROWS:
			var y := GEOMETRY.ROW_FIRST_Y + float(row["offset"])
			var label := DataStore.get_text(str(row["labelKey"]), "default")
			overlay.draw_string(font, Vector2(GEOMETRY.ROW_X, y),
				label % _row_value(state, str(row["value"])),
				HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.ROW_WIDTH, GEOMETRY.ROW_SIZE,
				GEOMETRY.ROW_COLOR)
		overlay.draw_string(font, GEOMETRY.NOTE_POSITION,
			DataStore.get_text(GEOMETRY.NOTE_KEY, "default"),
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.NOTE_WIDTH, GEOMETRY.NOTE_SIZE,
			GEOMETRY.NOTE_COLOR)
	_draw_button(overlay, font, GEOMETRY.back_rect(), "back", GEOMETRY.back_label(), hover_key)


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
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.LABEL_MARGIN_X, rect.position.y + GEOMETRY.LABEL_MARGIN_Y),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + GEOMETRY.LABEL_WIDTH_PAD,
		GEOMETRY.LABEL_SIZE,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)