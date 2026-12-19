## Dessin de l'écran `trophyRoom` (aucun état, aucune entrée).
##
## Les méthodes sont statiques et reçoivent le `Control` à dessiner, plus l'état
## de lecture sous forme de paramètres : un rendu ne dépend donc que de ses
## entrées, ce qui rend le test golden-image fiable. Voir
## docs/UI-SCREEN-PATTERN.md.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/trophy_geometry.gd")


static func draw(overlay, stars: Array, state: ShipState,
		selected_name: String, scroll_x: float, hover_key: String,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		layout_offset: Vector2 = Vector2.ZERO,
		close_rect: Rect2 = Rect2(), left_rect: Rect2 = Rect2(),
		right_rect: Rect2 = Rect2(),
		card_offset: Vector2 = Vector2.ZERO,
		focus_key: String = "") -> void:
	## Point d'entrée unique appelé par `TrophyOverlay._draw()`.
	_draw_stars(overlay, stars)
	_draw_title(overlay, stage_size)
	_draw_trophies(overlay, state, selected_name, scroll_x, hover_key,
		card_offset, stage_size, focus_key)
	_draw_description(overlay, state, selected_name, layout_offset)
	_draw_close(overlay, hover_key, close_rect, focus_key)
	_draw_arrows(overlay, hover_key, left_rect, right_rect, focus_key)


static func _draw_stars(overlay, stars: Array) -> void:
	## Poussière chaude : un halo large et très transparent avec un noyau clair
	## et une pupille presque blanche. Les trois couches remplacent l'aplat brut,
	## qui se lisait comme des boutons de confetti.
	for star in stars:
		var alpha: float = float(star["max_alpha"]) * _envelope(float(star["age"]))
		if alpha <= GEOMETRY.STAR_MIN_ALPHA:
			continue
		var color: Color = star["color"]
		var pos := Vector2(float(star["x"]), float(star["y"]))
		var size: float = float(star["size"])
		overlay.draw_circle(pos, size * GEOMETRY.STAR_HALO_SCALE,
			Color(color.r, color.g, color.b, alpha * GEOMETRY.STAR_HALO_ALPHA))
		overlay.draw_circle(pos, size, Color(color.r, color.g, color.b, alpha))
		overlay.draw_circle(pos, size * GEOMETRY.STAR_PUPIL_SCALE,
			Color(1.0, 1.0, 1.0, alpha * GEOMETRY.STAR_PUPIL_ALPHA))


static func _envelope(age: float) -> float:
	## Montée douce pendant FADE_IN, palier, puis descente douce : jamais de
	## clignotement, et la valeur se répète quand la particule reboucle.
	var t: float = fposmod(age, GEOMETRY.STAR_LIFE)
	if t < GEOMETRY.STAR_FADE_IN:
		var up: float = t / GEOMETRY.STAR_FADE_IN
		return up * up * (3.0 - 2.0 * up)
	var rest: float = (GEOMETRY.STAR_LIFE - t) / maxf(0.001, GEOMETRY.STAR_LIFE - GEOMETRY.STAR_FADE_IN)
	return rest * rest * (3.0 - 2.0 * rest)


