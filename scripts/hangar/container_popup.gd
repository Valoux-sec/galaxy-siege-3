extends Control
## Popup modal d'ouverture des conteneurs à l'entrée du hangar.
##
## Dès que le profil contient au moins un conteneur, le hangar pose ce voile
## plein cadre au-dessus de tout le reste : impossible de cliquer derrière,
## Échap et le retour Android sont bloqués tant que chaque conteneur n'a pas
## été ouvert. Le joueur clique sur la caisse (ou sur OUVRIR), la caisse
## tremble, le couvercle bascule, un faisceau et des étincelles jaillissent,
## puis la récompense tombe dans une carte. En cas de refus (port complet,
## aucune amélioration), le popup passe en erreur avec un bouton PLUS TARD
## pour ne jamais enfermer le joueur dans une boucle.

signal container_opened(result: Dictionary)
signal closed

const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_KIT := preload("res://scripts/ux/ux_kit.gd")

const PHASE_CLOSED := "closed"
const PHASE_OPENING := "opening"
const PHASE_REVEALED := "revealed"
const PHASE_ERROR := "error"

const OPEN_DURATION := 0.95
const PANEL_SIZE := Vector2(460.0, 372.0)
const BOX_SIZE := Vector2(132.0, 86.0)
const BOX_CENTER_OFFSET := 168.0
const CARD_TOP_OFFSET := 236.0
const CARD_HEIGHT := 72.0
const BUTTON_SIZE := Vector2(220.0, 36.0)
const LID_HEIGHT := 24.0

const COLOR_PANEL := Color("#0a1424")
const COLOR_PANEL_BORDER := Color("#24445c")
const COLOR_AMBER := Color("#ffcc00")
const COLOR_AMBER_HI := Color("#ffe680")
const COLOR_CYAN := Color("#00ffe1")
const COLOR_GREEN := Color("#4fe3a1")
const COLOR_RED := Color("#ff6b6b")
const COLOR_TEXT := Color("#d8f3ff")
const COLOR_MUTED := Color("#8fb7c9")

var state: ShipState = null
var phase := PHASE_CLOSED
var result: Dictionary = {}
var active := false

var _time := 0.0
var _phase_time := 0.0
var _shake := 0.0
var _opened_count := 0
var _spawned := 0
var _particles: Array = []
var _button: Button = null
var _button_hover := false
var _rng := RandomNumberGenerator.new()


func setup(state_ref: ShipState) -> void:
	state = state_ref
	_time = 0.0
	_phase_time = 0.0
	_shake = 0.0
	_opened_count = 0
	_spawned = 0
	result = {}
	_particles.clear()
	active = state != null and not state.containers.is_empty()
	phase = PHASE_CLOSED
	Audio.set_modal(active)
	visible = active
	set_process(active)
	_ensure_button()
	_refresh_button()
	if active and is_inside_tree():
		grab_focus()
		call_deferred("_grab_popup_focus")
	queue_redraw()


func is_active() -> bool:
	return active


func current_phase() -> String:
	return phase


func opened_count() -> int:
	return _opened_count


func get_action_button() -> Button:
	return _button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	_ensure_button()
	_refresh_button()
	if active and is_inside_tree():
		grab_focus()
		call_deferred("_grab_popup_focus")


func _grab_popup_focus() -> void:
	## Repli différé : la mise en page du hangar peut voler le focus juste
	## après l'ajout du popup ; on le reprend une fois le cadre stabilisé.
	if active and visible and is_inside_tree():
		grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_button()
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		if _button_hover:
			_button_hover = false
			queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	_phase_time += delta
	match phase:
		PHASE_OPENING:
			_shake = clampf(1.0 - _phase_time / 0.45, 0.0, 1.0)
			_spawn_opening_particles()
			_update_particles(delta)
			if _phase_time >= OPEN_DURATION:
				_finish_open()
		PHASE_REVEALED:
			_shake = 0.0
			_update_particles(delta)
			_phase_time = minf(_phase_time, 1.2)
		PHASE_ERROR:
			_shake = 0.0
			_update_particles(delta)
		_:
			_shake = 0.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	## Le clavier et la manette sont captés avant le reste de l'arbre : le
	## popup reste pilotable même si un autre contrôle avait le focus.
	if not active:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and handle_key(key_event.keycode):
			if is_inside_tree():
				get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		if joy_event.pressed and handle_joy_button(joy_event.button_index):
			if is_inside_tree():
				get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			_handle_click(mouse_event.position)
			accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_handle_click(touch.position)
			accept_event()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var hover := _button != null and _button.visible \
			and _button_rect().has_point(motion.position)
		if hover != _button_hover:
			_button_hover = hover
			queue_redraw()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and handle_key(key_event.keycode):
			accept_event()
	elif event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		if joy_event.pressed and handle_joy_button(joy_event.button_index):
			accept_event()


