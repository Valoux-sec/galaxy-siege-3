class_name MapOverlay
extends Control
## Couche interactive de mapScene : étoiles, liens, sélection, description et
## confirmation. Le décor statique (fond, grille, cadre de description) reste
## rendu par SceneView ; cette couche reprend les comportements de MapScene.as.

signal state_changed
signal launch_requested(level_x: int, level_y: int)
signal back_requested

const OK_RECT := Rect2(672, 414, 62, 52)
const CANCEL_RECT := Rect2(746, 414, 62, 52)
const INFO_RECT := Rect2(362, 412, 62, 52)
const INFO_CLOSE_RECT := Rect2(646, 116, 88, 34)
const PAN_THRESHOLD := 70.0
const CLICK_THRESHOLD := 8.0
const NODE_RADIUS := 30.0

var state: ShipState = null
var shift_x := 0
var selected_key := ""
var model: Dictionary = {}
var hover_key := ""
var mouse_position := Vector2.ZERO
var mouse_inside := false
var show_info := false
var _press_position := Vector2.ZERO
var _press_key := ""
var _dragging := false
var _touch_active := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(func() -> void:
		mouse_inside = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		mouse_inside = false
		hover_key = ""
		queue_redraw())
	set_process(true)
	queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	shift_x = clampi(state.current_level.x if state != null else 0, 0, ProgressRules.FINAL_LEVEL)
	_rebuild()
	_choose_default()
	queue_redraw()


func set_shift(value: int) -> void:
	shift_x = clampi(value, 0, ProgressRules.FINAL_LEVEL)
	_rebuild()
	if _node_by_key(selected_key).is_empty():
		_choose_default()
	queue_redraw()


func _rebuild() -> void:
	model = MapModel.build(state, shift_x)


func _choose_default() -> void:
	if state == null:
		selected_key = ""
		return
	var current := _node_at_level(state.current_level.x, state.current_level.y)
	if not current.is_empty() and bool(current["available"]):
		selected_key = str(current["key"])
		return
	var available := _first_available()
	if not available.is_empty():
		selected_key = str(available["key"])
		return
	if not current.is_empty():
		selected_key = str(current["key"])
		return
	selected_key = ""


func _first_available() -> Dictionary:
	# MapScene.availableLevel n'est affecté que par les étoiles `isMid`.
	# Les leurres d'un même niveau restent cliquables si LevelSelector les
	# déclare disponibles, mais ne servent jamais de sélection par défaut.
	for node in model.get("nodes", []):
		if bool(node.get("available", false)) and bool(node.get("isMid", false)):
			return node
	return {}


func _node_at_level(level_x: int, level_y: int) -> Dictionary:
	for node in model.get("nodes", []):
		if int(node["level"]) == level_x and int(node["yLevel"]) == level_y:
			return node
	return {}


func _node_by_key(key: String) -> Dictionary:
	if key.is_empty():
		return {}
	for node in model.get("nodes", []):
		if str(node["key"]) == key:
			return node
	return {}


func selected_node() -> Dictionary:
	return _node_by_key(selected_key)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


# --- Dessin -----------------------------------------------------------------

func _draw() -> void:
	_draw_decorations()
	_draw_links()
	_draw_nodes()
	_draw_focus()
	_draw_description()
	_draw_buttons()
	if show_info:
		_draw_info_panel()


