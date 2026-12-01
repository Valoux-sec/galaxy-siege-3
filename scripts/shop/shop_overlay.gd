class_name ShopOverlay
extends Control
## Boutique fidèle aux transactions de ShopItem.as : les modules proposés sont
## exactement ceux de UNLOCKEDMODULES, le prix est celui du catalogue et les
## cristaux sont débités à l'achat. Les modules premium nécessitent un achat
## intégré à l'application ; sans IAP ils restent visibles et non achetables.

signal state_changed
signal back_requested

const CLOSE_RECT := Rect2(738, 423, 62, 52)
const CARD_SIZE := Vector2(70, 66)
const ORIGIN := Vector2(292, 58)
const COLUMN_STEP := 88.0
const ROW_STEP := 76.0
const COLUMNS := 4

var state: ShipState = null
var catalog: ModuleCatalog = null
var items: Array = []
var selected_index := -1
var mouse_position := Vector2.ZERO
var status := ""
var status_error := false
var _status_timer := 0.0
var _touch_active := false
var _hover_key := ""
var _success_index := -1
var _success_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	set_process(true)
	queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	catalog = value.catalog if value != null else ModuleCatalog.new()
	_refresh()
	queue_redraw()


func _refresh() -> void:
	items.clear()
	if state == null:
		return
	var pairs: Array = state.unlocked_modules.duplicate(true)
	pairs.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) == int(b[0]):
			return int(a[1]) < int(b[1])
		return int(a[0]) < int(b[0]))
	var groups := {"WEAPONS": [], "SERVICES": [], "PREMIUM": []}
	for pair in pairs:
		if typeof(pair) != TYPE_ARRAY or pair.size() < 2:
			continue
		var type_id := int(pair[0])
		var level := int(pair[1])
		var data := catalog.stats_for(type_id, level)
		if data.is_empty():
			continue
		var premium := ProgressRules.is_premium_type(type_id)
		var group := "PREMIUM" if premium else ("WEAPONS" if type_id in [10, 15, 30, 35, 36, 50] else "SERVICES")
		var type_data := catalog.get_type(type_id)
		var short_name := DataStore.get_text(str(type_data.get("nameKey", "")), "default")
		if short_name.is_empty():
			short_name = str(type_data.get("nameKey", str(type_id)))
		groups[group].append({
			"type": type_id,
			"level": level,
			"premium": premium,
			"price": int(data.get("price", 0)),
			"name": ProgressRules.module_name(type_id, level),
			"shortName": short_name,
			"group": group,
		})
	var row := 0
	for group in ["WEAPONS", "SERVICES", "PREMIUM"]:
		var entries: Array = groups[group]
		if entries.is_empty():
			continue
		var start_row := row
		for index in range(entries.size()):
			var item: Dictionary = entries[index]
			item["row"] = row + index / COLUMNS
			item["column"] = index % COLUMNS
			item["groupRow"] = start_row
			items.append(item)
		row += int(ceil(float(entries.size()) / COLUMNS))


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			status = ""
		queue_redraw()
	if _success_timer > 0.0:
		_success_timer = maxf(0.0, _success_timer - delta)
		queue_redraw()


func _draw() -> void:
	_draw_header()
	var current_group := ""
	for index in range(items.size()):
		var item: Dictionary = items[index]
		var group := str(item["group"])
		if group != current_group:
			current_group = group
			_draw_group_label(group, int(item["groupRow"]))
		_draw_item(item, index)
	_draw_description()
	if _status_timer > 0.0 and not status.is_empty():
		var color := Color(1.0, 0.45, 0.38, 0.95) if status_error else Color(0.48, 1.0, 0.66, 0.95)
		draw_string(HangarAssets.font(), Vector2(312, 382), status,
			HORIZONTAL_ALIGNMENT_LEFT, 420, 11, color)
	if CLOSE_RECT.has_point(mouse_position):
		draw_rect(CLOSE_RECT, Color(1, 1, 1, 0.08), true)


func _draw_header() -> void:
	var font := HangarAssets.font()
	var icon := HangarAssets.texture(131, 0)
	if icon != null:
		var size := icon.get_size()
		draw_set_transform(Vector2(710, 21), 0.0, Vector2(0.8, 0.8))
		draw_texture_rect(icon, Rect2(-size / 2.0, size), false, Color(1, 1, 1, 0.9))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(font, Vector2(740, 26), str(state.crystals if state != null else 0),
		HORIZONTAL_ALIGNMENT_CENTER, 64, 13, Color(1.0, 0.9, 0.62, 0.95))
	draw_string(font, Vector2(300, 36), "MODULES",
		HORIZONTAL_ALIGNMENT_LEFT, 240, 18, Color(0.82, 0.9, 1.0, 0.95))


func _draw_group_label(group: String, row: int) -> void:
	var position := Vector2(226, ORIGIN.y + row * ROW_STEP + 30)
	draw_string(HangarAssets.font(), position, group,
		HORIZONTAL_ALIGNMENT_LEFT, 60, 9, Color(0.62, 0.85, 0.88, 0.85))


func _item_rect(index: int) -> Rect2:
	if index < 0 or index >= items.size():
		return Rect2()
	var item: Dictionary = items[index]
	return Rect2(ORIGIN + Vector2(
		float(item["column"]) * COLUMN_STEP,
		float(item["row"]) * ROW_STEP), CARD_SIZE)