func _handle_click(position: Vector2) -> void:
	if phase == PHASE_OPENING:
		return
	if _button != null and _button.visible and _button_rect().has_point(position):
		_on_button_pressed()
		return
	if phase == PHASE_ERROR:
		return
	match phase:
		PHASE_CLOSED:
			_open()
		PHASE_REVEALED:
			_continue()


func handle_key(keycode: int) -> bool:
	if not active:
		return false
	if keycode == KEY_ESCAPE:
		return true
	if keycode == KEY_TAB:
		return true
	if keycode == KEY_ENTER or keycode == KEY_KP_ENTER or keycode == KEY_SPACE:
		match phase:
			PHASE_CLOSED:
				_open()
			PHASE_REVEALED, PHASE_ERROR:
				_continue()
		return true
	return false


func handle_joy_button(button_index: int) -> bool:
	if not active:
		return false
	if button_index == JOY_BUTTON_B:
		return true
	if button_index == JOY_BUTTON_A or button_index == JOY_BUTTON_Y:
		match phase:
			PHASE_CLOSED:
				_open()
			PHASE_REVEALED, PHASE_ERROR:
				_continue()
		return true
	return false


func _on_button_pressed() -> void:
	match phase:
		PHASE_CLOSED:
			_open()
		PHASE_REVEALED, PHASE_ERROR:
			_continue()


func _open() -> void:
	if phase != PHASE_CLOSED or state == null:
		return
	if state.containers.is_empty():
		_close()
		return
	phase = PHASE_OPENING
	_phase_time = 0.0
	_time = 0.0
	_shake = 1.0
	_spawned = 0
	_particles.clear()
	_rng.seed = 0x51E6E + _opened_count * 977
	Audio.play_sfx(21)
	_refresh_button()
	queue_redraw()


func _finish_open() -> void:
	if state == null:
		_fail({"ok": false, "reason": "aucun conteneur"})
		return
	var opened := state.open_container()
	result = opened
	if bool(opened.get("ok", false)):
		_opened_count += 1
		phase = PHASE_REVEALED
		_phase_time = 0.0
		_time = 0.0
		_shake = 0.0
		_rng.seed = 0x51E6E + _opened_count * 977
		_spawn_burst(30)
		Audio.play_sfx(18)
		container_opened.emit(opened)
	else:
		_fail(opened)
	_refresh_button()
	queue_redraw()


func _fail(error_result: Dictionary) -> void:
	result = error_result
	phase = PHASE_ERROR
	_phase_time = 0.0
	_time = 0.0
	_shake = 0.0
	Audio.play_sfx(20)
	queue_redraw()


func _continue() -> void:
	if phase == PHASE_REVEALED:
		Audio.play_sfx(2)
		if state != null and not state.containers.is_empty():
			phase = PHASE_CLOSED
			_phase_time = 0.0
			_time = 0.0
			_shake = 0.0
			_spawned = 0
			result = {}
			_particles.clear()
			_refresh_button()
			queue_redraw()
			return
		_close()
		return
	if phase == PHASE_ERROR:
		Audio.play_sfx(2)
		_close()


func _exit_tree() -> void:
	if active:
		Audio.set_modal(false)


func _close() -> void:
	if phase == PHASE_CLOSED and state != null and not state.containers.is_empty():
		return
	if active:
		Audio.set_modal(false)
	active = false
	phase = PHASE_CLOSED
	_particles.clear()
	_shake = 0.0
	visible = false
	set_process(false)
	closed.emit()


func _ensure_button() -> void:
	if _button != null and is_instance_valid(_button):
		return
	_button = UX_THEME.make_button("", true, BUTTON_SIZE)
	_button.name = "ActionButton"
	_button.focus_mode = Control.FOCUS_NONE
	## Le clic et le toucher sont traités par le popup (y compris sur la zone
	## du bouton) : le bouton reste un visuel, sans voler le focus ni avaler
	## un appui tactile.
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.pressed.connect(_on_button_pressed)
	add_child(_button)


