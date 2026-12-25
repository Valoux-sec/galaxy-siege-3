## Dessin de l'atelier (`craft`), aucune état dedans.
##
## Les méthodes sont statiques et reçoivent le `Control` à dessiner plus les
## valeurs d'état en paramètre. `description_lines()` est implémenté ici en
## `description_lines(module)` : l'overlay garde un `description_lines()` public
## qui y renvoie, pour que `menu_tests.gd` continue de l'appeler par nom.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/craft/craft_geometry.gd")
const FX := preload("res://scripts/ui/screen_fx.gd")


static func draw(overlay, state: ShipState, preview: ShipModule,
		remaining_values: Dictionary, allocated_values: Dictionary,
		engineers_used: int, alert_timer: float, error_text: String,
		fly_texts: Array, hover_key: String,
		layout_offset: Vector2 = Vector2.ZERO,
		right_offset: Vector2 = Vector2.ZERO,
		hover_rect: Rect2 = Rect2(),
		focus_key: String = "", focus_rect: Rect2 = Rect2(),
		show_focus: bool = false,
		comparison: Dictionary = {}, confirm_open: bool = false,
		confirm_focus: String = "", confirm_hover: String = "",
		confirm_title: String = "", confirm_text: String = "",
		craft_fx_timer: float = 0.0,
		stage_size: Vector2 = Vector2(App.STAGE_SIZE)) -> void:
	## Point d'entrée unique appelé par `CraftOverlay._draw()`.
	## Toutes les valeurs affichées sont calculées par l'overlay (règles de
	## l'original) et passées ici : le skin ne recalcule rien.
	if state == null:
		return
	_draw_preview(overlay, state, preview, layout_offset)
	_draw_remaining_counts(overlay, remaining_values, right_offset)
	_draw_allocation_counts(overlay, allocated_values, layout_offset)
	_draw_engineers(overlay, state, engineers_used, alert_timer, layout_offset)
	_draw_message(overlay, error_text, layout_offset)
	_draw_description(overlay, state, preview, layout_offset, comparison)
	_draw_fly_texts(overlay, fly_texts)
	_draw_craft_fx(overlay, layout_offset, craft_fx_timer)
	if confirm_open:
		## Dialogue modal au-dessus de tout l'atelier : l'aperçu reste lisible
		## derrière le voile sombre.
		FX.draw_confirm(overlay, stage_size, confirm_title, confirm_text,
			confirm_focus, confirm_hover, GEOMETRY.FOCUS_COLOR)
	else:
		_draw_hover(overlay, hover_key, hover_rect)
		if show_focus and not focus_key.is_empty():
			_draw_focus(overlay, focus_key, focus_rect)


static func _draw_craft_fx(overlay, layout_offset: Vector2, timer: float) -> void:
	## Éclats de réussite autour de l'aperçu : nuls hors fabrication.
	if timer <= 0.0:
		return
	var progress := clampf(1.0 - timer / GEOMETRY.CRAFT_FX_DURATION, 0.0, 1.0)
	if progress <= 0.0 or progress >= 1.0:
		return
	FX.draw_burst(overlay, GEOMETRY.preview_position() + layout_offset,
		progress, GEOMETRY.FLY_OK, 88.0, 10, 2.0)


static func preview_range_radius(range_value: float) -> float:
	## Rayon effectivement dessiné : les portées normales sont conservées, les
	## très grandes portées saturent au bord du stage.
	return clampf(range_value, 0.0, GEOMETRY.MAX_PREVIEW_RANGE)


static func _draw_preview(overlay, state: ShipState, preview: ShipModule,
		layout_offset: Vector2 = Vector2.ZERO) -> void:
	if preview == null:
		return
	var preview_position := GEOMETRY.preview_position() + layout_offset
	var range_value := float(preview.stat("range", 0))
	if range_value > 0.0:
		overlay.draw_arc(preview_position,
			preview_range_radius(range_value), 0.0, TAU, GEOMETRY.RANGE_ARC_POINTS,
			GEOMETRY.RANGE_COLOR, GEOMETRY.RANGE_WIDTH, true)
	# Module.getNew place le module à alpha 0.5 dans CraftRoom.updateModule.
	HangarAssets.draw_layers(overlay, preview_position,
		HangarAssets.mounted_layers(preview,
			state.ship_level if state != null else preview.level),
		GEOMETRY.PREVIEW_LAYER_SCALE, GEOMETRY.PREVIEW_ALPHA)


