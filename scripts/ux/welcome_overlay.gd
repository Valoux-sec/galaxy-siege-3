extends Control
## Écran de bienvenue : 4 étapes courtes et illustrées (but, ressources,
## développement du vaisseau, progression). Boutons natifs Précédent / Suivant
## / Passer, clavier (flèches, Échap, Entrée) et transition Tween.

signal finished
signal skipped
signal slide_changed(index: int)

const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")

const STAGE := Vector2(820.0, 480.0)
const SLIDE_COUNT := 4
const ILLUSTRATION_RECT := Rect2(36.0, 78.0, 300.0, 300.0)

var slide_index := 0
var _render_mode := false
var _content_alpha := 1.0:
	set(value):
		_content_alpha = value
		queue_redraw()
var _slide_offset := 0.0:
	set(value):
		_slide_offset = value
		queue_redraw()
var _tween: Tween = null
var _prev_button: Button = null
var _next_button: Button = null
var _skip_button: Button = null
var _progress_ratios: Array = [0.0, 0.1, 0.0]


func _ready() -> void:
	_ensure_ready()
	_refresh_texts()
	_layout_buttons()
	if not _render_mode:
		_animate_in()
		if is_inside_tree():
			_grab_initial_focus.call_deferred()


func _ensure_ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	theme = UX_THEME.build()
	size = STAGE
	custom_minimum_size = STAGE
	_ensure_buttons()
	if not resized.is_connected(_layout_buttons):
		resized.connect(_layout_buttons)


func setup(params: Dictionary = {}) -> void:
	_ensure_ready()
	_render_mode = bool(params.get("renderMode", false))
	slide_index = 0
	_refresh_texts()
	_layout_buttons()
	if _render_mode:
		_content_alpha = 1.0
		_slide_offset = 0.0
		queue_redraw()
	else:
		_animate_in()
		if is_inside_tree():
			_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	## Le bouton principal recoit le focus a l'ouverture : Entree et le pad
	## fonctionnent tout de suite, sans passer par le bouton Passer.
	if _render_mode or not is_inside_tree() or _next_button == null:
		return
	if _next_button.focus_mode != Control.FOCUS_NONE:
		_next_button.grab_focus()


func set_progress_ratios(ratios: Array) -> void:
	## Ratios réels campagne / vaisseau / trophées pour l'illustration finale.
	if ratios.size() >= 3:
		_progress_ratios = [clampf(float(ratios[0]), 0.0, 1.0),
			clampf(float(ratios[1]), 0.0, 1.0), clampf(float(ratios[2]), 0.0, 1.0)]
		queue_redraw()


func current_slide() -> int:
	return slide_index


func slide_count() -> int:
	return SLIDE_COUNT


func next_button() -> Button:
	return _next_button


func prev_button() -> Button:
	return _prev_button


func skip_button() -> Button:
	return _skip_button


func button_rects() -> Dictionary:
	return {
		"next": Rect2(_next_button.position, _next_button.size) if _next_button != null else Rect2(),
		"prev": Rect2(_prev_button.position, _prev_button.size) if _prev_button != null else Rect2(),
		"skip": Rect2(_skip_button.position, _skip_button.size) if _skip_button != null else Rect2(),
	}


func _ensure_buttons() -> void:
	if _next_button != null:
		return
	_skip_button = UX_THEME.make_button(UX_TEXTS.t("UX_SKIP"), false, Vector2(120.0, 30.0))
	_skip_button.name = "SkipButton"
	_skip_button.add_theme_font_size_override("font_size", 9)
	_skip_button.pressed.connect(_on_skip)
	add_child(_skip_button)
	_prev_button = UX_THEME.make_button(UX_TEXTS.t("UX_PREV"), false, Vector2(130.0, 38.0))
	_prev_button.name = "PrevButton"
	_prev_button.pressed.connect(_on_prev)
	add_child(_prev_button)
	_next_button = UX_THEME.make_button(UX_TEXTS.t("UX_NEXT"), true, Vector2(240.0, 38.0))
	_next_button.name = "NextButton"
	_next_button.pressed.connect(_on_next)
	add_child(_next_button)


