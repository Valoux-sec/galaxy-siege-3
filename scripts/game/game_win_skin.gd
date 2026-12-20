extends RefCounted
## Dessin du panneau de fin de mission de campagne (victoire et défaite).
##
## Toutes les données viennent de `win_panel_model.gd` (télémétrie réelle,
## ventilation des récompenses, états des cartes). Ce skin ne garde aucun état :
## le temps d'animation (`win_time`), la sélection (`reward_selected`) et le
## survol (`mouse_position`) sont passés par `game_ui.gd` / `game_screen.gd`.
##
## Style : fenêtre sombre à coins vifs, accents cyan/or, tuiles de statistiques,
## cartes d'amélioration entièrement tactiles. Aucun cercle ni arc : coches,
## flèches et icônes sont des polygones vectoriels ; les seules textures sont
## les aperçus de modules. Pas de `class_name` (absent d'un export PCK).

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")
const WIN_MODEL := preload("res://scripts/game/win_panel_model.gd")
const BATTLE_REPORT := preload("res://scripts/game/battle_report.gd")

const COL_SCRIM := Color(0.006, 0.012, 0.024, 0.955)
const COL_PANEL := Color(0.026, 0.042, 0.066, 0.992)
const COL_HEADER := Color(0.038, 0.070, 0.104, 0.996)
const COL_FOOTER := Color(0.020, 0.034, 0.054, 0.996)
const COL_TILE := Color(0.034, 0.058, 0.088, 0.97)
const COL_TILE_BORDER := Color(0.23, 0.48, 0.58, 0.55)
const COL_BORDER := Color(0.32, 0.86, 0.92, 0.96)
const COL_INNER_BORDER := Color(0.22, 0.58, 0.68, 0.42)
const COL_SEP := Color(0.26, 0.66, 0.76, 0.42)
const COL_ACCENT := Color(1.0, 0.80, 0.26, 0.98)
const COL_TEAL := Color(0.34, 0.88, 0.92, 0.98)
const COL_CYAN := Color(0.56, 0.92, 1.0, 0.98)
const COL_TITLE := Color(0.88, 0.98, 1.0, 1.0)
const COL_SECTOR := Color(0.66, 0.88, 0.95, 0.96)
const COL_TEXT := Color(0.93, 0.98, 1.0, 0.98)
const COL_MUTED := Color(0.62, 0.78, 0.86, 0.92)
const COL_DIM := Color(0.48, 0.60, 0.68, 0.88)
const COL_GREEN := Color(0.42, 0.96, 0.72, 0.98)
const COL_GOLD := Color(1.0, 0.86, 0.42, 0.98)
const COL_ORANGE := Color(1.0, 0.64, 0.32, 0.98)
const COL_RED := Color(1.0, 0.50, 0.42, 0.96)
const COL_RED_DIM := Color(0.62, 0.28, 0.26, 0.72)
const COL_SECTION := Color(0.72, 0.92, 0.98, 0.98)
const COL_REWARD_BG := Color(0.050, 0.062, 0.070, 0.97)
const COL_REWARD_BORDER := Color(0.62, 0.50, 0.20, 0.72)
const COL_CARD := Color(0.042, 0.070, 0.102, 0.98)
const COL_CARD_HOVER := Color(0.060, 0.105, 0.145, 0.99)
const COL_CARD_SELECTED := Color(0.072, 0.150, 0.155, 0.99)
const COL_CARD_WARN := Color(0.085, 0.072, 0.050, 0.98)
const COL_CARD_OWNED := Color(0.050, 0.062, 0.078, 0.96)
const COL_CARD_LOCKED := Color(0.070, 0.056, 0.062, 0.96)
const COL_CARD_BORDER := Color(0.26, 0.62, 0.70, 0.72)
const COL_BORDER_BRIGHT := Color(0.52, 0.94, 0.98, 0.96)
const COL_WARN_BORDER := Color(0.88, 0.56, 0.22, 0.88)
const COL_OWNED_BORDER := Color(0.34, 0.42, 0.48, 0.72)
const COL_BUTTON := Color(0.055, 0.270, 0.225, 0.995)
const COL_BUTTON_HOVER := Color(0.075, 0.350, 0.290, 0.995)
const COL_BUTTON_BORDER := Color(0.44, 0.98, 0.82, 0.96)
const COL_BUTTON_INNER := Color(0.75, 1.0, 0.94, 0.35)
const COL_BUTTON_TEXT := Color(0.96, 1.0, 0.98, 1.0)
const COL_BUTTON_ICON := Color(0.84, 1.0, 0.93, 1.0)


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


static func _layout(geom) -> Dictionary:
	var panel: Rect2 = geom.panel
	var inner := Rect2(panel.position + Vector2(16.0, 16.0),
		panel.size - Vector2(32.0, 32.0))
	var left_x := inner.position.x
	var left_w := floorf(inner.size.x * GEOMETRY.WIN_END_LEFT_RATIO)
	var right_x := left_x + left_w + GEOMETRY.WIN_END_COLUMN_GAP
	var right_w := maxf(0.0, inner.end.x - right_x)
	return {
		"panel": panel,
		"inner": inner,
		"left_x": left_x,
		"left_w": left_w,
		"right_x": right_x,
		"right_w": right_w,
		"footer_y": panel.end.y - GEOMETRY.WIN_END_FOOTER_HEIGHT,
	}


static func _fit_size(font: Font, text: String, width: float,
		size_value: int, min_size: int) -> int:
	var result := size_value
	while result > min_size and font.get_string_size(text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, result).x > width:
		result -= 1
	return result


static func _fit_text(font: Font, text: String, width: float,
		size_value: int, min_size: int) -> Dictionary:
	## Réduit la police puis, si nécessaire seulement, tronque avec « ... » :
	## aucun texte dessiné ne dépasse la largeur de sa zone (audit de mise en
	## page strict et libellés FR/RU longs sur mobile).
	var result := _fit_size(font, text, width, size_value, min_size)
	var shown := text
	if width > 0.0 and font.get_string_size(shown,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, result).x > width:
		while shown.length() > 1 and font.get_string_size(shown + "...",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, result).x > width:
			shown = shown.substr(0, shown.length() - 1)
		shown = shown.strip_edges() + "..."
	return {"text": shown, "size": result}


static func _draw_text(canvas, font: Font, position: Vector2, text: String,
		width: float, size_value: int, min_size: int, color: Color,
		alignment: int = HORIZONTAL_ALIGNMENT_LEFT,
		outline_color: Color = Color(0, 0, 0, 0), outline_size: int = 0) -> int:
	if width <= 0.0 or text.is_empty():
		return min_size
	var fitted := _fit_text(font, text, width, size_value, min_size)
	var shown := str(fitted.get("text", ""))
	var used := int(fitted.get("size", size_value))
	if outline_size > 0:
		canvas.draw_string_outline(font, position, shown, alignment, width,
			used, outline_size, outline_color)
	canvas.draw_string(font, position, shown, alignment, width, used, color)
	return used