static func _draw_title(overlay,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
	overlay.draw_string(HangarAssets.font(),
		Vector2(0.0, GEOMETRY.TITLE_POSITION.y),
		DataStore.get_text("TROPHYROOM", "default"), HORIZONTAL_ALIGNMENT_CENTER,
		stage_size.x, GEOMETRY.TITLE_SIZE, GEOMETRY.TITLE_COLOR)


static func _draw_trophies(overlay, state: ShipState, selected_name: String,
		scroll_x: float, hover_key: String,
		layout_offset: Vector2 = Vector2.ZERO,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		focus_key: String = "") -> void:
	if state == null:
		return
	for entry in GEOMETRY.TROPHIES:
		var center := GEOMETRY.card_center(entry, scroll_x) + layout_offset
		if center.x < GEOMETRY.CARD_CULL_LEFT \
				or center.x > maxf(GEOMETRY.CARD_CULL_RIGHT, stage_size.x + 100.0):
			continue
		var name := str(entry["name"])
		var achieved := bool(state.achievements.get(name, false))
		var hovered := hover_key == "card:" + name
		var focused := focus_key == "card:" + name
		var texture := HangarAssets.texture(int(entry["animation"]), 0) if achieved \
			else HangarAssets.texture(GEOMETRY.LOCKED_TEXTURE, 0)
		if texture != null:
			var natural := HangarAssets.display_size(texture)
			overlay.draw_set_transform(center, 0.0, Vector2.ONE)
			overlay.draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 1, 1, GEOMETRY.CARD_ALPHA_ACHIEVED if achieved
					else GEOMETRY.CARD_ALPHA_LOCKED))
			overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var frame_color: Color = GEOMETRY.FRAME_COLOR_LOCKED
		if achieved:
			frame_color = GEOMETRY.FRAME_COLOR_ACHIEVED if hovered else GEOMETRY.FRAME_COLOR_ACHIEVED_IDLE
		if focused:
			frame_color = Color(0.55, 1.0, 0.8, 0.95)
		overlay.draw_rect(GEOMETRY.card_rect(center), frame_color, false,
			2.5 if focused else (GEOMETRY.FRAME_HOVER_WIDTH if hovered else GEOMETRY.FRAME_IDLE_WIDTH))
		if focused:
			overlay.draw_rect(GEOMETRY.card_rect(center).grow(5.0),
				Color(0.55, 1.0, 0.8, 0.35), false, 1.5)
		if selected_name == name:
			_draw_selection(overlay, center)
		overlay.draw_string(HangarAssets.font(),
			Vector2(center.x - GEOMETRY.LABEL_OFFSET.x, center.y + GEOMETRY.LABEL_OFFSET.y),
			DataStore.get_text("A_" + name, "default"),
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LABEL_WIDTH, GEOMETRY.LABEL_SIZE,
			GEOMETRY.LABEL_COLOR_ACHIEVED if achieved else GEOMETRY.LABEL_COLOR_LOCKED)
		if not achieved:
			overlay.draw_string(HangarAssets.font(),
				Vector2(center.x - GEOMETRY.PROGRESS_OFFSET.x, center.y + GEOMETRY.PROGRESS_OFFSET.y),
				"%d / %d" % [state.achievement_progress(name), state.achievement_target(name)],
				HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.LABEL_WIDTH, GEOMETRY.PROGRESS_SIZE,
				GEOMETRY.PROGRESS_COLOR)


