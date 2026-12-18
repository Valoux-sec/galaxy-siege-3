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
		back_rect: Rect2 = Rect2()) -> void:
	var font := HangarAssets.font()
	_draw_play_button(overlay, stage_size)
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
		overlay.draw_string(font, GEOMETRY.NOTE_POSITION,
			DataStore.get_text(GEOMETRY.NOTE_KEY, "default"),
			HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.NOTE_SIZE,
			GEOMETRY.NOTE_COLOR)
	var button_rect := back_rect if back_rect.size.x > 0.0 else GEOMETRY.back_rect()
	_draw_button(overlay, font, button_rect, "back", GEOMETRY.back_label(), hover_key)


static func _draw_play_button(overlay, stage_size: Vector2) -> void:
	var texture := HangarAssets.texture(GEOMETRY.PLAY_TEXTURE, 0)
	if texture == null:
		return
	var natural := HangarAssets.display_size(texture)
	var gutter := maxf(0.0, stage_size.x - App.STAGE_SIZE.x) * 0.5
	var center := GEOMETRY.PLAY_CENTER + Vector2(gutter, 0.0)
	overlay.draw_set_transform(center, 0.0, Vector2.ONE)
	overlay.draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
		Color(1, 1, 1, GEOMETRY.PLAY_ALPHA))
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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