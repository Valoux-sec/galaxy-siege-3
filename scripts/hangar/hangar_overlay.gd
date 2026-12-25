@tool
class_name HangarOverlay
extends "res://scripts/hangar/hangar_overlay_paint.gd"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_mouse_entered)
	mouse_exited.connect(_mouse_exited)
	_build_store_layer()
	if not Engine.is_editor_hint():
		focus_entered.connect(_on_focus_entered)
		if not Localizer.language_changed.is_connected(_on_language_changed):
			Localizer.language_changed.connect(_on_language_changed)
	set_process(true)
	queue_redraw()


func _build_store_layer() -> void:
	## Le stock est dessiné sous l'overlay, dans un contrôle qui coupe ses
	## débordements au panneau : même un canon décalé ne peut pas sortir de
	## l'inventaire. `show_behind_parent` laisse le fantôme de glisser au-dessus.
	_store_clip = Control.new()
	_store_clip.name = "StoreClip"
	_store_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_store_clip.clip_contents = true
	_store_clip.show_behind_parent = true
	_store_clip.position = _responsive.current.store_hud_rect.position
	_store_clip.size = _responsive.current.store_hud_rect.size
	add_child(_store_clip)
	_store_layer = StoreLayer.new()
	_store_layer.name = "StoreLayer"
	_store_layer.painter = _draw_store_layer
	# Le peintre utilise les coordonnées absolues du hangar ; le clip, lui,
	# commence sous le bord supérieur du panneau.
	_store_layer.position = -_responsive.current.store_hud_rect.position
	_store_layer.size = _responsive.current.store_hud_rect.size
	_store_clip.add_child(_store_layer)


func _draw() -> void:
	# Le HUD est dessiné après le vaisseau : la fiche et les commandes restent
	# lisibles même quand une flamme de réacteur descend sous la grille.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_cells()
	_draw_links()
	_draw_ship_modules()
	_draw_drag()
	_draw_range_circle()
	_draw_highlights()
	_draw_top_bar()
	_draw_controls()
	_draw_description()
	_draw_containers()
	_draw_lab_flash()
	_draw_action_fx()
	_draw_upgrade_fx()
	_draw_flash()
	_draw_focus_ring()
	if not time_frozen:
		_draw_ux_overlays()
	if _configs_open:
		_draw_configs_panel()


func _tutorial_select_module() -> void:
	## Clic sur la cible du tutoriel : sélectionne réellement un module du stock
	## (ou du vaisseau à défaut), comme un clic du joueur, pour montrer les
	## cases de placement disponibles.
	if state == null:
		return
	var store := _visible_store_modules()
	if not store.is_empty():
		var position := _store_position(0, store.size())
		_begin_press(position)
		_end_press(position)
		return
	var modules := state.get_ship_modules()
	if modules.is_empty():
		return
	var center := cell_center(modules[0].cell)
	_begin_press(center)
	_end_press(center)


func _draw_store_layer(canvas: CanvasItem) -> void:
	## Le panneau est peint dans la même couche découpée que le stock : il ne
	## peut pas déborder sur la grille, et les modules restent au-dessus de lui.
	_draw_stock_panel(canvas)
	_draw_store_modules(canvas)
	_draw_store_highlights(canvas)
	_draw_store_levels(canvas)


func _draw_store_levels(canvas: CanvasItem) -> void:
	## Pastille de niveau sur chaque module du stock : le joueur lit le niveau
	## sans sélectionner le module. Peinte au-dessus du cadre de sélection pour
	## que le numéro reste lisible sur le module choisi.
	if state == null:
		return
	var store := _visible_store_modules()
	var count := store.size()
	if count == 0:
		return
	var font_size := store_level_badge_font_size(count)
	for index in range(count):
		var module: ShipModule = store[index]
		var center := _store_position(index, count)
		var text := str(module.level)
		var rect := store_level_badge_rect(center, count, text)
		_paint_store_level_badge(canvas, rect, text, font_size)


