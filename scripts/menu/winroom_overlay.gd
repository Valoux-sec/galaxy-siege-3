class_name WinRoomOverlay
extends Control
## Textes et bouton de `winroom` ; le décor et la planète viennent de la scène.
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   winroom_geometry.gd : nombres et accès au JSON
##   winroom_skin.gd     : tout le dessin
##   winroom_overlay.gd  : ce fichier — état et entrées

const GEOMETRY := preload("res://scripts/menu/winroom_geometry.gd")
const SKIN := preload("res://scripts/menu/winroom_skin.gd")

signal close_requested

static var CLOSE_RECT := GEOMETRY.close_rect()
var _base_close_rect := GEOMETRY.close_rect()
var stage_size := Vector2(App.STAGE_SIZE)
## Décalage des textes : ils suivent le décor étendu, pas le centre du stage.
var text_x := 0.0


func sync_winroom_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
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
				"CLOSE_RECT": _base_close_rect = rect
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : la croix s'ancre au bord droit,
	## les textes suivent le décor décalé avec la gouttière.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	text_x = maxf(0.0, stage_size.x - GEOMETRY.TEXT_WIDTH)
	CLOSE_RECT = Rect2(_base_close_rect.position + Vector2(extra, 0.0),
		_base_close_rect.size)


var mouse_position := Vector2.ZERO
var _hover_close := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	if is_inside_tree():
		_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	if is_inside_tree():
		grab_focus()


func _draw() -> void:
	SKIN.draw(self, _hover_close, CLOSE_RECT, text_x)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_set_hover(CLOSE_RECT.has_point(motion.position))
		accept_event()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed \
				and CLOSE_RECT.has_point(mouse.position):
			Audio.play_sfx(2)
			close_requested.emit()
			accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and CLOSE_RECT.has_point(touch.position):
			Audio.play_sfx(2)
			close_requested.emit()
			accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			close_requested.emit()
			accept_event()


func _set_hover(value: bool) -> void:
	if value == _hover_close:
		return
	_hover_close = value
	if value:
		Audio.play_sfx(3)
	queue_redraw()