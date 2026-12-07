class_name SettingsOverlay
extends Control

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")
## Couche interactive de la scène `settings` extraite.
##
## MStage.as appelle `togleMusic` / `togleFx` sur les boutons 9 et 7 : chaque
## clic avance d'une frame parmi quatre (0 = coupé, 3 = volume maximal). Le
## bouton maison et le bouton continuer ferment la scène ; le bouton rejouer
## demande la confirmation originale avant d'effacer la partie.

signal back_requested
signal reset_requested

static var MUSIC_RECT := UIGeometry.rect("settings", "MUSIC_RECT")
static var FX_RECT := UIGeometry.rect("settings", "FX_RECT")
static var HOME_RECT := UIGeometry.rect("settings", "HOME_RECT")
static var RESET_RECT := UIGeometry.rect("settings", "RESET_RECT")
static var CONT_RECT := UIGeometry.rect("settings", "CONT_RECT")
static var LANG_RECT := UIGeometry.rect("settings", "LANG_RECT")
const MUSIC_TEXTURE := 9
const FX_TEXTURE := 7
const HOME_TEXTURE := 175
const RESET_TEXTURE := 11
const CONT_TEXTURE := 174
static var MUSIC_POSITION := UIGeometry.vector("settings", "MUSIC_POSITION")
static var FX_POSITION := UIGeometry.vector("settings", "FX_POSITION")
static var HOME_POSITION := UIGeometry.vector("settings", "HOME_POSITION")
static var RESET_POSITION := UIGeometry.vector("settings", "RESET_POSITION")
static var CONT_POSITION := UIGeometry.vector("settings", "CONT_POSITION")
static var CONFIRM_YES_RECT := UIGeometry.rect("settings", "CONFIRM_YES_RECT")
static var CONFIRM_NO_RECT := UIGeometry.rect("settings", "CONFIRM_NO_RECT")

var show_confirm := false
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	set_process(true)
	queue_redraw()
	# Écouter les changements de langue pour rafraîchir l'UI
	Localizer.language_changed.connect(_on_language_changed)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	_draw_title()
	_draw_button("music", MUSIC_RECT, MUSIC_POSITION, MUSIC_TEXTURE,
		AudioCatalog.volume_frame(Audio.music_volume) if Audio.music_enabled else 0)
	_draw_button("fx", FX_RECT, FX_POSITION, FX_TEXTURE,
		AudioCatalog.volume_frame(Audio.fx_volume) if Audio.fx_enabled else 0)
	_draw_button("home", HOME_RECT, HOME_POSITION, HOME_TEXTURE, 0)
	_draw_button("reset", RESET_RECT, RESET_POSITION, RESET_TEXTURE, 0)
	_draw_button("continue", CONT_RECT, CONT_POSITION, CONT_TEXTURE, 0)
	_draw_lang_button()
	if show_confirm:
		_draw_confirm()