func _draw_item(item: Dictionary, index: int) -> void:
	var rect := _item_rect(index)
	var hovered := rect.has_point(mouse_position)
	var selected := index == selected_index
	if index == _success_index and _success_timer > 0.0:
		draw_rect(rect.grow(3.0), Color(0.45, 1.0, 0.7, _success_timer * 0.6), true)
	var background := Color(0.07, 0.12, 0.18, 0.88)
	if selected:
		background = Color(0.12, 0.24, 0.25, 0.94)
	elif hovered:
		background = Color(0.1, 0.17, 0.23, 0.94)
	draw_rect(rect, background, true)
	draw_rect(rect, Color(0.32, 0.8, 0.72, 0.7 if selected else 0.3), false, 1.0)
	var type_id := int(item["type"])
	var level := int(item["level"])
	var module := catalog.make_module(type_id, level, "store")
	if module != null:
		for value in HangarAssets.module_layers(module):
			var layer: Dictionary = value
			var texture: Texture2D = layer.get("texture", null)
			if texture == null:
				continue
			var size := texture.get_size()
			draw_set_transform(rect.get_center() + Vector2(0, -12),
				float(layer.get("rotation", 0.0)),
				Vector2(0.62, 0.62) * (layer.get("scale", Vector2.ONE) as Vector2))
			draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
				Color(1, 1, 1, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_string(HangarAssets.font(), rect.position + Vector2(2, 53),
		str(item["shortName"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4, 7,
		Color(0.82, 0.92, 1.0, 0.9))
	draw_string(HangarAssets.font(), rect.position + Vector2(3, 10),
		"L%d" % int(item["level"]), HORIZONTAL_ALIGNMENT_LEFT, 20, 8,
		Color(0.62, 0.86, 0.78, 0.9))
	var price_text := "$" if bool(item["premium"]) else str(item["price"])
	draw_string(HangarAssets.font(), rect.position + Vector2(2, 64),
		price_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4, 9,
		Color(1.0, 0.85, 0.55, 0.95))


func _draw_description() -> void:
	if selected_index < 0 or selected_index >= items.size():
		draw_string(HangarAssets.font(), Vector2(196, 408),
			"Sélectionnez un module", HORIZONTAL_ALIGNMENT_LEFT, 300, 10,
			Color(0.55, 0.7, 0.8, 0.8))
		return
	var item: Dictionary = items[selected_index]
	var title := str(item["name"])
	draw_string(HangarAssets.font(), Vector2(196, 407), title,
		HORIZONTAL_ALIGNMENT_LEFT, 210, 11, Color(0.9, 0.82, 1.0, 0.96))
	var price := "$" if bool(item["premium"]) else "%d cristaux" % int(item["price"])
	draw_string(HangarAssets.font(), Vector2(196, 425), price,
		HORIZONTAL_ALIGNMENT_LEFT, 210, 10, Color(1.0, 0.86, 0.6, 0.9))
	var hint := "Achat intégré indisponible" if bool(item["premium"]) \
		else "Cliquer pour acheter"
	draw_string(HangarAssets.font(), Vector2(196, 443), hint,
		HORIZONTAL_ALIGNMENT_LEFT, 210, 9, Color(0.6, 0.76, 0.84, 0.85))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		mouse_position = (event as InputEventMouseMotion).position
		_update_hover(mouse_position)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		if _touch_active:
			return
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			mouse_position = mouse.position
			if CLOSE_RECT.has_point(mouse.position):
				Audio.play_sfx(2)
				back_requested.emit()
			else:
				_click_item(mouse.position)
			queue_redraw()
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			mouse_position = touch.position
			if CLOSE_RECT.has_point(touch.position):
				Audio.play_sfx(2)
				back_requested.emit()
			else:
				_click_item(touch.position)
			queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		var drag := event as InputEventScreenDrag
		mouse_position = drag.position
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			Audio.play_sfx(2)
			back_requested.emit()
			accept_event()


func _update_hover(position: Vector2) -> void:
	var key := "close" if CLOSE_RECT.has_point(position) else ""
	if key.is_empty():
		for index in range(items.size()):
			if _item_rect(index).has_point(position):
				key = "item:%d" % index
				break
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _click_item(position: Vector2) -> void:
	for index in range(items.size()):
		if not _item_rect(index).has_point(position):
			continue
		if selected_index != index:
			selected_index = index
			status = ""
			Audio.play_sfx(2)
			return
		var item: Dictionary = items[index]
		if bool(item["premium"]):
			status = "Achat premium indisponible sans IAP."
			status_error = true
			_status_timer = 3.0
			Audio.play_sfx(15)
			return
		var result := state.buy_module(int(item["type"]), int(item["level"]))
		if not bool(result.get("ok", false)):
			status = DataStore.get_text("NOCRYSTALS", "default") \
				if str(result.get("reason", "")) == "NOCRYSTALS" \
				else str(result.get("reason", "Achat impossible"))
			status_error = true
			Audio.play_sfx(15)
		else:
			status = "Module acheté : %s" % str(item["name"])
			status_error = false
			_success_index = index
			_success_timer = 0.6
			Audio.play_sfx(18)
			state_changed.emit()
		_status_timer = 3.0


func preview_click(position: Vector2) -> void:
	_click_item(position)
	_click_item(position)
