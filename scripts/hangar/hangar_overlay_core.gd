@tool
extends "res://scripts/hangar/hangar_overlay_state.gd"


func sync_hud_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles du HUD viennent des nœuds `HudLayout` de
	## `scenes/hangar.tscn` : l'éditeur les montre et les déplace, le jeu lit
	## leurs positions avant de dessiner. Sans nœuds (tests), les valeurs par
	## défaut restent. `hide_layout` est faux pour l'aperçu @tool, qui doit
	## garder le layout visible pendant l'édition.
	if layout == null:
		return
	_responsive.read_layout(layout)
	_sync_store_clip()
	queue_redraw()
	if hide_layout:
		layout.visible = false


func apply_stage_layout(stage_size: Vector2) -> void:
	## Cadrage responsive : un stage 820 x 480 garde le layout d'origine. Un
	## stage plus large (téléphone 20:9) ancre les commandes au bord droit,
	## centre le bandeau du haut, place la planète hors du vaisseau et calcule
	## la plus grande grille qui reste entre le HUD et les bordures.
	_responsive.apply_stage_layout(stage_size)
	_sync_store_clip()
	queue_redraw()


func _sync_store_clip() -> void:
	var store_rect := _responsive.current.store_hud_rect
	if _store_clip != null:
		_store_clip.position = store_rect.position
		_store_clip.size = store_rect.size
	if _store_layer != null:
		_store_layer.position = -store_rect.position
		_store_layer.size = store_rect.size


func ship_visual_rect() -> Rect2:
	## Boîte englobante du vaisseau dessiné (modules et flammes compris).
	return _responsive.ship_visual_rect()


func selected_module() -> ShipModule:
	if state == null or selected_id.is_empty():
		return null
	return state.get_module(selected_id)


func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func _reason_key_for_text(reason: String) -> String:
	match reason:
		"Module introuvable.", "module introuvable":
			return "UI_HANGAR_ERR_NOT_FOUND"
		"Ce module est déjà sur le vaisseau.":
			return "UI_HANGAR_ERR_ALREADY_ON_SHIP"
		"Ce module est déjà au stock.":
			return "UI_HANGAR_ALREADY_IN_STOCK"
		"Modules identiques.":
			return "UI_HANGAR_ERR_SAME"
		"Les deux modules sont déjà dans le stock.":
			return "UI_HANGAR_ERR_BOTH_IN_STORE"
		"Emplacement de module inconnu.":
			return "UI_HANGAR_ERR_INVALID_SLOT"
		"Vaisseau invalide.", "vaisseau invalide":
			return "UI_HANGAR_ERR_INVALID_SHIP"
		"Placement impossible.", "placement impossible":
			return "UI_HANGAR_PLACEMENT_IMPOSSIBLE"
		"Premium non revendable":
			return "UI_SHOP_ERR_PREMIUM"
		"Module absent de la grille.":
			return "UI_HANGAR_ERR_NOT_ON_GRID"
		"module impossible":
			return "UI_HANGAR_ERR_MODULE_IMPOSSIBLE"
		"aucun conteneur":
			return "UI_HANGAR_CONTAINER_EMPTY"
		"port déjà complet":
			return "UI_HANGAR_PORT_FULL"
		"aucune amélioration disponible":
			return "UI_HANGAR_NO_UPGRADE"
		"Niveau maximal atteint.":
			return "UI_HANGAR_ERR_UPGRADE_MAX"
		"Amélioration impossible.":
			return "UI_HANGAR_UPGRADE_IMPOSSIBLE"
	return ""


func _localized_reason_text(reason: String) -> String:
	var key := _reason_key_for_text(reason)
	return _t(key) if not key.is_empty() else reason


func _localized_message(message: String) -> String:
	match message:
		"Modules échangés.":
			return _t("UI_HANGAR_SWAPPED")
		"Module déplacé vers le stock.":
			return _t("UI_HANGAR_MOVED_TO_STORE")
		"Module installé.":
			return _t("UI_HANGAR_INSTALLED")
		"Module déplacé.":
			return _t("UI_HANGAR_MOVED")
	return message


func lab_visible() -> bool:
	## Hangar.labIsVisible : l'atelier s'ouvre à partir de quatre ingénieurs.
	return state != null and state.engineers > 3


func announce_lab_unlock() -> void:
	## Le bouton atelier vient d'apparaître dans le HUD : message explicite et
	## cadre animé sur `_responsive.current.lab_rect` (`_draw_lab_flash`), pour qu'il ne passe pas
	## inaperçu au milieu de l'écran du hangar.
	_lab_flash_timer = LAB_FLASH_DURATION
	_status_error = false
	_status_message = _t("UI_HANGAR_LAB_UNLOCKED") % (
		state.engineers if state != null else 0)
	_status_timer = 4.0
	queue_redraw()


func _process(delta: float) -> void:
	if time_frozen:
		return
	flame_clock += delta
	_redraw_accum += delta
	if _redraw_accum >= ANIMATION_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		queue_redraw()
	if _lab_flash_timer > 0.0:
		_lab_flash_timer = maxf(0.0, _lab_flash_timer - delta)
		queue_redraw()
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			_status_message = ""
			queue_redraw()
	if _action_fx_timer > 0.0:
		_action_fx_timer = maxf(0.0, _action_fx_timer - delta)
		if _action_fx_timer == 0.0:
			_action_fx_kind = ""
		queue_redraw()
	if _upgrade_fx_timer > 0.0:
		_upgrade_fx_timer = maxf(0.0, _upgrade_fx_timer - delta)
		queue_redraw()


func _start_action_fx(kind: String, cell: Vector2i) -> void:
	_action_fx_kind = kind
	_action_fx_cell = cell
	_action_fx_timer = ACTION_FX_DURATION
	queue_redraw()


