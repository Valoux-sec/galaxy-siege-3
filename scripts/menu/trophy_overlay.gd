class_name TrophyOverlay
extends Control
## Couche interactive de `trophyRoom`.
##
## Les cinq trophées et leurs textes viennent de TrophyRoom.as et de
## Data/scenes.json. La scène originale est rendue par SceneView ; ce contrôle
## remplace seulement la rangée et la DescriptionPane, car leur état dépend de
## la sauvegarde (obtenu ou non, compteur courant).
##
## Animations originales : auto-scroll horizontal, étoiles (toile d'étoiles),
## son de révélation (sound 1), notification (Notify).
##
## Découpage en trois fichiers (docs/UI-SCREEN-PATTERN.md) :
##   trophy_geometry.gd : constantes, accès au JSON Data/ui/trophyRoom.json
##   trophy_skin.gd     : tout le dessin
##   trophy_overlay.gd  : ce fichier — état, défilement, entrées

const GEOMETRY := preload("res://scripts/menu/trophy_geometry.gd")
const SKIN := preload("res://scripts/menu/trophy_skin.gd")
const NotifyScript := preload("res://scripts/ui/notify.gd")

signal close_requested

static var CLOSE_RECT := GEOMETRY.close_rect()
static var LEFT_RECT := GEOMETRY.left_rect()
static var RIGHT_RECT := GEOMETRY.right_rect()
var _base_close_rect := GEOMETRY.close_rect()
var _base_left_rect := GEOMETRY.left_rect()
var _base_right_rect := GEOMETRY.right_rect()
var stage_size := Vector2(App.STAGE_SIZE)
## Gouttière horizontale appliquée à la description et au décor.
var layout_offset := Vector2.ZERO
## Décalage propre à la rangée de cartes (centrée en 20:9, nulle en 820).
var row_offset := Vector2.ZERO
var _scroll_max := GEOMETRY.SCROLL_MAX


func sync_trophy_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
	_base_close_rect = GEOMETRY.close_rect()
	_base_left_rect = GEOMETRY.left_rect()
	_base_right_rect = GEOMETRY.right_rect()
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
				"LEFT_RECT": _base_left_rect = rect
				"RIGHT_RECT": _base_right_rect = rect
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : description et décor suivent
	## la gouttière, la rangée est recentrée (sans défilement si elle tient),
	## la croix et la flèche droite s'ancrent au bord droit.
	var next_size := Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	var width_changed := not next_size.is_equal_approx(stage_size)
	stage_size = next_size
	_apply_layout()
	if width_changed and not _stars.is_empty():
		_init_stars()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	layout_offset = Vector2(gutter, 0.0)
	row_offset = Vector2(GEOMETRY.row_offset(stage_size.x), 0.0)
	_scroll_max = GEOMETRY.max_scroll(stage_size.x)
	scroll_x = clampf(scroll_x, GEOMETRY.SCROLL_MIN, _scroll_max)
	CLOSE_RECT = Rect2(_base_close_rect.position + Vector2(extra, 0.0),
		_base_close_rect.size)
	LEFT_RECT = _base_left_rect
	RIGHT_RECT = Rect2(_base_right_rect.position + Vector2(extra, 0.0),
		_base_right_rect.size)


var state: ShipState = null
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image.
var draw_target = null
var selected_name := ""
var scroll_x := 0.0
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _pressed_key := ""
var _touch_active := false

# Auto-scroll
var _auto_scroll_timer := 0.0
var _auto_scroll_dir := 1.0
var _auto_scroll_paused := false
var _auto_scroll_pause_timer := 0.0
var _last_card_index := -1
var _auto_scroll_user_cooldown := 0.0  # temps restant avant reprise auto-scroll après interaction

# Particules étoiles
var _stars: Array[Dictionary] = []
var time_frozen := false

# Notify
var _notify: Notify = null
var _just_achieved: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	apply_stage_layout(Vector2(App.STAGE_SIZE))

	# Notify pour les animations de trophée
	_notify = NotifyScript.new()
	_notify.finished.connect(_on_notify_finished)
	add_child(_notify)

	_init_stars()


