extends Control
## Écran de choix de langue du tout premier lancement.
##
## Affiché par `Main` avant la vidéo de chargement quand aucun choix valide
## n'est enregistré dans `Localizer`. Trois boutons directs (English, Français,
## Русский) : souris, tactile, clavier (flèches/Tab/Entrée/Espace) et joypad
## (croix/stick/A). Le choix est appliqué et persisté immédiatement, puis le
## routeur ouvre l'écran de chargement ; le tutoriel et le menu suivent donc
## la langue choisie. Le dessin suit le cadrage commun du jeu (820 x 480,
## largeur logique étendue sur mobile 20:9) et s'adapte à la fenêtre.

signal language_chosen(language: String)

const OPTIONS := [
	{"key": "en", "value": "default", "label_key": "UI_LANG_EN", "code": "EN"},
	{"key": "fr", "value": "fr", "label_key": "UI_LANG_FR", "code": "FR"},
	{"key": "ru", "value": "ru", "label_key": "UI_LANG_RU", "code": "RU"},
]
const NEXT_ROUTE := "loading"
const NAV_STICK_DEADZONE := 0.55
const NAV_STICK_RELEASE := 0.30
const BACKGROUND_COLOR := Color("#070b16")
const PANEL_FILL := Color(0.035, 0.065, 0.12, 0.98)
const PANEL_BORDER := Color(0.0, 1.0, 0.88, 0.75)
const TITLE_COLOR := Color(0.99, 0.82, 0.32, 1.0)
const TEXT_COLOR := Color(0.86, 0.94, 1.0, 0.96)
const MUTED_COLOR := Color(0.62, 0.74, 0.84, 0.88)
const BUTTON_FILL := Color(0.05, 0.10, 0.18, 0.98)
const BUTTON_FILL_FOCUS := Color(0.08, 0.18, 0.28, 1.0)
const BUTTON_BORDER := Color(0.22, 0.42, 0.56, 0.9)
const ACCENTS := {
	"en": Color(0.98, 0.74, 0.28, 0.95),
	"fr": Color(0.32, 0.82, 1.0, 0.95),
	"ru": Color(0.62, 0.96, 0.72, 0.95),
}

var draw_target = null
var stage_size := Vector2(App.STAGE_SIZE)
var _focus_key := "en"
var _pressed_key := ""
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
var _touch_active := false
var _hover_key := ""
var _render_mode := false
var _configured := false
var _scale := Vector2.ONE
var _offset := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	if size.x <= 0.0 or size.y <= 0.0:
		size = Vector2(App.STAGE_SIZE)
	_refresh_layout()
	_focus_key = _key_for_language(Localizer.language)
	if Engine.is_editor_hint():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_process(false)
		return
	Localizer.language_changed.connect(_on_language_changed)
	resized.connect(_on_resized)
	call_deferred("_grab_initial_focus")


func setup(params: Dictionary = {}) -> void:
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_focus_key = _key_for_language(Localizer.language)
	_hover_key = ""
	_pressed_key = ""
	_touch_active = false
	_stick_axes = Vector2.ZERO
	_stick_direction = Vector2i.ZERO
	_refresh_layout()
	queue_redraw()


func _grab_initial_focus() -> void:
	if not is_inside_tree() or _render_mode:
		return
	if focus_mode != Control.FOCUS_NONE:
		grab_focus()


func _on_resized() -> void:
	_refresh_layout()
	queue_redraw()


func _refresh_layout() -> void:
	## Reprend le cadrage de `StageLayout` (étirement léger du bureau, largeur
	## logique étendue sans étirement sur mobile 20:9) et garde le facteur
	## d'échelle pour convertir dessin et clics entre pixels et logique.
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		view = Vector2(App.STAGE_SIZE)
	var base := Vector2(App.STAGE_SIZE)
	var stage_aspect := base.x / base.y
	var view_aspect := view.x / view.y
	_scale = Vector2.ONE
	_offset = Vector2.ZERO
	stage_size = base
	if view_aspect > stage_aspect \
			and view_aspect / stage_aspect <= StageLayout.max_horizontal_stretch():
		_scale = Vector2(view.x / base.x, view.y / base.y)
	elif view_aspect > stage_aspect * StageLayout.MAX_HORIZONTAL_STRETCH:
		var scale_y := view.y / base.y
		_scale = Vector2(scale_y, scale_y)
		stage_size = Vector2(view.x / scale_y, base.y)
	else:
		var fit := minf(view.x / base.x, view.y / base.y)
		_scale = Vector2(fit, fit)
		_offset = Vector2(maxf(0.0, floorf((view.x - base.x * fit) * 0.5)),
			maxf(0.0, floorf((view.y - base.y * fit) * 0.5)))


func _to_logical(position: Vector2) -> Vector2:
	if _scale.x <= 0.0 or _scale.y <= 0.0:
		return position
	return Vector2((position.x - _offset.x) / _scale.x,
		(position.y - _offset.y) / _scale.y)