static func _draw_fly_texts(overlay, fly_texts: Array) -> void:
	## `FlyText` : le texte monte et s'efface au-dessus du bouton cliqué.
	var font_asset := HangarAssets.font()
	for entry in fly_texts:
		var timer := float(entry["timer"])
		var position: Vector2 = entry["position"]
		var color := Color(GEOMETRY.FLY_ERROR.r, GEOMETRY.FLY_ERROR.g, GEOMETRY.FLY_ERROR.b,
				minf(1.0, timer * GEOMETRY.FLY_FADE)) \
			if bool(entry.get("error", true)) \
			else Color(GEOMETRY.FLY_OK.r, GEOMETRY.FLY_OK.g, GEOMETRY.FLY_OK.b,
				minf(1.0, timer * GEOMETRY.FLY_FADE))
		var text := str(entry["text"])
		var baseline := position + Vector2(-GEOMETRY.FLY_DX,
			-GEOMETRY.FLY_BASE_DY - (0.9 - timer) * GEOMETRY.FLY_RISE)
		overlay.draw_string(font_asset, baseline + Vector2(1, 1), text,
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.FLY_WIDTH, GEOMETRY.FLY_SIZE,
			GEOMETRY.FLY_SHADOW)
		overlay.draw_string(font_asset, baseline, text,
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.FLY_WIDTH, GEOMETRY.FLY_SIZE, color)


static func _draw_counter(overlay, text: String, position: Vector2,
		alignment: int, width: float, alpha: float = 0.95) -> void:
	## Champs `crystalls*` (bordure alpha 0,46/0,53) : texte clair et ombre.
	var font_asset := HangarAssets.font()
	overlay.draw_string(font_asset, position + Vector2(1, 1), text, alignment, width,
		GEOMETRY.COUNTER_SIZE,
		Color(GEOMETRY.COUNTER_SHADOW.r, GEOMETRY.COUNTER_SHADOW.g,
			GEOMETRY.COUNTER_SHADOW.b, GEOMETRY.COUNTER_SHADOW.a * alpha))
	overlay.draw_string(font_asset, position, text, alignment, width,
		GEOMETRY.COUNTER_SIZE,
		Color(GEOMETRY.COUNTER_TEXT.r, GEOMETRY.COUNTER_TEXT.g,
			GEOMETRY.COUNTER_TEXT.b, GEOMETRY.COUNTER_TEXT.a * alpha))


static func _draw_remaining_counts(overlay, remaining_values: Dictionary,
		right_offset: Vector2 = Vector2.ZERO) -> void:
	## `crystollsG/R/B` : `x(cristaux restants)`, à gauche du cristal d'ajout.
	for color in GEOMETRY.ROW_ORDER:
		var y: float = GEOMETRY.REMAINING_Y[color]
		_draw_counter(overlay, "x%d" % int(remaining_values.get(color, 0)),
			Vector2(GEOMETRY.REMAINING_X + right_offset.x, y + GEOMETRY.REMAINING_DY),
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.REMAINING_WIDTH)


static func _draw_allocation_counts(overlay, allocated_values: Dictionary,
		layout_offset: Vector2 = Vector2.ZERO) -> void:
	## `crystollsGa/Ra/Ba` : `x(cristaux alloués)`, sur la plateforme.
	for color in GEOMETRY.ROW_ORDER:
		var x: float = GEOMETRY.SLOT_X[color] + layout_offset.x
		_draw_counter(overlay, "x%d" % int(allocated_values.get(color, 0)),
			Vector2(x - GEOMETRY.SLOT_DX, GEOMETRY.SLOT_Y),
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.SLOT_WIDTH)