func _draw_decorations() -> void:
	var texture := HangarAssets.texture(178, 0)
	if texture == null:
		return
	for value in model.get("decorations", []):
		var item: Dictionary = value
		var size := texture.get_size()
		draw_set_transform(Vector2(float(item["x"]), float(item["y"])),
			float(item["rotation"]), Vector2.ONE * float(item["scale"]))
		draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, 0.62))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_links() -> void:
	var texture := HangarAssets.texture(95, 0)
	if texture == null:
		return
	for value in model.get("links", []):
		var link: Dictionary = value
		var size := texture.get_size()
		var link_scale := float(link["scaleX"])
		draw_set_transform(Vector2(float(link["x"]), float(link["y"])),
			float(link["rotation"]), Vector2(link_scale, 1.0))
		draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(0.5, 0.72, 0.9, 0.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_nodes() -> void:
	var font := HangarAssets.font()
	var planet_texture := HangarAssets.texture(96, 0)
	var lock_texture := HangarAssets.texture(179, 0)
	var highlight_texture := HangarAssets.texture(99, 0)
	if planet_texture == null:
		return
	for value in model.get("nodes", []):
		var node: Dictionary = value
		var center := Vector2(float(node["x"]), float(node["y"]))
		var planet_scale := float(node["planetScale"])
		var modulate := Color(1, 1, 1, 1)
		if bool(node["locked"]):
			modulate = Color(0.52, 0.6, 0.68, 0.78)
		elif bool(node["completed"]):
			modulate = Color(0.7, 1.0, 0.78, 0.96)
		_draw_texture_centered(planet_texture,
			HangarAssets.texture(96, int(node["planetFrame"])), center,
			planet_scale, modulate)
		if bool(node["highlight"]) and highlight_texture != null:
			var highlight_frame := int(_time * 8.0) % maxi(1, _frame_count(99))
			var ring := HangarAssets.texture(99, highlight_frame)
			if ring != null:
				_draw_texture_centered(planet_texture, ring, center,
					planet_scale * 0.9, Color(1, 1, 1, 0.7))
		if bool(node["locked"]) and lock_texture != null:
			_draw_texture_centered(planet_texture, lock_texture,
				center + Vector2(0, 8), 0.7, Color(1, 0.8, 0.55, 0.9))
		var label_scale := float(node["labelScale"])
		var label_position := center + Vector2(28, -52) * label_scale
		var label := str(node["name"])
		draw_string(font, label_position + Vector2(-52, 0), label,
			HORIZONTAL_ALIGNMENT_CENTER, 104, maxi(8, int(10 * label_scale)),
			Color(0.78, 0.9, 1.0, 0.92))
		if bool(node["current"]):
			var ship_texture := HangarAssets.texture(97, int(_time * 8.0) % 8)
			if ship_texture != null:
				_draw_texture_centered(planet_texture, ship_texture,
					center + Vector2(-50, 0), 0.8, Color(1, 1, 1, 0.95), PI / 2.0)


func _draw_texture_centered(_fallback: Texture2D, texture: Texture2D, at: Vector2,
		scale_value: float, tint: Color, rotation: float = 0.0) -> void:
	if texture == null:
		return
	var size := texture.get_size()
	draw_set_transform(at, rotation, Vector2.ONE * scale_value)
	draw_texture_rect(texture, Rect2(-size / 2.0, size), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _frame_count(animation_id: int) -> int:
	var data := DataStore.get_texture(animation_id)
	var sprite := data.get("sprite", {}) as Dictionary
	return maxi(1, int(sprite.get("frames", 1)))


func _draw_focus() -> void:
	var node := selected_node()
	if node.is_empty():
		return
	var center := Vector2(float(node["x"]), float(node["y"]))
	var texture := HangarAssets.texture(12, 0)
	if texture == null:
		draw_arc(center, 30, 0.0, TAU, 32, Color(0.55, 1, 0.8, 0.6), 1.0)
		return
	var half := texture.get_size() / 2.0
	# Pic_selectCorner est un coin en L orienté vers le bas-droite. Chaque
	# coin du cadre doit recevoir un quart de tour de plus pour refermer le
	# rectangle autour de la planète.
	var corners := [
		[Vector2(-18, -18), 0.0],
		[Vector2(18, -18), PI / 2.0],
		[Vector2(18, 18), PI],
		[Vector2(-18, 18), -PI / 2.0],
	]
	for corner in corners:
		var target: Vector2 = center + (corner[0] as Vector2)
		draw_set_transform(target, float(corner[1]), Vector2.ONE)
		draw_texture_rect(texture, Rect2(-half, texture.get_size()), false,
			Color(0.55, 1, 0.8, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_description() -> void:
	var node := selected_node()
	var font := HangarAssets.font()
	if node.is_empty():
		return
	var completed := bool(node["completed"])
	var state_text := DataStore.get_text("COMPLETED", "default") if completed \
		else "%s %d" % [DataStore.get_text("DANGER", "default"), int(node["level"])]
	var state_color := Color(0.48, 1.0, 0.58, 0.96) if completed \
		else Color(1.0, 0.3, 0.3, 0.96)
	draw_string(font, Vector2(190, 407), str(node["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, 500, 14, Color(0.9, 0.78, 1.0, 0.98))
	draw_string(font, Vector2(190, 426), state_text,
		HORIZONTAL_ALIGNMENT_LEFT, 500, 11, state_color)
	draw_string(font, Vector2(190, 444),
		"%s %s" % [DataStore.get_text("G_PLACE", "default"),
			ProgressRules.map_label(int(node["level"]), int(node["yLevel"]))],
		HORIZONTAL_ALIGNMENT_LEFT, 500, 10, Color(0.72, 0.85, 0.94, 0.9))


func button_visibility() -> Dictionary:
	if state == null:
		return {"ok": false, "info": false, "cancel": false}
	var node := selected_node()
	return {
		"ok": not node.is_empty() and bool(node["available"]),
		"info": not node.is_empty() and not bool(node["completed"]),
		"cancel": shift_x != 0 \
			or not state.is_level_completed(state.current_level.x, state.current_level.y),
	}


func _draw_buttons() -> void:
	if state == null:
		return
	var visible_buttons := button_visibility()
	_draw_button(OK_RECT, 144, bool(visible_buttons["ok"]))
	_draw_button(INFO_RECT, 105, bool(visible_buttons["info"]))
	_draw_button(CANCEL_RECT, 100, bool(visible_buttons["cancel"]))


func _draw_button(rect: Rect2, texture_id: int, visible_button: bool) -> void:
	if not visible_button:
		return
	var texture := HangarAssets.texture(texture_id, 0)
	if texture == null:
		return
	var hovered := rect.has_point(mouse_position) and mouse_inside
	var tint := Color(1, 1, 1, 0.96 if hovered else 0.82)
	_draw_texture_centered(texture, texture, rect.get_center(), 1.0, tint)


func _draw_info_panel() -> void:
	var node := selected_node()
	if node.is_empty():
		return
	draw_rect(Rect2(0, 0, 820, 480), Color(0.01, 0.02, 0.04, 0.8))
	draw_rect(Rect2(170, 90, 480, 300), Color(0.05, 0.08, 0.12, 0.98))
	draw_rect(Rect2(170, 90, 480, 300), Color(0.35, 0.75, 0.75, 0.55), false, 1.5)
	var font := HangarAssets.font()
	draw_string(font, Vector2(192, 128), str(node["name"]),
		HORIZONTAL_ALIGNMENT_LEFT, 430, 22, Color(0.9, 0.82, 1.0, 0.98))
	draw_string(font, Vector2(192, 160),
		"%s %d" % [DataStore.get_text("DANGERLEVEL", "default"), int(node["level"])],
		HORIZONTAL_ALIGNMENT_LEFT, 430, 13, Color(1.0, 0.36, 0.32, 0.96))
	draw_string(font, Vector2(192, 188), DataStore.get_text("ARHVIDEON", "default"),
		HORIZONTAL_ALIGNMENT_LEFT, 430, 11, Color(0.72, 0.86, 0.94, 0.92))
	draw_string(font, Vector2(192, 206), "mov_%s.avi" % _hex_seed(int(node["seed"])),
		HORIZONTAL_ALIGNMENT_LEFT, 430, 10, Color(0.58, 0.72, 0.82, 0.86))
	draw_string(font, Vector2(192, 242),
		"%s %s" % [DataStore.get_text("G_PLACE", "default"),
			ProgressRules.map_label(int(node["level"]), int(node["yLevel"]))],
		HORIZONTAL_ALIGNMENT_LEFT, 430, 11, Color(0.76, 0.9, 0.96, 0.92))
	draw_string(font, Vector2(192, 274), "Niveau %d / 127" % int(node["level"]),
		HORIZONTAL_ALIGNMENT_LEFT, 430, 11, Color(0.76, 0.9, 0.96, 0.92))
	var close_texture := HangarAssets.texture(4, 0)
	if close_texture != null:
		_draw_texture_centered(close_texture, close_texture,
			INFO_CLOSE_RECT.get_center(), 1.0, Color(1, 1, 1, 0.9))
	draw_string(font, Vector2(192, 342), "Échap / clic pour fermer",
		HORIZONTAL_ALIGNMENT_LEFT, 430, 9, Color(0.55, 0.7, 0.78, 0.8))


func _hex_seed(value: int) -> String:
	return "%X" % (value & 0xFFFFFFFF)


# --- Interactions -----------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		var motion := event as InputEventMouseMotion
		mouse_position = motion.position
		mouse_inside = true
		if _press_key == "map":
			if motion.position.distance_to(_press_position) > NODE_RADIUS:
				_dragging = true
		_set_hover_key(str(_node_at_point(motion.position).get("key", "")))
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
		mouse_inside = true
		if _press_key == "map" and drag.position.distance_to(_press_position) > NODE_RADIUS:
			_dragging = true
		_set_hover_key(str(_node_at_point(drag.position).get("key", "")))
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		match key.keycode:
			KEY_ESCAPE:
				if show_info:
					show_info = false
					Audio.set_modal(false)
					Audio.play_sfx(2)
				else:
					Audio.play_sfx(2)
					_cancel()
			KEY_LEFT:
				set_shift(shift_x - 1)
			KEY_RIGHT:
				set_shift(shift_x + 1)
			KEY_ENTER, KEY_KP_ENTER:
				_confirm()
		accept_event()


func _begin_press(position: Vector2) -> void:
	grab_focus()
	mouse_position = position
	if show_info:
		show_info = false
		Audio.set_modal(false)
		Audio.play_sfx(2)
		queue_redraw()
		return
	var visible_buttons := button_visibility()
	if bool(visible_buttons["ok"]) and OK_RECT.has_point(position):
		_press_key = "ok"
		Audio.play_sfx(2)
		return
	if bool(visible_buttons["info"]) and INFO_RECT.has_point(position):
		_press_key = "info"
		Audio.play_sfx(2)
		return
	if bool(visible_buttons["cancel"]) and CANCEL_RECT.has_point(position):
		_press_key = "cancel"
		Audio.play_sfx(2)
		return
	var node := _node_at_point(position)
	if not node.is_empty():
		selected_key = str(node["key"])
		_press_key = "node"
		_press_position = position
		Audio.play_sfx(2)
		queue_redraw()
		return
	_press_key = "map"
	_press_position = position
	_dragging = false


func _end_press(position: Vector2) -> void:
	mouse_position = position
	var pressed := _press_key
	_press_key = ""
	if show_info:
		return
	match pressed:
		"ok":
			if OK_RECT.has_point(position):
				_confirm()
		"info":
			if INFO_RECT.has_point(position):
				show_info = true
				Audio.set_modal(true)
		"cancel":
			if CANCEL_RECT.has_point(position):
				_cancel()
		"node":
			if position.distance_to(_press_position) <= CLICK_THRESHOLD:
				var node := _node_at_point(position)
				if not node.is_empty():
					selected_key = str(node["key"])
		"map":
			var delta := position.x - _press_position.x
			if absf(delta) >= PAN_THRESHOLD:
				set_shift(shift_x - int(signf(delta)))
	_dragging = false
	queue_redraw()


func _node_at_point(position: Vector2) -> Dictionary:
	var best := {}
	var best_distance := INF
	for value in model.get("nodes", []):
		var node: Dictionary = value
		var center := Vector2(float(node["x"]), float(node["y"]))
		var radius := maxf(18.0, NODE_RADIUS * float(node["planetScale"]))
		var distance := position.distance_to(center)
		if distance <= radius and distance < best_distance:
			best = node
			best_distance = distance
	return best


func _set_hover_key(key: String) -> void:
	if key == hover_key:
		return
	hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _confirm() -> void:
	var node := selected_node()
	if node.is_empty() or not bool(node["available"]):
		return
	if state == null:
		return
	Audio.play_sfx(27)
	state.current_level = Vector2i(int(node["level"]), int(node["yLevel"]))
	state_changed.emit()
	launch_requested.emit(state.current_level.x, state.current_level.y)


func _cancel() -> void:
	if shift_x != (state.current_level.x if state != null else shift_x):
		set_shift(state.current_level.x)
		_choose_default()
		return
	back_requested.emit()