static func _draw_selection(overlay, center: Vector2) -> void:
	var texture := HangarAssets.texture(GEOMETRY.CORNER_TEXTURE, 0)
	if texture == null:
		# Repli vectoriel : un cadre vert doit rester visible sans l'art d'origine.
		overlay.draw_rect(Rect2(center - GEOMETRY.SELECTION_CORNER_HALF, GEOMETRY.SELECTION_FRAME),
			GEOMETRY.SELECTION_FALLBACK_COLOR, false, 2.0)
		return
	var size := HangarAssets.display_size(texture)
	for offset in [Vector2(-70, -70), Vector2(70, -70), Vector2(-70, 70), Vector2(70, 70)]:
		overlay.draw_set_transform(center + offset, 0.0, Vector2.ONE)
		overlay.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			GEOMETRY.SELECTION_TINT)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_description(overlay, state: ShipState, selected_name: String,
		layout_offset: Vector2 = Vector2.ZERO) -> void:
	if state == null or selected_name.is_empty():
		overlay.draw_string(HangarAssets.font(),
			GEOMETRY.DESC_EMPTY_POSITION + layout_offset,
			GEOMETRY.desc_empty_text(), HORIZONTAL_ALIGNMENT_CENTER,
			GEOMETRY.DESC_TITLE_WIDTH, GEOMETRY.LABEL_SIZE,
			Color(0.65, 0.76, 0.84, 0.75))
		return
	var achieved := bool(state.achievements.get(selected_name, false))
	var title := DataStore.get_text("A_" + selected_name, "default")
	var detail := DataStore.get_text(("AG_" if achieved else "AN_") + selected_name, "default")
	detail = detail.replace("%", str(state.achievement_target(selected_name)))
	if not achieved and state.achievement_target(selected_name) > 1:
		detail += "\n%s %d / %d" % [
			DataStore.get_text("CURRENTCOUNT:", "default"),
			state.achievement_progress(selected_name),
			state.achievement_target(selected_name)]
	overlay.draw_string(HangarAssets.font(),
		GEOMETRY.DESC_TITLE_POSITION + layout_offset, title,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.DESC_TITLE_WIDTH, GEOMETRY.DESC_TITLE_SIZE,
		GEOMETRY.DESC_TITLE_COLOR_ACHIEVED if achieved else GEOMETRY.DESC_TITLE_COLOR_LOCKED)
	overlay.draw_multiline_string(HangarAssets.font(),
		GEOMETRY.DESC_TEXT_POSITION + layout_offset, detail,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.DESC_TEXT_WIDTH, GEOMETRY.DESC_TEXT_SIZE,
		GEOMETRY.DESC_TEXT_LINES, GEOMETRY.DESC_TEXT_COLOR)


static func _draw_close(overlay, hover_key: String,
		close_rect: Rect2 = Rect2(), focus_key: String = "") -> void:
	if hover_key == "close" or focus_key == "close":
		var rect := close_rect if close_rect.size.x > 0.0 else GEOMETRY.close_rect()
		overlay.draw_circle(rect.get_center(),
			GEOMETRY.HOVER_CLOSE_RADIUS, GEOMETRY.HOVER_CLOSE_COLOR)
	if focus_key == "close":
		var rect := close_rect if close_rect.size.x > 0.0 else GEOMETRY.close_rect()
		overlay.draw_arc(rect.get_center(), GEOMETRY.HOVER_CLOSE_RADIUS + 4.0,
			0.0, TAU, 32, Color(0.55, 1.0, 0.8, 0.95), 2.0)


static func _draw_arrows(overlay, hover_key: String,
		left_rect: Rect2 = Rect2(), right_rect: Rect2 = Rect2(),
		focus_key: String = "") -> void:
	if hover_key == "left" or focus_key == "left":
		var rect := left_rect if left_rect.size.x > 0.0 else GEOMETRY.left_rect()
		overlay.draw_circle(rect.get_center(),
			GEOMETRY.HOVER_ARROW_RADIUS, GEOMETRY.HOVER_ARROW_COLOR)
	if focus_key == "left":
		var rect := left_rect if left_rect.size.x > 0.0 else GEOMETRY.left_rect()
		overlay.draw_arc(rect.get_center(), GEOMETRY.HOVER_ARROW_RADIUS + 4.0,
			0.0, TAU, 32, Color(0.55, 1.0, 0.8, 0.95), 2.0)
	if hover_key == "right" or focus_key == "right":
		var rect := right_rect if right_rect.size.x > 0.0 else GEOMETRY.right_rect()
		overlay.draw_circle(rect.get_center(),
			GEOMETRY.HOVER_ARROW_RADIUS, GEOMETRY.HOVER_ARROW_COLOR)
	if focus_key == "right":
		var rect := right_rect if right_rect.size.x > 0.0 else GEOMETRY.right_rect()
		overlay.draw_arc(rect.get_center(), GEOMETRY.HOVER_ARROW_RADIUS + 4.0,
			0.0, TAU, 32, Color(0.55, 1.0, 0.8, 0.95), 2.0)