func _refresh_button() -> void:
	_ensure_button()
	if _button == null:
		return
	_button.visible = phase != PHASE_OPENING
	if not _button.visible:
		_button_hover = false
	var text := UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN")
	match phase:
		PHASE_CLOSED:
			text = UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN")
		PHASE_REVEALED:
			var remaining := state.containers.size() if state != null else 0
			text = UX_TEXTS.t("UX_CONTAINER_POPUP_NEXT") if remaining > 0 \
				else UX_TEXTS.t("UX_CONTAINER_POPUP_CLOSE")
		PHASE_ERROR:
			text = UX_TEXTS.t("UX_CONTAINER_POPUP_LATER")
		_:
			text = UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN")
	_button.text = text
	_layout_button()


func _layout_button() -> void:
	if _button == null or not is_instance_valid(_button):
		return
	var rect := _button_rect()
	_button.position = rect.position
	_button.size = rect.size
	_button.custom_minimum_size = rect.size


func _stage_size() -> Vector2:
	var stage := size
	if stage.x <= 1.0 or stage.y <= 1.0:
		stage = Vector2(App.STAGE_SIZE)
	return stage


func _panel_rect() -> Rect2:
	var stage := _stage_size()
	var panel_size := Vector2(minf(PANEL_SIZE.x, stage.x - 24.0),
		minf(PANEL_SIZE.y, stage.y - 24.0))
	panel_size.x = maxf(panel_size.x, 280.0)
	panel_size.y = maxf(panel_size.y, 240.0)
	return Rect2((stage - panel_size) * 0.5, panel_size)


func _panel_scale() -> float:
	return _panel_rect().size.y / PANEL_SIZE.y


func _box_center() -> Vector2:
	var panel := _panel_rect()
	return Vector2(panel.position.x + panel.size.x * 0.5,
		panel.position.y + BOX_CENTER_OFFSET * _panel_scale())


func _box_rect() -> Rect2:
	return Rect2(_box_center() - BOX_SIZE * 0.5, BOX_SIZE)


func _button_rect() -> Rect2:
	var panel := _panel_rect()
	var k := _panel_scale()
	return Rect2(Vector2(panel.position.x + (panel.size.x - BUTTON_SIZE.x) * 0.5,
		panel.position.y + panel.size.y - 52.0 * k), BUTTON_SIZE)


func _card_rect() -> Rect2:
	var panel := _panel_rect()
	var k := _panel_scale()
	return Rect2(panel.position.x + 34.0,
		panel.position.y + CARD_TOP_OFFSET * k,
		panel.size.x - 68.0, CARD_HEIGHT * k)


func _lid_progress() -> float:
	if phase == PHASE_CLOSED:
		return 0.0
	if phase == PHASE_OPENING:
		return ease(clampf((_phase_time - 0.12) / 0.62, 0.0, 1.0), 0.35)
	return 1.0


func _beam_progress() -> float:
	if phase == PHASE_CLOSED:
		return 0.0
	if phase == PHASE_OPENING:
		return ease(clampf((_phase_time - 0.05) / 0.45, 0.0, 1.0), 0.3)
	return 1.0


func _crate_shake() -> Vector2:
	if _shake <= 0.0:
		return Vector2.ZERO
	return Vector2(sin(_time * 71.0) * 6.0, cos(_time * 53.0) * 3.0) * _shake


func _spawn_opening_particles() -> void:
	var want := int(_phase_time / 0.045) + 1
	while _spawned < want and _spawned < 26:
		_spawned += 1
		var origin := _box_center() + Vector2(_rng.randf_range(-54.0, 54.0), 24.0)
		var life := _rng.randf_range(0.35, 0.65)
		_particles.append({
			"pos": origin,
			"vel": Vector2(_rng.randf_range(-18.0, 18.0), _rng.randf_range(-95.0, -45.0)),
			"life": life,
			"max_life": life,
			"size": _rng.randf_range(1.8, 3.8),
			"color": COLOR_AMBER if _spawned % 2 == 0 else COLOR_AMBER_HI,
			"gravity": -20.0,
		})


