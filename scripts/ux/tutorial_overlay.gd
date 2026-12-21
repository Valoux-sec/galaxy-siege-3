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
var stage_size := STAGE
var index := 0
var _render_mode := false
var _pulse := 0.0
var _card_rect := Rect2()
var _target_rect := Rect2()
var _next_button: Button = null
var _skip_button: Button = null
var _language_button: Button = null
## Focus courant du tutoriel (boutons natifs) pour le pilotage manette.
var _focus_key := "next"
var _pad_stick_axes := Vector2.ZERO
var _pad_stick_direction := Vector2i.ZERO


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
	size = stage_size
	custom_minimum_size = stage_size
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


func apply_stage_layout(value: Vector2) -> void:
	## Un stage large (hangar 20:9) étend le voile et recentre la carte ;
	## un stage 820 x 480 garde exactement le layout d'origine.
	if value.x <= 0.0 or value.y <= 0.0:
		return
	stage_size = value
	_ensure_ready()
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
	_skip_button = UX_THEME.make_button(UX_TEXTS.t("UX_TUT_SKIP"), false, Vector2(150.0, 32.0))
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
		if _target_rect.get_center().y < stage_size.y * 0.5:
			card_y = stage_size.y - CARD_SIZE.y - 18.0
		else:
			card_y = 18.0
	_card_rect = Rect2(Vector2((stage_size.x - CARD_SIZE.x) * 0.5, card_y), CARD_SIZE)
	_skip_button.position = _card_rect.position + Vector2(_card_rect.size.x - 160.0, 8.0)
	_skip_button.size = Vector2(150.0, 32.0)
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
		var bottom := stage_size.y - _target_rect.end.y
		var left := _target_rect.position.x
		var right := stage_size.x - _target_rect.end.x
		if top > 0.0:
			draw_rect(Rect2(0.0, 0.0, stage_size.x, top), DIM_COLOR)
		if bottom > 0.0:
			draw_rect(Rect2(0.0, _target_rect.end.y, stage_size.x, bottom), DIM_COLOR)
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
		draw_rect(Rect2(Vector2.ZERO, stage_size), DIM_COLOR)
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
	UX_KIT.draw_text(self, text_font, origin + Vector2(16.0, 46.0),
		UX_KIT.fit_text(text_font, UX_TEXTS.t(str(step.get("title_key", ""))), 256.0, 13),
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
		if touch.pressed and handle_touch(touch.position):
			accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and handle_key(key.keycode):
			accept_event()
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and handle_pad_button(button.button_index):
			accept_event()
	elif event is InputEventJoypadMotion:
		if handle_pad_motion(event as InputEventJoypadMotion):
			accept_event()


func _input(event: InputEvent) -> void:
	## Le tactile n'est pas converti en souris (`emulate_mouse_from_touch`
	## désactivé) : les boutons natifs ne reçoivent pas les touchers. On traite
	## donc ici les touchers dans le repère local de la surcouche.
	if _render_mode or not is_visible_in_tree():
		return
	if not (event is InputEventScreenTouch):
		return
	var raw_touch := event as InputEventScreenTouch
	if raw_touch == null or not raw_touch.pressed:
		return
	# Un écran affiché au-dessus (nouvelle route, test) ne doit pas laisser le
	# tutoriel d'un ancien écran capter ses touchers.
	if _covered_by_foreground(raw_touch.position):
		return
	var touch := make_input_local(event) as InputEventScreenTouch
	if touch == null:
		return
	if handle_touch(touch.position):
		get_viewport().set_input_as_handled()


func _covered_by_foreground(viewport_position: Vector2) -> bool:
	## Vrai si un Control visible et non ignoré d'un frère plus récent couvre
	## le point touché (le tutoriel est alors masqué par un autre écran).
	var branch: Node = self
	while branch != null and branch.get_parent() != null:
		var parent := branch.get_parent()
		var after_branch := false
		for sibling in parent.get_children():
			if sibling == branch:
				after_branch = true
				continue
			if not after_branch or not (sibling is Control):
				continue
			var control := sibling as Control
			if not control.is_visible_in_tree():
				continue
			if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				continue
			if control.get_global_rect().has_point(viewport_position):
				return true
		branch = parent
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _render_mode or not is_visible_in_tree():
		return
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and handle_pad_button(button.button_index):
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadMotion:
		if handle_pad_motion(event as InputEventJoypadMotion):
			get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if _render_mode or not is_visible_in_tree():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if handle_key(key.keycode):
		get_viewport().set_input_as_handled()


func _button_for_key(key: String) -> Button:
	match key:
		"skip":
			return _skip_button
		"language":
			return _language_button
		_:
			return _next_button


func _current_focus_key() -> String:
	if is_inside_tree():
		var owner := get_viewport().gui_get_focus_owner()
		if owner == _skip_button:
			return "skip"
		if owner == _language_button:
			return "language"
		if owner == _next_button:
			return "next"
	return _focus_key if not _focus_key.is_empty() else "next"


func _set_focus_key(key: String) -> void:
	_focus_key = key
	var button := _button_for_key(key)
	if button != null and is_inside_tree() and not _render_mode:
		button.grab_focus()
	queue_redraw()


func _cycle_focus(step: int) -> bool:
	if _next_button == null or _skip_button == null or _language_button == null:
		return false
	var order := ["next", "skip", "language"]
	var current := order.find(_current_focus_key())
	if current < 0:
		current = 0
	_set_focus_key(order[posmod(current + step, order.size())])
	return true


func _activate_key(key: String) -> bool:
	var button := _button_for_key(key)
	if button == null:
		return false
	_focus_key = key
	if is_inside_tree() and not _render_mode:
		button.grab_focus()
	button.emit_signal("pressed")
	return true


func handle_touch(local_position: Vector2) -> bool:
	## Toucher sur un bouton natif ou sur la cible : même action que la souris.
	var rects_now := button_rects()
	for key in ["next", "skip", "language"]:
		var rect: Rect2 = rects_now.get(key, Rect2())
		if rect.size.x > 0.0 and rect.has_point(local_position):
			return _activate_key(key)
	if _target_rect.size.x > 0.0 and _target_rect.has_point(local_position) \
			and not _card_rect.has_point(local_position):
		_on_target()
		return true
	return false


func handle_pad_button(button_index: int) -> bool:
	if steps.is_empty():
		return false
	match button_index:
		JOY_BUTTON_A:
			return _activate_key(_current_focus_key())
		JOY_BUTTON_B:
			_on_skip()
			return true
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
			return _cycle_focus(-1)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
			return _cycle_focus(1)
		_:
			return false


func handle_pad_motion(motion: InputEventJoypadMotion) -> bool:
	if motion == null:
		return false
	if motion.axis == JOY_AXIS_LEFT_X:
		_pad_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_pad_stick_axes.y = motion.axis_value
	else:
		return false
	if _render_mode:
		return false
	var strength := _pad_stick_axes.length()
	if strength < 0.30:
		_pad_stick_direction = Vector2i.ZERO
		return false
	if strength < 0.55:
		return false
	var direction := Vector2i.ZERO
	if absf(_pad_stick_axes.x) >= absf(_pad_stick_axes.y):
		direction = Vector2i(1 if _pad_stick_axes.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if _pad_stick_axes.y > 0.0 else -1)
	if direction == _pad_stick_direction:
		return false
	_pad_stick_direction = direction
	if direction.x < 0 or direction.y < 0:
		return _cycle_focus(-1)
	return _cycle_focus(1)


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
	_focus_key = "next"
	_pad_stick_axes = Vector2.ZERO
	_pad_stick_direction = Vector2i.ZERO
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
