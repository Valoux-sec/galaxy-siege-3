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
		back_rect: Rect2 = Rect2(), close_rect: Rect2 = Rect2(),
		history_open: bool = false, history_page: int = 0) -> void:
	var font := HangarAssets.font()
	if history_open:
		_draw_history(overlay, font, state, history_page, hover_key, stage_size)
		return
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
	if state != null and not state.economy_history.is_empty():
		_draw_button(overlay, font, GEOMETRY.history_button_rect(stage_size),
			"history", DataStore.get_text(GEOMETRY.HISTORY_BUTTON_KEY, "default"),
			hover_key)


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


static func history_crystal_totals(state: ShipState) -> Dictionary:
	## Somme des gains et dépenses en cristaux ordinaires sur les entrées
	## conservées (les 100 dernières opérations).
	var gained := 0
	var spent := 0
	if state != null:
		for value in state.economy_history:
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var entry := value as Dictionary
			if str(entry.get("currency", "")) != "crystal":
				continue
			var amount := int(entry.get("amount", 0))
			if amount > 0:
				gained += amount
			elif amount < 0:
				spent += -amount
	return {"gained": gained, "spent": spent}


static func history_page_count(state: ShipState) -> int:
	if state == null or state.economy_history.is_empty():
		return 1
	var pages := int(ceil(float(state.economy_history.size())
		/ float(GEOMETRY.HISTORY_ROWS_PER_PAGE)))
	return maxi(1, pages)


static func history_page_entries(state: ShipState, page: int) -> Array:
	## Opérations de la page demandée, de la plus récente à la plus ancienne.
	if state == null:
		return []
	var entries: Array = state.economy_history
	var pages := history_page_count(state)
	var current := clampi(page, 0, pages - 1)
	var start := current * GEOMETRY.HISTORY_ROWS_PER_PAGE
	var result: Array = []
	for offset in range(GEOMETRY.HISTORY_ROWS_PER_PAGE):
		var index := entries.size() - 1 - (start + offset)
		if index < 0:
			break
		if typeof(entries[index]) == TYPE_DICTIONARY:
			result.append(entries[index])
	return result


static func history_entry_text(entry: Dictionary) -> String:
	var raw_detail: Variant = entry.get("detail", {})
	var detail: Dictionary = raw_detail if typeof(raw_detail) == TYPE_DICTIONARY else {}
	var kind := str(entry.get("kind", ""))
	var key := str(GEOMETRY.HISTORY_KIND_KEYS.get(kind, ""))
	if key.is_empty():
		return ""
	var template := DataStore.get_text(key, "default")
	match kind:
		"buy", "sell":
			return template % ProgressRules.module_name(
				int(detail.get("type", 0)), int(detail.get("level", 0)))
		"upgrade", "craft", "reward":
			return template % maxi(0, int(detail.get("level", 0)))
		"farm", "daily":
			return template % maxi(0, int(detail.get("wave", 0)))
	return template


static func history_amount_text(entry: Dictionary) -> String:
	var amount := int(entry.get("amount", 0))
	var currency := str(entry.get("currency", "crystal"))
	var text := ("+%d" % amount) if amount > 0 else str(amount)
	if currency != "crystal":
		text += " " + currency
	return text


static func history_balance_text(entry: Dictionary) -> String:
	var currency := str(entry.get("currency", "crystal"))
	var balance := maxi(0, int(entry.get("balance", 0)))
	if currency == "crystal":
		return DataStore.get_text(GEOMETRY.HISTORY_BALANCE_KEY, "default") % balance
	return DataStore.get_text(GEOMETRY.HISTORY_COLOR_BALANCE_KEY, "default") \
		% [currency, balance]


