class_name ShopOverlay
extends Control
## Boutique fidèle aux transactions de ShopItem.as : les modules proposés sont
## exactement ceux de UNLOCKEDMODULES, le prix est celui du catalogue et les
## cristaux sont débités à l'achat. L'achat se fait en glissant la carte dans
## l'inventaire de gauche ; les modules premium nécessitent un achat intégré à
## l'application et restent visibles mais non achetables sans IAP.

signal state_changed
signal back_requested

const CLOSE_RECT := Rect2(738, 423, 62, 52)
const CARD_SIZE := Vector2(70, 66)
const ORIGIN := Vector2(292, 58)
const COLUMN_STEP := 88.0
const ROW_STEP := 76.0
const COLUMNS := 4
const VISIBLE_ROWS := 4
const PREVIOUS_RECT := Rect2(595, 362, 55, 25)
const NEXT_RECT := Rect2(658, 362, 55, 25)
## `defaultAcceptor` de la scène d'origine : le panneau de gauche, où sont
## rangés les modules achetés (rect source -96,-160,200,328 autour de 100,190).
## La cible couvre le panneau dessiné, titre compris.
const INVENTORY_RECT := Rect2(0, 18, 204, 340)
const INVENTORY_COLUMNS := 4
const INVENTORY_VISIBLE_ROWS := 6
const INVENTORY_CELL_STEP := 48.0
## Encart de revente, dans le bas du panneau d'inventaire. Il est distinct de
## l'achat : il est masqué pendant le glissement d'une carte de boutique, qui
## peut être déposée sur tout le panneau.
const SELL_RECT := Rect2(8, 316, 188, 34)
const INVENTORY_PREV_RECT := Rect2(166, 20, 16, 16)
const INVENTORY_NEXT_RECT := Rect2(184, 20, 16, 16)
const DRAG_THRESHOLD := 7.0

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
var _scroll_row := 0
var _row_count := 0
var drag_index := -1
var _drag_active := false
var _press_index := -1
var _press_position := Vector2.ZERO
var _inventory_press_id := ""
var _inventory_drag_id := ""
var _inventory_scroll_row := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(true)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_drag()


func set_state(value: ShipState) -> void:
	state = value
	catalog = value.catalog if value != null else ModuleCatalog.new()
	_scroll_row = 0
	_inventory_scroll_row = 0
	_cancel_drag()
	_refresh()
	_inventory_scroll_row = _inventory_max_scroll_row()
	queue_redraw()


func _refresh() -> void:
	items.clear()
	_row_count = 0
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
	_row_count = row
	_scroll_row = clampi(_scroll_row, 0, _max_scroll_row())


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
	_draw_inventory()
	var current_group := ""
	for index in range(items.size()):
		var item: Dictionary = items[index]
		if not _item_visible(item):
			continue
		var group := str(item["group"])
		if group != current_group:
			current_group = group
			_draw_group_label(group, maxi(int(item["groupRow"]), _scroll_row))
		_draw_item(item, index)
	_draw_drag_card()
	_draw_inventory_drag()
	_draw_scroll_controls()
	_draw_description()
	if _status_timer > 0.0 and not status.is_empty():
		var color := Color(1.0, 0.45, 0.38, 0.95) if status_error else Color(0.48, 1.0, 0.66, 0.95)
		draw_string(HangarAssets.font(), Vector2(292, 380), status,
			HORIZONTAL_ALIGNMENT_LEFT, 288, 10, color)
	if CLOSE_RECT.has_point(mouse_position):
		draw_rect(CLOSE_RECT, Color(1, 1, 1, 0.08), true)


func _draw_header() -> void:
	var font := HangarAssets.font()
	# Le fond du compteur de cristaux est déjà dessiné par la scène de base.
	draw_string(font, Vector2(735, 28), str(state.crystals if state != null else 0),
		HORIZONTAL_ALIGNMENT_RIGHT, 62, 13, Color(1.0, 0.9, 0.62, 0.95))
	draw_string(font, Vector2(300, 36), "MODULES",
		HORIZONTAL_ALIGNMENT_LEFT, 240, 18, Color(0.82, 0.9, 1.0, 0.95))