func _draw_action_fx() -> void:
	## Onde colorée sur la case touchée : verte pour une installation ou un
	## déplacement, ambre pour un retrait ou une vente. Repère visuel court
	## qui ne bloque ni les entrées ni les tests de géométrie.
	if _action_fx_timer <= 0.0 or _action_fx_kind.is_empty() or state == null:
		return
	if not state.cell_is_unlocked(_action_fx_cell):
		return
	var progress := clampf(1.0 - _action_fx_timer / ACTION_FX_DURATION, 0.0, 1.0)
	var center := cell_center(_action_fx_cell)
	var scale_value := _cell_scale()
	var base_color := Color(0.35, 0.96, 0.62) if _action_fx_kind in ["install", "move"] \
		else Color(1.0, 0.72, 0.32)
	var alpha := (1.0 - progress) * 0.9
	var radius := (20.0 + progress * 16.0) * scale_value
	draw_circle(center, radius, Color(base_color.r, base_color.g, base_color.b, 0.08 * (1.0 - progress)), true, -1.0, true)
	draw_arc(center, radius, 0.0, TAU, 32, Color(base_color.r, base_color.g, base_color.b, alpha),
		2.0, true)
	for index in range(4):
		var angle := PI * 0.25 + float(index) * PI * 0.5
		var inner := center + Vector2(cos(angle), sin(angle)) * radius * 0.72
		var outer := center + Vector2(cos(angle), sin(angle)) * radius * (1.08 + progress * 0.25)
		draw_line(inner, outer, Color(base_color.r, base_color.g, base_color.b, alpha), 2.0, true)
	# Éclats courts autour de l'onde : même famille visuelle que la boutique
	# et l'atelier, sans texture ni particule système.
	FX.draw_burst(self, center, progress, base_color, radius * 1.25, 6, 1.5)


func _draw_upgrade_fx() -> void:
	## Montée du vaisseau : éclats dorés autour du vaisseau et liseré sur le
	## bouton AMÉLIORER. Nul hors animation et en mode rendu.
	if _upgrade_fx_timer <= 0.0 or state == null or time_frozen:
		return
	var progress := FX.burst_progress(_upgrade_fx_timer, UPGRADE_FX_DURATION)
	FX.draw_burst(self, ship_visual_rect().get_center(), progress, HUD_GOLD,
		96.0 * _cell_scale(), 10, 2.0)
	var rect := _responsive.current.ship_upgrade_rect
	_draw_panel(rect.grow(2.0), _hud_tint(HUD_GOLD, 0.22 * (1.0 - progress)),
		Color(0, 0, 0, 0))


func tutorial_rects() -> Dictionary:
	## Rectangles locaux des éléments ciblés par le tutoriel guidé.
	if state == null:
		return {}
	var current = _responsive.current
	return {
		"grid": current.grid_rect,
		"store": current.store_hud_rect,
		"ship_upgrade": current.ship_upgrade_rect,
		"map": current.map_rect,
		"shop": current.shop_rect,
		"farm": current.farm_rect,
		"launch": current.launch_rect,
		"craft": current.lab_rect,
	}


func _hover_rect(key: String) -> Rect2:
	var current = _responsive.current
	if key == "launch":
		return current.launch_rect
	if key == "ship_upgrade":
		return current.ship_upgrade_rect
	if key == "ship_level":
		return current.ship_level_click_rect
	if key == "fuel":
		return current.top_fuel_rect
	if key == "capacity":
		return current.top_capacity_rect
	if key == "modules":
		return current.top_modules_rect
	if key == "crystals":
		return current.crystal_rect
	if key == "map":
		return current.map_rect
	if key == "shop":
		return current.shop_rect
	if key == "settings":
		return current.settings_rect
	if key == "craft":
		return current.lab_rect
	if key == "farm":
		return current.farm_rect
	if key == "containers":
		return current.container_rect
	if key == "sell":
		return current.sell_rect
	return Rect2()


func hangar_badges() -> Dictionary:
	## Badges du hangar, dont la pastille boutique qui tient compte des modules
	## déjà vus (`UxState.shop_seen`).
	return GUIDE_MODEL.hangar_badges(state, UxState.shop_seen)


