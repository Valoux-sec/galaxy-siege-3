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

signal close_requested

const CLOSE_RECT := Rect2(747, 4, 64, 52)
const LEFT_RECT := Rect2(16, 408, 60, 58)
const RIGHT_RECT := Rect2(737, 408, 60, 58)
const CARD_SIZE := 128.0
const CARD_Y := 189.0
const CARD_STEP := 200.0
const SCROLL_MIN := 0.0
const SCROLL_MAX := 218.0
const TROPHIES := [
	{"name": "KILL3BOSS", "animation": 189, "x": 117.0},
	{"name": "SAVE20", "animation": 191, "x": 317.0},
	{"name": "BUILD45", "animation": 192, "x": 517.0},
	{"name": "UPGRADE20", "animation": 193, "x": 717.0},
	{"name": "WINNER", "animation": 190, "x": 917.0},
]
const LOCKED_TEXTURE := 21
const CORNER_TEXTURE := 12

# Auto-scroll
const AUTO_SCROLL_SPEED := 20.0  # px/sec
const AUTO_SCROLL_DELAY := 3.0   # sec avant de commencer
const AUTO_SCROLL_PAUSE := 2.0   # sec pause à chaque trophée
const AUTO_SCROLL_USER_COOLDOWN := 8.0  # sec après interaction utilisateur avant reprise auto-scroll

# Particules étoiles : poussière lente, pas une guirlande.
# - DERIVE : pas de vitesse aléatoire large, une obliquité fixe par étoile
# - ENROULEMENT : sortir d'un bord fait réapparaître de l'autre, jamais de saut
# - ENVELOPPE : montée à l'apparition, descente douce à la fin (pas de clignotement)
# - PALETTE : tons chauds très désaturés, jamais de plein jaune criard
const STAR_COUNT := 12
const STAR_FADE_IN := 0.35   # secondes pour monter à l'opacité maximale
const STAR_LIFE := 6.0       # secondes : une etoile traverse serenelement
const STAR_DRIFT_SPEED := [14.0, 26.0]  # px/sec (min, max) : dérive lente
const STAR_SIZE := [1.1, 2.0]
const STAR_MAX_ALPHA := [0.16, 0.36]

var state: ShipState = null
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
var _time := 0.0

# Notify
var _notify: Notify = null
var _just_achieved: String = ""

const NotifyScript := preload("res://scripts/ui/notify.gd")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	
	# Notify pour les animations de trophée
	_notify = NotifyScript.new()
	_notify.finished.connect(_on_notify_finished)
	add_child(_notify)
	
	_init_stars()




func _init_stars() -> void:
	_stars.clear()
	for i in range(STAR_COUNT):
		_stars.append({
			"x": randf_range(0.0, 820.0),
			"y": randf_range(0.0, 480.0),
			"vx": randf_range(-1.0, 1.0),
			"vy": randf_range(-1.0, 1.0),
			"size": randf_range(STAR_SIZE[0], STAR_SIZE[1]),
			"max_alpha": randf_range(STAR_MAX_ALPHA[0], STAR_MAX_ALPHA[1]),
			"age": randf_range(0.0, STAR_LIFE),
			"color": _star_color(),
		})


func _star_color() -> Color:
	## Tons chauds desatures (blanc dore, ambre doux, orange de braise) :
	## jamais de jaune de plumage, qui se lit comme du confetti.
	var colors := [
		Color(1.0, 0.98, 0.86, 1.0),
		Color(1.0, 0.90, 0.62, 1.0),
		Color(1.0, 0.82, 0.45, 1.0),
	]
	return colors[randi() % colors.size()]