func _inventory_modules() -> Array:
	## Tout ce que le joueur possède, équipé ou au stock : c'est l'inventaire
	## visible à gauche. Les achats récents sont ajoutés au stock et arrivent
	## donc en fin de liste grâce à leur identifiant croissant.
	if state == null:
		return []
	var result: Array = []
	for value in state.modules.values():
		var module := value as ShipModule
		if module != null:
			result.append(module)
	result.sort_custom(func(a: ShipModule, b: ShipModule) -> bool:
		return int(str(a.id).trim_prefix("m")) < int(str(b.id).trim_prefix("m")))
	return result


func _inventory_visible_modules(modules: Array = []) -> Array:
	## Le panneau garde une grille de six rangées, mais l'inventaire peut
	## défiler : tous les modules possédés restent donc vendables.
	var store := modules if not modules.is_empty() else _inventory_modules()
	var max_slots := INVENTORY_COLUMNS * INVENTORY_VISIBLE_ROWS
	if store.size() <= max_slots:
		return store
	var start := mini(_inventory_scroll_row * INVENTORY_COLUMNS,
		store.size() - max_slots)
	return store.slice(start, start + max_slots)


func _inventory_max_scroll_row() -> int:
	var rows := int(ceil(float(_inventory_modules().size()) / INVENTORY_COLUMNS))
	return maxi(0, rows - INVENTORY_VISIBLE_ROWS)


func _scroll_inventory_by(rows: int) -> void:
	_inventory_scroll_row = clampi(_inventory_scroll_row + rows, 0,
		_inventory_max_scroll_row())
	queue_redraw()


func _inventory_slot_center(index: int) -> Vector2:
	var column := index % INVENTORY_COLUMNS
	var row := index / INVENTORY_COLUMNS
	return INVENTORY_RECT.position + Vector2(
		29.0 + column * INVENTORY_CELL_STEP,
		34.0 + row * INVENTORY_CELL_STEP)


func _draw_inventory() -> void:
	if state == null:
		return
	var font := HangarAssets.font()
	var store := _inventory_modules()
	var dragging := _drag_active and drag_index >= 0 and drag_index < items.size()
	var valid := dragging and _drop_is_valid(drag_index)
	var edge := Color(0.34, 0.95, 0.67, 0.85) if valid \
		else Color(1.0, 0.43, 0.36, 0.9)
	if dragging:
		draw_string(font, Vector2(12, 22), _drop_hint(drag_index),
			HORIZONTAL_ALIGNMENT_LEFT, 188, 9, edge)
	else:
		var page := ""
		var max_row := _inventory_max_scroll_row()
		if max_row > 0:
			page = "  %d/%d" % [_inventory_scroll_row + 1, max_row + 1]
		draw_string(font, Vector2(12, 22), "INVENTAIRE  %d%s" % [store.size(), page],
			HORIZONTAL_ALIGNMENT_LEFT, 188, 9, Color(0.64, 0.86, 0.82, 0.9))
	if dragging:
		var hovered := INVENTORY_RECT.has_point(mouse_position)
		var fill := Color(0.28, 0.9, 0.58, 0.13 if valid else 0.10)
		draw_rect(INVENTORY_RECT, fill, true)
		draw_rect(INVENTORY_RECT, edge, false, 2.0 if hovered else 1.0)
	var visible := _inventory_visible_modules(store)
	for index in range(visible.size()):
		var center := _inventory_slot_center(index)
		if dragging and INVENTORY_RECT.has_point(mouse_position):
			draw_rect(Rect2(center - Vector2(23, 23), Vector2(46, 46)),
				Color(0.32, 0.95, 0.6, 0.16), true)
		if visible[index].id == _inventory_drag_id:
			continue
		_draw_module_art(visible[index], center, 0.58)
	_draw_inventory_scroll()
	_draw_sell_box()


func _draw_inventory_scroll() -> void:
	if _inventory_max_scroll_row() == 0:
		return
	var font := HangarAssets.font()
	for value in [[INVENTORY_PREV_RECT, "^", _inventory_scroll_row > 0],
			[INVENTORY_NEXT_RECT, "v", _inventory_scroll_row < _inventory_max_scroll_row()]]:
		var rect: Rect2 = value[0]
		var enabled: bool = value[2]
		draw_rect(rect, Color(0.09, 0.16, 0.2, 0.9), true)
		draw_rect(rect, Color(0.32, 0.8, 0.72, 0.6 if enabled else 0.2), false, 1.0)
		draw_string(font, rect.position + Vector2(0, 12), str(value[1]),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9,
			Color(0.8, 0.95, 0.9, 0.95 if enabled else 0.3))


