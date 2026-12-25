class_name SettingsOverlay
extends Control
## Couche interactive de la scène `settings` extraite.
##
## MStage.as appelle `togleMusic` / `togleFx` sur les boutons 9 et 7 : chaque
## clic avance d'une frame parmi quatre (0 = coupé, 3 = volume maximal). Le
## bouton maison et le bouton continuer ferment la scène ; le bouton rejouer
## demande la confirmation originale avant d'effacer la partie.
##
## Découpage en trois fichiers :
##   settings_geometry.gd : nombres (textures, métriques) + accès au JSON
##   settings_skin.gd     : tout le dessin
##   settings_overlay.gd  : ce fichier — état et entrées uniquement
##
## Les `static var` ci-dessous réexposent la géométrie sous `SettingsOverlay.X`
## pour que l'écran et les tests existants continuent de fonctionner sans
## connaître le nouveau découpage.

const GEOMETRY := preload("res://scripts/settings/settings_geometry.gd")
const SKIN := preload("res://scripts/settings/settings_skin.gd")

signal back_requested
signal reset_requested
signal export_requested
signal import_requested
signal import_confirmed

static var MUSIC_RECT := GEOMETRY.music_rect()
static var FX_RECT := GEOMETRY.fx_rect()
static var HOME_RECT := GEOMETRY.home_rect()
static var RESET_RECT := GEOMETRY.reset_rect()
static var CONT_RECT := GEOMETRY.continue_rect()
static var LANG_RECT := GEOMETRY.lang_rect()
static var EXPORT_RECT := GEOMETRY.export_rect()
static var IMPORT_RECT := GEOMETRY.import_rect()
static var STATUS_POSITION := GEOMETRY.status_position()
static var MUSIC_POSITION := GEOMETRY.music_position()
static var FX_POSITION := GEOMETRY.fx_position()
static var HOME_POSITION := GEOMETRY.home_position()
static var RESET_POSITION := GEOMETRY.reset_position()
static var CONT_POSITION := GEOMETRY.continue_position()
static var CONFIRM_YES_RECT := GEOMETRY.confirm_yes_rect()
static var CONFIRM_NO_RECT := GEOMETRY.confirm_no_rect()

var _base_music_rect := GEOMETRY.music_rect()
var _base_fx_rect := GEOMETRY.fx_rect()
var _base_home_rect := GEOMETRY.home_rect()
var _base_reset_rect := GEOMETRY.reset_rect()
var _base_cont_rect := GEOMETRY.continue_rect()
var _base_lang_rect := GEOMETRY.lang_rect()
var _base_export_rect := GEOMETRY.export_rect()
var _base_import_rect := GEOMETRY.import_rect()
var _base_status_position := GEOMETRY.status_position()
var _base_confirm_yes_rect := GEOMETRY.confirm_yes_rect()
var _base_confirm_no_rect := GEOMETRY.confirm_no_rect()
var stage_size := Vector2(App.STAGE_SIZE)