static func _draw_history(overlay, font: Font, state: ShipState, page: int,
		hover_key: String, stage_size: Vector2) -> void:
	var panel := GEOMETRY.history_panel_rect(stage_size)
	overlay.draw_rect(Rect2(Vector2.ZERO, stage_size), GEOMETRY.HISTORY_BACKDROP, true)
	overlay.draw_rect(panel, GEOMETRY.HISTORY_PANEL_FILL, true)
	overlay.draw_rect(panel, GEOMETRY.HISTORY_PANEL_BORDER, false,
		GEOMETRY.BUTTON_BORDER_WIDTH)
	var left := panel.position.x + GEOMETRY.HISTORY_PADDING
	overlay.draw_string(font,
		Vector2(left, panel.position.y + GEOMETRY.HISTORY_TITLE_OFFSET),
		DataStore.get_text(GEOMETRY.HISTORY_TITLE_KEY, "default"),
		HORIZONTAL_ALIGNMENT_LEFT,
		panel.size.x - GEOMETRY.HISTORY_TITLE_WIDTH_MARGIN,
		GEOMETRY.HISTORY_TITLE_SIZE, GEOMETRY.TITLE_COLOR)
	var totals := history_crystal_totals(state)
	var summary_y := panel.position.y + GEOMETRY.HISTORY_TOTALS_OFFSET
	overlay.draw_string(font, Vector2(left, summary_y),
		DataStore.get_text(GEOMETRY.HISTORY_TOTALS_KEY, "default")
			% [int(totals["gained"]), int(totals["spent"])],
		HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.HISTORY_TOTALS_WIDTH,
		GEOMETRY.HISTORY_ROW_SIZE, GEOMETRY.HISTORY_TOTALS_COLOR)
	var crystal_balance := state.crystals if state != null else 0
	overlay.draw_string(font,
		Vector2(panel.position.x + GEOMETRY.HISTORY_BALANCE_LINE_X, summary_y),
		DataStore.get_text(GEOMETRY.HISTORY_BALANCE_KEY, "default") % crystal_balance,
		HORIZONTAL_ALIGNMENT_RIGHT,
		panel.size.x - GEOMETRY.HISTORY_BALANCE_LINE_WIDTH_MARGIN,
		GEOMETRY.HISTORY_ROW_SIZE, GEOMETRY.HISTORY_BALANCE_TEXT_COLOR)
	var separator_y := panel.position.y + GEOMETRY.HISTORY_SEPARATOR_OFFSET_Y
	overlay.draw_line(Vector2(left, separator_y),
		Vector2(panel.end.x - GEOMETRY.HISTORY_PADDING, separator_y),
		GEOMETRY.HISTORY_PANEL_BORDER, GEOMETRY.BUTTON_BORDER_WIDTH)
	var pages := history_page_count(state)
	var current_page := clampi(page, 0, pages - 1)
	var entries := history_page_entries(state, current_page)
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		var row_y := panel.position.y + GEOMETRY.HISTORY_FIRST_ROW_OFFSET \
			+ float(index) * GEOMETRY.HISTORY_ROW_STEP
		overlay.draw_string(font, Vector2(left, row_y),
			history_entry_text(entry), HORIZONTAL_ALIGNMENT_LEFT,
			GEOMETRY.HISTORY_DESC_WIDTH, GEOMETRY.HISTORY_ROW_SIZE,
			GEOMETRY.CAREER_COLOR)
		var amount_color := GEOMETRY.HISTORY_AMOUNT_COLOR \
			if int(entry.get("amount", 0)) >= 0 else GEOMETRY.HISTORY_DEBIT_COLOR
		overlay.draw_string(font,
			Vector2(panel.position.x + GEOMETRY.HISTORY_AMOUNT_X, row_y),
			history_amount_text(entry), HORIZONTAL_ALIGNMENT_RIGHT,
			GEOMETRY.HISTORY_AMOUNT_WIDTH, GEOMETRY.HISTORY_ROW_SIZE, amount_color)
		overlay.draw_string(font,
			Vector2(panel.position.x + GEOMETRY.HISTORY_BALANCE_X, row_y),
			history_balance_text(entry), HORIZONTAL_ALIGNMENT_RIGHT,
			GEOMETRY.HISTORY_BALANCE_WIDTH, GEOMETRY.HISTORY_ROW_SIZE,
			GEOMETRY.HISTORY_BALANCE_TEXT_COLOR)
	_draw_button(overlay, font, GEOMETRY.history_close_rect(stage_size),
		"history_close", DataStore.get_text(GEOMETRY.HISTORY_CLOSE_KEY, "default"),
		hover_key, GEOMETRY.HISTORY_PANEL_BUTTON_SIZE)
	_draw_button(overlay, font, GEOMETRY.history_prev_rect(stage_size),
		"history_prev", DataStore.get_text(GEOMETRY.HISTORY_PREV_KEY, "default"),
		hover_key, GEOMETRY.HISTORY_PANEL_BUTTON_SIZE, current_page > 0)
	_draw_button(overlay, font, GEOMETRY.history_next_rect(stage_size),
		"history_next", DataStore.get_text(GEOMETRY.HISTORY_NEXT_KEY, "default"),
		hover_key, GEOMETRY.HISTORY_PANEL_BUTTON_SIZE, current_page < pages - 1)
	var page_size := GEOMETRY.HISTORY_PANEL_BUTTON_SIZE
	var controls_center_y := panel.end.y - GEOMETRY.HISTORY_CONTROLS_BOTTOM \
		+ GEOMETRY.HISTORY_CONTROL_HEIGHT * 0.5
	var page_baseline := controls_center_y \
		+ (font.get_ascent(page_size) - font.get_descent(page_size)) * 0.5
	overlay.draw_string(font,
		Vector2(panel.position.x + GEOMETRY.HISTORY_PAGE_LABEL_INSET, page_baseline),
		DataStore.get_text(GEOMETRY.HISTORY_PAGE_KEY, "default")
			% [current_page + 1, pages],
		HORIZONTAL_ALIGNMENT_CENTER,
		panel.size.x - GEOMETRY.HISTORY_PAGE_LABEL_INSET * 2.0,
		page_size, GEOMETRY.HISTORY_TOTALS_COLOR)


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
	overlay.draw_string(font, Vector2(GEOMETRY.ROW_X, GEOMETRY.BATTLE_TITLE_Y),
		DataStore.get_text(GEOMETRY.BATTLE_TITLE_KEY, "default"),
		HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.BATTLE_TITLE_SIZE,
		GEOMETRY.CAREER_TITLE_COLOR)
	var battles := battle_lines(state)
	for index in range(battles.size()):
		var battle_y := GEOMETRY.BATTLE_FIRST_Y + float(index) * GEOMETRY.BATTLE_ROW_STEP
		overlay.draw_string(font, Vector2(GEOMETRY.ROW_X, battle_y), str(battles[index]),
			HORIZONTAL_ALIGNMENT_LEFT, content_width, GEOMETRY.BATTLE_SIZE,
			GEOMETRY.CAREER_COLOR)


