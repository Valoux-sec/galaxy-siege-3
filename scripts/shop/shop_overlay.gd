class_name ShopOverlay
extends "res://scripts/shop/shop_overlay_core.gd"
## Entrées, focus et actions de la boutique (achat, vente, confirmation).
## L'état, la géométrie, les données et le dessin vivent dans `shop_overlay_core.gd`.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	CARD_SIZE = GEOMETRY.card_size()
	_build_layers()
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	if not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	set_process(true)
	_grab_initial_focus.call_deferred()
	queue_redraw()


func _grab_initial_focus() -> void:
	if is_inside_tree() and is_visible_in_tree():
		grab_focus()


func _on_language_changed() -> void:
	## Les noms de modules et les libellés changent : on reconstruit la liste
	## sans perdre la sélection ni le focus.
	_refresh()
	if selected_index >= items.size():
		selected_index = items.size() - 1
	if confirm_open():
		_refresh_confirm_texts()
	_redraw()


func _build_layers() -> void:
	_view = ShopLayer.new()
	_view.name = "ShopView"
	_view.clip_contents = true
	_view.painter = _paint_shop
	add_child(_view)
	_place_view()

	_drag_layer = ShopLayer.new()
	_drag_layer.name = "ShopDrag"
	_drag_layer.size = Vector2(App.STAGE_SIZE)
	_drag_layer.painter = _paint_overlay
	add_child(_drag_layer)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_hover_key = ""
		_cancel_drag()
	elif what == NOTIFICATION_FOCUS_EXIT:
		_focus_visible = false
		_stick_axes = Vector2.ZERO
		_stick_direction = Vector2i.ZERO
		_redraw()


func set_state(value: ShipState) -> void:
	state = value
	catalog = value.catalog if value != null else ModuleCatalog.new()
	_scroll_row = 0
	_inventory_scroll_row = 0
	_inventory_selected_id = ""
	_touch_scroll_pending = false
	_touch_scroll_active = false
	_touch_scroll_was_active = false
	_scroll_drag_active = false
	selected_index = -1
	_clear_confirm()
	_sell_fx_timer = 0.0
	_cancel_drag()
	_refresh()
	# Sélection initiale : le panneau de description annonce tout de suite le
	# premier module plutôt que de rester vide.
	selected_index = 0 if not items.is_empty() else -1
	_inventory_scroll_row = _inventory_max_scroll_row()
	_focus_key = "item:0" if not items.is_empty() else "close"
	_focus_visible = false
	_stick_axes = Vector2.ZERO
	_stick_direction = Vector2i.ZERO
	if is_inside_tree() and not has_focus() and is_visible_in_tree():
		_grab_initial_focus.call_deferred()
	_redraw()


func _process(delta: float) -> void:
	## Les couches ne se redessinent plus à chaque frame : seules les
	## animations en cours demandent un rafraîchissement.
	var animated := false
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			status = ""
		animated = true
	if _success_timer > 0.0:
		_success_timer = maxf(0.0, _success_timer - delta)
		animated = true
	if _inventory_flash_timer > 0.0:
		_inventory_flash_timer = maxf(0.0, _inventory_flash_timer - delta)
		animated = true
	if _sell_fx_timer > 0.0:
		_sell_fx_timer = maxf(0.0, _sell_fx_timer - delta)
		animated = true
	if animated:
		_redraw()


func _set_status(message: String, is_error: bool, duration: float = 3.0) -> void:
	status = message
	status_error = is_error
	_status_timer = duration
	_redraw()


func _scroll_to_track(y: float) -> void:
	var thumb := _scroll_thumb_rect()
	var travel := maxf(1.0, SCROLL_TRACK_RECT.size.y - thumb.size.y)
	var ratio := clampf((y - SCROLL_TRACK_RECT.position.y - thumb.size.y * 0.5)
		/ travel, 0.0, 1.0)
	_scroll_row = int(round(ratio * _max_scroll_row()))
	_redraw()


func _scrollbar_press(position: Vector2) -> bool:
	if _max_scroll_row() == 0 or not _scroll_track_hit_rect().has_point(position):
		return false
	_scroll_drag_active = true
	_scroll_to_track(position.y)
	return true


