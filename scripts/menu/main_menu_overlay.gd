class_name MainMenuOverlay
extends Control
## Boutons de `mainMenu`, superposés au décor original rendu par SceneView.
##
## Les rectangles reprennent les MButton de Data/scenes.json : play
## (759/415, 96 × 96), trophées (517/431), réglages (597/431) et classement
## (673/431). Les icônes sont déjà dessinées par la scène ; cette couche ajoute
## les zones de clic, les libellés et le retour visuel du survol.
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   main_menu_geometry.gd : nombres, accès au JSON, libellés des boutons
##   main_menu_skin.gd     : tout le dessin
##   main_menu_overlay.gd  : ce fichier — état et entrées

const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
const SKIN := preload("res://scripts/menu/main_menu_skin.gd")
const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const TOOLTIPS := preload("res://scripts/ux/tooltip_catalog.gd")

signal continue_requested
signal settings_requested
signal trophies_requested
signal records_requested

static var CONTINUE_RECT := GEOMETRY.continue_rect()
static var TROPHY_RECT := GEOMETRY.trophy_rect()
static var SETTINGS_RECT := GEOMETRY.settings_rect()
static var INFO_RECT := GEOMETRY.info_rect()
## Records : remplace le classement Google Play absent de l'original.
static var RECORDS_RECT := GEOMETRY.records_rect()
static var LANG_RECT := GEOMETRY.lang_rect()


func sync_main_menu_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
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
			"CONTINUE_RECT": CONTINUE_RECT = rect
			"TROPHY_RECT": TROPHY_RECT = rect
			"SETTINGS_RECT": SETTINGS_RECT = rect
			"INFO_RECT": INFO_RECT = rect
			"RECORDS_RECT": RECORDS_RECT = rect
			"LANG_RECT": LANG_RECT = rect
	if hide_layout:
		layout.visible = false
	queue_redraw()


var state: ShipState = null
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false
var _status_timer := 0.0
var notice := ""
var render_mode := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	if Engine.is_editor_hint():
		## Aperçu du layout : image fixe, la souris reste aux zones éditables.
		## Localizer n'est pas un autoload @tool : ne pas le toucher ici.
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_process(false)
		return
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


func set_render_mode(value: bool) -> void:
	render_mode = value
	if render_mode:
		_hover_key = ""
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
	SKIN.draw(self, state, _hover_key, notice, _status_timer > 0.0,
		_language_label())
	# Infobulle au survol uniquement : les rendus de référence sans survol
	# restent identiques au pixel près.
	if not render_mode and not _hover_key.is_empty():
		var tip := TOOLTIPS.get_tip(_hover_key)
		if not tip.is_empty():
			var anchor := GEOMETRY.rect_for(_hover_key)
			if anchor.size.x > 0.0:
				UX_KIT.draw_tooltip(self, anchor, tip, Vector2(App.STAGE_SIZE))


func _language_label() -> String:
	## Dans l'éditeur, Localizer n'est pas disponible : l'aperçu affiche EN.
	if Engine.is_editor_hint():
		return "EN"
	return Localizer.label()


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
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		if GEOMETRY.rect_for(key).has_point(position):
			return key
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
			_status_timer = GEOMETRY.STATUS_DURATION
		"lang":
			Localizer.cycle_language()
			Audio.play_sfx(2)
		"records":
			records_requested.emit()
			Audio.play_sfx(2)
	queue_redraw()