func _refresh_texts() -> void:
	if _skip_button != null:
		_skip_button.text = UX_TEXTS.t("UX_SKIP")
	if _prev_button != null:
		_prev_button.text = UX_TEXTS.t("UX_PREV")
		_prev_button.disabled = slide_index <= 0
	if _next_button != null:
		_next_button.text = UX_TEXTS.t("UX_START") if slide_index >= SLIDE_COUNT - 1 else UX_TEXTS.t("UX_NEXT")
	_layout_buttons()


func _layout_buttons() -> void:
	if _next_button == null or _prev_button == null or _skip_button == null:
		return
	_skip_button.position = Vector2(STAGE.x - 16.0 - 120.0, 14.0)
	_skip_button.size = Vector2(120.0, 30.0)
	_prev_button.position = Vector2(24.0, STAGE.y - 16.0 - 38.0)
	_prev_button.size = Vector2(130.0, 38.0)
	## Le bouton principal s'élargit selon la langue : « Ouvrir le centre de
	## commandement » est plus long que « Open Command Center ».
	var next_width := clampf(UX_KIT.text_width(UX_KIT.font(), _next_button.text, 10) + 56.0,
		240.0, 420.0)
	_next_button.position = Vector2(STAGE.x - 24.0 - next_width, STAGE.y - 16.0 - 38.0)
	_next_button.size = Vector2(next_width, 38.0)