func _init_stars() -> void:
	## RNG semé : la position des poussières doit etre identique d'une
	## execution a l'autre, sinon le test golden-image comparerait du bruit.
	var rng := RandomNumberGenerator.new()
	rng.seed = GEOMETRY.STAR_SEED
	_stars.clear()
	for i in range(GEOMETRY.STAR_COUNT):
		_stars.append({
			"x": rng.randf_range(0.0, maxf(820.0, stage_size.x)),
			"y": rng.randf_range(0.0, 480.0),
			"vx": rng.randf_range(-1.0, 1.0),
			"vy": rng.randf_range(-1.0, 1.0),
			"size": rng.randf_range(GEOMETRY.STAR_SIZE[0], GEOMETRY.STAR_SIZE[1]),
			"max_alpha": rng.randf_range(GEOMETRY.STAR_MAX_ALPHA[0], GEOMETRY.STAR_MAX_ALPHA[1]),
			"age": rng.randf_range(0.0, GEOMETRY.STAR_LIFE),
			"color": _star_color(rng),
		})


func _star_color(rng: RandomNumberGenerator) -> Color:
	return GEOMETRY.STAR_COLORS[rng.randi() % GEOMETRY.STAR_COLORS.size()]


func set_render_mode(value: bool) -> void:
	## Captures reproductibles : le tirage des étoiles est semé, mais leur
	## dérive et leur âge dépendent des deltas réels des frames qui précèdent
	## `setup()`. On remet le tirage à zéro et on fige l'horloge, sans quoi
	## trophies.png change d'un rendu à l'autre.
	time_frozen = value
	set_process(not value)
	if time_frozen:
		scroll_x = GEOMETRY.SCROLL_MIN
		_auto_scroll_timer = 0.0
		_auto_scroll_dir = 1.0
		_auto_scroll_paused = false
		_auto_scroll_pause_timer = 0.0
		_last_card_index = -1
		_auto_scroll_user_cooldown = 0.0
		_init_stars()
	queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	selected_name = ""
	_just_achieved = ""
	if value != null:
		for entry in GEOMETRY.TROPHIES:
			if bool(value.achievements.get(str(entry["name"]), false)):
				selected_name = str(entry["name"])
				break
	queue_redraw()


func _process(delta: float) -> void:
	if time_frozen:
		return

	# User interaction cooldown (prevents auto-scroll from resuming immediately after manual scroll)
	if _auto_scroll_user_cooldown > 0.0:
		_auto_scroll_user_cooldown = maxf(0.0, _auto_scroll_user_cooldown - delta)

	# Auto-scroll
	if state != null and not _auto_scroll_paused and _auto_scroll_user_cooldown <= 0.0 \
			and _scroll_max > 0.0:
		_auto_scroll_timer += delta
		if _auto_scroll_timer >= GEOMETRY.AUTO_SCROLL_DELAY:
			scroll_x += _auto_scroll_dir * GEOMETRY.AUTO_SCROLL_SPEED * delta
			scroll_x = clampf(scroll_x, GEOMETRY.SCROLL_MIN, _scroll_max)
			# Pause at each trophy
			var current_card := _card_at_scroll_center()
			if current_card != _last_card_index and current_card >= 0:
				_auto_scroll_paused = true
				_auto_scroll_pause_timer = 0.0
				_last_card_index = current_card
			# Reverse at edges
			if scroll_x >= _scroll_max:
				_auto_scroll_dir = -1.0
				_auto_scroll_paused = true
				_auto_scroll_pause_timer = 0.0
			elif scroll_x <= GEOMETRY.SCROLL_MIN:
				_auto_scroll_dir = 1.0
				_auto_scroll_paused = true
				_auto_scroll_pause_timer = 0.0
	elif _auto_scroll_paused:
		_auto_scroll_pause_timer += delta
		if _auto_scroll_pause_timer >= GEOMETRY.AUTO_SCROLL_PAUSE:
			_auto_scroll_paused = false
			_auto_scroll_timer = 0.0

	# Update stars : derive lente, enroulement aux bords.
	for star in _stars:
		var vx: float = star["vx"]
		var vy: float = star["vy"]
		var speed: float = GEOMETRY.STAR_DRIFT_SPEED[0] + absf(vx) * (GEOMETRY.STAR_DRIFT_SPEED[1] - GEOMETRY.STAR_DRIFT_SPEED[0])
		star["x"] = star["x"] + vx * speed * delta
		star["y"] = star["y"] + vy * speed * delta
		star["age"] = star["age"] + delta
		# Enroulement : sortir par un bord fait reapparaitre de l'autre.
		var max_x := maxf(GEOMETRY.STAR_BOUND_X[1], stage_size.x + 12.0)
		if star["x"] < GEOMETRY.STAR_BOUND_X[0]:
			star["x"] = max_x
		elif star["x"] > max_x:
			star["x"] = GEOMETRY.STAR_BOUND_X[0]
		if star["y"] < GEOMETRY.STAR_BOUND_Y[0]:
			star["y"] = GEOMETRY.STAR_BOUND_Y[1]
		elif star["y"] > GEOMETRY.STAR_BOUND_Y[1]:
			star["y"] = GEOMETRY.STAR_BOUND_Y[0]

	queue_redraw()