func _refresh_confirm_texts() -> void:
	## Reconstruit le texte du dialogue dans la langue courante.
	if _confirm_action == "buy" and _confirm_index >= 0 and _confirm_index < items.size():
		var item: Dictionary = items[_confirm_index]
		_confirm_title = _t("UI_SHOP_CONFIRM_BUY_TITLE")
		_confirm_text = _t("UI_SHOP_CONFIRM_BUY_TEXT") % [
			"%s %s" % [str(item.get("shortName", "")),
				_t("UI_SHOP_LEVEL_SHORT") % int(item.get("level", 1))],
			int(item.get("price", 0))]
	elif _confirm_action == "sell":
		var module := _module_of_id(_confirm_module_id)
		var preview := _sell_preview(_confirm_module_id)
		if module == null or not bool(preview.get("ok", false)):
			_clear_confirm()
			return
		var module_title := DataStore.get_text(module.name_key, "default")
		if module_title.is_empty():
			module_title = module.name_key
		_confirm_title = _t("UI_SHOP_CONFIRM_SELL_TITLE")
		_confirm_text = _t("UI_SHOP_CONFIRM_SELL_TEXT") % [module_title,
			int(preview.get("refund", 0))]


func _open_confirm(action: String, index: int, module_id: String) -> void:
	_confirm_action = action
	_confirm_index = index
	_confirm_module_id = module_id
	_confirm_focus = "yes"
	_confirm_hover = ""
	_confirm_press = ""
	_refresh_confirm_texts()
	if _confirm_action.is_empty():
		return
	Audio.set_modal(true)
	_cancel_drag()
	Audio.play_sfx(2)
	_redraw()


func _exit_tree() -> void:
	if confirm_open():
		Audio.set_modal(false)


func _clear_confirm() -> void:
	if confirm_open():
		Audio.set_modal(false)
	_confirm_action = ""
	_confirm_index = -1
	_confirm_module_id = ""
	_confirm_title = ""
	_confirm_text = ""
	_confirm_hover = ""
	_confirm_press = ""


func _cancel_confirm() -> void:
	if not confirm_open():
		return
	_clear_confirm()
	_redraw()


func _confirm_move_focus() -> void:
	_confirm_focus = "no" if _confirm_focus == "yes" else "yes"
	## Le clavier ou la manette viennent de reprendre la main : l'anneau de
	## focus doit être visible même si le dialogue a été ouvert à la souris.
	_focus_visible = true
	Audio.play_sfx(3)
	_redraw()


func _confirm_activate(key: String) -> void:
	if key == "yes":
		_accept_confirm()
	else:
		_cancel_confirm()


func _accept_confirm() -> void:
	## Exécute l'action confirmée : l'achat ou la vente réels passent par les
	## mêmes règles que l'API (`_purchase_item` / `_sell_module`).
	var action := _confirm_action
	var index := _confirm_index
	var module_id := _confirm_module_id
	_clear_confirm()
	if action == "buy":
		_purchase_item(index)
	elif action == "sell":
		_sell_module(module_id)
	_redraw()


func _request_purchase(index: int) -> void:
	## Point d'entrée des boutons, dépôts et validation clavier : un achat
	## valide demande confirmation ; un refus (premium, cristaux) reste direct.
	if state == null or index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	if bool(item.get("premium", false)) or state.crystals < int(item.get("price", 0)):
		_purchase_item(index)
		return
	selected_index = index
	_inventory_selected_id = ""
	_open_confirm("buy", index, "")


func _request_sell(module_id: String) -> void:
	## La vente valide demande confirmation ; un refus reste montré direct.
	if state == null or module_id.is_empty():
		return
	var preview := _sell_preview(module_id)
	if not bool(preview.get("ok", false)):
		_sell_module(module_id)
		return
	_open_confirm("sell", -1, module_id)


func _scroll_inventory_by(rows: int) -> void:
	_inventory_scroll_row = clampi(_inventory_scroll_row + rows, 0,
		_inventory_max_scroll_row())
	_redraw()