func _animate_in() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_content_alpha = 0.0
	_slide_offset = 14.0
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(self, "_content_alpha", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "_slide_offset", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _slide_accent(index: int) -> Color:
	if index == 1:
		return UX_KIT.AMBER
	if index == 2:
		return UX_KIT.MAGENTA
	if index == 3:
		return UX_KIT.GREEN
	return UX_KIT.CYAN


func _draw() -> void:
	var accent := _slide_accent(slide_index)
	UX_KIT.draw_backdrop(self, accent, 20261216 + slide_index)
	var text_font := UX_KIT.font()
	# En-tête.
	UX_KIT.draw_text(self, text_font, Vector2(36.0, 34.0), "GALAXY SIEGE 3", 11, Color(0.8, 0.92, 1.0, 0.9))
	UX_KIT.draw_text(self, text_font, Vector2(36.0, 52.0),
		UX_TEXTS.format("UX_WELCOME_STEP", [slide_index + 1, SLIDE_COUNT]), 9, accent)
	# Panneau d'illustration.
	UX_KIT.draw_panel(self, ILLUSTRATION_RECT, Color(0.04, 0.075, 0.13, 0.92),
		Color(accent.r, accent.g, accent.b, 0.55), 14, true)
	_draw_illustration(slide_index, ILLUSTRATION_RECT.grow(-10.0), accent)
	# Dots de progression.
	var dots_width := float(SLIDE_COUNT - 1) * 18.0
	for dot in range(SLIDE_COUNT):
		var center := Vector2(STAGE.x * 0.5 - dots_width * 0.5 + float(dot) * 18.0, 404.0)
		if dot == slide_index:
			draw_circle(center, 4.5, accent, true, -1.0, true)
		else:
			draw_arc(center, 4.0, 0.0, TAU, 16, Color(0.55, 0.72, 0.85, 0.55), 1.2, true)
	# Colonne de texte, animée par Tween.
	var x := 360.0
	var y := 104.0 + _slide_offset
	var alpha := clampf(_content_alpha, 0.0, 1.0)
	var prefix := "UX_WELCOME_%d_" % (slide_index + 1)
	UX_KIT.draw_text(self, text_font, Vector2(x, y), UX_TEXTS.t(prefix + "TITLE"), 21,
		Color(accent.r, accent.g, accent.b, alpha), 424.0)
	y += 16.0
	y = UX_KIT.draw_wrapped(self, text_font, Vector2(x, y + 12.0), UX_TEXTS.t(prefix + "BODY"),
		10, Color(0.86, 0.94, 1.0, 0.95 * alpha), 424.0, 3, 15.0)
	y += 18.0
	for bullet in range(1, 4):
		var bullet_text := UX_TEXTS.t(prefix + "B%d" % bullet)
		UX_KIT.draw_check(self, Vector2(x + 7.0, y - 3.0), 6.0, true, Color(accent.r, accent.g, accent.b, alpha))
		y = UX_KIT.draw_wrapped(self, text_font, Vector2(x + 22.0, y), bullet_text, 9,
			Color(0.82, 0.92, 0.98, 0.95 * alpha), 400.0, 2, 12.0)
		y += 14.0


func _draw_illustration(index: int, rect: Rect2, accent: Color) -> void:
	var center := rect.get_center()
	if index == 0:
		# Planète, orbite et vaisseau.
		draw_circle(Vector2(rect.position.x + 86.0, rect.position.y + 112.0), 48.0, Color(0.12, 0.28, 0.45, 0.95), true, -1.0, true)
		draw_arc(Vector2(rect.position.x + 86.0, rect.position.y + 112.0), 48.0, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.55), 1.5, true)
		draw_arc(Vector2(rect.position.x + 86.0, rect.position.y + 112.0), 66.0, -0.4, 2.2, 32, Color(0.55, 0.8, 1.0, 0.35), 1.5, true)
		UX_KIT.draw_icon(self, "rocket", Vector2(rect.position.x + 214.0, rect.position.y + 168.0), 34.0, accent)
		draw_line(Vector2(rect.position.x + 132.0, rect.position.y + 88.0),
			Vector2(rect.position.x + 190.0, rect.position.y + 150.0), Color(1.0, 0.8, 0.0, 0.55), 1.5, true)
		draw_circle(Vector2(rect.position.x + 226.0, rect.position.y + 52.0), 14.0, Color(0.95, 0.35, 0.65, 0.35), true, -1.0, true)
		draw_circle(Vector2(rect.position.x + 226.0, rect.position.y + 52.0), 6.0, Color(1.0, 0.75, 0.9, 0.85), true, -1.0, true)
	elif index == 1:
		# Trois cristaux R, G, B et un conteneur.
		_draw_crystal(Vector2(rect.position.x + 70.0, rect.position.y + 96.0), 26.0, UX_KIT.CRYSTAL_R)
		_draw_crystal(Vector2(rect.position.x + 150.0, rect.position.y + 68.0), 30.0, UX_KIT.CRYSTAL_G)
		_draw_crystal(Vector2(rect.position.x + 228.0, rect.position.y + 104.0), 26.0, UX_KIT.CRYSTAL_B)
		UX_KIT.draw_panel(self, Rect2(rect.position.x + 82.0, rect.position.y + 168.0, 116.0, 62.0),
			Color(0.08, 0.14, 0.22, 0.95), Color(accent.r, accent.g, accent.b, 0.6), 8)
		UX_KIT.draw_icon(self, "capacity", Vector2(rect.position.x + 140.0, rect.position.y + 199.0), 16.0, accent)
		draw_line(Vector2(rect.position.x + 100.0, rect.position.y + 168.0),
			Vector2(rect.position.x + 100.0, rect.position.y + 230.0), Color(accent.r, accent.g, accent.b, 0.35), 1.0)
		draw_line(Vector2(rect.position.x + 180.0, rect.position.y + 168.0),
			Vector2(rect.position.x + 180.0, rect.position.y + 230.0), Color(accent.r, accent.g, accent.b, 0.35), 1.0)
	elif index == 2:
		# Grille de modules et fusée.
		var origin := Vector2(rect.position.x + 34.0, rect.position.y + 62.0)
		var cell := 40.0
		for row in range(3):
			for column in range(3):
				var cell_rect := Rect2(origin + Vector2(float(column) * cell, float(row) * cell), Vector2(cell - 4.0, cell - 4.0))
				UX_KIT.draw_panel(self, cell_rect, Color(0.06, 0.11, 0.18, 0.95), Color(0.25, 0.45, 0.6, 0.5), 5)
		UX_KIT.draw_panel(self, Rect2(origin + Vector2(0.0, 36.0), Vector2(36.0, 36.0)), Color(0.1, 0.3, 0.4, 0.95), accent, 5)
		UX_KIT.draw_panel(self, Rect2(origin + Vector2(40.0, 36.0), Vector2(36.0, 36.0)), Color(0.3, 0.16, 0.4, 0.95), UX_KIT.MAGENTA, 5)
		UX_KIT.draw_panel(self, Rect2(origin + Vector2(40.0, 0.0), Vector2(36.0, 36.0)), Color(0.34, 0.28, 0.08, 0.95), UX_KIT.AMBER, 5)
		UX_KIT.draw_icon(self, "rocket", Vector2(rect.position.x + 226.0, rect.position.y + 150.0), 32.0, accent)
		UX_KIT.draw_icon(self, "craft", Vector2(rect.position.x + 226.0, rect.position.y + 222.0), 14.0, UX_KIT.AMBER)
	else:
		# Barres de progression et trophée.
		var bar_x := rect.position.x + 34.0
		var bar_width := 160.0
		var colors := [UX_KIT.CYAN, UX_KIT.AMBER, UX_KIT.GREEN]
		var labels := [UX_TEXTS.t("UX_PROG_CAMPAIGN"), UX_TEXTS.t("UX_PROG_SHIP"),
			UX_TEXTS.t("UX_PROG_TROPHIES")]
		for row in range(3):
			var y := rect.position.y + 78.0 + float(row) * 46.0
			UX_KIT.draw_text(self, UX_KIT.font(), Vector2(bar_x, y - 6.0),
				UX_KIT.fit_text(UX_KIT.font(), str(labels[row]), bar_width, 7), 7, UX_KIT.MUTED)
			var ratio := float(_progress_ratios[row])
			UX_KIT.draw_bar(self, Rect2(bar_x, y, bar_width, 12.0), ratio, colors[row])
			UX_KIT.draw_check(self, Vector2(bar_x + bar_width + 28.0, y + 6.0), 9.0, ratio >= 1.0, colors[row])
		UX_KIT.draw_icon(self, "star", Vector2(rect.position.x + 226.0, rect.position.y + 222.0), 20.0, UX_KIT.AMBER)


