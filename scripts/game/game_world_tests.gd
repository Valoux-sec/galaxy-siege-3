extends "res://scripts/game/game_combat_tests.gd"


func _container_nodes(environment: EnvironmentController) -> Array:
	var result: Array = []
	for value in environment.resources:
		var node := value as ResourceNode
		if node != null and node.kind == "res_cont":
			result.append(node)
	return result


func _remove_container_test_save() -> void:
	for suffix in ["", ".tmp", ".prev", ".bak"]:
		var absolute := App.absolute_path(CONTAINER_TEST_SAVE + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _test_container_persistence() -> void:
	## Une planète forcée à deux caisses : on ramasse chacune à son tour, on
	## sauvegarde le profil et on recharge. L’autre caisse doit rester au même
	## endroit, sans régénération, quel que soit l’ordre de ramassage.
	_start("caisses garanties et aléatoires après sauvegarde")
	var base := _controller(_default_state(), 2)
	var level_data := base.environment.level.duplicate(true)
	level_data["containerChance"] = 1.0
	var terrain := base.environment.terrain
	var grabber := _module_of_type(base, 25)
	_check("grappin disponible pour le test des caisses", grabber != null)
	if grabber == null:
		_end()
		return
	for pick_index in range(2):
		var profile := _default_state()
		grabber.loaded_items.clear()
		grabber.current_loading = 0
		var environment := EnvironmentController.new()
		environment.setup(level_data, terrain, profile)
		var crates := _container_nodes(environment)
		_check("niveau 2 forcé : deux caisses", crates.size() == 2, str(crates.size()))
		if crates.size() != 2:
			continue
		var picked := crates[pick_index] as ResourceNode
		var survivor := crates[1 - pick_index] as ResourceNode
		var picked_label := "première" if pick_index == 0 else "seconde"
		var survivor_label := "seconde" if pick_index == 0 else "première"
		var expected_position := survivor.position
		picked.state = "tractor"
		picked.module_id = grabber.id
		picked.position = grabber.position
		environment.update(base.ship, base.state)
		_check("%s prise : une seule caisse restante" % picked_label,
			environment.resource_count("res_cont") == 1,
			str(environment.resource_count("res_cont")))
		_check("%s chargée dans le grappin" % picked_label,
			grabber.loaded_items.has("res_cont"))
		var expected_snapshot := environment.snapshot_resources()
		_remove_container_test_save()
		_check("profil sauvegardé après la prise %s" % picked_label,
			profile.save_to_file(CONTAINER_TEST_SAVE), profile.error)
		var loaded := ShipState.new(catalog)
		_check("profil rechargé après la prise %s" % picked_label,
			loaded.load_from_file(CONTAINER_TEST_SAVE), loaded.error)
		_check("ressources restantes sauvegardées avec la prise %s" % picked_label,
			loaded.has_level_resources(2, 0))
		_check("instantané complet sauvegardé après la prise %s" % picked_label,
			JSON.stringify(loaded.saved_level_resources(2, 0))
				== JSON.stringify(expected_snapshot))
		var reloaded_environment := EnvironmentController.new()
		reloaded_environment.setup(level_data, terrain, loaded)
		var remaining := _container_nodes(reloaded_environment)
		_check("%s restante disponible après rechargement" % survivor_label,
			remaining.size() == 1, str(remaining.size()))
		if remaining.size() == 1:
			_check("%s restante au même endroit" % survivor_label,
				(remaining[0] as ResourceNode).position.is_equal_approx(expected_position),
				"%s != %s" % [str((remaining[0] as ResourceNode).position),
					str(expected_position)])
		_check("instantané complet restauré après la prise %s" % picked_label,
			JSON.stringify(reloaded_environment.snapshot_resources())
				== JSON.stringify(expected_snapshot))
		_check("aucune caisse régénérée après la prise %s" % picked_label,
			reloaded_environment.resource_count("res_cont") == 1,
			str(reloaded_environment.resource_count("res_cont")))
	_remove_container_test_save()
	_end()


func _test_container_supply() -> void:
	_start("conteneurs par niveau")
	var profile := _default_state()
	var controller := _controller(profile)
	var container_count := controller.environment.resource_count("res_cont")
	_check("au moins un conteneur garanti par niveau", container_count >= 1,
		str(container_count))
	var level_two := _controller(_default_state(), 2)
	var level_two_count := level_two.environment.resource_count("res_cont")
	_check("niveau 2 : caisse garantie et second tirage",
		level_two_count >= 1 and level_two_count <= 2, str(level_two_count))
	var sample_ok := true
	for level_x in [0, 1, 2, 4, 42, 127]:
		var sample := _controller(_default_state(), level_x)
		if sample.environment.resource_count("res_cont") < 1:
			sample_ok = false
	_check("caisse garantie sur un échantillon de niveaux", sample_ok)
	var forced_level := level_two.environment.level.duplicate(true)
	forced_level["containerChance"] = 1.0
	var forced_env := EnvironmentController.new()
	forced_env.setup(forced_level, level_two.environment.terrain, _default_state())
	_check("second tirage garanti à 100 %",
		forced_env.resource_count("res_cont") == 2,
		str(forced_env.resource_count("res_cont")))
	var without_bonus := level_two.environment.level.duplicate(true)
	without_bonus["containerChance"] = 0.0
	var without_bonus_env := EnvironmentController.new()
	without_bonus_env.setup(without_bonus, level_two.environment.terrain, _default_state())
	_check("pas de second tirage à 0 %",
		without_bonus_env.resource_count("res_cont") == 1,
		str(without_bonus_env.resource_count("res_cont")))
	var snapshot := controller.environment.snapshot_resources()
	profile.store_level_resources(0, 0, snapshot)
	var restored := _controller(profile)
	_check("conteneur restauré exactement",
		restored.environment.resource_count("res_cont") == container_count,
		"%d != %d" % [restored.environment.resource_count("res_cont"), container_count])
	_check("ressources restaurées sans régénération",
		JSON.stringify(restored.environment.snapshot_resources())
			== JSON.stringify(snapshot))
	var node: ResourceNode = null
	for value in restored.environment.resources:
		if (value as ResourceNode).kind == "res_cont":
			node = value
			break
	var grabber := _module_of_type(restored, 25)
	if node != null and grabber != null:
		restored.environment._collect(node, grabber, restored.ship, restored.state)
	var remaining_kinds: Array = []
	var restored_snapshot: Variant = profile.saved_level_resources(0, 0)
	if restored_snapshot is Array:
		for entry in restored_snapshot:
			remaining_kinds.append(str((entry as Dictionary).get("kind", "")))
	_check("caisse retirée de l'instantané au ramassage",
		profile.has_level_resources(0, 0) and not remaining_kinds.has("res_cont"),
		str(remaining_kinds))
	var paused := _controller(profile)
	_check("niveau 0 : reprise sans caisse régénérée",
		paused.environment.resource_count("res_cont") == 0,
		str(paused.environment.resource_count("res_cont")))
	profile.complete_level(0, 0)
	var replay := _controller(profile)
	_check("caisse garantie non rejouable après victoire",
		replay.environment.resource_count("res_cont") == 0,
		str(replay.environment.resource_count("res_cont")))
	var legacy := _default_state()
	legacy.store_level_resources(0, 0, [{"kind": "res_C", "x": 120.0, "y": 120.0}])
	var resumed := _controller(legacy)
	_check("ancienne sauvegarde : aucun rattrapage de caisse",
		resumed.environment.resource_count("res_cont") == 0,
		str(resumed.environment.resource_count("res_cont")))
	_end()


func _square_clear(terrain: TerrainGenerator, center: Vector2, half: Vector2) -> bool:
	if terrain == null:
		return true
	var size := terrain.world_size()
	if center.x - half.x < 0.0 or center.y - half.y < 0.0 \
			or center.x + half.x > size.x or center.y + half.y > size.y:
		return false
	for gx in [-1.0, 0.0, 1.0]:
		for gy in [-1.0, 0.0, 1.0]:
			var sample := center + Vector2(half.x * float(gx), half.y * float(gy))
			if terrain.is_ground_world(sample):
				return false
	return true


func _point_footprint_clear(terrain: TerrainGenerator, center: Vector2,
		kind: String = "res_C") -> bool:
	## Emprise réellement dessinée de l'objet (échelle et oscillation comprises).
	return _square_clear(terrain, center, ResourceNode.draw_half_extent(kind))


func _resource_footprint_clear(environment: EnvironmentController,
		node: ResourceNode) -> bool:
	if node == null or environment == null:
		return false
	return _point_footprint_clear(environment.terrain, node.position, node.kind)


func _test_resource_borders() -> void:
	_start("objets hors des bordures")
	var level_manager := LevelManager.new()
	var initial_ok := true
	var initial_total := 0
	for level_x in range(128):
		var data: Dictionary = level_manager.load_level(level_x, 0)
		var env := EnvironmentController.new()
		env.setup(data, level_manager.terrain, _default_state())
		for value in env.resources:
			var node := value as ResourceNode
			if node == null:
				continue
			initial_total += 1
			if not _resource_footprint_clear(env, node):
				initial_ok = false
		env.resources.clear()
	_check("génération : aucun objet dans les bordures",
		initial_ok and initial_total > 0, str(initial_total))
	var controller := _controller(_default_state(), 0)
	var environment := controller.environment
	var terrain := environment.terrain
	environment.resources.clear()
	var wall := terrain.cell_center(0, 0)
	var enemy_drop := environment.spawn_enemy_drop("res_C", wall,
		Vector2(2.0, 0.0))
	_check("butin d'ennemi tué dans une bordure : replacé dans l'espace libre",
		enemy_drop != null and _resource_footprint_clear(environment, enemy_drop),
		str(enemy_drop.position) if enemy_drop != null else "absent")
	environment.resources.clear()
	var dropped_items := environment.drop_items(["res_C", "res_R", "res_G", "res_B",
		"res_f", "res_cont", "res_aust", "res_enginer"], wall)
	var items_ok := dropped_items.size() == 8
	for value in dropped_items:
		var node := value as ResourceNode
		if node == null or not _resource_footprint_clear(environment, node):
			items_ok = false
	_check("grappin détruit près d'une bordure : objets replacés hors bordures",
		items_ok, str(dropped_items.size()))
	environment.resources.clear()
	var moving_start := Vector2(-1, -1)
	var clearance := ResourceNode.clearance_half("res_C")
	for cell_y in range(terrain.height):
		for cell_x in range(2, terrain.width):
			if terrain.is_ground_cell(cell_x, cell_y) \
					or not terrain.is_ground_cell(cell_x - 2, cell_y):
				continue
			var center := terrain.cell_center(cell_x, cell_y)
			if _square_clear(terrain, center, clearance):
				moving_start = center
				break
		if moving_start.x >= 0.0:
			break
	var moving_node: ResourceNode = null
	var fast_enough := false
	if moving_start.x >= 0.0:
		moving_node = environment.spawn_enemy_drop("res_C", moving_start,
			Vector2(-8.0, 0.0))
		fast_enough = moving_node.position.is_equal_approx(moving_start) \
			and moving_node.velocity.x < -7.9
	var stayed_clear := moving_node != null and fast_enough
	if moving_node != null:
		for _step in range(240):
			environment.update(controller.ship, controller.state)
			if not _resource_footprint_clear(environment, moving_node):
				stayed_clear = false
				break
	_check("butin lancé vers une bordure : jamais dans le terrain",
		stayed_clear, str(moving_node.position) if moving_node != null else "absent")
	_check("butin lancé vers une bordure : s'arrête dans l'espace libre",
		moving_node != null and moving_node.state == "idle" \
			and _resource_footprint_clear(environment, moving_node),
		str(moving_node.state) if moving_node != null else "absent")
	environment.resources.clear()
	var pulled := ResourceNode.new()
	pulled.setup("res_C", moving_start)
	environment.resources.append(pulled)
	for _step in range(160):
		environment._step_resource(pulled, Vector2(-4.2, 0.0))
	var held := ResourceNode.new()
	held.setup("res_C", moving_start)
	environment.resources.append(held)
	environment._place_resource_safely(held, wall)
	_check("objet tracté ou tenu vers une bordure : reste hors du terrain",
		_resource_footprint_clear(environment, pulled)
			and _resource_footprint_clear(environment, held),
		"%s / %s" % [str(pulled.position), str(held.position)])
	var profile := _default_state()
	profile.store_level_resources(0, 0, [
		{"kind": "res_C", "x": wall.x, "y": wall.y},
		{"kind": "res_cont", "x": wall.x + 50.0, "y": wall.y},
	])
	var restored := EnvironmentController.new()
	restored.setup(level_manager.load_level(0, 0), level_manager.terrain, profile)
	var restored_kinds := {}
	var restored_ok := restored.resources.size() == 2
	for value in restored.resources:
		var node := value as ResourceNode
		if node == null:
			continue
		restored_kinds[node.kind] = true
		if not _resource_footprint_clear(restored, node):
			restored_ok = false
	restored_ok = restored_ok \
		and restored_kinds.has("res_C") and restored_kinds.has("res_cont")
	_check("sauvegarde : butin dans une bordure replacé dans l'espace libre",
		restored_ok, str(restored.resources.size()))
	var cleaned_value: Variant = profile.saved_level_resources(0, 0)
	var cleaned_ok := cleaned_value is Array and (cleaned_value as Array).size() == 2
	if cleaned_ok:
		for entry_value in (cleaned_value as Array):
			if not (entry_value is Dictionary):
				cleaned_ok = false
				continue
			var entry := entry_value as Dictionary
			var point := Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))
			if not _point_footprint_clear(restored.terrain, point,
					str(entry.get("kind", "res_C"))):
				cleaned_ok = false
	_check("sauvegarde : instantané nettoyé hors bordures", cleaned_ok)
	_end()


