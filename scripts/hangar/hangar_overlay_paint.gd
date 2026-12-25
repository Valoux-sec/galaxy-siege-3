@tool
extends "res://scripts/hangar/hangar_overlay_core.gd"


func set_state(value: ShipState, select_id: String = "") -> void:
	state = value
	selected_id = select_id if value != null and value.get_module(select_id) != null else ""
	drag_id = ""
	press_id = ""
	_flash_cells.clear()
	_flash_timer = 0.0
	_status_message = ""
	_status_timer = 0.0
	_pinned_tip_key = ""
	_chip_down = ""
	_key_move_id = ""
	_configs_open = false
	_configs_down = false
	_configs_press = ""
	_configs_status = ""
	_configs_status_error = false
	if not _focus_key.is_empty() and not _focus_keys().has(_focus_key):
		_focus_key = ""
	queue_redraw()


func _localized_reason(result: Dictionary, fallback_key: String) -> String:
	## Traduit les refus de `ShipState`/`ShipGrid` par leur code stable ; les
	## anciens libellés français restent un repli si aucun code n'est fourni.
	var code := str(result.get("code", ""))
	var reason := str(result.get("reason", ""))
	match code:
		"missing", "not_found":
			return _t("UI_HANGAR_ERR_NOT_FOUND")
		"premium":
			return DataStore.get_text("UI_SHOP_ERR_PREMIUM")
		"not_in_store":
			return _t("UI_HANGAR_ERR_ALREADY_ON_SHIP")
		"not_on_ship":
			return _t("UI_HANGAR_ALREADY_IN_STOCK")
		"same":
			return _t("UI_HANGAR_ERR_SAME")
		"both_in_store":
			return _t("UI_HANGAR_ERR_BOTH_IN_STORE")
		"locked":
			return _t("UI_HANGAR_ERR_LOCKED") % (state.port_size if state != null else 0)
		"no_cabin":
			return DataStore.get_text("UI_SHOP_ERR_NO_CABIN")
		"no_fuel":
			return DataStore.get_text("UI_SHOP_ERR_NO_FUEL")
		"no_capacity":
			return DataStore.get_text("UI_SHOP_ERR_NO_CAPACITY")
		"rotation":
			return _t("UI_HANGAR_ERR_ROTATION")
		"orientation":
			return _t("UI_HANGAR_ERR_ORIENTATION")
		"footprint":
			return _t("UI_HANGAR_ERR_FOOTPRINT")
		"bounds":
			return _t("UI_HANGAR_ERR_OUTSIDE")
		"collision":
			return _t("UI_HANGAR_ERR_OCCUPIED")
		"id":
			return _t("UI_HANGAR_ERR_EMPTY_ID")
		"max_level":
			return _t("UI_HANGAR_ERR_UPGRADE_MAX")
		"no_crystals":
			var cost := int(result.get("cost", 0))
			if cost <= 0 and state != null:
				cost = state.ship_upgrade_cost()
			return _t("UI_HANGAR_ERR_UPGRADE_CRYSTALS") % cost
		"invalid":
			if not reason.is_empty() and reason != "module introuvable":
				return _localized_reason_text(reason)
			return _t("UI_HANGAR_ERR_INVALID_SHIP")
	var reason_key := _reason_key_for_text(reason)
	if not reason_key.is_empty():
		return _t(reason_key)
	if not reason.is_empty() and DataStore.get_text(reason, "default") != "":
		return DataStore.get_text(reason, "default")
	if not reason.is_empty() and code.is_empty() \
			and not reason.contains(" ") and not reason.contains("."):
		return _localized_reason_text(reason)
	if not reason.is_empty() and DataStore.get_text(reason, "default").is_empty() \
			and not DataStore.get_text(fallback_key, "default").is_empty():
		## Un code inconnu sans texte traduit ne doit jamais laisser fuiter le
	## message interne français d'origine.
		if reason != "" and DataStore.get_text(_reason_key_for_text(reason), "default") == "":
			return _t(fallback_key)
	return reason if not reason.is_empty() else _t(fallback_key)


func sell_hint(module: ShipModule) -> String:
	## Le panneau de description annonce la revente comme le cadre `trash` de
	## l'original : le montant exact avant de glisser, ou la raison du refus.
	if module == null:
		return _t("UI_HANGAR_HINT_REMOVE")
	if state == null:
		return _t("UI_HANGAR_SELL_IMPOSSIBLE")
	var quote := state.sell_preview(module.id)
	if not bool(quote.get("ok", false)):
		return _localized_reason(quote, "UI_HANGAR_SELL_IMPOSSIBLE")
	return _t("UI_HANGAR_HINT_DRAG_SELL") % int(quote.get("refund", 0))