func _spawn_burst(count: int) -> void:
	var origin := _box_center() + Vector2(0.0, -18.0)
	for index in range(count):
		var angle := _rng.randf_range(-PI * 0.96, -PI * 0.04)
		var speed := _rng.randf_range(95.0, 270.0)
		var life := _rng.randf_range(0.55, 1.05)
		var color := COLOR_AMBER
		if index % 3 == 1:
			color = COLOR_CYAN
		elif index % 3 == 2:
			color = COLOR_AMBER_HI
		_particles.append({
			"pos": origin + Vector2(_rng.randf_range(-34.0, 34.0), _rng.randf_range(-8.0, 8.0)),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"life": life,
			"max_life": life,
			"size": _rng.randf_range(2.2, 5.6),
			"color": color,
			"gravity": 260.0,
		})


func _update_particles(delta: float) -> void:
	var index := _particles.size() - 1
	while index >= 0:
		var particle: Dictionary = _particles[index]
		var life := float(particle["life"]) - delta
		if life <= 0.0:
			_particles.remove_at(index)
		else:
			particle["life"] = life
			var velocity := particle["vel"] as Vector2
			velocity.y += float(particle["gravity"]) * delta
			particle["vel"] = velocity
			particle["pos"] = (particle["pos"] as Vector2) + velocity * delta
		index -= 1


func _reward_text(data: Dictionary) -> String:
	var kind := str(data.get("kind", ""))
	match kind:
		"module":
			return DataStore.get_text("UI_HANGAR_CONTAINER_MODULE") % [
				int(data.get("type", 0)), int(data.get("level", 1))]
		"port":
			return DataStore.get_text("UI_HANGAR_CONTAINER_PORT") % int(data.get("portSize", 0))
		"engineer":
			return DataStore.get_text("UI_HANGAR_CONTAINER_ENGINEER") % int(data.get("engineers", 0))
		_:
			return DataStore.get_text("UI_HANGAR_CONTAINER_OPENED") % kind


func _reward_subtext(data: Dictionary) -> String:
	if str(data.get("kind", "")) == "engineer" and int(data.get("engineers", 0)) == 4:
		return DataStore.get_text("UI_HANGAR_LAB_UNLOCKED") % int(data.get("engineers", 0))
	return ""


func _localized_reason(data: Dictionary) -> String:
	var reason := str(data.get("reason", ""))
	match reason:
		"aucun conteneur":
			return DataStore.get_text("UI_HANGAR_CONTAINER_EMPTY")
		"port déjà complet":
			return DataStore.get_text("UI_HANGAR_PORT_FULL")
		"aucune amélioration disponible":
			return DataStore.get_text("UI_HANGAR_NO_UPGRADE")
		"Niveau maximal atteint.":
			return DataStore.get_text("UI_HANGAR_ERR_UPGRADE_MAX")
	if not reason.is_empty():
		var translated := DataStore.get_text(reason, "default")
		if not translated.is_empty():
			return translated
	return DataStore.get_text("UI_HANGAR_OPEN_IMPOSSIBLE")