func _test_resources() -> void:
	_start("ressources et grappin")
	var controller := _controller(_default_state())
	_check("ressources générées", controller.environment.resources.size() > 0,
		str(controller.environment.resources.size()))
	if controller.environment.resources.is_empty():
		_end()
		return
	var first_position := (controller.environment.resources[0] as ResourceNode).position
	var second := _controller(_default_state())
	_check("positions déterministes", not second.environment.resources.is_empty()
		and (second.environment.resources[0] as ResourceNode).position.is_equal_approx(first_position))
	controller.environment.resources.clear()
	var grabber := _module_of_type(controller, 25)
	_check("grappin présent", grabber != null)
	if grabber == null:
		_end()
		return
	var fuel_before := controller.ship.current_fuel
	var fuel_node := ResourceNode.new()
	fuel_node.setup("res_f", grabber.position + Vector2(30, 0))
	controller.environment.resources.append(fuel_node)
	for _index in range(80):
		controller.step()
	_check("carburant ramassé", controller.environment.fuel_collected == 1,
		"%.2f -> %.2f" % [fuel_before, controller.ship.current_fuel])
	_check("carburant maintenu", controller.ship.current_fuel > fuel_before - 0.5,
		"%.2f -> %.2f" % [fuel_before, controller.ship.current_fuel])
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	for _index in range(10):
		var crystal := ResourceNode.new()
		crystal.setup("res_C", grabber.position + Vector2(24 + _index * 2, 0))
		controller.environment.resources.append(crystal)
	for _index in range(180):
		controller.step()
	_check("capacité du grappin respectée", grabber.current_loading <= grabber.capacity,
		"%d / %d" % [grabber.current_loading, grabber.capacity])
	_check("au moins une ressource stockée", grabber.current_loading > 0,
		str(grabber.current_loading))
	_check("cristaux comptés", controller.environment.crystals_collected >= 0)
	# La pince est un enfant du module : elle doit suivre le vaisseau, sinon
	# le fil s'allonge démesurément et la collecte ne se termine jamais.
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var carried := ResourceNode.new()
	carried.setup("res_C", grabber.position + Vector2(40, 0))
	controller.environment.resources.append(carried)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	for _index in range(6):
		controller.environment.update(controller.ship, controller.state)
	var entries := controller.environment.taker_entries(grabber.id)
	var claw_before := grabber.position
	if not entries.is_empty():
		claw_before = (entries[0] as Dictionary).get("pos", grabber.position)
	var module_before := grabber.position
	controller.ship.position += Vector2(0, -30)
	controller.ship.update_module_positions()
	controller.environment.update(controller.ship, controller.state)
	var claw_after := grabber.position
	if not entries.is_empty():
		claw_after = (entries[0] as Dictionary).get("pos", grabber.position)
	var ship_step := grabber.position - module_before
	_check("grappin solidaire du vaisseau en vol",
		not entries.is_empty()
		and (claw_after - claw_before).distance_to(ship_step) <= 2.0,
		str((claw_after - claw_before) - ship_step))
	# `r` oriente la pince vers sa cible depuis sa position courante.
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var oriented := ResourceNode.new()
	oriented.setup("res_C", grabber.position + Vector2(60, 0))
	controller.environment.resources.append(oriented)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	for _index in range(4):
		controller.environment.update(controller.ship, controller.state)
	entries = controller.environment.taker_entries(grabber.id)
	var art_rotation := controller.ship.rotation + HangarAssets.MODULE_ART_ROTATION
	var claw_world := grabber.position
	if not entries.is_empty():
		claw_world = (entries[0] as Dictionary).get("pos", grabber.position)
	var expected_heading := (oriented.position - claw_world).rotated(
		-art_rotation).angle()
	_check("pince orientée vers sa cible", not entries.is_empty()
		and absf(wrapf(float((entries[0] as Dictionary).get("heading", 0.0))
			- expected_heading, -PI, PI)) < 0.1,
		str((entries[0] as Dictionary).get("heading", 0.0) if not entries.is_empty() else 0.0))
	# Taker.update garde la ressource 15 frames dans la pince fermée avant
	# d'entamer le retour.
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var held := ResourceNode.new()
	held.setup("res_C", grabber.position + Vector2(-30, 0))
	controller.environment.resources.append(held)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	var grabbed := false
	for _index in range(30):
		controller.environment.update(controller.ship, controller.state)
		if str((entries[0] as Dictionary).get("phase", "")) == "retract":
			grabbed = true
			break
	var still := 0
	for _index in range(15):
		var before_hold: Vector2 = (entries[0] as Dictionary).get("pos", grabber.position)
		controller.environment.update(controller.ship, controller.state)
		if (entries[0] as Dictionary).get("pos", grabber.position).distance_to(
				before_hold) < 0.01:
			still += 1
	_check("pince immobile 15 frames", grabbed and still == 15
		and str((entries[0] as Dictionary).get("phase", "")) == "retract", str(still))
	var hold_position: Vector2 = (entries[0] as Dictionary).get("pos", grabber.position)
	controller.environment.update(controller.ship, controller.state)
	_check("pince repart après la pause", str((entries[0] as Dictionary).get(
		"phase", "")) == "retract" and (entries[0] as Dictionary).get("pos",
		grabber.position).distance_to(hold_position) > 0.5)
	# Taker2 (niveaux 2-3) : inertie (soustraction de la vitesse vaisseau)
	# puis collecte, même en vol.
	grabber.level = 2
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var swept := ResourceNode.new()
	swept.setup("res_C", grabber.position + Vector2(30, 0))
	controller.environment.resources.append(swept)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	controller.ship.velocity = Vector2(1, 0)
	var max_speed := 0.0
	for _index in range(8):
		controller.ship.position += Vector2(1, 0)
		controller.ship.update_module_positions()
		controller.environment.update(controller.ship, controller.state)
		max_speed = maxf(max_speed, ((entries[0] as Dictionary).get(
			"speed", Vector2.ZERO) as Vector2).length())
	_check("Taker2 inertiel", max_speed > 0.2, "%.2f" % max_speed)
	for _index in range(160):
		controller.environment.update(controller.ship, controller.state)
		if not controller.environment.resources.has(swept):
			break
	var taker2_ok := not controller.environment.resources.has(swept) \
		and grabber.current_loading > 0
	# TakerMagnet (niveau 4+) : aucune entrée de pince n'est créée et aucune
	# tige n'est dessinée ; l'aimant fixe sur le vaisseau attire quand même.
	grabber.level = 4
	controller.environment.takers.clear()
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var magnet_crystal := ResourceNode.new()
	magnet_crystal.setup("res_C", grabber.position + Vector2(0, -30))
	controller.environment.resources.append(magnet_crystal)
	for _index in range(40):
		controller.environment.update(controller.ship, controller.state)
		if not controller.environment.resources.has(magnet_crystal):
			break
	var probe_crystal := ResourceNode.new()
	probe_crystal.setup("res_C", grabber.position + Vector2(0, -40))
	controller.environment.resources.append(probe_crystal)
	controller.environment.update(controller.ship, controller.state)
	var draw_probe := GrabberDrawProbe.new()
	draw_probe.controller = controller
	draw_probe.call("_draw_grabbers")
	var extension_draws := draw_probe.texture_draws
	draw_probe.free()
	var magnet_ok := not controller.environment.resources.has(magnet_crystal) \
		and grabber.current_loading > 0 \
		and controller.environment.taker_entries(grabber.id).is_empty() \
		and extension_draws == 0
	_check("Taker2 et aimant niveau 4 : collecte sans tige ni copie",
		taker2_ok and magnet_ok, "dessins=%d" % extension_draws)
	# Drones 2-3 : aucun dessin au repos (ni drone, ni flamme) ; la flamme
	# n'apparaît qu'en vol, derrière chaque drone, quand la phase n'est plus
	# idle. Le niveau 3 a deux drones, donc deux flammes.
	var drones_rest_ok := true
	var drones_flight_ok := true
	var drones_detail := ""
	for drone_level in [2, 3]:
		var expected_drones := 2 if drone_level == 3 else 1
		grabber.level = drone_level
		controller.environment.takers.clear()
		controller.environment.resources.clear()
		grabber.current_loading = 0
		grabber.loaded_items.clear()
		controller.environment.update(controller.ship, controller.state)
		var rest_probe := GrabberDrawProbe.new()
		rest_probe.controller = controller
		rest_probe.call("_draw_grabbers")
		var rest_draws := rest_probe.texture_draws
		rest_probe.free()
		var flight_probe := GrabberDrawProbe.new()
		flight_probe.controller = controller
		var drone_entries := controller.environment.taker_entries(grabber.id)
		for value in drone_entries:
			(value as Dictionary)["phase"] = "extend"
		flight_probe.call("_draw_grabbers")
		var flight_flame := HangarAssets.grabber_flame_art()
		var flight_flames := flight_probe.textures.count(flight_flame) \
			if flight_flame != null else 0
		var flight_bodies := flight_probe.textures.count(
			HangarAssets.EQUIPMENT.texture(25,drone_level,2))
		var flight_draws := flight_probe.texture_draws
		flight_probe.free()
		drones_rest_ok = drones_rest_ok and rest_draws == 0 \
			and drone_entries.size() == expected_drones
		drones_flight_ok = drones_flight_ok \
			and flight_draws == expected_drones * 2 \
			and flight_flames == expected_drones \
			and flight_bodies == expected_drones
		drones_detail += "N%d repos=%d vol=%d flammes=%d drones=%d " % [
			drone_level, rest_draws, flight_draws, flight_flames, flight_bodies]
	_check("drones 2-3 : aucune flamme au repos, flamme en vol",
		drones_rest_ok and drones_flight_ok, drones_detail.strip_edges())
	_end()


func _test_background_variety() -> void:
	_start("variété des fonds et du terrain")
	_check("huit ambiances de secteur", TILESETS.ZONE_PALETTES.size() == 8,
		str(TILESETS.ZONE_PALETTES.size()))
	var accents: Dictionary = {}
	var terrains: Dictionary = {}
	for palette_value in TILESETS.ZONE_PALETTES:
		var palette := palette_value as Dictionary
		var accent := palette.get("accent", Color.BLACK) as Color
		accents[accent.to_html()] = true
		var terrain_color := palette.get("terrain", Color.BLACK) as Color
		terrains[terrain_color.to_html()] = true
	_check("ambiances de couleurs distinctes",
		accents.size() == 8 and terrains.size() == 8,
		"%d accents" % accents.size())
	_check("ambiance par tranche de 16 niveaux",
		TILESETS.zone_index(0) == 0 and TILESETS.zone_index(15) == 0
		and TILESETS.zone_index(16) == 1 and TILESETS.zone_index(127) == 7
		and (TILESETS.zone_palette(0)["accent"] as Color)
			!= (TILESETS.zone_palette(16)["accent"] as Color))
	var second_ok := true
	for level_value in range(128):
		if HangarAssets.nebula_index(GAME_VIEW.accent_nebula_key(level_value)) \
				== HangarAssets.nebula_index(level_value):
			second_ok = false
	_check("nébuleuse secondaire différente de la principale", second_ok)
	var deterministic := true
	var uniform_ok := true
	for level_value in [0, 15, 16, 47, 48, 95, 112, 127]:
		var expected := TILESETS.zone_palette(level_value)["terrain"] as Color
		var first: Color = GAME_VIEW.terrain_tint(level_value)
		var again: Color = GAME_VIEW.terrain_tint(level_value)
		if first != expected or first != again:
			deterministic = false
		if first.r > 0.999 and first.g > 0.999 and first.b > 0.999:
			uniform_ok = false
	_check("terrain : teinte stable et unie par secteur",
		deterministic and uniform_ok)
	var single_ok := true
	for zone_index in range(TILESETS.ZONE_PALETTES.size()):
		var zone_tint := GAME_VIEW.terrain_tint(zone_index * TILESETS.ZONE_LEVELS)
		for offset in range(TILESETS.ZONE_LEVELS):
			if GAME_VIEW.terrain_tint(
					zone_index * TILESETS.ZONE_LEVELS + offset) != zone_tint:
				single_ok = false
	_check("terrain : une seule couleur pour tout le secteur", single_ok)
	var zone_a: Color = GAME_VIEW.terrain_tint(0)
	var zone_b: Color = GAME_VIEW.terrain_tint(16)
	_check("terrain : couleur différente selon le secteur", zone_a != zone_b)
	var readable_ok := true
	for palette_value in TILESETS.ZONE_PALETTES:
		var tint := (palette_value as Dictionary).get("terrain", Color.BLACK) as Color
		if tint.get_luminance() < 0.35 or tint.get_luminance() > 0.92:
			readable_ok = false
	_check("terrain : teintes lisibles et bornées", readable_ok)
	var pure_tint: Color = GAME_VIEW.terrain_tint(32)
	_check("terrain : couleur pleine sans contour ajouté",
		pure_tint.a == 1.0 and pure_tint != Color.WHITE
		and pure_tint != Color.BLACK)
	var probe_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	probe_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	probe_image.set_pixel(0, 0, Color(1.0, 0.0, 0.0, 1.0))
	probe_image.set_pixel(1, 0, Color(0.35, 0.08, 0.08, 1.0))
	probe_image.set_pixel(0, 1, Color(0.0, 1.0, 0.0, 0.0))
	var probe_texture := ImageTexture.create_from_image(probe_image)
	var view := GAME_VIEW.new()
	var varied := view._variation_atlas(probe_texture)
	var varied_again := view._variation_atlas(probe_texture)
	var neutral_atlas := false
	var alpha_atlas := false
	if varied != null:
		var result := varied.get_image()
		if result != null and not result.is_empty():
			var bright := result.get_pixel(0, 0)
			var dark := result.get_pixel(1, 0)
			var clear := result.get_pixel(0, 1)
			neutral_atlas = is_equal_approx(bright.r, bright.g) \
				and is_equal_approx(bright.g, bright.b) \
				and bright.r > dark.r and bright.r > 0.6 and dark.r > 0.05
			alpha_atlas = clear.a < 0.01 and bright.a > 0.99 \
				and is_equal_approx(clear.r, clear.g) \
				and is_equal_approx(clear.g, clear.b)
	_check("atlas de variation : luminance neutre", neutral_atlas)
	_check("atlas de variation : alpha gardé et cache",
		alpha_atlas and varied != null and varied == varied_again)
	view.free()
	var pulse_values: Dictionary = {}
	var pulse_ok := true
	for frame_value in range(0, 240, 15):
		var pulse_value := GAME_VIEW.sparkle_alpha(frame_value, 0.7, 0.09)
		if pulse_value < 0.0 or pulse_value > 1.0:
			pulse_ok = false
		pulse_values[snappedf(pulse_value, 0.001)] = true
	_check("animations : pulsation bornée et variée",
		pulse_ok and pulse_values.size() >= 6
		and GAME_VIEW.sparkle_alpha(42, 0.7, 0.09)
			== GAME_VIEW.sparkle_alpha(42, 0.7, 0.09),
		"%d valeurs" % pulse_values.size())
	_check("animations : alerte coque et carburant",
		GAME_VIEW.danger_strength(1.0, 1.0) == 0.0
		and GAME_VIEW.danger_strength(0.5, 1.0) > 0.0
		and GAME_VIEW.danger_strength(1.0, 0.1) > 0.0
		and GAME_VIEW.danger_strength(0.0, 1.0) == 1.0
		and GAME_VIEW.danger_strength(1.0, 0.0)
			< GAME_VIEW.danger_strength(0.0, 1.0))
	_end()