static func _draw_engineers(overlay, state: ShipState, used: int,
		alert_timer: float, layout_offset: Vector2 = Vector2.ZERO) -> void:
	var label := DataStore.get_text("INGENERS", "default").replace("\n", " ")
	if label.is_empty():
		label = GEOMETRY.ENGINEERS_FALLBACK_LABEL
	var engineers_pos := GEOMETRY.engineers_position() + layout_offset
	if alert_timer > 0.0:
		_draw_counter(overlay, "%s %d/%d" % [label, used, state.engineers],
			Vector2(engineers_pos.x - GEOMETRY.ENGINEERS_DX,
				engineers_pos.y + GEOMETRY.ENGINEERS_DY),
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.ENGINEERS_WIDTH,
			GEOMETRY.COUNTER_ALPHA_ALERT)
		overlay.draw_rect(Rect2(engineers_pos.x - GEOMETRY.ENGINEERS_DX,
			engineers_pos.y - GEOMETRY.ENGINEERS_ALERT_DY,
			GEOMETRY.ENGINEERS_WIDTH, GEOMETRY.ENGINEERS_ALERT_HEIGHT),
			GEOMETRY.ENGINEERS_ALERT_FILL, true)
	else:
		_draw_counter(overlay, "%s %d/%d" % [label, used, state.engineers],
			Vector2(engineers_pos.x - GEOMETRY.ENGINEERS_DX,
				engineers_pos.y + GEOMETRY.ENGINEERS_DY),
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.ENGINEERS_WIDTH,
			GEOMETRY.COUNTER_ALPHA_IDLE)


static func _draw_message(overlay, error_text: String,
		layout_offset: Vector2 = Vector2.ZERO) -> void:
	if error_text.is_empty():
		return
	var lines := error_text.split("\n")
	var font_asset := HangarAssets.font()
	var origin := GEOMETRY.message_position() + layout_offset
	var y := origin.y - (lines.size() - 1) * GEOMETRY.MESSAGE_LINE_DY
	for line in lines:
		overlay.draw_string(font_asset, Vector2(origin.x - GEOMETRY.MESSAGE_DX, y), line,
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.MESSAGE_WIDTH, GEOMETRY.MESSAGE_SIZE,
			GEOMETRY.MESSAGE_COLOR)
		y += GEOMETRY.MESSAGE_LINE_STEP


static func description_lines(preview: ShipModule) -> Array:
	## Lignes de `Module.getDescText()` affichées par l'atelier. Le type 50 n'a
	## ni capacité ni carburant ; sa recharge de 90 frames vaut 1.50 s.
	if preview == null:
		return []
	var lines: Array = [
		DataStore.get_text("UI_CRAFT_DESC_PRICE", "default") % preview.price,
		DataStore.get_text("UI_CRAFT_DESC_HP", "default") % int(preview.stat("HP", 0)),
		DataStore.get_text("UI_CRAFT_DESC_DAMAGE", "default") % int(preview.stat("damage", 0)),
		DataStore.get_text("UI_CRAFT_DESC_RANGE", "default") % int(preview.stat("range", 0)),
	]
	var delay := int(preview.stat("delay", 0))
	if delay > 0:
		lines.append(DataStore.get_text("UI_CRAFT_DESC_RELOAD", "default") % (float(delay) / 60.0))
	return lines