func _draw_title() -> void:
	draw_string(HangarAssets.font(), Vector2(310, 101), DataStore.get_text("SETTINGS", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Color(0.86, 0.9, 1.0, 0.98))


func _draw_button(key: String, rect: Rect2, at: Vector2, texture_id: int, frame: int) -> void:
	var hovered := _hover_key == key
	var pressed := _pressed_key == key
	var scale_value := 1.08 if hovered else 1.0
	if pressed:
		scale_value = 0.94
	var tint := Color(1, 1, 1, 1.0 if hovered else 0.88)
	if hovered:
		var pulse := 0.28 + 0.12 * sin(_time * 7.0)
		draw_circle(at, 37.0 * scale_value, Color(0.3, 0.92, 0.72, pulse))
	var texture := HangarAssets.texture(texture_id, frame)
	if texture == null:
		# Repli vectoriel : un bouton sans art doit rester visible et cliquable
		# (les autres overlays du projet font de même).
		draw_rect(rect, Color(0.16, 0.24, 0.3, 0.9), true)
		draw_rect(rect, Color(0.4, 0.9, 0.78, 0.55), false, 1.0)
		return
	var natural := texture.get_size()
	draw_set_transform(at, 0.0, Vector2.ONE * scale_value)
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_lang_button() -> void:
	var lang := "EN" if Localizer.language == "default" else "RU"
	var hovered := _hover_key == "lang"
	var scale_value := 1.08 if hovered else 1.0
	var tint := Color(1, 1, 1, 1.0 if hovered else 0.88)
	if hovered:
		var pulse := 0.28 + 0.12 * sin(_time * 7.0)
		draw_circle(Vector2(662, 220), 37.0 * scale_value, Color(0.3, 0.92, 0.72, pulse))
	var font := HangarAssets.font()
	draw_string(font, Vector2(626, 205), lang,
		HORIZONTAL_ALIGNMENT_CENTER, 72, 14,
		Color(0.86, 0.94, 1.0, 1.0 if hovered else 0.88))


func _draw_confirm() -> void:
	draw_rect(Rect2(0, 0, 820, 480), Color(0.01, 0.02, 0.04, 0.82))
	draw_rect(Rect2(210, 190, 400, 160), Color(0.05, 0.08, 0.12, 0.99))
	draw_rect(Rect2(210, 190, 400, 160), Color(0.4, 0.82, 0.7, 0.55), false, 1.5)
	var font := HangarAssets.font()
	draw_string(font, Vector2(230, 228), DataStore.get_text("SUREENEW_TITLE", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 360, 18, Color(0.9, 0.84, 1.0, 0.98))
	draw_string(font, Vector2(230, 254), DataStore.get_text("SUREENEW_TEXT", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, 360, 11, Color(0.76, 0.86, 0.92, 0.9))
	_draw_confirm_button(CONFIRM_YES_RECT, DataStore.get_text("YES", "default"),
		"yes", Color(0.28, 0.9, 0.58))
	_draw_confirm_button(CONFIRM_NO_RECT, DataStore.get_text("NO", "default"),
		"no", Color(1.0, 0.45, 0.38))


func _draw_confirm_button(rect: Rect2, label: String, key: String, color: Color) -> void:
	var hovered := _hover_key == key
	draw_rect(rect, Color(color.r, color.g, color.b, 0.18 if hovered else 0.08), true)
	draw_rect(rect, Color(color.r, color.g, color.b, 0.9 if hovered else 0.55), false, 1.0)
	draw_string(HangarAssets.font(), rect.position + Vector2(0, 21), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 11, Color(0.92, 0.98, 1.0, 0.96))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_update_hover(motion.position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		if _touch_active:
			return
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
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			if show_confirm:
				show_confirm = false
				_update_hover(mouse_position)
			else:
				back_requested.emit()
			accept_event()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _key_at(position: Vector2) -> String:
	if show_confirm:
		if CONFIRM_YES_RECT.has_point(position):
			return "yes"
		if CONFIRM_NO_RECT.has_point(position):
			return "no"
		return ""
	if HOME_RECT.has_point(position):
		return "home"
	if MUSIC_RECT.has_point(position):
		return "music"
	if FX_RECT.has_point(position):
		return "fx"
	if CONT_RECT.has_point(position):
		return "continue"
	if RESET_RECT.has_point(position):
		return "reset"
	if LANG_RECT.has_point(position):
		return "lang"
	return ""


func _begin_press(position: Vector2) -> void:
	grab_focus()
	mouse_position = position
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
		Audio.play_sfx(15 if _pressed_key in ["home", "reset", "continue"] else 2)


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		queue_redraw()
		return
	match pressed:
		"music":
			_toggle_music()
		"fx":
			_toggle_fx()
		"home", "continue":
			back_requested.emit()
		"reset":
			show_confirm = true
			_hover_key = ""
		"yes":
			show_confirm = false
			reset_requested.emit()
		"no":
			show_confirm = false
			_hover_key = ""
		"lang":
			Localizer.cycle_language()
			Audio.play_sfx(2)
	queue_redraw()


func _toggle_music() -> void:
	var next_frame := (AudioCatalog.volume_frame(Audio.music_volume)
		if Audio.music_enabled else 0) + 1
	if next_frame > 3:
		Audio.set_music_volume(0.0)
		Audio.set_music_enabled(false)
	else:
		Audio.set_music_enabled(true)
		Audio.set_music_volume(float(next_frame) / 3.0)


func _toggle_fx() -> void:
	var next_frame := (AudioCatalog.volume_frame(Audio.fx_volume)
		if Audio.fx_enabled else 0) + 1
	if next_frame > 3:
		Audio.set_fx_volume(0.0)
		Audio.set_fx_enabled(false)
	else:
		Audio.set_fx_enabled(true)
		Audio.set_fx_volume(float(next_frame) / 3.0)


func preview_click(position: Vector2) -> void:
	_begin_press(position)
	_end_press(position)


func _on_language_changed(language: String) -> void:
	queue_redraw()