func _px_point(point: Vector2) -> Vector2:
	return _offset + Vector2(point.x * _scale.x, point.y * _scale.y)


func _px_rect(rect: Rect2) -> Rect2:
	return Rect2(_px_point(rect.position),
		Vector2(rect.size.x * _scale.x, rect.size.y * _scale.y))


func _px_font(size_value: int) -> int:
	return maxi(6, roundi(float(size_value) * _scale.y))


func _on_language_changed(_language: String) -> void:
	queue_redraw()


func _panel_rect() -> Rect2:
	var view := stage_size
	var width := clampf(view.x - 56.0, 520.0, 680.0)
	width = minf(width, view.x - 24.0)
	var height := clampf(view.y - 48.0, 280.0, 344.0)
	height = minf(height, view.y - 20.0)
	return Rect2(Vector2((view.x - width) * 0.5, (view.y - height) * 0.5),
		Vector2(width, height))


func _rect_for(key: String) -> Rect2:
	var panel := _panel_rect()
	var margin_x := 22.0
	var gap := 14.0
	var count := float(OPTIONS.size())
	var button_width := maxf(80.0,
		(panel.size.x - margin_x * 2.0 - gap * (count - 1.0)) / count)
	var button_height := clampf(panel.size.y * 0.27, 58.0, 84.0)
	var y := panel.position.y + panel.size.y * 0.42
	for index in range(OPTIONS.size()):
		var option: Dictionary = OPTIONS[index]
		if str(option["key"]) == key:
			var x := panel.position.x + margin_x + float(index) * (button_width + gap)
			return Rect2(x, y, button_width, button_height)
	return Rect2()


func button_rects() -> Dictionary:
	var rects := {}
	for option in OPTIONS:
		var key := str(option["key"])
		rects[key] = _rect_for(key)
	return rects


func _key_for_language(language: String) -> String:
	match language:
		"fr":
			return "fr"
		"ru":
			return "ru"
		_:
			return "en"


func _option_for(key: String) -> Dictionary:
	for option in OPTIONS:
		if str(option["key"]) == key:
			return option
	return {}


func _key_at(position: Vector2) -> String:
	var logical := _to_logical(position)
	for option in OPTIONS:
		var key := str(option["key"])
		if _rect_for(key).has_point(logical):
			return key
	return ""


func _draw() -> void:
	var target = draw_target if draw_target != null else self
	_draw_background(target)
	var panel := _panel_rect()
	var font := HangarAssets.font()
	_draw_panel(target, panel)
	if font == null:
		return
	var title := DataStore.get_text("UI_LANG_TITLE", "default")
	var subtitle := DataStore.get_text("UI_LANG_SUBTITLE", "default")
	var hint := DataStore.get_text("UI_LANG_HINT", "default")
	target.draw_string(font,
		_px_point(Vector2(panel.position.x, panel.position.y + 42.0)),
		title, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x * _scale.x,
		_px_font(22), TITLE_COLOR)
	target.draw_string(font,
		_px_point(Vector2(panel.position.x + 24.0, panel.position.y + 68.0)),
		subtitle, HORIZONTAL_ALIGNMENT_CENTER, (panel.size.x - 48.0) * _scale.x,
		_px_font(10), TEXT_COLOR)
	target.draw_string(font,
		_px_point(Vector2(panel.position.x, panel.position.y + panel.size.y - 30.0)),
		hint, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x * _scale.x,
		_px_font(8), MUTED_COLOR)
	for option in OPTIONS:
		_draw_option(target, font, option)


func _draw_background(target) -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		view = Vector2(App.STAGE_SIZE)
	target.draw_rect(Rect2(Vector2.ZERO, view), BACKGROUND_COLOR, true)
	var band_count := 5
	for index in range(band_count):
		var alpha := 0.025 + 0.012 * float(index)
		var y := view.y * float(index) / float(band_count)
		target.draw_rect(Rect2(0.0, y, view.x, view.y / float(band_count)),
			Color(0.05, 0.16, 0.28, alpha), true)
	var seed_value := 1337
	for index in range(36):
		seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
		var sx := float(seed_value % 1000) / 1000.0 * view.x
		seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
		var sy := float(seed_value % 1000) / 1000.0 * view.y
		var star_alpha := 0.18 + 0.32 * float((seed_value >> 8) % 100) / 100.0
		target.draw_rect(Rect2(sx, sy, 1.5, 1.5),
			Color(0.72, 0.88, 1.0, star_alpha), true)


