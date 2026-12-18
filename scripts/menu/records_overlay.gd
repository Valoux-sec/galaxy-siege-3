class_name RecordsOverlay
extends Control
## Couche interactive de la scène `recordsRoom` extraite.
##
## Affiche les records locaux (score max, niveau max, etc.)
## Bouton retour.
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
	## étirées en largeur, retour ancré à gauche, croix ancrée à droite.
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
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	BACK_RECT = GEOMETRY.back_rect()
	CLOSE_RECT = GEOMETRY.close_rect()
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func set_state(value: ShipState) -> void:
	state = value
	queue_redraw()


func _draw() -> void:
	var target = draw_target if draw_target != null else self
	SKIN.draw(target, state, _hover_key, stage_size, BACK_RECT, CLOSE_RECT)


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
			back_requested.emit()
			accept_event()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _key_at(position: Vector2) -> String:
	if CLOSE_RECT.has_point(position):
		return "close"
	if BACK_RECT.has_point(position):
		return "back"
	return ""


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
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
		"close", "back":
			back_requested.emit()
	queue_redraw()