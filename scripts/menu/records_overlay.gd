class_name RecordsOverlay
extends Control
## Couche interactive de la scène `recordsRoom` extraite.
##
## Affiche les records locaux (score max, niveau max, etc.)
## Bouton retour et historique économique consultable (panneau paginé).
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   records_geometry.gd : nombres et accès au JSON
##   records_skin.gd     : tout le dessin
##   records_overlay.gd  : ce fichier — état et entrées

const GEOMETRY := preload("res://scripts/menu/records_geometry.gd")
const SKIN := preload("res://scripts/menu/records_skin.gd")

signal back_requested

static var BACK_RECT := GEOMETRY.back_rect()
static var CLOSE_RECT := GEOMETRY.close_rect()
var _base_close_rect := GEOMETRY.close_rect()
var stage_size := Vector2(App.STAGE_SIZE)


func sync_records_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
	BACK_RECT = GEOMETRY.back_rect()
	_base_close_rect = GEOMETRY.close_rect()
	if layout != null:
		var origin := Vector2.ZERO
		if layout is Control:
			origin = (layout as Control).position
		for value in layout.get_children():
			var control := value as Control
			if control == null:
				continue
			var rect := Rect2(control.position + origin, control.size)
			match String(control.name):
				"BACK_RECT": BACK_RECT = rect
				"CLOSE_RECT": _base_close_rect = rect
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : titre centré, lignes et note
	## étirées en largeur, retour ancré à gauche, croix et historique ancrés à
	## droite, panneau d'historique centré.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	CLOSE_RECT = Rect2(_base_close_rect.position + Vector2(extra, 0.0),
		_base_close_rect.size)


var state: ShipState = null
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image.
var draw_target = null
const NAV_STICK_DEADZONE := 0.5
const NAV_STICK_RELEASE := 0.25

var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _focus_key := "back"
var _focus_visible := false
var _touch_active := false
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
var _history_open := false
var _history_page := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	BACK_RECT = GEOMETRY.back_rect()
	CLOSE_RECT = GEOMETRY.close_rect()
	if not Engine.is_editor_hint() \
			and not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func _exit_tree() -> void:
	if _history_open:
		Audio.set_modal(false)


func set_state(value: ShipState) -> void:
	state = value
	if _history_open and not _has_history():
		_history_open = false
		Audio.set_modal(false)
		_history_page = 0
	_history_page = clampi(_history_page, 0, maxi(0, _history_pages() - 1))
	queue_redraw()


func _has_history() -> bool:
	return state != null and not state.economy_history.is_empty()


func _history_pages() -> int:
	return int(SKIN.history_page_count(state))


func _draw() -> void:
	var target = draw_target if draw_target != null else self
	SKIN.draw(target, state, _visual_key(), stage_size, BACK_RECT, CLOSE_RECT,
		_history_open, _history_page)