func _draw_sell_box() -> void:
	if _drag_active:
		## Pendant l'achat, tout le panneau est une cible de dépôt : l'encart de
		## revente ne doit pas suggérer qu'une carte de boutique s'y vend.
		return
	var font := HangarAssets.font()
	var active := not _inventory_drag_id.is_empty()
	var preview := _sell_preview(_inventory_drag_id) if active else {}
	var valid := bool(preview.get("ok", false))
	var hovered := SELL_RECT.has_point(mouse_position)
	var edge := Color(0.9, 0.65, 0.35, 0.55)
	var fill := Color(0.12, 0.16, 0.2, 0.78)
	var text := "VENDRE  ·  glissez un module ici"
	var text_color := Color(1.0, 0.88, 0.62, 0.95)
	if active:
		edge = Color(0.34, 0.95, 0.67, 0.9) if valid \
			else Color(1.0, 0.43, 0.36, 0.9)
		fill = Color(0.28, 0.9, 0.58, 0.13) if valid \
			else Color(1.0, 0.43, 0.36, 0.1)
		text = "Vendre +%d" % int(preview.get("refund", 0)) if valid \
			else str(preview.get("reason", "Revente impossible"))
		text_color = edge
	elif hovered:
		edge = Color(0.9, 0.65, 0.35, 0.9)
	draw_rect(SELL_RECT, fill, true)
	draw_rect(SELL_RECT, edge, false, 1.0)
	draw_string(font, SELL_RECT.position + Vector2(0, 22), text,
		HORIZONTAL_ALIGNMENT_CENTER, SELL_RECT.size.x, 9, text_color)


func _draw_inventory_drag() -> void:
	if _inventory_drag_id.is_empty() or state == null:
		return
	var module := state.get_module(_inventory_drag_id)
	if module == null:
		return
	_draw_module_art(module, mouse_position, 0.58, 0.92)


func _draw_module_art(module: ShipModule, center: Vector2, art_scale: float,
		alpha: float = 0.95) -> void:
	if module == null:
		return
	var layers: Array = []
	for value in HangarAssets.module_layers(module):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		var offset: Vector2 = layer.get("offset", Vector2.ZERO)
		var scale_value: Vector2 = layer.get("scale", Vector2.ONE)
		# La barre de vie du hangar n'est pas une partie de l'icône boutique.
		if offset == Vector2(-18, 0) and scale_value == Vector2(1, 1.5):
			continue
		layers.append(layer)
	HangarAssets.draw_layers(self, center, layers, art_scale, alpha)


func _draw_group_label(group: String, row: int) -> void:
	var position := Vector2(226, ORIGIN.y + (row - _scroll_row) * ROW_STEP + 30)
	draw_string(HangarAssets.font(), position, group,
		HORIZONTAL_ALIGNMENT_LEFT, 60, 9, Color(0.62, 0.85, 0.88, 0.85))


func _max_scroll_row() -> int:
	return maxi(0, _row_count - VISIBLE_ROWS)


func _item_visible(item: Dictionary) -> bool:
	var row := int(item["row"])
	return row >= _scroll_row and row < _scroll_row + VISIBLE_ROWS


func _scroll_by(rows: int) -> void:
	_scroll_row = clampi(_scroll_row + rows, 0, _max_scroll_row())
	queue_redraw()


func _draw_scroll_controls() -> void:
	if _max_scroll_row() == 0:
		return
	for control in [[PREVIOUS_RECT, "<", _scroll_row > 0],
			[NEXT_RECT, ">", _scroll_row < _max_scroll_row()]]:
		var rect: Rect2 = control[0]
		var enabled: bool = control[2]
		draw_rect(rect, Color(0.09, 0.16, 0.2, 0.92), true)
		draw_rect(rect, Color(0.32, 0.8, 0.72, 0.7 if enabled else 0.25), false)
		draw_string(HangarAssets.font(), rect.position + Vector2(0, 18), str(control[1]),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13,
			Color(0.8, 0.95, 0.9, 0.95 if enabled else 0.3))