func set_state(value: ShipState) -> void:
	state = value
	selected_name = ""
	_just_achieved = ""
	if value != null:
		for entry in TROPHIES:
			if bool(value.achievements.get(str(entry["name"]), false)):
				selected_name = str(entry["name"])
				break
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	
	# User interaction cooldown (prevents auto-scroll from resuming immediately after manual scroll)
	if _auto_scroll_user_cooldown > 0.0:
		_auto_scroll_user_cooldown = maxf(0.0, _auto_scroll_user_cooldown - delta)
	
	# Auto-scroll
	if state != null and not _auto_scroll_paused and _auto_scroll_user_cooldown <= 0.0:
		_auto_scroll_timer += delta
		if _auto_scroll_timer >= AUTO_SCROLL_DELAY:
			scroll_x += _auto_scroll_dir * AUTO_SCROLL_SPEED * delta
			scroll_x = clampf(scroll_x, SCROLL_MIN, SCROLL_MAX)
			# Pause at each trophy
			var current_card := _card_at_scroll_center()
			if current_card != _last_card_index and current_card >= 0:
				_auto_scroll_paused = true
				_auto_scroll_pause_timer = 0.0
				_last_card_index = current_card
			# Reverse at edges
			if scroll_x >= SCROLL_MAX:
				_auto_scroll_dir = -1.0
				_auto_scroll_paused = true
				_auto_scroll_pause_timer = 0.0
			elif scroll_x <= SCROLL_MIN:
				_auto_scroll_dir = 1.0
				_auto_scroll_paused = true
				_auto_scroll_pause_timer = 0.0
	elif _auto_scroll_paused:
		_auto_scroll_pause_timer += delta
		if _auto_scroll_pause_timer >= AUTO_SCROLL_PAUSE:
			_auto_scroll_paused = false
			_auto_scroll_timer = 0.0
	
	# Update stars : derive lente, enveloppe d alpha, enroulement aux bords.
	for star in _stars:
		var vx: float = star["vx"]
		var vy: float = star["vy"]
		var speed: float = STAR_DRIFT_SPEED[0] + absf(vx) * (STAR_DRIFT_SPEED[1] - STAR_DRIFT_SPEED[0])
		star["x"] = star["x"] + vx * speed * delta
		star["y"] = star["y"] + vy * speed * delta
		star["age"] = star["age"] + delta
		# Enroulement : sortir par un bord fait reapparaitre de l autre.
		if star["x"] < -12.0:
			star["x"] = 832.0
		elif star["x"] > 832.0:
			star["x"] = -12.0
		if star["y"] < -12.0:
			star["y"] = 492.0
		elif star["y"] > 492.0:
			star["y"] = -12.0

	queue_redraw()


func _card_at_scroll_center() -> int:
	# Retourne l'index du trophée le plus proche du centre visible (410px)
	var best_idx := -1
	var best_dist := 1000.0
	for i in range(TROPHIES.size()):
		var entry: Dictionary = TROPHIES[i]
		var center_x := float(entry["x"]) - scroll_x
		var dist := absf(center_x - 410.0)
		if dist < best_dist:
			best_dist = dist
			best_idx = i
	return best_idx


func set_scroll(value: float) -> void:
	scroll_x = clampf(value, SCROLL_MIN, SCROLL_MAX)
	queue_redraw()


func trophy_names() -> Array:
	var result: Array = []
	for entry in TROPHIES:
		result.append(str(entry["name"]))
	return result


func card_center(entry: Dictionary) -> Vector2:
	return Vector2(float(entry["x"]) - scroll_x, CARD_Y)


func _draw() -> void:
	_draw_stars()
	_draw_title()
	_draw_trophies()
	_draw_description()
	_draw_close()
	_draw_arrows()


func _draw_stars() -> void:
	## Poussiere chaude : un halo large et tres transparentes avec un noyau
	## clair. Deux cercles par etoile coutent peu et remplacent l'aplat brut,
	## qui se lisait comme des boutons de confetti.
	for star in _stars:
		var age: float = float(star["age"])
		var life: float = STAR_LIFE
		var t: float = fposmod(age, life)
		# Enveloppe : montee pendant FADE_IN, palier, puis descente douce.
		var env: float = 1.0
		if t < STAR_FADE_IN:
			env = t / STAR_FADE_IN
			env = env * env * (3.0 - 2.0 * env)
		else:
			var rest: float = (life - t) / maxf(0.001, life - STAR_FADE_IN)
			env = rest * rest * (3.0 - 2.0 * rest)
		var alpha: float = float(star["max_alpha"]) * env
		if alpha <= 0.002:
			continue
		var color: Color = star["color"]
		var pos := Vector2(float(star["x"]), float(star["y"]))
		var size: float = float(star["size"])
		# Halo : deux fois le noyau, tres faible.
		draw_circle(pos, size * 2.6,
			Color(color.r, color.g, color.b, alpha * 0.18))
		# Noyau.
		draw_circle(pos, size, Color(color.r, color.g, color.b, alpha))
		# Pupille presque blanche : donne du piquant sans durcir le contour.
		draw_circle(pos, size * 0.45, Color(1.0, 1.0, 1.0, alpha * 0.55))


func _draw_title() -> void:
	draw_string(HangarAssets.font(), Vector2(0, 84),
		DataStore.get_text("TROPHYROOM", "default"), HORIZONTAL_ALIGNMENT_CENTER,
		820, 26, Color(0.9, 0.94, 1.0, 0.98))