func _scroll_by(rows: int) -> void:
	_scroll_row = clampi(_scroll_row + rows, 0, _max_scroll_row())
	_redraw()


func _purchase_item(index: int) -> void:
	if state == null or index < 0 or index >= items.size():
		return
	selected_index = index
	_inventory_selected_id = ""
	var item: Dictionary = items[index]
	if bool(item["premium"]):
		_set_status(_t("UI_SHOP_PREMIUM_NO_IAP"), true)
		Audio.play_sfx(15)
		return
	var result := state.buy_module(int(item["type"]), int(item["level"]))
	if not bool(result.get("ok", false)):
		if str(result.get("reason", "")) == "NOCRYSTALS":
			_set_status(_t("UI_SHOP_NOT_ENOUGH_CRYSTALS") % int(item["price"]), true)
		else:
			_set_status(_t("UI_SHOP_BUY_IMPOSSIBLE"), true)
		Audio.play_sfx(15)
		return
	_set_status(_t("UI_SHOP_BOUGHT") % str(item["shortName"]), false)
	_success_index = index
	_success_timer = 0.7
	Audio.play_sfx(18)
	_inventory_scroll_row = _inventory_max_scroll_row()
	_inventory_flash_id = str(result.get("moduleId", ""))
	_inventory_flash_timer = 1.0
	module_bought.emit(int(item["type"]), int(item["level"]))
	state_changed.emit()


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var preview := _sell_preview(module_id)
	if not bool(preview.get("ok", false)):
		_set_status(str(preview.get("reason", _t("UI_SHOP_SELL_IMPOSSIBLE"))), true)
		Audio.play_sfx(15)
		return
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		_set_status(_t("UI_SHOP_SOLD") % int(result.get("refund", 0)), false)
		Audio.play_sfx(18)
		_sell_fx_timer = SELL_FX_DURATION
		if _inventory_selected_id == module_id:
			_inventory_selected_id = ""
		_inventory_scroll_row = mini(_inventory_scroll_row, _inventory_max_scroll_row())
		state_changed.emit()
	else:
		_set_status(_t("UI_SHOP_SELL_IMPOSSIBLE"), true)
		Audio.play_sfx(15)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Un vrai mouvement souris reprend la main après un toucher : sans
		# cela, la souris resterait ignorée jusqu'au toucher suivant.
		_touch_active = false
		if _focus_visible:
			_focus_visible = false
			_redraw()
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position, (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
			if confirm_open():
				accept_event()
				return
			var step := -1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if INVENTORY_RECT.has_point(mouse.position):
				_scroll_inventory_by(step)
			elif SHOP_VIEW_RECT.has_point(mouse.position):
				_scroll_by(step)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			if mouse.pressed:
				if confirm_open():
					_cancel_confirm()
				else:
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
		if _focus_visible:
			_focus_visible = false
			_redraw()
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if SHOP_VIEW_RECT.has_point(touch.position):
				_touch_scroll_pending = true
				_touch_scroll_start = touch.position
				_touch_scroll_last = touch.position.y
				_touch_scroll_accum = 0.0
			_begin_press(touch.position)
		else:
			var scrolled := _touch_scroll_active or _touch_scroll_was_active
			_touch_scroll_pending = false
			_touch_scroll_active = false
			_touch_scroll_was_active = false
			if scrolled:
				## Le geste était un défilement : il ne sélectionne ni n'achète.
				_drag_active = false
				drag_index = -1
				_press_index = -1
				_press_buy_index = -1
				_redraw()
			else:
				_end_press(touch.position)
			_touch_active = false
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _scroll_drag_active:
			_touch_active = true
			_scroll_to_track(drag.position.y)
			accept_event()
			return
		_touch_scroll(drag.position)
		_touch_active = true
		_move_pointer(drag.position, true)
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and _handle_key(key):
			accept_event()
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and _handle_joypad_button(button.button_index):
			accept_event()
	elif event is InputEventJoypadMotion:
		if _handle_joypad_motion(event as InputEventJoypadMotion):
			accept_event()


func _handle_key(key: InputEventKey) -> bool:
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	if key.echo and key.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN,
			KEY_TAB, KEY_PAGEUP, KEY_PAGEDOWN]:
		return false
	if confirm_open():
		if key.echo:
			return false
		match key.keycode:
			KEY_ESCAPE:
				Audio.play_sfx(2)
				_cancel_confirm()
				return true
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB:
				_confirm_move_focus()
				return true
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm_activate(_confirm_focus)
				return true
		return false
	match key.keycode:
		KEY_ESCAPE:
			if _drag_active or _press_index >= 0 or not _inventory_drag_id.is_empty():
				_cancel_drag()
			else:
				Audio.play_sfx(2)
				back_requested.emit()
			return true
		KEY_TAB:
			_move_focus_tab(-1 if key.shift_pressed else 1)
			return true
		KEY_LEFT:
			_move_focus(Vector2.LEFT)
			return true
		KEY_RIGHT:
			_move_focus(Vector2.RIGHT)
			return true
		KEY_UP:
			_move_focus(Vector2.UP)
			return true
		KEY_DOWN:
			_move_focus(Vector2.DOWN)
			return true
		KEY_PAGEUP:
			_scroll_by(-1)
			_focus_after_page_scroll()
			return true
		KEY_PAGEDOWN:
			_scroll_by(1)
			_focus_after_page_scroll()
			return true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_activate_focus()
			return true
	return false