static func _baseline(center_y: float, font: Font, size_value: int) -> float:
	return center_y + float(font.get_ascent(size_value)) * 0.36


static func _draw_corner_marks(canvas, rect: Rect2, length: float,
		color: Color, thickness: float = 2.0) -> void:
	var w := minf(length, rect.size.x * 0.5)
	var h := minf(length, rect.size.y * 0.5)
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, w, thickness), color, true)
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, thickness, h), color, true)
	canvas.draw_rect(Rect2(rect.end.x - w, rect.position.y, w, thickness), color, true)
	canvas.draw_rect(Rect2(rect.end.x - thickness, rect.position.y, thickness, h), color, true)
	canvas.draw_rect(Rect2(rect.position.x, rect.end.y - thickness, w, thickness), color, true)
	canvas.draw_rect(Rect2(rect.position.x, rect.end.y - h, thickness, h), color, true)
	canvas.draw_rect(Rect2(rect.end.x - w, rect.end.y - thickness, w, thickness), color, true)
	canvas.draw_rect(Rect2(rect.end.x - thickness, rect.end.y - h, thickness, h), color, true)


static func _draw_check(canvas, center: Vector2, scale_value: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-8.6, 0.4) * scale_value,
		center + Vector2(-2.0, 7.0) * scale_value,
		center + Vector2(8.8, -6.2) * scale_value,
		center + Vector2(6.6, -8.4) * scale_value,
		center + Vector2(-2.1, 2.2) * scale_value,
		center + Vector2(-6.4, -2.1) * scale_value,
	]), color)


static func _draw_arrow_icon(canvas, center: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(center.x - 9.0, center.y - 2.0, 11.0, 4.0), color, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(1.0, -6.5), center + Vector2(8.5, 0.0),
		center + Vector2(1.0, 6.5),
	]), color)


static func _draw_dash(canvas, center: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(center.x - 5.0, center.y - 1.5, 10.0, 3.0), color, true)


static func _draw_module_placeholder(canvas, at: Vector2, scale_value: float) -> void:
	var s := 14.0 * scale_value
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -s), at + Vector2(s, 0),
		at + Vector2(0, s), at + Vector2(-s, 0),
	]), Color(0.28, 0.62, 0.68, 0.28 * scale_value))
	canvas.draw_rect(Rect2(at.x - s * 0.55, at.y - s * 0.55, s * 1.1, s * 1.1),
		Color(0.46, 0.82, 0.88, 0.55 * scale_value), false, 1.0)


static func _draw_module_icon(canvas, controller, info: Dictionary,
		at: Vector2, scale_mul: float) -> void:
	## Aperçu réel du module (mêmes couches que le hangar), sans barre de PV.
	if scale_mul <= 0.05 or controller == null or controller.ship == null \
			or controller.ship.source_state == null:
		_draw_module_placeholder(canvas, at, maxf(0.35, scale_mul))
		return
	var profile = controller.ship.source_state
	var type_id := int(info.get("type_id", -1))
	var level := int(info.get("level", 1))
	if str(info.get("state", "")) == "missing" or level < 1:
		_draw_module_placeholder(canvas, at, maxf(0.35, scale_mul))
		return
	var module = profile.catalog.make_module(type_id, level) if profile.catalog != null else null
	if module == null:
		_draw_module_placeholder(canvas, at, maxf(0.35, scale_mul))
		return
	var drew := false
	for value in HangarAssets.module_layers(module, profile.ship_level):
		var layer: Dictionary = value
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		var texture_size := HangarAssets.display_size(texture)
		var layer_scale: Vector2 = layer.get("scale", Vector2.ONE)
		var icon_offset: Vector2 = layer.get("offset", Vector2.ZERO)
		if icon_offset == GEOMETRY.HEALTH_BAR_OFFSET \
				and layer_scale == GEOMETRY.HEALTH_BAR_SCALE:
			continue
		var layer_rotation := float(layer.get("rotation", 0.0))
		var scale_value := float(GEOMETRY.WIN_MODULE_SCALE) * scale_mul
		canvas.draw_set_transform(at, float(GEOMETRY.WIN_MODULE_ROTATION) + layer_rotation,
			Vector2(scale_value, scale_value) * layer_scale)
		var tint: Color = GEOMETRY.WIN_SLOT_TINT
		tint.a *= clampf(scale_mul / 0.78, 0.0, 1.0)
		canvas.draw_texture_rect(texture, Rect2(-texture_size / 2.0, texture_size),
			false, tint)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		drew = true
	if not drew:
		_draw_module_placeholder(canvas, at, maxf(0.35, scale_mul))


## --- Cadre et en-tête ---------------------------------------------------------

static func _draw_scrim(overlay, geom, stage_size: Vector2) -> void:
	var height := maxf(geom.scrim.size.y, 480.0)
	overlay.draw_rect(Rect2(0.0, 0.0, stage_size.x, height), COL_SCRIM, true)
	overlay.draw_rect(Rect2(0.0, 0.0, stage_size.x, 42.0),
		Color(0.0, 0.0, 0.0, 0.22), true)
	overlay.draw_rect(Rect2(0.0, height - 54.0, stage_size.x, 54.0),
		Color(0.0, 0.0, 0.0, 0.24), true)


static func _draw_frame(canvas, rect: Rect2, win_time: float) -> void:
	canvas.draw_rect(rect, COL_PANEL, true)
	var header_h := GEOMETRY.WIN_END_HEADER_HEIGHT
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, header_h)), COL_HEADER, true)
	var footer_y := rect.end.y - GEOMETRY.WIN_END_FOOTER_HEIGHT
	canvas.draw_rect(Rect2(rect.position.x, footer_y, rect.size.x,
		GEOMETRY.WIN_END_FOOTER_HEIGHT), COL_FOOTER, true)
	# Liseré supérieur et séparateurs.
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 2.0),
		Color(0.32, 0.86, 0.94, 0.78), true)
	canvas.draw_rect(Rect2(rect.position.x + 14.0, rect.position.y + header_h,
		rect.size.x - 28.0, 1.0), COL_SEP, true)
	canvas.draw_rect(Rect2(rect.position.x + 14.0, footer_y,
		rect.size.x - 28.0, 1.0), COL_SEP, true)
	# Reflet discret qui parcourt la séparation d'en-tête.
	var span := maxf(1.0, rect.size.x - 140.0)
	var phase := fposmod(maxf(0.0, win_time), 5.0) / 5.0
	var glint_x := rect.position.x + 14.0 + phase * span
	canvas.draw_rect(Rect2(glint_x, rect.position.y + header_h - 1.0, 72.0, 2.0),
		Color(0.72, 0.98, 1.0, 0.55), true)
	canvas.draw_rect(rect.grow(-5.0), COL_INNER_BORDER, false, 1.0)
	_draw_corner_marks(canvas, rect, 12.0, COL_ACCENT, 2.0)
	canvas.draw_rect(rect, COL_BORDER, false, 1.0)