func status_hint(module: ShipModule) -> Dictionary:
	## Ligne basse de la fiche : un statut temporaire (vente confirmée,
	## conteneur, atelier) prime sur l'aide de vente, même sans sélection.
	## Une vente réussie vide la sélection : le message doit rester lisible.
	if not _status_message.is_empty():
		return {"text": _status_message, "error": _status_error, "status": true}
	if _hover_key == "ship_upgrade" and state != null:
		var preview := state.ship_upgrade_preview()
		if bool(preview.get("ok", false)):
			var cost := int(preview.get("cost", 0))
			return {"text": _t("UI_HANGAR_UPGRADE_HINT") % [
				int(preview["level"]), cost], "error": false, "status": true}
		if str(preview.get("code", "")) == "no_crystals":
			return {"text": _t("UI_HANGAR_UPGRADE_NO_CRYSTALS") % int(preview.get("cost", 0)),
				"error": true, "status": true}
		return {"text": _localized_reason(preview, "UI_HANGAR_UPGRADE_IMPOSSIBLE"),
			"error": true, "status": true}
	if _hover_key == "ship_level" and state != null:
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			return {"text": _t("UI_HANGAR_UPGRADE_MAX_HINT") % state.ship_level,
				"error": false, "status": true}
		var next_cost := state.ship_upgrade_cost()
		return {"text": _t("UI_HANGAR_LEVEL_RULE_HINT") % [
			state.ship_level, next_cost], "error": false, "status": true}
	if module == null and state != null:
		## Une synergie active est plus utile à lire que le rappel d'amélioration.
		var synergy := _synergy_hint(null)
		if not synergy.is_empty():
			return synergy
		## Conseil de construction fondé sur les statistiques réelles : signale
		## le premier manque important (arme, bouclier, carburant, synergie).
		var advice := _recommendation_hint()
		if not advice.is_empty():
			return advice
		## Sans sélection, la fiche explique l'action principale du hangar :
		## améliorer le vaisseau, qui change le châssis de base des modules.
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			return {"text": _t("UI_HANGAR_LEVEL_MAX_HINT") % state.ship_level,
				"error": false, "status": true}
		var cta_cost := state.ship_upgrade_cost()
		return {"text": _t("UI_HANGAR_UPGRADE_CTA_HINT") % cta_cost,
			"error": false, "status": true}
	if module != null and module.location == "ship":
		var synergy := _synergy_hint(module)
		if not synergy.is_empty():
			return synergy
	return {"text": sell_hint(module), "error": false, "status": false}


func _draw_cells() -> void:
	if state == null:
		return
	var cell_scale := _cell_scale()
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			var center := cell_center(cell)
			var unlocked := state.cell_is_unlocked(cell)
			var side := 46.0 * cell_scale
			var rect := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
			if not unlocked:
				# Les cellules futures restent en arrière-plan, sans croix sur le décor.
				draw_rect(rect, Color("08162960"))
				draw_rect(rect, Color("6486a637"), false, 0.8)
				draw_rect(Rect2(center - Vector2.ONE * 1.15, Vector2.ONE * 2.3), Color("aac9e14d"))
				continue
			draw_rect(rect, Color("0c2b43d9"))
			draw_rect(rect, Color("417b96cc"), false, 1)
			var mark := 5.0 * cell_scale
			draw_line(center - Vector2.RIGHT * mark, center + Vector2.RIGHT * mark,
				Color("76dcfa85"), 1.2)
			draw_line(center - Vector2.DOWN * mark, center + Vector2.DOWN * mark,
				Color("76dcfa85"), 1.2)
			for corner in [rect.position, rect.end]:
				var direction := 1.0 if corner == rect.position else -1.0
				draw_line(corner, corner + Vector2.RIGHT * mark * direction, HUD_ACCENT, 1.4)
				draw_line(corner, corner + Vector2.DOWN * mark * direction, HUD_ACCENT, 1.4)
	if point_in_grid(mouse_position):
		var hover := cell_at(mouse_position)
		# L'art d'un module déborde de sa case : quand la souris est sur ce
		# débordement, cell_at() renvoie la case voisine et le carré de survol
		# se décalait du cadre vert. On suit la case du module survolé.
		if drag_id.is_empty():
			var hover_id := _module_at(mouse_position)
			var hover_module: ShipModule = state.get_module(hover_id) \
				if not hover_id.is_empty() else null
			if hover_module != null:
				hover = hover_module.cell
		if state.cell_is_unlocked(hover):
			draw_rect(Rect2(cell_center(hover) - Vector2(24, 24) * cell_scale,
				Vector2(48, 48) * cell_scale),
				Color(0.34, 0.9, 0.65, 0.45), false, 1.0)


func _draw_store_modules(canvas: CanvasItem) -> void:
	if state == null:
		return
	var store := _visible_store_modules()
	var art_scale := store_art_scale(store.size())
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		var side := minf(44.0, _store_spacing(store.size()) - 3)
		var slot := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		canvas.draw_rect(slot, HUD_FILL_SOFT)
		canvas.draw_rect(slot, HUD_BORDER, false, 1)
		_draw_store_module(module, center, canvas, art_scale, side - 3.0)


func _draw_ship_modules() -> void:
	if state == null:
		return
	_draw_ship_aura()
	var engines := _engine_module_ids()
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		_draw_module(module, cell_center(module.cell), false, self,
			engines.has(module.id), _cell_scale())


func _draw_engine(center: Vector2, canvas: CanvasItem,
		art_scale: float = 1.0) -> void:
	var root := HangarAssets.MODULE_ART_ROTATION
	var plate := HangarAssets.texture(79, 0)
	if plate != null:
		var size := HangarAssets.display_size(plate)
		canvas.draw_set_transform(center
			+ HangarAssets.ENGINE_PLATE_OFFSET.rotated(root) * art_scale,
			root, Vector2.ONE * art_scale)
		canvas.draw_texture_rect(plate, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, 0.85))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Flamme : la timeline `engine.f.tl` tourne dans le hangar, avec le même
	# calage que la vue en vol (bord visible collé à la plaque).
	var flame := HangarAssets.texture(119, 0)
	if flame == null:
		return
	var flame_size := HangarAssets.display_size(flame)
	var pose := flame_pose()
	canvas.draw_set_transform(center + Vector2(pose.y, 0).rotated(root) * art_scale,
		root, Vector2(pose.x * art_scale, art_scale))
	canvas.draw_texture_rect(flame, Rect2(-flame_size / 2.0, flame_size), false,
		Color(1, 1, 1, 1))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_module(module: ShipModule, center: Vector2, ghost: bool,
		canvas: CanvasItem, with_engine: bool = false, art_scale: float = 1.0) -> void:
	var layers := module_layers_for(module)
	# Module.getNew tourne le module de -90° : l'art et les offsets des couches
	# suivent la même rotation qu'en vol (HangarAssets.layer_pose).
	if with_engine:
		_draw_engine(center, canvas, art_scale)
	var stowed := not ghost and state != null and module.location=="ship" \
		and not state.grid.module_at(module.cell+Vector2i.UP).is_empty()
	HangarAssets.draw_layers(canvas, center, layers, art_scale,
		0.72 if ghost else 1.0, stowed)