static func _draw_description(overlay, state: ShipState, preview: ShipModule,
		layout_offset: Vector2 = Vector2.ZERO, comparison: Dictionary = {}) -> void:
	if preview == null:
		return
	var panel := HangarAssets.texture(GEOMETRY.DESC_PANEL_TEXTURE)
	if panel != null:
		var panel_size := HangarAssets.display_size(panel)
		overlay.draw_texture_rect(panel,
			Rect2(GEOMETRY.desc_panel_position() + layout_offset - panel_size / 2.0, panel_size), false,
			Color(1, 1, 1, 0.95))
	var portrait := HangarAssets.texture(GEOMETRY.DESC_PORTRAIT_TEXTURE)
	if portrait != null:
		var portrait_size := HangarAssets.display_size(portrait)
		overlay.draw_set_transform(GEOMETRY.desc_portrait_position() + layout_offset, 0.0,
			Vector2(GEOMETRY.DESC_PORTRAIT_SCALE, GEOMETRY.DESC_PORTRAIT_SCALE))
		overlay.draw_texture_rect(portrait, Rect2(-portrait_size / 2.0, portrait_size),
			false, Color(1, 1, 1, 0.95))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font_asset := HangarAssets.font()
	# Module.getTitle : `<nom> <LEVEL_D>` ; les lignes de getDescText occupent
	# les quatre coins du panneau puis la cinquième ligne, sous les autres.
	var title := DataStore.get_text(preview.name_key, "default")
	if title.is_empty():
		title = preview.name_key
	var level_text := DataStore.get_text("LEVEL_D", "default")
	if level_text.is_empty():
		level_text = GEOMETRY.DESC_TITLE_FALLBACK_LEVEL
	overlay.draw_string(font_asset, GEOMETRY.DESC_TITLE_POSITION + layout_offset,
		"%s %s" % [title, level_text.replace("%", str(preview.level))],
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.DESC_TITLE_WIDTH, GEOMETRY.DESC_TITLE_SIZE,
		GEOMETRY.DESC_TITLE_COLOR)
	var lines := description_lines(preview)
	# Index des lignes de `description_lines` : prix, PV, dégâts, portée, recharge.
	var delta_keys := ["", "HP", "damage", "range", "delay"]
	for index in mini(lines.size(), GEOMETRY.DESC_LINES.size()):
		var position: Vector2 = GEOMETRY.DESC_LINES[index] + layout_offset
		var line_text := str(lines[index])
		overlay.draw_string(font_asset, position, line_text,
			HORIZONTAL_ALIGNMENT_LEFT, GEOMETRY.DESC_LINE_WIDTH, GEOMETRY.DESC_LINE_SIZE,
			GEOMETRY.DESC_TEXT_COLOR)
		if comparison.is_empty() or index <= 0 or index >= delta_keys.size():
			continue
		var delta_key := str(delta_keys[index])
		if not comparison.has(delta_key):
			continue
		var delta_value := float(comparison[delta_key])
		var delta_text := ""
		var better := delta_value > 0.0
		if delta_key == "delay":
			delta_text = " (%+.2f s)" % (delta_value / 60.0)
			better = delta_value < 0.0
		else:
			delta_text = " (%+d)" % int(delta_value)
		var line_width := font_asset.get_string_size(line_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, GEOMETRY.DESC_LINE_SIZE).x
		var delta_size := GEOMETRY.DESC_LINE_SIZE
		while delta_size > 7 and line_width + font_asset.get_string_size(delta_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, delta_size).x > GEOMETRY.DESC_LINE_WIDTH:
			delta_size -= 1
		var delta_width := font_asset.get_string_size(delta_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, delta_size).x
		if line_width + delta_width > GEOMETRY.DESC_LINE_WIDTH + 0.01:
			continue
		var delta_color := FX.delta_color(better)
		overlay.draw_string(font_asset, Vector2(position.x + line_width + 2.0, position.y),
			delta_text, HORIZONTAL_ALIGNMENT_LEFT, delta_width + 1.0, delta_size,
			delta_color)


static func _draw_hover(overlay, hover_key: String,
		hover_rect: Rect2 = Rect2()) -> void:
	var rect := hover_rect if hover_rect.size.x > 0.0 else GEOMETRY.hover_rect(hover_key)
	if rect.size.x > 0.0:
		overlay.draw_rect(rect, GEOMETRY.HOVER_COLOR, false, GEOMETRY.HOVER_WIDTH)


static func _draw_focus(overlay, focus_key: String,
		focus_rect: Rect2 = Rect2()) -> void:
	## Anneau de sélection clavier/manette : double contour clair sur ombre.
	var rect := focus_rect if focus_rect.size.x > 0.0 else GEOMETRY.hover_rect(focus_key)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var outer := rect.grow(GEOMETRY.FOCUS_GROW)
	overlay.draw_rect(outer, GEOMETRY.FOCUS_SHADOW, false,
		GEOMETRY.FOCUS_WIDTH + 2.0)
	overlay.draw_rect(outer, GEOMETRY.FOCUS_COLOR, false, GEOMETRY.FOCUS_WIDTH)
	overlay.draw_rect(rect.grow(GEOMETRY.FOCUS_GROW + 2.0), GEOMETRY.FOCUS_INNER,
		false, 1.0)