static func _sector_line(controller, report: Dictionary) -> String:
	var m := WIN_MODEL.metrics(controller, report)
	var time_text := str(m.duration)
	var best := int(report.get("bestRating", report.get("rating", 0)))
	if best > 0:
		var record := _t("UI_WIN_RECORD") % best
		if bool(report.get("newRecord", false)):
			record = "★ " + record
		time_text += "  ·  " + record
	var level_number := int(controller.state.level_number) if controller != null else 0
	return _t("UI_WIN_SECTOR") % [level_number, time_text]


static func _draw_header(canvas, font: Font, geom, won: bool, sector_text: String) -> void:
	var panel: Rect2 = geom.panel
	var title := _t("UI_WIN_TITLE_WON" if won else "UI_WIN_TITLE_LOST")
	var title_w := maxf(80.0, panel.size.x - 140.0)
	var title_pos := Vector2(geom.title.x - title_w * 0.5, geom.title.y)
	var fitted := _fit_text(font, title, title_w, 24, 14)
	var title_size := int(fitted.size)
	var shown := str(fitted.text)
	canvas.draw_string_outline(font, title_pos, shown, HORIZONTAL_ALIGNMENT_CENTER,
		title_w, title_size, 3, Color(0.02, 0.04, 0.07, 0.95))
	canvas.draw_string(font, Vector2(geom.title.x - title_w * 0.5, geom.title.y),
		shown, HORIZONTAL_ALIGNMENT_CENTER, title_w, title_size,
		COL_TITLE if won else COL_RED)
	var sector: Rect2 = geom.sector
	_draw_text(canvas, font, sector.position, sector_text, sector.size.x,
		10, 7, COL_SECTOR, HORIZONTAL_ALIGNMENT_CENTER)


## --- Blocs de statistiques ----------------------------------------------------

static func _draw_section_title(canvas, font: Font, title: String,
		x: float, baseline: float, width: float, accent: Color,
		size_value: int = 8, min_size: int = 6) -> void:
	if width <= 10.0:
		return
	canvas.draw_rect(Rect2(x, baseline - 8.0, 3.0, 9.0), accent, true)
	_draw_text(canvas, font, Vector2(x + 9.0, baseline), title, width - 9.0,
		size_value, min_size, COL_SECTION)


static func _draw_tile(canvas, font: Font, rect: Rect2, label: String,
		value: String, sub: String, accent: Color, value_color: Color = COL_TEXT) -> void:
	if rect.size.x <= 8.0 or rect.size.y <= 8.0:
		return
	canvas.draw_rect(rect, COL_TILE, true)
	canvas.draw_rect(rect, COL_TILE_BORDER, false, 1.0)
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, 3.0, rect.size.y),
		accent, true)
	var text_x := rect.position.x + 10.0
	var text_w := maxf(8.0, rect.size.x - 14.0)
	if not sub.is_empty():
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + 11.0), label,
			text_w, 7, 5, COL_MUTED)
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + 25.0), value,
			text_w, 10, 6, value_color)
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + 38.0), sub,
			text_w, 7, 5, COL_GOLD)
	else:
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + 14.0), label,
			text_w, 8, 6, COL_MUTED)
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + rect.size.y - 10.0),
			value, text_w, 14, 8, value_color)


static func _draw_combat_tiles(canvas, font: Font, m: Dictionary, area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var gap := 6.0
	var col_w := (area.size.x - gap * 3.0) / 4.0
	var row_h := GEOMETRY.WIN_END_TILE_HEIGHT
	var y1 := area.position.y
	var y2 := y1 + row_h + gap
	var legacy := bool(m.get("legacy", false))
	var shots := int(m.get("shots_value", 0))
	var accuracy_text := "—"
	if not legacy:
		accuracy_text = _t("UI_WIN_NA") if shots <= 0 else "%d%%" % int(m.get("accuracy", 0))
	var x1 := area.position.x
	_draw_tile(canvas, font, Rect2(x1, y1, col_w, row_h),
		_t("UI_WIN_STAT_DURATION"), str(m.get("duration", "—")), "", COL_TEAL, COL_TITLE)
	_draw_tile(canvas, font, Rect2(x1 + col_w + gap, y1, col_w, row_h),
		_t("UI_WIN_STAT_DEALT"), str(m.get("damage_dealt", "—")), "", COL_ORANGE, COL_GOLD)
	_draw_tile(canvas, font, Rect2(x1 + (col_w + gap) * 2.0, y1, col_w, row_h),
		_t("UI_WIN_STAT_TAKEN"), str(m.get("damage_taken", "—")), "", COL_RED, COL_TEXT)
	_draw_tile(canvas, font, Rect2(x1 + (col_w + gap) * 3.0, y1, col_w, row_h),
		_t("UI_WIN_STAT_KILLS"), str(m.get("kills", "—")), "", COL_TEAL, COL_TITLE)
	_draw_tile(canvas, font, Rect2(x1, y2, col_w, row_h),
		_t("UI_WIN_STAT_SHOTS"), str(m.get("shots", "—")), "", COL_CYAN, COL_TITLE)
	_draw_tile(canvas, font, Rect2(x1 + col_w + gap, y2, col_w, row_h),
		_t("UI_WIN_STAT_ACCURACY"), accuracy_text, "", COL_CYAN, COL_GOLD)
	var best_sub := "—"
	if bool(m.get("has_weapon", false)):
		best_sub = _t("UI_WIN_BEST_DAMAGE") % int(m.get("best_damage", 0))
	var best_w := col_w * 2.0 + gap
	_draw_tile(canvas, font, Rect2(x1 + (col_w + gap) * 2.0, y2, best_w, row_h),
		_t("UI_WIN_BEST"), str(m.get("best_weapon", "—")), best_sub, COL_GOLD, COL_TITLE)


static func _draw_objectives(canvas, font: Font, objs: Dictionary, area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var items: Array = objs.get("items", [])
	var count := maxi(1, items.size())
	var gap := 6.0
	var chip_w := (area.size.x - gap * float(count - 1)) / float(count)
	var legacy := bool(objs.get("legacy", false))
	for index in range(items.size()):
		var item: Dictionary = items[index]
		var rect := Rect2(area.position.x + float(index) * (chip_w + gap),
			area.position.y, chip_w, area.size.y)
		var earned := (not legacy) and bool(item.get("earned", false))
		var bg := Color(0.032, 0.070, 0.060, 0.96)
		var border := Color(0.22, 0.78, 0.58, 0.82)
		var accent := COL_GREEN
		var sub := _t("UI_WIN_OBJ_EARNED") % int(item.get("bonus", 0))
		if legacy:
			bg = Color(0.040, 0.052, 0.066, 0.96)
			border = COL_TILE_BORDER
			accent = COL_DIM
			sub = "—"
		elif not earned:
			bg = Color(0.052, 0.040, 0.046, 0.96)
			border = COL_RED_DIM
			accent = COL_RED_DIM
			sub = _t("UI_WIN_OBJ_MISSED")
		canvas.draw_rect(rect, bg, true)
		canvas.draw_rect(rect, border, false, 1.0)
		canvas.draw_rect(Rect2(rect.position.x, rect.position.y, 3.0, rect.size.y),
			accent, true)
		var icon_center := Vector2(rect.position.x + 16.0, rect.position.y + 22.0)
		canvas.draw_rect(Rect2(icon_center.x - 7.0, icon_center.y - 7.0, 14.0, 14.0),
			Color(accent.r, accent.g, accent.b, 0.16), true)
		canvas.draw_rect(Rect2(icon_center.x - 7.0, icon_center.y - 7.0, 14.0, 14.0),
			Color(accent.r, accent.g, accent.b, 0.65), false, 1.0)
		if earned:
			_draw_check(canvas, icon_center, 0.62, COL_GREEN)
		else:
			_draw_dash(canvas, icon_center, accent)
		var text_x := rect.position.x + 28.0
		var text_w := maxf(10.0, rect.size.x - 33.0)
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + 17.0),
			_t(str(item.get("label_key", ""))), text_w, 8, 6,
			COL_TEXT if (earned or legacy) else COL_DIM)
		_draw_text(canvas, font, Vector2(text_x, rect.position.y + 34.0), sub,
			text_w, 7, 5, COL_GREEN if earned else (COL_MUTED if legacy else COL_RED))


