class_name MainMenuOverlay
extends Control
## Boutons de `mainMenu`, superposés au décor original rendu par SceneView.
##
## Les rectangles reprennent les MButton de Data/scenes.json : play
## (759/415, 96 × 96), trophées (517/431), réglages (597/431) et classement
## (673/431). Les icônes sont déjà dessinées par la scène ; cette couche ajoute
## les zones de clic, les libellés et le retour visuel du survol.

signal continue_requested
signal settings_requested
signal trophies_requested
signal leaderboard_requested
signal language_toggled
signal records_requested

const CONTINUE_RECT := Rect2(711, 367, 96, 96)
const TROPHY_RECT := Rect2(486, 404, 58, 52)
const SETTINGS_RECT := Rect2(566, 404, 58, 52)
const INFO_RECT := Rect2(642, 404, 58, 52)
## Records : remplace le classement Google Play absent de l'original.
const RECORDS_RECT := Rect2(15, 15, 88, 32)
const LANG_RECT := Rect2(732, 24, 58, 52)

var state: ShipState = null
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false
var _status_timer := 0.0
var notice := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	# Écouter les changements de langue pour rafraîchir l'UI
	Localizer.language_changed.connect(_on_language_changed)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	## Le noeud peut avoir été retiré entre-temps (navigation rapide).
	if is_inside_tree():
		grab_focus()


func set_state(value: ShipState) -> void:
	state = value
	queue_redraw()


func set_notice(text: String) -> void:
	notice = text
	queue_redraw()


func button_rects() -> Array:
	return [CONTINUE_RECT, TROPHY_RECT, SETTINGS_RECT, INFO_RECT]


func _on_language_changed(language: String) -> void:
	queue_redraw()


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		queue_redraw()


func _draw() -> void:
	var font := HangarAssets.font()
	_draw_label(font, CONTINUE_RECT, "continue", DataStore.get_text("CONTINUE", "default"))
	_draw_label(font, TROPHY_RECT, "trophies", DataStore.get_text("TROPHYROOM", "default"))
	_draw_label(font, SETTINGS_RECT, "settings", DataStore.get_text("SETTINGS", "default"))
	_draw_label(font, INFO_RECT, "info", DataStore.get_text("MOREGAMES", "default"))
	_draw_label(font, RECORDS_RECT, "records", DataStore.get_text("RECORDS", "default"))
	_draw_lang_button(font)
	if state != null:
		draw_string(font, Vector2(36, 448),
			"%s %d / %d" % [DataStore.get_text("LEVEL", "default"),
				state.current_level.x + 1, ProgressRules.FINAL_LEVEL + 1],
			HORIZONTAL_ALIGNMENT_LEFT, 300, 11, Color(0.72, 0.84, 0.94, 0.82))
	var message_y := 467
	if not notice.is_empty():
		draw_string(font, Vector2(36, 467), notice,
			HORIZONTAL_ALIGNMENT_LEFT, 520, 9, Color(1.0, 0.58, 0.44, 0.95))
		message_y = 478
	if _status_timer > 0.0:
		draw_string(font, Vector2(36, message_y),
			"Classement Google Play non disponible dans cette reconstruction",
			HORIZONTAL_ALIGNMENT_LEFT, 520, 9, Color(1.0, 0.72, 0.52, 0.9))


func _draw_label(font: Font, rect: Rect2, key: String, label: String) -> void:
	var hovered := _hover_key == key
	if hovered:
		draw_circle(rect.get_center(), rect.size.y * 0.62,
			Color(0.32, 0.92, 0.72, 0.24))
	draw_string(font, Vector2(rect.position.x - 24, rect.position.y - 12),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 48, 9,
		Color(0.86, 0.94, 1.0, 0.94 if hovered else 0.72))


func _draw_lang_button(font: Font) -> void:
	var lang := Localizer.label()
	var hovered := _hover_key == "lang"
	if hovered:
		draw_circle(LANG_RECT.get_center(), LANG_RECT.size.y * 0.62,
			Color(0.32, 0.92, 0.72, 0.24))
	draw_string(font, Vector2(LANG_RECT.position.x - 24, LANG_RECT.position.y - 12),
		lang, HORIZONTAL_ALIGNMENT_CENTER, LANG_RECT.size.x + 48, 11,
		Color(0.86, 0.94, 1.0, 0.94 if hovered else 0.72))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Un vrai mouvement souris reprend la main après un toucher : sans
		# cela, la souris resterait ignorée jusqu'au rechargement de l'écran.
		_touch_active = false
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_update_hover(motion.position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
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
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		var drag := event as InputEventScreenDrag
		mouse_position = drag.position
		_update_hover(drag.position)
		queue_redraw()
		accept_event()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _key_at(position: Vector2) -> String:
	if CONTINUE_RECT.has_point(position):
		return "continue"
	if TROPHY_RECT.has_point(position):
		return "trophies"
	if SETTINGS_RECT.has_point(position):
		return "settings"
	if INFO_RECT.has_point(position):
		return "info"
	if LANG_RECT.has_point(position):
		return "lang"
	if RECORDS_RECT.has_point(position):
		return "records"
	return ""


func _begin_press(position: Vector2) -> void:
	if is_inside_tree():
		grab_focus()
	mouse_position = position
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
		Audio.play_sfx(2)


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	match pressed:
		"continue":
			continue_requested.emit()
		"trophies":
			trophies_requested.emit()
		"settings":
			settings_requested.emit()
		"info":
			_status_timer = 3.0
			leaderboard_requested.emit()
		"lang":
			Localizer.cycle_language()
			language_toggled.emit()
			Audio.play_sfx(2)
		"records":
			records_requested.emit()
			Audio.play_sfx(2)
	queue_redraw()