func _card_at_scroll_center() -> int:
	# Retourne l'index du trophée le plus proche du centre visible.
	var best_idx := -1
	var best_dist := 1000.0
	var screen_center_x := stage_size.x * 0.5
	for i in range(GEOMETRY.TROPHIES.size()):
		var entry: Dictionary = GEOMETRY.TROPHIES[i]
		var center_x := float(entry["x"]) - scroll_x
		var dist := absf(center_x - screen_center_x)
		if dist < best_dist:
			best_dist = dist
			best_idx = i
	return best_idx


func set_scroll(value: float) -> void:
	scroll_x = clampf(value, GEOMETRY.SCROLL_MIN, _scroll_max)
	queue_redraw()


func trophy_names() -> Array:
	var result: Array = []
	for entry in GEOMETRY.TROPHIES:
		result.append(str(entry["name"]))
	return result


func card_center(entry: Dictionary) -> Vector2:
	return GEOMETRY.card_center(entry, scroll_x) + row_offset


func _draw() -> void:
	var target = draw_target if draw_target != null else self
	SKIN.draw(target, _stars, state, selected_name, scroll_x, _hover_key,
		stage_size, layout_offset, CLOSE_RECT, LEFT_RECT, RIGHT_RECT, row_offset)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		_update_hover(motion.position)
		accept_event()
	elif event is InputEventMouseButton:
		if _touch_active:
			return
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			_scroll(-GEOMETRY.SCROLL_STEP)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			_scroll(GEOMETRY.SCROLL_STEP)
			accept_event()
			return
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_press(mouse.position)
		else:
			_end_press(mouse.position)
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		var drag := event as InputEventScreenDrag
		mouse_position = drag.position
		_update_hover(drag.position)
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			close_requested.emit()
			accept_event()
		elif key.keycode == KEY_LEFT:
			_scroll(-GEOMETRY.SCROLL_STEP)
			accept_event()
		elif key.keycode == KEY_RIGHT:
			_scroll(GEOMETRY.SCROLL_STEP)
			accept_event()


func _update_hover(position: Vector2) -> void:
	var key := _key_at(position)
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)
	queue_redraw()


func _key_at(position: Vector2) -> String:
	if CLOSE_RECT.has_point(position):
		return "close"
	if _scroll_max > 0.0 and LEFT_RECT.has_point(position):
		return "left"
	if _scroll_max > 0.0 and RIGHT_RECT.has_point(position):
		return "right"
	if state != null:
		for entry in GEOMETRY.TROPHIES:
			var center := card_center(entry)
			if GEOMETRY.card_rect(center).has_point(position):
				return "card:" + str(entry["name"])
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
		"close":
			close_requested.emit()
		"left":
			_scroll(-GEOMETRY.SCROLL_STEP)
			_reset_auto_scroll()
		"right":
			_scroll(GEOMETRY.SCROLL_STEP)
			_reset_auto_scroll()
		_:
			if pressed.begins_with("card:"):
				selected_name = pressed.substr("card:".length())
				Audio.play_sfx(1)
	queue_redraw()


func _reset_auto_scroll() -> void:
	_auto_scroll_paused = true
	_auto_scroll_timer = 0.0
	_auto_scroll_pause_timer = 0.0
	_auto_scroll_user_cooldown = GEOMETRY.AUTO_SCROLL_USER_COOLDOWN


func _scroll(delta: float) -> void:
	set_scroll(scroll_x + delta)
	if not _hover_key.is_empty() and _hover_key.begins_with("card:"):
		_hover_key = ""
	_reset_auto_scroll()


func show_trophy_achieved(name: String) -> void:
	# Appelé quand un trophée vient d'être obtenu
	if _notify == null:
		return
	var title := DataStore.get_text("A_" + name, "default")
	var detail := DataStore.get_text("AG_" + name, "default")
	detail = detail.replace("%", str(ShipState.ACHIEVEMENT_TARGETS.get(name, 1)))
	_notify.show_notification(title, detail,
		Vector2(stage_size.x * 0.5, GEOMETRY.NOTIFY_CENTER.y))
	Audio.play_sfx(1)  # Son de révélation (sound 1)


func _on_notify_finished() -> void:
	# Notification terminée
	pass