func _draw_drag() -> void:
	if state == null or drag_id.is_empty():
		return
	var module := state.get_module(drag_id)
	if module == null:
		return
	var center := drag_position
	var cell_scale := _cell_scale()
	if point_in_grid(drag_position):
		center = cell_center(cell_at(drag_position))
	_draw_module(module, center, true, self, false, cell_scale)
	if point_in_grid(drag_position):
		var cell := cell_at(drag_position)
		var ok := _can_preview(module, cell)
		var color := Color(0.32, 0.95, 0.56, 0.72) if ok else Color(1.0, 0.32, 0.28, 0.78)
		draw_rect(Rect2(cell_center(cell) - Vector2(24, 24) * cell_scale,
			Vector2(48, 48) * cell_scale), color, false, 2.0)
		if not ok:
			var cross := Vector2(15, 15) * cell_scale
			draw_line(cell_center(cell) - cross, cell_center(cell) + cross, color, 2.0)
			draw_line(cell_center(cell) + Vector2(-cross.x, cross.y),
				cell_center(cell) + Vector2(cross.x, -cross.y), color, 2.0)


func _draw_range_circle() -> void:
	var module := selected_module()
	if module == null or module.location != "ship":
		return
	var radius := range_radius(module)
	if radius <= 0.0:
		return
	var center := cell_center(module.cell)
	# Disque translucide : la zone couverte se lit d'un coup d'œil.
	draw_circle(center, radius, RANGE_FILL_COLOR, true, -1.0, true)
	draw_circle(center, radius * 0.55, RANGE_FILL_INNER_COLOR, true, -1.0, true)
	# Halo large puis anneau net : la portée reste visible sur le décor sombre.
	draw_arc(center, radius, 0.0, TAU, RANGE_ARC_POINTS, RANGE_GLOW_COLOR,
		RANGE_GLOW_WIDTH, true)
	if radius > RANGE_INNER_INSET + 2.0:
		draw_arc(center, radius - RANGE_INNER_INSET, 0.0, TAU, RANGE_ARC_POINTS,
			RANGE_INNER_LINE_COLOR, RANGE_INNER_LINE_WIDTH, true)
	draw_arc(center, radius, 0.0, TAU, RANGE_ARC_POINTS, RANGE_LINE_COLOR,
		RANGE_LINE_WIDTH, true)
	if not time_frozen:
		var pulse := FX.pulse(flame_clock * SHIP_ANIM_SPEED)
		if pulse > 0.001 and radius > 8.0:
			draw_arc(center, radius + 3.0 * pulse, 0.0, TAU, RANGE_ARC_POINTS,
				Color(RANGE_LINE_COLOR.r, RANGE_LINE_COLOR.g, RANGE_LINE_COLOR.b,
					0.32 * pulse), 1.5, true)


func _draw_highlights() -> void:
	if state == null:
		return
	var hover_id := _module_at(mouse_position) if mouse_inside and drag_id.is_empty() else ""
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		var center := cell_center(module.cell)
		if module.id == selected_id:
			_draw_highlight(center, 0.92, self, _cell_scale())
			if module.location == "ship" and not time_frozen:
				var pulse := FX.pulse(flame_clock * SHIP_ANIM_SPEED)
				if pulse > 0.001:
					var half := Vector2(29.0, 29.0) * _cell_scale()
					draw_rect(Rect2(center - half, half * 2.0).grow(2.0 + 4.0 * pulse),
						Color(0.36, 0.95, 0.68, 0.30 * pulse), false, 1.5, true)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, self, _cell_scale())


func _draw_store_highlights(canvas: CanvasItem) -> void:
	if state == null:
		return
	var hover_id := _module_at(mouse_position) if mouse_inside and drag_id.is_empty() else ""
	var store := _visible_store_modules()
	var frame_scale := store_frame_scale(store.size())
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		if module.id == selected_id:
			_draw_highlight(center, 0.92, canvas, frame_scale)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, canvas, frame_scale)