func _draw_crystal(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius * 0.72, -radius * 0.15),
		center + Vector2(radius * 0.45, radius),
		center + Vector2(-radius * 0.45, radius),
		center + Vector2(-radius * 0.72, -radius * 0.15),
	])
	draw_colored_polygon(points, Color(color.r, color.g, color.b, 0.85))
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[4], points[0]]),
		Color(1, 1, 1, 0.55), 1.2, true)
	draw_line(center + Vector2(0.0, -radius), center + Vector2(0.0, radius), Color(1, 1, 1, 0.28), 1.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and handle_key(key.keycode):
			accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if handle_key(key.keycode):
		get_viewport().set_input_as_handled()


func handle_key(keycode: int) -> bool:
	if keycode == KEY_RIGHT or keycode == KEY_ENTER or keycode == KEY_KP_ENTER or keycode == KEY_SPACE:
		_on_next()
		return true
	if keycode == KEY_LEFT:
		_on_prev()
		return true
	if keycode == KEY_ESCAPE:
		_on_skip()
		return true
	return false


func _go(delta: int) -> void:
	var target := clampi(slide_index + delta, 0, SLIDE_COUNT - 1)
	if target == slide_index:
		return
	slide_index = target
	_refresh_texts()
	if _render_mode:
		_content_alpha = 1.0
		_slide_offset = 0.0
		queue_redraw()
	else:
		_animate_in()
	slide_changed.emit(slide_index)


func _on_next() -> void:
	if slide_index >= SLIDE_COUNT - 1:
		finished.emit()
		return
	_go(1)


func _on_prev() -> void:
	_go(-1)


func _on_skip() -> void:
	skipped.emit()