func _draw_description() -> void:
	## Fiche HD sans portrait : titre, niveau, statistiques sur deux rangées et
	## rappel de revente. Le DescriptionFrame du SWF (et sa photo de pilote) est
	## masqué par HangarScreen.
	_draw_panel(_responsive.current.description_rect, HUD_FILL, HUD_BORDER)
	var canvas = _paint_canvas()
	canvas.draw_line(Vector2(_responsive.current.description_rect.position.x + 10, _responsive.current.description_rect.position.y + 2),
		Vector2(_responsive.current.description_rect.end.x - 10, _responsive.current.description_rect.position.y + 2),
		_hud_tint(HUD_ACCENT, 0.35), 1.0, true)
	var module := selected_module()
	var quote := state.sell_preview(module.id) \
		if state != null and module != null else {}
	if module == null:
		_hud_text(Vector2(20, 406), _t("UI_HANGAR_NO_SELECTION"), 12,
			Color(0.72, 0.83, 0.88, 0.9), 360.0)
		_draw_ship_summary(canvas)
	else:
		var title := DataStore.get_text(module.name_key, "default")
		if title.is_empty():
			title = module.name_key
		var title_x := 20.0
		if module.premium:
			_draw_hud_icon("star", Vector2(26, 402), 6.0, HUD_GOLD)
			title_x = 38.0
		_hud_text(Vector2(title_x, 406), _fit_text(title, 338.0 - title_x, 12), 12,
			HUD_GOLD if module.premium else HUD_TEXT, 338.0 - title_x)
		var badge := Rect2(370, 390, 64, 16)
		var special := ShipState.SPECIAL_MODULE_TYPES.has(module.type_id)
		_draw_panel(badge, _hud_tint(HUD_GOLD, 0.1) if special else _hud_tint(HUD_ACCENT, 0.1),
			_hud_tint(HUD_GOLD, 0.4) if special else _hud_tint(HUD_ACCENT, 0.35))
		_hud_text(Vector2(badge.position.x, badge.position.y + 12),
			module_badge_text(module), 8, HUD_GOLD if special else HUD_ACCENT, badge.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)
		canvas.draw_line(Vector2(20, 416), Vector2(434, 416),
			_hud_tint(HUD_BORDER, 0.22), 1.0, true)
		var values: Array = []
		values.append([_t("UI_HANGAR_STAT_PRICE"), str(module.price)])
		values.append([_t("UI_HANGAR_STAT_HP"), module_hp_text(module)])
		if int(module.stat("damage", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_DAMAGE"), str(int(module.stat("damage", 0)))])
		if int(module.stat("range", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_RANGE"), str(int(module.stat("range", 0))), true])
		if int(module.stat("capacity", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_CAPACITY"), str(int(module.stat("capacity", 0)))])
		if int(module.stat("fuel", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_FUEL"), str(int(module.stat("fuel", 0)))])
		if float(module.stat("delay", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_RELOAD"), "%.2f s" % (float(module.stat("delay")) / 60.0)])
		var font_asset := HangarAssets.font()
		for index in range(values.size()):
			var column := index % 4
			var row := index / 4
			var x := 20.0 + column * 106.0
			var baseline := 434.0 + row * 16.0
			var label_text := str(values[index][0])
			var column_right := x + 106.0
			if column == 3:
				column_right = _responsive.current.description_rect.end.x - 12.0
			_hud_text(Vector2(x, baseline), label_text, 8,
				_hud_tint(HUD_MUTED, 0.95), 96.0)
			var label_width := font_asset.get_string_size(label_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var value_color := HUD_ACCENT if values[index].size() > 2 else HUD_TEXT
			_hud_text(Vector2(x + label_width + 5.0, baseline), str(values[index][1]),
				11, value_color, maxf(20.0, column_right - (x + label_width + 5.0)))
	_draw_description_hint(module)
	_draw_sell_target(module, quote)


func _draw_description_hint(module: ShipModule) -> void:
	var hint := _drag_preview_hint()
	if str(hint.get("text", "")).is_empty():
		var base := status_hint(module)
		hint = base
		if module != null and module.location == "store" \
				and _status_message.is_empty() and _hover_key != "ship_upgrade" \
				and _hover_key != "ship_level":
			var delta := install_preview_delta(module)
			if not delta.is_empty():
				hint = {"text": delta, "error": false, "status": true}
	var color := HUD_DANGER if bool(hint.get("error", false)) \
		else HUD_ACCENT if bool(hint.get("status", false)) \
		else _hud_tint(HUD_MUTED, 0.9)
	_hud_text(Vector2(20, 464), _fit_text(str(hint.get("text", "")), DESCRIPTION_HINT_WIDTH,
		DESCRIPTION_HINT_SIZE), DESCRIPTION_HINT_SIZE, color, DESCRIPTION_HINT_WIDTH)


# --- Entrée et mutations ---------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if _touch_active:
			_touch_active = false
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
				_cancel_drag()
			return
		if mouse_event.pressed:
			_begin_press(mouse_event.position)
		else:
			_end_press(mouse_event.position)
		accept_event()
	elif event is InputEventMouseMotion:
		_touch_active = false
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position)
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_touch_active = true
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		var touch_drag := event as InputEventScreenDrag
		_touch_active = true
		_move_pointer(touch_drag.position)
		accept_event()
	elif event is InputEventKey:
		if _handle_key(event as InputEventKey):
			accept_event()
	elif event is InputEventJoypadButton:
		if _handle_joy_button(event as InputEventJoypadButton):
			accept_event()
	elif event is InputEventJoypadMotion:
		if _handle_joy_motion(event as InputEventJoypadMotion):
			accept_event()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	if _configs_open:
		var config_press := _configs_press
		_configs_press = ""
		if not config_press.is_empty() and _config_key_at(position) == config_press:
			_config_action(config_press)
		queue_redraw()
		return
	if _configs_down:
		var toggle_configs := CONFIG_BUTTON_RECT.has_point(position)
		_configs_down = false
		if toggle_configs:
			_toggle_configs()
		queue_redraw()
		return
	if _launch_down:
		var launch := _responsive.current.launch_rect.has_point(position)
		_launch_down = false
		if launch:
			Audio.play_sfx(42)
			launch_requested.emit()
		queue_redraw()
		return
	if not _chip_down.is_empty():
		var chip := _chip_down
		_chip_down = ""
		if chip == _chip_at(position):
			_pinned_tip_key = "" if _pinned_tip_key == chip else chip
			Audio.play_sfx(2)
		queue_redraw()
		return
	if _ship_upgrade_down:
		var upgrade := _responsive.current.ship_upgrade_rect.has_point(position)
		_ship_upgrade_down = false
		if upgrade:
			_upgrade_ship()
		queue_redraw()
		return
	if _map_down:
		var open_map := _responsive.current.map_rect.has_point(position)
		_map_down = false
		if open_map:
			Audio.play_sfx(2)
			map_requested.emit()
		queue_redraw()
		return
	if _shop_down:
		var open_shop := _responsive.current.shop_rect.has_point(position)
		_shop_down = false
		if open_shop:
			Audio.play_sfx(2)
			shop_requested.emit()
		queue_redraw()
		return
	if _settings_down:
		var open_settings := _responsive.current.settings_rect.has_point(position)
		_settings_down = false
		if open_settings:
			Audio.play_sfx(2)
			settings_requested.emit()
		queue_redraw()
		return
	if _lab_down:
		var open_craft := _responsive.current.lab_rect.has_point(position) and lab_visible()
		_lab_down = false
		if open_craft:
			Audio.play_sfx(2)
			craft_requested.emit()
		queue_redraw()
		return
	if _farm_down:
		var open_farm := _responsive.current.farm_rect.has_point(position)
		_farm_down = false
		if open_farm:
			Audio.play_sfx(2)
			farm_requested.emit()
		queue_redraw()
		return
	if _container_down:
		var open := _responsive.current.container_rect.has_point(position)
		_container_down = false
		if open:
			_request_container_open()
		queue_redraw()
		return
	if _sell_down:
		var sell := _responsive.current.sell_rect.has_point(position)
		_sell_down = false
		if sell:
			_sell_selected()
		queue_redraw()
		return
	if not drag_id.is_empty() and _responsive.current.sell_rect.has_point(position):
		## Revente par glisser vers le panneau VENDRE, comme le cadre `trash`
		## de l'original. La description et le montant sont visibles pendant
		## tout le geste ; un module vital ou premium est refusé ici aussi.
		var quote := state.sell_preview(drag_id) if state != null else {}
		if bool(quote.get("ok", false)):
			var sell_id := drag_id
			drag_id = ""
			press_id = ""
			_sell_module(sell_id)
		else:
			selected_id = drag_id
			drag_id = ""
			press_id = ""
			_sell_down = false
			_status_message = _localized_reason(quote, "UI_HANGAR_SELL_IMPOSSIBLE")
			_status_error = true
			_status_timer = 2.5
			Audio.play_sfx(15)
			queue_redraw()
		return
	if drag_id.is_empty():
		press_id = ""
		queue_redraw()
		return
	var module := state.get_module(drag_id) if state != null else null
	if module == null:
		_cancel_drag()
		return
	var result: Dictionary
	var target := Vector2i(-1, -1)
	var from_location := module.location
	var from_cell := module.cell
	if point_in_grid(position):
		target = cell_at(position)
		var occupant := state.find_ship_module_at(target)
		if occupant != null and occupant.id != module.id:
			result = state.swap_modules(module.id, occupant.id)
		elif module.location == "store":
			result = state.place_from_store(module.id, target, module.rotation)
		else:
			result = state.move_module(module.id, target, module.rotation)
	else:
		if module.location == "ship":
			result = state.remove_to_store(module.id)
		else:
			result = {"ok": true, "ignored": true}
	if bool(result.get("ok", false)):
		if not bool(result.get("ignored", false)):
			_status_message = _localized_message(str(result.get("message", "")))
			_status_error = false
			_status_timer = 2.5
			Audio.play_sfx(19)
			if from_location == "store":
				_start_action_fx("install", target)
				HAPTICS.pulse(state.touch_haptics_enabled, "light")
			elif not point_in_grid(position):
				_start_action_fx("remove", from_cell)
			else:
				_start_action_fx("move", target)
			state_changed.emit()
	else:
		Audio.play_sfx(20)
		_flash_result(module, _localized_reason(result, "UI_HANGAR_PLACEMENT_IMPOSSIBLE"), target)
	selected_id = module.id
	drag_id = ""
	press_id = ""
	queue_redraw()


func store_level_badge_rect(center: Vector2, count: int, text: String) -> Rect2:
	## Coin bas droit de l'art réduit (`center + demi-taille`) : la pastille
	## reste dans la case du module. Le texte est mesuré pour élargir la
	## pastille vers la gauche quand deux chiffres ne tiennent pas (niveaux 10+).
	var half := STORE_ART_HALF * store_art_scale(count)
	var size := STORE_LEVEL_BADGE_SIZE * store_level_badge_scale(count)
	var text_width := HangarAssets.font().get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, store_level_badge_font_size(count)).x
	size.x = maxf(size.x, text_width + 5.0)
	var right := center + Vector2(half, half)
	return Rect2(right - size, size)


func _focus_rect(key: String) -> Rect2:
	if key.begins_with("module:"):
		return _focus_module_rect(key.substr(7))
	return _hover_rect(key)


func _focus_center(key: String) -> Vector2:
	var rect := _focus_rect(key)
	if rect.size.x > 0.0 and rect.size.y > 0.0:
		return rect.get_center()
	if state != null and key.begins_with("module:"):
		var module := state.get_module(key.substr(7))
		if module != null and module.location == "ship":
			return cell_center(module.cell)
	return Vector2.ZERO


func _move_focus(direction: Vector2, cycle_step: int = 0) -> void:
	if state == null or not _key_move_id.is_empty():
		return
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if cycle_step != 0:
		var index := keys.find(_focus_key)
		if index < 0:
			index = 0 if cycle_step > 0 else keys.size() - 1
		else:
			index = posmod(index + cycle_step, keys.size())
		_set_focus_key(str(keys[index]))
		return
	if not _focus_visible or not keys.has(_focus_key):
		_ensure_focus_visible()
		return
	var origin := _focus_center(_focus_key)
	var best_key := ""
	var best_score := INF
	for value in keys:
		var key := str(value)
		if key == _focus_key:
			continue
		var delta := _focus_center(key) - origin
		var primary := delta.x * direction.x + delta.y * direction.y
		if primary <= 4.0:
			continue
		var perpendicular := absf(delta.x * direction.y - delta.y * direction.x)
		var score := primary + perpendicular * 2.2
		if score < best_score:
			best_score = score
			best_key = key
	if not best_key.is_empty():
		_set_focus_key(best_key)


func _activate_focus() -> void:
	if state == null and not (_focus_key in ["map", "shop", "settings", "farm"]):
		return
	if _focus_key.begins_with("module:"):
		var module_id := _focus_key.substr(7)
		if state != null and state.get_module(module_id) != null:
			selected_id = module_id
			_start_key_move(module_id)
		return
	match _focus_key:
		"ship_upgrade":
			_upgrade_ship()
		"launch":
			Audio.play_sfx(42)
			launch_requested.emit()
		"map":
			Audio.play_sfx(2)
			map_requested.emit()
		"shop":
			Audio.play_sfx(2)
			shop_requested.emit()
		"settings":
			Audio.play_sfx(2)
			settings_requested.emit()
		"craft":
			if lab_visible():
				Audio.play_sfx(2)
				craft_requested.emit()
		"farm":
			Audio.play_sfx(2)
			farm_requested.emit()
		"containers":
			_request_container_open()
		"sell":
			if selected_module() != null:
				_sell_selected()
		"fuel", "capacity", "modules", "ship_level", "crystals":
			_pinned_tip_key = "" if _pinned_tip_key == _focus_key else _focus_key
			Audio.play_sfx(2)
	queue_redraw()


func _handle_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	if _configs_open:
		if not event.echo and event.keycode == KEY_ESCAPE:
			_close_configs()
		return true
	if event.echo:
		if _key_move_id.is_empty():
			return false
		var echo_step := _key_cell_step(event.keycode)
		if echo_step == Vector2i.ZERO:
			return false
		_move_key_cell(echo_step)
		return true
	if not _key_move_id.is_empty():
		var move_step := _key_cell_step(event.keycode)
		if move_step != Vector2i.ZERO:
			_move_key_cell(move_step)
			return true
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm_key_move()
			KEY_ESCAPE:
				_cancel_key_move()
			_:
				return false
		return true
	match event.keycode:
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
		KEY_TAB:
			_move_focus(Vector2.ZERO, -1 if event.shift_pressed else 1)
			return true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_ensure_focus_visible()
			_activate_focus()
			return true
		KEY_ESCAPE:
			_handle_back_input()
			return true
		KEY_DELETE, KEY_BACKSPACE:
			_remove_selected()
			return true
	return false


func _joy_direction(direction: Vector2) -> void:
	if not _key_move_id.is_empty():
		if direction == Vector2.LEFT:
			_move_key_cell(Vector2i(-1, 0))
		elif direction == Vector2.RIGHT:
			_move_key_cell(Vector2i(1, 0))
		elif direction == Vector2.UP:
			_move_key_cell(Vector2i(0, -1))
		elif direction == Vector2.DOWN:
			_move_key_cell(Vector2i(0, 1))
		return
	if not _focus_visible:
		_ensure_focus_visible()
	_move_focus(direction)


func _handle_joy_button(event: InputEventJoypadButton) -> bool:
	if _configs_open:
		if event.pressed and event.button_index == JOY_BUTTON_B:
			_close_configs()
		return true
	if not event.pressed:
		return false
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT:
			_joy_direction(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			_joy_direction(Vector2.RIGHT)
		JOY_BUTTON_DPAD_UP:
			_joy_direction(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN:
			_joy_direction(Vector2.DOWN)
		JOY_BUTTON_A:
			if not _key_move_id.is_empty():
				_confirm_key_move()
			else:
				_ensure_focus_visible()
				_activate_focus()
		JOY_BUTTON_B:
			_handle_back_input()
		JOY_BUTTON_X, JOY_BUTTON_Y:
			if _key_move_id.is_empty():
				_remove_selected()
		_:
			return false
	return true


func _handle_joy_motion(event: InputEventJoypadMotion) -> bool:
	if _configs_open:
		return true
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return false
	var value := event.axis_value
	if absf(value) < 0.35:
		_joy_axis_latch = false
		return false
	if absf(value) < 0.65 or _joy_axis_latch:
		return true
	_joy_axis_latch = true
	var direction := Vector2.ZERO
	if event.axis == JOY_AXIS_LEFT_X:
		direction = Vector2(signf(value), 0.0)
	else:
		direction = Vector2(0.0, signf(value))
	_joy_direction(direction)
	return true


func _draw_focus_ring() -> void:
	if not _focus_visible or time_frozen or state == null or not _key_move_id.is_empty():
		return
	if _focus_key.is_empty():
		return
	var rect := _focus_rect(_focus_key)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var canvas = _paint_canvas()
	canvas.draw_rect(rect.grow(4.0), Color(1.0, 0.92, 0.45, 0.95), false, 2.0, true)
	canvas.draw_rect(rect.grow(1.0), Color(1.0, 0.92, 0.45, 0.38), false, 1.0, true)
