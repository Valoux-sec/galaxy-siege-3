extends Control
## Surcouche de tutoriel guidé : assombrit l'écran, perce la zone à utiliser,
## trace une flèche et affiche une carte courte avec Suivant / Passer et un
## bouton de langue EN/FR/RU. Les boutons sont des Button natifs (thème, focus
## clavier, tactile).

signal step_changed(index: int)
signal finished
signal skipped
signal target_clicked(step_id: String)

const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")

const STAGE := Vector2(820.0, 480.0)
const CARD_SIZE := Vector2(440.0, 156.0)
const DIM_COLOR := Color(0.01, 0.02, 0.04, 0.74)

var steps: Array = []
var rects: Dictionary = {}
var index := 0
var _render_mode := false
var _pulse := 0.0
var _card_rect := Rect2()
var _target_rect := Rect2()
var _next_button: Button = null
var _skip_button: Button = null
var _language_button: Button = null


func _ready() -> void:
	_ensure_ready()
	if not Engine.is_editor_hint() and not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	_refresh_texts()
	_layout()
	_focus_default()
	set_process(true)


func _ensure_ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	theme = UX_THEME.build()
	size = STAGE
	custom_minimum_size = STAGE
	_ensure_buttons()


func setup(steps_array: Array, rects_dict: Dictionary, start_index: int = 0,
		render_mode: bool = false) -> void:
	_ensure_ready()
	steps = steps_array
	rects = rects_dict
	_render_mode = render_mode
	index = clampi(start_index, 0, maxi(0, steps.size() - 1))
	_refresh_texts()
	_layout()
	_focus_default()
	queue_redraw()


func set_rects(rects_dict: Dictionary) -> void:
	rects = rects_dict
	_layout()
	queue_redraw()


func current_step() -> Dictionary:
	if index < 0 or index >= steps.size():
		return {}
	return steps[index] as Dictionary


func step_count() -> int:
	return steps.size()


func next_button() -> Button:
	return _next_button


func skip_button() -> Button:
	return _skip_button


func language_button() -> Button:
	return _language_button


func button_rects() -> Dictionary:
	var next_rect := Rect2()
	var skip_rect := Rect2()
	var language_rect := Rect2()
	if _next_button != null:
		next_rect = Rect2(_next_button.position, _next_button.size)
	if _skip_button != null:
		skip_rect = Rect2(_skip_button.position, _skip_button.size)
	if _language_button != null:
		language_rect = Rect2(_language_button.position, _language_button.size)
	return {"next": next_rect, "skip": skip_rect, "language": language_rect,
		"target": _target_rect, "card": _card_rect}


func _ensure_buttons() -> void:
	if _next_button != null:
		return
	_skip_button = UX_THEME.make_button(UX_TEXTS.t("UX_TUT_SKIP"), false, Vector2(150.0, 26.0))
	_skip_button.name = "SkipButton"
	_skip_button.add_theme_font_size_override("font_size", 8)
	_skip_button.pressed.connect(_on_skip)
	add_child(_skip_button)
	_language_button = UX_THEME.make_button("", false, Vector2(140.0, 32.0))
	_language_button.name = "LanguageButton"
	_language_button.add_theme_font_size_override("font_size", 8)
	_language_button.pressed.connect(_on_language)
	add_child(_language_button)
	_next_button = UX_THEME.make_button(UX_TEXTS.t("UX_TUT_NEXT"), true, Vector2(140.0, 32.0))
	_next_button.name = "NextButton"
	_next_button.add_theme_font_size_override("font_size", 9)
	_next_button.pressed.connect(_on_next)
	add_child(_next_button)


func _refresh_texts() -> void:
	if _skip_button != null:
		_skip_button.text = UX_TEXTS.t("UX_TUT_SKIP")
	if _language_button != null:
		_language_button.text = UX_TEXTS.format("UX_TUT_LANGUAGE", [_language_label()])
	if _next_button == null:
		return
	var step := current_step()
	var final_key := str(step.get("final_key", ""))
	if not final_key.is_empty():
		_next_button.text = UX_TEXTS.t(final_key)
	elif index >= steps.size() - 1:
		_next_button.text = UX_TEXTS.t("UX_TUT_DONE")
	else:
		_next_button.text = UX_TEXTS.t("UX_TUT_NEXT")