func _handle_joypad_button(button_index: int) -> bool:
	if confirm_open():
		match button_index:
			JOY_BUTTON_A:
				_confirm_activate(_confirm_focus)
			JOY_BUTTON_B:
				Audio.play_sfx(2)
				_cancel_confirm()
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
				_confirm_move_focus()
			_:
				return false
		return true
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
			_activate_focus()
		JOY_BUTTON_B:
			if _drag_active or _press_index >= 0 or not _inventory_drag_id.is_empty():
				_cancel_drag()
			else:
				Audio.play_sfx(2)
				back_requested.emit()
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
	if confirm_open():
		if direction != Vector2i.ZERO:
			_confirm_move_focus()
		return true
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
	var keys: Array = ["close"]
	if _max_scroll_row() > 0:
		keys.append("prev")
		keys.append("next")
	if _inventory_max_scroll_row() > 0:
		keys.append("inv_prev")
		keys.append("inv_next")
	for index in range(items.size()):
		keys.append("item:%d" % index)
	if state != null:
		var visible := _inventory_visible_modules()
		if visible.is_empty():
			keys.append("inventory")
		else:
			for value in visible:
				var module := value as ShipModule
				if module != null:
					keys.append("inv:" + module.id)
	keys.append("trash")
	return keys


func _default_focus_key() -> String:
	var keys := _focus_keys()
	if not _focus_key.is_empty() and keys.has(_focus_key):
		return _focus_key
	if selected_index >= 0 and selected_index < items.size():
		return "item:%d" % selected_index
	for key in keys:
		if str(key).begins_with("item:"):
			return str(key)
	return str(keys[0]) if not keys.is_empty() else ""


