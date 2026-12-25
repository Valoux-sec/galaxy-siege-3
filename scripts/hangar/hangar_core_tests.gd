extends Node

## Base partagée de la suite du hangar : helpers, espion de dessin et cas HUD.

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

var catalog: ModuleCatalog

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

func _run_analysis_and_hud() -> void:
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

func _run_store_and_drag() -> void:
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
