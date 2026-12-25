extends Node
## Tests d'intégration de la couche interactive du hangar.
##
## Ils passent par les mêmes gestionnaires que la souris et le tactile
## (`_begin_press` / `_move_pointer` / `_end_press`) sans dépendre du rendu.
## Le dernier cas clique sur LAUNCH et vérifie la route `game`.
## Lancer :
##   godot --headless --path . -- --verify-hangar-ui

const HANGAR_SCREEN := preload("res://scripts/hangar/hangar_screen.gd")
const ANDROID_SAFE_AREA := preload("res://scripts/ui/android_safe_area.gd")
const CONTAINER_POPUP := preload("res://scripts/hangar/container_popup.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const SHIP_CONFIGS := preload("res://scripts/ship/ship_configs.gd")

var _overlay: HangarOverlay
var _state: ShipState
var _checks := 0
var _failures := 0
var _cases: Array = []
var _current := ""


func _ready() -> void:
	_run()


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
		_cases.append({"case": _current, "label": label, "ok": false, "detail": detail})
		push_error("[HangarUI] %s : %s %s" % [_current, label, detail])


func _start(name: String) -> void:
	print("[SUITE] " + name)
	_current = name


func _drag(from: Vector2, to: Vector2) -> void:
	_overlay.call("_begin_press", from)
	_overlay.call("_move_pointer", to)
	_overlay.call("_end_press", to)


func _push_mouse_button(screen_position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = screen_position
	get_viewport().push_input(event, true)


func _push_mouse_motion(screen_position: Vector2, held: bool = false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = screen_position
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	get_viewport().push_input(event, true)


func _push_touch(index: int, screen_position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = screen_position
	event.pressed = pressed
	get_viewport().push_input(event, true)


func _push_touch_drag(index: int, screen_position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = screen_position
	get_viewport().push_input(event, true)


func _wait_game_steps(game: GameScreen, count: int) -> void:
	## Laisser la vraie boucle `_process` accumuler et exécuter des pas fixes,
	## sans appeler `controller.step()` depuis le test.
	var target := game.controller.state.time_frames + count
	var deadline := Time.get_ticks_msec() + 2000
	while game.controller != null and game.controller.state.time_frames < target \
			and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _run() -> void:
	var catalog := ModuleCatalog.new()
	_state = ShipState.create_default(catalog)
	_overlay = HangarOverlay.new()
	_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(_overlay)
	_overlay.set_state(_state, "")
	await get_tree().process_frame

	_start("analyse vaisseau, synergies et animations")
	var analysis_state := ShipState.create_default(catalog)
	var analysis_overlay := HangarOverlay.new()
	analysis_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(analysis_overlay)
	analysis_overlay.set_state(analysis_state, "")
	var base_eval: Dictionary = analysis_overlay.call("ship_stats_snapshot")
	var analysis_rifle: ShipModule = null
	for value in analysis_state.get_store_modules():
		if (value as ShipModule).type_id == 10:
			analysis_rifle = value as ShipModule
			break
	var analysis_store := analysis_state.get_store_modules()
	var rifle_store_index := analysis_store.find(analysis_rifle)
	var rifle_store_pos: Vector2 = analysis_overlay.call("_store_position",
		rifle_store_index, analysis_store.size())
	analysis_overlay.call("_begin_press", rifle_store_pos)
	var test_cell := Vector2i(3, 2)
	var test_cell_pos: Vector2 = analysis_overlay.call("cell_center", test_cell)
	analysis_overlay.call("_move_pointer", test_cell_pos)
	var placement_preview: Dictionary = analysis_overlay.call("_drag_preview_hint")
	_check("aperçu avant/après pendant le glissement",
		bool(placement_preview.get("status", false))
		and str(placement_preview.get("text", "")).contains("→")
		and not bool(placement_preview.get("error", true)), str(placement_preview))
	analysis_overlay.call("_end_press", test_cell_pos)
	var analysis_installed := analysis_state.get_module(analysis_rifle.id) if analysis_rifle != null else null
	_check("installation : module posé et animation verte",
		analysis_installed != null and analysis_installed.location == "ship" and analysis_installed.cell == test_cell
		and str(analysis_overlay.get("_action_fx_kind")) == "install"
		and analysis_overlay.get("_action_fx_cell") == test_cell
		and float(analysis_overlay.get("_action_fx_timer")) > 0.0)
	var after_eval: Dictionary = analysis_overlay.call("ship_stats_snapshot")
	_check("installation : DPS global mis à jour",
		float(after_eval.get("dps", 0.0)) > float(base_eval.get("dps", 0.0)),
		"%.2f -> %.2f" % [float(base_eval.get("dps", 0.0)), float(after_eval.get("dps", 0.0))])
	var fx_before := float(analysis_overlay.get("_action_fx_timer"))
	await get_tree().process_frame
	var fx_after := float(analysis_overlay.get("_action_fx_timer"))
	_check("animation d'installation : progression dans le temps",
		fx_before > 0.0 and fx_after <= fx_before and fx_after >= 0.0,
		"%.3f -> %.3f" % [fx_before, fx_after])
	var analysis_grabber: ShipModule = null
	for value in analysis_state.get_store_modules():
		if (value as ShipModule).type_id == 25:
			analysis_grabber = value as ShipModule
			break
	var grabber_store := analysis_state.get_store_modules()
	var grabber_index := grabber_store.find(analysis_grabber)
	analysis_overlay.call("_begin_press", analysis_overlay.call("_store_position",
		grabber_index, grabber_store.size()))
	analysis_overlay.call("_move_pointer", analysis_overlay.call("cell_center", Vector2i(0, 0)))
	var forbidden_preview: Dictionary = analysis_overlay.call("_drag_preview_hint")
	_check("case interdite : indication claire",
		bool(forbidden_preview.get("error", false))
		and str(forbidden_preview.get("text", "")) == DataStore.get_text("UI_HANGAR_FORBIDDEN_CELL"),
		str(forbidden_preview))
	analysis_overlay.call("_end_press", analysis_overlay.call("cell_center", Vector2i(0, 0)))
	_check("case interdite : installation refusée",
		analysis_grabber != null and analysis_state.get_module(analysis_grabber.id).location == "store")
	var second_rifle := analysis_state.add_module(10, 1, "store")
	if second_rifle != null:
		analysis_state.place_from_store(second_rifle.id, Vector2i(3, 3), 0)
	analysis_overlay.set_state(analysis_state, analysis_rifle.id)
	var synergy_stats: Dictionary = analysis_overlay.call("ship_stats_snapshot")
	var focused_active := false
	for entry in synergy_stats.get("synergies", []):
		if str((entry as Dictionary).get("id", "")) == "focused_fire":
			focused_active = true
	var synergy_hint: Dictionary = analysis_overlay.call("_synergy_hint",
		analysis_state.get_module(analysis_rifle.id))
	_check("synergie active affichée dans la fiche", focused_active
		and bool(synergy_hint.get("status", false))
		and str(synergy_hint.get("text", "")).contains(
			DataStore.get_text("UI_SYNERGY_FOCUSED_FIRE")), str(synergy_hint))
	analysis_overlay.set("selected_id", analysis_rifle.id)
	analysis_overlay.call("_remove_selected")
	_check("démontage : module au stock et animation ambre",
		analysis_state.get_module(analysis_rifle.id).location == "store"
		and str(analysis_overlay.get("_action_fx_kind")) == "remove"
		and float(analysis_overlay.get("_action_fx_timer")) > 0.0)
	analysis_overlay.queue_free()

	_start("HUD HD")
	var hud_stage := Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE))
	_check("fiche de description dans l'écran",
		hud_stage.encloses(HangarOverlay.DESCRIPTION_RECT))
	_check("panneau de stock dans l'écran",
		hud_stage.encloses(HangarOverlay.STOCK_PANEL_RECT))
	_check("cible VENDRE dans l'écran", hud_stage.encloses(HangarOverlay.SELL_RECT))
	_check("bouton conteneurs dans le panneau de stock",
		HangarOverlay.STOCK_PANEL_RECT.encloses(HangarOverlay.CONTAINER_RECT))
	_check("compteurs du haut agrandis dans l'écran",
		hud_stage.encloses(HangarOverlay.TOP_FUEL_RECT)
		and hud_stage.encloses(HangarOverlay.TOP_CAPACITY_RECT)
		and hud_stage.encloses(HangarOverlay.TOP_MODULES_RECT)
		and hud_stage.encloses(HangarOverlay.SHIP_LEVEL_RECT)
		and hud_stage.encloses(HangarOverlay.TOP_PLANET_RECT)
		and hud_stage.encloses(HangarOverlay.CRYSTAL_RECT)
		and HangarOverlay.TOP_FUEL_RECT.size.y >= 40.0
		and HangarOverlay.CRYSTAL_RECT.size.y >= 40.0
		and HangarOverlay.SHIP_LEVEL_RECT.size.y >= 40.0
		and HangarOverlay.TOP_PLANET_RECT.position.y >= HangarOverlay.TOP_FUEL_RECT.end.y)
	var chip_rects := {
		"fuel": HangarOverlay.TOP_FUEL_RECT,
		"capacity": HangarOverlay.TOP_CAPACITY_RECT,
		"modules": HangarOverlay.TOP_MODULES_RECT,
		"ship_level": HangarOverlay.SHIP_LEVEL_CLICK_RECT,
		"crystals": HangarOverlay.CRYSTAL_RECT,
	}
	var chip_failures: Array = []
	for chip_key in ["fuel", "capacity", "modules", "ship_level", "crystals"]:
		var chip_rect: Rect2 = chip_rects[chip_key]
		var chip_center := chip_rect.get_center()
		_overlay.call("_update_hover", chip_center)
		var chip_tip: Dictionary = HangarOverlay.TOOLTIPS.get_tip(chip_key)
		if str(_overlay.get("_hover_key")) != chip_key \
				or chip_tip.is_empty() \
				or str(chip_tip.get("use", "")).is_empty() \
				or str(chip_tip.get("when", "")).is_empty() \
				or str(chip_tip.get("gain", "")).is_empty():
			chip_failures.append("%s survol" % chip_key)
		_overlay.call("_begin_press", chip_center)
		_overlay.call("_end_press", chip_center)
		if str(_overlay.get("_pinned_tip_key")) != chip_key:
			chip_failures.append("%s ouverture" % chip_key)
		_overlay.call("_begin_press", chip_center)
		_overlay.call("_end_press", chip_center)
		if not str(_overlay.get("_pinned_tip_key")).is_empty():
			chip_failures.append("%s fermeture" % chip_key)
	var fuel_chip: Rect2 = chip_rects["fuel"]
	_overlay.call("_begin_press", fuel_chip.get_center())
	_overlay.call("_end_press", fuel_chip.get_center())
	var crystals_chip: Rect2 = chip_rects["crystals"]
	_overlay.call("_begin_press", crystals_chip.get_center())
	_overlay.call("_end_press", crystals_chip.get_center())
	if str(_overlay.get("_pinned_tip_key")) != "crystals":
		chip_failures.append("changement de compteur")
	var blank_point := Vector2(40, 470)
	_overlay.call("_begin_press", blank_point)
	_overlay.call("_end_press", blank_point)
	if not str(_overlay.get("_pinned_tip_key")).is_empty():
		chip_failures.append("fermeture au clic vide")
	# Un clic dans l'infobulle épinglée la referme sans traverser jusqu'à la
	# grille ni changer le module sélectionné.
	var ship_modules: Array = _state.get_ship_modules()
	if not ship_modules.is_empty():
		var selected_module: ShipModule = ship_modules[0]
		var module_point: Vector2 = _overlay.call("cell_center", selected_module.cell)
		_overlay.call("_begin_press", module_point)
		_overlay.call("_end_press", module_point)
		if str(_overlay.get("selected_id")) != selected_module.id:
			chip_failures.append("sélection module")
		_overlay.call("_begin_press", fuel_chip.get_center())
		_overlay.call("_end_press", fuel_chip.get_center())
		var fuel_tip_rect: Rect2 = HangarOverlay.UX_KIT.tooltip_rect(fuel_chip,
			HangarOverlay.TOOLTIPS.get_tip("fuel"), Vector2(App.STAGE_SIZE))
		if fuel_tip_rect.size.x <= 0.0 or not hud_stage.encloses(fuel_tip_rect):
			chip_failures.append("rectangle infobulle")
		_overlay.call("_begin_press", fuel_tip_rect.get_center())
		_overlay.call("_end_press", fuel_tip_rect.get_center())
		if not str(_overlay.get("_pinned_tip_key")).is_empty():
			chip_failures.append("fermeture infobulle")
		if str(_overlay.get("selected_id")) != selected_module.id:
			chip_failures.append("clic traversant l'infobulle")
	else:
		chip_failures.append("aucun module du vaisseau")
	_overlay.set("selected_id", "")
	_overlay.set("_pinned_tip_key", "")
	_check("compteurs du haut séparés, agrandis et cliquables",
		not HangarOverlay.TOP_FUEL_RECT.intersects(HangarOverlay.TOP_CAPACITY_RECT)
		and not HangarOverlay.TOP_CAPACITY_RECT.intersects(HangarOverlay.TOP_MODULES_RECT)
		and not HangarOverlay.TOP_MODULES_RECT.intersects(HangarOverlay.SHIP_LEVEL_RECT)
		and not HangarOverlay.SHIP_LEVEL_RECT.intersects(HangarOverlay.CRYSTAL_RECT)
		and not HangarOverlay.TOP_MODULES_RECT.intersects(HangarOverlay.CRYSTAL_RECT)
		and not HangarOverlay.TOP_FUEL_RECT.intersects(HangarOverlay.FARM_RECT)
		and chip_failures.is_empty(),
		str(chip_failures))
	_check("cible VENDRE sans recouvrement des commandes",
		not HangarOverlay.SELL_RECT.intersects(HangarOverlay.SETTINGS_RECT)
		and not HangarOverlay.SELL_RECT.intersects(HangarOverlay.SHOP_RECT)
		and not HangarOverlay.SELL_RECT.intersects(HangarOverlay.MAP_RECT)
		and not HangarOverlay.SELL_RECT.intersects(HangarOverlay.LAB_RECT)
		and not HangarOverlay.SELL_RECT.intersects(HangarOverlay.DESCRIPTION_RECT))
	_check("HUD hors de la grille",
		not HangarOverlay.DESCRIPTION_RECT.intersects(HangarOverlay.GRID_RECT)
		and not HangarOverlay.STOCK_PANEL_RECT.intersects(HangarOverlay.GRID_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.GRID_RECT))
	_check("carte FAILLE mise en avant",
		hud_stage.encloses(HangarOverlay.FARM_RECT)
		and HangarOverlay.FARM_RECT.size.y >= HangarOverlay.TOP_FUEL_RECT.size.y + 10.0
		and HangarOverlay.FARM_RECT.get_area() >= HangarOverlay.TOP_FUEL_RECT.get_area() * 1.5
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.STOCK_PANEL_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.STORE_HUD_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.TOP_FUEL_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.TOP_PLANET_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.DESCRIPTION_RECT),
		str(HangarOverlay.FARM_RECT))
	_check("en-tête du stock au-dessus de la première rangée",
		HangarOverlay.STORE_TOP_Y - HangarOverlay.STORE_ART_MAX_HALF >= 47.0)

	_start("rectangles propres à l'instance")
	var layout_probe := Control.new()
	var moved_shop := Control.new()
	moved_shop.name = "Shop"
	moved_shop.position = Vector2(40, 40)
	moved_shop.size = Vector2(60, 52)
	var moved_stock := Control.new()
	moved_stock.name = "StockPanel"
	moved_stock.position = Vector2(20, 60)
	moved_stock.size = Vector2(168, 343)
	var moved_grid := Control.new()
	moved_grid.name = "Grid"
	moved_grid.position = Vector2(300, 130)
	moved_grid.size = Vector2(60, 60)
	layout_probe.add_child(moved_shop)
	layout_probe.add_child(moved_stock)
	layout_probe.add_child(moved_grid)
	_overlay.call("sync_hud_layout", layout_probe)
	var isolated_overlay := HangarOverlay.new()
	add_child(isolated_overlay)
	_check("un layout de scène ne change que son overlay",
		_overlay.get("_shop_rect") == Rect2(40, 40, 60, 52)
		and _overlay.get("_store_hud_rect") == Rect2(12, 58, 180, 347)
		and _overlay.get("_store_top_y") == 112.0
		and _overlay.get("_store_bottom_y") == 368.0
		and isolated_overlay.get("_shop_rect") == HangarOverlay.SHOP_RECT
		and isolated_overlay.get("_store_hud_rect") == HangarOverlay.STORE_HUD_RECT
		and isolated_overlay.get("_store_top_y") == HangarOverlay.STORE_TOP_Y
		and HangarOverlay.SHOP_RECT == Rect2(623, 415, 60, 52)
		and HangarOverlay.STOCK_PANEL_RECT == Rect2(8, 20, 168, 343))
	var moved_clip := _overlay.get("_store_clip") as Control
	_check("le calque du stock suit un sync après _ready",
		moved_clip.position == Vector2(12, 58)
		and moved_clip.size == Vector2(180, 347))
	_check("la grille suit son nœud du layout",
		_overlay.get("_grid_origin") == Vector2(330, 160)
		and _overlay.get("_cell") == 60.0
		and _overlay.get("_grid_rect") == Rect2(300, 130, 540, 300)
		and _overlay.call("cell_center", Vector2i(1, 1)) == Vector2(390, 220)
		and isolated_overlay.get("_grid_origin") == HangarOverlay.GRID_ORIGIN
		and isolated_overlay.get("_cell") == HangarOverlay.CELL
		and isolated_overlay.get("_grid_rect") == HangarOverlay.GRID_RECT
		and HangarOverlay.GRID_RECT == Rect2(253, 85, 450, 250))
	isolated_overlay.queue_free()
	layout_probe.queue_free()
	var default_probe := Control.new()
	var default_shop := Control.new()
	default_shop.name = "Shop"
	default_shop.position = HangarOverlay.SHOP_RECT.position
	default_shop.size = HangarOverlay.SHOP_RECT.size
	var default_stock := Control.new()
	default_stock.name = "StockPanel"
	default_stock.position = HangarOverlay.STOCK_PANEL_RECT.position
	default_stock.size = HangarOverlay.STOCK_PANEL_RECT.size
	var default_grid := Control.new()
	default_grid.name = "Grid"
	default_grid.position = HangarOverlay.GRID_RECT.position
	default_grid.size = Vector2(HangarOverlay.CELL, HangarOverlay.CELL)
	default_probe.add_child(default_shop)
	default_probe.add_child(default_stock)
	default_probe.add_child(default_grid)
	_overlay.call("sync_hud_layout", default_probe)
	default_probe.queue_free()

	_start("cadrage responsive du hangar")
	var responsive_host := Control.new()
	responsive_host.size = Vector2(1600, 720)
	add_child(responsive_host)
	var responsive_screen: Control = HANGAR_SCREEN.new()
	responsive_screen.size = Vector2(1600, 720)
	responsive_host.add_child(responsive_screen)
	await get_tree().process_frame
	var responsive_stage := responsive_screen.get("_stage") as Control
	var responsive_overlay := responsive_screen.get("overlay") as HangarOverlay
	var phone_width := 1600.0 / (720.0 / 480.0)
	_check("téléphone 20:9 : le hangar remplit la largeur",
		responsive_stage != null and responsive_overlay != null
		and is_equal_approx(responsive_stage.size.x, phone_width)
		and is_equal_approx(responsive_stage.size.y, 480.0)
		and responsive_stage.scale.is_equal_approx(Vector2(1.5, 1.5))
		and responsive_stage.position.is_zero_approx(),
		"%s / %s" % [responsive_stage.size if responsive_stage != null else Vector2.ZERO,
			responsive_stage.scale if responsive_stage != null else Vector2.ZERO])
	var phone_cell := 0.0
	if responsive_overlay != null and responsive_stage != null:
		phone_cell = float(responsive_overlay.get("_cell"))
		var phone_grid: Rect2 = responsive_overlay.get("_grid_rect")
		## Attendus recalculés dans le test à partir des mesures d'art et des
		## rectangles de base, sans réutiliser les helpers du solveur.
		var side_over := 10.0 / 50.0
		var top_over := (48.68293 - 25.0) / 50.0
		var bottom_over := (51.76 - 25.0) / 50.0
		var expected_visual := Rect2(
			phone_grid.position - Vector2(side_over, top_over) * phone_cell,
			phone_grid.size + Vector2(side_over * 2.0,
				top_over + bottom_over) * phone_cell)
		var stage_rect := Rect2(Vector2.ZERO, responsive_stage.size)
		var extra := responsive_stage.size.x - 820.0
		var top_shift := extra * 0.5
		var expected_obstacles: Array[Rect2] = [
			HangarOverlay.STORE_HUD_RECT, HangarOverlay.STOCK_PANEL_RECT,
			HangarOverlay.CONTAINER_RECT, HangarOverlay.DESCRIPTION_RECT,
		]
		for base_rect in [HangarOverlay.SELL_RECT, HangarOverlay.SETTINGS_RECT,
				HangarOverlay.SHOP_RECT, HangarOverlay.MAP_RECT,
				HangarOverlay.LAB_RECT,
				HangarOverlay.LAUNCH_RECT]:
			expected_obstacles.append(Rect2(base_rect.position + Vector2(extra, 0.0),
				base_rect.size))
		expected_obstacles.append(HangarOverlay.FARM_RECT)
		for base_rect in [HangarOverlay.TOP_FUEL_RECT,
				HangarOverlay.TOP_CAPACITY_RECT, HangarOverlay.TOP_MODULES_RECT,
				HangarOverlay.SHIP_LEVEL_RECT, HangarOverlay.SHIP_UPGRADE_RECT,
				HangarOverlay.CRYSTAL_RECT]:
			expected_obstacles.append(Rect2(base_rect.position + Vector2(top_shift, 0.0),
				base_rect.size))
		var expected_planet := Rect2(
			Vector2(responsive_stage.size.x - 10.0 - HangarOverlay.TOP_PLANET_RECT.size.x,
				HangarOverlay.TOP_PLANET_RECT.position.y),
			HangarOverlay.TOP_PLANET_RECT.size)
		expected_obstacles.append(expected_planet)
		var phone_visual := responsive_overlay.ship_visual_rect()
		_check("téléphone 20:9 : vaisseau agrandi de plus de 10 %",
			phone_cell > HangarOverlay.CELL * 1.1, "cellule %.2f" % phone_cell)
		_check("téléphone 20:9 : vaisseau dans les bordures",
			stage_rect.encloses(expected_visual)
			and phone_visual.is_equal_approx(expected_visual),
			"%s / %s" % [phone_visual, expected_visual])
		var collision := false
		for obstacle in expected_obstacles:
			if expected_visual.grow(-0.01).intersects(obstacle):
				collision = true
				break
		_check("téléphone 20:9 : vaisseau sans chevauchement du HUD",
			not collision, str(expected_visual))
		var launch: Rect2 = responsive_overlay.get("_launch_rect")
		var shop_rect: Rect2 = responsive_overlay.get("_shop_rect")
		var farm_rect: Rect2 = responsive_overlay.get("_farm_rect")
		var planet: Rect2 = responsive_overlay.get("_top_planet_rect")
		_check("téléphone 20:9 : commandes au bord droit et planète dégagée",
			is_equal_approx(launch.end.x, responsive_stage.size.x - 18.0)
			and is_equal_approx(shop_rect.position.x,
				HangarOverlay.SHOP_RECT.position.x + extra)
			and farm_rect == HangarOverlay.FARM_RECT
			and planet.is_equal_approx(expected_planet)
			and not expected_visual.intersects(expected_planet),
			"%s / %s / %s / %s" % [launch, shop_rect, farm_rect, planet])
		var wide_state := ShipState.create_default(catalog)
		responsive_overlay.set_state(wide_state, "")
		## L'infobulle épinglée utilise la largeur réelle du stage : sur le
		## compteur de cristaux à droite, elle reste centrée sur son bouton au
		## lieu d'être ramenée vers le bord de l'ancien stage 820 x 480.
		responsive_overlay.set("_pinned_tip_key", "crystals")
		var crystal_anchor: Rect2 = responsive_overlay.call("_hover_rect", "crystals")
		var tip_stage := Vector2(responsive_stage.size)
		var expected_tip: Rect2 = HangarOverlay.UX_KIT.tooltip_rect(crystal_anchor,
			HangarOverlay.TOOLTIPS.get_tip("crystals"), tip_stage)
		var pinned_tip: Rect2 = responsive_overlay.call("_pinned_tooltip_rect")
		responsive_overlay.queue_redraw()
		await get_tree().process_frame
		var drawn_tip: Rect2 = responsive_overlay.get("_last_tooltip_rect")
		_check("téléphone 20:9 : infobulle centrée sur son bouton et dessinée au même endroit",
			pinned_tip == expected_tip and drawn_tip == pinned_tip
			and absf(pinned_tip.get_center().x - crystal_anchor.get_center().x) <= 0.01
			and pinned_tip.position.x >= 8.0
			and pinned_tip.end.x <= tip_stage.x - 8.0 + 0.01
			and pinned_tip.end.x > App.STAGE_SIZE.x - 8.0,
			"%s / %s / %s / %s" % [pinned_tip, drawn_tip, crystal_anchor, expected_tip])
		## Bouton près du bord droit : l'infobulle est bornée à 8 px du bord
		## réel du stage, alors qu'elle déborderait de l'ancien cadre 820.
		responsive_overlay.set("_pinned_tip_key", "launch")
		var launch_anchor: Rect2 = responsive_overlay.call("_hover_rect", "launch")
		var launch_expected: Rect2 = HangarOverlay.UX_KIT.tooltip_rect(launch_anchor,
			HangarOverlay.TOOLTIPS.get_tip("launch"), tip_stage)
		var launch_pinned: Rect2 = responsive_overlay.call("_pinned_tooltip_rect")
		responsive_overlay.queue_redraw()
		await get_tree().process_frame
		var launch_drawn: Rect2 = responsive_overlay.get("_last_tooltip_rect")
		_check("téléphone 20:9 : infobulle bornée au bord droit du stage",
			launch_pinned == launch_expected and launch_drawn == launch_pinned
			and is_equal_approx(launch_pinned.end.x, tip_stage.x - 8.0)
			and launch_pinned.get_center().x < launch_anchor.get_center().x - 1.0,
			"%s / %s / %s / %s" % [launch_pinned, launch_drawn, launch_anchor, launch_expected])
		responsive_overlay.set("_pinned_tip_key", "")
		var cabin := wide_state.find_ship_module_at(Vector2i(4, 2))
		var cabin_center := phone_grid.position + Vector2(4.5, 2.5) * phone_cell
		var click_position := cabin_center + Vector2(phone_cell * 0.62, 0.0)
		responsive_overlay.call("_begin_press", click_position)
		responsive_overlay.call("_end_press", click_position)
		var selected_ok: bool = cabin != null \
			and str(responsive_overlay.get("selected_id")) == cabin.id
		var store_source := responsive_overlay.call("_store_position", 0,
			wide_state.get_store_modules().size()) as Vector2
		var stock_miss := store_source + Vector2(0.0, -37.0)
		var stock_miss_ok: bool = str(
			responsive_overlay.call("_module_at", stock_miss)).is_empty()
		_check("téléphone 20:9 : clic vaisseau au rayon adapté, stock inchangé",
			selected_ok and stock_miss_ok,
			"%s / %s" % [responsive_overlay.get("selected_id"), stock_miss])
		var rifle := _store_module_in(wide_state, 10)
		var rifle_index := _store_index_in(wide_state, rifle.id) if rifle != null else 0
		var drag_source := responsive_overlay.call("_store_position", rifle_index,
			wide_state.get_store_modules().size()) as Vector2
		var drag_target := phone_grid.position + Vector2(3.5, 2.5) * phone_cell \
			+ Vector2(0.25, 0.25)
		responsive_overlay.call("_begin_press", drag_source)
		responsive_overlay.call("_move_pointer", drag_target)
		responsive_overlay.call("_end_press", drag_target)
		var dragged := wide_state.get_module(rifle.id) if rifle != null else null
		_check("téléphone 20:9 : glisser stock vers la grille agrandie",
			dragged != null and dragged.location == "ship"
			and dragged.cell == Vector2i(3, 2),
			str(dragged.cell) if dragged != null else "module absent")
	responsive_screen.size = Vector2(2160, 1080)
	responsive_screen.call("_layout_stage")
	var ratio_18_ok := false
	if responsive_overlay != null and responsive_stage != null:
		var cell_18 := float(responsive_overlay.get("_cell"))
		var grid_18: Rect2 = responsive_overlay.get("_grid_rect")
		var side_18 := 10.0 / 50.0
		var top_18 := (48.68293 - 25.0) / 50.0
		var bottom_18 := (51.76 - 25.0) / 50.0
		var visual_18 := Rect2(grid_18.position - Vector2(side_18, top_18) * cell_18,
			grid_18.size + Vector2(side_18 * 2.0, top_18 + bottom_18) * cell_18)
		var extra_18 := responsive_stage.size.x - 820.0
		var top_shift_18 := extra_18 * 0.5
		var planet_18 := Rect2(
			Vector2(responsive_stage.size.x - 10.0 - HangarOverlay.TOP_PLANET_RECT.size.x,
				HangarOverlay.TOP_PLANET_RECT.position.y),
			HangarOverlay.TOP_PLANET_RECT.size)
		var obstacles_18: Array[Rect2] = [HangarOverlay.STORE_HUD_RECT,
			HangarOverlay.STOCK_PANEL_RECT, HangarOverlay.DESCRIPTION_RECT,
			planet_18]
		for base_rect in [HangarOverlay.SELL_RECT, HangarOverlay.SETTINGS_RECT,
				HangarOverlay.SHOP_RECT, HangarOverlay.MAP_RECT,
				HangarOverlay.LAB_RECT,
				HangarOverlay.LAUNCH_RECT]:
			obstacles_18.append(Rect2(base_rect.position + Vector2(extra_18, 0.0),
				base_rect.size))
		obstacles_18.append(HangarOverlay.FARM_RECT)
		for base_rect in [HangarOverlay.TOP_FUEL_RECT,
				HangarOverlay.TOP_CAPACITY_RECT, HangarOverlay.TOP_MODULES_RECT,
				HangarOverlay.SHIP_LEVEL_RECT, HangarOverlay.SHIP_UPGRADE_RECT,
				HangarOverlay.CRYSTAL_RECT]:
			obstacles_18.append(Rect2(base_rect.position + Vector2(top_shift_18, 0.0),
				base_rect.size))
		var inside_18 := Rect2(Vector2.ZERO, responsive_stage.size).encloses(visual_18)
		var clear_18 := true
		for obstacle in obstacles_18:
			if visual_18.grow(-0.01).intersects(obstacle):
				clear_18 = false
				break
		ratio_18_ok = cell_18 > HangarOverlay.CELL and inside_18 and clear_18
	_check("téléphone 18:9 : grille agrandie sans chevauchement",
		ratio_18_ok,
		"cellule %.2f / %s" % [float(responsive_overlay.get("_cell")) if responsive_overlay != null else -1.0,
			responsive_stage.size if responsive_stage != null else Vector2.ZERO])
	responsive_screen.size = Vector2(1600, 900)
	responsive_screen.call("_layout_stage")
	var restored_16_9: bool = responsive_overlay != null \
		and responsive_overlay.get("_cell") == HangarOverlay.CELL \
		and responsive_overlay.get("_grid_rect") == HangarOverlay.GRID_RECT \
		and responsive_overlay.get("_launch_rect") == HangarOverlay.LAUNCH_RECT
	responsive_screen.size = Vector2(1180, 820)
	responsive_screen.call("_layout_stage")
	var restored_4_3: bool = responsive_overlay != null \
		and responsive_overlay.get("_cell") == HangarOverlay.CELL \
		and responsive_overlay.get("_grid_rect") == HangarOverlay.GRID_RECT \
		and responsive_stage != null and responsive_stage.size.is_equal_approx(Vector2(App.STAGE_SIZE))
	_check("retour 16:9 et tablette 4:3 : cadrage et grille d'origine",
		restored_16_9 and restored_4_3,
		"%s / %s" % [responsive_overlay.get("_cell") if responsive_overlay != null else -1,
			responsive_stage.size if responsive_stage != null else Vector2.ZERO])
	responsive_host.queue_free()
	await get_tree().process_frame
	# Mobile 21:9 (2520 x 1080) : même cadrage étendu, largeur logique 1120.
	var ultra_host := Control.new()
	ultra_host.size = Vector2(2520, 1080)
	add_child(ultra_host)
	var ultra_screen: Control = HANGAR_SCREEN.new()
	ultra_screen.size = Vector2(2520, 1080)
	ultra_host.add_child(ultra_screen)
	await get_tree().process_frame
	var ultra_stage := ultra_screen.get("_stage") as Control
	var ultra_overlay := ultra_screen.get("overlay") as HangarOverlay
	_check("téléphone 21:9 : le hangar remplit la largeur sans étirement",
		ultra_stage != null and ultra_overlay != null
		and is_equal_approx(ultra_stage.size.x, 2520.0 / 2.25)
		and is_equal_approx(ultra_stage.size.y, 480.0)
		and ultra_stage.scale.is_equal_approx(Vector2(2.25, 2.25)),
		"%s / %s" % [ultra_stage.size if ultra_stage != null else Vector2.ZERO,
			ultra_stage.scale if ultra_stage != null else Vector2.ZERO])
	if ultra_overlay != null and ultra_stage != null:
		var ultra_rect := Rect2(Vector2.ZERO, ultra_stage.size)
		var ultra_visual := ultra_overlay.ship_visual_rect()
		var ultra_launch: Rect2 = ultra_overlay.get("_launch_rect")
		var ultra_shop: Rect2 = ultra_overlay.get("_shop_rect")
		var ultra_planet: Rect2 = ultra_overlay.get("_top_planet_rect")
		_check("téléphone 21:9 : vaisseau agrandi, dans le cadre et dégagé du HUD",
			float(ultra_overlay.get("_cell")) > HangarOverlay.CELL * 1.1
			and ultra_rect.encloses(ultra_visual)
			and not ultra_visual.intersects(ultra_launch)
			and not ultra_visual.intersects(ultra_shop)
			and not ultra_visual.intersects(ultra_planet),
			"%s" % ultra_visual)
		_check("téléphone 21:9 : commandes et planète ancrées aux bords réels",
			is_equal_approx(ultra_launch.end.x, ultra_stage.size.x - 18.0)
			and is_equal_approx(ultra_shop.position.x,
				HangarOverlay.SHOP_RECT.position.x + (ultra_stage.size.x - 820.0))
			and is_equal_approx(ultra_planet.end.x, ultra_stage.size.x - 10.0),
			"%s / %s / %s" % [ultra_launch, ultra_shop, ultra_planet])
	ultra_host.queue_free()
	await get_tree().process_frame

	_start("zones sûres Android du hangar")
	var guard_1080 := roundf(1080.0 * ANDROID_SAFE_AREA.CORNER_GUARD_RATIO)
	var safe_full := ANDROID_SAFE_AREA.control_rect(Vector2(2400, 1080),
		Vector2(2400, 1080), Rect2i(0, 0, 2400, 1080), true)
	_check("coins arrondis : garde latérale sans encoche",
		is_equal_approx(safe_full.position.x, guard_1080)
		and is_equal_approx(safe_full.end.x, 2400.0 - guard_1080)
		and is_equal_approx(safe_full.position.y, 0.0)
		and is_equal_approx(safe_full.size.y, 1080.0),
		str(safe_full))
	var safe_notch_left := ANDROID_SAFE_AREA.control_rect(Vector2(2400, 1080),
		Vector2(2400, 1080), Rect2i(88, 0, 2400 - 88, 1080), true)
	_check("encoche gauche : zone sûre jusqu'à la garde droite",
		is_equal_approx(safe_notch_left.position.x, 88.0)
		and is_equal_approx(safe_notch_left.end.x, 2400.0 - guard_1080),
		str(safe_notch_left))
	var safe_notch_right := ANDROID_SAFE_AREA.control_rect(Vector2(2400, 1080),
		Vector2(2400, 1080), Rect2i(0, 0, 2400 - 88, 1080), true)
	_check("encoche droite : zone sûre après la garde gauche",
		is_equal_approx(safe_notch_right.position.x, guard_1080)
		and is_equal_approx(safe_notch_right.end.x, 2400.0 - 88.0),
		str(safe_notch_right))
	var safe_empty := ANDROID_SAFE_AREA.control_rect(Vector2(1600, 720),
		Vector2(1600, 720), Rect2i(), true)
	_check("zone sûre vide : repli plein écran",
		safe_empty == Rect2(0.0, 0.0, 1600.0, 720.0), str(safe_empty))
	var safe_tablet := ANDROID_SAFE_AREA.control_rect(Vector2(1180, 820),
		Vector2(1180, 820), Rect2i(0, 0, 1180, 820), false)
	_check("tablette 4:3 : aucune garde de coins",
		safe_tablet == Rect2(0.0, 0.0, 1180.0, 820.0), str(safe_tablet))
	var safe_host := Control.new()
	safe_host.size = Vector2(1600, 720)
	add_child(safe_host)
	var safe_screen: Control = HANGAR_SCREEN.new()
	safe_screen.size = Vector2(1600, 720)
	safe_host.add_child(safe_screen)
	await get_tree().process_frame
	var safe_stage := safe_screen.get("_stage") as Control
	var safe_overlay := safe_screen.get("overlay") as HangarOverlay
	var headless_safe := safe_screen.call("_safe_area_local", Rect2i(), true) as Rect2
	_check("hors Android : zone sûre plein écran, cadrage inchangé",
		safe_stage != null and safe_overlay != null
		and headless_safe.is_equal_approx(Rect2(0.0, 0.0, 1600.0, 720.0))
		and is_equal_approx(safe_stage.size.x, 1600.0 / 1.5)
		and safe_stage.scale.is_equal_approx(Vector2(1.5, 1.5))
		and safe_overlay.position.is_zero_approx()
		and safe_overlay.scale.is_equal_approx(Vector2.ONE),
		"%s / %s / %s" % [headless_safe,
			safe_stage.size if safe_stage != null else Vector2.ZERO,
			safe_overlay.position if safe_overlay != null else Vector2.ZERO])
	if safe_stage != null and safe_overlay != null:
		var safe_phone := ANDROID_SAFE_AREA.control_rect(Vector2(1600, 720),
			Vector2(1600, 720), Rect2i(60, 0, 1600 - 60, 720), true)
		safe_overlay.set_state(_state, "")
		safe_screen.call("_layout_overlay_in_safe_area", safe_stage.size, safe_phone)
		await get_tree().process_frame
		var phone_overlay_physical := Rect2(
			safe_stage.position + safe_overlay.position * safe_stage.scale,
			safe_overlay.size * safe_overlay.scale * safe_stage.scale)
		_check("téléphone 20:9 avec encoche : overlay dans la zone sûre, fond plein écran",
			safe_phone.grow(0.25).encloses(phone_overlay_physical)
			and is_equal_approx(safe_stage.size.x, 1600.0 / 1.5)
			and safe_stage.scale.is_equal_approx(Vector2(1.5, 1.5))
			and is_equal_approx(safe_overlay.position.x, safe_phone.position.x / 1.5)
			and is_equal_approx(safe_overlay.size.x, safe_phone.size.x / 1.5)
			and safe_overlay.scale.is_equal_approx(Vector2.ONE),
			"%s / %s" % [phone_overlay_physical, safe_phone])
		var safe_launch: Rect2 = safe_overlay.get("_launch_rect")
		var safe_launch_physical := Rect2(
			safe_stage.position + (safe_overlay.position
				+ safe_launch.position * safe_overlay.scale) * safe_stage.scale,
			safe_launch.size * safe_overlay.scale * safe_stage.scale)
		_check("téléphone 20:9 avec encoche : lancement hors de l'encoche",
			safe_phone.grow(0.25).encloses(safe_launch_physical)
			and safe_launch_physical.end.x <= safe_phone.end.x - 10.0,
			"%s / %s" % [safe_launch_physical, safe_phone])
		var launch_clicked := [false]
		safe_overlay.launch_requested.connect(func() -> void: launch_clicked[0] = true)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = safe_overlay.get_global_transform_with_canvas() \
			* safe_launch.get_center()
		get_viewport().push_input(click, true)
		var release := click.duplicate() as InputEventMouseButton
		release.pressed = false
		get_viewport().push_input(release, true)
		_check("téléphone 20:9 avec encoche : clic sur le lancement décalé",
			launch_clicked[0] and not bool(safe_overlay.get("_launch_down")),
			"centre=%s" % click.position)
	safe_host.queue_free()
	await get_tree().process_frame
	var safe_host_169 := Control.new()
	safe_host_169.size = Vector2(1920, 1080)
	add_child(safe_host_169)
	var safe_screen_169: Control = HANGAR_SCREEN.new()
	safe_screen_169.size = Vector2(1920, 1080)
	safe_host_169.add_child(safe_screen_169)
	await get_tree().process_frame
	var safe_stage_169 := safe_screen_169.get("_stage") as Control
	var safe_overlay_169 := safe_screen_169.get("overlay") as HangarOverlay
	if safe_stage_169 != null and safe_overlay_169 != null:
		var safe_169 := ANDROID_SAFE_AREA.control_rect(Vector2(1920, 1080),
			Vector2(1920, 1080), Rect2i(88, 0, 1920 - 88, 1080), true)
		safe_screen_169.call("_layout_overlay_in_safe_area", safe_stage_169.size, safe_169)
		var overlay_169 := Rect2(
			safe_stage_169.position + safe_overlay_169.position * safe_stage_169.scale,
			safe_overlay_169.size * safe_overlay_169.scale * safe_stage_169.scale)
		var launch_local_169: Rect2 = safe_overlay_169.get("_launch_rect")
		var launch_169_physical := Rect2(
			safe_stage_169.position + (safe_overlay_169.position
				+ launch_local_169.position * safe_overlay_169.scale) * safe_stage_169.scale,
			launch_local_169.size * safe_overlay_169.scale * safe_stage_169.scale)
		_check("écran 16:9 avec encoche : overlay réduit et centré dans la zone sûre",
			safe_169.grow(0.25).encloses(overlay_169)
			and safe_169.grow(0.25).encloses(launch_169_physical)
			and is_equal_approx(safe_overlay_169.scale.x, safe_overlay_169.scale.y)
			and safe_overlay_169.scale.x < 1.0
			and safe_stage_169.scale.x > safe_stage_169.scale.y,
			"%s / %s / %s" % [overlay_169, launch_169_physical, safe_overlay_169.scale])
		safe_screen_169.call("_layout_stage")
		_check("retour sans zone sûre : 16:9 d'origine restauré",
			safe_overlay_169.position.is_zero_approx()
			and safe_overlay_169.scale.is_equal_approx(Vector2.ONE)
			and safe_overlay_169.size.is_equal_approx(Vector2(App.STAGE_SIZE))
			and safe_overlay_169.get("_grid_rect") == HangarOverlay.GRID_RECT
			and safe_overlay_169.get("_launch_rect") == HangarOverlay.LAUNCH_RECT,
			"%s / %s" % [safe_overlay_169.position, safe_overlay_169.scale])
	safe_host_169.queue_free()

	_start("inventaire dans l'HUD")
	var layout_state := ShipState.create_demo(catalog)
	var layout_count := layout_state.get_store_modules().size()
	var layout_inside := layout_count == 4
	var layout_half := HangarOverlay.STORE_ART_HALF
	var visual_half := HangarOverlay.STORE_ART_MAX_HALF
	var visual_inside := true
	var visual_inset := true
	for count in [4, 12, 18, 24, 40]:
		for index in range(count):
			var center := _overlay.call("_store_position", index, count) as Vector2
			var bounds := Rect2(center - Vector2(layout_half, layout_half),
				Vector2(layout_half * 2.0, layout_half * 2.0))
			if not HangarOverlay.STORE_HUD_RECT.encloses(bounds):
				layout_inside = false
			var visual := Rect2(center - Vector2(visual_half, visual_half),
				Vector2(visual_half * 2.0, visual_half * 2.0))
			if not HangarOverlay.STORE_HUD_RECT.encloses(visual):
				visual_inside = false
			if visual.position.x < 6.0:
				visual_inset = false
	_check("modules du stock de 4 à 40 dans l'HUD (sprite 64)", layout_inside)
	_check("art du stock réduit, dans l'HUD et hors du bord gauche",
		visual_inside and visual_inset)
	var layout_overlay := HangarOverlay.new()
	layout_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(layout_overlay)
	layout_overlay.set_state(layout_state, "")
	var full_store_ok := true
	var frame_ok := true
	for has_containers in [false, true]:
		layout_state.containers.clear()
		if has_containers:
			layout_state.containers.append("test")
		var limit := HangarOverlay.STORE_HUD_RECT.end.y
		if has_containers:
			limit = HangarOverlay.CONTAINER_RECT.position.y
		for count in [18, 24, 40]:
			var scale := float(layout_overlay.call("store_art_scale", count))
			var spacing := float(layout_overlay.call("_store_spacing", count))
			var half := HangarOverlay.STORE_ART_HALF * scale
			var frame := float(layout_overlay.call("store_frame_scale", count))
			if 54.0 * frame > spacing - 0.5:
				frame_ok = false
			var previous_row_y := -1.0
			for index in range(count):
				var center := layout_overlay.call("_store_position", index, count) as Vector2
				if center.y + half > limit:
					full_store_ok = false
				if index % HangarOverlay.STORE_COLUMNS == 0:
					if previous_row_y >= 0.0 and center.y - previous_row_y < half * 2.0:
						full_store_ok = false
					previous_row_y = center.y
	layout_state.containers.clear()
	var dense_scale := float(layout_overlay.call("store_art_scale", 24))
	var normal_scale := float(layout_overlay.call("store_art_scale", 12))
	_check("stock plein : 18/24/40 modules sans chevauchement, dans le panneau",
		full_store_ok)
	_check("cadre de sélection du stock contenu entre les rangées", frame_ok)
	_check("art du stock réduit encore quand les rangées se resserrent",
		dense_scale < normal_scale
		and dense_scale >= HangarOverlay.STORE_MIN_ART_SCALE)
	var store_clip := layout_overlay.get("_store_clip") as Control
	var store_layer := layout_overlay.get("_store_layer") as Control
	_check("stock découpé au panneau de l'HUD", store_clip != null and store_layer != null
		and store_clip.clip_contents
		and store_clip.position == HangarOverlay.STORE_HUD_RECT.position
		and store_clip.size == HangarOverlay.STORE_HUD_RECT.size
		and store_layer.get_parent() == store_clip)
	var fourth: ShipModule = layout_state.get_store_modules()[3]
	var fourth_source := layout_overlay.call("_store_position", 3, layout_count) as Vector2
	var fourth_target := layout_overlay.call("cell_center", Vector2i(3, 4)) as Vector2
	layout_overlay.call("_begin_press", fourth_source)
	layout_overlay.call("_move_pointer", fourth_target)
	layout_overlay.call("_end_press", fourth_target)
	var fourth_moved := layout_state.get_module(fourth.id) if fourth != null else null
	_check("module de la deuxième ligne du stock déplaçable", fourth_moved != null
		and fourth_moved.location == "ship" and fourth_moved.cell == Vector2i(3, 4))
	layout_overlay.queue_free()

	_start("pastille de niveau du stock")
	var stock_badge_state := ShipState.create_demo(catalog)
	stock_badge_state.add_module(15, 12, "store")
	stock_badge_state.add_module(30, 3, "store")
	stock_badge_state.add_module(50, 38, "store", Vector2i(-1, -1), 0,
		{"R": 20, "G": 10, "B": 10})
	var stock_badge_overlay := HudSpy.new()
	stock_badge_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(stock_badge_overlay)
	stock_badge_overlay.set_state(stock_badge_state, "")
	stock_badge_overlay.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var stock_badge_scale_full := float(stock_badge_overlay.call("store_level_badge_scale", 12))
	var stock_badge_scale_dense := float(stock_badge_overlay.call("store_level_badge_scale", 40))
	var stock_badge_font_full := int(stock_badge_overlay.call("store_level_badge_font_size", 12))
	var stock_badge_font_dense := int(stock_badge_overlay.call("store_level_badge_font_size", 40))
	_check("pastille de niveau : voile translucide et réduction avec le stock dense",
		is_equal_approx(stock_badge_scale_full, 1.0) and stock_badge_scale_dense < stock_badge_scale_full
		and stock_badge_scale_dense >= HangarOverlay.STORE_LEVEL_BADGE_MIN_SCALE
		and stock_badge_font_full == HangarOverlay.STORE_LEVEL_BADGE_FONT_SIZE
		and stock_badge_font_dense < stock_badge_font_full
		and stock_badge_font_dense >= HangarOverlay.STORE_LEVEL_BADGE_MIN_FONT_SIZE
		and HangarOverlay.STORE_LEVEL_BADGE_FILL.a > 0.5
		and HangarOverlay.STORE_LEVEL_BADGE_FILL.a < 1.0
		and HangarOverlay.STORE_LEVEL_BADGE_BORDER_ALPHA > 0.2
		and HangarOverlay.STORE_LEVEL_BADGE_BORDER_ALPHA < 1.0,
		"%s / %s / %s / %s" % [stock_badge_scale_full, stock_badge_scale_dense, stock_badge_font_full, stock_badge_font_dense])
	var stock_badge_store := stock_badge_state.get_store_modules()
	var stock_badge_paint_ok := stock_badge_overlay.level_badges.size() == stock_badge_store.size() \
		and stock_badge_store.size() == 7
	var stock_badge_wide_ok := false
	if stock_badge_paint_ok:
		for stock_badge_index in range(stock_badge_store.size()):
			var stock_badge_module: ShipModule = stock_badge_store[stock_badge_index]
			var stock_badge_center := stock_badge_overlay.call("_store_position",
				stock_badge_index, stock_badge_store.size()) as Vector2
			var stock_badge_rect := stock_badge_overlay.call("store_level_badge_rect",
				stock_badge_center, stock_badge_store.size(), str(stock_badge_module.level)) as Rect2
			var stock_badge_found := false
			for stock_badge_entry in stock_badge_overlay.level_badges:
				if (stock_badge_entry["rect"] as Rect2) == stock_badge_rect \
						and str(stock_badge_entry["text"]) == str(stock_badge_module.level):
					stock_badge_found = true
					break
			if not stock_badge_found:
				stock_badge_paint_ok = false
			if stock_badge_module.level == 38:
				var stock_badge_single := stock_badge_overlay.call("store_level_badge_rect",
					stock_badge_center, stock_badge_store.size(), "8") as Rect2
				stock_badge_wide_ok = stock_badge_rect.size.x > stock_badge_single.size.x
	_check("pastille de niveau : niveau réel peint sur chaque module, largeur pour deux chiffres",
		stock_badge_paint_ok and stock_badge_wide_ok,
		"%s / large=%s" % [str(stock_badge_overlay.level_badges), str(stock_badge_wide_ok)])
	var stock_badges_inside := true
	var stock_badges_separate := true
	var stock_badge_rects_seen := 0
	for stock_badges_with_containers in [false, true]:
		stock_badge_state.containers.clear()
		if stock_badges_with_containers:
			stock_badge_state.containers.append("test")
		for stock_badge_count in [4, 12, 18, 24, 40]:
			var stock_badge_rects: Array = []
			for stock_badge_index in range(stock_badge_count):
				var stock_badge_center := stock_badge_overlay.call("_store_position",
					stock_badge_index, stock_badge_count) as Vector2
				var stock_badge_rect := stock_badge_overlay.call("store_level_badge_rect",
					stock_badge_center, stock_badge_count, "38") as Rect2
				stock_badge_rects.append(stock_badge_rect)
				stock_badge_rects_seen += 1
				if not HangarOverlay.STORE_HUD_RECT.encloses(stock_badge_rect):
					stock_badges_inside = false
				if not Rect2(stock_badge_center - Vector2(25, 25), Vector2(50, 50)).encloses(stock_badge_rect):
					stock_badges_inside = false
			for stock_badge_first in range(stock_badge_rects.size()):
				for stock_badge_second in range(stock_badge_first + 1, stock_badge_rects.size()):
					if (stock_badge_rects[stock_badge_first] as Rect2).intersects(
							stock_badge_rects[stock_badge_second] as Rect2):
						stock_badges_separate = false
	stock_badge_state.containers.clear()
	_check("pastille de niveau : dans la case et le panneau, sans chevauchement (4 à 40 modules)",
		stock_badges_inside and stock_badges_separate \
			and stock_badge_rects_seen == (4 + 12 + 18 + 24 + 40) * 2,
		"dedans=%s séparées=%s rects=%d" % [stock_badges_inside, stock_badges_separate, stock_badge_rects_seen])
	stock_badge_overlay.queue_free()

	_start("glisser stock vers grille")
	var rifle := _store_module(10)
	_check("riffle présent dans le stock", rifle != null)
	if rifle != null:
		var source := _overlay.call("_store_position", 0, _state.get_store_modules().size()) as Vector2
		_drag(source, _overlay.call("cell_center", Vector2i(3, 2)))
		var moved := _state.get_module(rifle.id)
		_check("riffle installé", moved != null and moved.location == "ship")
		_check("case cible", moved != null and moved.cell == Vector2i(3, 2),
			str(moved.cell) if moved != null else "module absent")
		_check("compteur vaisseau", _state.get_ship_modules().size() == 4)

	_start("refus d'une case verrouillée")
	if rifle != null:
		_drag(_overlay.call("cell_center", Vector2i(3, 2)),
			_overlay.call("cell_center", Vector2i(0, 0)))
		var refused := _state.get_module(rifle.id)
		_check("module non déplacé", refused != null and refused.cell == Vector2i(3, 2))
		_check("retour visuel d'erreur", not (_overlay.get("_flash_cells") as Array).is_empty())
		_check("message d'erreur", not str(_overlay.get("_status_message")).is_empty())

	_start("retour au stock")
	if rifle != null:
		var stock_return := _overlay.call("_store_position", 0,
			_state.get_store_modules().size()) as Vector2
		_drag(_overlay.call("cell_center", Vector2i(3, 2)), stock_return)
		var stored := _state.get_module(rifle.id)
		_check("riffle revenu au stock", stored != null and stored.location == "store")
		_check("compteur vaisseau après retrait", _state.get_ship_modules().size() == 3)

	_start("refus de remplacer la cabine")
	var grabber := _store_module(25)
	_check("grabber présent pour le refus", grabber != null)
	if grabber != null:
		var index := _store_index(grabber.id)
		var source := _overlay.call("_store_position", index, _state.get_store_modules().size()) as Vector2
		_drag(source, _overlay.call("cell_center", Vector2i(4, 2)))
		var still := _state.get_module(grabber.id)
		_check("grabber non installé", still != null and still.location == "store")
		_check("refus pour la cabine",
			str(_overlay.get("_status_message")) == DataStore.get_text("UI_SHOP_ERR_NO_CABIN"),
			str(_overlay.get("_status_message")))
		_check("flash sur la case cible",
			(_overlay.get("_flash_cells") as Array) == [Vector2i(4, 2)],
			str(_overlay.get("_flash_cells")))

	_start("sélection et module obligatoire")
	_overlay.call("_begin_press", _overlay.call("cell_center", Vector2i(4, 2)))
	_overlay.call("_end_press", _overlay.call("cell_center", Vector2i(4, 2)))
	var cabin := _state.get_module(str(_overlay.get("selected_id")))
	_check("cabine sélectionnée", cabin != null and cabin.type_id == 0)
	_overlay.call("_remove_selected")
	var cabin_after := _state.get_module(cabin.id) if cabin != null else null
	_check("cabine conservée sur le vaisseau", cabin_after != null and cabin_after.location == "ship")
	if cabin_after != null:
		_check("cabine toujours en (4,2)", cabin_after.cell == Vector2i(4, 2))

	_start("glisser un module installé")
	if rifle != null:
		var rifle_now := _state.get_module(rifle.id)
		_check("riffle dans le stock avant déplacement", rifle_now != null and rifle_now.location == "store")
		var source_again := _overlay.call("_store_position", _store_index(rifle.id),
			_state.get_store_modules().size()) as Vector2
		_drag(source_again, _overlay.call("cell_center", Vector2i(5, 2)))
		var installed := _state.get_module(rifle.id)
		_check("riffle installé en (5,2)", installed != null and installed.cell == Vector2i(5, 2))
		if installed != null:
			_drag(_overlay.call("cell_center", Vector2i(5, 2)),
				_overlay.call("cell_center", Vector2i(3, 2)))
			var moved_again := _state.get_module(rifle.id)
			_check("riffle déplacé en (3,2)", moved_again != null and moved_again.cell == Vector2i(3, 2))

	_start("échange entre deux modules placés")
	var swap_events: Array = []
	_overlay.state_changed.connect(func() -> void: swap_events.append(true))
	_check("modules présents pour l'échange placé", rifle != null and grabber != null)
	if rifle != null and grabber != null:
		var swap_target := _state.find_ship_module_at(Vector2i(4, 3))
		_check("cible installée pour l'échange", swap_target != null)
		_check("aperçu échange placé accepté",
			bool(_overlay.call("_can_preview", rifle, Vector2i(4, 3))))
		_check("aperçu échange cabine refusé",
			not bool(_overlay.call("_can_preview", grabber, Vector2i(4, 2))))
		_drag(_overlay.call("cell_center", Vector2i(3, 2)),
			_overlay.call("cell_center", Vector2i(4, 3)))
		var swapped_rifle := _state.get_module(rifle.id)
		var swapped_target := _state.get_module(swap_target.id) if swap_target != null else null
		_check("rifle échangé sur la case cible", swapped_rifle != null
			and swapped_rifle.cell == Vector2i(4, 3), str(swapped_rifle.cell)
			if swapped_rifle != null else "module absent")
		_check("module cible échangé sur l'ancienne case", swapped_target != null
			and swapped_target.cell == Vector2i(3, 2), str(swapped_target.cell)
			if swapped_target != null else "module absent")
		_check("les deux modules restent installés", swapped_rifle != null
			and swapped_target != null and swapped_rifle.location == "ship"
			and swapped_target.location == "ship")
		_check("compteur inchangé après échange", _state.get_ship_modules().size() == 4,
			str(_state.get_ship_modules().size()))
		_check("message d'échange",
			str(_overlay.get("_status_message")) == DataStore.get_text("UI_HANGAR_SWAPPED"),
			str(_overlay.get("_status_message")))
		_check("sélection conservée après échange",
			str(_overlay.get("selected_id")) == rifle.id, str(_overlay.get("selected_id")))
		_check("premier échange signalé", swap_events.size() == 1, str(swap_events.size()))

	_start("échange stock vers module installé")
	_check("modules présents pour l'échange stock", rifle != null and grabber != null)
	if rifle != null and grabber != null:
		var store_source := _overlay.call("_store_position", _store_index(grabber.id),
			_state.get_store_modules().size()) as Vector2
		_drag(store_source, _overlay.call("cell_center", Vector2i(4, 3)))
		var store_installed := _state.get_module(grabber.id)
		var swap_stored := _state.get_module(rifle.id)
		_check("module du stock installé sur la case cible", store_installed != null
			and store_installed.location == "ship" and store_installed.cell == Vector2i(4, 3))
		_check("module ciblé renvoyé au stock", swap_stored != null
			and swap_stored.location == "store" and swap_stored.cell == Vector2i(-1, -1))
		_check("occupation de la case cible", _state.grid.module_at(Vector2i(4, 3)) == grabber.id)
		_check("compteur inchangé après échange stock", _state.get_ship_modules().size() == 4,
			str(_state.get_ship_modules().size()))
		_check("sélection conservée après échange stock",
			str(_overlay.get("selected_id")) == grabber.id, str(_overlay.get("selected_id")))
		_check("second échange signalé", swap_events.size() == 2, str(swap_events.size()))

	_start("bouton LAUNCH")
	var launch_events: Array = []
	_overlay.launch_requested.connect(func() -> void: launch_events.append(true))
	var selected_before := str(_overlay.get("selected_id"))
	_overlay.call("_begin_press", Vector2(757, 422))
	_overlay.call("_end_press", Vector2(757, 422))
	_check("clic LAUNCH émet launch_requested", launch_events.size() == 1,
		str(launch_events.size()))
	_check("clic LAUNCH ne sélectionne pas de module",
		str(_overlay.get("selected_id")) == selected_before)
	_overlay.call("_begin_press", Vector2(757, 422))
	_overlay.call("_end_press", Vector2(650, 380))
	_check("relâchement hors bouton sans lancement", launch_events.size() == 1,
		str(launch_events.size()))

	_start("lancement vers la route game")
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	Router.set_host(host)
	var hangar: Control = HANGAR_SCREEN.new()
	hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(hangar)
	hangar.call("setup", {"demo": true, "savePath": "user://game_launch_test.json"})
	await get_tree().process_frame
	var launch_overlay := hangar.get("overlay") as HangarOverlay
	var launched: Array = []
	launch_overlay.launch_requested.connect(func() -> void: launched.append(true))
	launch_overlay.call("_begin_press", Vector2(757, 422))
	launch_overlay.call("_end_press", Vector2(757, 422))
	await get_tree().process_frame
	await get_tree().process_frame
	_check("signal du bouton reçu", launched.size() == 1, str(launched.size()))
	_check("route game active", Router.current_route == "game", Router.current_route)
	var game := Router.current_screen as GameScreen
	_check("écran de jeu instancié", game != null)
	if game != null:
		var game_stage := game.get("_stage") as Control
		var previous_size := game.size
		game.size = Vector2(1920, 1111)
		game.call("_layout_stage")
		_check("1920x1111 remplit la fenêtre", is_zero_approx(game_stage.position.x)
			and is_equal_approx(game_stage.size.x * game_stage.scale.x, 1920.0)
			and is_equal_approx(game_stage.size.y * game_stage.scale.y, 1111.0))
		_check("étirement horizontal limité", game_stage.scale.x > game_stage.scale.y)
		var stage_point := Vector2(410, 240)
		var screen_point := game_stage.position + stage_point * game_stage.scale
		_check("pointeur remappé sous étirement",
			(game.call("_to_stage", screen_point) as Vector2).is_equal_approx(stage_point))
		# Événement réel dans la fenêtre redimensionnée, pas seulement l'appel
		# direct : vérifie que `_gui_input` reçoit les coordonnées attendues.
		_push_mouse_button(game_stage.get_global_transform_with_canvas() * Vector2(400, 200), true)
		_check("clic réel sous étirement", game.controller.pointer_down)
		_push_mouse_button(game_stage.get_global_transform_with_canvas() * Vector2(400, 200), false)
		_check("relâchement réel sous étirement", not game.controller.pointer_down)
		_start("contrôle souris en jeu")
		# Placer le vaisseau dans une zone ouverte : le point de départ du
		# niveau est proche du sol et un glissement vers le bas y provoquerait
		# une collision, indépendamment du contrôle souris.
		game.controller.debug_place_ship(
			game.controller.level.lair_position() + Vector2(0, 450))
		var stage_transform := game_stage.get_global_transform_with_canvas()
		var ship_stage: Vector2 = game.controller.screen_ship_position()
		var drag_start_stage := ship_stage + Vector2(0, -120)
		var drag_end_stage := ship_stage + Vector2(0, 120)
		# Survol sans bouton : il ne doit ni mémoriser le point ni piloter.
		var pointer_before := game.controller.pointer
		_push_mouse_motion(stage_transform * drag_end_stage)
		_check("survol sans bouton ne pilote pas",
			not game.controller.pointer_down
			and game.controller.pointer.is_equal_approx(pointer_before))
		_push_mouse_button(stage_transform * drag_start_stage, true)
		_check("glisser : pression réelle", game.controller.pointer_down)
		_push_mouse_motion(stage_transform * drag_end_stage, true)
		var expected_pointer := game.call("_to_stage", stage_transform * drag_end_stage) as Vector2
		_check("glisser maintenu met à jour le pointeur",
			game.controller.pointer.is_equal_approx(expected_pointer),
			"%s / %s" % [game.controller.pointer, expected_pointer])
		# Attendre la boucle `_process` réelle de GameScreen (pas advance_frames)
		# pour couvrir événement GUI -> entrée -> pas fixe.
		await _wait_game_steps(game, 3)
		_check("glisser maintenu change la direction du vaisseau",
			bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("up", false))
			and game.controller.ship.velocity.y > 0.0,
			"input=%s vitesse=%s" % [game.controller.input,
				game.controller.ship.velocity])
		# Second mouvement, toujours bouton enfoncé : la direction horizontale
		# doit elle aussi suivre, sans relâchement intermédiaire.
		var side_stage := game.controller.screen_ship_position() + Vector2(120, 0)
		_push_mouse_motion(stage_transform * side_stage, true)
		var expected_side := game.call("_to_stage", stage_transform * side_stage) as Vector2
		_check("second glissement met à jour le pointeur",
			game.controller.pointer.is_equal_approx(expected_side),
			"%s / %s" % [game.controller.pointer, expected_side])
		await _wait_game_steps(game, 3)
		_check("second glissement change la direction du vaisseau",
			bool(game.controller.input.get("right", false))
			and not bool(game.controller.input.get("left", false)),
			"input=%s down=%s pointer=%s phase=%s" % [game.controller.input,
				game.controller.pointer_down, game.controller.pointer,
				game.controller.state.phase_name()])
		# Relâchement hors fenêtre : un mouvement sans bouton doit couper le
		# pilotage sans attendre un événement release.
		_push_mouse_motion(stage_transform * side_stage)
		_check("mouvement sans bouton coupe le pilotage",
			not game.controller.pointer_down)
		await _wait_game_steps(game, 2)
		_check("mouvement sans bouton arrête la direction",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_push_mouse_button(stage_transform * side_stage, false)
		_check("glisser : relâchement réel", not game.controller.pointer_down)
		await _wait_game_steps(game, 2)
		_check("relâchement arrête la direction",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		# Perte de focus pendant un glissement : couper immédiatement, même si
		# aucun relâchement n'est ensuite livré.
		_push_mouse_button(stage_transform * drag_start_stage, true)
		_push_mouse_motion(stage_transform * drag_end_stage, true)
		_check("glissement réactivé avant la perte de focus",
			game.controller.pointer_down)
		game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check("perte de focus coupe le pilotage",
			not game.controller.pointer_down)
		await _wait_game_steps(game, 2)
		_check("perte de focus arrête la direction",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_start("joystick tactile libre en jeu")
		var touch_origin := Vector2(640, 140)
		var touch_left := touch_origin + Vector2(-70, 0)
		_push_touch(0, stage_transform * touch_origin, true)
		_check("toucher démarre le joystick libre",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(touch_origin),
			str(game.controller.joystick_origin))
		_push_touch_drag(0, stage_transform * touch_left)
		await _wait_game_steps(game, 3)
		_check("glissement tactile à gauche pousse à gauche",
			bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false))
			and not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false)),
			str(game.controller.input))
		_push_touch_drag(0, stage_transform * (touch_origin + Vector2(-5, 5)))
		await _wait_game_steps(game, 2)
		_check("zone morte du joystick tactile",
			not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_push_touch_drag(0, stage_transform * touch_left)
		# Un mouvement souris parasite (tablette, souris Bluetooth) ne doit pas
		# couper le doigt posé.
		_push_mouse_motion(stage_transform * Vector2(200, 300))
		_check("souris ignorée pendant le joystick tactile",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(touch_origin),
			str(game.controller.joystick_origin))
		_push_touch(1, stage_transform * Vector2(740, 120), true)
		_check("second doigt ne remplace pas le joystick",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(touch_origin),
			str(game.controller.joystick_origin))
		_push_touch(1, stage_transform * Vector2(740, 120), false)
		_push_touch(0, stage_transform * touch_left, false)
		await _wait_game_steps(game, 2)
		_check("relâchement tactile arrête le joystick",
			not game.controller.joystick_active
			and not bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_start("joystick fixe et pause tactile en jeu")
		game.controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": false,
			"anchorSlot": 0, "scale": 1.0, "opacity": 1.0, "sensitivity": 1.0})
		var world_gutter := float(game.get("_world_gutter"))
		var gutter_offset := Vector2(world_gutter, 0.0)
		_push_touch(0, stage_transform * (Vector2(400, 200) + gutter_offset), true)
		_check("mode fixe : toucher hors zone n'engage pas le joystick",
			not game.controller.joystick_active)
		_push_touch(0, stage_transform * (Vector2(400, 200) + gutter_offset), false)
		_push_touch(0, stage_transform * (Vector2(100, 412) + gutter_offset), true)
		_check("mode fixe : base ancrée au centre fixe",
			game.controller.joystick_active
			and game.controller.joystick_origin.is_equal_approx(Vector2(70, 412)),
			str(game.controller.joystick_origin))
		_push_touch_drag(0, stage_transform * (Vector2(70, 368) + gutter_offset))
		await _wait_game_steps(game, 3)
		_check("mode fixe : glissement vers le haut",
			bool(game.controller.input.get("up", false))
			and not bool(game.controller.input.get("down", false))
			and not bool(game.controller.input.get("left", false))
			and not bool(game.controller.input.get("right", false)),
			str(game.controller.input))
		_push_touch(0, stage_transform * (Vector2(70, 368) + gutter_offset), false)
		await _wait_game_steps(game, 2)
		_check("mode fixe : relâchement arrête le pilotage",
			not game.controller.joystick_active
			and not bool(game.controller.input.get("up", false)), str(game.controller.input))
		var pause_rect: Rect2 = game.call("_pause_rect") as Rect2
		game.call("_update_ui_hover", pause_rect.get_center())
		_check("bouton pause du HUD : survol", str(game.get("_ui_hover")) == "pause",
			str(game.get("_ui_hover")))
		game.call("_begin_pointer", pause_rect.get_center())
		await get_tree().process_frame
		var pause_buttons: Dictionary = game.get("_pause_touch_buttons")
		var mode_button := pause_buttons.get("mode") as Button
		_check("pause tactile : bouton HUD ouvre le panneau et ses réglages",
			bool(game.get("_paused")) and mode_button != null
			and mode_button.is_visible_in_tree())
		if mode_button != null:
			var profile := game.controller.ship.source_state
			var mode_center := mode_button.get_global_rect().get_center()
			var raw_touch := InputEventScreenTouch.new()
			raw_touch.index = 2
			raw_touch.position = mode_center
			raw_touch.pressed = true
			get_viewport().push_input(raw_touch, true)
			_check("pause tactile : événement brut _input bascule vers fixe",
				game.controller.touch_mode == "fixed"
				and profile.touch_mode == "fixed"
				and mode_button.text == DataStore.get_text("UI_PAUSE_STICK_FIXED"),
				"%s / %s" % [game.controller.touch_mode, mode_button.text])
			get_viewport().push_input(raw_touch, true)
			_check("pause tactile : second toucher brut passe au mode dynamique",
				game.controller.touch_mode == "dynamic" and profile.touch_mode == "dynamic"
				and mode_button.text == DataStore.get_text("UI_PAUSE_STICK_DYNAMIC"),
				"%s / %s" % [game.controller.touch_mode, mode_button.text])
			get_viewport().push_input(raw_touch, true)
			_check("pause tactile : troisième toucher brut revient au mode libre",
				game.controller.touch_mode == "float" and profile.touch_mode == "float"
				and mode_button.text == DataStore.get_text("UI_PAUSE_STICK_FLOAT"))
			var haptics_button := pause_buttons.get("haptics") as Button
			if haptics_button != null:
				var haptics_before := profile.touch_haptics_enabled
				game.call("handle_pause_touch", haptics_button.get_global_rect().get_center())
				_check("pause tactile : vibrations désactivables et persistées",
					profile.touch_haptics_enabled != haptics_before
					and haptics_button.text == DataStore.get_text(
						"UI_PAUSE_HAPTICS_ON" if profile.touch_haptics_enabled else "UI_PAUSE_HAPTICS_OFF"),
					"%s / %s" % [str(profile.touch_haptics_enabled), haptics_button.text])
				game.call("handle_pause_touch", haptics_button.get_global_rect().get_center())
			var effects_button := pause_buttons.get("effects") as Button
			var fps_button := pause_buttons.get("fps") as Button
			var perf_ok := effects_button != null and fps_button != null
			if effects_button != null:
				game.call("handle_pause_touch", effects_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.effects_quality == "medium" \
					and effects_button.text == DataStore.get_text("UI_PAUSE_FX_MEDIUM")
				game.call("handle_pause_touch", effects_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.effects_quality == "low" \
					and effects_button.text == DataStore.get_text("UI_PAUSE_FX_REDUCED")
				game.call("handle_pause_touch", effects_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.effects_quality == "high" \
					and effects_button.text == DataStore.get_text("UI_PAUSE_FX_FULL")
			if fps_button != null:
				game.call("handle_pause_touch", fps_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.fps_cap == 30 and Engine.max_fps == 30 \
					and fps_button.text == DataStore.get_text("UI_PAUSE_FPS_30")
				game.call("handle_pause_touch", fps_button.get_global_rect().get_center())
				perf_ok = perf_ok and profile.fps_cap == 60 and Engine.max_fps == 60 \
					and fps_button.text == DataStore.get_text("UI_PAUSE_FPS_60")
			_check("pause tactile : qualité graphique et limite FPS persistées", perf_ok)
			var scale_button := pause_buttons.get("scale") as Button
			if scale_button != null:
				game.call("handle_pause_touch", scale_button.get_global_rect().get_center())
				_check("pause tactile : taille réglable et texte mis à jour",
					is_equal_approx(game.controller.touch_scale, 1.2)
					and is_equal_approx(profile.touch_scale, 1.2)
					and scale_button.text == DataStore.get_text("UI_PAUSE_SIZE") % 120,
					"%s / %s" % [str(game.controller.touch_scale), scale_button.text])
				game.call("_activate_pause_setting", "scale")
				game.call("_activate_pause_setting", "scale")
			_check("pause tactile : réglages restaurés",
				is_equal_approx(game.controller.touch_scale, 1.0)
				and is_equal_approx(profile.touch_scale, 1.0))
		game.call("_set_paused", false)
		game.controller.apply_touch_settings({})
		if game.controller.ship.source_state != null:
			game.controller.ship.source_state.apply_touch_settings({})
		Engine.max_fps = 60
		game.size = previous_size
		game.call("_layout_stage")
		_check("partie démarrée", game.controller != null and game.controller.state.is_playing())
		_check("configuration transmise", game.controller.ship.modules.size() == 10,
			str(game.controller.ship.modules.size()) if game.controller != null else "absent")
		_check("armes initialisées", game.controller.weapons.modules.size() == 5,
			str(game.controller.weapons.modules.size()) if game.controller != null else "absent")
		if game.controller != null:
			_start("entrée de jeu et choix de récompense")
			# Ne jamais toucher au profil réel : le scénario gagne volontairement.
			game.set("_save_path", "user://game_launch_test.json")
			var stage := game.get("_stage") as Control
			var pointer := InputEventMouseButton.new()
			pointer.button_index = MOUSE_BUTTON_LEFT
			pointer.pressed = true
			pointer.position = stage.get_global_transform_with_canvas() * Vector2(400, 200)
			get_viewport().push_input(pointer, true)
			_check("clic transmis au jeu", game.controller.pointer_down)
			pointer = InputEventMouseButton.new()
			pointer.button_index = MOUSE_BUTTON_LEFT
			pointer.pressed = false
			pointer.position = stage.get_global_transform_with_canvas() * Vector2(400, 200)
			get_viewport().push_input(pointer, true)
			_check("relâchement transmis au jeu", not game.controller.pointer_down)
			game.controller.state.win()
			var choices: Array = game.get("_reward_options")
			_check("deux récompenses proposées", choices.size() >= 2)
			if choices.size() >= 2:
				var choice: Dictionary = choices[1]
				var profile := game.controller.ship.source_state
				var before := profile.get_store_modules().size()
				var touch := InputEventScreenTouch.new()
				touch.pressed = true
				touch.position = stage.get_global_transform_with_canvas() * GameUI.reward_button_rect(1, 2).get_center()
				get_viewport().push_input(touch, true)
				_check("seconde récompense sélectionnée sans dépense",
					not bool(game.get("_outcome_claimed"))
					and int(game.ui.reward_selected) == 1,
					"sélection %d / réclamé %s" % [int(game.ui.reward_selected),
						str(game.get("_outcome_claimed"))])
				var confirm := InputEventScreenTouch.new()
				confirm.pressed = true
				confirm.position = stage.get_global_transform_with_canvas() * GameUI.WIN_OK_RECT.get_center()
				get_viewport().push_input(confirm, true)
				_check("confirmation valide la seconde récompense",
					bool(game.get("_outcome_claimed")))
				# LevelCongrats ne fait qu'unlockModule : le module reste à acheter.
				_check("aucun module offert par la victoire",
					profile.get_store_modules().size() == before)
				_check("niveau choisi débloqué", ProgressRules.is_unlocked(profile,
					int(choice["type"]), int(choice["level"])))

	_start("réacteurs et orientation du hangar")
	# Module.getNew : `r = 4.71238898`, identique à la vue en vol.
	_check("modules tournés de -90°",
		is_equal_approx(HangarAssets.MODULE_ART_ROTATION, -PI / 2.0)
		and is_equal_approx(HangarAssets.MODULE_ART_ROTATION, GameView.MODULE_ART_ROTATION))
	_check("textures de réacteur", HangarAssets.texture(79) != null
		and HangarAssets.texture(119) != null)
	var engine_state := ShipState.create_catalog_demo(catalog)
	var engine_expected: Array = []
	for module in engine_state.get_ship_modules():
		if engine_state.grid.module_at(module.cell + Vector2i.DOWN).is_empty():
			engine_expected.append(module.id)
	_check("plusieurs réacteurs attendus", engine_expected.size() > 2,
		str(engine_expected.size()))
	var engine_overlay := HangarOverlay.new()
	engine_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(engine_overlay)
	engine_overlay.set_state(engine_state, "")
	var engines: Array = engine_overlay.call("_engine_module_ids")
	var sorted_engines := engines.duplicate()
	sorted_engines.sort()
	var sorted_expected := engine_expected.duplicate()
	sorted_expected.sort()
	_check("un réacteur par module du bas", sorted_engines == sorted_expected,
		"%s / %s" % [engines, engine_expected])
	for module_id in engines:
		var module: ShipModule = engine_state.get_module(str(module_id))
		_check("réacteur sur un module du bas", module != null
			and engine_state.grid.module_at(module.cell + Vector2i.DOWN).is_empty())
	engine_overlay.queue_free()
	# Flammes : la timeline `engine.f.tl` tourne dans le hangar de l'original ;
	# elle doit s'animer, rester collée à la buse et se figer en mode rendu pour
	# garder les captures reproductibles.
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	var rest_flame := _overlay.call("flame_pose") as Vector2
	_overlay.flame_clock = 29.0 / 60.0
	var deep_flame := _overlay.call("flame_pose") as Vector2
	_check("flamme du hangar animée",
		is_equal_approx(rest_flame.x, 0.99) and is_equal_approx(deep_flame.x, 0.58),
		"%s / %s" % [rest_flame, deep_flame])
	# `y` est le centre de la flamme par rapport au module : il doit avancer
	# vers la buse quand la flamme se rétracte. Le contact lui-même est mesuré
	# dans `game_tests` (bord de l'art + demi-plaque).
	_check("flamme du hangar avance vers la buse",
		deep_flame.y > rest_flame.y, "%s / %s" % [rest_flame, deep_flame])
	_overlay.call("_process", 0.5)
	_check("flamme du hangar avance avec le temps",
		is_equal_approx(float(_overlay.get("flame_clock")), 0.5 + 29.0 / 60.0),
		str(_overlay.get("flame_clock")))
	_overlay.set_render_mode(true)
	_overlay.call("_process", 1.0)
	var frozen_flame := _overlay.call("flame_pose") as Vector2
	_check("flamme figée en mode rendu", bool(_overlay.call("is_frozen_at", 0.0))
		and frozen_flame.is_equal_approx(rest_flame), "%s / %s" % [frozen_flame, rest_flame])
	_check("horloge du hangar figée en mode rendu",
		is_zero_approx(float(_overlay.get("flame_clock"))),
		str(_overlay.get("flame_clock")))
	# Une capture de pulsation doit pouvoir viser une frame précise : la pose
	# est alors calculée depuis l'horloge figée, pas forcément la frame 0.
	_overlay.call("freeze_flame", 29.0)
	var pulse_flame := _overlay.call("flame_pose") as Vector2
	_check("pose figée sur une frame de pulsation",
		bool(_overlay.call("is_frozen_at", 29.0))
		and not bool(_overlay.call("is_frozen_at", 0.0))
		and is_equal_approx(pulse_flame.x, 0.58)
		and not pulse_flame.is_equal_approx(frozen_flame),
		"%s / %s" % [pulse_flame, frozen_flame])
	_overlay.call("_process", 1.0)
	_check("pulsation figée stable",
		bool(_overlay.call("is_frozen_at", 29.0)), str(_overlay.get("flame_clock")))
	_overlay.call("set_render_mode", true)
	_check("le mode rendu ramène la flamme au repos",
		bool(_overlay.call("is_frozen_at", 0.0)), str(_overlay.get("flame_clock")))
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	# Le gel vient de l'écran, pas d'un réglage manuel : sans ce câblage, une
	# régression rendrait les captures instables sans qu'aucun test ne bronche.
	var render_host := Control.new()
	render_host.size = Vector2(App.STAGE_SIZE)
	add_child(render_host)
	var render_screen: Control = HANGAR_SCREEN.new()
	render_screen.size = Vector2(App.STAGE_SIZE)
	render_host.add_child(render_screen)
	render_screen.call("setup", {"renderMode": true})
	var render_overlay := render_screen.get("overlay") as HangarOverlay
	_check("écran de rendu fige les flammes", render_overlay != null
		and render_overlay.time_frozen and is_zero_approx(render_overlay.flame_clock))
	var demo_host := Control.new()
	demo_host.size = Vector2(App.STAGE_SIZE)
	add_child(demo_host)
	var demo_screen: Control = HANGAR_SCREEN.new()
	demo_screen.size = Vector2(App.STAGE_SIZE)
	demo_host.add_child(demo_screen)
	demo_screen.call("setup", {"demo": true, "savePath": "user://hangar_flame_test.json"})
	var demo_overlay := demo_screen.get("overlay") as HangarOverlay
	_check("hangar joué anime les flammes", demo_overlay != null
		and not demo_overlay.time_frozen)
	if demo_overlay != null:
		demo_screen.call("set_preview_state", _state, "")
		_check("aperçu des rendus fige les flammes", demo_overlay.time_frozen
			and is_zero_approx(demo_overlay.flame_clock))

	_start("atelier : répartition et fabrication")
	_state.engineers = 4
	_state.crystals_r = 2
	_state.crystals_g = 2
	_state.crystals_b = 2
	var craft := CraftOverlay.new()
	craft.size = Vector2(App.STAGE_SIZE)
	add_child(craft)
	craft.set_state(_state)
	var stage_rect := Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE))
	var command_rects: Array = [CraftOverlay.ok_rect(), CraftOverlay.back_rect()]
	command_rects.append_array(CraftOverlay.add_rects().values())
	command_rects.append_array(CraftOverlay.remove_rects().values())
	command_rects.append_array(CraftOverlay.shop_rects().values())
	var commands_inside := true
	for rect_value in command_rects:
		if not stage_rect.encloses(rect_value):
			commands_inside = false
	_check("commandes de l'atelier dans l'écran", commands_inside)
	var panel_texture := HangarAssets.texture(77)
	var portrait_texture := HangarAssets.texture(156)
	var description_inside := panel_texture != null and portrait_texture != null
	var panel_rect := Rect2()
	if description_inside:
		# Empreinte logique : les textures 77 et 156 sont en HD (8x/3x).
		var panel_size := HangarAssets.display_size(panel_texture)
		var portrait_size := HangarAssets.display_size(portrait_texture)
		panel_rect = Rect2(CraftOverlay.desc_panel_position() - panel_size / 2.0, panel_size)
		description_inside = stage_rect.encloses(panel_rect) \
			and stage_rect.encloses(Rect2(
				CraftOverlay.desc_portrait_position() - portrait_size / 2.0, portrait_size))
	_check("description de l'atelier dans l'écran", description_inside)
	var engineers_rect := Rect2(CraftOverlay.engineers_position() - Vector2(70, 8),
		Vector2(140, 16))
	_check("compteur d'ingénieurs dans l'écran", stage_rect.encloses(engineers_rect))
	_check("compteur d'ingénieurs hors de la description",
		not panel_rect.intersects(engineers_rect))
	var radius := CraftOverlay.max_preview_range()
	_check("cercle de portée borné dans l'écran", stage_rect.encloses(Rect2(
		CraftOverlay.preview_position() - Vector2(radius, radius),
		Vector2(radius * 2.0, radius * 2.0))))
	_check("portée visuelle exacte puis bornée",
		is_equal_approx(craft.preview_range_radius(120.0), 120.0)
			and is_equal_approx(craft.preview_range_radius(420.0), radius))
	_check("répartition initiale vide", craft.red == 0 and craft.green == 0 and craft.blue == 0)
	_check("ajout libre quand la couleur est à zéro", craft.can_increase("R"))
	craft.call("_begin_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	_check("cristal R alloué", craft.red == 1)
	_check("aperçu incomplet", craft.preview_module() == null and craft.error_key() == "NEED_GC")
	for color in ["G", "B"]:
		var add_rect: Rect2 = CraftOverlay.add_rects()[color]
		craft.call("_begin_press", add_rect.get_center())
		craft.call("_end_press", add_rect.get_center())
	_check("un cristal de chaque couleur", craft.red == 1 and craft.green == 1
		and craft.blue == 1)
	var preview: ShipModule = craft.preview_module()
	_check("aperçu type 50 niveau 1", preview != null and preview.type_id == 50
		and preview.level == 1)
	craft.call("_begin_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	_check("second cristal R accepté", craft.red == 2)
	_check("limite d'ingénieurs atteinte", not craft.can_increase("R"))
	craft.call("_begin_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.add_rects()["R"] as Rect2).get_center())
	_check("troisième cristal R refusé", craft.red == 2)
	_check("alerte ingénieurs", float(craft.get("_alert_timer")) > 0.0)
	craft.call("_begin_press", (CraftOverlay.remove_rects()["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.remove_rects()["R"] as Rect2).get_center())
	_check("cristal R retiré", craft.red == 1)
	_check("retrait impossible sous un cristal", not craft.remove("R") and craft.red == 1)
	var store_before := _state.get_store_modules().size()
	var ok_center := CraftOverlay.ok_rect().get_center()
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication : confirmation demandée avant débit",
		craft.confirm_open() and _state.get_store_modules().size() == store_before
		and _state.crystals_r == 2 and _state.crystals_g == 2 and _state.crystals_b == 2)
	var craft_no: Vector2 = craft.confirm_no_rect().get_center()
	craft.call("_begin_press", craft_no)
	craft.call("_end_press", craft_no)
	_check("fabrication : annulation sans débit",
		not craft.confirm_open() and _state.get_store_modules().size() == store_before
		and craft.red == 1 and craft.green == 1 and craft.blue == 1)
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication : confirmation réouverte", craft.confirm_open())
	var craft_yes: Vector2 = craft.confirm_yes_rect().get_center()
	craft.call("_begin_press", craft_yes)
	craft.call("_end_press", craft_yes)
	var crafted_module: ShipModule = _state.get_store_modules().back()
	_check("module type 50 dans le stock",
		not craft.confirm_open()
		and _state.get_store_modules().size() == store_before + 1
		and crafted_module.type_id == 50 and crafted_module.level == 1)
	_check("fabrication : éclats de réussite actifs",
		float(craft.get("_craft_fx_timer")) > 0.0)
	craft.call("_process", 0.1)
	_check("fabrication : éclats décroissants",
		float(craft.get("_craft_fx_timer")) < 0.5
		and float(craft.get("_craft_fx_timer")) > 0.0)
	_check("cristaux débités", _state.crystals_r == 1 and _state.crystals_g == 1
		and _state.crystals_b == 1)
	_check("répartition remise à zéro", craft.red == 0 and craft.green == 0
		and craft.blue == 0)
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication sans répartition refusée",
		_state.get_store_modules().size() == store_before + 1
		and craft.error_key() == "NEED_RC")
	var dry_state := ShipState.create_default()
	dry_state.engineers = 4
	dry_state.crystals_r = 1
	var dry := CraftOverlay.new()
	dry.size = Vector2(App.STAGE_SIZE)
	add_child(dry)
	dry.set_state(dry_state)
	dry.call("add", "R")
	dry.call("add", "R")
	_check("cristaux épuisés refusés", dry.red == 1
		and dry.status_message == DataStore.get_text("NOCRYSTALS"))
	dry.queue_free()
	var backs: Array = []
	craft.back_requested.connect(func() -> void: backs.append(true))
	craft.call("_begin_press", CraftOverlay.back_rect().get_center())
	craft.call("_end_press", CraftOverlay.back_rect().get_center())
	_check("retour vers le hangar", backs.size() == 1)
	craft.queue_free()

	_start("atelier : bouton du hangar")
	var craft_events: Array = []
	_overlay.craft_requested.connect(func() -> void: craft_events.append(true))
	_state.engineers = 3
	_overlay.set_state(_state)
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("bouton masqué avec trois ingénieurs", craft_events.is_empty())
	_state.engineers = 4
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("bouton atelier actif", craft_events.size() == 1, str(craft_events.size()))

	_start("description : aide sans sélection")
	var plain_overlay := HangarOverlay.new()
	plain_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(plain_overlay)
	plain_overlay.set_state(ShipState.create_default(), "")
	var plain_hint := plain_overlay.call("status_hint", null) as Dictionary
	_check("fiche vide : conseil de construction sans arme",
		str(plain_hint.get("text", "")) == DataStore.get_text("UI_ADVICE_NO_WEAPON"),
		str(plain_hint))
	var advice_text := str(plain_hint.get("text", ""))
	var advice_fitted := str(plain_overlay.call("_fit_text", advice_text,
		HangarOverlay.DESCRIPTION_HINT_WIDTH, HangarOverlay.DESCRIPTION_HINT_SIZE))
	_check("fiche vide : conseil de construction entièrement lisible",
		advice_fitted == advice_text, advice_fitted)
	# Après l'installation d'une arme, le conseil suivant remplace « sans arme ».
	var advice_state := ShipState.create_default()
	var advice_rifle := advice_state.add_module(10, 1, "store")
	var advice_placed := advice_rifle != null \
		and bool(advice_state.place_from_store(advice_rifle.id, Vector2i(3, 2), 0).get("ok", false))
	plain_overlay.set_state(advice_state, "")
	var advice_stats := SHIP_STATS.evaluate(SHIP_STATS.entries_for_ship(advice_state), catalog)
	var next_advice := SHIP_STATS.recommendation(advice_stats)
	var next_hint := plain_overlay.call("status_hint", null) as Dictionary
	_check("fiche vide : conseil actualisé après ajout d'une arme",
		advice_placed and not next_advice.is_empty()
		and str(next_advice.get("key", "")) != "UI_ADVICE_NO_WEAPON"
		and str(next_hint.get("text", "")) == DataStore.get_text(str(next_advice.get("key", ""))),
		"%s / %s" % [str(next_advice), str(next_hint)])
	var fitted := str(plain_overlay.call("_fit_text",
		"Module expérimental à très longue portée", 34, 9))
	_check("troncature ASCII", fitted.ends_with("...") and not fitted.contains("…"),
		fitted)
	plain_overlay.free()

	_start("atelier : retour visuel au déblocage")
	var unlock_state := ShipState.create_default()
	unlock_state.engineers = 3
	unlock_state.containers.append(-30)
	var unlock_overlay := HangarOverlay.new()
	unlock_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(unlock_overlay)
	unlock_overlay.set_state(unlock_state, "")
	_check("atelier fermé à trois ingénieurs", not unlock_overlay.lab_visible())
	unlock_overlay.call("_begin_press", HangarOverlay.CONTAINER_RECT.get_center())
	unlock_overlay.call("_end_press", HangarOverlay.CONTAINER_RECT.get_center())
	_check("quatre ingénieurs après le conteneur", unlock_state.engineers == 4,
		str(unlock_state.engineers))
	_check("conteneur ouvert par le bouton HD",
		unlock_state.engineers == 4 and unlock_state.containers.is_empty(),
		str(unlock_state.containers))
	_check("message de déblocage",
		str(unlock_overlay.get("_status_message"))
			== DataStore.get_text("UI_HANGAR_LAB_UNLOCKED") % 4,
		str(unlock_overlay.get("_status_message")))
	var unlock_hint := unlock_overlay.call("status_hint", null) as Dictionary
	_check("statut de déblocage lisible sans sélection",
		str(unlock_hint.get("text", "")) == DataStore.get_text("UI_HANGAR_LAB_UNLOCKED") % 4,
		str(unlock_hint))
	_check("cadre animé sur le bouton atelier",
		float(unlock_overlay.get("_lab_flash_timer")) > 0.0)
	unlock_overlay.call("_process", HangarOverlay.LAB_FLASH_DURATION + 0.1)
	_check("cadre éteint après le délai",
		is_zero_approx(float(unlock_overlay.get("_lab_flash_timer"))))
	var again_state := ShipState.create_default()
	again_state.engineers = 4
	again_state.containers.append(-30)
	var again_overlay := HangarOverlay.new()
	again_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(again_overlay)
	again_overlay.set_state(again_state, "")
	again_overlay.call("_open_container")
	_check("pas de cadre quand l'atelier est déjà ouvert",
		is_zero_approx(float(again_overlay.get("_lab_flash_timer"))))
	_check("message d'ingénieur simple",
		str(again_overlay.get("_status_message"))
			== DataStore.get_text("UI_HANGAR_CONTAINER_ENGINEER") % 5,
		str(again_overlay.get("_status_message")))
	unlock_overlay.queue_free()
	again_overlay.queue_free()

	_start("popup conteneurs : ouverture animée")
	var popup_state := ShipState.create_default()
	popup_state.engineers = 3
	popup_state.containers = [-30, -20]
	var popup_port_before := popup_state.port_size
	var popup := CONTAINER_POPUP.new()
	popup.size = Vector2(App.STAGE_SIZE)
	add_child(popup)
	var popup_events: Array = []
	var popup_closed := [0]
	popup.connect("container_opened", func(result: Dictionary) -> void: popup_events.append(result))
	popup.connect("closed", func() -> void: popup_closed[0] += 1)
	popup.call("setup", popup_state)
	var popup_button := popup.get_action_button() as Button
	_check("popup actif avec deux conteneurs",
		bool(popup.call("is_active")) and str(popup.call("current_phase")) == "closed")
	_check("bouton OUVRIR prêt", popup_button != null and popup_button.visible
		and popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN"),
		str(popup_button.text) if popup_button != null else "absent")
	_check("Échap bloqué avant ouverture", bool(popup.call("handle_key", KEY_ESCAPE))
		and str(popup.call("current_phase")) == "closed")
	popup_button.pressed.emit()
	_check("animation d'ouverture démarrée", str(popup.call("current_phase")) == "opening"
		and not popup_button.visible)
	popup.call("_process", 0.2)
	_check("conteneur pas encore ouvert pendant l'animation",
		popup_state.containers.size() == 2 and popup_events.is_empty()
		and popup_state.engineers == 3)
	popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("conteneur ingénieur ouvert par le popup", popup_state.engineers == 4
		and popup_state.containers == [-20], str(popup_state.containers))
	_check("phase récompense et signal émis", str(popup.call("current_phase")) == "revealed"
		and popup_events.size() == 1 and int(popup.call("opened_count")) == 1)
	_check("bouton suivant proposé", popup_button.visible
		and popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_NEXT"), popup_button.text)
	popup.call("_handle_click", Vector2(10, 10))
	_check("conteneur suivant en attente", str(popup.call("current_phase")) == "closed"
		and popup_state.containers == [-20] and popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_OPEN"))
	popup.call("_handle_click", Vector2(10, 10))
	popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("conteneur port ouvert par le popup",
		popup_state.port_size == popup_port_before + 1 and popup_state.containers.is_empty(),
		"%d / %s" % [popup_state.port_size, str(popup_state.containers)])
	_check("bouton récupérer proposé", popup_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_CLOSE"),
		popup_button.text)
	var escape_after_open := bool(popup.call("handle_key", KEY_ESCAPE))
	popup.call("_continue")
	_check("popup fermé après récupération", escape_after_open
		and not bool(popup.call("is_active")) and popup_closed[0] == 1)
	popup.free()

	_start("popup conteneurs : module, erreur et PLUS TARD")
	var module_state := ShipState.create_default()
	module_state.containers = [4]
	var module_popup := CONTAINER_POPUP.new()
	module_popup.size = Vector2(App.STAGE_SIZE)
	add_child(module_popup)
	module_popup.call("setup", module_state)
	module_popup.call("_open")
	module_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	var module_result := module_popup.get("result") as Dictionary
	_check("conteneur module ouvert par le popup",
		bool(module_result.get("ok", false)) and str(module_result.get("kind", "")) == "module"
		and module_state.containers.is_empty(), str(module_result))
	module_popup.free()
	var error_state := ShipState.create_default()
	error_state.port_size = ProgressRules.MAX_PORT_SIZE
	error_state.containers = [-20]
	var error_popup := CONTAINER_POPUP.new()
	error_popup.size = Vector2(App.STAGE_SIZE)
	add_child(error_popup)
	var error_closed := [0]
	error_popup.connect("closed", func() -> void: error_closed[0] += 1)
	error_popup.call("setup", error_state)
	error_popup.call("_open")
	error_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	var error_button := error_popup.get_action_button() as Button
	_check("port complet : phase erreur sans consommer le conteneur",
		str(error_popup.call("current_phase")) == "error"
		and error_state.port_size == ProgressRules.MAX_PORT_SIZE
		and error_state.containers == [-20])
	_check("port complet : bouton PLUS TARD", error_button != null and error_button.visible
		and error_button.text == UX_TEXTS.t("UX_CONTAINER_POPUP_LATER"),
		str(error_button.text) if error_button != null else "absent")
	_check("erreur : Échap toujours bloqué", bool(error_popup.call("handle_key", KEY_ESCAPE))
		and bool(error_popup.call("is_active")))
	error_popup.call("_handle_click", Vector2(10, 10))
	_check("erreur : clic hors bouton ne ferme pas", bool(error_popup.call("is_active")))
	error_popup.call("handle_key", KEY_ENTER)
	_check("erreur : PLUS TARD ferme le popup", not bool(error_popup.call("is_active"))
		and error_closed[0] == 1)
	error_popup.free()

	_start("popup conteneurs : entrées réelles")
	var input_state := ShipState.create_default()
	input_state.engineers = 3
	input_state.containers = [-30, -20]
	var input_host := Control.new()
	input_host.size = Vector2(App.STAGE_SIZE)
	add_child(input_host)
	var input_popup := CONTAINER_POPUP.new()
	input_popup.size = Vector2(App.STAGE_SIZE)
	input_host.add_child(input_popup)
	input_popup.call("setup", input_state)
	await get_tree().process_frame
	var input_button := input_popup.get_action_button() as Button
	var input_button_center := input_button.get_global_rect().get_center()
	_push_mouse_button(input_button_center, true)
	_push_mouse_button(input_button_center, false)
	_check("clic souris réel sur OUVRIR lance l'animation",
		str(input_popup.call("current_phase")) == "opening")
	input_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("récompense après clic souris réel", str(input_popup.call("current_phase")) == "revealed"
		and input_state.engineers == 4)
	_push_touch(0, Vector2(12, 12), true)
	_push_touch(0, Vector2(12, 12), false)
	_check("toucher réel hors bouton passe au conteneur suivant",
		str(input_popup.call("current_phase")) == "closed" and input_state.containers == [-20])
	var escape_event := InputEventKey.new()
	escape_event.keycode = KEY_ESCAPE
	escape_event.pressed = true
	get_viewport().push_input(escape_event)
	_check("Échap réel bloqué", str(input_popup.call("current_phase")) == "closed"
		and bool(input_popup.call("is_active")))
	var enter_event := InputEventKey.new()
	enter_event.keycode = KEY_ENTER
	enter_event.pressed = true
	get_viewport().push_input(enter_event)
	_check("Entrée réelle ouvre le conteneur", str(input_popup.call("current_phase")) == "opening")
	input_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	var joy_b := InputEventJoypadButton.new()
	joy_b.button_index = JOY_BUTTON_B
	joy_b.pressed = true
	get_viewport().push_input(joy_b)
	_check("manette B bloquée", str(input_popup.call("current_phase")) == "revealed"
		and bool(input_popup.call("is_active")))
	var joy_a := InputEventJoypadButton.new()
	joy_a.button_index = JOY_BUTTON_A
	joy_a.pressed = true
	get_viewport().push_input(joy_a)
	_check("manette A ferme après récupération", not bool(input_popup.call("is_active")))
	input_host.queue_free()
	await get_tree().process_frame

	_start("popup conteneurs : rouvrir après PLUS TARD")
	var reopen_state := ShipState.create_default()
	reopen_state.port_size = ProgressRules.MAX_PORT_SIZE
	reopen_state.containers = [-20]
	var reopen_host := Control.new()
	reopen_host.size = Vector2(App.STAGE_SIZE)
	add_child(reopen_host)
	var reopen_screen: Control = HANGAR_SCREEN.new()
	reopen_screen.size = Vector2(App.STAGE_SIZE)
	reopen_host.add_child(reopen_screen)
	reopen_screen.call("setup", {"state": reopen_state,
		"savePath": "user://container_popup_reopen_test.json"})
	await get_tree().process_frame
	var reopen_popup := reopen_screen.call("get_container_popup") as Control
	_check("popup présent pour le conteneur en erreur", reopen_popup != null)
	reopen_popup.call("_open")
	reopen_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	_check("port complet : phase erreur", str(reopen_popup.call("current_phase")) == "error")
	reopen_popup.call("_continue")
	await get_tree().process_frame
	_check("PLUS TARD ferme le popup sans consommer",
		reopen_screen.call("get_container_popup") == null and reopen_state.containers == [-20])
	var reopen_overlay := reopen_screen.get("overlay") as HangarOverlay
	reopen_overlay.call("_begin_press", HangarOverlay.CONTAINER_RECT.get_center())
	reopen_overlay.call("_end_press", HangarOverlay.CONTAINER_RECT.get_center())
	await get_tree().process_frame
	var reopened := reopen_screen.call("get_container_popup") as Control
	_check("le bouton CONTENEURS rouvre le popup", reopened != null
		and bool(reopened.call("is_active")) and reopen_state.containers == [-20])
	reopen_screen.queue_free()
	reopen_host.queue_free()
	await get_tree().process_frame

	_start("popup conteneurs : blocage du hangar")
	var modal_state := ShipState.create_default()
	modal_state.containers = [-30]
	var modal_host := Control.new()
	modal_host.size = Vector2(App.STAGE_SIZE)
	add_child(modal_host)
	var modal_save := "user://container_popup_test.json"
	var modal_save_abs := App.absolute_path(modal_save)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(modal_save_abs + suffix):
			DirAccess.remove_absolute(modal_save_abs + suffix)
	var modal_screen: Control = HANGAR_SCREEN.new()
	modal_screen.size = Vector2(App.STAGE_SIZE)
	modal_host.add_child(modal_screen)
	# Laisser les transitions des tests précédents se terminer avant de mesurer
	# le focus du popup : un autre écran ne doit pas voler le focus en plein test.
	await get_tree().process_frame
	await get_tree().process_frame
	modal_screen.call("setup", {"state": modal_state, "savePath": modal_save})
	await get_tree().process_frame
	var route_before_popup := Router.current_route
	var modal_popup := modal_screen.call("get_container_popup") as Control
	var modal_overlay := modal_screen.get("overlay") as HangarOverlay
	_check("popup présent à l'entrée avec un conteneur",
		modal_popup != null and modal_popup.get_parent() == modal_overlay)
	_check("popup au-dessus du reste du hangar",
		modal_popup != null and modal_popup.get_index() == modal_overlay.get_child_count() - 1
		and modal_popup.z_index >= 50)
	_check("overlay ne prend plus le focus", modal_overlay != null
		and modal_overlay.focus_mode == Control.FOCUS_NONE)
	_check("popup prend le focus", modal_popup != null and modal_popup.has_focus())
	_check("retour bloqué par le popup", bool(modal_screen.call("handle_back"))
		and Router.current_route == route_before_popup)
	modal_screen.call("_on_shop_requested")
	await get_tree().process_frame
	_check("navigation boutique bloquée par le popup",
		Router.current_route == route_before_popup)
	modal_screen.call("_on_launch_requested")
	await get_tree().process_frame
	_check("lancement bloqué par le popup", Router.current_route == route_before_popup)
	modal_popup.call("_open")
	modal_popup.call("_process", CONTAINER_POPUP.OPEN_DURATION)
	await get_tree().process_frame
	_check("conteneur ouvert depuis le popup du hangar", modal_state.engineers == 4
		and modal_state.containers.is_empty(), str(modal_state.containers))
	var modal_saved := ShipState.new()
	_check("ouverture sauvegardée par l'écran", modal_saved.load_from_file(modal_save)
		and modal_saved.engineers == 4, modal_saved.error)
	modal_popup.call("_continue")
	await get_tree().process_frame
	var tutorial_after_popup := modal_screen.get("_tutorial_overlay") as Control
	var expected_overlay_focus := Control.FOCUS_NONE if tutorial_after_popup != null 		else Control.FOCUS_ALL
	_check("popup retiré et focus rendu au hangar",
		modal_screen.call("get_container_popup") == null
		and modal_overlay.focus_mode == expected_overlay_focus,
		"focus overlay=%d" % modal_overlay.focus_mode)
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(modal_save_abs + suffix):
			DirAccess.remove_absolute(modal_save_abs + suffix)
	modal_screen.queue_free()
	await get_tree().process_frame

	_start("popup conteneurs : absent en mode rendu")
	var preview_state := ShipState.create_default()
	preview_state.containers = [-30]
	var preview_screen: Control = HANGAR_SCREEN.new()
	preview_screen.size = Vector2(App.STAGE_SIZE)
	add_child(preview_screen)
	preview_screen.call("setup", {"renderMode": true, "state": preview_state})
	await get_tree().process_frame
	_check("aucun popup en mode rendu", preview_screen.call("get_container_popup") == null
		and preview_state.containers == [-30])
	preview_screen.call("set_preview_state", preview_state, "")
	_check("aucun popup en aperçu", preview_screen.call("get_container_popup") == null)
	preview_screen.queue_free()
	await get_tree().process_frame

	_start("FAILLE : carte d'entrée")
	var farm_events: Array = []
	_overlay.farm_requested.connect(func() -> void: farm_events.append(true))
	var farm_bottom := Vector2(HangarOverlay.FARM_RECT.position.x + 20.0,
		HangarOverlay.FARM_RECT.end.y - 8.0)
	_overlay.call("_update_hover", farm_bottom)
	_check("la carte FAILLE répond sur toute sa hauteur",
		str(_overlay.get("_hover_key")) == "farm", str(_overlay.get("_hover_key")))
	_overlay.call("_begin_press", farm_bottom)
	_overlay.call("_end_press", farm_bottom)
	_check("un clic dans le bas de la carte ouvre la Faille",
		farm_events.size() == 1, str(farm_events.size()))
	_overlay.call("_begin_press", farm_bottom)
	_overlay.call("_cancel_drag")
	_overlay.call("_end_press", farm_bottom)
	_check("clic droit ou Échap annule l'appui FAILLE",
		not bool(_overlay.get("_farm_down")) and farm_events.size() == 1,
		str(farm_events.size()))
	var former_modules_slot := Rect2(554, 362, 60, 52)
	_overlay.call("_update_hover", former_modules_slot.get_center())
	_check("l'ancien bouton MODULES n'existe plus",
		str(_overlay.get("_hover_key")).is_empty()
		and _overlay.get("_modules_rect") == null
		and _overlay.get("_modules_down") == null
		and not _overlay.has_signal("modules_requested"),
		str(_overlay.get("_hover_key")))
	_overlay.call("_begin_press", former_modules_slot.get_center())
	_overlay.call("_end_press", former_modules_slot.get_center())
	_check("un clic à l'ancienne place MODULES ne déclenche rien",
		farm_events.size() == 1 and str(_overlay.get("selected_id")).is_empty(),
		str(farm_events.size()))
	var pulse_ok := true
	for frame in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.5]:
		_overlay.flame_clock = float(frame)
		var level := int(_overlay.call("_farm_pulse_level"))
		if level < 0 or level >= HangarOverlay.FARM_GLOW_ALPHAS.size():
			pulse_ok = false
	_overlay.set_render_mode(true)
	var frozen_pulse := int(_overlay.call("_farm_pulse_level"))
	_overlay.call("_process", 0.75)
	pulse_ok = pulse_ok and int(_overlay.call("_farm_pulse_level")) == frozen_pulse
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	_check("halo FAILLE borné et figé en mode rendu", pulse_ok)

	_start("atelier : entrée depuis le hangar")
	var lab_state := ShipState.create_default()
	lab_state.engineers = 4
	var lab_hangar: Control = HANGAR_SCREEN.new()
	lab_hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(lab_hangar)
	lab_hangar.call("setup", {"state": lab_state, "savePath": "user://craft_route_test.json"})
	await get_tree().process_frame
	var lab_overlay := lab_hangar.get("overlay") as HangarOverlay
	var lab_view: Node = lab_hangar.get("_base_view")
	var hidden_names: Variant = lab_view.get("hidden_names")
	_check("HUD HD : portrait et cadre de description masqués",
		hidden_names.has("descFrame") and hidden_names.has("defaultAcceptor"))
	var hidden_animations: Variant = lab_view.get("hidden_animations")
	_check("HUD HD : boutons et icônes statiques masqués",
		hidden_animations.has(101) and hidden_animations.has(102)
		and hidden_animations.has(103) and hidden_animations.has(104)
		and hidden_animations.has(131) and hidden_animations.has(148)
		and hidden_animations.has(149) and hidden_animations.has(150)
		and hidden_animations.has(185) and hidden_animations.has(203))
	_check("bouton atelier statique remplacé par le HUD", hidden_names.has("labBtn"))
	_check("bouton atelier HD visible à quatre ingénieurs", lab_overlay.lab_visible())
	lab_state.engineers = 3
	lab_hangar.call("_apply_base_hud_mask")
	hidden_names = lab_view.get("hidden_names")
	_check("bouton atelier HD masqué à trois ingénieurs",
		not lab_overlay.lab_visible() and hidden_names.has("labBtn"))
	lab_state.engineers = 4
	lab_hangar.call("_apply_base_hud_mask")
	lab_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	lab_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	await get_tree().process_frame
	_check("route craft active", Router.current_route == "craft", Router.current_route)
	var craft_screen := Router.current_screen
	_check("écran atelier instancié", craft_screen != null and craft_screen.get("overlay") != null)
	_check("état de l'atelier transmis", craft_screen != null
		and craft_screen.call("get_state") == lab_state)
	for suffix in ["", ".bak", ".tmp"]:
		var path := ProjectSettings.globalize_path("user://craft_route_test.json" + suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

	_start("FAILLE : entrée depuis le hangar")
	var farm_screen_state := ShipState.create_default()
	var farm_hangar: Control = HANGAR_SCREEN.new()
	farm_hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(farm_hangar)
	farm_hangar.call("setup", {"state": farm_screen_state,
		"savePath": "user://farm_route_test.json"})
	await get_tree().process_frame
	var farm_hangar_overlay := farm_hangar.get("overlay") as HangarOverlay
	var farm_click := Vector2(HangarOverlay.FARM_RECT.position.x + 24.0,
		HangarOverlay.FARM_RECT.end.y - 8.0)
	farm_hangar_overlay.call("_begin_press", farm_click)
	farm_hangar_overlay.call("_end_press", farm_click)
	await get_tree().process_frame
	_check("route farm active", Router.current_route == "farm", Router.current_route)
	_check("écran Faille instancié", Router.current_screen != null \
		and Router.current_screen.scene_file_path == "res://scenes/farm.tscn",
		str(Router.current_screen))
	for suffix in ["", ".bak", ".tmp"]:
		var farm_path := ProjectSettings.globalize_path(
			"user://farm_route_test.json" + suffix)
		if FileAccess.file_exists(farm_path):
			DirAccess.remove_absolute(farm_path)
	farm_hangar.queue_free()

	_start("échange sauvegardé par l'écran")
	var screen_state := ShipState.create_default()
	var screen_rifle := _store_module_in(screen_state, 10)
	var screen_grabber := _store_module_in(screen_state, 25)
	_check("modules présents pour la sauvegarde",
		screen_rifle != null and screen_grabber != null)
	if screen_rifle != null and screen_grabber != null:
		var screen_path := "user://hangar_swap_screen_test.json"
		var save_hangar: Control = HANGAR_SCREEN.new()
		save_hangar.size = Vector2(App.STAGE_SIZE)
		host.add_child(save_hangar)
		save_hangar.call("setup", {"state": screen_state, "savePath": screen_path})
		await get_tree().process_frame
		var save_overlay := save_hangar.get("overlay") as HangarOverlay
		var install_cell := save_overlay.call("cell_center", Vector2i(3, 2)) as Vector2
		var install_source := save_overlay.call("_store_position",
			_store_index_in(screen_state, screen_rifle.id),
			screen_state.get_store_modules().size()) as Vector2
		save_overlay.call("_begin_press", install_source)
		save_overlay.call("_move_pointer", install_cell)
		save_overlay.call("_end_press", install_cell)
		var swap_source := save_overlay.call("_store_position",
			_store_index_in(screen_state, screen_grabber.id),
			screen_state.get_store_modules().size()) as Vector2
		save_overlay.call("_begin_press", swap_source)
		save_overlay.call("_move_pointer", install_cell)
		save_overlay.call("_end_press", install_cell)
		var screen_installed := screen_state.get_module(screen_grabber.id)
		var screen_stored := screen_state.get_module(screen_rifle.id)
		_check("échange effectué par l'écran", screen_installed != null
			and screen_installed.location == "ship" and screen_installed.cell == Vector2i(3, 2)
			and screen_stored != null and screen_stored.location == "store")
		var saved_screen := ShipState.new()
		_check("écran : sauvegarde relue", saved_screen.load_from_file(screen_path),
			saved_screen.error)
		var saved_screen_grabber := saved_screen.get_module(screen_grabber.id)
		var saved_screen_rifle := saved_screen.get_module(screen_rifle.id)
		_check("écran : échange présent dans le fichier", saved_screen_grabber != null
			and saved_screen_grabber.location == "ship"
			and saved_screen_grabber.cell == Vector2i(3, 2)
			and saved_screen_rifle != null and saved_screen_rifle.location == "store")
		for suffix in ["", ".bak", ".tmp"]:
			var screen_file := App.absolute_path(screen_path + suffix)
			if FileAccess.file_exists(screen_file):
				DirAccess.remove_absolute(screen_file)
		save_hangar.queue_free()

	_start("vente")
	var sell_state := ShipState.create_demo(catalog)
	var sell_overlay := HangarOverlay.new()
	sell_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(sell_overlay)
	sell_overlay.set_state(sell_state, "")
	var sell_module := _store_module_in(sell_state, 10)
	_check("module du stock disponible pour la vente", sell_module != null)
	if sell_module != null:
		var sell_refund := ProgressRules.sell_price(sell_module.price)
		var sell_crystals := sell_state.crystals
		var hint := str(sell_overlay.call("sell_hint", sell_module))
		_check("description : montant de revente",
			hint.contains("+%d" % sell_refund), hint)
		var sell_source := sell_overlay.call("_store_position",
			_store_index_in(sell_state, sell_module.id),
			sell_state.get_store_modules().size()) as Vector2
		sell_overlay.call("_begin_press", sell_source)
		sell_overlay.call("_move_pointer", HangarOverlay.SELL_RECT.get_center())
		_check("glissement vers VENDRE actif",
			sell_overlay.drag_id == sell_module.id, sell_overlay.drag_id)
		sell_overlay.call("_end_press", HangarOverlay.SELL_RECT.get_center())
		_check("revente par glissement",
			sell_state.get_module(sell_module.id) == null
			and sell_state.crystals == sell_crystals + sell_refund)
		var sold_text := DataStore.get_text("UI_HANGAR_SOLD") % sell_refund
		_check("statut de revente affiché",
			str(sell_overlay.get("_status_message")) == sold_text)
		var empty_status := sell_overlay.call("status_hint", null) as Dictionary
		_check("statut de revente lisible sans sélection",
			str(empty_status.get("text", "")) == sold_text, str(empty_status))
	var vital_cabin: ShipModule = null
	for value in sell_state.get_ship_modules():
		if (value as ShipModule).type_id == 0:
			vital_cabin = value
			break
	_check("cabine présente pour le refus de vente", vital_cabin != null)
	if vital_cabin != null:
		var vital_crystals := sell_state.crystals
		var vital_center := sell_overlay.call("cell_center", vital_cabin.cell) as Vector2
		sell_overlay.call("_begin_press", vital_center)
		sell_overlay.call("_move_pointer", HangarOverlay.SELL_RECT.get_center())
		sell_overlay.call("_end_press", HangarOverlay.SELL_RECT.get_center())
		_check("module vital refusé à la revente",
			sell_state.get_module(vital_cabin.id) != null
			and sell_state.crystals == vital_crystals)
		_check("refus de revente expliqué",
			not str(sell_overlay.get("_status_message")).is_empty()
			and bool(sell_overlay.get("_status_error")))
		var vital_hint := str(sell_overlay.call("sell_hint", vital_cabin))
		_check("module vital : pas de montant",
			not vital_hint.contains("+"), vital_hint)
		_check("module vital : raison annoncée",
			vital_hint == DataStore.get_text("UI_SHOP_ERR_NO_CABIN"), vital_hint)
		var vital_before_click := sell_state.crystals
		sell_overlay.call("_begin_press", HangarOverlay.SELL_RECT.get_center())
		_check("module vital : cible de vente inactive",
			not bool(sell_overlay.get("_sell_down")))
		sell_overlay.call("_end_press", HangarOverlay.SELL_RECT.get_center())
		_check("module vital : clic sans revente",
			sell_state.crystals == vital_before_click
			and sell_state.get_module(vital_cabin.id) != null)
	var premium_module := sell_state.add_module(36, 1, "store")
	_check("module premium ajouté", premium_module != null)
	if premium_module != null:
		var premium_hint := str(sell_overlay.call("sell_hint", premium_module))
		_check("premium : refus annoncé",
			premium_hint.to_lower().contains("premium"), premium_hint)
		var premium_source := sell_overlay.call("_store_position",
			_store_index_in(sell_state, premium_module.id),
			sell_state.get_store_modules().size()) as Vector2
		sell_overlay.call("_begin_press", premium_source)
		_check("premium : module sélectionné",
			sell_overlay.selected_id == premium_module.id)
		_check("nouvelle sélection efface le statut",
			str(sell_overlay.get("_status_message")).is_empty())
		var premium_crystals := sell_state.crystals
		sell_overlay.call("_begin_press", HangarOverlay.SELL_RECT.get_center())
		_check("premium : cible de vente inactive",
			not bool(sell_overlay.get("_sell_down")))
		sell_overlay.call("_end_press", HangarOverlay.SELL_RECT.get_center())
		_check("premium : non vendu",
			sell_state.get_module(premium_module.id) != null
			and sell_state.crystals == premium_crystals)
	var click_module := _store_module_in(sell_state, 25)
	if click_module != null:
		var click_refund := ProgressRules.sell_price(click_module.price)
		var click_crystals := sell_state.crystals
		var click_source := sell_overlay.call("_store_position",
			_store_index_in(sell_state, click_module.id),
			sell_state.get_store_modules().size()) as Vector2
		sell_overlay.call("_begin_press", click_source)
		sell_overlay.call("_end_press", click_source)
		sell_overlay.call("_begin_press", HangarOverlay.SELL_RECT.get_center())
		sell_overlay.call("_end_press", HangarOverlay.SELL_RECT.get_center())
		_check("bouton VENDRE : module sélectionné vendu",
			sell_state.get_module(click_module.id) == null
			and sell_state.crystals == click_crystals + click_refund)
	var ship_module: ShipModule = null
	for value in sell_state.get_ship_modules():
		if (value as ShipModule).type_id == 15:
			ship_module = value
			break
	_check("module équipé vendable présent", ship_module != null)
	if ship_module != null:
		var ship_refund := ProgressRules.sell_price(ship_module.price)
		var ship_crystals := sell_state.crystals
		var ship_center := sell_overlay.call("cell_center", ship_module.cell) as Vector2
		sell_overlay.call("_begin_press", ship_center)
		sell_overlay.call("_move_pointer", HangarOverlay.SELL_RECT.get_center())
		sell_overlay.call("_end_press", HangarOverlay.SELL_RECT.get_center())
		_check("revente d'un module équipé valide",
			sell_state.get_module(ship_module.id) == null
			and sell_state.crystals == ship_crystals + ship_refund)
		_check("vaisseau toujours valide après revente", sell_state.is_valid())
	sell_overlay.free()

	_start("riffle : tourelles HD")
	var rifle_l1 := catalog.make_module(10, 1)
	var rifle_l6 := catalog.make_module(10, 6)
	_check("riffle niveau 1 : art HD", HangarAssets.uses_hd_turret_art(rifle_l1))
	var rifle_metrics := HangarAssets.hd_turret_override_metrics(rifle_l1)
	_check("riffle HD : bouche du canon",
		float(rifle_metrics.get("muzzle", 0.0)) >= 45.0
		and float(rifle_metrics.get("muzzle", 0.0)) <= 46.5,
		str(rifle_metrics.get("muzzle", 0.0)))
	_check("riffle niveaux 6+ : canon généré",
		rifle_l6 != null and not HangarAssets.uses_hd_turret_art(rifle_l6))
	var rifle_hd_layer: Dictionary = {}
	for value in HangarAssets.module_layers(rifle_l1, rifle_l1.level):
		if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
			rifle_hd_layer = value
	var rifle_texture := rifle_hd_layer.get("texture", null) as Texture2D
	_check("riffle : couche canon HD riffle1.png",
		rifle_texture != null and rifle_texture.get_width() == 1024
		and rifle_texture == HangarAssets.hd_turret_art_texture(10, 1),
		"%dx%d" % [rifle_texture.get_width(), rifle_texture.get_height()]
		if rifle_texture != null else "absente")
	var laser_l1 := catalog.make_module(15, 1)
	_check("laser : art HD",
		laser_l1 != null and HangarAssets.uses_hd_turret_art(laser_l1))
	var laser_texture: Texture2D = null
	for value in HangarAssets.module_layers(laser_l1, laser_l1.level):
		if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
			laser_texture = (value as Dictionary).get("texture", null) as Texture2D
	_check("laser : tourelle HD distincte du riffle",
		laser_texture != null and rifle_texture != null
		and laser_texture != rifle_texture
		and laser_texture == HangarAssets.hd_turret_art_texture(15, 1))
	# Les tourelles sans PNG fourni (Riffle 6+, ALIENGUN 6+, Plasma, Crafted)
	# sont composées à 8x. La couche garde 64 px logiques et une texture >= 256.
	for generated_case in [[10, 6], [35, 6], [36, 5]]:
		var generated_type := int(generated_case[0])
		var generated_level := int(generated_case[1])
		var generated_probe := catalog.make_module(generated_type, generated_level)
		var generated_texture: Texture2D = null
		if generated_probe != null:
			for value in HangarAssets.module_layers(generated_probe, 1):
				if typeof(value) == TYPE_DICTIONARY \
						and bool((value as Dictionary).get("weapon", false)):
					generated_texture = (value as Dictionary).get("texture", null) as Texture2D
					break
		_check("tourelle générée HD %d niveau %d" % [generated_type, generated_level],
			generated_texture != null
			and HangarAssets.display_size(generated_texture) == Vector2(64, 64)
			and generated_texture.get_width() >= 256,
			"%dx%d" % [generated_texture.get_width(), generated_texture.get_height()]
			if generated_texture != null else "absente")

	_start("niveau global du vaisseau")
	var level_state := ShipState.create_default(catalog)
	_check("vaisseau niveau 1 au départ", level_state.ship_level == 1)
	# La base (châssis) suit le niveau du VAISSEAU, pas celui du module :
	# un même module niveau 1 doit changer de châssis quand le vaisseau monte.
	var base_probe := catalog.make_module(10, 1)
	var base_texture_low: Texture2D = null
	var base_texture_high: Texture2D = null
	var base_module_texture: Texture2D = null
	for value in HangarAssets.module_layers(base_probe, 1):
		if typeof(value) == TYPE_DICTIONARY and not bool((value as Dictionary).get("weapon", false)):
			base_texture_low = (value as Dictionary).get("texture", null) as Texture2D
			break
	for value in HangarAssets.module_layers(base_probe, 7):
		if typeof(value) == TYPE_DICTIONARY and not bool((value as Dictionary).get("weapon", false)):
			base_texture_high = (value as Dictionary).get("texture", null) as Texture2D
			break
	for value in HangarAssets.module_layers(base_probe, base_probe.level):
		if typeof(value) == TYPE_DICTIONARY and not bool((value as Dictionary).get("weapon", false)):
			base_module_texture = (value as Dictionary).get("texture", null) as Texture2D
			break
	_check("base : châssis distinct selon le niveau du vaisseau",
		base_texture_low != null and base_texture_high != null
		and base_texture_low != base_texture_high,
		"bas=%s haut=%s" % [base_texture_low, base_texture_high])
	_check("base : niveau du module explicite pour le catalogue",
		base_module_texture == base_texture_low,
		"module=%s bas=%s" % [base_module_texture, base_texture_low])
	var max_state := ShipState.create_default(catalog)
	max_state.ship_level = ShipState.MAX_SHIP_LEVEL
	var max_preview := max_state.ship_upgrade_preview()
	_check("niveau maximal : amélioration refusée",
		not bool(max_preview.get("ok", false)), str(max_preview))
	var max_overlay := HangarOverlay.new()
	max_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(max_overlay)
	max_overlay.set_state(max_state, "")
	_check("bouton : MAX affiché",
		max_overlay.ship_upgrade_label() == DataStore.get_text("UI_HANGAR_MAX"),
		max_overlay.ship_upgrade_label())
	max_overlay.call("_begin_press", HangarOverlay.SHIP_UPGRADE_RECT.get_center())
	max_overlay.call("_end_press", HangarOverlay.SHIP_UPGRADE_RECT.get_center())
	_check("niveau maximal : message affiché",
		max_state.ship_level == ShipState.MAX_SHIP_LEVEL
		and str(max_overlay.status_hint(null).get("text", ""))
			== DataStore.get_text("UI_HANGAR_ERR_UPGRADE_MAX"),
		str(max_overlay.status_hint(null).get("text", "")))
	max_overlay.set("_status_message", "")
	var max_chip_point := HangarOverlay.SHIP_LEVEL_CLICK_RECT.get_center()
	max_overlay.call("_begin_press", max_chip_point)
	max_overlay.call("_end_press", max_chip_point)
	_check("pastille au niveau max : clic affiche l'info sans changement",
		max_state.ship_level == ShipState.MAX_SHIP_LEVEL
		and str(max_overlay.get("_pinned_tip_key")) == "ship_level"
		and not HangarOverlay.TOOLTIPS.get_tip("ship_level").is_empty(),
		"%s / niv=%d" % [str(max_overlay.get("_pinned_tip_key")), max_state.ship_level])
	max_overlay.free()
	var level_two := level_state.add_module(10, 2, "store")
	var install_two := level_state.place_from_store(level_two.id, Vector2i(3, 2))
	_check("module niveau 2 installé", bool(install_two.get("ok", false)),
		str(install_two))
	_check("installer un module niveau 2 ne monte pas le vaisseau",
		level_state.ship_level == 1, str(level_state.ship_level))
	var level_overlay := HangarOverlay.new()
	level_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(level_overlay)
	level_overlay.set_state(level_state, "")
	_check("pastille : niveau 1 affiché",
		level_overlay.ship_level_text() == DataStore.get_text("UI_HANGAR_LEVEL_SHORT") % 1,
		level_overlay.ship_level_text())
	_check("bouton : coût du niveau 2 affiché",
		level_overlay.ship_upgrade_label() == "+80", level_overlay.ship_upgrade_label())
	_check("bouton : libellé AMÉLIORER",
		level_overlay.ship_upgrade_caption() == DataStore.get_text("UI_HANGAR_UPGRADE"),
		level_overlay.ship_upgrade_caption())
	var caption_width := HangarAssets.font().get_string_size(
		level_overlay.ship_upgrade_caption(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		HangarOverlay.SHIP_UPGRADE_CAPTION_SIZE).x
	_check("bouton : libellé non rogné",
		caption_width <= HangarOverlay.SHIP_UPGRADE_RECT.size.x,
		"%.1f px" % caption_width)
	level_overlay.call("_update_hover", HangarOverlay.SHIP_UPGRADE_RECT.get_center())
	var poor_hint := level_overlay.status_hint(null)
	_check("bouton + : cristaux insuffisants au niveau 1",
		str(poor_hint.get("text", ""))
			== DataStore.get_text("UI_HANGAR_UPGRADE_NO_CRYSTALS") % 80,
		str(poor_hint.get("text", "")))
	var refusal_hp := int((level_state.get_ship_modules()[0] as ShipModule).stat("HP", 0))
	var upgrade_press := InputEventMouseButton.new()
	upgrade_press.button_index = MOUSE_BUTTON_LEFT
	upgrade_press.pressed = true
	upgrade_press.position = HangarOverlay.SHIP_UPGRADE_RECT.get_center()
	level_overlay.call("_gui_input", upgrade_press)
	var upgrade_release := upgrade_press.duplicate() as InputEventMouseButton
	upgrade_release.pressed = false
	level_overlay.call("_gui_input", upgrade_release)
	_check("bouton + : refus sans mutation au niveau 1",
		level_state.ship_level == 1 and level_state.crystals == 0
		and int((level_state.get_ship_modules()[0] as ShipModule).stat("HP", 0)) == refusal_hp,
		str(level_state.crystals))
	level_state.crystals = 1000
	level_overlay.set("_status_message", "")
	level_overlay.call("_update_hover", HangarOverlay.SHIP_UPGRADE_RECT.get_center())
	var upgrade_hint := level_overlay.status_hint(null)
	_check("bouton + : coût du niveau 2 annoncé",
		str(upgrade_hint.get("text", ""))
			== DataStore.get_text("UI_HANGAR_UPGRADE_HINT") % [2, 80],
		str(upgrade_hint.get("text", "")))
	level_overlay.call("_gui_input", upgrade_press)
	level_overlay.call("_gui_input", upgrade_release)
	_check("bouton + : vaisseau niveau 2", level_state.ship_level == 2,
		str(level_state.ship_level))
	_check("coût du niveau 2 débité", level_state.crystals == 920,
		str(level_state.crystals))
	_check("overlay : châssis au niveau du vaisseau",
		_base_texture(level_overlay.module_layers_for(level_two))
		== _base_texture(HangarAssets.module_layers(level_two, level_state.ship_level))
		and _base_texture(level_overlay.module_layers_for(level_two))
		!= _base_texture(HangarAssets.module_layers(level_two, 1)))
	var level_one_fuel: ShipModule = null
	for value in level_state.get_ship_modules():
		var candidate := value as ShipModule
		if candidate != null and int(candidate.type_id) == 5:
			level_one_fuel = candidate
			break
	_check("overlay : module niveau 1 avec vaisseau niveau 2",
		level_one_fuel != null and level_one_fuel.level == 1
		and _base_texture(level_overlay.module_layers_for(level_one_fuel))
		== _base_texture(HangarAssets.module_layers(level_one_fuel, 2))
		and _base_texture(level_overlay.module_layers_for(level_one_fuel))
		!= _base_texture(HangarAssets.module_layers(level_one_fuel, 1)))
	var fuel_art := HangarAssets.EQUIPMENT.texture(5,1,2)
	var fuel_layers := level_overlay.module_layers_for(level_one_fuel)
	var fuel_fill_index := -1
	var fuel_art_index := -1
	for index in range(fuel_layers.size()):
		var layer: Dictionary = fuel_layers[index]
		if String(layer.get("kind", "")) == "fuel_fill":
			fuel_fill_index = index
		if layer.get("texture", null) == fuel_art:
			fuel_art_index = index
	var fuel_art_drawn := Vector2.ZERO
	if fuel_art != null and fuel_art_index >= 0:
		fuel_art_drawn = Vector2(fuel_art.get_image().get_used_rect().size) / 3.0 \
			* (fuel_layers[fuel_art_index].get("scale", Vector2.ONE) as Vector2)
	var fuel_metal_alpha := 0.0
	var fuel_glass_alpha := 0.0
	if fuel_art != null:
		var fuel_image := fuel_art.get_image()
		if fuel_image != null and not fuel_image.is_empty():
			var fuel_column := int(fuel_image.get_width() * 0.5)
			var fuel_metal_end := maxi(1, int(floor(
				fuel_image.get_height() * HangarAssets.FUEL_TANK_GLASS_Y_MIN)))
			for y in range(0, fuel_metal_end):
				fuel_metal_alpha = maxf(fuel_metal_alpha,
					fuel_image.get_pixel(fuel_column, y).a)
			fuel_glass_alpha = fuel_image.get_pixel(fuel_column,
				int(fuel_image.get_height() * 0.55)).a
	# L'échelle est uniforme : l'art garde ses proportions et tient dans la
	# case, sans être étiré à 50 x 48.
	var fuel_art_scale: Vector2 = fuel_layers[fuel_art_index].get("scale", Vector2.ONE) \
		if fuel_art_index >= 0 and fuel_art_index < fuel_layers.size() else Vector2.ONE
	_check("réservoir du vaisseau : art du tank dessiné au-dessus du remplissage",
		fuel_art != null and fuel_fill_index >= 0 and fuel_art_index > fuel_fill_index
		and is_equal_approx(fuel_art_scale.x, fuel_art_scale.y) \
		and fuel_art_drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
		and fuel_art_drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01
		and fuel_metal_alpha >= 0.98 and fuel_glass_alpha > 0.0
		and fuel_glass_alpha < 0.98,
		"art %d, remplissage %d, dessin %s, alpha métal %.2f, verre %.2f" % [
			fuel_art_index, fuel_fill_index, fuel_art_drawn,
			fuel_metal_alpha, fuel_glass_alpha])
	var grabber_module: ShipModule = null
	for value in level_state.get_ship_modules():
		var candidate := value as ShipModule
		if candidate != null and int(candidate.type_id) == 25:
			grabber_module = candidate
			break
	var grabber_rotation := 0.0
	var grabber_art_found := false
	if grabber_module != null:
		for value in level_overlay.module_layers_for(grabber_module):
			var layer: Dictionary = value
			if bool(layer.get("grabber", false)):
				grabber_art_found = layer.get("texture", null) != null
				grabber_rotation = HangarAssets.MODULE_ART_ROTATION \
					+ float(layer.get("rotation", 0.0))
	# La pince du niveau 1 ne porte aucune rotation propre : sa couche subit
	# seulement MODULE_ART_ROTATION, comme les drones des niveaux 2-3 et les
	# aimants. Le -90° qu'elle portait en plus l'ouvrait à 90° du mauvais côté.
	_check("grappin : la pince du niveau 1 suit la rotation du module",
		grabber_module != null and grabber_art_found
		and absf(fposmod(grabber_rotation, TAU)
			- fposmod(HangarAssets.MODULE_ART_ROTATION, TAU)) < 0.01,
		"rotation %.2f" % grabber_rotation)
	_check("pastille : niveau 2 affiché",
		level_overlay.ship_level_text() == DataStore.get_text("UI_HANGAR_LEVEL_SHORT") % 2,
		level_overlay.ship_level_text())
	_check("bouton : coût du niveau 3 affiché",
		level_overlay.ship_upgrade_label() == "+140", level_overlay.ship_upgrade_label())
	level_overlay.set("_status_message", "")
	level_overlay.call("_update_hover", HangarOverlay.SHIP_LEVEL_RECT.get_center())
	var level_hint := level_overlay.status_hint(null)
	_check("pastille : règle expliquée",
		str(level_hint.get("text", ""))
			== DataStore.get_text("UI_HANGAR_LEVEL_RULE_HINT") % [2, 140],
		str(level_hint.get("text", "")))
	var chip_state := ShipState.create_default(catalog)
	chip_state.crystals = 80
	var chip_overlay := HangarOverlay.new()
	chip_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(chip_overlay)
	chip_overlay.set_state(chip_state, "")
	var chip_point := HangarOverlay.SHIP_LEVEL_CLICK_RECT.get_center()
	var chip_press := InputEventMouseButton.new()
	chip_press.button_index = MOUSE_BUTTON_LEFT
	chip_press.pressed = true
	chip_press.position = chip_point
	chip_overlay.call("_gui_input", chip_press)
	var chip_release := chip_press.duplicate() as InputEventMouseButton
	chip_release.pressed = false
	chip_overlay.call("_gui_input", chip_release)
	var info_shown := chip_state.ship_level == 1 and chip_state.crystals == 80 \
		and str(chip_overlay.get("_pinned_tip_key")) == "ship_level"
	# Le bouton + garde l'amélioration payante, séparée de l'info.
	chip_press.position = HangarOverlay.SHIP_UPGRADE_RECT.get_center()
	chip_release.position = chip_press.position
	chip_overlay.call("_gui_input", chip_press)
	chip_overlay.call("_gui_input", chip_release)
	_check("pastille : clic gauche ouvre l'info, bouton + améliore",
		info_shown and chip_state.ship_level == 2 and chip_state.crystals == 0
		and str(chip_overlay.get("_pinned_tip_key")).is_empty(),
		"info=%s niv=%d cristaux=%d" % [str(info_shown), chip_state.ship_level,
			chip_state.crystals])
	chip_overlay.free()
	level_overlay.free()
	var no_module_cost := ShipState.create_default(catalog).ship_upgrade_cost(3)
	_check("coût indépendant des modules installés",
		no_module_cost == 140 and level_state.ship_upgrade_cost(3) == no_module_cost)
	var all_level_two := true
	for value in level_state.get_ship_modules():
		var installed := value as ShipModule
		var expected := catalog.stats_for(installed.type_id, installed.level, installed.crafted)
		if int(installed.stat("HP", 0)) != int(expected.get("HP", 0)) \
				or installed.price != int(expected.get("price", installed.price)):
			all_level_two = false
	_check("niveau 2 : modules et statistiques inchangés", all_level_two)
	var cabin_two: ShipModule = null
	var fuel_two: ShipModule = null
	for value in level_state.get_ship_modules():
		var installed := value as ShipModule
		if installed.type_id == 0:
			cabin_two = installed
		elif installed.type_id == 5:
			fuel_two = installed
	_check("cabine : niveau propre conservé", cabin_two != null and cabin_two.level == 1)
	_check("PV de la cabine : base du niveau 1",
		cabin_two != null and int(cabin_two.stat("HP", 0))
		== int(catalog.stats_for(0, 1).get("HP", 0)))
	var fiche_two := HangarOverlay.new()
	fiche_two.set_state(level_state, cabin_two.id if cabin_two != null else "")
	_check("fiche niveau 2 : PV du module sans bonus vaisseau",
		cabin_two != null and fiche_two.module_hp_text(cabin_two)
		== str(int(catalog.stats_for(0, 1).get("HP", 0))),
		fiche_two.module_hp_text(cabin_two) if cabin_two != null else "cabine absente")
	fiche_two.free()
	_check("PV du réservoir : base du niveau 1",
		fuel_two != null and int(fuel_two.stat("HP", 0))
		== int(catalog.stats_for(5, 1).get("HP", 0)))
	var all_resisted := true
	for value in level_state.get_ship_modules():
		var installed := value as ShipModule
		var base := catalog.stats_for(installed.type_id, installed.level, installed.crafted)
		if int(installed.stat("HP", 0)) != int(base.get("HP", 0)):
			all_resisted = false
	_check("aucun module ne reçoit de bonus de résistance", all_resisted)
	var store_keeps_level := true
	for value in level_state.get_store_modules():
		if (value as ShipModule).level != 1:
			store_keeps_level = false
	_check("le stock garde son niveau", store_keeps_level)
	var low_module := level_state.add_module(25, 1, "store")
	var install_low := level_state.place_from_store(low_module.id, Vector2i(5, 2))
	_check("module niveau 1 installé sur un vaisseau niveau 2",
		bool(install_low.get("ok", false)), str(install_low))
	_check("module nouvellement installé : niveau et PV propres",
		low_module.level == 1 and int(low_module.stat("HP", 0))
		== int(catalog.stats_for(25, 1).get("HP", 0)))
	var level_three := level_state.add_module(10, 3, "store")
	var install_three := level_state.place_from_store(level_three.id, Vector2i(3, 3))
	_check("module niveau 3 installé", bool(install_three.get("ok", false)),
		str(install_three))
	_check("module niveau 3 conservé au-dessus du vaisseau",
		level_state.ship_level == 2 and level_three.level == 3)
	var high_hp_two := int(level_three.stat("HP", 0))
	_check("module au-dessus du vaisseau : PV de base",
		high_hp_two == int(catalog.stats_for(10, 3).get("HP", 0)))
	var paid_overlay := HangarOverlay.new()
	paid_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(paid_overlay)
	paid_overlay.set_state(level_state, "")
	var paid_press := InputEventMouseButton.new()
	paid_press.button_index = MOUSE_BUTTON_LEFT
	paid_press.pressed = true
	paid_press.position = HangarOverlay.SHIP_UPGRADE_RECT.get_center()
	paid_overlay.call("_gui_input", paid_press)
	var paid_release := paid_press.duplicate() as InputEventMouseButton
	paid_release.pressed = false
	paid_overlay.call("_gui_input", paid_release)
	_check("bouton + : vaisseau niveau 3",
		level_state.ship_level == 3, str(level_state.ship_level))
	_check("bouton + : message de débit affiché",
		str(paid_overlay.status_hint(null).get("text", ""))
			== DataStore.get_text("UI_HANGAR_UPGRADE_DONE") % [3, 140],
		str(paid_overlay.status_hint(null).get("text", "")))
	paid_overlay.set_state(level_state, cabin_two.id if cabin_two != null else "")
	_check("fiche niveau 3 : PV du module inchangés",
		cabin_two != null and paid_overlay.module_hp_text(cabin_two)
		== str(int(catalog.stats_for(0, 1).get("HP", 0))),
		paid_overlay.module_hp_text(cabin_two) if cabin_two != null else "cabine absente")
	paid_overlay.free()
	_check("coût du niveau 3 débité", level_state.crystals == 780,
		str(level_state.crystals))
	_check("module au-dessus : PV inchangés",
		level_three.level == 3 and int(level_three.stat("HP", 0)) == high_hp_two)
	var all_level_three := true
	for value in level_state.get_ship_modules():
		var installed := value as ShipModule
		var expected := catalog.stats_for(installed.type_id, installed.level, installed.crafted)
		if int(installed.stat("HP", 0)) != int(expected.get("HP", 0)):
			all_level_three = false
	_check("niveau 3 : aucun module modifié", all_level_three)
	var crafted := level_state.add_module(50, 5, "store", Vector2i(-1, -1), 0,
		{"R": 2, "G": 3, "B": 4})
	var install_crafted := level_state.place_from_store(crafted.id, Vector2i(5, 3))
	_check("module fabriqué installé", bool(install_crafted.get("ok", false)),
		str(install_crafted))
	_check("module fabriqué hors échelle du vaisseau",
		level_state.ship_level == 3 and crafted.level == 5)
	var badge_overlay := HangarOverlay.new()
	badge_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(badge_overlay)
	badge_overlay.set_state(level_state, crafted.id)
	_check("module fabriqué : badge FABRIQUÉ",
		badge_overlay.module_badge_text(crafted)
			== DataStore.get_text("UI_HANGAR_BADGE_CRAFTED"),
		badge_overlay.module_badge_text(crafted))
	var exported_crafted_hp := -1
	for raw in level_state.export_as3_ship().split("#"):
		var fields := raw.split(",")
		if fields.size() >= 7 and int(fields[0]) == 50:
			exported_crafted_hp = int(fields[5])
			break
	_check("export AS3 : PV de base du module fabriqué",
		exported_crafted_hp == int(catalog.stats_for(50, 5, crafted.crafted).get("HP", -1))
		and int(crafted.stat("HP", 0)) == exported_crafted_hp, str(exported_crafted_hp))
	var imported_state := ShipState.new(catalog)
	_check("import AS3 du vaisseau", imported_state.import_as3_ship(level_state.export_as3_ship()))
	var imported_crafted: ShipModule = null
	for value in imported_state.get_ship_modules():
		var installed := value as ShipModule
		if installed.type_id == 50:
			imported_crafted = installed
	_check("import AS3 : module fabriqué conservé",
		imported_crafted != null and imported_crafted.level == 5)
	var imported_base_hp := int(catalog.stats_for(50, 5, crafted.crafted).get("HP", 0))
	imported_state.crystals = 220
	imported_state.upgrade_ship()
	imported_state.upgrade_ship()
	_check("import AS3 : module fabriqué inchangé après montée",
		imported_state.ship_level == 3 and imported_crafted != null
		and int(imported_crafted.stat("HP", 0)) == imported_base_hp
		and imported_state.crystals == 0)
	var nuke := level_state.add_module(55, 3, "store")
	var install_nuke := level_state.place_from_store(nuke.id, Vector2i(3, 4))
	_check("module à bouton installé", bool(install_nuke.get("ok", false)),
		str(install_nuke))
	_check("module à bouton hors échelle du vaisseau",
		level_state.ship_level == 3 and nuke.level == 3)
	_check("module à bouton : badge SPÉCIAL",
		badge_overlay.module_badge_text(nuke)
			== DataStore.get_text("UI_HANGAR_BADGE_SPECIAL"),
		badge_overlay.module_badge_text(nuke))
	var nuke_hp_three := int(nuke.stat("HP", 0))
	var swap_store := level_state.add_module(15, 1, "store")
	var swap_in := level_state.swap_modules(level_three.id, swap_store.id)
	_check("échange stock/vaisseau : module inchangé",
		bool(swap_in.get("ok", false)) and swap_store.location == "ship"
		and swap_store.level == 1
		and int(swap_store.stat("HP", 0)) == int(catalog.stats_for(15, 1).get("HP", 0)))
	_check("échange vaisseau/stock : PV inchangés",
		level_three.location == "store" and int(level_three.stat("HP", 0)) == high_hp_two)
	var swap_back := level_state.swap_modules(level_three.id, swap_store.id)
	_check("échange retour : module inchangé",
		bool(swap_back.get("ok", false)) and level_three.location == "ship"
		and int(level_three.stat("HP", 0)) == high_hp_two)
	level_state.remove_to_store(level_three.id)
	_check("retirer un module ne baisse pas le vaisseau", level_state.ship_level == 3)
	_check("stock : PV du module inchangés",
		level_three.location == "store" and int(level_three.stat("HP", 0))
		== int(catalog.stats_for(10, 3).get("HP", 0)))
	var level_five := level_state.add_module(10, 5, "store")
	var install_five := level_state.place_from_store(level_five.id, Vector2i(3, 3))
	_check("module niveau 5 installé", bool(install_five.get("ok", false)),
		str(install_five))
	_check("module niveau 5 conservé au-dessus du vaisseau",
		level_state.ship_level == 3 and level_five.level == 5)
	var high_hp_three := int(level_five.stat("HP", 0))
	_check("module niveau 5 : PV de base",
		high_hp_three == int(catalog.stats_for(10, 5).get("HP", 0)))
	var upgrade_four := level_state.upgrade_ship()
	_check("bouton + : vaisseau niveau 4", bool(upgrade_four.get("ok", false))
		and level_state.ship_level == 4, str(upgrade_four))
	_check("coût du niveau 4 débité", int(upgrade_four.get("cost", 0)) == 200
		and level_state.crystals == 580, str(level_state.crystals))
	var all_level_four := true
	for value in level_state.get_ship_modules():
		var installed := value as ShipModule
		var expected := catalog.stats_for(installed.type_id, installed.level, installed.crafted)
		if int(installed.stat("HP", 0)) != int(expected.get("HP", 0)):
			all_level_four = false
	_check("niveau 4 : aucun module modifié", all_level_four)
	_check("module à bouton inchangé au niveau 4", nuke.level == 3)
	_check("module fabriqué : PV de base au niveau 4",
		int(crafted.stat("HP", 0)) == int(catalog.stats_for(50, crafted.level,
			crafted.crafted).get("HP", 0)))
	_check("module à bouton : PV de base au niveau 4",
		int(nuke.stat("HP", 0)) == int(catalog.stats_for(55, nuke.level).get("HP", 0)))
	_check("module à bouton : PV inchangés",
		nuke.level == 3 and int(nuke.stat("HP", 0)) == nuke_hp_three)
	_check("module niveau 5 : PV inchangés au niveau 4",
		level_five.level == 5 and int(level_five.stat("HP", 0)) == high_hp_three)
	var high_save := level_state.to_dict()
	var high_loaded := ShipState.new(catalog)
	_check("sauvegarde d'un module au-dessus du vaisseau", high_loaded.from_dict(high_save))
	var high_copy := high_loaded.get_module(level_five.id)
	var high_base := int(catalog.stats_for(10, 5).get("HP", 0))
	_check("module au-dessus rechargé à son niveau",
		high_copy != null and high_loaded.ship_level == 4 and high_copy.level == 5
		and int(high_copy.stat("HP", 0)) == high_base,
		str(high_copy.stat("HP", 0)) if high_copy != null else "absent")
	badge_overlay.free()
	var high_hp_four := int(level_five.stat("HP", 0))
	var upgrade_five := level_state.upgrade_ship()
	_check("bouton + : vaisseau niveau 5", bool(upgrade_five.get("ok", false))
		and level_state.ship_level == 5, str(upgrade_five))
	_check("coût du niveau 5 débité", int(upgrade_five.get("cost", 0)) == 270
		and level_state.crystals == 310, str(level_state.crystals))
	_check("module rattrapé : niveau et PV conservés",
		level_five.level == 5 and int(level_five.stat("HP", 0)) == high_hp_four)
	var all_level_five := true
	for value in level_state.get_ship_modules():
		var installed := value as ShipModule
		var expected := catalog.stats_for(installed.type_id, installed.level, installed.crafted)
		if int(installed.stat("HP", 0)) != int(expected.get("HP", 0)):
			all_level_five = false
	_check("niveau 5 : aucun module modifié", all_level_five)
	var high_state := ShipState.create_default(catalog)
	var high_rifle := high_state.add_module(10, 1, "store")
	var high_place := high_state.place_from_store(high_rifle.id, Vector2i(3, 2))
	_check("voie alternative : riffle niveau 1 installé",
		bool(high_place.get("ok", false)), str(high_place))
	var level_ten_unlocked := false
	for pair in high_state.unlocked_modules:
		if int(pair[0]) == 10 and int(pair[1]) >= 10:
			level_ten_unlocked = true
	_check("voie alternative : niveau 10 non débloqué", not level_ten_unlocked)
	high_state.crystals = 3800
	var high_costs := [80, 140, 200, 270, 360, 470, 600, 750, 930]
	var high_walk_ok := true
	var high_spent := 0
	for index in range(high_costs.size()):
		var high_result := high_state.upgrade_ship()
		high_spent += high_costs[index]
		if not bool(high_result.get("ok", false)) \
				or high_state.ship_level != index + 2 \
				or int(high_result.get("cost", 0)) != high_costs[index] \
				or high_state.crystals != 3800 - high_spent:
			high_walk_ok = false
	_check("paliers 2 à 10 : coûts exacts", high_walk_ok, str(high_state.crystals))
	_check("paliers 2 à 10 : total 3 800", high_state.ship_level == 10
		and high_state.crystals == 0
		and not bool(high_state.ship_upgrade_preview().get("ok", false)))
	_check("voie alternative : module niveau 1 conservé au niveau vaisseau 10",
		high_rifle.level == 1
		and int(high_rifle.stat("HP", 0)) == int(catalog.stats_for(10, 1).get("HP", 0)))
	var high_chassis_low: Texture2D = null
	var high_chassis_max: Texture2D = null
	for value in HangarAssets.module_layers(high_rifle, 1):
		if typeof(value) == TYPE_DICTIONARY and not bool((value as Dictionary).get("weapon", false)):
			high_chassis_low = (value as Dictionary).get("texture", null) as Texture2D
			break
	for value in HangarAssets.module_layers(high_rifle, 10):
		if typeof(value) == TYPE_DICTIONARY and not bool((value as Dictionary).get("weapon", false)):
			high_chassis_max = (value as Dictionary).get("texture", null) as Texture2D
			break
	_check("voie alternative : châssis de base au maximum",
		high_chassis_low != null and high_chassis_max != null
		and high_chassis_low != high_chassis_max)
	var top_label_state := ShipState.create_default(catalog)
	top_label_state.ship_level = 9
	var top_label_overlay := HangarOverlay.new()
	top_label_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(top_label_overlay)
	top_label_overlay.set_state(top_label_state, "")
	_check("bouton : coût haut affiché", top_label_overlay.ship_upgrade_label() == "+930",
		top_label_overlay.ship_upgrade_label())
	top_label_overlay.free()
	level_state.remove_to_store(level_five.id)
	var spare_laser := level_state.add_module(15, 1, "store")
	var install_spare := level_state.place_from_store(spare_laser.id, Vector2i(3, 3))
	_check("module bas niveau installé après amélioration",
		bool(install_spare.get("ok", false)) and spare_laser.level == 1, str(install_spare))
	_check("prix du module inchangé par le vaisseau",
		spare_laser.paid_price == 5 and spare_laser.price
		== int(catalog.stats_for(15, 1).get("price", -1)),
		"%d/%d" % [spare_laser.paid_price, spare_laser.price])
	var spare_refund := int(level_state.sell_preview(spare_laser.id).get("refund", -1))
	_check("revente sans valeur gratuite",
		spare_refund == ProgressRules.sell_price(5), str(spare_refund))
	var roundtrip := ShipState.new(catalog)
	_check("sauvegarde du niveau et du prix payé", roundtrip.from_dict(level_state.to_dict()))
	var spare_copy := roundtrip.get_module(spare_laser.id)
	_check("prix payé conservé après sauvegarde",
		spare_copy != null and spare_copy.level == 1 and spare_copy.paid_price == 5
		and roundtrip.ship_level == 5 and roundtrip.crystals == 310,
		str(spare_copy.paid_price if spare_copy != null else -1))
	var level_hp_grows := true
	for type_id in catalog.type_order:
		if int(type_id) == 50:
			continue
		for level in range(2, 11):
			var current_stats := catalog.stats_for(int(type_id), level)
			if current_stats.is_empty():
				break
			var previous := int(catalog.stats_for(int(type_id), level - 1).get("HP", -1))
			var current := int(current_stats.get("HP", -1))
			if current <= previous:
				level_hp_grows = false
	_check("PV croissants à chaque niveau pour tous les types", level_hp_grows)
	var saved_level := level_state.to_dict()
	_check("niveau sauvegardé", int(saved_level.get("shipLevel", 0)) == 5)
	var loaded_level := ShipState.new(catalog)
	_check("sauvegarde de niveau relue", loaded_level.from_dict(saved_level))
	var loaded_aligned := loaded_level.ship_level == 5
	for value in loaded_level.get_ship_modules():
		var installed := value as ShipModule
		var expected := catalog.stats_for(installed.type_id, installed.level, installed.crafted)
		if int(installed.stat("HP", 0)) != int(expected.get("HP", 0)):
			loaded_aligned = false
	_check("modules inchangés après rechargement", loaded_aligned)
	_start("vaisseau : modules strictement indépendants")
	var frozen := ShipState.create_default(catalog)
	var frozen_rifle := frozen.add_module(10, 1, "ship", Vector2i(3, 2))
	var frozen_crafted := frozen.add_module(50, 5, "ship", Vector2i(5, 2), 0,
		{"R": 2, "G": 3, "B": 4})
	var frozen_nuke := frozen.add_module(55, 3, "ship", Vector2i(3, 3))
	var frozen_store := frozen.add_module(15, 1, "store")
	_check("contrôle : modules standard, fabriqué et à bouton installés",
		frozen_rifle != null and frozen_crafted != null and frozen_nuke != null
		and frozen_store != null)
	var frozen_before := _module_snapshot(frozen)
	var frozen_chassis_one := _base_texture(HangarAssets.module_layers(frozen_rifle, 1))
	var frozen_chassis_two := _base_texture(HangarAssets.module_layers(frozen_rifle, 2))
	_check("châssis de base distinct entre niveaux 1 et 2",
		frozen_chassis_one != null and frozen_chassis_two != null
		and frozen_chassis_one != frozen_chassis_two)
	frozen.crystals = 3800
	var frozen_stable := true
	for _index in range(9):
		var result := frozen.upgrade_ship()
		if not bool(result.get("ok", false)) or _module_snapshot(frozen) != frozen_before:
			frozen_stable = false
	_check("neuf montées : niveaux, PV et prix strictement inchangés", frozen_stable)
	_check("neuf montées : vaisseau niveau 10",
		frozen.ship_level == ShipState.MAX_SHIP_LEVEL and frozen.crystals == 0)
	var frozen_chassis_max := _base_texture(
		HangarAssets.module_layers(frozen_rifle, frozen.ship_level))
	_check("châssis de base au niveau 10",
		frozen_chassis_max != null and frozen_chassis_max != frozen_chassis_one)
	var frozen_swap := frozen.swap_modules(frozen_rifle.id, frozen_store.id)
	_check("échange stock/vaisseau : instantané inchangé",
		bool(frozen_swap.get("ok", false)) and _module_snapshot(frozen) == frozen_before)
	frozen.remove_to_store(frozen_store.id)
	_check("retrait vers le stock : instantané inchangé",
		_module_snapshot(frozen) == frozen_before)
	var frozen_loaded := ShipState.new(catalog)
	_check("sauvegarde et relecture : instantané inchangé",
		frozen_loaded.from_dict(frozen.to_dict())
		and _module_snapshot(frozen_loaded) == frozen_before)

	_start("vaisseau : profil existant")
	var legacy := ShipState.create_default(catalog)
	legacy.ship_level = 5
	var legacy_rifle := legacy.add_module(10, 2, "store")
	legacy.place_from_store(legacy_rifle.id, Vector2i(3, 2))
	var legacy_laser := legacy.add_module(15, 5, "ship", Vector2i(5, 2))
	var legacy_before := _module_snapshot(legacy)
	var legacy_loaded := ShipState.new(catalog)
	_check("profil niveau 5 relu", legacy_loaded.from_dict(legacy.to_dict()))
	var legacy_laser_copy := legacy_loaded.get_module(legacy_laser.id) \
		if legacy_laser != null else null
	_check("profil niveau 5 : modules et stats inchangés au chargement",
		legacy_loaded.ship_level == 5
		and _module_snapshot(legacy_loaded) == legacy_before
		and legacy_laser_copy != null and legacy_laser_copy.level == 5)

	_start("sauvegarde de l'écran après achat payant")
	var economy_state := ShipState.create_default(catalog)
	economy_state.crystals = 200
	var economy_path := "user://hangar_ship_upgrade_test.json"
	for suffix in ["", ".bak", ".tmp"]:
		var stale := App.absolute_path(economy_path + suffix)
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(stale)
	var economy_hangar: Control = HANGAR_SCREEN.new()
	economy_hangar.size = Vector2(App.STAGE_SIZE)
	add_child(economy_hangar)
	economy_hangar.call("setup", {"state": economy_state, "savePath": economy_path})
	await get_tree().process_frame
	var economy_overlay := economy_hangar.get("overlay") as HangarOverlay
	var economy_press := InputEventMouseButton.new()
	economy_press.button_index = MOUSE_BUTTON_LEFT
	economy_press.pressed = true
	economy_press.position = HangarOverlay.SHIP_UPGRADE_RECT.get_center()
	economy_overlay.call("_gui_input", economy_press)
	var economy_release := economy_press.duplicate() as InputEventMouseButton
	economy_release.pressed = false
	economy_overlay.call("_gui_input", economy_release)
	_check("écran : achat payant appliqué",
		economy_state.ship_level == 2 and economy_state.crystals == 120,
		str(economy_state.crystals))
	var economy_reloaded := ShipState.new(catalog)
	_check("écran : sauvegarde relue", economy_reloaded.load_from_file(economy_path),
		economy_reloaded.error)
	_check("écran : niveau et solde persistés",
		economy_reloaded.ship_level == 2 and economy_reloaded.crystals == 120,
		"%d/%d" % [economy_reloaded.ship_level, economy_reloaded.crystals])
	for suffix in ["", ".bak", ".tmp"]:
		var saved := App.absolute_path(economy_path + suffix)
		if FileAccess.file_exists(saved):
			DirAccess.remove_absolute(saved)
	economy_hangar.queue_free()
	var old_level := saved_level.duplicate(true)
	old_level.erase("shipLevel")
	for entry in old_level.get("modules", []):
		if str(entry.get("location", "")) == "ship" \
				and not ShipState.SPECIAL_MODULE_TYPES.has(int(entry.get("type", -1))):
			entry["level"] = 1
			entry.erase("paidPrice")
			break
	var old_loaded := ShipState.new(catalog)
	_check("ancienne sauvegarde relue", old_loaded.from_dict(old_level))
	var old_derived := false
	for value in old_loaded.get_ship_modules():
		var installed := value as ShipModule
		if installed.level == 1:
			old_derived = true
	_check("ancienne sauvegarde : pas de niveau déduit des modules",
		old_loaded.ship_level == 1 and old_derived)
	var legacy_value_ok := true
	for entry in old_level.get("modules", []):
		if str(entry.get("location", "")) != "ship" or int(entry.get("level", 0)) != 1:
			continue
		var legacy_module := old_loaded.get_module(str(entry.get("id", "")))
		if legacy_module == null:
			continue
		legacy_value_ok = legacy_module.paid_price == int(catalog.stats_for(
			int(entry.get("type", -1)), 1).get("price", -1))
	_check("ancienne sauvegarde : valeur de revente d'origine", legacy_value_ok)

	_start("portée des armes et fond du hangar")
	var range_state := ShipState.create_catalog_demo(ModuleCatalog.new())
	var range_overlay := HangarOverlay.new()
	range_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(range_overlay)
	range_overlay.set_state(range_state, "")
	var range_layouts: Array[Vector2] = [
		Vector2(App.STAGE_SIZE), Vector2(1066.6667, 480.0),
	]
	var layouts_seen := 0
	var weapons_seen := 0
	var weapons_ok := true
	var weapons_detail := ""
	for range_layout in range_layouts:
		range_overlay.apply_stage_layout(range_layout)
		for module_value in range_state.get_ship_modules():
			var weapon := module_value as ShipModule
			if weapon == null or int(weapon.stat("damage", 0)) <= 0:
				continue
			weapons_seen += 1
			range_overlay.set_state(range_state, weapon.id)
			var range_radius := float(range_overlay.call("range_radius", weapon))
			var range_expected := float(weapon.stat("range", 0))
			var range_scale := float(range_overlay.call("_cell_scale"))
			if range_overlay.selected_module() != weapon \
					or range_radius <= 0.0 \
					or not is_equal_approx(range_radius, range_expected * range_scale):
				weapons_ok = false
				weapons_detail = "type %d (%s) : rayon=%.2f attendu=%.2f" % [weapon.type_id,
					str(range_layout), range_radius, range_expected * range_scale]
				break
		if not weapons_ok:
			break
		layouts_seen += 1
	_check("rayon de portée exact pour chaque arme sélectionnée",
		layouts_seen == range_layouts.size() and weapons_seen >= 6 and weapons_ok,
		"armes=%d %s" % [weapons_seen, weapons_detail])
	range_overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var spy_weapon: ShipModule = null
	for module_value in range_state.get_ship_modules():
		var candidate_weapon := module_value as ShipModule
		if candidate_weapon != null and int(candidate_weapon.stat("damage", 0)) > 0:
			spy_weapon = candidate_weapon
			break
	var range_spy := HudSpy.new()
	range_spy.size = Vector2(App.STAGE_SIZE)
	add_child(range_spy)
	range_spy.set_state(range_state, spy_weapon.id if spy_weapon != null else "")
	range_spy.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var spy_ok := false
	if spy_weapon != null and not spy_weapon.id.is_empty():
		var badge_text_found := false
		for text_value in range_spy.texts:
			if str(text_value).begins_with(
					DataStore.get_text("UI_HANGAR_STAT_RANGE") + " "):
				badge_text_found = true
		spy_ok = not badge_text_found
	_check("anneau de portée renforcé sans pastille hors HUD", spy_ok \
		and HangarOverlay.RANGE_LINE_COLOR.a >= 0.9 \
		and HangarOverlay.RANGE_GLOW_COLOR.a >= 0.2 \
		and HangarOverlay.RANGE_FILL_COLOR.a >= 0.08 \
		and HangarOverlay.RANGE_LINE_WIDTH >= 2.0 \
		and HangarOverlay.RANGE_GLOW_WIDTH >= 6.0)
	range_spy.queue_free()
	range_overlay.queue_free()
	var shade_screen: Control = HANGAR_SCREEN.new()
	shade_screen.size = Vector2(App.STAGE_SIZE)
	add_child(shade_screen)
	await get_tree().process_frame
	var background_rect := shade_screen.get("_background") as TextureRect
	var base_view := shade_screen.get("_base_view") as Control
	var shade_rect := shade_screen.get("_background_shade") as ColorRect
	var screen_overlay := shade_screen.get("overlay") as Control
	_check("arrière-plan du hangar assombri sous le HUD",
		background_rect != null and base_view != null and shade_rect != null
		and screen_overlay != null and shade_rect.visible
		and shade_rect.color.a >= 0.5 and shade_rect.color.get_luminance() < 0.1
		and shade_rect.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and background_rect.get_index() < base_view.get_index()
		and base_view.get_index() < shade_rect.get_index()
		and shade_rect.get_index() < screen_overlay.get_index(),
		"voile=%s" % str(shade_rect != null))
	shade_screen.size = Vector2(1920, 1080)
	shade_screen.call("_layout_stage")
	var hd_background: Texture2D = background_rect.texture if background_rect != null else null
	_check("fond de hangar HD utilisé en 1920 x 1080",
		hd_background != null and hd_background.get_width() >= 1600
		and hd_background.get_height() >= 900 and hd_background.get_image().has_mipmaps()
		and background_rect.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
		str(hd_background.get_size()) if hd_background != null else "absent")
	shade_screen.queue_free()
	await get_tree().process_frame

	_start("HUD dessiné")
	## Le HUD a déjà été remplacé une fois par des `pass` sans que ces tests
	## ne le voient : cet espion laisse le vrai `_draw` tourner et compte les
	## primitives partagées, pour qu'un seul peintre vidé fasse échouer la suite.
	var spy := HudSpy.new()
	var spy_state := ShipState.create_default(ModuleCatalog.new())
	spy_state.engineers = 3
	spy_state.containers.append({})
	spy.state = spy_state
	spy.size = Vector2(App.STAGE_SIZE)
	spy.set("_pinned_tip_key", "fuel")
	add_child(spy)
	spy.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var former_modules_rect := Rect2(554, 362, 60, 52)
	_check("panneaux du HUD dessinés", spy.panel_rects.has(HangarOverlay.DESCRIPTION_RECT)
		and spy.panel_rects.has(HangarOverlay.SELL_RECT)
		and spy.panel_rects.has(HangarOverlay.CONTAINER_RECT)
		and spy.panel_rects.has(HangarOverlay.TOP_FUEL_RECT)
		and spy.panel_rects.has(HangarOverlay.SHIP_LEVEL_RECT)
		and spy.panel_rects.has(HangarOverlay.TOP_PLANET_RECT)
		and spy.panel_rects.has(HangarOverlay.CRYSTAL_RECT)
		and spy.panel_rects.has(HangarOverlay.FARM_RECT), str(spy.panel_rects))
	_check("boutons d'action dessinés", spy.panel_rects.has(HangarOverlay.SETTINGS_RECT)
		and spy.panel_rects.has(HangarOverlay.SHOP_RECT)
		and spy.panel_rects.has(HangarOverlay.MAP_RECT)
		and not spy.panel_rects.has(former_modules_rect)
		and not spy.panel_rects.has(HangarOverlay.LAB_RECT), str(spy.panel_rects))
	_check("icônes du HUD dessinées", spy.icons.has("fuel") and spy.icons.has("capacity")
		and spy.icons.has("crew") and spy.icons.has("rocket") and spy.icons.has("planet")
		and spy.icons.has("crystal") and spy.icons.has("settings") and spy.icons.has("shop")
		and spy.icons.has("map") and spy.icons.has("rift"), str(spy.icons))
	_check("textes du HUD dessinés",
		spy.texts.has(DataStore.get_text("UI_HANGAR_CRYSTALS"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_LAUNCH"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_SELL"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_FARM_TITLE"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_FARM_SUBTITLE"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_FUEL"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_CAPACITY"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_MODULES"))
		and spy.texts.has(DataStore.get_text("UI_HANGAR_SHIP")), str(spy.texts))
	var spy_store_modules := spy_state.get_store_modules()
	var spy_badges_ok := spy.level_badges.size() == spy_store_modules.size() \
		and spy_store_modules.size() >= 2
	if spy_badges_ok:
		for spy_store_index in range(spy_store_modules.size()):
			var spy_stored: ShipModule = spy_store_modules[spy_store_index]
			var spy_badge_center := spy.call("_store_position", spy_store_index,
				spy_store_modules.size()) as Vector2
			var spy_badge_rect := spy.call("store_level_badge_rect", spy_badge_center,
				spy_store_modules.size(), str(spy_stored.level)) as Rect2
			var spy_badge_found := false
			for spy_entry in spy.level_badges:
				if (spy_entry["rect"] as Rect2) == spy_badge_rect \
						and str(spy_entry["text"]) == str(spy_stored.level):
					spy_badge_found = true
					break
			if not spy_badge_found:
				spy_badges_ok = false
	_check("pastilles de niveau du stock dessinées avec le niveau du module", spy_badges_ok,
		"%s" % str(spy.level_badges))
	spy_state.engineers = 4
	spy.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	spy.set("_pinned_tip_key", "")
	spy.queue_redraw()
	await get_tree().process_frame
	_check("bouton atelier avec quatre ingénieurs",
		spy.panel_rects.has(HangarOverlay.LAB_RECT), str(spy.panel_rects))
	spy.queue_free()

	_start("CONFIGS : sauvegarde, chargement et comparaison")
	var config_state := ShipState.create_default(catalog)
	var config_overlay := HangarOverlay.new()
	config_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(config_overlay)
	config_overlay.set_state(config_state, "")
	var config_changes := [0]
	config_overlay.state_changed.connect(func() -> void: config_changes[0] = int(config_changes[0]) + 1)
	var open_point: Vector2 = (config_overlay.call("config_button_rect") as Rect2).get_center()
	config_overlay.call("_begin_press", open_point)
	config_overlay.call("_end_press", open_point)
	_check("clic sur CONFIGS ouvre le panneau", bool(config_overlay.call("configs_open")))
	_check("panneau CONFIGS sans sauvegarde d'état", int(config_changes[0]) == 0)
	var cancel_save: Vector2 = (config_overlay.call("config_action_rect", 2, "save") as Rect2).get_center()
	config_overlay.call("_begin_press", cancel_save)
	config_overlay.call("_cancel_drag")
	config_overlay.call("_end_press", cancel_save)
	_check("appui CONFIGS annulé ne sauvegarde rien",
		SHIP_CONFIGS.is_empty_slot(config_state, 2) and int(config_changes[0]) == 0)
	var config_launches := [0]
	config_overlay.launch_requested.connect(func() -> void: config_launches[0] = int(config_launches[0]) + 1)
	var ship_before_modal: ShipModule = config_state.get_ship_modules()[0]
	config_overlay.set("selected_id", ship_before_modal.id)
	config_overlay.set("_focus_key", "launch")
	config_overlay.set("_focus_visible", true)
	var config_joy_a := InputEventJoypadButton.new()
	config_joy_a.button_index = JOY_BUTTON_A
	config_joy_a.pressed = true
	var config_joy_x := InputEventJoypadButton.new()
	config_joy_x.button_index = JOY_BUTTON_X
	config_joy_x.pressed = true
	var config_joy_motion := InputEventJoypadMotion.new()
	config_joy_motion.axis = JOY_AXIS_LEFT_X
	config_joy_motion.axis_value = 1.0
	var consumed_a: bool = config_overlay.call("_handle_joy_button", config_joy_a)
	var consumed_x: bool = config_overlay.call("_handle_joy_button", config_joy_x)
	var consumed_motion: bool = config_overlay.call("_handle_joy_motion", config_joy_motion)
	_check("manette bloquée derrière le panneau CONFIGS",
		consumed_a and consumed_x and consumed_motion and int(config_launches[0]) == 0
		and config_state.get_module(ship_before_modal.id).location == "ship"
		and bool(config_overlay.call("configs_open")))
	config_overlay.set("selected_id", "")
	var save_zero: Vector2 = (config_overlay.call("config_action_rect", 0, "save") as Rect2).get_center()
	config_overlay.call("_begin_press", save_zero)
	config_overlay.call("_end_press", save_zero)
	_check("sauvegarde du slot 0 depuis le panneau",
		not SHIP_CONFIGS.is_empty_slot(config_state, 0) and int(config_changes[0]) == 1
		and SHIP_CONFIGS.stored_name(config_state, 0).is_empty()
		and SHIP_CONFIGS.slot_name(config_state, 0) == SHIP_CONFIGS.default_name(0),
		str(config_state.ship_configs[0]))
	var config_rifle := _store_module_in(config_state, 10)
	var placed_config := config_state.place_from_store(config_rifle.id, Vector2i(3, 2)) if config_rifle != null else {}
	_check("module ajouté pour la seconde configuration",
		bool(placed_config.get("ok", false)), str(placed_config))
	var save_one: Vector2 = (config_overlay.call("config_action_rect", 1, "save") as Rect2).get_center()
	config_overlay.call("_begin_press", save_one)
	config_overlay.call("_end_press", save_one)
	_check("sauvegarde du slot 1 avec le module en plus",
		not SHIP_CONFIGS.is_empty_slot(config_state, 1) and int(config_changes[0]) == 2)
	var b_zero: Vector2 = (config_overlay.call("config_action_rect", 0, "b") as Rect2).get_center()
	config_overlay.call("_begin_press", b_zero)
	config_overlay.call("_end_press", b_zero)
	var compare_a := int(config_overlay.get("_configs_compare_a"))
	var compare_b := int(config_overlay.get("_configs_compare_b"))
	_check("toggles A/B toujours distincts",
		compare_a != compare_b and compare_b == 0, "%d / %d" % [compare_a, compare_b])
	var a_zero: Vector2 = (config_overlay.call("config_action_rect", 0, "a") as Rect2).get_center()
	config_overlay.call("_begin_press", a_zero)
	config_overlay.call("_end_press", a_zero)
	compare_a = int(config_overlay.get("_configs_compare_a"))
	compare_b = int(config_overlay.get("_configs_compare_b"))
	_check("sélection A du slot 0 bascule B sans doublon",
		compare_a == 0 and compare_b != 0 and compare_a != compare_b,
		"%d / %d" % [compare_a, compare_b])
	var load_zero: Vector2 = (config_overlay.call("config_action_rect", 0, "load") as Rect2).get_center()
	config_overlay.call("_begin_press", load_zero)
	config_overlay.call("_end_press", load_zero)
	_check("chargement du slot 0 depuis le panneau",
		config_state.get_module(config_rifle.id).location == "store"
		and config_state.grid.module_at(Vector2i(3, 2)).is_empty()
		and int(config_changes[0]) == 3
		and str(config_overlay.get("_configs_status"))
			== DataStore.get_text("UI_CONFIG_LOADED", "default") % 1,
		str(config_overlay.get("_configs_status")))
	var before_empty := config_state.to_json()
	var load_two: Vector2 = (config_overlay.call("config_action_rect", 2, "load") as Rect2).get_center()
	config_overlay.call("_begin_press", load_two)
	config_overlay.call("_end_press", load_two)
	_check("chargement d'un slot vide refusé avec message",
		int(config_changes[0]) == 3 and config_state.to_json() == before_empty
		and str(config_overlay.get("_configs_status"))
			== DataStore.get_text("UI_CONFIG_ERR_EMPTY", "default"),
		str(config_overlay.get("_configs_status")))
	var slot_one_modules: Array = config_state.ship_configs[1].get("modules", [])
	for index in range(slot_one_modules.size()):
		var entry: Dictionary = slot_one_modules[index]
		if str(entry.get("id", "")) == config_rifle.id:
			entry["id"] = "module-disparu"
	var loading_one: Vector2 = (config_overlay.call("config_action_rect", 1, "load") as Rect2).get_center()
	before_empty = config_state.to_json()
	config_overlay.call("_begin_press", loading_one)
	config_overlay.call("_end_press", loading_one)
	_check("module manquant : message dédié sans mutation",
		int(config_changes[0]) == 3 and config_state.to_json() == before_empty
		and str(config_overlay.get("_configs_status"))
			== DataStore.get_text("UI_CONFIG_ERR_MISSING", "default"),
		str(config_overlay.get("_configs_status")))
	var invalid_slot: Dictionary = (config_state.ship_configs[0] as Dictionary).duplicate(true)
	var invalid_modules: Array = invalid_slot.get("modules", [])
	if not invalid_modules.is_empty():
		(invalid_modules[0] as Dictionary)["cell"] = [0, 0]
	config_state.ship_configs[2] = invalid_slot
	before_empty = config_state.to_json()
	config_overlay.call("_begin_press", load_two)
	config_overlay.call("_end_press", load_two)
	_check("configuration invalide : message dédié sans mutation",
		int(config_changes[0]) == 3 and config_state.to_json() == before_empty
		and str(config_overlay.get("_configs_status"))
			== DataStore.get_text("UI_CONFIG_ERR_INVALID", "default"),
		str(config_overlay.get("_configs_status")))
	var close_point: Vector2 = (config_overlay.call("config_close_rect") as Rect2).get_center()
	config_overlay.call("_begin_press", close_point)
	config_overlay.call("_end_press", close_point)
	_check("la croix ferme le panneau", not bool(config_overlay.call("configs_open")))
	config_overlay.call("_toggle_configs")
	config_overlay.call("_handle_back_input")
	_check("Échap/retour ferme le panneau", not bool(config_overlay.call("configs_open")))
	config_overlay.call("_toggle_configs")
	var config_joy_b := InputEventJoypadButton.new()
	config_joy_b.button_index = JOY_BUTTON_B
	config_joy_b.pressed = true
	var consumed_b: bool = config_overlay.call("_handle_joy_button", config_joy_b)
	_check("manette B ferme le panneau CONFIGS",
		consumed_b and not bool(config_overlay.call("configs_open")))
	config_overlay.queue_free()
	await get_tree().process_frame

	_start("atelier : comparaison, clavier et retours visuels")
	var cmp_state := ShipState.create_default(catalog)
	cmp_state.engineers = 7
	cmp_state.crystals_r = 4
	cmp_state.crystals_g = 4
	cmp_state.crystals_b = 4
	var cmp_result: Dictionary = cmp_state.craft_module(2, 2, 2)
	_check("module fabriqué de référence possédé", bool(cmp_result.get("ok", false)),
		str(cmp_result))
	cmp_state.engineers = 4
	cmp_state.crystals_r = 2
	cmp_state.crystals_g = 2
	cmp_state.crystals_b = 2
	var cmp_craft := CraftOverlay.new()
	cmp_craft.size = Vector2(App.STAGE_SIZE)
	add_child(cmp_craft)
	cmp_craft.set_state(cmp_state)
	for color in ["R", "G", "B"]:
		cmp_craft.call("add", color)
	var cmp_delta: Dictionary = cmp_craft.call("preview_comparison")
	_check("atelier : comparaison avec le meilleur module possédé",
		cmp_delta.has("HP") and int(cmp_delta["HP"]) < 0, str(cmp_delta))
	var cmp_before := cmp_state.get_store_modules().size()
	cmp_craft.call("_activate", "ok")
	_check("atelier : OK ouvre la confirmation",
		cmp_craft.confirm_open() and cmp_state.get_store_modules().size() == cmp_before)
	_check("atelier : textes de confirmation renseignés",
		not cmp_craft.confirm_title_text().is_empty()
		and not cmp_craft.confirm_text_value().is_empty())
	var cmp_esc := InputEventKey.new()
	cmp_esc.keycode = KEY_ESCAPE
	cmp_esc.physical_keycode = KEY_ESCAPE
	cmp_esc.pressed = true
	cmp_craft.call("_handle_key", cmp_esc)
	_check("atelier : Échap ferme la confirmation sans quitter",
		not cmp_craft.confirm_open() and cmp_state.get_store_modules().size() == cmp_before)
	cmp_craft.call("_activate", "ok")
	cmp_craft.call("_handle_joypad_button", JOY_BUTTON_B)
	_check("atelier : B annule à la manette",
		not cmp_craft.confirm_open() and cmp_state.get_store_modules().size() == cmp_before)
	cmp_craft.call("_activate", "ok")
	cmp_craft.call("_handle_joypad_button", JOY_BUTTON_A)
	_check("atelier : A valide la fabrication à la manette",
		not cmp_craft.confirm_open()
		and cmp_state.get_store_modules().size() == cmp_before + 1
		and cmp_craft.preview_module() == null)
	_check("atelier : éclats de réussite actifs",
		float(cmp_craft.get("_craft_fx_timer")) > 0.0)
	cmp_craft.queue_free()

	_start("hangar : animations, comparaison et retours visuels")
	var fx_state := ShipState.create_default(catalog)
	fx_state.crystals = 500
	fx_state.max_completed_level = 128
	var fx_overlay := HangarOverlay.new()
	fx_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(fx_overlay)
	fx_overlay.set_render_mode(false)
	fx_overlay.set_state(fx_state, "")
	fx_overlay.set("_redraw_accum", 0.0)
	fx_overlay.call("_process", 0.02)
	_check("redessin du hangar plafonné à 30 i/s",
		float(fx_overlay.get("_redraw_accum")) > 0.0
		and float(fx_overlay.get("_redraw_accum")) < HangarOverlay.ANIMATION_INTERVAL)
	fx_overlay.call("_process", 0.02)
	_check("le compteur de redessin repart après un intervalle",
		is_zero_approx(float(fx_overlay.get("_redraw_accum"))))
	fx_overlay.set("_upgrade_fx_timer", HangarOverlay.UPGRADE_FX_DURATION)
	fx_overlay.call("_process", 0.2)
	_check("éclats d'amélioration décroissent",
		is_equal_approx(float(fx_overlay.get("_upgrade_fx_timer")),
			HangarOverlay.UPGRADE_FX_DURATION - 0.2))
	fx_overlay.set_render_mode(true)
	_check("le mode rendu coupe les effets du hangar",
		is_zero_approx(float(fx_overlay.get("_upgrade_fx_timer")))
		and is_zero_approx(float(fx_overlay.get("_redraw_accum"))))
	fx_overlay.set_render_mode(false)
	var fx_level_before := fx_state.ship_level
	fx_overlay.call("_upgrade_ship")
	_check("amélioration du vaisseau : effet de montée déclenché",
		fx_state.ship_level == fx_level_before + 1
		and is_equal_approx(float(fx_overlay.get("_upgrade_fx_timer")),
			HangarOverlay.UPGRADE_FX_DURATION),
		"niveau %d, timer %s" % [fx_state.ship_level,
			str(fx_overlay.get("_upgrade_fx_timer"))])
	var fx_store := fx_state.get_store_modules()
	var fx_rifle: ShipModule = null
	for value in fx_store:
		if (value as ShipModule).type_id == 10:
			fx_rifle = value as ShipModule
			break
	var fx_delta: String = str(fx_overlay.call("install_preview_delta", fx_rifle)) \
		if fx_rifle != null else ""
	_check("aperçu d'installation : écart de statistiques affiché",
		fx_rifle != null and not fx_delta.is_empty(), fx_delta)
	fx_overlay.queue_free()
	await get_tree().process_frame

	var report := {
		"ok": _failures == 0,
		"checks": _checks,
		"failures": _failures,
		"failureDetails": _cases,
	}
	var output := App.report_path("hangar/hangar-ui-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("HANGAR_UI_REPORT " + JSON.stringify(report))
	await get_tree().process_frame
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if _failures == 0 else 1)




func _store_module(type_id: int) -> ShipModule:
	return _store_module_in(_state, type_id)


func _store_module_in(state: ShipState, type_id: int) -> ShipModule:
	for module in state.get_store_modules():
		if module.type_id == type_id:
			return module
	return null


func _store_index(module_id: String) -> int:
	return _store_index_in(_state, module_id)


func _store_index_in(state: ShipState, module_id: String) -> int:
	for index in range(state.get_store_modules().size()):
		if state.get_store_modules()[index].id == module_id:
			return index
	return 0


func _module_snapshot(state: ShipState) -> String:
	## Toutes les propriétés propres d'un module, sans position : un niveau de
	## vaisseau, un échange ou un rangement ne doit jamais les modifier.
	var entries: Array = []
	for module_value in state.modules.values():
		var module: ShipModule = module_value
		entries.append({
			"id": module.id,
			"type": module.type_id,
			"level": module.level,
			"stats": module.stats.duplicate(true),
			"price": module.price,
			"paidPrice": module.paid_price,
			"crafted": module.crafted.duplicate(true),
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["id"]) < str(b["id"]))
	return JSON.stringify(entries, "", false)


static func _base_texture(layers: Array) -> Texture2D:
	for value in layers:
		if typeof(value) == TYPE_DICTIONARY \
				and not bool((value as Dictionary).get("weapon", false)):
			return (value as Dictionary).get("texture", null) as Texture2D
	return null


## Espion de dessin : laisse le vrai `_draw` peindre et retient seulement les
## primitives partagées. Un seul peintre remplacé par `pass` laisse alors son
## panneau, son icône ou son texte manquant, et la suite échoue.
class HudSpy extends HangarOverlay:
	var panel_rects: Array[Rect2] = []
	var texts: Array[String] = []
	var icons: Array[String] = []
	var level_badges: Array = []

	func _draw_panel(rect: Rect2, _fill: Color, _border: Color) -> void:
		panel_rects.append(rect)

	func _paint_store_level_badge(canvas: CanvasItem, rect: Rect2, text: String,
			font_size: int) -> void:
		## L'espion laisse le vrai dessin s'exécuter (voile, liseré, numéro) et
		## retient seulement ce qui a été peint, sans doublon entre deux frames.
		super._paint_store_level_badge(canvas, rect, text, font_size)
		for entry in level_badges:
			if (entry["rect"] as Rect2) == rect and str(entry["text"]) == text:
				return
		level_badges.append({"rect": rect, "text": text})

	func _hud_text(_position: Vector2, text: String, _size: int, _color: Color,
			_width: float = -1.0,
			_alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
		texts.append(text)

	func _draw_hud_icon(kind: String, _center: Vector2, _radius: float,
			_color: Color) -> void:
		icons.append(kind)