func _ensure_item_visible(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	var content_y := float(item.get("contentY", 0.0))
	var current := _scroll_offset()
	var target := current
	if content_y < current:
		target = content_y
	elif content_y + card_size.y > current + SHOP_VIEW_RECT.size.y:
		target = content_y + card_size.y - SHOP_VIEW_RECT.size.y
	else:
		return
	var best_row := clampi(_scroll_row, 0, _max_scroll_row())
	var best_distance := INF
	for row in range(_stops.size()):
		var distance := absf(float(_stops[row]) - target)
		if distance < best_distance:
			best_distance = distance
			best_row = row
	_scroll_row = clampi(best_row, 0, _max_scroll_row())


func _ensure_inventory_module_visible(module_id: String) -> void:
	var all := _inventory_modules()
	for index in range(all.size()):
		if (all[index] as ShipModule).id == module_id:
			var row := index / GEOMETRY.INVENTORY_COLUMNS
			var scroll := _inventory_scroll_row
			if row < scroll:
				scroll = row
			elif row >= scroll + GEOMETRY.INVENTORY_VISIBLE_ROWS:
				scroll = row - GEOMETRY.INVENTORY_VISIBLE_ROWS + 1
			_inventory_scroll_row = clampi(scroll, 0, _inventory_max_scroll_row())
			return


func _sync_focus_selection() -> void:
	if _focus_key.begins_with("item:"):
		var index := int(_focus_key.trim_prefix("item:"))
		if index < 0 or index >= items.size():
			return
		if selected_index != index or not _inventory_selected_id.is_empty():
			selected_index = index
			_inventory_selected_id = ""
			status = ""
		_ensure_item_visible(index)
	elif _focus_key.begins_with("inv:"):
		var module_id := _focus_key.trim_prefix("inv:")
		if state == null or state.get_module(module_id) == null:
			return
		if _inventory_selected_id != module_id or selected_index != -1:
			_inventory_selected_id = module_id
			selected_index = -1
			status = ""
		_ensure_inventory_module_visible(module_id)


func _set_focus(key: String) -> void:
	if key.is_empty():
		return
	if key == _focus_key:
		_sync_focus_selection()
		_redraw()
		return
	_focus_key = key
	_sync_focus_selection()
	Audio.play_sfx(3)
	_redraw()


func _move_focus_tab(step: int) -> void:
	_focus_visible = true
	var keys := _focus_keys()
	if keys.is_empty():
		return
	var index := keys.find(_focus_key)
	if index < 0:
		_set_focus(_default_focus_key())
		return
	index = (index + step + keys.size()) % keys.size()
	_set_focus(str(keys[index]))


func _move_inventory_focus(direction: Vector2) -> bool:
	## Déplacement en grille dans l'inventaire, avec défilement automatique
	## quand la rangée visée est hors de la fenêtre.
	var module_id := _focus_key.trim_prefix("inv:")
	var all := _inventory_modules()
	var index := -1
	for value in range(all.size()):
		if (all[value] as ShipModule).id == module_id:
			index = value
			break
	if index < 0:
		return false
	var columns := GEOMETRY.INVENTORY_COLUMNS
	var column := index % columns
	var row := index / columns
	var target := -1
	if direction == Vector2.LEFT and column > 0:
		target = index - 1
	elif direction == Vector2.RIGHT and column < columns - 1 and index + 1 < all.size():
		target = index + 1
	elif direction == Vector2.UP and row > 0:
		target = index - columns
	elif direction == Vector2.DOWN and index + columns < all.size():
		target = index + columns
	if target < 0:
		return false
	_set_focus("inv:" + (all[target] as ShipModule).id)
	return true


func _move_focus(direction: Vector2) -> void:
	_focus_visible = true
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if not keys.has(_focus_key):
		_set_focus(_default_focus_key())
		return
	if _focus_key.begins_with("inv:") and _move_inventory_focus(direction):
		return
	var current_rect := _focus_rect_for_key(_focus_key)
	if current_rect.size.x <= 0.0 or current_rect.size.y <= 0.0:
		_focus_key = _default_focus_key()
		current_rect = _focus_rect_for_key(_focus_key)
	if current_rect.size.x <= 0.0 or current_rect.size.y <= 0.0:
		return
	var origin := current_rect.get_center()
	var best_key := ""
	var best_score := INF
	for key in keys:
		var candidate := str(key)
		if candidate == _focus_key:
			continue
		var rect := _focus_rect_for_key(candidate)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var delta := rect.get_center() - origin
		var primary := delta.dot(direction)
		if primary <= 4.0:
			continue
		var secondary := absf(delta.x * direction.y - delta.y * direction.x)
		var score := primary + secondary * 1.8
		if score < best_score:
			best_score = score
			best_key = candidate
	if not best_key.is_empty():
		_set_focus(best_key)


func _focus_after_page_scroll() -> void:
	_focus_visible = true
	for index in range(items.size()):
		if _item_visible(items[index]):
			_set_focus("item:%d" % index)
			return
	_normalize_focus_after_scroll()


func _normalize_focus_after_scroll() -> void:
	var keys := _focus_keys()
	if keys.has(_focus_key):
		if _focus_key != "prev" and _focus_key != "next" 				and _focus_key != "inv_prev" and _focus_key != "inv_next":
			_sync_focus_selection()
		_redraw()
		return
	if _focus_key == "inv_prev" or _focus_key == "inv_next":
		var visible := _inventory_visible_modules()
		if not visible.is_empty():
			_set_focus("inv:" + (visible[0] as ShipModule).id)
			return
	_focus_key = _default_focus_key()
	_sync_focus_selection()
	_redraw()


func _activate_focus() -> void:
	_focus_visible = true
	var keys := _focus_keys()
	if not keys.has(_focus_key):
		_set_focus(_default_focus_key())
		return
	match _focus_key:
		"close":
			Audio.play_sfx(2)
			back_requested.emit()
		"prev":
			_scroll_by(-1)
			_normalize_focus_after_scroll()
		"next":
			_scroll_by(1)
			_normalize_focus_after_scroll()
		"inv_prev":
			_scroll_inventory_by(-1)
			_normalize_focus_after_scroll()
		"inv_next":
			_scroll_inventory_by(1)
			_normalize_focus_after_scroll()
		"trash":
			if _inventory_selected_id.is_empty():
				Audio.play_sfx(15)
			else:
				_request_sell(_inventory_selected_id)
			_redraw()
		"inventory":
			Audio.play_sfx(2)
		_:
			if _focus_key.begins_with("item:"):
				var index := int(_focus_key.trim_prefix("item:"))
				if index >= 0 and index < items.size():
					_request_purchase(index)
					_redraw()
			elif _focus_key.begins_with("inv:"):
				## Le module est déjà sélectionné par le focus ; on avance vers
				## VENDRE pour confirmer la revente sans glisser.
				_set_focus("trash")


func _touch_scroll(position: Vector2) -> void:
	## Sur la grille, un glissement vertical fait défiler la liste ; un
	## glissement plutôt horizontal continue de porter la carte (achat ou
	## dépôt), comme à la souris.
	if confirm_open():
		return
	if not _touch_scroll_pending or _max_scroll_row() == 0:
		return
	var dx := position.x - _touch_scroll_start.x
	var dy := position.y - _touch_scroll_start.y
	if not _touch_scroll_active:
		if absf(dy) < 14.0:
			return
		if absf(dy) <= absf(dx) * 1.25:
			_touch_scroll_pending = false
			return
		## Le doigt quitte le geste d'achat : on abandonne la carte sans
		## passer par `_cancel_drag()`, qui couperait aussi le défilement.
		_drag_active = false
		drag_index = -1
		_press_index = -1
		_press_buy_index = -1
		_hover_key = ""
		_touch_active = true
		_touch_scroll_active = true
		_touch_scroll_was_active = true
		_touch_scroll_accum = 0.0
		_touch_scroll_last = _touch_scroll_start.y
	_touch_scroll_accum += position.y - _touch_scroll_last
	_touch_scroll_last = position.y
	while absf(_touch_scroll_accum) >= GEOMETRY.TOUCH_SCROLL_STEP:
		if _touch_scroll_accum > 0.0:
			_scroll_by(-1)
			_touch_scroll_accum -= GEOMETRY.TOUCH_SCROLL_STEP
		else:
			_scroll_by(1)
			_touch_scroll_accum += GEOMETRY.TOUCH_SCROLL_STEP


func _begin_press(position: Vector2) -> void:
	if confirm_open():
		_confirm_press = _confirm_key_at(position)
		_confirm_hover = _confirm_press
		_redraw()
		return
	if is_inside_tree() and not has_focus() and is_visible_in_tree():
		grab_focus()
	_focus_visible = false
	mouse_position = position
	_update_hover(position)
	_press_index = -1
	_press_buy_index = -1
	_press_position = position
	_inventory_press_id = ""
	_inventory_drag_id = ""
	if CLOSE_RECT.has_point(position):
		Audio.play_sfx(2)
		back_requested.emit()
		return
	if _max_scroll_row() > 0 and PREVIOUS_RECT.has_point(position):
		_focus_key = "prev"
		_scroll_by(-1)
		return
	if _max_scroll_row() > 0 and NEXT_RECT.has_point(position):
		_focus_key = "next"
		_scroll_by(1)
		return
	if _scrollbar_press(position):
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_PREV_RECT.has_point(position):
		_focus_key = "inv_prev"
		_scroll_inventory_by(-1)
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_NEXT_RECT.has_point(position):
		_focus_key = "inv_next"
		_scroll_inventory_by(1)
		return
	var index := _item_at(position)
	if index >= 0:
		_press_index = index
		_press_buy_index = index if _buy_rect(index).has_point(position) else -1
		selected_index = index
		_focus_key = "item:%d" % index
		_inventory_selected_id = ""
		status = ""
		Audio.play_sfx(2)
		_redraw()
		return
	var module := _inventory_module_at(position)
	if module != null:
		_inventory_press_id = module.id
		_inventory_selected_id = module.id
		_focus_key = "inv:" + module.id
		selected_index = -1
		status = ""
		Audio.play_sfx(2)
	_redraw()


func _move_pointer(position: Vector2, pressed: bool) -> void:
	mouse_position = position
	if confirm_open():
		var hover := _confirm_key_at(position)
		if hover != _confirm_hover:
			_confirm_hover = hover
			if not hover.is_empty():
				Audio.play_sfx(3)
			_redraw()
		return
	if _scroll_drag_active and pressed:
		_scroll_to_track(position.y)
		return
	if _drag_active or not _inventory_drag_id.is_empty():
		_redraw()
		return
	if _press_index >= 0 and pressed \
			and position.distance_to(_press_position) >= GEOMETRY.DRAG_THRESHOLD:
		drag_index = _press_index
		_drag_active = true
		_press_buy_index = -1
		_hover_key = ""
		_redraw()
		return
	if not _inventory_press_id.is_empty() and pressed \
			and position.distance_to(_press_position) >= GEOMETRY.DRAG_THRESHOLD:
		_inventory_drag_id = _inventory_press_id
		_hover_key = ""
		_redraw()
		return
	if not pressed:
		_update_hover(position)
		_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	if confirm_open():
		var key := _confirm_key_at(position)
		var pressed_key := _confirm_press
		_confirm_press = ""
		if not key.is_empty() and key == pressed_key:
			_confirm_activate(key)
		else:
			_redraw()
		return
	_scroll_drag_active = false
	var dragged := drag_index
	var was_drag := _drag_active
	var inventory_dragged := _inventory_drag_id
	var press_index := _press_index
	var press_buy := _press_buy_index
	var dropped := was_drag and dragged >= 0 and INVENTORY_RECT.has_point(position)
	_drag_active = false
	drag_index = -1
	_press_index = -1
	_press_buy_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	if not inventory_dragged.is_empty():
		if TRASH_RECT.has_point(position):
			_request_sell(inventory_dragged)
		else:
			_set_status(_t("UI_SHOP_DROP_IN_SELL"), true, 2.0)
	elif dropped:
		_request_purchase(dragged)
	elif was_drag:
		_set_status(_t("UI_SHOP_DROP_IN_INVENTORY"), true, 2.0)
	elif press_buy >= 0 and press_buy == press_index \
			and _buy_rect(press_buy).has_point(position):
		_request_purchase(press_buy)
	_redraw()


func _cancel_drag() -> void:
	drag_index = -1
	_drag_active = false
	_press_index = -1
	_press_buy_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	_scroll_drag_active = false
	_touch_active = false
	_touch_scroll_pending = false
	_touch_scroll_active = false
	_touch_scroll_was_active = false
	_redraw()


func _update_hover(position: Vector2) -> void:
	var key := "close" if CLOSE_RECT.has_point(position) else ""
	if key.is_empty() and SHOP_VIEW_RECT.has_point(position):
		var index := _item_at(position)
		if index >= 0:
			key = "item:%d" % index
	if key.is_empty() and INVENTORY_RECT.has_point(position):
		var module := _inventory_module_at(position)
		if module != null:
			key = "inv:" + module.id
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)