func _draw_ux_overlays() -> void:
	## Badges d'action disponible et infobulle au survol. Jamais dessinés en
	## mode rendu (`time_frozen`) : les captures de référence restent intactes.
	_last_tooltip_rect = Rect2()
	if state == null:
		return
	var badges := hangar_badges()
	var current = _responsive.current
	if badges.has("ship_upgrade"):
		UX_KIT.draw_badge(self, current.ship_upgrade_rect.position
			+ Vector2(current.ship_upgrade_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	if badges.has("shop"):
		UX_KIT.draw_badge(self, current.shop_rect.position
			+ Vector2(current.shop_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	if badges.has("craft") and lab_visible():
		UX_KIT.draw_badge(self, current.lab_rect.position
			+ Vector2(current.lab_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	if badges.has("farm"):
		UX_KIT.draw_badge(self, current.farm_rect.position
			+ Vector2(current.farm_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	var tip_key := _pinned_tip_key if not _pinned_tip_key.is_empty() else _hover_key
	if not tip_key.is_empty():
		var tip := TOOLTIPS.get_tip(tip_key)
		var anchor := _hover_rect(tip_key)
		if not tip.is_empty() and anchor.size.x > 0.0:
			_last_tooltip_rect = UX_KIT.draw_tooltip(self, anchor, tip,
				_responsive.stage_size)


# --- Géométrie et dessin ----------------------------------------------------

func cell_center(cell: Vector2i) -> Vector2:
	return _responsive.current.grid_origin + Vector2(cell.x * _responsive.current.grid_cell, cell.y * _responsive.current.grid_cell)


func cell_at(point: Vector2) -> Vector2i:
	var local := point - _responsive.current.grid_origin
	return Vector2i(floori(local.x / _responsive.current.grid_cell), floori(local.y / _responsive.current.grid_cell))


func point_in_grid(point: Vector2) -> bool:
	return _responsive.current.grid_rect.has_point(point)


func _cell_scale() -> float:
	## Taille d'une cellule par rapport à la grille d'origine (50 px).
	return _responsive.current.grid_cell / CELL


func _draw_links() -> void:
	if state == null:
		return
	var occupied := state.grid.occupied_cells()
	var cell_scale := _cell_scale()
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			if occupied.has(cell):
				continue
			var code := 0
			if occupied.has(cell + Vector2i.RIGHT):
				code += 1
			if occupied.has(cell + Vector2i.UP):
				code += 2
			if occupied.has(cell + Vector2i.LEFT):
				code += 4
			if occupied.has(cell + Vector2i.DOWN):
				code += 8
			if code <= 2 or code == 4 or code == 8:
				continue
			var frame := code - 3
			if code == 9 and occupied.has(cell + Vector2i.RIGHT) and occupied.has(cell + Vector2i.DOWN):
				frame = 5
			elif code == 12 and occupied.has(cell + Vector2i.LEFT) and occupied.has(cell + Vector2i.DOWN):
				frame = 1
			var texture := HangarAssets.texture(53, frame)
			if texture == null:
				continue
			var center := cell_center(cell)
			var size := HangarAssets.display_size(texture)
			draw_set_transform(center, 0.0, Vector2.ONE * cell_scale)
			draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
				Color(1, 1, 1, 0.70))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_stock_panel(canvas) -> void:
	## Panneau de stock HD : en-tête, compteur et séparation, peint sous les
	## modules dans la couche découpée. Le cadre pixelisé `defaultAcceptor` du
	## SWF est masqué par HangarScreen.
	canvas.draw_style_box(_panel_style(HUD_FILL, HUD_BORDER), _responsive.current.stock_panel_rect)
	canvas.draw_line(Vector2(_responsive.current.stock_panel_rect.position.x + 10, 47),
		Vector2(_responsive.current.stock_panel_rect.end.x - 10, 47),
		_hud_tint(HUD_BORDER, 0.28), 1.0, true)
	var box := _responsive.current.stock_panel_rect
	canvas.draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), HUD_ACCENT)
	var font_asset := HangarAssets.font()
	canvas.draw_string(font_asset, Vector2(_responsive.current.stock_panel_rect.position.x + 10, 41),
		_t("UI_HANGAR_STOCK"), HORIZONTAL_ALIGNMENT_LEFT,
		_responsive.current.stock_panel_rect.size.x - 48.0, 11, HUD_ACCENT)
	var count := state.get_store_modules().size() if state != null else 0
	var badge := Rect2(_responsive.current.stock_panel_rect.end.x - 40, 26, 30, 16)
	canvas.draw_style_box(_panel_style(_hud_tint(HUD_ACCENT, 0.12),
		_hud_tint(HUD_ACCENT, 0.35)), badge)
	canvas.draw_string(font_asset, Vector2(badge.position.x, badge.position.y + 12),
		str(count), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 9, HUD_ACCENT)
	if count == 0:
		canvas.draw_string(font_asset, Vector2(_responsive.current.stock_panel_rect.position.x, 210),
			_t("UI_HANGAR_NO_MODULE"), HORIZONTAL_ALIGNMENT_CENTER, _responsive.current.stock_panel_rect.size.x,
			9, _hud_tint(HUD_MUTED, 0.8))


func _draw_store_module(module: ShipModule, center: Vector2, canvas: CanvasItem,
		art_scale: float, side: float) -> void:
	HangarAssets.draw_thumbnail(canvas, center, module_layers_for(module), art_scale, side)


func _paint_store_level_badge(canvas: CanvasItem, rect: Rect2, text: String,
		font_size: int) -> void:
	## Point unique du dessin de la pastille : voile translucide, liseré et
	## numéro centré verticalement sur la hauteur de la police.
	var font_asset := HangarAssets.font()
	canvas.draw_style_box(_panel_style(STORE_LEVEL_BADGE_FILL,
		_hud_tint(HUD_ACCENT, STORE_LEVEL_BADGE_BORDER_ALPHA)), rect)
	var ascent := font_asset.get_ascent(font_size)
	var descent := font_asset.get_descent(font_size)
	var baseline := rect.position.y + (rect.size.y - (ascent + descent)) * 0.5 + ascent
	canvas.draw_string(font_asset, Vector2(rect.position.x, baseline), text,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, HUD_ACCENT)


func _draw_ship_aura() -> void:
	## Animation légère du vaisseau : les réacteurs respirent (halo et anneau
	## cyan dont l'opacité suit une onde lente). Nulle à l'instant 0 et en
	## mode rendu : les captures de référence restent identiques.
	if state == null or time_frozen:
		return
	var pulse := FX.pulse(flame_clock * SHIP_ANIM_SPEED)
	if pulse <= 0.001:
		return
	var scale_value := _cell_scale()
	for module_id in _engine_module_ids():
		var module := state.get_module(str(module_id))
		if module == null:
			continue
		var center := cell_center(module.cell)
		draw_circle(center, 24.0 * scale_value,
			Color(0.32, 0.86, 1.0, 0.07 * pulse), true, -1.0, true)
		draw_arc(center, (27.0 + 2.0 * pulse) * scale_value, 0.0, TAU, 20,
			Color(0.42, 0.92, 1.0, 0.26 * pulse), 1.5, true)


func _engine_module_ids() -> Array:
	## L'original ne pose que deux réacteurs aux extrémités de la rangée
	## inférieure. Ici, chaque module sans voisin directement en dessous en
	## reçoit un, pour que la rangée du bas soit équipée sur toute sa largeur.
	var candidates: Array = []
	for module in state.get_ship_modules():
		if state.grid.module_at(module.cell + Vector2i.DOWN).is_empty():
			candidates.append(module)
	var result: Array = []
	for module in candidates:
		result.append((module as ShipModule).id)
	return result


func set_render_mode(value: bool) -> void:
	## Captures reproductibles : le temps du hangar se fige, flamme comprise.
	time_frozen = value
	if time_frozen:
		flame_clock = 0.0
		_upgrade_fx_timer = 0.0
		_redraw_accum = 0.0
	queue_redraw()


func freeze_flame(frames: float) -> void:
	## Mode rendu : horloge arrêtée sur une frame précise de `engine.f.tl`.
	## Une capture peut ainsi viser une pose de pulsation sans temps qui court.
	time_frozen = true
	flame_clock = fposmod(frames, HangarAssets.FLAME_CYCLE) / 60.0
	queue_redraw()


func flame_frames() -> float:
	## Frame courante de la timeline, à 60 images par seconde (`MEngine.fps`).
	return fposmod(flame_clock * 60.0, HangarAssets.FLAME_CYCLE)


func flame_pose() -> Vector2:
	## Pose de la flamme : `x` = scaleX de la timeline `engine.f.tl` ; `y` =
	## centre de la flamme sur l'axe de poussée, par rapport au centre du
	## module. Toujours calculée depuis `flame_clock`, même figé, pour qu'une
	## capture puisse viser une frame précise.
	var scale_x := HangarAssets.flame_scale_x(flame_frames())
	return Vector2(scale_x, HangarAssets.flame_center_x(scale_x))


func is_frozen_at(frames: float) -> bool:
	## Vrai si le temps est arrêté sur cette frame de la flamme : le renderer
	## contrôle l'état réellement dessiné sans relire deux champs séparés.
	return time_frozen and is_equal_approx(flame_frames(),
		fposmod(frames, HangarAssets.FLAME_CYCLE))


func module_layers_for(module: ShipModule) -> Array:
	## Point unique du dessin : le châssis de base suit le niveau du vaisseau,
	## jamais le niveau propre du module.
	if state == null:
		return HangarAssets.mounted_layers(module, 1)
	return HangarAssets.mounted_layers(module, state.ship_level)


func _can_preview(module: ShipModule, cell: Vector2i) -> bool:
	if state == null or module == null:
		return false
	var occupant := state.find_ship_module_at(cell)
	if occupant != null and occupant.id != module.id:
		return bool(state.can_swap_modules(module.id, occupant.id).get("ok", false))
	var check := state.grid.can_place(cell, module.footprint, module.rotation,
		module.id, module.allowed_rotations)
	if not bool(check.get("ok", false)):
		return false
	for value in check.get("cells", []):
		if not state.cell_is_unlocked(value):
			return false
	return true


func range_radius(module: ShipModule) -> float:
	## Rayon affiché : la portée réelle du module à l'échelle de la grille
	## (une cellule = 50 px). Zéro pour un module sans portée.
	if module == null:
		return 0.0
	var range_value := float(module.stat("range", 0))
	if range_value <= 0.0:
		return 0.0
	return range_value * _cell_scale()


func _draw_highlight(center: Vector2, alpha: float, canvas: CanvasItem,
		frame_scale: float = 1.0) -> void:
	var texture := HangarAssets.texture(75, 0)
	if texture == null:
		canvas.draw_rect(Rect2(center - Vector2(27, 27) * frame_scale,
			Vector2(54, 54) * frame_scale),
			Color(0.36, 0.95, 0.68, alpha * 0.45), false, 2.0)
		return
	var size := HangarAssets.display_size(texture)
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * frame_scale)
	canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
		Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _farm_pulse_level() -> int:
	## Palier de pulsation du halo de la carte FAILLE (0 à 2), calculé depuis
	## l'horloge du hangar : l'animation s'arrête avec le mode rendu.
	var wave := 0.5 + 0.5 * sin(flame_clock * 3.0)
	return clampi(int(floor(wave * float(FARM_GLOW_ALPHAS.size()))), 0,
		FARM_GLOW_ALPHAS.size() - 1)


func _draw_farm_chip() -> void:
	## Carte d'entrée de la Faille : un mode de jeu à part (hors campagne), pas
	## un compteur. Or sur fond sombre, plus haute que les chips, halo pulsé et
	## icône de faille dédiée ; le liseré et le titre s'éclaircissent au survol.
	var rect := _responsive.current.farm_rect
	var hovered := _hover_key == "farm"
	var pulse := _farm_pulse_level()
	_draw_panel(rect.grow(3.0), _hud_tint(FARM_GLOW_COLOR,
		0.16 if hovered else float(FARM_GLOW_ALPHAS[pulse])), Color(0, 0, 0, 0))
	_draw_panel(rect.grow(1.5), _hud_tint(FARM_GLOW_COLOR,
		0.12 if hovered else float(FARM_GLOW_INNER_ALPHAS[pulse])), Color(0, 0, 0, 0))
	_draw_panel(rect, FARM_FILL_HOVER if hovered else FARM_FILL,
		FARM_BORDER_HOVER if hovered else FARM_BORDER)
	var canvas = _paint_canvas()
	canvas.draw_line(Vector2(rect.position.x + 10.0, rect.position.y + 30.0),
		Vector2(rect.end.x - 10.0, rect.position.y + 30.0),
		Color(1.0, 0.82, 0.5, 0.5 if hovered else 0.3), 1.0, true)
	_draw_hud_icon("rift", rect.position + Vector2(19.0, 17.0), 10.0,
		FARM_TITLE_COLOR_HOVER if hovered else FARM_ICON_COLOR)
	var farm_title := _t("UI_HANGAR_FARM_TITLE")
	var farm_title_width := rect.size.x - 34.0
	var farm_title_size := FARM_TITLE_SIZE
	var farm_title_font := HangarAssets.font()
	while farm_title_size > 9 and farm_title_font != null \
			and farm_title_font.get_string_size(farm_title, HORIZONTAL_ALIGNMENT_LEFT,
				-1, farm_title_size).x > farm_title_width:
		farm_title_size -= 1
	_hud_text(Vector2(rect.position.x + 33.0, rect.position.y + 22.0), farm_title,
		farm_title_size, FARM_TITLE_COLOR_HOVER if hovered else FARM_TITLE_COLOR,
		farm_title_width)
	_hud_text(Vector2(rect.position.x, rect.position.y + 46.0), _t("UI_HANGAR_FARM_SUBTITLE"),
		FARM_SUBTITLE_SIZE,
		FARM_SUBTITLE_COLOR_HOVER if hovered else FARM_SUBTITLE_COLOR,
		rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _chip_active(key: String) -> bool:
	return _hover_key == key or _pinned_tip_key == key


func _draw_hangar_resource_chip(rect: Rect2, icon: String, label: String,
		value: String, accent: Color, key: String, value_color: Color,
		alignment: int) -> void:
	## Compteur du haut agrandi : icône plus grande, libellé et valeur sur deux
	## lignes. Survolé ou cliqué (infobulle épinglée), le panneau s'éclaire et
	## s'entoure d'un halo pour montrer qu'il est la source de l'information.
	var active := _chip_active(key)
	if active:
		_draw_panel(rect.grow(2.0), _hud_tint(accent, 0.12), Color(0, 0, 0, 0))
		_draw_panel(rect.grow(1.0), _hud_tint(accent, 0.2), Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_RAISED if active else HUD_FILL_SOFT,
		accent if active else _hud_tint(accent, 0.32))
	var painter = _paint_canvas()
	painter.draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(2, rect.size.y - 2)), accent)
	_draw_hud_icon(icon, rect.position + Vector2(17.0, rect.size.y * 0.5), 9.0, accent)
	var text_x := rect.position.x + 30.0
	var text_width := rect.size.x - 34.0
	_hud_text(Vector2(text_x, rect.position.y + 15.0),
		_fit_text(label, text_width, 7), 7, _hud_tint(accent, 0.85), text_width)
	## Les grands nombres (cristaux, carburant) réduisent leur taille avant
	## d'être tronqués : la valeur reste lisible en entier.
	var value_size := 17
	var value_font := HangarAssets.font()
	if value_font != null:
		while value_size > 12 and value_font.get_string_size(value,
				HORIZONTAL_ALIGNMENT_LEFT, -1, value_size).x > text_width:
			value_size -= 1
	_hud_text(Vector2(text_x, rect.position.y + 34.0),
		_fit_text(value, text_width, value_size), value_size, value_color, text_width,
		alignment)


func ship_upgrade_caption() -> String:
	## Libellé explicite du bouton : le coût seul ne disait pas l'action.
	if state == null or state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		return ""
	return _t("UI_HANGAR_UPGRADE")


func ship_upgrade_label() -> String:
	## Le bouton porte l'information économique : coût du palier suivant,
	## MAX au dernier niveau.
	if state == null:
		return "+"
	if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		return _t("UI_HANGAR_MAX")
	var cost := state.ship_upgrade_cost()
	return "+%d" % cost


func ship_level_text() -> String:
	return _t("UI_HANGAR_LEVEL_SHORT") % maxi(1, state.ship_level if state != null else 1)


func module_badge_text(module: ShipModule) -> String:
	## Les modules fabriqués et à bouton sont hors de l'échelle standard : leur
	## niveau propre ne doit pas être confondu avec celui du vaisseau.
	if module == null:
		return ""
	if module.type_id == 50:
		return _t("UI_HANGAR_BADGE_CRAFTED")
	if ShipState.SPECIAL_MODULE_TYPES.has(module.type_id):
		return _t("UI_HANGAR_BADGE_SPECIAL")
	return _t("UI_HANGAR_LEVEL_SHORT") % module.level


func _draw_planet_chip() -> void:
	var planet_name := MapModel.generate_name(
		state.current_level.x * 17 + state.current_level.y * 1825 + 266226)
	if state.current_level.x > 0:
		planet_name += " (%d)" % (state.current_level.x + 1)
	_draw_panel(_responsive.current.top_planet_rect, HUD_FILL_DIM,
		_hud_tint(HUD_BORDER, 0.22))
	_draw_hud_icon("planet", _responsive.current.top_planet_rect.position + Vector2(11, 10), 5.5,
		HUD_ACCENT)
	_hud_text(Vector2(_responsive.current.top_planet_rect.position.x + 25, _responsive.current.top_planet_rect.position.y + 14),
		_fit_text(planet_name, _responsive.current.top_planet_rect.size.x - 33, 10), 10, HUD_MUTED,
		_responsive.current.top_planet_rect.size.x - 33)


func ship_stats_snapshot() -> Dictionary:
	## Analyse courante du vaisseau (mêmes règles que le combat).
	if state == null:
		return {}
	return SHIP_STATS.evaluate(SHIP_STATS.entries_for_ship(state), state.catalog)


func _draw_ship_summary(canvas) -> void:
	## Bandeau de synthèse sous « Aucun module sélectionné » : DPS, puissance,
	## résistance, bouclier, vitesse et autonomie de carburant. Deux rangées de
	## trois colonnes pour rester lisible en EN/FR/RU sans toucher au reste.
	var stats := ship_stats_snapshot()
	if stats.is_empty():
		return
	var right_edge := _responsive.current.description_rect.end.x - 12.0
	var columns := [20.0, 160.0, 300.0]
	var rows := [
		[
			[_t("UI_HANGAR_STAT_DPS"), "%.1f" % float(stats.get("dps", 0.0)), HUD_ACCENT],
			[_t("UI_HANGAR_STAT_POWER"), str(int(stats.get("power", 0))), HUD_TEXT],
			[_t("UI_HANGAR_STAT_RESIST"), str(int(stats.get("resistance", 0))), HUD_TEXT],
		],
		[
			[_t("UI_HANGAR_STAT_SHIELD"), str(int(stats.get("shield", 0))), HUD_ACCENT],
			[_t("UI_HANGAR_STAT_SPEED"), "%d%%" % int(stats.get("speedPercent", 100)), HUD_TEXT],
			[_t("UI_HANGAR_STAT_ENDURANCE"), "%ds" % int(ceil(float(stats.get("fuelEndurance", 0.0)))), HUD_TEXT],
		],
	]
	var font_asset := HangarAssets.font()
	for row_index in range(rows.size()):
		var baseline := 432.0 + row_index * 16.0
		var row: Array = rows[row_index]
		for col_index in range(row.size()):
			var x := float(columns[col_index])
			var col_right := float(columns[col_index + 1]) - 6.0 if col_index < 2 else right_edge
			var label_text := str(row[col_index][0])
			var value_text := str(row[col_index][1])
			_hud_text(Vector2(x, baseline), label_text, 8, _hud_tint(HUD_MUTED, 0.95),
				maxf(16.0, col_right - x))
			var label_width := font_asset.get_string_size(label_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var value_x := x + label_width + 5.0
			_hud_text(Vector2(value_x, baseline), value_text, 10,
				row[col_index][2] as Color, maxf(16.0, col_right - value_x))


func _drag_preview_hint() -> Dictionary:
	## Aperçu avant/après pendant un glissement sur la grille. Retourne un
	## texte vide hors glissement ou si les statistiques ne changent pas.
	if state == null or drag_id.is_empty() or not point_in_grid(drag_position):
		return {"text": "", "error": false, "status": false}
	var module := state.get_module(drag_id)
	if module == null:
		return {"text": "", "error": false, "status": false}
	var target := cell_at(drag_position)
	if not _can_preview(module, target):
		return {"text": _t("UI_HANGAR_FORBIDDEN_CELL"), "error": true, "status": true}
	var before := ship_stats_snapshot()
	var entries := SHIP_STATS.preview_placement(state, drag_id, target)
	var after := SHIP_STATS.evaluate(entries, state.catalog)
	var text := SHIP_STATS.format_delta(before, after, 3)
	return {"text": text, "error": false, "status": not text.is_empty()}


func _synergy_hint(module: ShipModule) -> Dictionary:
	## Première synergie active qui concerne le module, pour la ligne basse.
	if state == null:
		return {}
	var stats := ship_stats_snapshot()
	var active: Array = []
	if module != null and module.location == "ship":
		active = SHIP_STATS.active_for_module(stats, module.id)
	elif module == null:
		active = stats.get("synergies", [])
	if active.is_empty():
		return {}
	var synergy: Dictionary = active[0]
	var name := _t(str(synergy.get("nameKey", "")))
	var desc := _t(str(synergy.get("descKey", "")))
	return {"text": _t("UI_HANGAR_SYNERGY_STATUS") % [name, desc],
		"error": false, "status": true}


func _recommendation_hint() -> Dictionary:
	if state == null:
		return {}
	var advice := SHIP_STATS.recommendation(ship_stats_snapshot())
	if advice.is_empty():
		return {}
	var text := _t(str(advice.get("key", "")))
	if text.is_empty():
		return {}
	return {"text": text, "error": false, "status": true}


func _install_preview_key(module: ShipModule, target: Vector2i) -> String:
	var parts := PackedStringArray([module.id, str(module.level), str(target.x),
		str(target.y), str(state.ship_level), str(state.modules.size())])
	for entry in state.get_ship_modules():
		var ship_module := entry as ShipModule
		if ship_module != null:
			parts.append("%s:%d:%d:%d:%d" % [ship_module.id, ship_module.level,
				ship_module.cell.x, ship_module.cell.y, ship_module.rotation])
	return "|".join(parts)


func _draw_sell_target(module: ShipModule, quote: Dictionary) -> void:
	## Même cible qu'avant (glisser-déposer ou clic) : elle reste visible à
	## vide, annonce le montant exact et passe au vert pendant le survol du
	## glissement. Un module vital ou premium affiche BLOQUÉ.
	var can_sell := module != null and bool(quote.get("ok", false))
	var dropping := not drag_id.is_empty() and _responsive.current.sell_rect.has_point(drag_position)
	var hovered := _hover_key == "sell"
	var fill := Color(0.09, 0.16, 0.2, 0.92)
	var border := _hud_tint(HUD_MUTED, 0.35)
	var text_color := Color(0.62, 0.72, 0.76, 0.85)
	var label := _t("UI_HANGAR_SELL")
	if can_sell:
		var active := dropping or hovered
		fill = Color(0.06, 0.26, 0.19, 0.96) if active else Color(0.05, 0.18, 0.15, 0.9)
		border = HUD_ACCENT if active else _hud_tint(HUD_ACCENT, 0.55)
		text_color = HUD_ACCENT
		label = (_t("UI_HANGAR_RELEASE_REFUND") if dropping else _t("UI_HANGAR_SELL_REFUND")) \
			% int(quote.get("refund", 0))
	elif module != null:
		fill = Color(0.22, 0.08, 0.08, 0.9)
		border = _hud_tint(HUD_DANGER, 0.6)
		text_color = HUD_DANGER
		label = _t("UI_HANGAR_BLOCKED")
	if can_sell and hovered:
		_draw_panel(_responsive.current.sell_rect.grow(2.0), _hud_tint(HUD_ACCENT, 0.1),
			Color(0, 0, 0, 0))
	_draw_panel(_responsive.current.sell_rect, fill, border)
	_hud_text(Vector2(_responsive.current.sell_rect.position.x, _responsive.current.sell_rect.position.y + 15), label, 9,
		text_color, _responsive.current.sell_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_containers() -> void:
	if state == null or state.containers.is_empty():
		return
	var hovered := _hover_key == "containers"
	_draw_panel(_responsive.current.container_rect, HUD_FILL_RAISED if hovered else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if hovered else HUD_BORDER)
	_draw_hud_icon("capacity", _responsive.current.container_rect.position + Vector2(13, 12), 5.5,
		HUD_ACCENT)
	_hud_text(Vector2(_responsive.current.container_rect.position.x + 24, _responsive.current.container_rect.position.y + 16),
		_t("UI_HANGAR_CONTAINERS") % state.containers.size(), 8, HUD_TEXT,
		_responsive.current.container_rect.size.x - 30)


func _draw_config_button() -> void:
	## Bouton discret dans l'espace libre : contour et texte seuls au repos pour
	## ne pas alourdir le rendu de référence du hangar.
	if state == null:
		return
	var rect := CONFIG_BUTTON_RECT
	var active := _hover_key == "configs" or _configs_open
	if active:
		_draw_panel(rect.grow(1.0), _hud_tint(HUD_ACCENT, 0.14), Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_SOFT if active else Color(0, 0, 0, 0),
		HUD_BORDER_BRIGHT if active else HUD_BORDER)
	_hud_text(Vector2(rect.position.x, rect.position.y + 15),
		_fit_text(_t("UI_CONFIG_BUTTON"), rect.size.x - 6.0, 7), 7,
		HUD_ACCENT if active else HUD_GOLD, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func configs_open() -> bool:
	return _configs_open


func config_button_rect() -> Rect2:
	return CONFIG_BUTTON_RECT


func config_close_rect() -> Rect2:
	return Rect2(CONFIG_PANEL_RECT.end.x - 58.0, CONFIG_PANEL_RECT.position.y + 8.0,
		46.0, 20.0)


func _config_slot_rect(index: int) -> Rect2:
	return Rect2(CONFIG_PANEL_RECT.position.x + 10.0,
		CONFIG_PANEL_RECT.position.y + 30.0 + float(index) * 62.0,
		CONFIG_PANEL_RECT.size.x - 20.0, 58.0)


func config_action_rect(slot: int, action: String) -> Rect2:
	## Rectangles cliquables d'un emplacement, exposés aux tests d'interaction.
	if slot < 0 or slot >= SHIP_CONFIGS.SLOT_COUNT:
		return Rect2()
	var row := _config_slot_rect(slot)
	if action == "save":
		return Rect2(row.end.x - 172.0, row.position.y + 18.0, 52.0, 22.0)
	if action == "load":
		return Rect2(row.end.x - 116.0, row.position.y + 18.0, 52.0, 22.0)
	if action == "a":
		return Rect2(row.end.x - 60.0, row.position.y + 18.0, 24.0, 22.0)
	if action == "b":
		return Rect2(row.end.x - 32.0, row.position.y + 18.0, 24.0, 22.0)
	return Rect2()


func _draw_lab_flash() -> void:
	## Bordure verte temporaire du bouton atelier après une fabrication.
	if _lab_flash_timer <= 0.0 or not lab_visible():
		return
	var alpha := clampf(_lab_flash_timer / LAB_FLASH_DURATION, 0.0, 1.0)
	draw_rect(_responsive.current.lab_rect, Color(0.36, 0.95, 0.72, 0.18 * alpha), true, -1.0, true)
	draw_rect(_responsive.current.lab_rect.grow(2.0), Color(0.36, 0.95, 0.72, 0.45 + 0.45 * alpha),
		false, 2.0, true)


func _draw_flash() -> void:
	## Garde l'effet de flash pour les cellules endommagées
	if _flash_timer <= 0.0:
		return
	var alpha := clampf(_flash_timer / 1.1, 0.0, 1.0) * 0.7
	var cell_scale := _cell_scale()
	for value in _flash_cells:
		var cell: Vector2i = value
		draw_rect(Rect2(cell_center(cell) - Vector2(24, 24) * cell_scale,
			Vector2(48, 48) * cell_scale),
			Color(1.0, 0.22, 0.18, alpha), false, 2.0)


func _chip_at(position: Vector2) -> String:
	## Compteurs du haut dont le clic ouvre l'infobulle : le bouton + reste hors
	## de la zone du vaisseau pour garder l'amélioration séparée de l'info.
	var current = _responsive.current
	if current.top_fuel_rect.has_point(position):
		return "fuel"
	if current.top_capacity_rect.has_point(position):
		return "capacity"
	if current.top_modules_rect.has_point(position):
		return "modules"
	if current.ship_level_click_rect.has_point(position):
		return "ship_level"
	if current.crystal_rect.has_point(position):
		return "crystals"
	return ""


func _pinned_tooltip_rect() -> Rect2:
	if _pinned_tip_key.is_empty() or state == null:
		return Rect2()
	var tip := TOOLTIPS.get_tip(_pinned_tip_key)
	var anchor := _hover_rect(_pinned_tip_key)
	if tip.is_empty() or anchor.size.x <= 0.0:
		return Rect2()
	return UX_KIT.tooltip_rect(anchor, tip, _responsive.stage_size)


# --- Styles et textes (HUD HD) ---------------------------------------------

func module_hp_text(module: ShipModule) -> String:
	## Valeur affichée dans la fiche : PV propres du module, sans bonus du
	## vaisseau (le niveau du vaisseau ne change que le châssis de base).
	if module == null or state == null:
		return ""
	return str(int(module.stat("HP", 0)))


func _cancel_drag() -> void:
	press_id = ""
	drag_id = ""
	_key_move_id = ""
	_configs_down = false
	_configs_press = ""
	_launch_down = false
	_map_down = false
	_shop_down = false
	_settings_down = false
	_lab_down = false
	_ship_upgrade_down = false
	_sell_down = false
	_farm_down = false
	_container_down = false
	_chip_down = ""
	_pinned_tip_key = ""
	queue_redraw()


func _can_sell_selected() -> bool:
	if state == null or selected_id.is_empty():
		return false
	return bool(state.sell_preview(selected_id).get("ok", false))


func _flash_result(module: ShipModule, reason: String, target: Vector2i = Vector2i(-1, -1)) -> void:
	_status_message = reason
	_status_error = true
	_status_timer = 4.0
	_flash_cells.clear()
	var cell := target if state != null and state.grid.in_bounds(target) else module.cell
	_flash_cells.append(cell)
	_flash_timer = 1.1
	queue_redraw()


func _visible_store_modules() -> Array:
	var result: Array = []
	if state == null:
		return result
	for module in state.get_store_modules():
		if module.id != drag_id:
			result.append(module)
	return result


func _store_bottom() -> float:
	if state != null and not state.containers.is_empty():
		return _responsive.current.container_rect.position.y - STORE_ART_MAX_HALF - STORE_CONTAINER_GAP
	return _responsive.current.store_bottom_y


func _store_spacing(count: int) -> float:
	var rows := maxi(1, int(ceil(float(count) / float(STORE_COLUMNS))))
	if rows <= 1:
		return 50.0
	return minf(50.0, (_store_bottom() - _responsive.current.store_top_y) / float(rows - 1))


func _mouse_entered() -> void:
	mouse_inside = true


func _mouse_exited() -> void:
	mouse_inside = false
	if not _focus_visible:
		_hover_key = ""
	if drag_id.is_empty():
		queue_redraw()


func _on_language_changed(_language: String) -> void:
	queue_redraw()


# --- Focus clavier, manette et déplacement au clavier -----------------------

func _focus_keys() -> Array:
	if state == null:
		return []
	var keys: Array = [
		"ship_upgrade", "fuel", "capacity", "modules", "ship_level", "crystals",
		"farm", "launch", "map", "shop", "settings",
	]
	if lab_visible():
		keys.append("craft")
	if not state.containers.is_empty():
		keys.append("containers")
	if selected_module() != null:
		keys.append("sell")
	for module in state.get_ship_modules():
		keys.append("module:" + module.id)
	for module in _visible_store_modules():
		keys.append("module:" + module.id)
	return keys


func _default_focus_key() -> String:
	if state == null:
		return ""
	if selected_module() != null:
		return "module:" + selected_id
	return "ship_upgrade"


func _sync_focus_hover() -> void:
	## Le focus clavier/manette est montré par l'anneau, pas par l'infobulle du
	## survol : aucune infobulle ne s'ouvre toute seule à l'ouverture du hangar.
	_hover_key = ""


func _set_focus_key(key: String) -> void:
	if key.is_empty():
		return
	_focus_key = key
	_focus_visible = true
	if key.begins_with("module:"):
		var module_id := key.substr(7)
		if state != null and state.get_module(module_id) != null:
			selected_id = module_id
			_status_message = ""
			_status_timer = 0.0
			_hover_key = ""
			Audio.play_sfx(3)
			queue_redraw()
		return
	_hover_key = ""
	Audio.play_sfx(3)
	queue_redraw()


func _first_valid_cell(module: ShipModule) -> Vector2i:
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			if _can_preview(module, cell):
				return cell
	if state != null and state.grid.in_bounds(module.cell):
		return module.cell
	return Vector2i.ZERO


func _move_key_cell(step: Vector2i) -> void:
	if _key_move_id.is_empty():
		return
	var target := _key_cell + step
	target.x = clampi(target.x, 0, ShipGrid.WIDTH - 1)
	target.y = clampi(target.y, 0, ShipGrid.HEIGHT - 1)
	_key_cell = target
	drag_position = cell_center(_key_cell)
	queue_redraw()


func _toggle_configs() -> void:
	if state == null:
		return
	if _configs_open:
		_close_configs()
		return
	_configs_open = true
	_configs_down = false
	_configs_press = ""
	_configs_status = ""
	_configs_status_error = false
	_pinned_tip_key = ""
	drag_id = ""
	press_id = ""
	Audio.play_sfx(2)
	queue_redraw()


func _close_configs() -> void:
	_configs_open = false
	_configs_down = false
	_configs_press = ""
	_configs_status = ""
	_configs_status_error = false
	if _hover_key.begins_with("configs"):
		_hover_key = ""
	queue_redraw()


func _config_display_name(slot: int) -> String:
	var stored := SHIP_CONFIGS.stored_name(state, slot) if state != null else ""
	return stored if not stored.is_empty() else _t("UI_CONFIG_DEFAULT_NAME") % (slot + 1)


func _set_config_error(message: String) -> void:
	_configs_status = message
	_configs_status_error = true
	Audio.play_sfx(20)


func _config_save(slot: int) -> void:
	if state == null:
		return
	# Un nom vide reste vide dans la sauvegarde : le nom par défaut est résolu
	# à l'affichage dans la langue active.
	var config_name := SHIP_CONFIGS.stored_name(state, slot)
	var result := SHIP_CONFIGS.save_slot(state, slot, config_name)
	if bool(result.get("ok", false)):
		_configs_status = _t("UI_CONFIG_SAVED") % (slot + 1)
		_configs_status_error = false
		state_changed.emit()
		Audio.play_sfx(19)
	else:
		_set_config_error(_t("UI_CONFIG_ERR_INVALID"))
	queue_redraw()


func _config_load(slot: int) -> void:
	if state == null:
		return
	if SHIP_CONFIGS.is_empty_slot(state, slot):
		_set_config_error(_t("UI_CONFIG_ERR_EMPTY"))
		queue_redraw()
		return
	var result := SHIP_CONFIGS.apply_slot(state, slot)
	if bool(result.get("ok", false)):
		_configs_status = _t("UI_CONFIG_LOADED") % (slot + 1)
		_configs_status_error = false
		selected_id = ""
		drag_id = ""
		press_id = ""
		_status_message = ""
		_status_timer = 0.0
		_pinned_tip_key = ""
		state_changed.emit()
		Audio.play_sfx(19)
	else:
		var code := str(result.get("code", ""))
		var message := _t("UI_CONFIG_ERR_INVALID")
		if code == "empty_slot":
			message = _t("UI_CONFIG_ERR_EMPTY")
		elif code == "missing_module":
			message = _t("UI_CONFIG_ERR_MISSING")
		_set_config_error(message)
	queue_redraw()


func _config_select_compare(slot: int, side: int) -> void:
	if state == null or slot < 0 or slot >= SHIP_CONFIGS.SLOT_COUNT:
		return
	if side == 0:
		if _configs_compare_b == slot:
			_configs_compare_b = _configs_compare_a
		_configs_compare_a = slot
	else:
		if _configs_compare_a == slot:
			_configs_compare_a = _configs_compare_b
		_configs_compare_b = slot
	Audio.play_sfx(2)
	queue_redraw()


func _key_cell_step(keycode: int) -> Vector2i:
	match keycode:
		KEY_LEFT:
			return Vector2i(-1, 0)
		KEY_RIGHT:
			return Vector2i(1, 0)
		KEY_UP:
			return Vector2i(0, -1)
		KEY_DOWN:
			return Vector2i(0, 1)
	return Vector2i.ZERO