func _layout() -> void:
	if _next_button == null or _skip_button == null:
		return
	var step := current_step()
	_target_rect = Rect2()
	var rect_key := str(step.get("rect", ""))
	if not rect_key.is_empty() and rects.has(rect_key):
		var value: Variant = rects[rect_key]
		if value is Rect2:
			var candidate := value as Rect2
			if candidate.size.x > 1.0 and candidate.size.y > 1.0:
				_target_rect = candidate
	var card_y := 162.0
	if _target_rect.size.x > 0.0:
		if _target_rect.get_center().y < STAGE.y * 0.5:
			card_y = STAGE.y - CARD_SIZE.y - 18.0
		else:
			card_y = 18.0
	_card_rect = Rect2(Vector2((STAGE.x - CARD_SIZE.x) * 0.5, card_y), CARD_SIZE)
	_skip_button.position = _card_rect.position + Vector2(_card_rect.size.x - 160.0, 8.0)
	_skip_button.size = Vector2(150.0, 26.0)
	_next_button.position = _card_rect.position + Vector2(_card_rect.size.x - 152.0, _card_rect.size.y - 42.0)
	_next_button.size = Vector2(140.0, 32.0)
	if _language_button != null:
		_language_button.position = _card_rect.position + Vector2(16.0, _card_rect.size.y - 42.0)
		_language_button.size = Vector2(140.0, 32.0)


func _process(delta: float) -> void:
	if _render_mode or _target_rect.size.x <= 0.0:
		return
	_pulse += delta
	queue_redraw()


func _draw() -> void:
	if steps.is_empty():
		return
	if _target_rect.size.x > 0.0:
		var top := _target_rect.position.y
		var bottom := STAGE.y - _target_rect.end.y
		var left := _target_rect.position.x
		var right := STAGE.x - _target_rect.end.x
		if top > 0.0:
			draw_rect(Rect2(0.0, 0.0, STAGE.x, top), DIM_COLOR)
		if bottom > 0.0:
			draw_rect(Rect2(0.0, _target_rect.end.y, STAGE.x, bottom), DIM_COLOR)
		if left > 0.0:
			draw_rect(Rect2(0.0, _target_rect.position.y, left, _target_rect.size.y), DIM_COLOR)
		if right > 0.0:
			draw_rect(Rect2(_target_rect.end.x, _target_rect.position.y, right, _target_rect.size.y), DIM_COLOR)
		var pulse := 0.5 + 0.5 * sin(_pulse * 3.2)
		draw_rect(_target_rect.grow(5.0), Color(0.0, 1.0, 0.88, 0.9), false, 2.0)
		draw_rect(_target_rect.grow(9.0 + pulse * 2.0), Color(0.0, 1.0, 0.88, 0.18 + 0.16 * pulse), false, 1.5)
		_draw_corners(_target_rect.grow(5.0), Color(1.0, 0.8, 0.0, 0.95))
		_draw_arrow()
	else:
		draw_rect(Rect2(Vector2.ZERO, STAGE), DIM_COLOR)
	_draw_card()


func _draw_corners(rect: Rect2, color: Color) -> void:
	var length := 14.0
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y),
			Vector2(rect.position.x, rect.end.y), rect.end]:
		var sx := 1.0 if corner.x == rect.position.x else -1.0
		var sy := 1.0 if corner.y == rect.position.y else -1.0
		draw_line(corner, corner + Vector2(length * sx, 0.0), color, 2.0)
		draw_line(corner, corner + Vector2(0.0, length * sy), color, 2.0)


