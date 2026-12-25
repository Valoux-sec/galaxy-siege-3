## Accueil de campagne. Les coordonnées sont celles du layout éditable.
const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
const DESIGN := preload("res://scripts/ui/design_system.gd")
const ICE := Color("effaff")
const CYAN := Color("67ecff")
const GOLD := Color("ffb24c")
const INK := Color("081428")


static func draw(canvas, state: ShipState, hover_key: String, notice: String,
		rects: Dictionary = {}, stage_size: Vector2 = Vector2(App.STAGE_SIZE),
		pressed_key: String = "") -> void:
	var font := HangarAssets.font()
	var play: Rect2 = rects.get("continue", GEOMETRY.continue_rect())
	var x := play.position.x
	var w := play.size.x
	# Wordmark en trois lignes. La longueur des lignes reste indépendante
	# de la langue, les boutons suivent les traductions du jeu.
	for entry in [["GALAXY", 82, 47], ["SIEGE", 166, 68]]:
		var position := Vector2(x, float(entry[1]))
		canvas.draw_string(font, position + Vector2(1, 3), entry[0],
			HORIZONTAL_ALIGNMENT_CENTER, w, entry[2], GEOMETRY.LOGO_SHADOW_COLOR)
		canvas.draw_string(font, position, entry[0], HORIZONTAL_ALIGNMENT_CENTER,
			w, entry[2], ICE)
	canvas.draw_string(font, Vector2(x, 206), "R E B O R N",
		HORIZONTAL_ALIGNMENT_CENTER, w, 19, GOLD)
	for side in [-1, 1]:
		var edge := play.get_center().x + float(side) * 83.0
		canvas.draw_line(Vector2(edge, 199), Vector2(edge + side * 53, 199), GOLD, 1.5)
		for j in range(2):
			var start := Vector2(edge + side * (4 + 6 * j), 203)
			canvas.draw_line(start, start + Vector2(4, -8), GOLD, 2.0, true)
	if state != null:
		var level := clampi(state.current_level.x + 1, 1, ProgressRules.FINAL_LEVEL + 1)
		var total := ProgressRules.FINAL_LEVEL + 1
		canvas.draw_string(font, Vector2(x, 245),
			"%s   %02d / %d" % [DataStore.get_text("LEVEL", "default"), level, total],
			HORIZONTAL_ALIGNMENT_LEFT, w * 0.60, 11, ICE)
		var track := Rect2(x + w * 0.6, 238, w * 0.4, 5)
		canvas.draw_rect(track, Color("2a425c"))
		canvas.draw_rect(Rect2(track.position,
			Vector2(maxf(2, track.size.x * level / total), 5)), CYAN)
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		var rect: Rect2 = rects.get(key, GEOMETRY.rect_for(key))
		var label := GEOMETRY.label_of(str(button["label"]))
		_draw_button(canvas, font, rect, key, label, hover_key == key, pressed_key == key)
	if not notice.is_empty():
		var width := minf(stage_size.x - x * 2.0, GEOMETRY.NOTICE_WIDTH)
		canvas.draw_rect(Rect2(x - 8, 427, width + 16, 29), INK)
		canvas.draw_string(font, Vector2(x, 446), notice,
			HORIZONTAL_ALIGNMENT_LEFT, width, GEOMETRY.NOTICE_SIZE, GEOMETRY.NOTICE_COLOR)


static func _draw_button(canvas, font: Font, rect: Rect2, key: String, label: String,
		hovered: bool, pressed: bool) -> void:
	var primary := key == "continue"
	var accent := GOLD if primary else CYAN
	var bg := Color("173550") if hovered else Color("0d2038ed")
	if primary:
		bg = Color("ffcf71") if hovered else GOLD
	if pressed and hovered:
		bg = bg.darkened(0.16)
	var center := rect.get_center()
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	canvas.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color("000610a8"))
	canvas.draw_rect(rect, bg)
	canvas.draw_rect(rect, accent if hovered or primary else Color("396180"), false, 1)
	canvas.draw_rect(Rect2(x + 1, y + 1, w - 2, 1), Color(1, 1, 1, 0.25))
	if hovered:
		canvas.draw_rect(rect.grow(GEOMETRY.FOCUS_MARGIN), accent, false, GEOMETRY.FOCUS_WIDTH)
	if primary:
		var at := Vector2(x + 25, center.y)
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -10),
			at + Vector2(10, 0), at + Vector2(-5, 10)]), INK)
		for i in range(3):
			var edge := Vector2(rect.end.x - 26 + i * 6, center.y)
			canvas.draw_line(edge + Vector2(-3, 10), edge + Vector2(3, -10),
				Color(0.12, 0.12, 0.13, 0.28 + 0.19 * i), 3, true)
		var size := 18
		while size > 11 and font.get_string_size(label, 0, -1, size).x > w - 84:
			size -= 1
		canvas.draw_string(font, Vector2(x + 42, center.y + size * 0.36),
			label, HORIZONTAL_ALIGNMENT_CENTER, w - 84, size, INK)
		return
	var icon := Vector2(center.x, y + 22)
	var tint := ICE if hovered else CYAN
	match key:
		"settings":
			DESIGN._draw_hud_icon(canvas, "settings", icon, 11, tint)
		"trophies":
			_draw_trophy_icon(canvas, icon, 12, tint)
		"records":
			for i in range(3):
				var height := [12, 19, 8][i] as int
				canvas.draw_rect(Rect2(icon.x - 10 + i * 8, icon.y + 9 - height, 5, height), tint)
	var size := GEOMETRY.RECORDS_LABEL_SIZE
	while size > 8 and font.get_string_size(label, 0, -1, size).x > w - 4:
		size -= 1
	canvas.draw_string(font, Vector2(x + 2, y + 52), label,
		HORIZONTAL_ALIGNMENT_CENTER, w - 4, size, ICE)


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