static func _draw_ship_info(canvas, font: Font, info: Dictionary, area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var gap := 6.0
	var tile_w := (area.size.x - gap) * 0.5
	var modules_text := "—"
	if bool(info.get("known_modules", false)):
		modules_text = "%d / %d" % [int(info.get("alive", 0)), int(info.get("total", 0))]
	var stored := int(info.get("stored", -1))
	var resources_text := str(stored) if stored >= 0 else "—"
	_draw_tile(canvas, font, Rect2(area.position.x, area.position.y, tile_w, area.size.y),
		_t("UI_WIN_STAT_MODULES"), modules_text, "", COL_TEAL, COL_TITLE)
	_draw_tile(canvas, font, Rect2(area.position.x + tile_w + gap, area.position.y,
		tile_w, area.size.y), _t("UI_WIN_STAT_RESOURCES"), resources_text, "",
		COL_GOLD, COL_GOLD)


static func _draw_status_strip(canvas, font: Font, line1: String, line2: String,
		area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	canvas.draw_rect(area, Color(0.036, 0.062, 0.086, 0.96), true)
	canvas.draw_rect(area, COL_TILE_BORDER, false, 1.0)
	canvas.draw_rect(Rect2(area.position.x, area.position.y, 3.0, area.size.y),
		COL_GOLD, true)
	var text_x := area.position.x + 12.0
	var text_w := maxf(10.0, area.size.x - 24.0)
	_draw_text(canvas, font, Vector2(text_x, area.position.y + 15.0), line1,
		text_w, 9, 7, COL_TEXT)
	_draw_text(canvas, font, Vector2(text_x, area.position.y + 31.0), line2,
		text_w, 8, 6, COL_GOLD)


static func _status_lines(controller, report: Dictionary, objs: Dictionary) -> Array:
	var grabber_level := 0
	if controller != null and controller.ship != null \
			and controller.ship.source_state != null:
		var pending: Variant = controller.ship.source_state.pending_reward
		if typeof(pending) == TYPE_DICTIONARY:
			grabber_level = int((pending as Dictionary).get("grabber", 0))
	var line2 := "—"
	if grabber_level > 0:
		line2 = _t("UI_WIN_GRABBER_BONUS") % [
			ProgressRules.module_name(25, 0), grabber_level]
	elif not bool(objs.get("legacy", false)):
		line2 = _t("UI_WIN_OBJ_TOTAL") % int(objs.get("bonus", 0))
	return [_t("UI_WIN_CORE_DESTROYED"), line2]


## --- Récompenses ---------------------------------------------------------------

static func _reward_value(amount: int, reveal: float, known: bool) -> String:
	if not known:
		return "—"
	return _t("UI_WIN_REWARD_GAIN") % int(round(float(maxi(0, amount)) * reveal))


static func _draw_reward_row(canvas, font: Font, area: Rect2, baseline: float,
		label: String, value: String, label_color: Color, value_color: Color,
		value_size: int = 9) -> void:
	var label_x := area.position.x + 12.0
	var value_w := 98.0
	var value_x := area.end.x - value_w - 10.0
	var label_w := maxf(10.0, value_x - label_x - 6.0)
	_draw_text(canvas, font, Vector2(label_x, baseline), label, label_w, 8, 6, label_color)
	_draw_text(canvas, font, Vector2(value_x, baseline), value, value_w,
		value_size, 7, value_color, HORIZONTAL_ALIGNMENT_RIGHT)


static func _draw_rewards(canvas, font: Font, rew: Dictionary, area: Rect2,
		win_time: float) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	var reveal := 1.0
	if win_time > 0.0:
		reveal = clampf((win_time - 0.08) / 0.85, 0.0, 1.0)
		reveal = 1.0 - pow(1.0 - reveal, 3.0)
	canvas.draw_rect(area, COL_REWARD_BG, true)
	canvas.draw_rect(area, COL_REWARD_BORDER, false, 1.0)
	canvas.draw_rect(Rect2(area.position.x, area.position.y, 3.0, area.size.y),
		COL_GOLD, true)
	canvas.draw_rect(Rect2(area.position.x + 8.0, area.position.y + 1.0,
		area.size.x - 16.0, 2.0), Color(1.0, 0.86, 0.42, 0.25 + 0.35 * reveal), true)
	var known := bool(rew.get("known_before", true))
	var before := int(rew.get("before", 0))
	var loot := int(rew.get("loot", 0))
	var base := int(rew.get("base", 0))
	var bonus := int(rew.get("bonus", 0))
	var boss := int(rew.get("boss", 0))
	var total := int(rew.get("total", 0))
	var y := area.position.y
	_draw_reward_row(canvas, font, area, y + 15.0,
		_t("UI_WIN_REWARD_BEFORE"), str(before) if known else "—",
		COL_MUTED, COL_TITLE)
	_draw_reward_row(canvas, font, area, y + 28.0,
		_t("UI_WIN_REWARD_LOOT"), _reward_value(loot, reveal, known),
		COL_MUTED, COL_GOLD)
	_draw_reward_row(canvas, font, area, y + 41.0,
		_t("UI_WIN_REWARD_MISSION"), _reward_value(base, reveal, true),
		COL_MUTED, COL_CYAN)
	_draw_reward_row(canvas, font, area, y + 54.0,
		_t("UI_WIN_REWARD_BONUS"), _reward_value(bonus, reveal, true),
		COL_MUTED, COL_GOLD)
	if boss > 0:
		_draw_reward_row(canvas, font, area, y + 66.0,
			_t("UI_WIN_REWARD_BOSS"), _reward_value(boss, reveal, true),
			COL_MUTED, COL_ORANGE)
	# Séparateur et ligne de solde final, mise en valeur.
	var sep_y := y + 71.0
	canvas.draw_rect(Rect2(area.position.x + 10.0, sep_y, area.size.x - 20.0, 1.0),
		Color(1.0, 0.82, 0.36, 0.45), true)
	var final_rect := Rect2(area.position.x + 7.0, sep_y + 2.0, area.size.x - 14.0,
		area.size.y - (sep_y - area.position.y) - 9.0)
	canvas.draw_rect(final_rect, Color(1.0, 0.80, 0.30, 0.10), true)
	canvas.draw_rect(final_rect, Color(1.0, 0.80, 0.30, 0.55), false, 1.0)
	var final_value := int(rew.get("final", 0))
	var base_balance := final_value - total
	var final_display := base_balance + int(round(float(total) * reveal))
	if known:
		final_display = before + int(round(float(loot) * reveal)) \
			+ int(round(float(total) * reveal))
	var final_baseline := final_rect.position.y + final_rect.size.y * 0.5 \
		+ float(font.get_ascent(12)) * 0.36
	var final_label_x := final_rect.position.x + 10.0
	var final_value_w := 116.0
	var final_value_x := final_rect.end.x - final_value_w - 8.0
	_draw_text(canvas, font, Vector2(final_label_x, final_baseline),
		_t("UI_WIN_REWARD_FINAL"), maxf(10.0, final_value_x - final_label_x - 6.0),
		9, 7, COL_GOLD)
	_draw_text(canvas, font, Vector2(final_value_x, final_baseline), str(final_display),
		final_value_w, 12, 8, COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


## --- Cartes d'amélioration -----------------------------------------------------

static func _pick_title(selectable: Array) -> String:
	## Titre calé sur le nombre de cartes réellement sélectionnables : une
	## liste mixte (une carte possédée ou indisponible + une déblocable) reste
	## au singulier, car une seule amélioration est proposée au joueur.
	if selectable.is_empty():
		return _t("UI_WIN_PICK_NONE")
	if selectable.size() == 1:
		return _t("UI_WIN_PICK_ONE")
	return _t("UI_WIN_PICK")


static func _card_rect(geom, layout: Dictionary, index: int) -> Rect2:
	var slots: Array = geom.slots
	if index >= 0 and index < slots.size() and typeof(slots[index]) == TYPE_DICTIONARY:
		var slot: Dictionary = slots[index]
		if slot.has("button") and typeof(slot["button"]) == TYPE_RECT2:
			var slot_rect: Rect2 = slot["button"]
			if slot_rect.size.x > 0.0 and slot_rect.size.y > 0.0:
				return slot_rect
	var offset_y := 0.0 if index <= 0 else GEOMETRY.WIN_END_CARD_HEIGHT + 6.0
	return Rect2(float(layout.right_x), float(layout.inner.position.y) + 68.0 + offset_y,
		float(layout.right_w), GEOMETRY.WIN_END_CARD_HEIGHT)


static func _card_level_text(info: Dictionary, state: String) -> String:
	var level := int(info.get("level", 1))
	var current := int(info.get("current_level", 0))
	if state == "missing" or level < 1:
		return "—"
	if state == "owned":
		return _t("UI_WIN_CARD_LEVEL_OWNED") % maxi(current, level)
	if current <= 0:
		return _t("UI_WIN_CARD_LEVEL_FIRST") % level
	if current == level:
		return _t("UI_WIN_CARD_LEVEL_OWNED") % level
	return _t("UI_WIN_CARD_LEVEL") % [current, level]


static func _card_cost_text(info: Dictionary) -> String:
	if str(info.get("state", "")) == "missing" or int(info.get("price", -1)) < 0:
		return "—"
	var price := maxi(0, int(info.get("price", 0)))
	return _t("UI_WIN_CARD_COST") % price


static func _card_stats_text(info: Dictionary) -> String:
	if str(info.get("state", "")) == "missing":
		return "—"
	var pairs: Array = info.get("stats", []) if typeof(info.get("stats", [])) == TYPE_ARRAY else []
	var parts: Array = []
	for value in pairs:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = value
		var label := _t(str(row.get("label_key", "")))
		var before := str(row.get("before", ""))
		var after := str(row.get("after", ""))
		var changed := bool(row.get("changed", true))
		if before.is_empty() or not changed or before == after:
			parts.append("%s %s" % [label, after])
		else:
			parts.append("%s %s > %s" % [label, before, after])
	if parts.is_empty():
		return "—"
	return "  ·  ".join(parts)


static func _card_badge(state: String, selected: bool) -> Array:
	if selected:
		return ["UI_WIN_CARD_STATE_SELECTED", Color(1.0, 0.80, 0.25, 0.97),
			Color(0.05, 0.07, 0.10, 1.0)]
	match state:
		"owned":
			return ["UI_WIN_CARD_STATE_OWNED", Color(0.21, 0.27, 0.32, 0.94),
				Color(0.74, 0.82, 0.88, 0.96)]
		"missing":
			return ["UI_WIN_CARD_STATE_MISSING", Color(0.40, 0.15, 0.15, 0.94),
				Color(1.0, 0.74, 0.70, 0.98)]
		"expensive":
			return ["UI_WIN_CARD_STATE_EXPENSIVE", Color(0.42, 0.27, 0.08, 0.96),
				Color(1.0, 0.86, 0.48, 1.0)]
	return ["UI_WIN_CARD_STATE_AVAILABLE", Color(0.075, 0.27, 0.27, 0.96),
		COL_GREEN]


static func _card_hint_key(state: String) -> String:
	match state:
		"owned":
			return "UI_WIN_CARD_HINT_OWNED"
		"missing":
			return "UI_WIN_CARD_HINT_MISSING"
		"expensive":
			return "UI_WIN_CARD_HINT_EXPENSIVE"
	return "UI_WIN_CARD_HINT_UNLOCK"


static func _draw_card(canvas, font: Font, controller, info: Dictionary,
		rect: Rect2, selected: bool, hovered: bool, win_time: float) -> void:
	if rect.size.x <= 20.0 or rect.size.y <= 20.0:
		return
	var state := str(info.get("state", "missing"))
	var selectable := bool(info.get("selectable", false))
	var owned := state == "owned"
	var missing := state == "missing"
	var expensive := state == "expensive"
	var bg := COL_CARD
	var border := COL_CARD_BORDER
	var border_width := 1.0
	var dim := 1.0
	if missing:
		bg = COL_CARD_LOCKED
		border = COL_RED_DIM
		dim = 0.58
	elif owned:
		bg = COL_CARD_OWNED
		border = COL_OWNED_BORDER
		dim = 0.62
	elif expensive:
		bg = COL_CARD_WARN
		border = COL_WARN_BORDER
	if hovered and selectable and not selected:
		bg = COL_CARD_HOVER
		border = COL_BORDER_BRIGHT
	if selected:
		var pulse := 0.20 + 0.06 * sin(maxf(0.0, win_time) * 4.0)
		canvas.draw_rect(rect.grow(4.0), Color(1.0, 0.80, 0.25, pulse), true)
		bg = COL_CARD_SELECTED
		border = COL_ACCENT
		border_width = 2.0
		dim = 1.0
	canvas.draw_rect(Rect2(rect.position + Vector2(0.0, 2.0), rect.size),
		Color(0.0, 0.0, 0.0, 0.35), true)
	canvas.draw_rect(rect, bg, true)
	canvas.draw_rect(rect, border, false, border_width)
	canvas.draw_rect(rect.grow(-3.0), Color(border.r, border.g, border.b,
		0.52 if selected else 0.25), false, 1.0)
	var bar_color := COL_ACCENT if selected else border
	canvas.draw_rect(Rect2(rect.position.x, rect.position.y, 4.0, rect.size.y),
		bar_color, true)
	if selected:
		_draw_corner_marks(canvas, rect, 7.0, COL_ACCENT, 1.5)
	# Aperçu du module dans un cadre sombre.
	var icon_rect := Rect2(rect.position + Vector2(10.0, 14.0), Vector2(52.0, 52.0))
	canvas.draw_rect(icon_rect, Color(0.018, 0.032, 0.050, 0.90), true)
	canvas.draw_rect(icon_rect, Color(border.r, border.g, border.b, 0.62), false, 1.0)
	_draw_module_icon(canvas, controller, info, icon_rect.get_center(),
		0.78 if selectable else 0.42)
	if missing or owned:
		canvas.draw_rect(Rect2(icon_rect.position.x + 6.0,
			icon_rect.position.y + 24.0, icon_rect.size.x - 12.0, 3.0),
			Color(0.62, 0.70, 0.76, 0.70), true)
	# Badge d'état (à droite) puis nom (à gauche), sans chevauchement.
	var right := rect.end.x - 10.0
	var badge_data := _card_badge(state, selected)
	var badge_key := str(badge_data[0])
	var badge_bg: Color = badge_data[1]
	var badge_fg: Color = badge_data[2]
	var badge_rect := Rect2(right - 96.0, rect.position.y + 5.0, 96.0, 15.0)
	canvas.draw_rect(badge_rect, badge_bg, true)
	canvas.draw_rect(badge_rect, Color(badge_fg.r, badge_fg.g, badge_fg.b, 0.50),
		false, 1.0)
	_draw_text(canvas, font, Vector2(badge_rect.position.x + 2.0,
		rect.position.y + 16.0), _t(badge_key), badge_rect.size.x - 4.0,
		7, 5, badge_fg, HORIZONTAL_ALIGNMENT_CENTER)
	var tx := rect.position.x + 70.0
	var text_w := maxf(10.0, right - tx)
	var name_color := Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, dim)
	if expensive or selected:
		name_color = COL_TITLE
	var name_w := maxf(10.0, badge_rect.position.x - tx - 4.0)
	_draw_text(canvas, font, Vector2(tx, rect.position.y + 15.0),
		str(info.get("name", "")), name_w, 10, 6, name_color)
	var level_color := Color(COL_CYAN.r, COL_CYAN.g, COL_CYAN.b, 0.95 * dim)
	_draw_text(canvas, font, Vector2(tx, rect.position.y + 28.0),
		_card_level_text(info, state), text_w, 8, 6, level_color)
	var stats_color := Color(COL_TEXT.r, COL_TEXT.g, COL_TEXT.b, 0.94 * dim)
	_draw_text(canvas, font, Vector2(tx, rect.position.y + 41.0),
		_card_stats_text(info), text_w, 8, 5, stats_color)
	var cost_color := COL_GOLD
	if selected:
		cost_color = COL_GOLD
	elif expensive:
		cost_color = COL_ORANGE
	elif owned or missing:
		cost_color = Color(COL_DIM.r, COL_DIM.g, COL_DIM.b, 0.92)
	_draw_text(canvas, font, Vector2(tx, rect.position.y + 54.0),
		_card_cost_text(info), text_w, 8, 6, cost_color)
	var hint_color := COL_GREEN if (selectable and not expensive) else (
		COL_ORANGE if expensive else COL_DIM)
	if selected and expensive:
		hint_color = COL_GOLD
	_draw_text(canvas, font, Vector2(tx, rect.position.y + 69.0),
		_t(_card_hint_key(state)), text_w, 7, 5, hint_color)


static func _draw_no_upgrade(canvas, font: Font, area: Rect2) -> void:
	if area.size.x <= 0.0 or area.size.y <= 0.0:
		return
	canvas.draw_rect(area, COL_CARD_LOCKED, true)
	canvas.draw_rect(area, COL_TILE_BORDER, false, 1.0)
	canvas.draw_rect(Rect2(area.position.x, area.position.y, 4.0, area.size.y),
		COL_DIM, true)
	var icon_center := Vector2(area.position.x + 34.0, area.get_center().y)
	canvas.draw_rect(Rect2(icon_center.x - 13.0, icon_center.y - 13.0, 26.0, 26.0),
		Color(0.45, 0.58, 0.66, 0.18), true)
	canvas.draw_rect(Rect2(icon_center.x - 13.0, icon_center.y - 13.0, 26.0, 26.0),
		Color(0.45, 0.58, 0.66, 0.70), false, 1.0)
	_draw_dash(canvas, icon_center, COL_DIM)
	var text_x := area.position.x + 58.0
	var text_w := maxf(10.0, area.size.x - 72.0)
	var baseline := area.get_center().y + float(font.get_ascent(9)) * 0.30
	_draw_text(canvas, font, Vector2(text_x, baseline),
		_t("UI_WIN_NO_UPGRADE_BODY"), text_w, 9, 7, COL_MUTED)


static func _draw_primary_button(canvas, font: Font, rect: Rect2, label: String,
		hovered: bool, confirm_mode: bool, win_time: float) -> void:
	if rect.size.x <= 30.0 or rect.size.y <= 16.0:
		return
	var pulse := 0.5 + 0.5 * sin(maxf(0.0, win_time) * 3.0)
	var glow := Color(0.35, 0.95, 0.82, 0.10 + 0.05 * pulse + (0.08 if hovered else 0.0))
	canvas.draw_rect(rect.grow(5.0), glow, true)
	canvas.draw_rect(rect, COL_BUTTON_HOVER if hovered else COL_BUTTON, true)
	canvas.draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 2.0,
		rect.size.x - 4.0, 2.0), Color(0.72, 1.0, 0.92, 0.40), true)
	canvas.draw_rect(rect.grow(-4.0), COL_BUTTON_INNER, false, 1.0)
	_draw_corner_marks(canvas, rect, 8.0, COL_ACCENT, 1.5)
	canvas.draw_rect(rect, COL_ACCENT if hovered else COL_BUTTON_BORDER, false, 1.5)
	var cy := rect.get_center().y
	var icon_center := Vector2(rect.position.x + 26.0, cy)
	if confirm_mode:
		_draw_check(canvas, icon_center, 0.72, COL_BUTTON_ICON)
	else:
		_draw_arrow_icon(canvas, icon_center, COL_BUTTON_ICON)
	var text_x := rect.position.x + 44.0
	var text_w := maxf(10.0, rect.size.x - 58.0)
	var fitted := _fit_text(font, label, text_w, 12, 8)
	var used := int(fitted.size)
	var baseline := cy + float(font.get_ascent(used)) * 0.36
	canvas.draw_string(font, Vector2(text_x, baseline), str(fitted.text),
		HORIZONTAL_ALIGNMENT_CENTER, text_w, used, COL_BUTTON_TEXT)