func _draw_arrow() -> void:
	var target_center := _target_rect.get_center()
	var card_center := _card_rect.get_center()
	var direction := target_center - card_center
	if direction.length() < 1.0:
		return
	direction = direction.normalized()
	# Départ sur le bord de la carte, arrivée avant le centre de la cible.
	var start := card_center
	if absf(direction.x) > 0.001:
		var tx := (_card_rect.size.x * 0.5) / absf(direction.x)
		var ty := (_card_rect.size.y * 0.5) / absf(direction.y) if absf(direction.y) > 0.001 else 1e9
		start = card_center + direction * minf(tx, ty)
	var end := target_center - direction * minf(target_center.distance_to(card_center) * 0.5, 26.0)
	if start.distance_to(end) < 12.0:
		return
	draw_line(start, end, Color(1.0, 0.8, 0.0, 0.9), 2.0, true)
	var side := Vector2(-direction.y, direction.x)
	var tip := end + direction * 8.0
	draw_colored_polygon(PackedVector2Array([
		tip, end - direction * 4.0 + side * 6.0, end - direction * 4.0 - side * 6.0,
	]), Color(1.0, 0.8, 0.0, 0.95))


func _draw_card() -> void:
	var step := current_step()
	var text_font := UX_KIT.font()
	UX_KIT.draw_panel(self, _card_rect, Color(0.035, 0.065, 0.12, 0.985),
		Color(0.0, 1.0, 0.88, 0.8), 12, true)
	var origin := _card_rect.position
	UX_KIT.draw_text(self, text_font, origin + Vector2(16.0, 22.0),
		UX_TEXTS.format("UX_TUT_STEP", [index + 1, steps.size()]), 8, UX_KIT.CYAN)
	UX_KIT.draw_text(self, text_font, origin + Vector2(16.0, 42.0),
		UX_KIT.fit_text(text_font, UX_TEXTS.t(str(step.get("title_key", ""))), 400.0, 13),
		13, UX_KIT.TEXT)
	UX_KIT.draw_wrapped(self, text_font, origin + Vector2(16.0, 62.0),
		UX_TEXTS.t(str(step.get("text_key", ""))), 9, Color(0.82, 0.92, 0.98, 0.95),
		408.0, 3, 12.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			if _target_rect.size.x > 0.0 and _target_rect.has_point(mouse.position) \
					and not _card_rect.has_point(mouse.position):
				_on_target()
				accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _target_rect.size.x > 0.0 \
				and _target_rect.has_point(touch.position) \
				and not _card_rect.has_point(touch.position):
			_on_target()
			accept_event()
	elif event is InputEventKey:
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
	if keycode == KEY_ENTER or keycode == KEY_KP_ENTER or keycode == KEY_SPACE:
		_on_next()
		return true
	if keycode == KEY_ESCAPE:
		_on_skip()
		return true
	return false


func _on_next() -> void:
	if steps.is_empty():
		return
	if index + 1 >= steps.size():
		finished.emit()
		return
	index += 1
	_refresh_texts()
	_layout()
	_focus_default()
	step_changed.emit(index)
	queue_redraw()


func _focus_default() -> void:
	## Garde le focus clavier dans la surcouche : les boutons dessous ne
	## doivent pas être atteints par Tab pendant le tutoriel.
	if not _render_mode and is_inside_tree() and _next_button != null:
		_next_button.grab_focus()


func _on_skip() -> void:
	skipped.emit()


func _language_label() -> String:
	if Engine.is_editor_hint():
		return "EN"
	return Localizer.label()


func _on_language() -> void:
	## Change la langue sans quitter l'étape ni le tutoriel ; Localizer persiste
	## le choix et émet `language_changed` pour rafraîcher l'écran.
	var before := Localizer.language
	Localizer.cycle_language()
	if Localizer.language == before or not Localizer.language_changed.is_connected(_on_language_changed):
		_refresh_texts()
		queue_redraw()


func _on_language_changed(_language: String) -> void:
	_refresh_texts()
	queue_redraw()


func _on_target() -> void:
	var step := current_step()
	target_clicked.emit(str(step.get("id", "")))
	_on_next()
