extends "res://scripts/hangar/hangar_flow_tests.gd"
## Tests d'intégration de la couche interactive du hangar.
##
## Ils passent par les mêmes gestionnaires que la souris et le tactile
## (`_begin_press` / `_move_pointer` / `_end_press`) sans dépendre du rendu.
## Le dernier cas clique sur LAUNCH et vérifie la route `game`.
## Lancer :
##   godot --headless --path . -- --verify-hangar-ui


func _ready() -> void:
	_run()


func _run() -> void:
	catalog = ModuleCatalog.new()
	_state = ShipState.create_default(catalog)
	_overlay = HangarOverlay.new()
	_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(_overlay)
	_overlay.set_state(_state, "")
	await get_tree().process_frame

	await _run_analysis_and_hud()
	await _run_store_and_drag()
	await _run_launch_and_screens()
	_run_sell()
	await _run_ship_level()
	await _run_weapon_range()
	await _run_hud_configs_fx()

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

func _run_sell() -> void:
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

func _run_ship_level() -> void:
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

func _run_hud_configs_fx() -> void:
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