func _draw_panel(target, panel: Rect2) -> void:
	var px := _px_rect(panel)
	target.draw_rect(Rect2(px.position + Vector2(4.0, 5.0) * _scale.y, px.size),
		Color(0.0, 0.0, 0.0, 0.45), true)
	target.draw_rect(px, PANEL_FILL, true)
	target.draw_rect(px, PANEL_BORDER, false, 1.5 * _scale.y)
	target.draw_rect(px.grow(-5.0 * _scale.y), Color(0.2, 0.52, 0.68, 0.35),
		false, maxf(1.0, 1.0 * _scale.y))
	var accent_width := 96.0
	target.draw_rect(_px_rect(Rect2(panel.position.x + (panel.size.x - accent_width) * 0.5,
		panel.position.y, accent_width, 2.0)), TITLE_COLOR, true)


func _draw_option(target, font: Font, option: Dictionary) -> void:
	var key := str(option["key"])
	var rect := _rect_for(key)
	var px := _px_rect(rect)
	var focused := _focus_key == key
	var hovered := _hover_key == key
	var pressed := _pressed_key == key
	var accent: Color = ACCENTS.get(key, PANEL_BORDER)
	var fill := BUTTON_FILL_FOCUS if focused or hovered else BUTTON_FILL
	if pressed:
		fill = Color(0.10, 0.24, 0.34, 1.0)
	target.draw_rect(Rect2(px.position + Vector2(3.0, 4.0) * _scale.y, px.size),
		Color(0.0, 0.0, 0.0, 0.4), true)
	target.draw_rect(px, fill, true)
	target.draw_rect(px, accent if focused or hovered else BUTTON_BORDER,
		false, maxf(1.0, (1.5 if focused or hovered else 1.0) * _scale.y))
	target.draw_rect(_px_rect(Rect2(rect.position.x + 10.0, rect.position.y + 8.0,
		maxf(0.0, rect.size.x - 20.0), 2.0)), accent, true)
	if focused:
		target.draw_rect(px.grow(4.0 * _scale.y), Color(0.0, 1.0, 0.88, 0.95), false,
			maxf(1.0, 2.0 * _scale.y))
	var label := DataStore.get_text(str(option["label_key"]), "default")
	var label_size := 17
	var available := (rect.size.x - 16.0) * _scale.x
	while label_size > 11 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT,
			-1, _px_font(label_size)).x > available:
		label_size -= 1
	var font_px := _px_font(label_size)
	var baseline := _px_point(Vector2(rect.position.x,
		rect.position.y + rect.size.y * 0.5
		+ (font.get_ascent(font_px) - font.get_descent(font_px)) * 0.5 / _scale.y
		+ 4.0)).y
	target.draw_string(font, Vector2(px.position.x, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, px.size.x, font_px,
		Color(0.98, 0.96, 0.88, 1.0) if focused or hovered else TEXT_COLOR)
	var code := str(option["code"])
	target.draw_string(font, _px_point(Vector2(rect.position.x, rect.position.y + 20.0)),
		code, HORIZONTAL_ALIGNMENT_CENTER, px.size.x, _px_font(8), accent)
	if Localizer.language == str(option["value"]):
		target.draw_rect(_px_rect(Rect2(rect.position.x + rect.size.x - 14.0,
			rect.position.y + rect.size.y - 14.0, 6.0, 6.0)), accent, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_touch_active = false
		var motion := event as InputEventMouseMotion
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
			_confirm_focus()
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
			_confirm_focus()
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


func _move_focus(step: int) -> void:
	var keys: Array = []
	for option in OPTIONS:
		keys.append(str(option["key"]))
	var index := keys.find(_focus_key)
	if index < 0:
		index = 0
	else:
		index = posmod(index + step, keys.size())
	_focus_key = str(keys[index])
	_hover_key = ""
	if not _focus_key.is_empty():
		Audio.play_sfx(3)
	queue_redraw()


func _confirm_focus() -> void:
	if _focus_key.is_empty():
		_focus_key = _key_for_language(Localizer.language)
	var option := _option_for(_focus_key)
	if not option.is_empty():
		choose_language(str(option["value"]))


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	_hover_key = key
	if not key.is_empty() and key != _focus_key:
		_focus_key = key
		Audio.play_sfx(3)


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
		_focus_key = _pressed_key
		Audio.play_sfx(2)
	queue_redraw()


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	var option := _option_for(pressed)
	if not option.is_empty():
		choose_language(str(option["value"]))


func choose_language(value: String) -> bool:
	## Applique et persiste le choix, puis ouvre l'écran de chargement hors
	## mode rendu/test. Retourne vrai si la langue a été acceptée.
	if not Localizer.SUPPORTED.has(value):
		return false
	if not Localizer.select_language(value):
		return false
	_focus_key = _key_for_language(value)
	language_chosen.emit(value)
	queue_redraw()
	if not _render_mode and is_inside_tree():
		if Router.goto(NEXT_ROUTE):
			return true
		push_error("[LanguageSelect] impossible d'ouvrir l'écran de chargement")
	return true


func handle_back() -> bool:
	## Sur le tout premier écran, Retour laisse Main quitter l'application.
	return false
