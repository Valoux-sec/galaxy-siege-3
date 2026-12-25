extends "res://scripts/game/game_asset_rocket_tests.gd"
## Conteneurs, ressources et bordures du monde de jeu.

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