func _item_rect(index: int) -> Rect2:
	if index < 0 or index >= items.size():
		return Rect2()
	var item: Dictionary = items[index]
	return Rect2(ORIGIN + Vector2(
		float(item["column"]) * COLUMN_STEP,
		(float(item["row"]) - _scroll_row) * ROW_STEP), CARD_SIZE)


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
	_draw_card_content(item, rect)


func _draw_card_content(item: Dictionary, rect: Rect2, alpha: float = 1.0) -> void:
	var type_id := int(item["type"])
	var level := int(item["level"])
	var module := catalog.make_module(type_id, level, "store")
	_draw_module_art(module, rect.get_center() + Vector2(0, -12), 0.48, alpha)
	draw_string(HangarAssets.font(), rect.position + Vector2(2, 53),
		str(item["shortName"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4, 7,
		Color(0.82, 0.92, 1.0, 0.9 * alpha))
	draw_string(HangarAssets.font(), rect.position + Vector2(3, 10),
		"L%d" % int(item["level"]), HORIZONTAL_ALIGNMENT_LEFT, 20, 8,
		Color(0.62, 0.86, 0.78, 0.9 * alpha))
	var price_text := "$" if bool(item["premium"]) else str(item["price"])
	draw_string(HangarAssets.font(), rect.position + Vector2(2, 64),
		price_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 4, 9,
		Color(1.0, 0.85, 0.55, 0.95 * alpha))


func _drop_is_valid(index: int) -> bool:
	if state == null or index < 0 or index >= items.size():
		return false
	var item: Dictionary = items[index]
	return not bool(item["premium"]) and state.crystals >= int(item["price"])


func _drop_hint(index: int) -> String:
	if index < 0 or index >= items.size():
		return "Inventaire"
	var item: Dictionary = items[index]
	if bool(item["premium"]):
		return "Premium indisponible"
	if state == null or state.crystals < int(item["price"]):
		return "Cristaux insuffisants"
	return "Déposer pour acheter"


func _sell_preview(module_id: String) -> Dictionary:
	if state == null or module_id.is_empty():
		return {"ok": false, "reason": ""}
	var module := state.get_module(module_id)
	if module == null:
		return {"ok": false, "reason": "Module introuvable"}
	if module.premium or ProgressRules.is_premium_type(module.type_id):
		return {"ok": false, "reason": "Premium non revendable"}
	if module.location == "ship":
		## Acceptor vérifie le vaisseau après retrait : une cabine, du carburant
		## et de la capacité doivent subsister.
		var totals := state.totals()
		if int(totals["cabins"]) - int(module.stat("control", 0)) <= 0 \
				or int(totals["fuel"]) - int(module.stat("fuel", 0)) <= 0 \
				or int(totals["capacity"]) - int(module.stat("capacity", 0)) <= 0:
			return {"ok": false, "reason": "Vaisseau invalide"}
	return {"ok": true, "refund": ProgressRules.sell_price(module.price)}


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var preview := _sell_preview(module_id)
	if not bool(preview.get("ok", false)):
		status = str(preview.get("reason", "Revente impossible"))
		status_error = true
		_status_timer = 3.0
		Audio.play_sfx(15)
		queue_redraw()
		return
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		status = "Vendu : +%d cristaux" % int(result.get("refund", 0))
		status_error = false
		_status_timer = 3.0
		Audio.play_sfx(18)
		_inventory_scroll_row = mini(_inventory_scroll_row, _inventory_max_scroll_row())
		state_changed.emit()
	else:
		status = str(result.get("reason", "Revente impossible"))
		status_error = true
		_status_timer = 3.0
		Audio.play_sfx(15)
	queue_redraw()


func _draw_drag_card() -> void:
	if not _drag_active or drag_index < 0 or drag_index >= items.size():
		return
	var item: Dictionary = items[drag_index]
	var rect := Rect2(mouse_position - CARD_SIZE / 2.0, CARD_SIZE)
	var edge := Color(0.34, 0.95, 0.67, 0.9) if _drop_is_valid(drag_index) \
		else Color(1.0, 0.43, 0.36, 0.9)
	draw_rect(rect, Color(0.07, 0.12, 0.18, 0.92), true)
	draw_rect(rect, edge, false, 2.0)
	_draw_card_content(item, rect, 0.92)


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
		else "Glissez vers l'inventaire à gauche"
	draw_string(HangarAssets.font(), Vector2(196, 443), hint,
		HORIZONTAL_ALIGNMENT_LEFT, 210, 9, Color(0.6, 0.76, 0.84, 0.85))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position, (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		accept_event()
	elif event is InputEventMouseButton:
		if _touch_active:
			return
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if INVENTORY_RECT.has_point(mouse.position):
				_scroll_inventory_by(-1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			else:
				_scroll_by(-1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			if mouse.pressed:
				_cancel_drag()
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
			_touch_active = false
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		var drag := event as InputEventScreenDrag
		_move_pointer(drag.position, true)
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			if _drag_active or _press_index >= 0:
				_cancel_drag()
			else:
				Audio.play_sfx(2)
				back_requested.emit()
			accept_event()


func _begin_press(position: Vector2) -> void:
	mouse_position = position
	_update_hover(position)
	_press_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	if CLOSE_RECT.has_point(position):
		Audio.play_sfx(2)
		back_requested.emit()
		queue_redraw()
		return
	if _max_scroll_row() > 0 and PREVIOUS_RECT.has_point(position):
		_scroll_by(-1)
		return
	if _max_scroll_row() > 0 and NEXT_RECT.has_point(position):
		_scroll_by(1)
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_PREV_RECT.has_point(position):
		_scroll_inventory_by(-1)
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_NEXT_RECT.has_point(position):
		_scroll_inventory_by(1)
		return
	var index := _item_at(position)
	_press_index = index
	_press_position = position
	if index >= 0 and index != selected_index:
		selected_index = index
		status = ""
		Audio.play_sfx(2)
		_hover_key = "item:%d" % index
	elif index < 0:
		var module := _inventory_module_at(position)
		if module != null:
			_inventory_press_id = module.id
			status = ""
			Audio.play_sfx(2)
	queue_redraw()


func _move_pointer(position: Vector2, pressed: bool) -> void:
	mouse_position = position
	if _drag_active:
		queue_redraw()
		return
	if not _inventory_drag_id.is_empty():
		queue_redraw()
		return
	if _press_index >= 0 and pressed \
			and position.distance_to(_press_position) >= DRAG_THRESHOLD:
		drag_index = _press_index
		_drag_active = true
		_hover_key = ""
		queue_redraw()
		return
	if not _inventory_press_id.is_empty() and pressed \
			and position.distance_to(_press_position) >= DRAG_THRESHOLD:
		_inventory_drag_id = _inventory_press_id
		_hover_key = ""
		queue_redraw()
		return
	if not pressed:
		_update_hover(position)
		queue_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	var dragged := drag_index
	var was_drag := _drag_active
	var inventory_dragged := _inventory_drag_id
	var dropped := was_drag and dragged >= 0 and INVENTORY_RECT.has_point(position)
	_drag_active = false
	drag_index = -1
	_press_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	if not inventory_dragged.is_empty():
		if SELL_RECT.has_point(position):
			_sell_module(inventory_dragged)
		else:
			status = "Déposez le module dans l'encart VENDRE."
			status_error = true
			_status_timer = 2.0
	elif dropped:
		_purchase_item(dragged)
	elif was_drag:
		status = "Déposez le module dans l'inventaire à gauche."
		status_error = true
		_status_timer = 2.0
	queue_redraw()


func _cancel_drag() -> void:
	drag_index = -1
	_drag_active = false
	_press_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	_touch_active = false
	queue_redraw()


func _inventory_module_at(position: Vector2) -> ShipModule:
	var visible := _inventory_visible_modules()
	for index in range(visible.size()):
		var center := _inventory_slot_center(index)
		if Rect2(center - Vector2(24, 24), Vector2(48, 48)).has_point(position):
			return visible[index] as ShipModule
	return null


func _item_at(position: Vector2) -> int:
	for index in range(items.size()):
		if _item_visible(items[index]) and _item_rect(index).has_point(position):
			return index
	return -1


func _update_hover(position: Vector2) -> void:
	var key := "close" if CLOSE_RECT.has_point(position) else ""
	if key.is_empty():
		for index in range(items.size()):
			if _item_visible(items[index]) and _item_rect(index).has_point(position):
				key = "item:%d" % index
				break
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _purchase_item(index: int) -> void:
	if state == null or index < 0 or index >= items.size():
		return
	selected_index = index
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
		_inventory_scroll_row = _inventory_max_scroll_row()
		state_changed.emit()
	_status_timer = 3.0