## --- Victoire et défaite -------------------------------------------------------

static func _draw_victory(center, font: Font, controller, geom, win_time: float,
		reward_options: Array, reward_error: String, mouse_position: Vector2,
		reward_selected: int) -> void:
	var report := WIN_MODEL.report_for(controller)
	var m := WIN_MODEL.metrics(controller, report)
	_draw_header(center, font, geom, true, _sector_line(controller, report))
	var layout := _layout(geom)
	var lx := float(layout.left_x)
	var lw := float(layout.left_w)
	var rx := float(layout.right_x)
	var rw := float(layout.right_w)
	# Colonne gauche : combat, objectifs, vaisseau, statut.
	_draw_section_title(center, font, _t("UI_WIN_SECTION_COMBAT"), lx, 86.0, lw, COL_TEAL)
	_draw_combat_tiles(center, font, m, Rect2(lx, 92.0, lw, 98.0))
	var objs := WIN_MODEL.objectives(report)
	_draw_section_title(center, font, _t("UI_WIN_SECTION_OBJECTIVES"), lx, 208.0, lw, COL_TEAL)
	_draw_objectives(center, font, objs, Rect2(lx, 214.0, lw, GEOMETRY.WIN_END_OBJECTIVE_HEIGHT))
	var info := WIN_MODEL.ship_info(controller, report)
	_draw_section_title(center, font, _t("UI_WIN_SECTION_SYSTEM"), lx, 276.0, lw, COL_TEAL)
	_draw_ship_info(center, font, info, Rect2(lx, 282.0, lw, 44.0))
	var status := _status_lines(controller, report, objs)
	_draw_status_strip(center, font, str(status[0]), str(status[1]),
		Rect2(lx, 334.0, lw, 38.0))
	# Colonne droite : récompenses puis cartes d'amélioration.
	var rew := WIN_MODEL.rewards(controller, report)
	_draw_section_title(center, font, _t("UI_WIN_SECTION_REWARDS"), rx, 86.0, rw, COL_GOLD)
	_draw_rewards(center, font, rew, Rect2(rx, 92.0, rw, 104.0), win_time)
	var selectable: Array = []
	var cards: Array = []
	var final_balance := int(rew.get("final", 0))
	for index in range(reward_options.size()):
		var raw_option: Variant = reward_options[index]
		var option: Dictionary = raw_option as Dictionary \
			if typeof(raw_option) == TYPE_DICTIONARY else {}
		var card_info := WIN_MODEL.card(controller, option, index, final_balance)
		cards.append(card_info)
		if bool(card_info.get("selectable", false)):
			selectable.append(index)
	var active_selected := reward_selected if selectable.has(reward_selected) else -1
	var pick_rect: Rect2 = geom.pick
	_draw_section_title(center, font, _pick_title(selectable),
		pick_rect.position.x, pick_rect.position.y, pick_rect.size.x, COL_TEAL, 10, 7)
	if cards.is_empty():
		_draw_no_upgrade(center, font, Rect2(rx, 218.0, rw, GEOMETRY.WIN_END_CARD_HEIGHT))
	else:
		for index in range(cards.size()):
			var card_info: Dictionary = cards[index]
			var rect := _card_rect(geom, layout, index)
			var selected := bool(card_info.get("selectable", false)) \
				and index == active_selected
			_draw_card(center, font, controller, card_info, rect, selected,
				rect.has_point(mouse_position), win_time)
	# Consigne ou erreur, centrée au-dessus du bouton de confirmation.
	var feedback := reward_error
	var feedback_color := COL_RED
	if feedback.is_empty():
		feedback = _t("UI_WIN_HINT_CONFIRM") if not selectable.is_empty() \
			else _t("UI_WIN_HINT_CONTINUE")
		feedback_color = COL_MUTED
	var error_rect: Rect2 = geom.error
	_draw_text(center, font, error_rect.position, feedback, error_rect.size.x,
		9, 7, feedback_color, HORIZONTAL_ALIGNMENT_CENTER)
	var ok_rect: Rect2 = geom.ok
	var confirm_text := _t("UI_WIN_CONFIRM") if not selectable.is_empty() \
		else _t("UI_WIN_CONTINUE")
	_draw_primary_button(center, font, ok_rect, confirm_text,
		ok_rect.has_point(mouse_position), not selectable.is_empty(), win_time)