func _test_level_environments() -> void:
	## Environnements de niveau : attribution distincte, télégraphes lisibles,
	## effets de jeu réels et budget visuel mobile borné.
	_start("environnements de niveau")
	var levels := LevelManager.new()
	_check("environnements : 128 niveaux chargés",
		levels.load_data() and int(levels.data.get("count", 0)) == 128,
		levels.error)
	var tutorial_clear := true
	for level_x in range(LevelEnvironment.TUTORIAL_LEVELS):
		if LevelEnvironment.kind_for_level(level_x) != LevelEnvironment.Kind.NONE:
			tutorial_clear = false
	_check("environnements : niveaux 0 à 2 neutres", tutorial_clear)
	var kind_counts := {"asteroids": 0, "turbulence": 0, "gravity": 0}
	var triples_distinct := true
	for level_x in range(LevelEnvironment.TUTORIAL_LEVELS, 128):
		var kind := LevelEnvironment.kind_for_level(level_x)
		var kind_name := LevelEnvironment.kind_name_for(kind)
		kind_counts[kind_name] = int(kind_counts.get(kind_name, 0)) + 1
		if level_x >= LevelEnvironment.TUTORIAL_LEVELS + 2:
			var first := LevelEnvironment.kind_for_level(level_x - 2)
			var second := LevelEnvironment.kind_for_level(level_x - 1)
			if first == second or second == kind or first == kind:
				triples_distinct = false
	_check("environnements : trois types répartis sur 125 niveaux",
		int(kind_counts["asteroids"]) >= 30 and int(kind_counts["turbulence"]) >= 30
		and int(kind_counts["gravity"]) >= 30
		and int(kind_counts["asteroids"]) + int(kind_counts["turbulence"])
			+ int(kind_counts["gravity"]) == 125,
		str(kind_counts))
	_check("environnements : trois niveaux consécutifs distincts",
		triples_distinct)
	var det_a := LevelEnvironment.new()
	det_a.setup(levels.load_level(42))
	var det_b := LevelEnvironment.new()
	det_b.setup(levels.load_level(42))
	_check("environnements : attribution déterministe",
		det_a.kind == det_b.kind
		and det_a.kind == LevelEnvironment.kind_for_level(42)
		and LevelEnvironment.kind_for_level(3) == LevelEnvironment.Kind.ASTEROIDS
		and LevelEnvironment.kind_for_level(4) == LevelEnvironment.Kind.TURBULENCE
		and LevelEnvironment.kind_for_level(5) == LevelEnvironment.Kind.GRAVITY
		and LevelEnvironment.kind_for_level(6) == LevelEnvironment.Kind.ASTEROIDS)

	# Isolation : Faille et tests de boss gardent l'environnement neutre.
	var farm_controller := GameController.new()
	_controllers.append(farm_controller)
	_check("environnements : Faille chargée",
		farm_controller.setup_farm(_default_state(), 999))
	_check("environnements : Faille neutre",
		farm_controller.level_environment.kind == LevelEnvironment.Kind.NONE
		and farm_controller.level_environment.kind_name == "none")
	var disabled_controller := GameController.new()
	disabled_controller.environments_enabled = false
	_controllers.append(disabled_controller)
	_check("environnements : désactivation pour les tests de boss",
		disabled_controller.setup(_default_state(), 5)
		and disabled_controller.level_environment.kind == LevelEnvironment.Kind.NONE)
	var far_environment := LevelEnvironment.new()
	far_environment.setup(levels.load_level(127))
	var near_environment := LevelEnvironment.new()
	near_environment.setup(levels.load_level(3))
	_check("environnements : intensité bornée et croissante",
		near_environment.intensity >= LevelEnvironment.INTENSITY_MIN
		and near_environment.intensity <= LevelEnvironment.INTENSITY_MAX
		and far_environment.intensity > near_environment.intensity
		and far_environment.intensity <= LevelEnvironment.INTENSITY_MAX,
		"%.2f -> %.2f" % [near_environment.intensity,
			far_environment.intensity])

	# Astéroïdes : annonce, entrée, plafond, impact, tir et tir ennemi.
	var rock_controller := _controller(_default_state(), 3)
	var rocks := rock_controller.level_environment
	var env_camera := Vector2(40.0, 400.0)
	_check("astéroïdes : niveau 3 configuré",
		rocks.kind == LevelEnvironment.Kind.ASTEROIDS
		and rocks.kind_name == "asteroids"
		and rocks.asteroid_phase == "wait")
	var telegraph_steps := 0
	var rock_callback := Callable(rock_controller, "damage_ship_module")
	while rocks.asteroid_phase == "wait" and telegraph_steps < 1000:
		rocks.update(rock_controller.ship, env_camera, rock_callback)
		telegraph_steps += 1
	var telegraph_lane := float(rocks.asteroid_telegraph.get("lane_y", 0.0))
	var telegraph_direction := float(rocks.asteroid_telegraph.get("direction", 0.0))
	var expected_wave := int(rocks.asteroid_telegraph.get("count", 0))
	_check("astéroïdes : vague annoncée avant l'entrée",
		rocks.asteroid_phase == "telegraph"
		and telegraph_steps == LevelEnvironment.ASTEROID_FIRST_DELAY
		and expected_wave >= 1
		and telegraph_lane > env_camera.y and telegraph_lane < env_camera.y + 480.0,
		"%d pas, couloir %.0f" % [telegraph_steps, telegraph_lane])
	var entry_steps := 0
	while rocks.asteroids.is_empty() and entry_steps < 300:
		rocks.update(rock_controller.ship, env_camera, rock_callback)
		entry_steps += 1
	var entry_ok := rocks.asteroids.size() == expected_wave and not rocks.asteroids.is_empty()
	for value in rocks.asteroids:
		var rock := value as Dictionary
		if absf((rock["position"] as Vector2).y - telegraph_lane) > 60.0:
			entry_ok = false
		if signf((rock["velocity"] as Vector2).x) != signf(telegraph_direction):
			entry_ok = false
	_check("astéroïdes : entrée par le bord annoncé",
		entry_ok and entry_steps == LevelEnvironment.ASTEROID_TELEGRAPH,
		"%d pas, %d rochers" % [entry_steps, rocks.asteroids.size()])
	_check("astéroïdes : télégraphe retiré après l'entrée",
		rocks.asteroid_telegraph.is_empty()
		and rocks.asteroid_phase == "wait"
		and rocks.asteroid_wave == 1)
	var snapshot := rock_controller.snapshot()
	var snapshot_env: Dictionary = snapshot.get("levelEnvironment", {}) as Dictionary
	_check("environnements : résumé sérialisable",
		str(snapshot_env.get("kind", "")) == "asteroids"
		and int(snapshot_env.get("asteroidSpawned", 0)) == expected_wave)
	var margin_env := LevelEnvironment.new()
	margin_env.setup(levels.load_level(3))
	margin_env.view_margin = 123.0
	margin_env._begin_asteroid_telegraph(env_camera)
	margin_env._spawn_asteroid_wave(env_camera)
	var margin_ok := not margin_env.asteroids.is_empty()
	for value in margin_env.asteroids:
		var margin_rock := value as Dictionary
		var screen_x := (margin_rock["position"] as Vector2).x - env_camera.x
		var margin_radius := float(margin_rock["radius"])
		if signf((margin_rock["velocity"] as Vector2).x) > 0.0:
			margin_ok = margin_ok and screen_x <= -123.0 - margin_radius \
				- LevelEnvironment.ASTEROID_EDGE_MARGIN + 0.01
		else:
			margin_ok = margin_ok and screen_x >= 820.0 + 123.0 + margin_radius \
				+ LevelEnvironment.ASTEROID_EDGE_MARGIN - 0.01
	_check("astéroïdes : départ hors du cadre visible 20:9", margin_ok)
	var cap_env := LevelEnvironment.new()
	cap_env.setup(levels.load_level(3))
	for _index in range(12):
		cap_env._begin_asteroid_telegraph(env_camera)
		cap_env._spawn_asteroid_wave(env_camera)
	_check("astéroïdes : plafond mobile de 8 rochers",
		cap_env.asteroids.size() == LevelEnvironment.MAX_ASTEROIDS
		and LevelEnvironment.MAX_ASTEROIDS <= 8,
		str(cap_env.asteroids.size()))
	var impact_env := LevelEnvironment.new()
	impact_env.setup(levels.load_level(3))
	impact_env._begin_asteroid_telegraph(env_camera)
	impact_env._spawn_asteroid_wave(env_camera)
	impact_env.asteroids.resize(1)
	var impact_ship := _controller(_default_state(), 0).ship
	var impact_module: GameShipModule = null
	for value in impact_ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive:
			impact_module = module
			break
	var impact_ok := false
	var module_hp_before := 0
	if impact_module != null:
		module_hp_before = impact_module.hp
		var impact_rock := impact_env.asteroids[0] as Dictionary
		impact_rock["position"] = impact_module.position
		impact_rock["velocity"] = Vector2.ZERO
		impact_env.update(impact_ship, env_camera,
			Callable(_controllers[_controllers.size() - 1], "damage_ship_module"))
		impact_ok = impact_module.hp < module_hp_before \
			and impact_env.asteroid_hits == 1 \
			and impact_env.asteroids.is_empty() \
			and impact_env.events.size() == 1
	_check("astéroïdes : impact retire des PV au module", impact_ok,
		"%d -> %d" % [module_hp_before,
			impact_module.hp if impact_module != null else 0])
	var shot_env := LevelEnvironment.new()
	shot_env.setup(levels.load_level(3))
	shot_env._begin_asteroid_telegraph(env_camera)
	shot_env._spawn_asteroid_wave(env_camera)
	shot_env.asteroids.resize(1)
	var shot_rock := shot_env.asteroids[0] as Dictionary
	shot_rock["hp"] = 1
	var shot_position := shot_rock["position"] as Vector2
	var shot_system := ProjectileSystem.new()
	var shot_bullet := shot_system.spawn_test_bullet(shot_position - Vector2(10, 0),
		0.0, 4, 0, null)
	shot_bullet.previous_position = shot_position - Vector2(8, 0)
	shot_bullet.position = shot_position
	var shot_effects: Array = []
	shot_env.resolve_projectile_hits(shot_system, shot_effects)
	_check("astéroïdes : un tir allié détruit le rocher",
		shot_env.asteroid_shots == 1 and shot_env.asteroid_destroyed == 1
		and shot_env.asteroids.is_empty() and shot_bullet.finished
		and shot_effects.size() == 1)
	var shot_env_enemy := LevelEnvironment.new()
	shot_env_enemy.setup(levels.load_level(3))
	shot_env_enemy._begin_asteroid_telegraph(env_camera)
	shot_env_enemy._spawn_asteroid_wave(env_camera)
	shot_env_enemy.asteroids.resize(1)
	var enemy_rock := shot_env_enemy.asteroids[0] as Dictionary
	var enemy_rock_position := enemy_rock["position"] as Vector2
	var enemy_system := ProjectileSystem.new()
	var enemy_bullet := enemy_system.spawn_enemy_projectile(enemy_rock_position,
		0.0, 1, 0, null)
	enemy_bullet.previous_position = enemy_rock_position - Vector2(6, 0)
	enemy_bullet.position = enemy_rock_position
	shot_env_enemy.resolve_projectile_hits(enemy_system, [])
	_check("astéroïdes : les tirs ennemis traversent",
		shot_env_enemy.asteroids.size() == 1 and not enemy_bullet.finished
		and shot_env_enemy.asteroid_destroyed == 0)

	# Turbulence : calme, annonce sans poussée, rafale le long du vent.
	var wind_controller := _controller(_default_state(), 4)
	var wind := wind_controller.level_environment
	_check("turbulence : niveau 4 configuré",
		wind.kind == LevelEnvironment.Kind.TURBULENCE
		and wind.kind_name == "turbulence"
		and wind.turbulence_phase == "calm")
	var wind_ship := wind_controller.ship
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	_check("turbulence : calme sans force",
		wind_ship.velocity == Vector2.ZERO and not wind.turbulence_forced)
	var wind_steps := 0
	var wind_callback := Callable(wind_controller, "damage_ship_module")
	while wind.turbulence_phase == "calm" and wind_steps < 600:
		wind.update(wind_ship, env_camera, wind_callback)
		wind_steps += 1
	var warned_direction := wind.turbulence_direction
	_check("turbulence : rafale annoncée avant de pousser",
		wind.turbulence_phase == "warning"
		and wind_steps == LevelEnvironment.TURBULENCE_FIRST_CALM
		and warned_direction.length() > 0.99)
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	_check("turbulence : annonce sans poussée",
		wind_ship.velocity == Vector2.ZERO and not wind.turbulence_forced)
	var warning_steps := 0
	while wind.turbulence_phase == "warning" and warning_steps < 300:
		wind.update(wind_ship, env_camera, wind_callback)
		warning_steps += 1
	_check("turbulence : rafale trois secondes après l'annonce",
		wind.turbulence_phase == "gust"
		and warning_steps == LevelEnvironment.TURBULENCE_TELEGRAPH
		and wind.turbulence_direction.is_equal_approx(warned_direction)
		and wind.turbulence_cycles == 1)
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	var expected_push := warned_direction * (LevelEnvironment.TURBULENCE_FORCE
		* wind.intensity)
	_check("turbulence : poussée lisible le long du vent",
		wind.turbulence_forced and wind_ship.velocity.is_equal_approx(expected_push),
		str(wind_ship.velocity))
	var gust_steps := 0
	while wind.turbulence_phase == "gust" and gust_steps < 300:
		wind.update(wind_ship, env_camera, wind_callback)
		gust_steps += 1
	_check("turbulence : retour au calme",
		wind.turbulence_phase == "calm"
		and gust_steps == LevelEnvironment.TURBULENCE_GUST
		and wind.turbulence_cycles == 1)
	var wind_step_controller := _controller(_default_state(), 4)
	wind_step_controller.set_input({})
	_check("turbulence : compteur initial à zéro",
		wind_step_controller.level_environment.frames == 0)
	wind_step_controller.step()
	_check("turbulence : le pas de jeu avance l'environnement",
		wind_step_controller.level_environment.frames == 1)

	# Gravité : deux puits alignés, attraction dans le rayon, nulle dehors.
	var grav_controller := _controller(_default_state(), 5)
	var grav := grav_controller.level_environment
	_check("gravité : niveau 5 configuré",
		grav.kind == LevelEnvironment.Kind.GRAVITY
		and grav.kind_name == "gravity")
	var wells_ok := grav.gravity_wells.size() == LevelEnvironment.GRAVITY_WELL_COUNT
	for value in grav.gravity_wells:
		var well := value as Dictionary
		var well_position := well["position"] as Vector2
		if absf(well_position.x - grav.world_center_x) > 0.1:
			wells_ok = false
		if float(well["radius"]) != LevelEnvironment.GRAVITY_RADIUS:
			wells_ok = false
		if well_position.y <= 0.0 or well_position.y >= grav.world_size.y:
			wells_ok = false
	_check("gravité : deux puits alignés dans le couloir central", wells_ok)
	var first_well := grav.gravity_wells[0] as Dictionary
	var well_center := first_well["position"] as Vector2
	var grav_ship := grav_controller.ship
	grav_ship.position = well_center + Vector2(LevelEnvironment.GRAVITY_RADIUS * 0.5, 0.0)
	grav_ship.update_module_positions()
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	var expected_pull := (well_center - grav_ship.position).normalized() \
		* (LevelEnvironment.GRAVITY_FORCE * grav.intensity)
	_check("gravité : attraction constante vers le puits",
		grav.gravity_in_field and grav.gravity_field_index == 0
		and grav_ship.velocity.is_equal_approx(expected_pull),
		str(grav_ship.velocity))
	grav_ship.position = well_center \
		+ Vector2(LevelEnvironment.GRAVITY_RADIUS + 30.0, 0.0)
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	_check("gravité : nulle hors du rayon",
		not grav.gravity_in_field and grav_ship.velocity == Vector2.ZERO)
	grav_ship.position = well_center
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	_check("gravité : centre du puits actif sans force nulle",
		grav.gravity_in_field and grav.gravity_field_index == 0
		and grav_ship.velocity == Vector2.ZERO)
	grav_ship.position = well_center + Vector2(LevelEnvironment.GRAVITY_RADIUS * 0.5, 0.0)
	grav_ship.update_module_positions()
	grav_ship.velocity = Vector2.ZERO
	grav_controller.set_input({})
	var toward_well := (well_center - grav_ship.position).normalized()
	grav_controller.step()
	_check("gravité : le pas de jeu attire le vaisseau",
		grav_controller.ship.velocity.dot(toward_well) > 0.0)

	# Budget visuel mobile, HUD et libellés EN/FR/RU.
	_check("environnements : repères visibles dans tous les profils",
		GAME_VIEW.environment_cue_visible("low")
		and GAME_VIEW.environment_cue_visible("medium")
		and GAME_VIEW.environment_cue_visible("high"))
	_check("environnements : traînées de rafale bornées",
		GAME_VIEW.environment_streak_count("low")
			<= GAME_VIEW.environment_streak_count("medium")
		and GAME_VIEW.environment_streak_count("medium")
			<= GAME_VIEW.environment_streak_count("high")
		and GAME_VIEW.environment_streak_count("low") >= 4
		and GAME_VIEW.environment_streak_count("low")
			< GAME_VIEW.environment_streak_count("high")
		and GAME_VIEW.environment_streak_count("high") <= 12)
	var hud_env := LevelEnvironment.new()
	hud_env.setup(levels.load_level(4))
	var hud_keys_ok := hud_env.hud_visible() \
		and hud_env.name_key() == "UI_ENV_TURBULENCE" \
		and hud_env.intro_key() == "UI_ENV_INTRO_TURBULENCE" \
		and hud_env.intro_visible() \
		and hud_env.hud_status_key() == "UI_ENV_STATUS_CLEAR" \
		and not hud_env.hud_alert()
	hud_env.turbulence_phase = "warning"
	hud_keys_ok = hud_keys_ok and hud_env.hud_alert() \
		and hud_env.hud_status_key() == "UI_ENV_STATUS_GUST_INCOMING"
	hud_env.turbulence_phase = "gust"
	hud_keys_ok = hud_keys_ok and hud_env.hud_status_key() == "UI_ENV_STATUS_GUST_ACTIVE"
	hud_env.frames = LevelEnvironment.INTRO_FRAMES
	hud_keys_ok = hud_keys_ok and not hud_env.intro_visible()
	var hud_rocks := LevelEnvironment.new()
	hud_rocks.setup(levels.load_level(3))
	hud_rocks.asteroid_phase = "wait"
	hud_rocks.asteroids.append({"position": Vector2.ZERO})
	hud_keys_ok = hud_keys_ok and hud_rocks.hud_alert() \
		and hud_rocks.hud_status_key() == "UI_ENV_STATUS_ASTEROIDS_ACTIVE"
	_check("environnements : états du bandeau HUD", hud_keys_ok)
	var localized_keys := [
		"UI_ENV_ASTEROIDS", "UI_ENV_TURBULENCE", "UI_ENV_GRAVITY",
		"UI_ENV_STATUS_CLEAR", "UI_ENV_STATUS_ASTEROIDS_INCOMING",
		"UI_ENV_STATUS_ASTEROIDS_ACTIVE",
		"UI_ENV_STATUS_GUST_INCOMING", "UI_ENV_STATUS_GUST_ACTIVE",
		"UI_ENV_STATUS_PULL", "UI_ENV_INTRO_ASTEROIDS",
		"UI_ENV_INTRO_TURBULENCE", "UI_ENV_INTRO_GRAVITY",
	]
	var font := HangarAssets.font()
	var labels_complete := true
	var labels_bounded := true
	for language in ["default", "fr", "ru"]:
		for key_value in localized_keys:
			var key := str(key_value)
			var text := DataStore.get_text(key, language)
			if text.is_empty():
				labels_complete = false
			var max_width := GAME_HUD_GEOMETRY.ENV_BADGE_TEXT_WIDTH
			var font_size: int = GAME_HUD_GEOMETRY.ENV_BADGE_STATUS_SIZE
			if key in ["UI_ENV_ASTEROIDS", "UI_ENV_TURBULENCE", "UI_ENV_GRAVITY"]:
				font_size = GAME_HUD_GEOMETRY.ENV_BADGE_NAME_SIZE
			elif key.begins_with("UI_ENV_INTRO_"):
				max_width = GAME_HUD_GEOMETRY.ENV_INTRO_WIDTH
				font_size = GAME_HUD_GEOMETRY.ENV_INTRO_MIN_SIZE
			if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
					font_size).x > max_width + 0.01:
				labels_bounded = false
	_check("environnements : libellés EN/FR/RU complets", labels_complete)
	_check("environnements : libellés bornés dans le HUD (3 langues)",
		labels_bounded)
	_end()