func _draw() -> void:
	if not active:
		return
	var stage := _stage_size()
	var panel := _panel_rect()
	var k := _panel_scale()
	var font := UX_KIT.font()
	draw_rect(Rect2(Vector2.ZERO, stage), Color(0.008, 0.016, 0.032, 0.76), true)
	draw_rect(panel.grow(10.0), Color(0.0, 0.0, 0.0, 0.35), true)
	var border := COLOR_PANEL_BORDER
	if phase == PHASE_CLOSED:
		border = COLOR_AMBER
	elif phase == PHASE_REVEALED:
		border = COLOR_GREEN
	elif phase == PHASE_ERROR:
		border = COLOR_RED
	UX_KIT.draw_panel(self, panel, COLOR_PANEL, border, 10, true)
	draw_line(panel.position + Vector2(16.0, 5.0),
		panel.position + Vector2(panel.size.x - 16.0, 5.0),
		Color(border.r, border.g, border.b, 0.85), 2.0, true)
	draw_line(panel.position + Vector2(16.0, panel.size.y - 5.0),
		panel.position + Vector2(panel.size.x - 16.0, panel.size.y - 5.0),
		Color(border.r, border.g, border.b, 0.35), 1.0, true)

	var shake := _crate_shake()
	var box := _box_rect()
	var box_shifted := Rect2(box.position + shake, box.size)
	var center := _box_center() + shake
	var lid_t := _lid_progress()
	var beam_t := _beam_progress()
	_draw_beam(box_shifted, center, beam_t)
	_draw_crate(box_shifted, center, lid_t)
	_draw_particles()

	var title := UX_TEXTS.t("UX_CONTAINER_POPUP_TITLE")
	var pulse := 0.82 + 0.18 * sin(_time * 4.0)
	var title_color := COLOR_AMBER if phase == PHASE_CLOSED else \
		COLOR_GREEN if phase == PHASE_REVEALED else COLOR_TEXT
	draw_string(font, Vector2(panel.position.x, panel.position.y + 32.0 * k),
		title, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 17, title_color)
	var remaining := state.containers.size() if state != null else 0
	if remaining > 0:
		draw_string(font, Vector2(panel.position.x, panel.position.y + 52.0 * k),
			DataStore.get_text("UI_HANGAR_CONTAINERS") % remaining,
			HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 10, COLOR_MUTED)

	if phase == PHASE_CLOSED:
		var hint := UX_TEXTS.t("UX_CONTAINER_POPUP_HINT")
		draw_string(font, Vector2(panel.position.x, panel.position.y + 248.0 * k),
			hint, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 10,
			Color(COLOR_AMBER.r, COLOR_AMBER.g, COLOR_AMBER.b, pulse))
	elif phase == PHASE_REVEALED:
		_draw_reward_card(font)
	elif phase == PHASE_ERROR:
		_draw_error_card(font)
	else:
		var opening := UX_TEXTS.t("UX_CONTAINER_POPUP_OPENING")
		draw_string(font, Vector2(panel.position.x, panel.position.y + 248.0 * k),
			opening, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 10,
			Color(COLOR_AMBER.r, COLOR_AMBER.g, COLOR_AMBER.b, pulse))
	if _button != null and _button.visible and _button_hover:
		draw_rect(_button_rect().grow(2.0),
			Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.95), false, 2.0, true)


func _draw_beam(box: Rect2, center: Vector2, amount: float) -> void:
	if amount <= 0.0:
		return
	var base_y := box.position.y + 2.0
	var top_y := _panel_rect().position.y + 62.0
	var base_half := 32.0
	var top_half := 62.0 + 12.0 * amount
	var outer := PackedVector2Array([
		Vector2(center.x - base_half, base_y),
		Vector2(center.x + base_half, base_y),
		Vector2(center.x + top_half, top_y),
		Vector2(center.x - top_half, top_y),
	])
	draw_colored_polygon(outer, Color(1.0, 0.82, 0.25, 0.16 * amount))
	var inner := PackedVector2Array([
		Vector2(center.x - base_half * 0.45, base_y),
		Vector2(center.x + base_half * 0.45, base_y),
		Vector2(center.x + (top_half * 0.55), top_y),
		Vector2(center.x - (top_half * 0.55), top_y),
	])
	draw_colored_polygon(inner, Color(1.0, 0.95, 0.68, 0.16 * amount))


func _draw_crate(box: Rect2, center: Vector2, lid_t: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 5.0)
	if phase == PHASE_CLOSED:
		draw_arc(center, 66.0 + 5.0 * pulse, 0.0, TAU, 32,
			Color(1.0, 0.8, 0.2, 0.18 + 0.14 * pulse), 2.0, true)
	draw_circle(center, 78.0, Color(1.0, 0.8, 0.2, 0.07 + 0.05 * pulse), true, -1.0, true)
	var body := box
	draw_rect(body, Color("#1b2a3a"), true)
	draw_rect(body, COLOR_AMBER, false, 2.0)
	draw_rect(body.grow(-8.0), Color("#24384c"), true)
	draw_rect(body.grow(-8.0), Color(1.0, 0.8, 0.2, 0.28), false, 1.0)
	var band_y := body.position.y + body.size.y * 0.5
	draw_line(Vector2(body.position.x + 3.0, band_y),
		Vector2(body.end.x - 3.0, band_y), Color(1.0, 0.8, 0.2, 0.42), 2.0, true)
	for side in [-1.0, 1.0]:
		var band_x: float = center.x + float(side) * body.size.x * 0.3
		draw_line(Vector2(band_x, body.position.y + 3.0),
			Vector2(band_x, body.end.y - 3.0), Color(1.0, 0.8, 0.2, 0.28), 2.0, true)
	var opening := Rect2(body.position + Vector2(10.0, 3.0),
		Vector2(body.size.x - 20.0, 13.0))
	draw_rect(opening, Color(1.0, 0.86, 0.36, 0.12 + 0.76 * lid_t), true)
	var emblem := center + Vector2(0.0, 12.0)
	draw_circle(emblem, 21.0, COLOR_AMBER, true, -1.0, true)
	draw_circle(emblem, 16.0, Color("#142433"), true, -1.0, true)
	var diamond := PackedVector2Array([
		emblem + Vector2(0.0, -10.0), emblem + Vector2(8.0, 0.0),
		emblem + Vector2(0.0, 10.0), emblem + Vector2(-8.0, 0.0),
	])
	draw_colored_polygon(diamond, COLOR_AMBER if phase != PHASE_REVEALED else COLOR_GREEN)
	var lid_center := Vector2(center.x, body.position.y - LID_HEIGHT * 0.5 - 32.0 * lid_t)
	var lid_angle := -0.18 * lid_t
	var lid_size := Vector2(body.size.x + 12.0, LID_HEIGHT)
	var lid_points := _rect_points(lid_center, lid_size, lid_angle)
	draw_colored_polygon(lid_points, COLOR_AMBER)
	var lid_outline := lid_points.duplicate()
	lid_outline.append(lid_points[0])
	draw_polyline(lid_outline, COLOR_AMBER_HI, 2.0, true)
	var lid_inner := _rect_points(lid_center, Vector2(lid_size.x - 16.0, lid_size.y - 9.0), lid_angle)
	draw_colored_polygon(lid_inner, Color("#b8860b"))
	var latch := _rect_points(lid_center + Vector2(0.0, 3.0), Vector2(18.0, 10.0), lid_angle)
	draw_colored_polygon(latch, Color("#142433"))