static func _draw_defeat(center, font: Font, controller, geom,
		mouse_position: Vector2) -> void:
	var report := WIN_MODEL.report_for(controller)
	var m := WIN_MODEL.metrics(controller, report)
	_draw_header(center, font, geom, false, _sector_line(controller, report))
	var layout := _layout(geom)
	var lx := float(layout.left_x)
	var total_w := float(layout.inner.size.x)
	_draw_section_title(center, font, _t("UI_WIN_SECTION_COMBAT"), lx, 86.0,
		total_w, COL_TEAL)
	_draw_combat_tiles(center, font, m, Rect2(lx, 92.0, total_w, 98.0))
	var info_rect := Rect2(lx, 214.0, total_w, 68.0)
	center.draw_rect(info_rect, COL_TILE, true)
	center.draw_rect(info_rect, COL_TILE_BORDER, false, 1.0)
	center.draw_rect(Rect2(info_rect.position.x, info_rect.position.y, 3.0,
		info_rect.size.y), COL_RED, true)
	var info_w := maxf(20.0, info_rect.size.x - 32.0)
	var info_y := info_rect.position.y + 29.0
	_draw_text(center, font, Vector2(info_rect.position.x + 16.0, info_y),
		_t("UI_WIN_DEFEAT_INFO"), info_w, 10, 7, COL_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER)
	var info_sub_y := info_rect.position.y + 51.0
	var report_line := _t("UI_WIN_SECTOR") % [int(controller.state.level_number),
		str(m.duration)]
	_draw_text(center, font, Vector2(info_rect.position.x + 16.0, info_sub_y),
		report_line, info_w, 8, 6, COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var ok_rect: Rect2 = geom.ok
	_draw_primary_button(center, font, ok_rect, _t("UI_WIN_BACK_HANGAR"),
		ok_rect.has_point(mouse_position), false, 0.0)


static func draw(overlay, center, controller, mouse_position: Vector2,
		win_time: float, reward_options: Array, reward_error: String,
		win_panel = null, stage_size: Vector2 = Vector2.ZERO,
		reward_selected: int = -1) -> void:
	## Point d'entrée du panneau. `overlay` couvre tout le stage (voile sombre
	## plein écran), `center` est décalé de la marge du stage étendu.
	if controller == null:
		return
	var won: bool = controller.state.phase == GameState.Phase.WON
	var geom = win_panel if win_panel != null else WIN_PANEL.defaults()
	if stage_size.x < 1.0:
		stage_size = Vector2(App.STAGE_SIZE)
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	mouse_position -= Vector2(extra * 0.5, 0.0)
	_draw_scrim(overlay, geom, stage_size)
	var panel: Rect2 = geom.panel
	var pulse := 0.10 + 0.04 * sin(maxf(0.0, win_time) * 2.2)
	center.draw_rect(panel.grow(12.0), Color(0.18, 0.72, 0.82, pulse), true)
	center.draw_rect(panel.grow(5.0), Color(0.012, 0.026, 0.044, 0.94), true)
	_draw_frame(center, panel, win_time)
	var font := HangarAssets.font()
	if font == null:
		return
	if won:
		_draw_victory(center, font, controller, geom, win_time, reward_options,
			reward_error, mouse_position, reward_selected)
	else:
		_draw_defeat(center, font, controller, geom, mouse_position)


## --- Aperçu éditeur -------------------------------------------------------------

static func _preview_card(index: int, type_id: int, level: int, current: int,
		price: int, state: String, stats: Array) -> Dictionary:
	return {
		"index": index,
		"type_id": type_id,
		"level": level,
		"current_level": current,
		"name": ProgressRules.module_name(type_id, level),
		"price": price,
		"state": state,
		"selectable": state != "owned" and state != "missing",
		"stats": stats,
	}


static func draw_preview(canvas, geom, font: Font, win_time: float = 1.5) -> void:
	## Aperçu de l'éditeur : mêmes cadres et blocs que le jeu, avec des valeurs
	## d'exemple. Aucun contrôleur n'existe dans l'éditeur.
	if canvas == null or font == null:
		return
	_draw_scrim(canvas, geom, Vector2(App.STAGE_SIZE))
	var panel: Rect2 = geom.panel
	_draw_frame(canvas, panel, win_time)
	var sample_time := "02:14"
	var record := _t("UI_WIN_RECORD") % 120
	_draw_header(canvas, font, geom, true,
		_t("UI_WIN_SECTOR") % [3, sample_time + "  ·  ★ " + record])
	var layout := _layout(geom)
	var lx := float(layout.left_x)
	var lw := float(layout.left_w)
	var rx := float(layout.right_x)
	var rw := float(layout.right_w)
	var metrics := {
		"legacy": false, "duration": "02:14", "damage_dealt": "180",
		"damage_taken": "24", "kills": "8", "shots": "42", "shots_value": 42,
		"accuracy": 64, "has_weapon": true,
		"best_weapon": ProgressRules.module_name(10, 0), "best_damage": 74,
	}
	_draw_section_title(canvas, font, _t("UI_WIN_SECTION_COMBAT"), lx, 86.0, lw, COL_TEAL)
	_draw_combat_tiles(canvas, font, metrics, Rect2(lx, 92.0, lw, 98.0))
	var objectives := {
		"legacy": false, "bonus": 7, "items": [
			{"label_key": "UI_WIN_OBJ_NO_LOSS", "bonus": 5, "earned": true},
			{"label_key": "UI_WIN_OBJ_SWIFT", "bonus": 2, "earned": true},
			{"label_key": "UI_WIN_OBJ_ACCURATE", "bonus": 3, "earned": false},
		],
	}
	_draw_section_title(canvas, font, _t("UI_WIN_SECTION_OBJECTIVES"), lx, 208.0, lw, COL_TEAL)
	_draw_objectives(canvas, font, objectives, Rect2(lx, 214.0, lw, 44.0))
	_draw_section_title(canvas, font, _t("UI_WIN_SECTION_SYSTEM"), lx, 276.0, lw, COL_TEAL)
	_draw_ship_info(canvas, font,
		{"known_modules": true, "alive": 5, "total": 9, "stored": 12},
		Rect2(lx, 282.0, lw, 44.0))
	_draw_status_strip(canvas, font, _t("UI_WIN_CORE_DESTROYED"),
		_t("UI_WIN_OBJ_TOTAL") % 7, Rect2(lx, 334.0, lw, 38.0))
	var rewards := {
		"known_before": true, "before": 340, "loot": 12, "base": 5,
		"bonus": 7, "boss": 0, "total": 12, "final": 364,
	}
	_draw_section_title(canvas, font, _t("UI_WIN_SECTION_REWARDS"), rx, 86.0, rw, COL_GOLD)
	_draw_rewards(canvas, font, rewards, Rect2(rx, 92.0, rw, 104.0), 1.5)
	var stats := [
		{"label_key": "UI_SHOP_STAT_HP", "before": "4", "after": "5", "changed": true},
		{"label_key": "UI_SHOP_STAT_CAPACITY", "before": "30", "after": "40", "changed": true},
	]
	var owned_stats := [
		{"label_key": "UI_SHOP_STAT_HP", "before": "6", "after": "6", "changed": false},
		{"label_key": "UI_SHOP_STAT_DAMAGE", "before": "2", "after": "2", "changed": false},
	]
	var cards := [
		_preview_card(0, 35, 2, 1, 45, "available", stats),
		_preview_card(1, 5, 2, 2, 60, "owned", owned_stats),
	]
	var pick_rect: Rect2 = geom.pick
	_draw_section_title(canvas, font, _pick_title([0]), pick_rect.position.x,
		pick_rect.position.y, pick_rect.size.x, COL_TEAL, 10, 7)
	for index in range(cards.size()):
		var rect := _card_rect(geom, layout, index)
		_draw_card(canvas, font, null, cards[index], rect, index == 0, false, 1.5)
	var error_rect: Rect2 = geom.error
	_draw_text(canvas, font, error_rect.position, _t("UI_WIN_HINT_CONFIRM"),
		error_rect.size.x, 9, 7, COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var ok_rect: Rect2 = geom.ok
	_draw_primary_button(canvas, font, ok_rect, _t("UI_WIN_CONFIRM"), false, true, 1.5)
	_draw_marker_frames(canvas, geom, panel)


static func _draw_marker_frames(canvas, geom, panel: Rect2) -> void:
	var outline := Color(0.35, 0.95, 0.80, 0.30)
	for key in ["scrim", "sector", "lines", "pick", "error", "ok"]:
		var rect: Rect2 = geom[key]
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			canvas.draw_rect(rect, outline, false, 1.0)
	for slot_value in geom.slots:
		if typeof(slot_value) != TYPE_DICTIONARY:
			continue
		var slot: Dictionary = slot_value
		if slot.has("button") and typeof(slot["button"]) == TYPE_RECT2:
			var button: Rect2 = slot["button"]
			if button.size.x > 0.0 and button.size.y > 0.0:
				canvas.draw_rect(button, outline, false, 1.0)
	canvas.draw_rect(panel, Color(0.40, 0.80, 1.0, 0.32), false, 1.0)
	var title_point := Vector2(geom.title.x - 3.0, geom.title.y - 3.0)
	canvas.draw_rect(Rect2(title_point, Vector2(6.0, 6.0)), outline, false, 1.0)