func _draw_trophies() -> void:
	if state == null:
		return
	for entry in TROPHIES:
		var center := card_center(entry)
		if center.x < -100.0 or center.x > 920.0:
			continue
		var name := str(entry["name"])
		var achieved := bool(state.achievements.get(name, false))
		var hovered := _hover_key == "card:" + name
		var texture := HangarAssets.texture(int(entry["animation"]), 0) if achieved \
			else HangarAssets.texture(LOCKED_TEXTURE, 0)
		if texture != null:
			var natural := texture.get_size()
			draw_set_transform(center, 0.0, Vector2.ONE)
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 1, 1, 1.0 if achieved else 0.72))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var frame_color := Color(0.32, 0.92, 0.7, 0.9 if hovered else 0.55) if achieved \
			else Color(0.55, 0.64, 0.7, 0.55)
		draw_rect(Rect2(center - Vector2(64, 64), Vector2(128, 128)),
			frame_color, false, 1.5 if hovered else 1.0)
		if selected_name == name:
			_draw_selection(center)
		draw_string(HangarAssets.font(), Vector2(center.x - 90, center.y + 83),
			DataStore.get_text("A_" + name, "default"),
			HORIZONTAL_ALIGNMENT_CENTER, 180, 11,
			Color(0.94, 0.96, 1.0, 0.96) if achieved else Color(0.6, 0.68, 0.74, 0.85))
		if not achieved:
			draw_string(HangarAssets.font(), Vector2(center.x - 90, center.y + 99),
				"%d / %d" % [state.achievement_progress(name), state.achievement_target(name)],
				HORIZONTAL_ALIGNMENT_CENTER, 180, 9, Color(1.0, 0.72, 0.5, 0.9))


func _draw_selection(center: Vector2) -> void:
	var texture := HangarAssets.texture(CORNER_TEXTURE, 0)
	if texture == null:
		draw_rect(Rect2(center - Vector2(70, 70), Vector2(140, 140)),
			Color(0.5, 1, 0.8, 0.7), false, 2.0)
		return
	var size := texture.get_size()
	for offset in [Vector2(-70, -70), Vector2(70, -70), Vector2(-70, 70), Vector2(70, 70)]:
		draw_set_transform(center + offset, 0.0, Vector2.ONE)
		draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(0.55, 1, 0.8, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_description() -> void:
	if state == null or selected_name.is_empty():
		draw_string(HangarAssets.font(), Vector2(180, 402),
			"Cliquez sur un trophée", HORIZONTAL_ALIGNMENT_CENTER, 460, 11,
			Color(0.65, 0.76, 0.84, 0.75))
		return
	var achieved := bool(state.achievements.get(selected_name, false))
	var title := DataStore.get_text("A_" + selected_name, "default")
	var detail := DataStore.get_text(("AG_" if achieved else "AN_") + selected_name, "default")
	detail = detail.replace("%", str(state.achievement_target(selected_name)))
	if not achieved and state.achievement_target(selected_name) > 1:
		detail += "\n%s %d / %d" % [
			DataStore.get_text("CURRENTCOUNT:", "default"),
			state.achievement_progress(selected_name),
			state.achievement_target(selected_name)]
	draw_string(HangarAssets.font(), Vector2(180, 349), title,
		HORIZONTAL_ALIGNMENT_CENTER, 460, 17,
		Color(0.55, 1.0, 0.78, 0.98) if achieved else Color(0.82, 0.86, 0.94, 0.96))
	draw_multiline_string(HangarAssets.font(), Vector2(190, 383), detail,
		HORIZONTAL_ALIGNMENT_CENTER, 440, 11, 3,
		Color(0.76, 0.86, 0.92, 0.92))


func _draw_close() -> void:
	if _hover_key == "close":
		draw_circle(CLOSE_RECT.get_center(), 30, Color(0.4, 0.92, 0.72, 0.28))


func _draw_arrows() -> void:
	if _hover_key == "left":
		draw_circle(LEFT_RECT.get_center(), 28, Color(0.4, 0.92, 0.72, 0.24))
	if _hover_key == "right":
		draw_circle(RIGHT_RECT.get_center(), 28, Color(0.4, 0.92, 0.72, 0.24))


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
			_scroll(-80.0)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			_scroll(80.0)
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
			_scroll(-80.0)
			accept_event()
		elif key.keycode == KEY_RIGHT:
			_scroll(80.0)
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
	if LEFT_RECT.has_point(position):
		return "left"
	if RIGHT_RECT.has_point(position):
		return "right"
	if state != null:
		for entry in TROPHIES:
			var center := card_center(entry)
			if Rect2(center - Vector2(64, 64), Vector2(128, 128)).has_point(position):
				return "card:" + str(entry["name"])
	return ""


func _begin_press(position: Vector2) -> void:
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
			_scroll(-80.0)
			_reset_auto_scroll()
		"right":
			_scroll(80.0)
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
	_auto_scroll_user_cooldown = AUTO_SCROLL_USER_COOLDOWN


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
	_notify.show_notification(title, detail, Vector2(410, 300))
	Audio.play_sfx(1)  # Son de révélation (sound 1)


func _on_notify_finished() -> void:
	# Notification terminée
	pass