func _rect_points(center: Vector2, rect_size: Vector2, angle: float) -> PackedVector2Array:
	var half := rect_size * 0.5
	var corners := [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	]
	var result := PackedVector2Array()
	for corner in corners:
		result.append(center + (corner as Vector2).rotated(angle))
	return result


func _draw_particles() -> void:
	for value in _particles:
		var particle: Dictionary = value
		var max_life := maxf(0.01, float(particle["max_life"]))
		var ratio := clampf(float(particle["life"]) / max_life, 0.0, 1.0)
		var color: Color = particle["color"]
		color.a = ratio
		draw_circle(particle["pos"] as Vector2,
			float(particle["size"]) * (0.4 + 0.6 * ratio), color, true, -1.0, true)


func _draw_reward_card(font: Font) -> void:
	var card := _card_rect()
	var reveal_t := ease(clampf(_phase_time / 0.28, 0.0, 1.0), 0.3)
	var rect := Rect2(card.position + Vector2(0.0, (1.0 - reveal_t) * 14.0), card.size)
	var color := Color(COLOR_GREEN.r, COLOR_GREEN.g, COLOR_GREEN.b, reveal_t)
	var fill := Color(0.06, 0.18, 0.16, 0.95 * reveal_t)
	UX_KIT.draw_panel(self, rect, fill, color, 10, false)
	draw_rect(Rect2(rect.position, Vector2(4.0, rect.size.y)), color, true)
	var text := _reward_text(result)
	var lines := UX_KIT.wrap_text(font, text, rect.size.x - 28.0, 11)
	var text_color := Color(0.91, 1.0, 0.96, reveal_t)
	var y := rect.position.y + 25.0
	for index in range(mini(lines.size(), 3)):
		draw_string(font, Vector2(rect.position.x, y), str(lines[index]),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 11, text_color)
		y += 14.0
	var sub := _reward_subtext(result)
	if not sub.is_empty():
		var sub_color := Color(1.0, 0.8, 0.0, reveal_t)
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y - 10.0),
			sub, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9, sub_color)


func _draw_error_card(font: Font) -> void:
	var card := _card_rect()
	UX_KIT.draw_panel(self, card, Color(0.2, 0.07, 0.08, 0.95), COLOR_RED, 10, false)
	draw_rect(Rect2(card.position, Vector2(4.0, card.size.y)), COLOR_RED, true)
	var text := UX_TEXTS.format("UX_CONTAINER_POPUP_FAILED", [_localized_reason(result)])
	var lines := UX_KIT.wrap_text(font, text, card.size.x - 28.0, 11)
	var y := card.position.y + 25.0
	for index in range(mini(lines.size(), 3)):
		draw_string(font, Vector2(card.position.x, y), str(lines[index]),
			HORIZONTAL_ALIGNMENT_CENTER, card.size.x, 11, Color("#ffd9d9"))
		y += 14.0