func _test_assets() -> void:
	_start("nebuleuses de fond")
	_check("dix nebuleuses fournies", HangarAssets.NEBULA_PATHS.size() == 10,
		str(HangarAssets.NEBULA_PATHS.size()))
	var unique_paths: Dictionary = {}
	var paths_unique := true
	for neb_path in HangarAssets.NEBULA_PATHS:
		if unique_paths.has(neb_path):
			paths_unique = false
		unique_paths[neb_path] = true
	_check("chaque nebula a son propre fichier", paths_unique)
	var stable := true
	var covered: Dictionary = {}
	for level_value in range(128):
		var index_value := HangarAssets.nebula_index(level_value)
		if index_value < 0 or index_value >= HangarAssets.NEBULA_PATHS.size():
			stable = false
			continue
		covered[index_value] = true
		# Le même niveau doit toujours désigner la même nébuleuse.
		if HangarAssets.nebula_index(level_value) != level_value % HangarAssets.NEBULA_PATHS.size():
			stable = false
	_check("une nebula par niveau sur toute la campagne", stable,
		"%d des dix images utilisées sur 128 niveaux" % covered.size())
	_check("tuile seamless carree", HangarAssets.NEBULA_TILE_SIZE == 512.0,
		str(HangarAssets.NEBULA_TILE_SIZE))
	_end()

	_start("ressources graphiques de partie")
	var required := [26, 32, 50, 82, 84, 100, 117, 118]
	for texture_id in required:
		var texture := HangarAssets.texture(int(texture_id))
		_check("texture %d" % texture_id, texture != null)
	# Les quatre éléments du HUD passent par leurs vraies fonctions de dessin
	# (contrôleur réel), enregistrées sans rendu : rectangles et polygones à
	# coins vifs, aucune texture de HUD, aucun cercle ni arc.
	var hud_controller := _controller(ShipState.create_demo(catalog))
	var crystal_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_crystals(crystal_recorder, hud_controller)
	var crystal_rect := HUD_GEOMETRY.CRYSTAL_PANEL_RECT
	_check("compteur de cristaux à coins vifs",
		crystal_recorder.textures == 0 and crystal_recorder.circles == 0
		and crystal_recorder.arcs == 0 and crystal_recorder.polygons.size() >= 4
		and crystal_recorder.rects.size() >= 5
		and (crystal_recorder.rects[0]["rect"] as Rect2) == crystal_rect,
		"rects %d / polygones %d / textures %d" % [crystal_recorder.rects.size(),
			crystal_recorder.polygons.size(), crystal_recorder.textures])
	var crystal_expected := str(hud_controller.crystals_display())
	_check("compteur de cristaux : texte inchangé",
		crystal_recorder.strings.size() == 1
		and str(crystal_recorder.strings[0]["text"]) == crystal_expected
		and (crystal_recorder.strings[0]["position"] as Vector2).is_equal_approx(
			HUD_GEOMETRY.CRYSTAL_TEXT_POSITION)
		and is_equal_approx(float(crystal_recorder.strings[0]["width"]),
			HUD_GEOMETRY.CRYSTAL_TEXT_WIDTH)
		and int(crystal_recorder.strings[0]["alignment"]) == HORIZONTAL_ALIGNMENT_RIGHT
		and int(crystal_recorder.strings[0]["font_size"]) == HUD_GEOMETRY.CRYSTAL_TEXT_SIZE
		and (crystal_recorder.strings[0]["color"] as Color) == HUD_GEOMETRY.CRYSTAL_TEXT_COLOR,
		str(crystal_recorder.strings))
	_check("compteur de cristaux dans le coin droit",
		crystal_rect.position.x > 600.0 and crystal_rect.end.x <= App.STAGE_SIZE.x
		and crystal_rect.position.y >= 0.0 and crystal_rect.end.y <= 48.0
		and crystal_rect.has_point(HUD_GEOMETRY.CRYSTAL_ICON_POSITION)
		and crystal_rect.has_point(HUD_GEOMETRY.CRYSTAL_TEXT_POSITION),
		"%s" % crystal_rect)
	# La jauge de carburant passe aussi par `_draw_fuel` (ratio du vaisseau).
	var fuel_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_fuel(fuel_recorder, hud_controller, 0.0)
	_check("jauge de carburant à coins vifs",
		fuel_recorder.textures == 0 and fuel_recorder.circles == 0
		and fuel_recorder.arcs == 0 and fuel_recorder.rects.size() >= 12
		and fuel_recorder.polygons.is_empty(),
		"rects %d / textures %d" % [fuel_recorder.rects.size(), fuel_recorder.textures])
	var fuel_letters := ""
	for entry in fuel_recorder.strings:
		fuel_letters += str(entry["text"])
	_check("jauge de carburant : valeur initiale exacte et localisée",
		fuel_recorder.strings.size() == 2 and fuel_letters == DataStore.get_text(
			"UI_HANGAR_FUEL", "default") + "100%"
		and GAME_HUD_SKIN.shows_fuel_gauge(hud_controller), fuel_letters)
	var fuel_rect := HUD_GEOMETRY.fuel_reserve_rect()
	var fuel_window := HUD_GEOMETRY.fuel_reserve_window()
	var fuel_half := HUD_GEOMETRY.fuel_reserve_fill_rect(0.5)
	var fuel_full := HUD_GEOMETRY.fuel_reserve_fill_rect(1.0)
	var fuel_window_inset := HUD_GEOMETRY.fuel_reserve_inner_window()
	_check("carburant sous le solde, en dehors du champ central",
		fuel_rect.position.x == crystal_rect.position.x and fuel_rect.end.x == crystal_rect.end.x
		and fuel_rect.position.y > crystal_rect.end.y and fuel_rect.end.y <= 80
		and fuel_rect.size.y >= 32 and fuel_rect.size.x >= 120,
		str(fuel_rect))
	_check("fenêtre de carburant et affichage dans le cadre",
		fuel_rect.encloses(fuel_window) and fuel_rect.encloses(fuel_window_inset),
		"%s / %s" % [fuel_window, fuel_rect])
	_check("remplissage horizontal à mi-jauge, vide et plein avec saturation",
		is_equal_approx(fuel_half.size.x, fuel_window_inset.size.x * 0.5)
		and fuel_half.position == fuel_window_inset.position
		and fuel_full == fuel_window_inset
		and HUD_GEOMETRY.fuel_reserve_fill_rect(-0.2).size.x == 0
		and HUD_GEOMETRY.fuel_reserve_fill_rect(1.2) == fuel_full, str(fuel_half))
	var fuel_low_color := GAME_HUD_SKIN.fuel_reserve_fill_color(0.1, 0.0)
	var fuel_normal_color := GAME_HUD_SKIN.fuel_reserve_fill_color(0.5, 0.0)
	_check("carburant bas rouge, carburant normal ambre",
		fuel_low_color.r > 0.9 and fuel_low_color.g < 0.4
		and fuel_normal_color == HUD_GEOMETRY.FUEL_RESERVE_FILL_COLOR,
		"%s / %s" % [fuel_low_color, fuel_normal_color])
	# Bouton rouge d'extraction : icône de sortie vectorielle, sans cercle.
	var back_rect := HUD_GEOMETRY.back_rect()
	var back_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(back_recorder, Vector2(8, 8), false)
	var hover_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(hover_recorder, back_rect.get_center(), false)
	var press_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(press_recorder, back_rect.get_center(), true)
	var press_rect := GAME_HUD_SKIN.back_button_rect(back_rect, true)
	var back_icon := GAME_HUD_SKIN.back_icon_rect(back_rect)
	_check("bouton retour à coins vifs",
		back_recorder.textures == 0 and back_recorder.circles == 0
		and back_recorder.arcs == 0 and back_recorder.rects.size() >= 6
		and back_recorder.polygons.size() >= 1 and back_recorder.strings.is_empty()
		and hover_recorder.textures == 0 and hover_recorder.circles == 0
		and hover_recorder.rects.size() > back_recorder.rects.size()
		and press_recorder.textures == 0 and press_recorder.circles == 0
		and press_recorder.polygons.size() >= 1
		and back_rect.encloses(back_icon)
		and back_icon.get_center().is_equal_approx(back_rect.get_center())
		and back_rect.encloses(press_rect) and press_rect.encloses(back_icon)
		and press_rect.size.x < back_rect.size.x and press_rect.size.y < back_rect.size.y
		and press_rect.get_center().is_equal_approx(back_rect.get_center()),
		"rects %d / appui %s / icône %s" % [back_recorder.rects.size(),
			press_rect, back_icon])
	# Panneau de fin sans récompense : cadre, titre, stats et bouton OK réels.
	var win_controller := _controller(ShipState.create_demo(catalog))
	win_controller.state.level_number = 3
	win_controller.state.time_frames = 7540
	win_controller.state.reward_crystals = 25
	if not win_controller.state.win():
		win_controller.state.phase = GameState.Phase.WON
	if win_controller.ship.source_state != null:
		win_controller.ship.source_state.pending_reward = {"grabber": 2}
	var panel_geom = WIN_PANEL.defaults()
	var panel_frame: Rect2 = GAME_HUD_SKIN.end_panel_frame_rect(panel_geom)
	var end_ok_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(end_ok_recorder, end_ok_recorder, win_controller,
		Vector2(8, 8), 0.0, [], "", null)
	var panel_border_ok := false
	for entry in end_ok_recorder.rects:
		if (entry["rect"] as Rect2) == panel_frame and not bool(entry["filled"]):
			panel_border_ok = true
	var cards_inside_frame: bool = panel_geom.slots.size() >= 2 \
		and panel_frame.encloses(panel_geom.slots[0]["button"] as Rect2) \
		and panel_frame.encloses(panel_geom.slots[1]["button"] as Rect2) \
		and panel_frame.encloses(panel_geom.ok) \
		and panel_frame == panel_geom.panel
	_check("bouton OK et panneau de fin à coins vifs",
		end_ok_recorder.textures == 0 and end_ok_recorder.circles == 0
		and end_ok_recorder.arcs == 0 and end_ok_recorder.polygons.size() >= 1
		and end_ok_recorder.strings.size() >= 5
		and end_ok_recorder.rects.size() >= 12
		and panel_border_ok and cards_inside_frame
		and HUD_GEOMETRY.WIN_END_FOOTER_HEIGHT <= panel_frame.size.y,
		"rects %d / polygones %d / cadre %s" % [end_ok_recorder.rects.size(),
			end_ok_recorder.polygons.size(), panel_frame])
	# Deux cartes d'amélioration : coches et icônes restent vectorielles, les
	# seules textures sont les aperçus de modules, dessinés sous transformation.
	var end_rewards_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(end_rewards_recorder, end_rewards_recorder,
		win_controller, Vector2(8, 8), 0.0,
		[{"type": 10, "level": 2}, {"type": 30, "level": 1}], "", null,
		Vector2.ZERO, 0)
	_check("panneau de fin à deux récompenses à coins vifs",
		end_rewards_recorder.ui_textures == 0
		and end_rewards_recorder.circles == 0 and end_rewards_recorder.arcs == 0
		and end_rewards_recorder.polygons.size() >= 2
		and end_rewards_recorder.strings.size() >= 8
		and end_rewards_recorder.textures > 0,
		"rects %d / polygones %d / textures UI %d / modules %d" % [
			end_rewards_recorder.rects.size(), end_rewards_recorder.polygons.size(),
			end_rewards_recorder.ui_textures, end_rewards_recorder.textures])
	var layers := HangarAssets.module_layers(_catalog_state().get_ship_modules()[0], _catalog_state().get_ship_modules()[0].level)
	_check("couches de module", not layers.is_empty())
	# `base.png` est la base personnalisée du dépôt ; elle doit remplacer le
	# sprite FFDec 52 x 50 sans changer la géométrie des modules.
	var base_texture := HangarAssets.texture(44)
	var base_image := base_texture.get_image() if base_texture != null else null
	var base_size := base_texture.get_size() if base_texture != null else Vector2.ZERO
	var original_base := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_439_Module_base/1.png"))
	_check("base de module personnalisée", base_image != null
		and base_size.x > 52.0 and base_size.y > 50.0 and original_base != null
		and base_image.get_data() != original_base.get_data())
	_check("base dessinée à l'échelle du module",
		(base_size * HangarAssets.base_draw_scale()).is_equal_approx(Vector2(52, 50)),
		"%s × %s" % [base_size, HangarAssets.base_draw_scale()])
	# Le réservoir fourni garde son PNG source 1024 et une échelle de dessin ;
	# le SHIELD fourni est un PNG 1024 réduit à 50 px visibles ; le
	# PROTOSHIELD niveau 10 est généré et découpé à 52 x 50. Tous restent
	# cadrés sur la base, sans décalage.
	for kind in [VFX.SMALL_HIT, VFX.BIG_HIT,
			VFX.EXPLOSION_1, VFX.EXPLOSION_2]:
		var sheet := VFX.sheet(kind)
		var cell := VFX.cell_size(kind)
		_check("feuille VFX %s" % kind, sheet != null)
		_check("feuille VFX %s résidente" % kind,
			sheet != null and sheet == VFX.sheet(kind))
		if sheet != null:
			var rows := ceili(float(VFX.frame_count(kind))
				/ float(VFX.COLUMNS))
			_check("taille de la feuille VFX %s" % kind,
				sheet.get_size().is_equal_approx(
					Vector2(VFX.COLUMNS * cell.x, rows * cell.y)),
				"%s" % sheet.get_size())
			# Une cellule utile doit contenir des pixels opaques : une feuille
			# blanche ou vide ferait passer les contrôles de taille seuls.
			var image := sheet.get_image()
			var cell_image := image.get_region(
				Rect2i(VFX.frame_region(kind, 8)))
			_check("cellule VFX %s dessinée" % kind,
				cell_image.get_used_rect().size.x > 0
				and cell_image.get_used_rect().size.y > 0)
	for type_id in [5, 20, 40]:
		var high_module := catalog.make_module(type_id, 10)
		var high_layers := HangarAssets.module_layers(high_module, high_module.level)
		var content: Texture2D = null
		var content_offset := Vector2.ZERO
		var content_scale := Vector2.ONE
		var base: Texture2D = null
		var base_scale := Vector2.ONE
		if not high_layers.is_empty():
			base = (high_layers[0] as Dictionary).get("texture", null)
			base_scale = (high_layers[0] as Dictionary).get("scale", Vector2.ONE)
		if type_id == 5 and high_layers.size() > 3:
			# base, fond, liquide, art du réservoir, PV : l'art est la 4e couche.
			var fuel_layer := high_layers[3] as Dictionary
			content = fuel_layer.get("texture", null)
			content_offset = fuel_layer.get("offset", Vector2.ZERO)
			content_scale = fuel_layer.get("scale", Vector2.ONE)
		elif high_layers.size() > 1:
			var content_layer := high_layers[1] as Dictionary
			content = content_layer.get("texture", null)
			content_offset = content_layer.get("offset", Vector2.ZERO)
			content_scale = content_layer.get("scale", Vector2.ONE)
		var content_framed := false
		if content != null:
			if type_id == 5:
				var drawn := content.get_size() * content_scale
				# Échelle uniforme : l'art garde ses proportions et tient dans la
				# case, sans être étiré (les PNG fournis sont hauts et étroits).
				content_framed = maxi(content.get_width(), content.get_height()) > 256 \
					and drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
					and drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01 \
					and is_equal_approx(content_scale.x, content_scale.y) \
					and content_scale.is_equal_approx(
						HangarAssets.fuel_tank_draw_scale(10))
			elif type_id == 20:
				content_framed = (content.get_size() * content_scale).is_equal_approx(
					Vector2.ONE * HangarAssets.SHIELD_DRAW_SIZE)
			else:
				# Type 40 : les PNG fournis sont en haute résolution, comme le
				# bouclier ; c'est la taille DESSINÉE qui doit faire 50 px.
				content_framed = (content.get_size() * content_scale).is_equal_approx(
					Vector2.ONE * HangarAssets.PROTOSHIELD_DRAW_SIZE)
		_check("module %d niveau 10 cadré dans la base" % type_id,
			content_framed and content_offset == Vector2.ZERO
			and base != null
			and base.get_size().is_equal_approx(Vector2(156, 150))
			and (base.get_size() * base_scale).is_equal_approx(Vector2(52, 50)),
			"%s @ %s / base %s × %s" % [
				content.get_size() if content != null else "aucune",
				content_offset, base.get_size() if base != null else "aucune",
				base_scale])
	# Le PNG source reste en haute résolution ; l'échelle de dessin et les
	# masques 256 doivent produire le même cadrage à tous les niveaux.
	var fuel_hd_ok := true
	var fuel_hd_detail := ""
	for level in range(1, HangarAssets.FUEL_TANK_LEVEL_MAX + 1):
		var fuel := HangarAssets.fuel_tank_art(level)
		var fuel_art: Texture2D = fuel.get("art", null)
		var fuel_fill: Texture2D = fuel.get("fill", null)
		var fuel_backdrop: Texture2D = fuel.get("backdrop", null)
		var fuel_scale: Vector2 = fuel.get("scale", Vector2.ONE)
		var fuel_mask_scale: Vector2 = fuel.get("mask_scale", fuel_scale)
		var fuel_drawn := fuel_art.get_size() * fuel_scale \
			if fuel_art != null else Vector2.ZERO
		var fuel_mask_drawn := fuel_fill.get_size() * fuel_mask_scale \
			if fuel_fill != null else Vector2.ZERO
		var level_ok := fuel_art != null and fuel_fill != null \
			and fuel_backdrop != null \
			and maxi(fuel_art.get_width(), fuel_art.get_height()) > 256 \
			and fuel_fill.get_size() == fuel_backdrop.get_size() \
			and maxi(fuel_fill.get_width(), fuel_fill.get_height()) \
				<= HangarAssets.FUEL_TANK_MASK_MAX_SIZE \
			and absf(fuel_mask_drawn.x - fuel_drawn.x) <= 0.05 \
			and absf(fuel_mask_drawn.y - fuel_drawn.y) <= 0.05 \
			and fuel_scale.x > 0.0 and fuel_scale.x < 1.0 \
			and is_equal_approx(fuel_scale.x, fuel_scale.y) \
			and fuel_drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
			and fuel_drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01
		var fuel_module := catalog.make_module(5, level)
		var fuel_layers := HangarAssets.module_layers(fuel_module, level)
		var layers_ok := fuel_layers.size() == 5
		if layers_ok:
			layers_ok = ((fuel_layers[1] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_mask_scale) \
				and ((fuel_layers[2] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_mask_scale) \
				and ((fuel_layers[3] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_scale)
		level_ok = level_ok and layers_ok
		if level == HangarAssets.FUEL_TANK_LEVEL_MAX and fuel_fill != null:
			var fill_used := fuel_fill.get_image().get_used_rect()
			level_ok = level_ok and int(fuel.get("top", 0)) > 0 \
				and int(fuel.get("bottom", 0)) <= fuel_fill.get_height() \
				and fill_used.size.y > 0 \
				and fill_used.position.y >= int(fuel.get("top", 0)) \
				and fill_used.end.y <= int(fuel.get("bottom", 0))
		if not level_ok:
			fuel_hd_ok = false
			if fuel_hd_detail.is_empty():
				fuel_hd_detail = "niveau %d : %s × %s" % [level,
					fuel_art.get_size() if fuel_art != null else "aucun",
					fuel_scale]
	_check("réservoirs fournis : art HD et échelle de dessin", fuel_hd_ok,
		fuel_hd_detail)
	# Pince fournie du GRABBER : le PNG 886 x 1152 reste en haute résolution,
	# la couche de dessin le réduit à 50 px de haut et le câble suit.
	var grabber_closed := HangarAssets.grabber_art(true)
	var grabber_open := HangarAssets.grabber_art(false)
	var grabber_wire := HangarAssets.grabber_wire()
	var grabber_scale := HangarAssets.grabber_draw_scale()
	var grabber_drawn := Vector2.ZERO
	if grabber_closed != null:
		grabber_drawn = grabber_closed.get_size() * grabber_scale
	var grabber_ok := grabber_closed != null and grabber_open != null \
		and grabber_wire != null \
		and maxi(grabber_closed.get_width(), grabber_closed.get_height()) > 256 \
		and maxi(grabber_open.get_width(), grabber_open.get_height()) > 256 \
		and maxi(grabber_wire.get_width(), grabber_wire.get_height()) > 256 \
		and grabber_scale.x > 0.0 and grabber_scale.x < 1.0 \
		and grabber_drawn.x <= 52.0 and grabber_drawn.y <= 52.0 \
		and grabber_drawn.y >= 48.0
	if grabber_ok:
		var grabber_drone2 := HangarAssets.grabber_drone_art(2)
		var grabber_drone3 := HangarAssets.grabber_drone_art(3)
		var grabber_flame := HangarAssets.grabber_flame_art()
		var grabber_layers_ok := grabber_drone2 != null and grabber_drone3 != null \
			and grabber_flame != null \
			and grabber_drone2 != grabber_drone3 \
			and maxi(grabber_drone2.get_width(), grabber_drone2.get_height()) >= 256 \
			and maxi(grabber_drone3.get_width(), grabber_drone3.get_height()) >= 256 \
			and maxi(grabber_flame.get_width(), grabber_flame.get_height()) >= 256 \
			and HangarAssets.display_size(grabber_drone2).is_equal_approx(
				Vector2(HangarAssets.GRABBER_DRONE_TEXTURE_SIZE)) \
			and HangarAssets.display_size(grabber_drone3).is_equal_approx(
				Vector2(HangarAssets.GRABBER_DRONE_TEXTURE_SIZE)) \
			and HangarAssets.grabber_claw_scale(2).is_equal_approx(Vector2.ONE) \
			and HangarAssets.grabber_claw_scale(3).is_equal_approx(Vector2.ONE) \
			and HangarAssets.grabber_claw_scale(1).is_equal_approx(grabber_scale * 0.5) \
			and HangarAssets.display_size(grabber_drone2).x \
				* HangarAssets.grabber_claw_scale(2).x >= 30.0 \
			and not is_equal_approx(HangarAssets.grabber_flame_scale_x(0.0),
				HangarAssets.grabber_flame_scale_x(4.0)) \
			and not is_equal_approx(HangarAssets.grabber_flame_scale_x(0.0, 0.0),
				HangarAssets.grabber_flame_scale_x(0.0, 0.37))
		for level in range(1, 11):
			var grabber_layers := HangarAssets.module_layers(
				catalog.make_module(25, level), level)
			var expected_grabbers := 2 if level == 3 else 1
			var grabber_count := 0
			var flame_count := 0
			var offsets := HangarAssets.grabber_claw_offsets(level)
			for layer_index in range(grabber_layers.size()):
				var value: Variant = grabber_layers[layer_index]
				if typeof(value) != TYPE_DICTIONARY:
					continue
				var layer := value as Dictionary
				if bool(layer.get("grabber_flame", false)) \
						or (layer.get("texture", null) as Texture2D) == grabber_flame:
					# Aucune flamme statique : un drone au repos n'a pas de
					# flamme dans le hangar, la boutique, l'atelier ni le lab.
					flame_count += 1
					continue
				if not bool(layer.get("grabber", false)):
					continue
				grabber_count += 1
				# Seul le niveau 1 porte la pince fournie, réduite de moitié.
				# Les niveaux 2-3 portent leurs drones HD (un au niveau 2, deux
				# au niveau 3), les niveaux 4-10 leur aimant fourni.
				var level_art: Texture2D = grabber_closed
				var level_scale: Vector2 = grabber_scale
				var level_rotation := 0.0
				if level == 1:
					level_scale = grabber_scale * 0.5
				elif level == 2 or level == 3:
					level_art = HangarAssets.grabber_drone_art(level)
					level_scale = Vector2.ONE
					level_rotation = 0.0
				else:
					level_art = HangarAssets.magnet_art(level)
					level_scale = HangarAssets.magnet_draw_scale(level)
					level_rotation = 0.0
				var slot_offset := Vector2.ZERO
				var slot_value := int(layer.get("grabber_slot", -1))
				if slot_value >= 0 and slot_value < offsets.size():
					slot_offset = offsets[slot_value] as Vector2
				grabber_layers_ok = grabber_layers_ok \
					and (layer.get("texture", null) as Texture2D) == level_art \
					and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
						level_scale) \
					and (layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(
						slot_offset) \
					and is_equal_approx(float(layer.get("rotation", 0.0)),
						level_rotation)
			grabber_layers_ok = grabber_layers_ok \
				and grabber_count == expected_grabbers \
				and flame_count == 0 \
				and offsets.size() == expected_grabbers \
				and HangarAssets.grabber_uses_wire(level) == (level == 1) \
				and HangarAssets.grabber_extends(level) == (level <= 3) \
				and HangarAssets.grabber_uses_drone(level) == (level == 2 or level == 3)
			# Hangar, boutique, atelier et lab : `draw_layers` ne dessine
			# aucune flamme, même pour les drones 2-3 au repos.
			var rest_recorder := HudDrawRecorder.new()
			HangarAssets.draw_layers(rest_recorder, Vector2.ZERO, grabber_layers)
			var rest_flames := 0
			for placement in rest_recorder.placements:
				if (placement["texture"] as Texture2D) == grabber_flame:
					rest_flames += 1
			grabber_layers_ok = grabber_layers_ok and rest_flames == 0
		grabber_ok = grabber_ok and grabber_layers_ok
		var grabber_view: GameView = GameView.new()
		var closed_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			1, true)
		var open_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			1, false)
		var level2_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			2, false)
		var level3_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			3, true)
		var magnet_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			4, true)
		# La pince fournie n'appartient qu'au niveau 1 ; les niveaux 2-3 volent
		# avec leurs drones HD, et l'aimant (niveau 4+) reste fixe sur le
		# vaisseau : une seule couche statique, jamais redessinée au bout d'une tige.
		var grabber_mapping_ok := closed_choice == grabber_closed \
			and open_choice == grabber_open \
			and level2_choice == grabber_drone2 \
			and level3_choice == grabber_drone3 \
			and level2_choice != level3_choice \
			and magnet_choice == null \
			and HangarAssets.uses_magnet(4) \
			and HangarAssets.uses_magnet(20) \
			and not HangarAssets.grabber_extends(4)
		grabber_view.free()
		_check("grappins fournis : sélection ouverte/fermée en jeu",
			grabber_mapping_ok, "")
		grabber_ok = grabber_ok and grabber_mapping_ok
	var grabber_detail := ""
	if not grabber_ok:
		grabber_detail = "closed=%s open=%s wire=%s scale=%s" % [
			grabber_closed.get_size() if grabber_closed != null else "aucun",
			grabber_open.get_size() if grabber_open != null else "aucun",
			grabber_wire.get_size() if grabber_wire != null else "aucun",
			grabber_scale]
	_check("grappins fournis : pince HD, fil et rotation", grabber_ok,
		grabber_detail)
	# La ressource tenue est posée à la pointe visible des mâchoires : le PNG
	# fourni du niveau 1 place ses pointes à 9,08 px de son centre, alors que
	# Taker.as visait 15 px devant la pince. À 15 px le cristal restait devant
	# les mâchoires ; la capture `grabber-hold` mesure l'alignement au pixel.
	var hold_offset: float = HangarAssets.grabber_hold_offset(1)
	_check("grappin niveau 1 : le cristal tenu reste entre les mâchoires",
		absf(hold_offset - 9.08) < 0.05,
		"décalage de tenue %.2f px" % hold_offset)
	# Chaque châssis 1 à 10 doit être la source de son niveau, réduite à 3×
	# l'empreinte FFDec avec mipmaps ; le niveau 1 garde base.png.
	var chassis_ok := (HangarAssets.BASE_LEVEL_MIN == 2
		and HangarAssets.BASE_LEVEL_MAX == 10
		and HangarAssets.BASE_LEVEL_MAX - HangarAssets.BASE_LEVEL_MIN + 1 == 9
		and HangarAssets.BASE_LEVEL_TEXTURE_SIZE == HangarAssets.BASE_TEXTURE_SIZE * 3
		and HangarAssets._level_base_texture(1) == HangarAssets.texture(44))
	var chassis_detail := ""
	var level1_texture := HangarAssets._base_override_texture()
	var level1_expected := Image.load_from_file(App.absolute_path(
		HangarAssets.BASE_OVERRIDE_PATH))
	if level1_expected != null:
		level1_expected.resize(156, 150, Image.INTERPOLATE_LANCZOS)
	var level1_loaded := level1_texture.get_image() if level1_texture != null else null
	if not (level1_texture != null and level1_expected != null
			and level1_texture.get_size().is_equal_approx(Vector2(156, 150))
			and level1_loaded != null and level1_loaded.has_mipmaps()
			and _image_pixels(level1_loaded, HangarAssets.BASE_LEVEL_TEXTURE_SIZE) == _image_pixels(level1_expected, HangarAssets.BASE_LEVEL_TEXTURE_SIZE)):
		chassis_ok = false
		chassis_detail = "niveau 1"
	for level in range(HangarAssets.BASE_LEVEL_MIN, HangarAssets.BASE_LEVEL_MAX + 1):
		var chassis_path := HangarAssets.BASE_LEVEL_PATH % level
		var chassis := HangarAssets._level_base_texture(level)
		var expected := Image.load_from_file(App.absolute_path(chassis_path))
		if expected != null:
			expected.resize(156, 150, Image.INTERPOLATE_LANCZOS)
		var loaded := chassis.get_image() if chassis != null else null
		var matches := (chassis != null and expected != null
			and chassis.get_size().is_equal_approx(Vector2(156, 150))
			and loaded != null and loaded.has_mipmaps()
			and _image_pixels(loaded, HangarAssets.BASE_LEVEL_TEXTURE_SIZE) == _image_pixels(expected, HangarAssets.BASE_LEVEL_TEXTURE_SIZE))
		if not matches and chassis_detail.is_empty():
			chassis_detail = "niveau %d" % level
		chassis_ok = chassis_ok and matches
	_check("châssis niveaux 1 à 10 conformes à leur source (156×150)",
		chassis_ok, chassis_detail)
	var crafted := catalog.make_module(50, 37, "store", Vector2i(-1, -1), 0,
		{"damage": 1, "range": 1, "bulletsCount": 1})
	var crafted_layers := HangarAssets.module_layers(crafted, crafted.level)
	var crafted_base: Dictionary = (crafted_layers[0] as Dictionary) if not crafted_layers.is_empty() else {}
	var crafted_texture: Texture2D = crafted_base.get("texture", null)
	var crafted_scale: Vector2 = crafted_base.get("scale", Vector2.ONE)
	_check("module type 50 niveau 37 : châssis du niveau 10",
		crafted_texture != null and crafted_texture == HangarAssets._level_base_texture(10)
		and (crafted_texture.get_size() * crafted_scale).is_equal_approx(Vector2(52, 50)))
	# `cockpit.png` remplace la cabine 182 : PNG droit (la rotation du sprite
	# APK est compensée), réduit à la zone utile 54 x 53 du sprite.
	var cabin_texture := HangarAssets.texture(182)
	var cabin_size := cabin_texture.get_size() if cabin_texture != null else Vector2.ZERO
	var original_cabin := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_1090_Ship_cab1/1.png"))
	_check("cabine personnalisée", cabin_texture != null
		and cabin_size.x > 63.0 and cabin_size.y > 61.0 and original_cabin != null)
	_check("cabine dessinée à l'échelle du sprite",
		(cabin_size * HangarAssets.cabin_draw_scale()).is_equal_approx(Vector2(54, 53)),
		"%s × %s" % [cabin_size, HangarAssets.cabin_draw_scale()])
	var cabin_layers := HangarAssets.module_layers(catalog.make_module(0, 1), 1)
	var cabin_layer: Dictionary = cabin_layers[0] as Dictionary if not cabin_layers.is_empty() else {}
	_check("cabine droite dans le hangar", not cabin_layer.is_empty()
		and cabin_layer.get("texture", null) == cabin_texture
		and is_zero_approx(HangarAssets.MODULE_ART_ROTATION
			+ float(cabin_layer.get("rotation", 0.0))))
	# `dead.png` remplace de la même façon le sprite du module détruit ; il est
	# appliqué à toutes les images de la séquence Module_dead.
	var dead_texture := HangarAssets.texture(81)
	var dead_source := Image.load_from_file(App.absolute_path(
		HangarAssets.DEAD_OVERRIDE_PATH))
	var dead_size := dead_texture.get_size() if dead_texture != null else Vector2.ZERO
	var original_dead := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_486_Module_dead/1.png"))
	_check("module détruit chargé depuis dead.png", dead_texture != null
		and dead_source != null
		and dead_size == Vector2(dead_source.get_size()))
	_check("module détruit personnalisé", dead_texture != null
		and dead_size.x > 53.0 and dead_size.y > 50.0 and original_dead != null
		and dead_texture.get_image().get_data() != original_dead.get_data())
	_check("module détruit dessiné à l'échelle du sprite",
		(dead_size * HangarAssets.dead_draw_scale()).is_equal_approx(Vector2(53, 50)),
		"%s × %s" % [dead_size, HangarAssets.dead_draw_scale()])
	var dead_frames_ok := true
	for frame in range(4):
		if HangarAssets.texture(81, frame) != dead_texture:
			dead_frames_ok = false
	_check("module détruit sur les quatre frames", dead_frames_ok)
	# La tourelle est une couche distincte : le châssis ne vise pas avec elle.
	var shooter_layers := HangarAssets.module_layers(catalog.make_module(10, 1), 1)
	var base_layer_scale: Vector2 = (shooter_layers[0] as Dictionary).get("scale", Vector2.ONE)
	_check("échelle de base dans les couches",
		base_layer_scale.is_equal_approx(HangarAssets.base_draw_scale()))
	var weapon_layers := 0
	var chassis_layers := 0
	for value in shooter_layers:
		if bool((value as Dictionary).get("weapon", false)):
			weapon_layers += 1
		else:
			chassis_layers += 1
	_check("tourelle séparée du châssis", weapon_layers == 1 and chassis_layers >= 2,
		"%d arme / %d châssis" % [weapon_layers, chassis_layers])
	var horizontal_gun := false
	for value in shooter_layers:
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			horizontal_gun = is_zero_approx(float(layer.get("rotation", 0.0)))
	_check("canon horizontal dans le hangar", horizontal_gun)
	# Gun.update centre la texture sur `module + midX` : un canon généré doit
	# conserver ce pivot au lieu d'être dessiné exactement au centre du module.
	# Le niveau 6 du Riffle garde l'art généré ; les niveaux 1 à 5 passent par
	# les PNG HD et leur propre `layerOffset`.
	var generated_rifle := catalog.make_module(10, 6)
	var weapon_offset := Vector2.ZERO
	for value in HangarAssets.module_layers(generated_rifle, generated_rifle.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			weapon_offset = layer.get("offset", Vector2.ZERO)
	var rifle_metrics := HangarAssets.gun_metrics(generated_rifle)
	var rifle_mid := float(rifle_metrics.get("midPoint", 0.0))
	_check("pivot du canon", rifle_mid > 0.0
		and weapon_offset.is_equal_approx(Vector2(rifle_mid, 0.0)),
		"%s / %s" % [weapon_offset, rifle_metrics])
	# Module.getNew tourne chaque module de -90° : le hangar applique la même
	# rotation que la vue en vol.
	_check("rotation des modules du hangar",
		is_equal_approx(HangarAssets.MODULE_ART_ROTATION, -PI / 2.0)
		and is_equal_approx(HangarAssets.MODULE_ART_ROTATION, GameView.MODULE_ART_ROTATION))
	var pose := HangarAssets.layer_pose(Vector2(0, 10), 0.5)
	_check("couche tournée avec le module",
		(pose["offset"] as Vector2).is_equal_approx(Vector2(10, 0))
		and is_equal_approx(float(pose["rotation"]), -PI / 2.0 + 0.5))
	# Réacteurs : Ship.addEngine pose la plaque 79 à midX -27 et la flamme
	# 119 à midX -43, enfants du module ; le port remonte les deux de 3 px.
	var plate_texture := HangarAssets.texture(79)
	_check("plaque de réacteur", plate_texture != null
		and is_equal_approx(HangarAssets.display_size(plate_texture).x / 2.0,
			HangarAssets.FLAME_PLATE_HALF))
	# La flamme 119 est dessinée centrée sur sa texture : son bord visible côté
	# buse tombe à 11,5 px de son centre, et la plaque fait 4 px le long de
	# l'axe. Le port cale ce bord sur celui de la plaque, ce que l'original
	# compensait avec `midX` (-43 -> -38).
	_check("offsets du réacteur",
		HangarAssets.ENGINE_PLATE_OFFSET.is_equal_approx(Vector2(-24, 0))
		and is_equal_approx(HangarAssets.flame_center_x(0.99), -39.385)
		and is_equal_approx(HangarAssets.flame_center_x(0.58), -34.67),
		"%s / %.3f / %.3f" % [HangarAssets.ENGINE_PLATE_OFFSET,
			HangarAssets.flame_center_x(0.99),
			HangarAssets.flame_center_x(0.58)])
	# Vérifie la mesure de l'art plutôt que de répéter la constante : la
	# texture 25 x 29 a une dernière colonne presque transparente (alpha 2/255).
	# Avec le seuil 0,05, le bord visible est le bord droit de la colonne 23,
	# soit 11,5 px du centre (25 / 2 - 1).
	var flame_texture := HangarAssets.texture(119)
	var flame_image: Image = null
	if flame_texture != null:
		flame_image = flame_texture.get_image()
	var flame_edge := -1
	var measured_half := 0.0
	if flame_image != null and flame_image.get_width() > 0:
		for x in range(flame_image.get_width()):
			for y in range(flame_image.get_height()):
				if flame_image.get_pixel(x, y).a > 0.05:
					flame_edge = x
		# La texture 119 est en HD : on ramène la mesure à l'empreinte
		# logique (25 px) avant de la comparer à la constante de dessin.
		var logical_width := HangarAssets.display_size(flame_texture).x
		measured_half = (float(flame_edge + 1) - flame_image.get_width() / 2.0) \
			* logical_width / float(flame_image.get_width())
	_check("demi-largeur visible de la flamme",
		flame_image != null and flame_edge >= 0 \
			and absf(measured_half - HangarAssets.FLAME_ART_HALF) <= 1.0,
		"bord %d / %.3f px / constante %.3f" % [flame_edge, measured_half,
			HangarAssets.FLAME_ART_HALF])
	# Timeline `engine.f.tl` : pulsation asymétrique (creux à 0,8 puis 0,58).
	_check("flamme au repos", is_equal_approx(HangarAssets.flame_scale_x(0.0), 0.99))
	_check("flamme à mi-pulsation",
		is_equal_approx(HangarAssets.flame_scale_x(10.0), 0.8)
		and is_equal_approx(HangarAssets.flame_scale_x(5.0), 0.895))
	_check("flamme rétractée", is_equal_approx(HangarAssets.flame_scale_x(29.0), 0.58))
	_check("flamme bouclée",
		is_equal_approx(HangarAssets.flame_scale_x(59.0), HangarAssets.flame_scale_x(0.0))
		and is_equal_approx(HangarAssets.flame_scale_x(118.0), HangarAssets.flame_scale_x(0.0)))
	_check("pulsation asymétrique", HangarAssets.flame_scale_x(20.0) > 0.9
		and HangarAssets.flame_scale_x(38.0) > 0.95)
	# Tous les modules sans voisin en dessous reçoivent un réacteur : la
	# configuration complète ne doit pas se limiter aux deux extrémités.
	var engine_controller := _controller(_catalog_state())
	var expected_engine_ids: Array = []
	for value in engine_controller.ship.modules:
		var engine_module := value as GameShipModule
		var has_below := false
		for other in engine_controller.ship.modules:
			var candidate := other as GameShipModule
			if candidate.cell == engine_module.cell + Vector2i.DOWN:
				has_below = true
				break
		if not has_below:
			expected_engine_ids.append(engine_module.id)
	var engine_ids: Array = []
	for value in GameView.engine_modules(engine_controller.ship.modules):
		engine_ids.append((value as GameShipModule).id)
	engine_ids.sort()
	expected_engine_ids.sort()
	_check("réacteurs sur tous les modules du bas en vol",
		engine_ids == expected_engine_ids and expected_engine_ids.size() > 2,
		"%s / %s" % [engine_ids, expected_engine_ids])
	# Module.updateView : le type 35 utilise la coque 55, pas la base 44.
	var alien_gun := catalog.make_module(35, 1)
	var alien_layers := HangarAssets.module_layers(alien_gun, alien_gun.level)
	var alien_base: Texture2D = null
	var alien_base_scale := Vector2.ZERO
	for value in alien_layers:
		var layer := value as Dictionary
		if not bool(layer.get("weapon", false)) and not bool(layer.get("grabber", false)):
			alien_base = layer.get("texture", null)
			alien_base_scale = layer.get("scale", Vector2.ONE)
			break
	var hull_texture := HangarAssets.texture(55)
	# Même chargeur que le rendu : dans un export, il retombe sur la texture
	# importée du PCK au lieu de chercher le PNG sur le disque.
	var alien_source := HangarAssets._override_image(
		HangarAssets.ALIEN_BASE_OVERRIDE_PATH, false, false)
	var alien_source_size := alien_source.get_size() if alien_source != null else Vector2i.ZERO
	if alien_source != null:
		alien_source.resize(HangarAssets.ALIEN_BASE_CACHE_SIZE.x,
			HangarAssets.ALIEN_BASE_CACHE_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var alien_image := hull_texture.get_image() if hull_texture != null else null
	_check("coque ALIENGUN 55 dédiée",
		alien_base != null and hull_texture != null and alien_image != null
		and alien_base.get_image().get_data() == alien_image.get_data()
		and hull_texture.get_size().is_equal_approx(
			Vector2(HangarAssets.ALIEN_BASE_CACHE_SIZE))
		and HangarAssets.ALIEN_BASE_TEXTURE_SIZE == Vector2i(53, 53)
		and HangarAssets.ALIEN_BASE_CACHE_SIZE == Vector2i(159, 159)
		and alien_source_size == Vector2i(1024, 1024)
		and alien_image.has_mipmaps()
		and _image_pixels(alien_image, HangarAssets.ALIEN_BASE_CACHE_SIZE)
			== _image_pixels(alien_source, HangarAssets.ALIEN_BASE_CACHE_SIZE),
		"%s × %s / source %s" % [
			hull_texture.get_size() if hull_texture != null else "aucune",
			alien_base_scale, alien_source_size])
	_check("coque ALIENGUN dessinée à 53×53",
		alien_base != null
		and (alien_base.get_size() * alien_base_scale).is_equal_approx(
			Vector2(HangarAssets.ALIEN_BASE_TEXTURE_SIZE)))
	# Type 30 : le module porte la roquette chargée à l'échelle du module ; le
	# projectile garde l'image HD complète du niveau (20 roquettes distinctes).
	var rocket_module := catalog.make_module(30, 2)
	var rocket_layers := HangarAssets.module_layers(rocket_module, rocket_module.level)
	var rocket_module_texture := HangarAssets.rocket_module_art(2)
	var rocket_module_size := HangarAssets.rocket_module_size(2)
	var rocket_projectile_texture := HangarAssets.rocket_art(2, false)
	var rocket_base_texture := HangarAssets.rocket_base_art(2)
	var rocket_layer_found := false
	for value in rocket_layers:
		var layer := value as Dictionary
		var layer_texture := layer.get("texture", null) as Texture2D
		if (rocket_module_texture != null and layer_texture != null
				and layer_texture.get_image().get_data() == rocket_module_texture.get_image().get_data()):
			rocket_layer_found = true
	_check("roquette chargée sur le module", rocket_layer_found)
	var rocket_source := HangarAssets.rocket_module_source_size(2)
	var rocket_drawn := Vector2(HangarAssets.rocket_module_size(2))
	_check("roquette du module en haute résolution",
		rocket_source.x > float(HangarAssets.rocket_module_width())
		and rocket_module_texture.get_size() == rocket_source
		and is_equal_approx(
			rocket_source.x * HangarAssets.rocket_module_draw_scale(2).x,
			rocket_drawn.x),
		"source %s / dessiné %s" % [rocket_source, rocket_drawn])
	var turret_layer := rocket_layers[1] as Dictionary if rocket_layers.size() > 1 else {}
	var rocket_child_layer := rocket_layers[2] as Dictionary if rocket_layers.size() > 2 else {}
	var rocket_base_under: bool = rocket_layers.size() == 4 \
		and rocket_base_texture != null \
		and (rocket_layers[0] as Dictionary).get("texture", null) != rocket_base_texture \
		and (rocket_layers[1] as Dictionary).get("texture", null) == rocket_base_texture \
		and bool(turret_layer.get("weapon", false)) \
		and not bool(turret_layer.get("rocket", false)) \
		and bool(rocket_child_layer.get("rocket", false))
	_check("base, boîtier-tourelle sous la roquette", rocket_base_under,
		"%d couches" % rocket_layers.size())
	var housing_size := Vector2(HangarAssets.ROCKET_BASE_TEXTURE_SIZE)
	_check("boîtier de roquette contenu dans la base",
		rocket_base_texture != null
		and rocket_base_texture.get_size() == housing_size
		and housing_size == Vector2(32, 30)
		and HangarAssets.rocket_module_width() == 30,
		"%s / attendu %s" % [
			rocket_base_texture.get_size() if rocket_base_texture != null else "aucun",
			housing_size])
	# La texture est haute résolution : la taille à l'écran vient de
	# rocket_module_draw_scale, pas d'un resize au chargement.
	var rocket_expected_height := 0
	if rocket_projectile_texture != null and rocket_projectile_texture.get_size().x > 0.0:
		rocket_expected_height = int(round(
			float(HangarAssets.rocket_module_width())
			* rocket_projectile_texture.get_size().y
			/ rocket_projectile_texture.get_size().x))
	_check("roquette chargée dans le boîtier à l'échelle du module",
		rocket_module_texture != null and rocket_projectile_texture != null
		and rocket_module_texture.get_size() == HangarAssets.rocket_module_source_size(2)
		and rocket_module_size == Vector2(HangarAssets.rocket_module_width(),
			rocket_expected_height)
		and rocket_module_size.x <= housing_size.x
		and rocket_module_size.y <= housing_size.y
		and rocket_module_size.x >= housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO
		and rocket_child_layer.has("offset")
		and rocket_child_layer.get("offset") == Vector2.ZERO
		and is_equal_approx(
			rocket_module_texture.get_size().x * HangarAssets.rocket_module_draw_scale(2).x,
			rocket_module_size.x)
		and rocket_projectile_texture.get_width() > 64.0
		and rocket_projectile_texture.get_size().x == rocket_module_texture.get_size().x,
		"%s / %s / boîtier %s" % [
			rocket_module_texture.get_size() if rocket_module_texture != null else "aucune",
			rocket_projectile_texture.get_size() if rocket_projectile_texture != null else "aucune",
			housing_size])
	var supplied_module_texture := HangarAssets.rocket_module_art(1)
	var supplied_module_size := HangarAssets.rocket_module_size(1)
	var supplied_projectile_texture := HangarAssets.rocket_art(1, false)
	_check("roquette chargée niveau 1 dans le boîtier",
		supplied_module_texture != null and supplied_projectile_texture != null
		and supplied_module_texture.get_size() == HangarAssets.rocket_module_source_size(1)
		and supplied_module_size == Vector2(HangarAssets.rocket_module_width(), 7)
		and supplied_module_size.x <= housing_size.x
		and supplied_module_size.y <= housing_size.y
		and supplied_module_size.x >= housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO
		and is_equal_approx(
			supplied_module_texture.get_size().x * HangarAssets.rocket_module_draw_scale(1).x,
			supplied_module_size.x)
		and supplied_projectile_texture.get_width() > 64.0,
		"%s / %s" % [
			supplied_module_texture.get_size() if supplied_module_texture != null else "aucune",
			supplied_projectile_texture.get_size() if supplied_projectile_texture != null else "aucune"])
	var rocket_levels_ok := true
	var rocket_levels_report := ""
	var rocket_composition_ok := true
	for level in range(1, 21):
		var module_texture := HangarAssets.rocket_module_art(level)
		var module_size := HangarAssets.rocket_module_size(level)
		var full_texture := HangarAssets.rocket_art(level, false)
		var expected_height := 0
		if full_texture != null and full_texture.get_size().x > 0.0:
			expected_height = int(round(
				float(HangarAssets.rocket_module_width())
				* full_texture.get_size().y / full_texture.get_size().x))
		if module_texture == null or full_texture == null \
				or module_texture.get_size() != HangarAssets.rocket_module_source_size(level) \
				or not is_equal_approx(module_size.x,
					float(HangarAssets.rocket_module_width())) \
				or int(module_size.y) != expected_height \
				or module_size.x > housing_size.x \
				or module_size.y > housing_size.y \
				or module_size.x < housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO:
			rocket_levels_ok = false
			rocket_levels_report += "%d:%s/%s " % [level,
				module_texture.get_size() if module_texture != null else "aucune",
				full_texture.get_size() if full_texture != null else "aucune"]
		var level_module := catalog.make_module(30, level)
		var level_layers := HangarAssets.module_layers(level_module, level)
		var level_weapons := 0
		var level_rockets := 0
		for layer_value in level_layers:
			var layer := layer_value as Dictionary
			if bool(layer.get("rocket", false)):
				level_rockets += 1
			elif bool(layer.get("weapon", false)):
				level_weapons += 1
		if level_layers.size() != 4 or level_weapons != 1 or level_rockets != 1:
			rocket_composition_ok = false
			rocket_levels_report += "composition %d:%d (%d arme, %d roquette) " % [
				level, level_layers.size(), level_weapons, level_rockets]
	_check("roquettes de module tenues dans le boîtier aux niveaux 1 à 20",
		rocket_levels_ok, rocket_levels_report)
	_check("base + boîtier-tourelle + roquette + PV aux niveaux 1 à 20",
		rocket_composition_ok, rocket_levels_report)
	var rocket_hd_ok := true
	var rocket_hd_report := ""
	var rocket_hd_hashes: Dictionary = {}
	for level in range(1, 21):
		var hd_texture := HangarAssets.rocket_module_art(level)
		if hd_texture == null or hd_texture.get_width() <= 64:
			rocket_hd_ok = false
			rocket_hd_report += "%d:%s " % [level,
				hd_texture.get_size() if hd_texture != null else "aucune"]
			continue
		var image_hash := hash(hd_texture.get_image().get_data())
		if rocket_hd_hashes.has(image_hash):
			rocket_hd_ok = false
			rocket_hd_report += "%d=identique(%d) " % [level, rocket_hd_hashes[image_hash]]
		rocket_hd_hashes[image_hash] = level
	_check("roquettes HD fournies pour les niveaux 1 à 20", rocket_hd_ok,
		rocket_hd_report)
	var rocket_base_hd_ok := true
	var rocket_base_hd_report := ""
	var rocket_base_hashes: Dictionary = {}
	for level in range(1, 21):
		var rocket_base_tex := HangarAssets.rocket_base_art(level)
		if rocket_base_tex == null or rocket_base_tex.get_size() != housing_size:
			rocket_base_hd_ok = false
			rocket_base_hd_report += "%d:%s " % [level,
				rocket_base_tex.get_size() if rocket_base_tex != null else "aucune"]
			continue
		var rocket_base_hash := hash(rocket_base_tex.get_image().get_data())
		if rocket_base_hashes.has(rocket_base_hash):
			rocket_base_hd_ok = false
			rocket_base_hd_report += "%d=identique(%d) " % [level, rocket_base_hashes[rocket_base_hash]]
		rocket_base_hashes[rocket_base_hash] = level
	_check("boîtiers de roquette HD distincts aux niveaux 1 à 20", rocket_base_hd_ok,
		rocket_base_hd_report)
	var base_clamped := HangarAssets.rocket_base_art(21)
	var base_level20 := HangarAssets.rocket_base_art(20)
	_check("boîtier de roquette au-delà du niveau 20 : niveau 20 réutilisé",
		base_clamped != null and base_level20 != null
		and base_clamped.get_image().get_data() == base_level20.get_image().get_data())
	var rocket_clamped := HangarAssets.rocket_art(21, false)
	var rocket_level20 := HangarAssets.rocket_art(20, false)
	_check("roquette HD au-delà du niveau 20 : niveau 20 réutilisé",
		rocket_clamped != null and rocket_level20 != null
		and rocket_clamped.get_image().get_data() == rocket_level20.get_image().get_data())
	var rocket_flame := HangarAssets.rocket_flame_art()
	_check("flamme HD des roquettes niveaux 2 à 20",
		rocket_flame != null and rocket_flame.get_size() == Vector2(512, 256)
		and not HangarAssets.rocket_has_flame(1)
		and HangarAssets.rocket_has_flame(2)
		and HangarAssets.rocket_has_flame(10)
		and HangarAssets.rocket_has_flame(20),
		"%s" % (rocket_flame.get_size() if rocket_flame != null else "aucune"))
	var flame_visual_ok := false
	var flame_visual_report := "aucune"
	if rocket_flame != null:
		var rocket_flame_image := rocket_flame.get_image()
		var flame_width := rocket_flame_image.get_width()
		var flame_height := rocket_flame_image.get_height()
		var flame_opaque := 0
		var flame_blue := 0
		var flame_white := 0
		for y in range(0, flame_height, 3):
			for x in range(0, flame_width, 3):
				var flame_color := rocket_flame_image.get_pixel(x, y)
				if flame_color.a <= 0.5:
					continue
				flame_opaque += 1
				if flame_color.b > flame_color.r + 0.157 and flame_color.b > flame_color.g + 0.04:
					flame_blue += 1
				if flame_color.r > 0.78 and flame_color.g > 0.78 and flame_color.b > 0.78:
					flame_white += 1
		flame_visual_ok = flame_opaque > 0 \
			and float(flame_blue) / float(flame_opaque) > 0.4 and flame_white > 0
		flame_visual_report = "opaque=%d bleu=%d blanc=%d" % [
			flame_opaque, flame_blue, flame_white]
	_check("flamme HD bleue avec cœur clair", flame_visual_ok, flame_visual_report)
	var rocket_visual_ok := true
	var rocket_visual_report := ""
	for level in range(1, 21):
		var rocket_visual_texture := HangarAssets.rocket_module_art(level)
		if rocket_visual_texture == null:
			rocket_visual_ok = false
			rocket_visual_report += "%d:nulle " % level
			continue
		var rocket_visual_image := rocket_visual_texture.get_image()
		var rocket_visual_width := rocket_visual_image.get_width()
		var rocket_visual_height := rocket_visual_image.get_height()
		if rocket_visual_width <= 0 or rocket_visual_height <= 0:
			rocket_visual_ok = false
			rocket_visual_report += "%d:vide " % level
			continue
		var corners_clear: bool = rocket_visual_image.get_pixel(0, 0).a == 0.0 \
			and rocket_visual_image.get_pixel(rocket_visual_width - 1, 0).a == 0.0 \
			and rocket_visual_image.get_pixel(0, rocket_visual_height - 1).a == 0.0 \
			and rocket_visual_image.get_pixel(rocket_visual_width - 1, rocket_visual_height - 1).a == 0.0
		var silhouette_ok: bool = rocket_visual_width >= 860 and rocket_visual_width <= 990 \
			and rocket_visual_height >= 180 and rocket_visual_height <= 340
		var center_opaque := 0
		var center_red := 0
		var nose_opaque := 0
		var nose_red := 0
		for y in range(0, rocket_visual_height, 2):
			for x in range(0, rocket_visual_width, 2):
				var c := rocket_visual_image.get_pixel(x, y)
				if c.a <= 0.5:
					continue
				var fx := float(x) / float(rocket_visual_width)
				var fy := absf(float(y) - float(rocket_visual_height) * 0.5)
				var is_red: bool = c.r > c.g + 0.12 and c.r > c.b + 0.12 and c.r > 0.35
				if fx >= 0.30 and fx <= 0.68 and fy <= float(rocket_visual_height) * 0.22:
					center_opaque += 1
					if is_red:
						center_red += 1
				if fx >= 0.58 and fx <= 0.82 and fy <= float(rocket_visual_height) * 0.30:
					nose_opaque += 1
					if is_red:
						nose_red += 1
		var rocket_palette := _rocket_hd_palette_counts(rocket_visual_image,
			Rect2i(0, 0, rocket_visual_width, rocket_visual_height), 2)
		var safe_total := float(maxi(1, int(rocket_palette["total"])))
		var red_center_ratio := float(center_red) / float(maxi(1, center_opaque))
		var red_nose_ratio := float(nose_red) / float(maxi(1, nose_opaque))
		var orange_ratio := float(rocket_palette["orange"]) / safe_total
		var cyan_ratio := float(rocket_palette["cyan"]) / safe_total
		var gold_ratio := float(rocket_palette["gold"]) / safe_total
		var steel_ratio := float(rocket_palette["steel"]) / safe_total
		var palette_ok := false
		if level <= 7:
			palette_ok = orange_ratio >= 0.08 and cyan_ratio <= 0.01 and gold_ratio <= 0.02
		elif level <= 14:
			palette_ok = cyan_ratio >= 0.045 and gold_ratio <= 0.03 and orange_ratio <= 0.07
		else:
			palette_ok = gold_ratio >= 0.045 and cyan_ratio >= 0.025 \
				and orange_ratio <= 0.06 and steel_ratio >= 0.22
		if not corners_clear or not silhouette_ok or not palette_ok \
				or red_center_ratio < 0.24 or red_nose_ratio < 0.30 or steel_ratio < 0.14:
			rocket_visual_ok = false
			rocket_visual_report += "%d:coins=%s taille=%dx%d rouge=%.2f/%.2f orange=%.3f cyan=%.3f or=%.3f acier=%.3f " % [
				level, corners_clear, rocket_visual_width, rocket_visual_height,
				red_center_ratio, red_nose_ratio, orange_ratio, cyan_ratio,
				gold_ratio, steel_ratio]
	_check("roquettes HD 1 à 20 : ogive rouge, paliers orange/cyan/or, contours bleu nuit, coins vides",
		rocket_visual_ok, rocket_visual_report)
	var rocket_source_ok := true
	var rocket_source_report := ""
	var rocket_raw_hashes: Dictionary = {}
	for level in range(1, 21):
		var raw_rocket := HangarAssets._override_image(
			HangarAssets.ROCKET_LEVEL_PATH % level, false, false)
		if raw_rocket == null or raw_rocket.get_size() != Vector2i(1024, 1024):
			rocket_source_ok = false
			rocket_source_report += "%d:source " % level
			continue
		var raw_used := raw_rocket.get_used_rect()
		var raw_clear: bool = raw_rocket.get_pixel(0, 0).a == 0.0 \
			and raw_rocket.get_pixel(1023, 0).a == 0.0 \
			and raw_rocket.get_pixel(0, 1023).a == 0.0 \
			and raw_rocket.get_pixel(1023, 1023).a == 0.0
		var raw_margin: bool = raw_used.position.x >= 20 and raw_used.position.y >= 20 \
			and raw_used.end.x <= 1004 and raw_used.end.y <= 1004
		var raw_hash := hash(raw_rocket.get_data())
		if not raw_clear or not raw_margin or rocket_raw_hashes.has(raw_hash):
			rocket_source_ok = false
			rocket_source_report += "%d:coins=%s marge=%s doublon=%s " % [
				level, raw_clear, raw_margin, rocket_raw_hashes.has(raw_hash)]
		rocket_raw_hashes[raw_hash] = level
	_check("sources roquettes 1024 × 1024 : 20 images uniques, coins vides, aucune coupe",
		rocket_source_ok, rocket_source_report)
	var base_visual_ok := true
	var base_visual_report := ""
	for level in range(1, 21):
		var visual_base_tex := HangarAssets.rocket_base_art(level)
		if visual_base_tex == null or visual_base_tex.get_size() != housing_size:
			base_visual_ok = false
			base_visual_report += "%d:taille " % level
			continue
		var base_visual_image := visual_base_tex.get_image()
		base_visual_image.convert(Image.FORMAT_RGBA8)
		var bw := base_visual_image.get_width()
		var bh := base_visual_image.get_height()
		var corners_clear: bool = base_visual_image.get_pixel(0, 0).a <= 0.1 \
			and base_visual_image.get_pixel(bw - 1, 0).a <= 0.1 \
			and base_visual_image.get_pixel(0, bh - 1).a <= 0.1 \
			and base_visual_image.get_pixel(bw - 1, bh - 1).a <= 0.1
		var bed := base_visual_image.get_pixel(16, 15)
		var bed_ok: bool = bed.a > 0.9 and bed.r < 0.20 and bed.g < 0.30 \
			and bed.b < 0.40 and bed.b > bed.r
		var rail := base_visual_image.get_pixel(16, 2)
		var rail_ok: bool = rail.a > 0.9 and rail.b > rail.r + 0.03 \
			and rail.b > rail.g and rail.r + rail.g + rail.b > 0.6
		var raw_base := HangarAssets._override_image(
			HangarAssets.ROCKET_BASE_OVERRIDE_PATH if level == 1 \
			else HangarAssets.ROCKET_BASE_LEVEL_PATH % level, false, false)
		var raw_ok := raw_base != null and raw_base.get_size() == Vector2i(1024, 1024)
		var raw_clear := false
		var raw_ratio_ok := false
		var palette_ok := false
		if raw_ok:
			var raw_used := raw_base.get_used_rect()
			raw_clear = raw_base.get_pixel(0, 0).a == 0.0 \
				and raw_base.get_pixel(1023, 0).a == 0.0 \
				and raw_base.get_pixel(0, 1023).a == 0.0 \
				and raw_base.get_pixel(1023, 1023).a == 0.0 \
				and raw_used.position.x >= 20 and raw_used.position.y >= 20 \
				and raw_used.end.x <= 1004 and raw_used.end.y <= 1004
			var raw_ratio := float(raw_used.size.y) / float(maxi(1, raw_used.size.x))
			raw_ratio_ok = raw_ratio >= 0.90 and raw_ratio <= 0.96
			var base_palette := _rocket_hd_palette_counts(raw_base, raw_used, 4)
			var total := float(maxi(1, int(base_palette["total"])))
			var orange_ratio := float(base_palette["orange"]) / total
			var cyan_ratio := float(base_palette["cyan"]) / total
			var gold_ratio := float(base_palette["gold"]) / total
			var steel_ratio := float(base_palette["steel"]) / total
			if level <= 7:
				palette_ok = orange_ratio >= 0.04 and cyan_ratio <= 0.001 \
					and gold_ratio <= 0.005 and steel_ratio >= 0.50
			elif level <= 14:
				palette_ok = cyan_ratio >= 0.04 and orange_ratio <= 0.001 \
					and gold_ratio <= 0.005 and steel_ratio >= 0.50
			else:
				palette_ok = gold_ratio >= 0.025 and cyan_ratio >= 0.005 \
					and orange_ratio <= 0.01 and steel_ratio >= 0.50
			if not palette_ok:
				base_visual_report += "%d:orange=%.3f cyan=%.3f or=%.3f acier=%.3f " % [
					level, orange_ratio, cyan_ratio, gold_ratio, steel_ratio]
		if not corners_clear or not bed_ok or not rail_ok or not raw_ok \
				or not raw_clear or not raw_ratio_ok or not palette_ok:
			base_visual_ok = false
			base_visual_report += "%d:coins=%s lit=%s rail=%s brut=%s marge=%s ratio=%s " % [
				level, corners_clear, bed_ok, rail_ok, raw_ok, raw_clear, raw_ratio_ok]
	_check("boîtiers HD 1 à 20 : berceau à rails, canal sombre, paliers orange/cyan/or, sources 1024 × 1024",
		base_visual_ok, base_visual_report)
	# Chaque ancre de la table est confrontée au PNG source : première colonne
	# contenant un pixel opaque (alpha > 0,5) dans la boîte recadrée. La table
	# reste fixe au premier tir, mais un écart avec l'image fait échouer le test.
	var tail_anchor_ok := HangarAssets.ROCKET_TAIL_ANCHORS.size() == 20
	var tail_anchor_report := ""
	for level in range(1, 21):
		var tail_anchor := HangarAssets.rocket_tail_anchor(level)
		var anchor_source := HangarAssets._override_image(
			HangarAssets.ROCKET_LEVEL_PATH % level, false, false)
		var measured_anchor := -1
		if anchor_source != null:
			var anchor_used := anchor_source.get_used_rect()
			for x in range(anchor_used.position.x, anchor_used.end.x):
				var column_opaque := false
				for y in range(anchor_used.position.y, anchor_used.end.y):
					if anchor_source.get_pixel(x, y).a > 0.5:
						column_opaque = true
						break
				if column_opaque:
					measured_anchor = x - anchor_used.position.x
					break
		if measured_anchor < 0 or not is_equal_approx(tail_anchor, float(measured_anchor)) \
				or not is_equal_approx(tail_anchor, 3.0):
			tail_anchor_ok = false
			tail_anchor_report += "%d:table=%.1f mesure=%d " % [level, tail_anchor, measured_anchor]
	_check("ancrage de flamme sur la tuyère réelle (20 niveaux)", tail_anchor_ok,
		tail_anchor_report)
	_check("ancrage de flamme borné au niveau 20",
		is_equal_approx(HangarAssets.rocket_tail_anchor(21),
			HangarAssets.rocket_tail_anchor(20)))
	var static_rocket := HangarAssets.texture(50, (2 - 1) * 2)
	_check("roquette détachée de la texture fixe", static_rocket != null
		and rocket_module_texture != null
		and static_rocket.get_image().get_data() != rocket_module_texture.get_image().get_data())
	# Au repos, la pince reste fixe au module ; le câble n'est dessiné que
	# lorsqu'une ressource est tractée (couche `grabber` + texture 109).
	var grabber := catalog.make_module(25, 1)
	var grabber_layers := HangarAssets.module_layers(grabber, grabber.level)
	var claw_texture: Texture2D = null
	for value in grabber_layers:
		var layer := value as Dictionary
		if bool(layer.get("grabber", false)):
			claw_texture = layer.get("texture", null)
	_check("pince du grappin au repos", claw_texture != null)
	_check("fil du grappin disponible", HangarAssets.grabber_wire() != null)
	# Rocket.frame = (niveau - 1) * 2 + 1 : le projectile utilise le PNG HD du
	# niveau ; la flamme des niveaux 2 à 10 est un calque séparé.
	var rocket_art := HangarAssets.rocket_art(3, true)
	var rocket_body := HangarAssets.rocket_art(3, false)
	_check("roquette HD avec flamme séparée", rocket_art != null and rocket_body != null
		and rocket_flame != null
		and rocket_art.get_image().get_data() == rocket_body.get_image().get_data()
		and HangarAssets.rocket_has_flame(3)
		and not HangarAssets.rocket_has_flame(1))
	var rocket_controller := _controller(_catalog_state())
	var rocket_owner := _module_of_type(rocket_controller, 30)
	_check("module roquette en jeu", rocket_owner != null)
	if rocket_owner != null:
		_check("roquette chargée visible au repos", rocket_owner.loaded_rocket_visible())
		rocket_controller.debug_activate_objective()
		rocket_owner.gun.target = rocket_controller.objective
		rocket_owner.gun.angle = -PI / 2.0
		rocket_owner.current_delay = 0
		rocket_owner.current_bullet = 1
		rocket_controller.weapons._shoot(rocket_owner)
		_check("roquette chargée cachée au tir", not rocket_owner.loaded_rocket_visible(),
			"délai %d" % rocket_owner.current_delay)
		rocket_owner.current_delay = int(rocket_owner.delay / 2.0)
		_check("roquette chargée cachée à mi-recharge",
			not rocket_owner.loaded_rocket_visible())
		rocket_owner.current_delay = int(rocket_owner.delay / 2.0) - 1
		_check("roquette chargée réaffichée après mi-recharge",
			rocket_owner.loaded_rocket_visible())
		rocket_owner.current_delay = 0
		var rocket_projectile := GameProjectile.new()
		rocket_projectile.setup_rocket(Vector2.ZERO, 0.0, 6, 3, null, rocket_owner,
			Vector2(800, 600))
		_check("roquette non redimensionnée", is_equal_approx(rocket_projectile.scale, 1.0))
	# Gun.fire : `fire.frame = module.bulletType` sur les deux images de 87.
	_check("feu de bouche pair", is_zero_approx(GameEffect.create_muzzle(
		Vector2.ZERO, 0.0, 5, 2).frame))
	_check("feu de bouche impair", is_equal_approx(GameEffect.create_muzzle(
		Vector2.ZERO, 0.0, 5, 3).frame, 1.0))
	# generateGun met l'enfant `body` à l'échelle autour de son point
	# d'enregistrement (32,32) : l'art du canon reste centré dans la texture à
	# tous les niveaux. Sinon le canon dérive de 9,6 px au niveau 5 et le point
	# de sortie tombe à côté : le feu de bouche flotte devant la tourelle.
	# `shootPoint = right - width / 2` sur le canon dessiné ; avant le correctif
	# d'ancrage, le niveau 5 donnait 31 px (bord de la texture), hors de l'art.
	var laser_gun_l5: Dictionary = {}
	for level in [1, 5, 11]:
		var gun := TextureGenerator.generate_gun(39, 7960, level)
		var gun_image: Image = gun.get("image", null)
		_check("canon laser niveau %d généré" % level, gun_image != null)
		if gun_image == null:
			continue
		_check("point de sortie du canon laser niveau %d" % level,
			is_equal_approx(float(gun.get("shootPoint", -1.0)),
				{1: 13.0, 5: 16.0, 11: 21.0}[level]),
			str(gun.get("shootPoint", "aucun")))
		if level > 1:
			# À faible échelle l'art dissymétrique ne distingue pas les deux
			# ancrages (centre de bbox 30,0 après correctif contre 31,9 avant) ;
			# les niveaux élevés, eux, sont sans ambiguïté (37,5 avant au 5).
			var bounds := _opaque_bounds(gun_image)
			var centre := bounds.get_center()
			var target := Vector2(gun_image.get_width(), gun_image.get_height()) / 2.0
			_check("canon laser niveau %d centré" % level,
				absf(centre.x - target.x) <= 3.0 and absf(centre.y - target.y) <= 3.0,
				"%s vs %s" % [centre, target])
		if level == 5:
			laser_gun_l5 = gun
	if not laser_gun_l5.is_empty():
		var laser_image: Image = laser_gun_l5.get("image")
		var laser_bounds := _opaque_bounds(laser_image)
		# Le feu de bouche doit rester posé sur l'art dessiné, pas au-delà du
		# bord de la texture.
		var muzzle_x := float(laser_image.get_width()) / 2.0 \
			+ float(laser_gun_l5.get("shootPoint", 0.0))
		_check("feu de bouche sur le canon (niveau 5)",
			muzzle_x <= laser_bounds.end.x - 2.0 and muzzle_x >= laser_bounds.get_center().x,
			"feu %.1f, art %.1f..%.1f" % [muzzle_x, laser_bounds.position.x,
				laser_bounds.end.x])
	# La roquette suit la même règle de mise à l'échelle (`body` en 31,16).
	var rockets := 0
	for level in [1, 5, 11, 20]:
		var rocket_texture := HangarAssets.rocket_art(level, false)
		if rocket_texture != null and rocket_texture.get_width() > 64:
			rockets += 1
	_check("roquettes HD aux niveaux 1/5/11/20", rockets == 4, str(rockets))
	var game_font := HangarAssets.font()
	## `HangarAssets.font()` retombe sur la police système si l'import manque :
	## vérifier la ressource réelle, sinon le test des accents passerait à tort.
	_check("police Days One importée", game_font is FontFile
		and str(game_font.resource_path).ends_with("DaysOne-Regular.ttf"),
		str(game_font.resource_path) if game_font != null else "absente")
	var missing := ""
	if game_font != null:
		for c in ["é", "È", "ç", "œ", "à", "ô", "î", "ù", "«", "»", "…", "–", "’"]:
			if not game_font.has_char(c.unicode_at(0)):
				missing += c
	_check("police avec accents français", game_font != null and missing.is_empty(),
		"manquants : %s" % missing)
	var atlas := HangarAssets.texture(26)
	if atlas != null:
		_check("atlas de terrain 8 x 2", atlas.get_width() >= 500 and atlas.get_height() >= 128,
			"%dx%d" % [atlas.get_width(), atlas.get_height()])
	_end()


func _rocket_hd_palette_counts(image: Image, region: Rect2i, step: int) -> Dictionary:
	## Compte les pixels des palettes du kit lance-roquettes dans une région.
	## Orange et or sont disjoints (écart rouge-vert < 0,25 pour l'or) : l'or
	## n'est jamais compté comme orange, et inversement.
	var counts := {"total": 0, "orange": 0, "cyan": 0, "gold": 0, "steel": 0}
	for y in range(region.position.y, region.end.y, step):
		for x in range(region.position.x, region.end.x, step):
			var c := image.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			counts["total"] = int(counts["total"]) + 1
			if c.r > 0.70 and c.g > 0.30 and c.g < 0.78 and c.b < 0.45 and c.r - c.g >= 0.25:
				counts["orange"] = int(counts["orange"]) + 1
			if c.g > c.r + 0.22 and c.b > c.r + 0.25 and c.b > 0.55:
				counts["cyan"] = int(counts["cyan"]) + 1
			if c.r > 0.55 and c.g > 0.38 and c.b < 0.58 and c.r - c.g >= 0.08 and c.r - c.g < 0.25:
				counts["gold"] = int(counts["gold"]) + 1
			if c.b > c.r + 0.08 and c.b > c.g + 0.02 and c.b > 0.15 and c.b < 0.80:
				counts["steel"] = int(counts["steel"]) + 1
	return counts


func _opaque_bounds(image: Image) -> Rect2:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for x in range(image.get_width()):
		for y in range(image.get_height()):
			if image.get_pixel(x, y).a > 0.0:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2()
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x + 1, max_y - min_y + 1))


func _image_pixels(image: Image, size: Vector2i) -> PackedByteArray:
	## Pixels du niveau 0 d'une texture RGBA8, sans ses mipmaps.
	if image == null:
		return PackedByteArray()
	var byte_count := size.x * size.y * 4
	var data := image.get_data()
	return data.slice(0, mini(byte_count, data.size()))