func _draw_top_bar() -> void:
	## Compteurs HD agrandis : carburant, capacité, modules/port, vaisseau et
	## cristaux. Les icônes sont dessinées (pas les petits PNG du SWF), les
	## libellés et valeurs sont sur deux lignes, et les valeurs restent celles
	## de totals(), state.crystals et state.port_size. Chaque compteur ouvre
	## son infobulle au clic (voir `_chip_at`).
	if state == null:
		return
	var totals := state.totals()
	var current = _responsive.current
	_draw_hangar_resource_chip(current.top_fuel_rect, "fuel", _t("UI_HANGAR_FUEL"),
		str(int(totals["fuel"])), HUD_FUEL, "fuel", HUD_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_hangar_resource_chip(current.top_capacity_rect, "capacity", _t("UI_HANGAR_CAPACITY"),
		str(int(totals["capacity"])), HUD_CAPACITY, "capacity", HUD_TEXT,
		HORIZONTAL_ALIGNMENT_LEFT)
	_draw_hangar_resource_chip(current.top_modules_rect, "crew", _t("UI_HANGAR_MODULES"),
		"%d/%d" % [int(totals["modules"]), state.port_size], HUD_CREW, "modules",
		HUD_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_ship_level_chip()
	_draw_planet_chip()
	_draw_crystal_chip()
	_draw_farm_chip()


func _draw_ship_level_chip() -> void:
	var rect: Rect2 = _responsive.current.ship_level_rect
	var click_rect: Rect2 = _responsive.current.ship_level_click_rect
	var active := _chip_active("ship_level")
	if active:
		_draw_panel(rect.grow(2.0), _hud_tint(HUD_ACCENT, 0.12), Color(0, 0, 0, 0))
		_draw_panel(rect.grow(1.0), _hud_tint(HUD_ACCENT, 0.2), Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_RAISED if active else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if active else _hud_tint(HUD_ACCENT, 0.3))
	_draw_hud_icon("rocket", rect.position + Vector2(17.0, rect.size.y * 0.5), 9.0,
		HUD_ACCENT)
	var text_x := click_rect.position.x + 30.0
	var text_width := click_rect.size.x - 34.0
	_hud_text(Vector2(text_x, rect.position.y + 15.0), _t("UI_HANGAR_SHIP"), 7,
		_hud_tint(HUD_ACCENT, 0.8), text_width)
	_hud_text(Vector2(text_x, rect.position.y + 34.0),
		_fit_text(ship_level_text(), text_width, 15), 15, HUD_ACCENT, text_width)
	var preview := state.ship_upgrade_preview() if state != null else {}
	var enabled := bool(preview.get("ok", false))
	var hovered := _hover_key == "ship_upgrade"
	var accent := HUD_ACCENT if enabled else HUD_MUTED
	var border := HUD_BORDER
	if hovered:
		border = HUD_BORDER_BRIGHT
	elif enabled:
		border = _hud_tint(HUD_ACCENT, 0.55)
	var upgrade_rect: Rect2 = _responsive.current.ship_upgrade_rect
	_draw_panel(upgrade_rect, HUD_FILL_RAISED if hovered else HUD_FILL_SOFT,
		border)
	if state != null and state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		_hud_text(Vector2(upgrade_rect.position.x, upgrade_rect.position.y + 25.0),
			_t("UI_HANGAR_MAX"), 10, HUD_MUTED, upgrade_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		## Deux lignes : le verbe rend l'action explicite, le coût reste lisible.
		_hud_text(Vector2(upgrade_rect.position.x, upgrade_rect.position.y + 14.0),
			ship_upgrade_caption(), SHIP_UPGRADE_CAPTION_SIZE,
			accent, upgrade_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_hud_text(Vector2(upgrade_rect.position.x, upgrade_rect.position.y + 32.0),
			ship_upgrade_label(), 10, accent, upgrade_rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)


func _draw_crystal_chip() -> void:
	var rect := _responsive.current.crystal_rect
	_draw_hangar_resource_chip(rect, "crystal", _t("UI_HANGAR_CRYSTALS"),
		str(state.crystals), HUD_GOLD, "crystals", HUD_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


func install_preview_delta(module: ShipModule) -> String:
	## Écart de statistiques si ce module du stock était installé sur la
	## première case libre : le joueur voit l'apport réel avant de le poser.
	if state == null or module == null or module.location != "store":
		return ""
	var target := _first_valid_cell(module)
	if not _can_preview(module, target):
		return ""
	var key := _install_preview_key(module, target)
	if key == _preview_delta_key:
		return _preview_delta_text
	var before := ship_stats_snapshot()
	var entries := SHIP_STATS.preview_placement(state, module.id, target)
	var after := SHIP_STATS.evaluate(entries, state.catalog)
	_preview_delta_key = key
	_preview_delta_text = SHIP_STATS.format_delta(before, after, 2)
	return _preview_delta_text


func _draw_controls() -> void:
	## Commandes HD aux zones des MButton du SWF (bouton LANCER carré élargi,
	## vente et conteneurs déplacés). Le bouton atelier n'apparaît qu'avec
	## quatre ingénieurs (Hangar.labIsVisible).
	_draw_action_button(_responsive.current.settings_rect, _hover_key == "settings", "settings", _t("UI_HANGAR_SETTINGS"))
	_draw_action_button(_responsive.current.shop_rect, _hover_key == "shop", "shop", _t("UI_HANGAR_SHOP"))
	_draw_action_button(_responsive.current.map_rect, _hover_key == "map", "map", _t("UI_HANGAR_MAP"))
	if lab_visible():
		_draw_action_button(_responsive.current.lab_rect, _hover_key == "craft", "craft", _t("UI_HANGAR_CRAFT"))
	_draw_config_button()
	_draw_launch_button(_responsive.current.launch_rect, _t("UI_HANGAR_LAUNCH"), _hover_key == "launch")


func _config_key_at(position: Vector2) -> String:
	if config_close_rect().has_point(position):
		return "close"
	for index in range(SHIP_CONFIGS.SLOT_COUNT):
		for action in ["save", "load", "a", "b"]:
			if config_action_rect(index, action).has_point(position):
				return "%s:%d" % [action, index]
	return ""


func _draw_config_action(slot: int, action: String, label: String,
		disabled: bool) -> void:
	var rect := config_action_rect(slot, action)
	var key := "%s:%d" % [action, slot]
	var active := _hover_key == "configs:" + key or _configs_press == key
	var fill := HUD_FILL_SOFT
	var border := HUD_BORDER
	var color := HUD_TEXT
	if disabled:
		color = _hud_tint(HUD_MUTED, 0.65)
		border = _hud_tint(HUD_BORDER, 0.2)
	elif active:
		fill = HUD_FILL_RAISED
		border = HUD_BORDER_BRIGHT
		color = HUD_ACCENT
	else:
		color = HUD_ACCENT
	_draw_panel(rect, fill, border)
	_hud_text(Vector2(rect.position.x, rect.position.y + 15),
		_fit_text(label, rect.size.x - 6.0, 7), 7, color, rect.size.x,
		HORIZONTAL_ALIGNMENT_CENTER)


func _draw_config_toggle(slot: int, action: String, label: String,
		selected: bool, accent: Color) -> void:
	var rect := config_action_rect(slot, action)
	var key := "%s:%d" % [action, slot]
	var active := _hover_key == "configs:" + key or _configs_press == key
	var fill := _hud_tint(accent, 0.24) if selected else HUD_FILL_SOFT
	var border := accent if selected or active else HUD_BORDER
	_draw_panel(rect, HUD_FILL_RAISED if active and not selected else fill, border)
	_hud_text(Vector2(rect.position.x, rect.position.y + 15), label, 8,
		accent if selected else HUD_MUTED, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_configs_panel() -> void:
	if state == null:
		return
	var panel := CONFIG_PANEL_RECT
	_draw_panel(panel.grow(2.0), Color(0.01, 0.02, 0.03, 0.55), Color(0, 0, 0, 0))
	_draw_panel(panel, HUD_FILL, HUD_BORDER_BRIGHT)
	_hud_text(Vector2(panel.position.x + 20, panel.position.y + 20),
		_t("UI_CONFIG_TITLE"), 11, HUD_GOLD, panel.size.x - 100.0)
	var close_rect := config_close_rect()
	var close_active := _hover_key == "configs:close" or _configs_press == "close"
	_draw_panel(close_rect, HUD_FILL_RAISED if close_active else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if close_active else HUD_BORDER)
	_hud_text(Vector2(close_rect.position.x, close_rect.position.y + 14),
		_t("UI_BACK"), 7, HUD_TEXT, close_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for index in range(SHIP_CONFIGS.SLOT_COUNT):
		_draw_config_slot(index)
	_draw_config_compare()
	if not _configs_status.is_empty():
		var status_width := panel.size.x - 40.0
		_hud_text(Vector2(panel.position.x + 20, panel.position.y + 302),
			_fit_text(_configs_status, status_width, 8), 8,
			HUD_DANGER if _configs_status_error else HUD_ACCENT, status_width)


func _draw_config_slot(index: int) -> void:
	var row := _config_slot_rect(index)
	var empty := SHIP_CONFIGS.is_empty_slot(state, index)
	_draw_panel(row, HUD_FILL_SOFT, _hud_tint(HUD_BORDER, 0.75))
	var name_text := _config_display_name(index)
	var left_x := row.position.x + 10.0
	var left_width := 310.0
	_hud_text(Vector2(left_x, row.position.y + 16),
		_fit_text(name_text, left_width, 9), 9,
		HUD_MUTED if empty else HUD_GOLD, left_width)
	var summary := _t("UI_CONFIG_EMPTY")
	if not empty:
		var stats := SHIP_CONFIGS.stats_for_slot(state, index)
		summary = _t("UI_CONFIG_SUMMARY") % [
			SHIP_CONFIGS.slot_module_count(state, index),
			_t("UI_HANGAR_STAT_DPS"), float(stats.get("dps", 0.0)),
			_t("UI_HANGAR_STAT_RESIST"), int(stats.get("resistance", 0)),
		]
	_hud_text(Vector2(left_x, row.position.y + 36),
		_fit_text(summary, left_width, 8), 8,
		HUD_MUTED if empty else HUD_TEXT, left_width)
	_draw_config_action(index, "save", _t("UI_CONFIG_SAVE"), false)
	_draw_config_action(index, "load", _t("UI_CONFIG_LOAD"), empty)
	_draw_config_toggle(index, "a", "A", index == _configs_compare_a, HUD_GOLD)
	_draw_config_toggle(index, "b", "B", index == _configs_compare_b, HUD_ACCENT)


func _draw_config_compare() -> void:
	var panel := CONFIG_PANEL_RECT
	var x := panel.position.x + 20.0
	var width := panel.size.x - 40.0
	_hud_text(Vector2(x, panel.position.y + 234), _t("UI_CONFIG_COMPARE_TITLE"),
		9, HUD_GOLD, width)
	var comparison := SHIP_CONFIGS.compare(state, _configs_compare_a, _configs_compare_b)
	if not bool(comparison.get("ok", false)):
		_hud_text(Vector2(x, panel.position.y + 250),
			_fit_text(_t("UI_CONFIG_COMPARE_EMPTY"), width, 8), 8, HUD_MUTED, width)
		return
	var a_data: Dictionary = comparison.get("a", {})
	var b_data: Dictionary = comparison.get("b", {})
	var pair_text := _t("UI_CONFIG_COMPARE_PAIR") % [
		_config_display_name(int(a_data.get("slot", _configs_compare_a))),
		_config_display_name(int(b_data.get("slot", _configs_compare_b)))]
	_hud_text(Vector2(x, panel.position.y + 250),
		_fit_text(pair_text, width, 8), 8, HUD_TEXT, width)
	var raw_deltas: Dictionary = comparison.get("deltas", {})
	var delta_texts := SHIP_CONFIGS.delta_texts(raw_deltas)
	var metric_rows := [
		[["dps", "UI_HANGAR_STAT_DPS"], ["resistance", "UI_HANGAR_STAT_RESIST"],
			["shield", "UI_HANGAR_STAT_SHIELD"]],
		[["speedPercent", "UI_HANGAR_STAT_SPEED"], ["power", "UI_HANGAR_STAT_POWER"],
			["range", "UI_HANGAR_STAT_RANGE"]],
	]
	for row_index in range(metric_rows.size()):
		var row_y := panel.position.y + (268.0 if row_index == 0 else 284.0)
		var metrics: Array = metric_rows[row_index]
		for column in range(metrics.size()):
			var metric: Array = metrics[column]
			var metric_key := str(metric[0])
			var column_x := x + float(column) * 160.0
			var label := _t(str(metric[1]))
			var value := str(delta_texts.get(metric_key, "0"))
			var raw_value := float(raw_deltas.get(metric_key, 0.0))
			var value_color := HUD_MUTED
			if raw_value > 0.01:
				value_color = HUD_ACCENT
			elif raw_value < -0.01:
				value_color = HUD_DANGER
			_hud_text(Vector2(column_x, row_y), _fit_text(label, 92.0, 8), 8,
				_hud_tint(HUD_MUTED, 0.95), 92.0)
			_hud_text(Vector2(column_x + 96.0, row_y),
				_fit_text(value, 60.0, 8), 8, value_color, 60.0,
				HORIZONTAL_ALIGNMENT_RIGHT)


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	mouse_position = position
	mouse_inside = true
	_focus_visible = false
	if _configs_open:
		_update_hover(position)
		_configs_press = _config_key_at(position)
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	_update_hover(position)
	_focus_key = _hover_key if not _hover_key.is_empty() else ""
	if not _pinned_tip_key.is_empty() and _pinned_tooltip_rect().has_point(position):
		## L'infobulle épinglée est au-dessus de la grille : un clic dedans la
		## referme sans toucher au module situé dessous.
		_pinned_tip_key = ""
		press_id = ""
		drag_id = ""
		_chip_down = ""
		queue_redraw()
		return
	var chip_key := _chip_at(position) if state != null else ""
	if chip_key.is_empty():
		_pinned_tip_key = ""
	if CONFIG_BUTTON_RECT.has_point(position):
		_configs_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.launch_rect.has_point(position):
		_launch_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.ship_upgrade_rect.has_point(position) and state != null:
		_ship_upgrade_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if not chip_key.is_empty():
		_chip_down = chip_key
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.map_rect.has_point(position):
		_map_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.shop_rect.has_point(position):
		_shop_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.settings_rect.has_point(position):
		_settings_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if lab_visible() and _responsive.current.lab_rect.has_point(position):
		_lab_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.farm_rect.has_point(position):
		_farm_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.container_rect.has_point(position) and state != null and not state.containers.is_empty():
		_container_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.sell_rect.has_point(position) and selected_module() != null:
		## Cible active seulement si la vente est réellement possible : un
		## module vital ou premium garde sa sélection et affiche déjà la raison.
		if _can_sell_selected():
			_sell_down = true
			press_id = ""
			drag_id = ""
			queue_redraw()
		return
	var module_id := _module_at(position)
	if module_id.is_empty():
		selected_id = ""
		_status_message = ""
		_status_timer = 0.0
		press_id = ""
		queue_redraw()
		return
	selected_id = module_id
	_focus_key = "module:" + module_id
	_focus_visible = false
	_status_message = ""
	_status_timer = 0.0
	press_id = module_id
	press_position = position
	drag_id = ""
	Audio.play_sfx(21)
	queue_redraw()


func _update_hover(position: Vector2) -> void:
	if _configs_open:
		var config_key := _config_key_at(position)
		var config_hover := ("configs:" + config_key) if not config_key.is_empty() else ""
		if config_hover != _hover_key:
			_hover_key = config_hover
			if not config_hover.is_empty():
				Audio.play_sfx(3)
		return
	var key := ""
	var chip_key := _chip_at(position)
	if CONFIG_BUTTON_RECT.has_point(position):
		key = "configs"
	elif _responsive.current.launch_rect.has_point(position):
		key = "launch"
	elif _responsive.current.ship_upgrade_rect.has_point(position):
		key = "ship_upgrade"
	elif not chip_key.is_empty():
		key = chip_key
	elif _responsive.current.map_rect.has_point(position):
		key = "map"
	elif _responsive.current.shop_rect.has_point(position):
		key = "shop"
	elif _responsive.current.settings_rect.has_point(position):
		key = "settings"
	elif lab_visible() and _responsive.current.lab_rect.has_point(position):
		key = "craft"
	elif _responsive.current.farm_rect.has_point(position):
		key = "farm"
	elif _responsive.current.container_rect.has_point(position) and state != null and not state.containers.is_empty():
		key = "containers"
	elif _responsive.current.sell_rect.has_point(position) and _can_sell_selected():
		key = "sell"
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _move_pointer(position: Vector2) -> void:
	mouse_position = position
	if _configs_open:
		mouse_inside = false
		_focus_visible = false
		_update_hover(position)
		queue_redraw()
		return
	mouse_inside = point_in_grid(position) or Rect2(0, 0, 260, 380).has_point(position)
	_focus_visible = false
	_update_hover(position)
	if press_id.is_empty():
		queue_redraw()
		return
	if drag_id.is_empty() and position.distance_to(press_position) >= DRAG_THRESHOLD:
		drag_id = press_id
		drag_position = position
	elif not drag_id.is_empty():
		drag_position = position
	queue_redraw()


func _request_container_open() -> void:
	## Le bouton CONTENEURS passe par le popup modal quand l'écran l'écoute ;
	## sans écoute (overlay seul, tests), il garde l'ouverture directe.
	if state == null or state.containers.is_empty():
		return
	if containers_requested.get_connections().is_empty():
		_open_container()
	else:
		containers_requested.emit()


func _open_container() -> void:
	if state == null:
		return
	var lab_before := lab_visible()
	var result := state.open_container()
	var opened := bool(result.get("ok", false))
	_status_error = not opened
	_status_timer = 2.5
	if not opened:
		_status_message = _localized_reason(result, "UI_HANGAR_OPEN_IMPOSSIBLE")
	elif lab_visible() and not lab_before:
		# Le bouton atelier vient d'apparaître : `announce_lab_unlock` est alors
		# le seul à écrire le message (et à armer le cadre animé).
		announce_lab_unlock()
	else:
		var kind := str(result.get("kind", ""))
		match kind:
			"module":
				_status_message = _t("UI_HANGAR_CONTAINER_MODULE") % [
					int(result.get("type", 0)), int(result.get("level", 1))]
			"port":
				_status_message = _t("UI_HANGAR_CONTAINER_PORT") % int(result.get("portSize", 0))
			"engineer":
				_status_message = _t("UI_HANGAR_CONTAINER_ENGINEER") % int(result.get("engineers", 0))
			_:
				_status_message = _t("UI_HANGAR_CONTAINER_OPENED") % kind
	if opened:
		state_changed.emit()
	queue_redraw()


func _sell_selected() -> void:
	_sell_module(selected_id)


func _upgrade_ship() -> void:
	if state == null:
		return
	var result := state.upgrade_ship()
	var ok := bool(result.get("ok", false))
	_status_error = not ok
	_status_timer = 3.5
	if ok:
		var cost := int(result.get("cost", 0))
		_status_message = _t("UI_HANGAR_UPGRADE_DONE") % [
			int(result.get("level", state.ship_level)), cost]
		Audio.play_sfx(18)
		HAPTICS.pulse(state.touch_haptics_enabled, "light")
		_upgrade_fx_timer = UPGRADE_FX_DURATION
		state_changed.emit()
	else:
		_status_message = _localized_reason(result, "UI_HANGAR_UPGRADE_IMPOSSIBLE")
		Audio.play_sfx(15)
	queue_redraw()


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var module := state.get_module(module_id)
	if module == null:
		return
	var sold_cell := module.cell
	var sold_on_ship := module.location == "ship"
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		_status_message = _t("UI_HANGAR_SOLD") % int(result.get("refund", 0))
		_status_error = false
		if sold_on_ship:
			_start_action_fx("sell", sold_cell)
		_status_timer = 2.5
		Audio.play_sfx(18)
		selected_id = ""
		drag_id = ""
		press_id = ""
		_sell_down = false
		state_changed.emit()
	else:
		## Le module reste en place : on le garde sélectionné pour que sa
		## description et le motif du refus restent lisibles.
		selected_id = module_id
		drag_id = ""
		press_id = ""
		_sell_down = false
		_status_message = _localized_reason(result, "UI_HANGAR_SELL_IMPOSSIBLE")
		_status_error = true
		_status_timer = 2.5
		Audio.play_sfx(15)
	queue_redraw()


func _remove_selected() -> void:
	if state == null or selected_id.is_empty():
		return
	var module := state.get_module(selected_id)
	if module == null:
		return
	if module.location != "ship":
		_status_message = _t("UI_HANGAR_ALREADY_IN_STOCK")
		_status_error = true
		_status_timer = 2.5
		queue_redraw()
		return
	var removed_cell := module.cell
	var result := state.remove_to_store(selected_id)
	if bool(result.get("ok", false)):
		_status_message = _localized_message(str(result.get("message", _t("UI_HANGAR_REMOVED"))))
		if _status_message.is_empty():
			_status_message = _t("UI_HANGAR_REMOVED")
		_status_error = false
		_status_timer = 2.5
		_start_action_fx("remove", removed_cell)
		state_changed.emit()
	else:
		_flash_result(module, _localized_reason(result, "UI_HANGAR_REMOVE_IMPOSSIBLE"))
	queue_redraw()


func _module_at(point: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_distance := 34.0 * _cell_scale()
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		var distance := point.distance_to(cell_center(module.cell))
		if distance < best_distance:
			best_distance = distance
			best_id = module.id
	## Le stock garde sa taille de base : son rayon de clic ne suit pas
	## l'agrandissement de la grille du vaisseau.
	var store := _visible_store_modules()
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var distance := point.distance_to(_store_position(index, store.size()))
		if distance < 34.0 and distance < best_distance:
			best_distance = distance
			best_id = module.id
	return best_id


func store_art_scale(count: int) -> float:
	## Échelle réelle du dessin : 72 % au plus, réduite pour garder un espace
	## entre les rangées quand le stock en contient beaucoup (24 modules et
	## plus). Utilisée par le dessin, les surlignages et les tests.
	var vertical := (_store_spacing(count) - STORE_ROW_GAP) / (STORE_ART_HALF * 2.0)
	return clampf(minf(STORE_ART_SCALE, vertical), STORE_MIN_ART_SCALE, STORE_ART_SCALE)


func store_frame_scale(count: int) -> float:
	## Cadre de sélection : un peu plus grand que l'art, mais jamais au point de
	## mordre la rangée voisine quand le stock est très dense.
	var by_gap := (_store_spacing(count) - 2.0) / 54.0
	return clampf(minf(1.0, minf(store_art_scale(count) + 0.2, by_gap)), 0.1, 1.0)


func _store_position(index: int, count: int) -> Vector2:
	# Acceptor.realignAll() pour `defaultAcceptor` : pas de 50 px, 3 colonnes
	# centrées dans le panneau. L'art réduit laisse 16 px de marge de chaque
	# côté ; les rangées se resserrent pour rester au-dessus du bouton des
	# conteneurs quand il est visible.
	var spacing_y := _store_spacing(count)
	var column := index % STORE_COLUMNS
	var row := index / STORE_COLUMNS
	return Vector2(_responsive.current.store_hud_rect.position.x + STORE_GRID_LEFT + column * 50,
		_responsive.current.store_top_y + row * spacing_y)


func store_level_badge_scale(count: int) -> float:
	## La pastille suit la réduction de l'art : pleine taille jusqu'à 18 modules
	## (art à 72 %), puis réduite avec les rangées, sans descendre sous le
	## plancher de lisibilité.
	return clampf(store_art_scale(count) / STORE_ART_SCALE, STORE_LEVEL_BADGE_MIN_SCALE, 1.0)


func store_level_badge_font_size(count: int) -> int:
	## Taille du chiffre : 9 px en stock normal, plancher en stock dense.
	return maxi(STORE_LEVEL_BADGE_MIN_FONT_SIZE,
		roundi(STORE_LEVEL_BADGE_FONT_SIZE * store_level_badge_scale(count)))


func _focus_module_rect(module_id: String) -> Rect2:
	if state == null:
		return Rect2()
	var module := state.get_module(module_id)
	if module == null:
		return Rect2()
	var center := Vector2.ZERO
	var half := 26.0
	if module.location == "ship":
		center = cell_center(module.cell)
		half = 26.0 * _cell_scale()
	else:
		var store := _visible_store_modules()
		var index := -1
		for i in range(store.size()):
			if (store[i] as ShipModule).id == module_id:
				index = i
				break
		if index < 0:
			return Rect2()
		center = _store_position(index, store.size())
		half = 26.0 * store_frame_scale(store.size())
	return Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0))


func _refresh_focus_key() -> bool:
	## Valide la clé de focus courante et rend visible le focus s'il existe
	## au moins une cible. Retourne faux quand aucune cible n'est disponible.
	var keys := _focus_keys()
	if keys.is_empty():
		return false
	if _focus_key.is_empty() or not keys.has(_focus_key):
		_focus_key = _default_focus_key()
	_focus_visible = true
	_sync_focus_hover()
	return true


func _on_focus_entered() -> void:
	if time_frozen or state == null or _focus_visible:
		return
	if _refresh_focus_key():
		queue_redraw()


func _ensure_focus_visible() -> void:
	if state == null:
		return
	_refresh_focus_key()


func _start_key_move(module_id: String) -> void:
	if state == null:
		return
	var module := state.get_module(module_id)
	if module == null:
		return
	selected_id = module_id
	_key_move_id = module_id
	drag_id = module_id
	press_id = ""
	if module.location == "ship":
		_key_cell = module.cell
	else:
		_key_cell = _first_valid_cell(module)
	drag_position = cell_center(_key_cell)
	_focus_visible = false
	_hover_key = ""
	_status_message = ""
	_status_timer = 0.0
	Audio.play_sfx(21)
	queue_redraw()


func _confirm_key_move() -> void:
	if state == null or _key_move_id.is_empty():
		return
	var module := state.get_module(_key_move_id)
	if module == null:
		_cancel_key_move()
		return
	var target := _key_cell
	var result: Dictionary
	var from_location := module.location
	var occupant := state.find_ship_module_at(target)
	if occupant != null and occupant.id != module.id:
		result = state.swap_modules(module.id, occupant.id)
	elif module.location == "store":
		result = state.place_from_store(module.id, target, module.rotation)
	else:
		result = state.move_module(module.id, target, module.rotation)
	if bool(result.get("ok", false)):
		_status_message = _localized_message(str(result.get("message", "")))
		if _status_message.is_empty() and module.location == "store":
			_status_message = _t("UI_HANGAR_INSTALLED")
		_status_error = false
		_status_timer = 2.5
		Audio.play_sfx(19)
		_start_action_fx("install" if from_location == "store" else "move", target)
		if from_location == "store":
			HAPTICS.pulse(state.touch_haptics_enabled, "light")
		selected_id = module.id
		drag_id = ""
		_key_move_id = ""
		_focus_key = "module:" + module.id
		_focus_visible = true
		_hover_key = ""
		state_changed.emit()
		queue_redraw()
	else:
		Audio.play_sfx(20)
		_flash_result(module, _localized_reason(result, "UI_HANGAR_PLACEMENT_IMPOSSIBLE"), target)
		queue_redraw()


func _cancel_key_move() -> void:
	if _key_move_id.is_empty():
		return
	var module_id := _key_move_id
	_key_move_id = ""
	drag_id = ""
	press_id = ""
	if state != null and state.get_module(module_id) != null:
		selected_id = module_id
		_focus_key = "module:" + module_id
	else:
		_focus_key = _default_focus_key()
	_focus_visible = true
	_sync_focus_hover()
	queue_redraw()


func _config_action(key: String) -> void:
	if state == null:
		return
	if key == "close":
		_close_configs()
		return
	var parts := key.split(":")
	if parts.size() != 2:
		return
	var action := parts[0]
	var slot := int(parts[1])
	if action == "save":
		_config_save(slot)
	elif action == "load":
		_config_load(slot)
	elif action == "a":
		_config_select_compare(slot, 0)
	elif action == "b":
		_config_select_compare(slot, 1)


func _handle_back_input() -> void:
	if _configs_open:
		_close_configs()
		return
	if not _key_move_id.is_empty():
		_cancel_key_move()
		return
	var had_press := _launch_down or _map_down or _shop_down or _settings_down \
		or _lab_down or _ship_upgrade_down or _sell_down or _farm_down \
		or _container_down or not _chip_down.is_empty() or not _pinned_tip_key.is_empty() \
		or not drag_id.is_empty()
	if had_press:
		_cancel_drag()
		if _focus_key.is_empty() or not _focus_keys().has(_focus_key):
			_focus_key = _default_focus_key()
		_focus_visible = true
		_sync_focus_hover()
		queue_redraw()
		return
	if not selected_id.is_empty():
		selected_id = ""
		_status_message = ""
		_status_timer = 0.0
		_focus_key = ""
		_focus_visible = false
		_hover_key = ""
		queue_redraw()
		return
	_focus_visible = false
	_hover_key = ""
	queue_redraw()