func sync_settings_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds `SettingsLayout` de
	## `scenes/settings.tscn` : l'éditeur les montre et les déplace, le jeu lit
	## leurs positions avant de dessiner. Sans nœuds (tests, captures), les
	## valeurs du JSON restent. Même mécanisme que
	## `HangarOverlay.sync_hud_layout`, qui en est le modèle.
	_base_music_rect = GEOMETRY.music_rect()
	_base_fx_rect = GEOMETRY.fx_rect()
	_base_home_rect = GEOMETRY.home_rect()
	_base_reset_rect = GEOMETRY.reset_rect()
	_base_cont_rect = GEOMETRY.continue_rect()
	_base_lang_rect = GEOMETRY.lang_rect()
	_base_export_rect = GEOMETRY.export_rect()
	_base_import_rect = GEOMETRY.import_rect()
	_base_status_position = GEOMETRY.status_position()
	_base_confirm_yes_rect = GEOMETRY.confirm_yes_rect()
	_base_confirm_no_rect = GEOMETRY.confirm_no_rect()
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
				"Music": _base_music_rect = rect
				"Fx": _base_fx_rect = rect
				"Home": _base_home_rect = rect
				"Reset": _base_reset_rect = rect
				"Continue": _base_cont_rect = rect
				"Lang": _base_lang_rect = rect
				"Export": _base_export_rect = rect
				"Import": _base_import_rect = rect
				"Status": _base_status_position = rect.position
				"ConfirmYes": _base_confirm_yes_rect = rect
				"ConfirmNo": _base_confirm_no_rect = rect
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : titre et rangée de réglages
	## centrés, Continuer ancré au bord droit, confirmation centrée.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	MUSIC_RECT = _shift(_base_music_rect, gutter)
	FX_RECT = _shift(_base_fx_rect, gutter)
	HOME_RECT = _shift(_base_home_rect, gutter)
	RESET_RECT = _shift(_base_reset_rect, gutter)
	LANG_RECT = _shift(_base_lang_rect, gutter)
	EXPORT_RECT = _shift(_base_export_rect, gutter)
	IMPORT_RECT = _shift(_base_import_rect, gutter)
	STATUS_POSITION = _base_status_position + Vector2(gutter, 0.0)
	CONT_RECT = _shift(_base_cont_rect, extra)
	MUSIC_POSITION = MUSIC_RECT.get_center()
	FX_POSITION = FX_RECT.get_center()
	HOME_POSITION = HOME_RECT.get_center()
	RESET_POSITION = RESET_RECT.get_center()
	CONT_POSITION = CONT_RECT.get_center()
	CONFIRM_YES_RECT = _shift(_base_confirm_yes_rect, gutter)
	CONFIRM_NO_RECT = _shift(_base_confirm_no_rect, gutter)


static func _shift(rect: Rect2, dx: float) -> Rect2:
	return Rect2(rect.position + Vector2(dx, 0.0), rect.size)


func _layout_dict() -> Dictionary:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	return {
		"title_position": Vector2(GEOMETRY.TITLE_POSITION.x + gutter, GEOMETRY.TITLE_POSITION.y),
		"music_rect": MUSIC_RECT,
		"music_position": MUSIC_POSITION,
		"fx_rect": FX_RECT,
		"fx_position": FX_POSITION,
		"home_rect": HOME_RECT,
		"home_position": HOME_POSITION,
		"reset_rect": RESET_RECT,
		"reset_position": RESET_POSITION,
		"continue_rect": CONT_RECT,
		"continue_position": CONT_POSITION,
		"lang_rect": LANG_RECT,
		"export_rect": EXPORT_RECT,
		"import_rect": IMPORT_RECT,
		"status_position": STATUS_POSITION,
		"lang_pulse_center": Vector2(GEOMETRY.LANG_PULSE_CENTER.x + gutter, GEOMETRY.LANG_PULSE_CENTER.y),
		"confirm_scrim": Rect2(0.0, 0.0, stage_size.x, App.STAGE_SIZE.y),
		"confirm_panel": _shift(GEOMETRY.CONFIRM_PANEL, gutter),
		"confirm_title_position": Vector2(GEOMETRY.CONFIRM_TITLE_POSITION.x + gutter, GEOMETRY.CONFIRM_TITLE_POSITION.y),
		"confirm_text_position": Vector2(GEOMETRY.CONFIRM_TEXT_POSITION.x + gutter, GEOMETRY.CONFIRM_TEXT_POSITION.y),
		"confirm_yes_rect": CONFIRM_YES_RECT,
		"confirm_no_rect": CONFIRM_NO_RECT,
	}

const NAV_STICK_DEADZONE := 0.5
const NAV_STICK_RELEASE := 0.25
const MAIN_KEYS := ["music", "fx", "home", "reset", "continue", "lang", "export", "import"]
const CONFIRM_KEYS := ["yes", "no"]