static func battle_lines(state: ShipState) -> Array:
	## Totaux de carrière et meilleur record personnel, depuis les rapports de
	## combat sauvegardés. Aucune valeur inventée si aucun combat n'a eu lieu.
	if state == null:
		return []
	var best := state.best_rating_record()
	return [
		DataStore.get_text("UI_RECORDS_BATTLES", "default") % [
			state.career_damage_dealt, state.career_damage_taken, state.career_kills],
		DataStore.get_text("UI_RECORDS_BEST", "default") % [
			int(best.get("rating", 0)), int(best.get("levelNumber", 0)),
			_format_frames(state.fastest_clear_frames())],
	]


static func _format_frames(frames: int) -> String:
	if frames <= 0:
		return "—"
	var seconds := int(frames / 60.0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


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
		label: String, hover_key: String, label_size: int = -1,
		enabled: bool = true) -> void:
	var hovered := enabled and hover_key == key
	if hovered:
		overlay.draw_circle(rect.get_center(), rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	overlay.draw_rect(rect, GEOMETRY.BUTTON_FILL_COLOR, true)
	var border := GEOMETRY.BUTTON_BORDER_COLOR
	if not enabled:
		border = GEOMETRY.HISTORY_DISABLED_COLOR
	elif hovered:
		border = GEOMETRY.BUTTON_BORDER_COLOR_HOVERED
	overlay.draw_rect(rect, border, false, GEOMETRY.BUTTON_BORDER_WIDTH)
	var size := label_size if label_size > 0 else GEOMETRY.LABEL_SIZE
	var baseline := rect.position.y + rect.size.y * 0.5 \
		+ (font.get_ascent(size) - font.get_descent(size)) * 0.5
	var color := GEOMETRY.LABEL_COLOR_IDLE
	if not enabled:
		color = GEOMETRY.HISTORY_DISABLED_COLOR
	elif hovered:
		color = GEOMETRY.LABEL_COLOR_HOVERED
	overlay.draw_string(font, Vector2(rect.position.x, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, color)
