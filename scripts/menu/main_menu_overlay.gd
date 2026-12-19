class_name MainMenuOverlay
extends Control
## Boutons de `mainMenu`, superposés au décor original rendu par SceneView.
##
## Les rectangles reprennent les MButton de Data/scenes.json : play
## (759/415, 96 × 96), trophées (517/431), réglages (597/431) et records
## (24/24, 104 × 36). Le bouton « Plus de jeux » (673/431) est retiré, et les
## anciens boutons rouges de la scène sont masqués : le skin redessine les
## quatre boutons (panneaux sombres, icônes vectorielles). Cette couche gère
## l'état, les zones de clic, les libellés et le retour visuel du survol.
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   main_menu_geometry.gd : nombres, accès au JSON, libellés des boutons
##   main_menu_skin.gd     : tout le dessin
##   main_menu_overlay.gd  : ce fichier — état et entrées

const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
const SKIN := preload("res://scripts/menu/main_menu_skin.gd")
const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const TOOLTIPS := preload("res://scripts/ux/tooltip_catalog.gd")
const NAV_STICK_DEADZONE := 0.55
const NAV_STICK_RELEASE := 0.30

signal continue_requested
signal settings_requested
signal trophies_requested
signal records_requested

## Rectangles courants des boutons, lus dans le layout de la scène puis dans
## le JSON en repli. Une seule source sert le dessin, le clic et le focus.
var _rects: Dictionary = {}
var _base_rects: Dictionary = {}
var stage_size := Vector2(App.STAGE_SIZE)
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer le
## vrai `_draw()` sans rendre d'image.
var draw_target = null
var state: ShipState = null
var mouse_position := Vector2.ZERO
var _hover_key := ""
## Clé survolée par le pointeur : seule source de l'infobulle. Le focus
## clavier/joypad change `_hover_key` sans ouvrir d'infobulle.
var _tooltip_key := ""
var _pressed_key := ""
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
var _touch_active := false
var notice := ""
var render_mode := false


func sync_main_menu_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
	_base_rects.clear()
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		_base_rects[key] = GEOMETRY.rect_for(key)
	if layout != null:
		var origin := Vector2.ZERO
		if layout is Control:
			origin = (layout as Control).position
		for value in layout.get_children():
			var control := value as Control
			if control == null:
				continue
			var node_key: String = GEOMETRY.LAYOUT_NODES.get(String(control.name), "")
			if node_key.is_empty():
				continue
			_base_rects[node_key] = Rect2(control.position + origin, control.size)
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : le groupe de boutons de droite
	## suit le bord droit, Records reste ancré à gauche.
	_ensure_base_rects()
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _ensure_base_rects() -> void:
	## Un appel direct à `apply_stage_layout()` sans `sync_main_menu_layout()`
	## doit partir de la géométrie JSON, jamais d'un dictionnaire vide.
	if not _base_rects.is_empty():
		return
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		_base_rects[key] = GEOMETRY.rect_for(key)


func _apply_layout() -> void:
	_rects.clear()
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	for key in _base_rects:
		var rect: Rect2 = _base_rects[key]
		if str(key) != "records":
			rect.position.x += extra
		_rects[key] = rect


func _rect_for(key: String) -> Rect2:
	if _rects.has(key):
		return _rects[key] as Rect2
	if _base_rects.has(key):
		return _base_rects[key] as Rect2
	return GEOMETRY.rect_for(key)


func _all_rects() -> Dictionary:
	var rects: Dictionary = {}
	for key in _focus_keys():
		rects[str(key)] = _rect_for(str(key))
	return rects


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	_ensure_base_rects()
	_apply_layout()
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
	if not is_inside_tree():
		return
	grab_focus()
	## Aucune sélection visible à l'ouverture : le premier appui (flèche,
	## validation ou stick) choisit Continuer, sans cadre ni infobulle.
	## Les rendus de référence (`render_mode`) restent inchangés.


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
		_tooltip_key = ""
		_pressed_key = ""
		_stick_axes = Vector2.ZERO
		_stick_direction = Vector2i.ZERO
	queue_redraw()


func button_rects() -> Array:
	var rects: Array = []
	for key in _focus_keys():
		rects.append(_rect_for(str(key)))
	return rects


func _on_language_changed(language: String) -> void:
	queue_redraw()