var show_confirm := false
## "reset" (effacement) ou "import" (remplacement par un code valide).
var confirm_mode := "reset"
var status_message := ""
var status_ok := true
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _focus_key := "music"
var _focus_visible := false
var _touch_active := false
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	set_process(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	queue_redraw()
	if Engine.is_editor_hint():
		## Aperçu du layout : image fixe, sans souris ni autoloads non-tool.
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_process(false)
		return
	# Écouter les changements de langue pour rafraîchir l'UI
	if not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	if not mouse_exited.is_connected(_clear_hover):
		mouse_exited.connect(_clear_hover)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	SKIN.draw(self, _visual_key(), _pressed_key, _time, show_confirm,
		_language_label(), _layout_dict(), status_message, status_ok,
		confirm_mode == "import")


func show_status(message: String, ok: bool = true) -> void:
	status_message = message
	status_ok = ok
	queue_redraw()


func _exit_tree() -> void:
	if show_confirm:
		Audio.set_modal(false)


func ask_import_confirm() -> void:
	## Demande confirmation avant de remplacer la progression courante.
	confirm_mode = "import"
	show_confirm = true
	Audio.set_modal(true)
	_focus_key = "yes"
	_hover_key = ""
	_pressed_key = ""
	status_message = ""
	queue_redraw()


func clear_status() -> void:
	if status_message.is_empty():
		return
	status_message = ""
	queue_redraw()


func _visual_key() -> String:
	if not _pressed_key.is_empty():
		return _pressed_key
	if not _hover_key.is_empty():
		return _hover_key
	return _focus_key if _focus_visible else ""


func _language_label() -> String:
	## Dans l'éditeur, Localizer n'est pas disponible : l'aperçu affiche EN.
	if Engine.is_editor_hint():
		return "EN"
	return Localizer.label()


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
			_handle_back()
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
			_handle_back()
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


func _nav_keys() -> Array:
	return CONFIRM_KEYS if show_confirm else MAIN_KEYS


func _move_focus(step: int) -> void:
	_focus_visible = true
	var keys := _nav_keys()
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
	var keys := _nav_keys()
	if not keys.has(_focus_key):
		_focus_key = str(keys[0]) if not keys.is_empty() else ""
	if _focus_key.is_empty():
		return
	Audio.play_sfx(15 if _focus_key in ["home", "reset", "continue"] else 2)
	_activate_key(_focus_key)


func _handle_back() -> void:
	if show_confirm:
		show_confirm = false
		Audio.set_modal(false)
		_focus_key = "import" if confirm_mode == "import" else "reset"
		confirm_mode = "reset"
		_hover_key = ""
		_pressed_key = ""
		_focus_visible = true
		Audio.play_sfx(2)
		queue_redraw()
	else:
		back_requested.emit()


func _activate_key(key: String) -> void:
	match key:
		"music":
			_toggle_music()
		"fx":
			_toggle_fx()
		"home", "continue":
			back_requested.emit()
		"reset":
			confirm_mode = "reset"
			show_confirm = true
			Audio.set_modal(true)
			_focus_key = "yes"
			_hover_key = ""
			_pressed_key = ""
		"yes":
			show_confirm = false
			Audio.set_modal(false)
			var was_import := confirm_mode == "import"
			confirm_mode = "reset"
			_focus_key = "import" if was_import else "reset"
			_hover_key = ""
			if was_import:
				import_confirmed.emit()
			else:
				reset_requested.emit()
		"no":
			show_confirm = false
			Audio.set_modal(false)
			_focus_key = "import" if confirm_mode == "import" else "reset"
			confirm_mode = "reset"
			_hover_key = ""
		"lang":
			Localizer.cycle_language()
			Audio.play_sfx(2)
		"export":
			export_requested.emit()
		"import":
			import_requested.emit()
	queue_redraw()


func cancel_confirm() -> bool:
	## Ferme la confirmation sans quitter les réglages (bouton retour Android).
	if not show_confirm:
		return false
	show_confirm = false
	Audio.set_modal(false)
	_focus_key = "import" if confirm_mode == "import" else "reset"
	confirm_mode = "reset"
	_hover_key = ""
	_pressed_key = ""
	_focus_visible = true
	queue_redraw()
	return true


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			_focus_key = key
			Audio.play_sfx(3)


func _clear_hover() -> void:
	if _hover_key.is_empty():
		return
	_hover_key = ""
	_pressed_key = ""
	queue_redraw()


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
	if EXPORT_RECT.has_point(position):
		return "export"
	if IMPORT_RECT.has_point(position):
		return "import"
	return ""


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	_focus_visible = false
	mouse_position = position
	status_message = ""
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	if not _pressed_key.is_empty():
		_focus_key = _pressed_key
		Audio.play_sfx(15 if _pressed_key in ["home", "reset", "continue"] else 2)


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		queue_redraw()
		return
	_activate_key(pressed)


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




func _on_language_changed(_language: String) -> void:
	## Un message d'état est rédigé dans une langue : on l'efface au changement.
	status_message = ""
	queue_redraw()