func _visual_key() -> String:
	if not _pressed_key.is_empty():
		return _pressed_key
	if not _hover_key.is_empty():
		return _hover_key
	return _focus_key if _focus_visible else ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_touch_active = false
		_focus_visible = false
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_update_hover(motion.position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		_focus_visible = false
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_press(mouse.position)
		else:
			_end_press(mouse.position)
		queue_redraw()
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		_focus_visible = false
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		_focus_visible = false
		var drag := event as InputEventScreenDrag
		mouse_position = drag.position
		_update_hover(drag.position)
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and _handle_key(key):
			accept_event()
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and _handle_joypad_button(button.button_index):
			accept_event()
	elif event is InputEventJoypadMotion:
		if _handle_joypad_motion(event as InputEventJoypadMotion):
			accept_event()


func _handle_key(key: InputEventKey) -> bool:
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	match key.keycode:
		KEY_LEFT, KEY_UP:
			_move_focus(-1)
		KEY_RIGHT, KEY_DOWN:
			_move_focus(1)
		KEY_TAB:
			_move_focus(-1 if key.shift_pressed else 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_focus_visible = true
			_confirm_focus()
		KEY_ESCAPE:
			_trigger_back()
		KEY_PAGEUP:
			if not _history_open:
				return false
			_turn_history_page(-1)
		KEY_PAGEDOWN:
			if not _history_open:
				return false
			_turn_history_page(1)
		_:
			return false
	return true


func _handle_joypad_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
			_move_focus(-1)
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
			_move_focus(1)
		JOY_BUTTON_A:
			_focus_visible = true
			_confirm_focus()
		JOY_BUTTON_B:
			_trigger_back()
		_:
			return false
	return true


func _handle_joypad_motion(motion: InputEventJoypadMotion) -> bool:
	if motion.axis == JOY_AXIS_LEFT_X:
		_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_stick_axes.y = motion.axis_value
	else:
		return false
	var strength := _stick_axes.length()
	if strength < NAV_STICK_RELEASE:
		_stick_direction = Vector2i.ZERO
		return true
	if strength < NAV_STICK_DEADZONE:
		return true
	var horizontal := absf(_stick_axes.x) >= absf(_stick_axes.y)
	var sign_value := 1 if (_stick_axes.x if horizontal else _stick_axes.y) > 0.0 else -1
	var next := Vector2i(sign_value, 0) if horizontal else Vector2i(0, sign_value)
	if next == _stick_direction:
		return true
	_stick_direction = next
	_move_focus(1 if sign_value > 0 else -1)
	return true


func _active_focus_keys() -> Array:
	if _history_open:
		var history_keys: Array = ["history_close"]
		if _history_page > 0:
			history_keys.append("history_prev")
		if _history_page < _history_pages() - 1:
			history_keys.append("history_next")
		return history_keys
	var keys: Array = ["back"]
	if _has_history():
		keys.append("history")
	keys.append("close")
	return keys


func _move_focus(step: int) -> void:
	_focus_visible = true
	var keys := _active_focus_keys()
	var index := keys.find(_focus_key)
	if index < 0:
		index = 0
	else:
		index = posmod(index + step, keys.size())
	_focus_key = str(keys[index])
	_hover_key = ""
	Audio.play_sfx(3)
	queue_redraw()


func _confirm_focus() -> void:
	_focus_visible = true
	Audio.play_sfx(2)
	if _history_open:
		match _focus_key:
			"history_close":
				_close_history()
			"history_prev":
				_turn_history_page(-1)
			"history_next":
				_turn_history_page(1)
		queue_redraw()
		return
	if _focus_key == "history" and _has_history():
		_open_history()
		return
	_trigger_back()


func _trigger_back() -> void:
	if _history_open:
		_close_history()
		return
	back_requested.emit()
	queue_redraw()


func _open_history() -> void:
	if not _has_history():
		return
	_history_open = true
	Audio.set_modal(true)
	_history_page = 0
	_hover_key = ""
	_pressed_key = ""
	_focus_key = "history_close"
	queue_redraw()


func _close_history() -> void:
	if not _history_open:
		return
	_history_open = false
	Audio.set_modal(false)
	_history_page = 0
	_hover_key = ""
	_pressed_key = ""
	_focus_key = "history" if _has_history() else "back"
	queue_redraw()


func dismiss_history() -> bool:
	## Ferme le panneau d'historique s'il est ouvert. Retourne vrai si le
	## panneau a consommé le retour (l'écran reste alors sur records).
	if not _history_open:
		return false
	_close_history()
	return true


func _turn_history_page(step: int) -> bool:
	if not _history_open:
		return false
	var pages := _history_pages()
	var target := clampi(_history_page + step, 0, pages - 1)
	if target == _history_page:
		return false
	_history_page = target
	_hover_key = ""
	_pressed_key = ""
	if not _active_focus_keys().has(_focus_key):
		_focus_key = "history_prev" if _history_page > 0 else "history_close"
	queue_redraw()
	return true


func _on_language_changed(_language: String) -> void:
	queue_redraw()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			_focus_key = key
			Audio.play_sfx(3)


func _rect_for(key: String) -> Rect2:
	match key:
		"back":
			return BACK_RECT
		"close":
			return CLOSE_RECT
		"history":
			return GEOMETRY.history_button_rect(stage_size)
		"history_close":
			return GEOMETRY.history_close_rect(stage_size)
		"history_prev":
			return GEOMETRY.history_prev_rect(stage_size)
		"history_next":
			return GEOMETRY.history_next_rect(stage_size)
		"history_panel":
			return GEOMETRY.history_panel_rect(stage_size)
	return Rect2()


func _key_at(position: Vector2) -> String:
	if _history_open:
		if _history_page > 0 and _rect_for("history_prev").has_point(position):
			return "history_prev"
		if _history_page < _history_pages() - 1 \
				and _rect_for("history_next").has_point(position):
			return "history_next"
		if _rect_for("history_close").has_point(position):
			return "history_close"
		return ""
	if CLOSE_RECT.has_point(position):
		return "close"
	if BACK_RECT.has_point(position):
		return "back"
	if _has_history() and _rect_for("history").has_point(position):
		return "history"
	return ""


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	_focus_visible = false
	mouse_position = position
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
		_focus_key = _pressed_key
		Audio.play_sfx(2)


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	match pressed:
		"history":
			_open_history()
		"history_close":
			_close_history()
		"history_prev":
			_turn_history_page(-1)
		"history_next":
			_turn_history_page(1)
		"close", "back":
			back_requested.emit()
	queue_redraw()