func _draw() -> void:
	var target = draw_target if draw_target != null else self
	SKIN.draw(target, state, _hover_key, notice, _all_rects(), stage_size)
	# Infobulle au survol uniquement : les rendus de référence sans survol
	# restent identiques au pixel près.
	if draw_target == null and not render_mode and not _tooltip_key.is_empty():
		var tip := TOOLTIPS.get_tip(_tooltip_key)
		if not tip.is_empty():
			var anchor := _rect_for(_tooltip_key)
			if anchor.size.x > 0.0:
				UX_KIT.draw_tooltip(self, anchor, tip, stage_size)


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
	## Alt+Entrée (plein écran) et les raccourcis modifiés restent au jeu.
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	match key.keycode:
		KEY_LEFT:
			_move_focus(Vector2.LEFT)
		KEY_RIGHT:
			_move_focus(Vector2.RIGHT)
		KEY_UP:
			_move_focus(Vector2.UP)
		KEY_DOWN:
			_move_focus(Vector2.DOWN)
		KEY_TAB:
			_cycle_tab_focus(-1 if key.shift_pressed else 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm_focus()
		_:
			return false
	return true


func _cycle_tab_focus(step: int) -> void:
	var keys := _focus_keys()
	if keys.is_empty():
		return
	var index := keys.find(_hover_key)
	if index < 0:
		_set_focus(str(keys[0] if step > 0 else keys[keys.size() - 1]))
		return
	_set_focus(str(keys[(index + step + keys.size()) % keys.size()]))


func _handle_joypad_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_DPAD_LEFT:
			_move_focus(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			_move_focus(Vector2.RIGHT)
		JOY_BUTTON_DPAD_UP:
			_move_focus(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN:
			_move_focus(Vector2.DOWN)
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
	var direction := _consume_stick_direction()
	if direction != Vector2i.ZERO:
		_move_focus(Vector2(direction))
	return true


func _consume_stick_direction() -> Vector2i:
	## Un cran par passage de seuil : maintenir le stick ne répète pas.
	var strength := _stick_axes.length()
	if strength < NAV_STICK_RELEASE:
		_stick_direction = Vector2i.ZERO
		return Vector2i.ZERO
	if strength < NAV_STICK_DEADZONE:
		return Vector2i.ZERO
	var direction := Vector2i.ZERO
	if absf(_stick_axes.x) >= absf(_stick_axes.y):
		direction = Vector2i(1 if _stick_axes.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if _stick_axes.y > 0.0 else -1)
	if direction == _stick_direction:
		return Vector2i.ZERO
	_stick_direction = direction
	return direction


func _focus_keys() -> Array:
	var keys: Array = []
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		if not keys.has(key):
			keys.append(key)
	return keys


func _move_focus(direction: Vector2) -> void:
	## Navigation spatiale sur les rectangles courants : le layout éditable
	## déplace les boutons sans casser l'ordre de tabulation.
	var keys := _focus_keys()
	var current := _hover_key if keys.has(_hover_key) else ""
	if current.is_empty():
		_set_focus("continue" if keys.has("continue") else str(keys[0]))
		return
	var origin := _rect_for(current).get_center()
	var best_key := ""
	var best_score := INF
	for key in keys:
		if key == current:
			continue
		var rect := _rect_for(key)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var delta := rect.get_center() - origin
		var primary := delta.dot(direction)
		if primary <= 0.5:
			continue
		var perpendicular := absf(delta.x * direction.y - delta.y * direction.x)
		# Un voisin presque à la même hauteur ne compte pas comme un voisin
		# vertical : sinon ↑ depuis Trophées choisit Continuer (15 px plus haut)
		# au lieu de Records.
		if primary < perpendicular * 0.5:
			continue
		var score := primary + perpendicular * 2.0
		if score < best_score:
			best_score = score
			best_key = str(key)
	if not best_key.is_empty():
		_set_focus(best_key)


func _set_focus(key: String, play_sound: bool = true) -> void:
	_tooltip_key = ""
	if key == _hover_key:
		return
	_hover_key = key
	if play_sound and not key.is_empty():
		Audio.play_sfx(3)
	queue_redraw()


func _confirm_focus() -> void:
	var keys := _focus_keys()
	if _hover_key.is_empty() or not keys.has(_hover_key):
		_hover_key = "continue" if keys.has("continue") else str(keys[0])
	if _hover_key.is_empty():
		return
	_activate(_hover_key)
	queue_redraw()


func _activate(key: String) -> void:
	match key:
		"continue":
			continue_requested.emit()
		"trophies":
			trophies_requested.emit()
		"settings":
			settings_requested.emit()
		"records":
			records_requested.emit()
			Audio.play_sfx(2)


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	_tooltip_key = key
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _key_at(position: Vector2) -> String:
	for button in GEOMETRY.BUTTONS:
		var key := str(button["key"])
		if _rect_for(key).has_point(position):
			return key
	return ""


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	mouse_position = position
	_pressed_key = _key_at(position)
	_hover_key = _pressed_key
	_tooltip_key = ""
	if not _pressed_key.is_empty():
		Audio.play_sfx(2)


func _end_press(position: Vector2) -> void:
	var pressed := _pressed_key
	_pressed_key = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	_activate(pressed)
	queue_redraw()