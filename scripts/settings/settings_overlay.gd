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

static var MUSIC_RECT := GEOMETRY.music_rect()
static var FX_RECT := GEOMETRY.fx_rect()
static var HOME_RECT := GEOMETRY.home_rect()
static var RESET_RECT := GEOMETRY.reset_rect()
static var CONT_RECT := GEOMETRY.continue_rect()
static var LANG_RECT := GEOMETRY.lang_rect()
static var MUSIC_POSITION := GEOMETRY.music_position()
static var FX_POSITION := GEOMETRY.fx_position()
static var HOME_POSITION := GEOMETRY.home_position()
static var RESET_POSITION := GEOMETRY.reset_position()
static var CONT_POSITION := GEOMETRY.continue_position()
static var CONFIRM_YES_RECT := GEOMETRY.confirm_yes_rect()
static var CONFIRM_NO_RECT := GEOMETRY.confirm_no_rect()


func sync_settings_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds `SettingsLayout` de
	## `scenes/settings.tscn` : l'éditeur les montre et les déplace, le jeu lit
	## leurs positions avant de dessiner. Sans nœuds (tests, captures), les
	## valeurs du JSON restent. Même mécanisme que
	## `HangarOverlay.sync_hud_layout`, qui en est le modèle.
	if layout == null:
		return
	var origin := Vector2.ZERO
	if layout is Control:
		origin = (layout as Control).position
	for value in layout.get_children():
		var control := value as Control
		if control == null:
			continue
		var rect := Rect2(control.position + origin, control.size)
		match String(control.name):
			"Music": MUSIC_RECT = rect
			"Fx": FX_RECT = rect
			"Home": HOME_RECT = rect
			"Reset": RESET_RECT = rect
			"Continue": CONT_RECT = rect
			"Lang": LANG_RECT = rect
			"ConfirmYes": CONFIRM_YES_RECT = rect
			"ConfirmNo": CONFIRM_NO_RECT = rect
	# Les centres sont déduits des rectangles : les déplacer déplace l'étiquette.
	MUSIC_POSITION = MUSIC_RECT.get_center()
	FX_POSITION = FX_RECT.get_center()
	HOME_POSITION = HOME_RECT.get_center()
	RESET_POSITION = RESET_RECT.get_center()
	CONT_POSITION = CONT_RECT.get_center()
	if hide_layout:
		layout.visible = false
	queue_redraw()

var show_confirm := false
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	set_process(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()
	if Engine.is_editor_hint():
		## Aperçu du layout : image fixe, sans souris ni autoloads non-tool.
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_process(false)
		return
	# Écouter les changements de langue pour rafraîchir l'UI
	Localizer.language_changed.connect(_on_language_changed)
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	SKIN.draw(self, _hover_key, _pressed_key, _time, show_confirm,
		_language_label())


func _language_label() -> String:
	## Dans l'éditeur, Localizer n'est pas disponible : l'aperçu affiche EN.
	if Engine.is_editor_hint():
		return "EN"
	return Localizer.label()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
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


func cancel_confirm() -> bool:
	## Ferme la confirmation sans quitter les réglages (bouton retour Android).
	if not show_confirm:
		return false
	show_confirm = false
	_hover_key = ""
	queue_redraw()
	return true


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
	if is_inside_tree():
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




func _on_language_changed(language: String) -> void:
	queue_redraw()
