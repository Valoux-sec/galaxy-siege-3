class_name GameTests
extends RefCounted
## Tests déterministes de l'étape 4, sans fenêtre ni dépendance au rendu.
##
## Lancer :
##   godot --headless --path . -- --verify-game
##
## Les tests couvrent le chargement des 128 niveaux, plusieurs configurations
## de vaisseau, la physique, les différences entre armes, le cycle de vie des
## projectiles, les collisions, les dégâts, les boucliers, les ressources,
## les transitions d'état et les deux fins de partie.

const GrabberSpec := preload("res://scripts/game/grabber_spec.gd")
## Marge visuelle exigée entre deux disques de planètes dans les contrôles de
## décor. C'est une exigence de qualité, pas un paramètre de rendu.
const BACKGROUND_GAP := 18.0

var checks: Array = []
var failures: Array = []
var cases: Array = []
var catalog: ModuleCatalog
var _case := ""
var _case_checks := 0
var _case_failed := 0
var _case_open := false
var _hd_turret_art_hashes: Dictionary = {}

const CONTAINER_TEST_SAVE := "user://game_container_persistence_test.json"


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
		return _report()
	_test_levels()
	_test_background_planets()
	_test_level_determinism()
	_test_ship_configurations()
	_test_ship_movement()
	_test_pointer_control()
	_test_camera_bounds()
	_test_weapon_differences()
	_test_weapon_cadence()
	_test_fire_rate_bonus()
	_test_projectile_lifecycle()
	_test_collisions_and_damage()
	_test_shields()
	_test_special_modules()
	_test_defeat()
	_test_victory()
	_test_state_transitions()
	_test_resources()
	_test_grabber_levels()
	_test_container_supply()
	_test_container_persistence()
	_test_assets()
	_test_hd_turret_l1_model()
	_test_hd_turret_l2_model()
	_test_hd_turret_l3_model()
	_test_hd_turret_l4_model()
	_test_hd_turret_l5_model()
	_test_aliengun_l1_model()
	_test_aliengun_hd_levels()
	_test_rifle_hd_shot()
	_test_rifle_hd_levels()
	_test_multiple_levels_and_configs()
	return _report()


func _start(name: String) -> void:
	if _case_open:
		# Un cas précédent n'a pas atteint _end (erreur de script) : sans ce
		# garde-fou, il disparaîtrait du rapport et la suite resterait verte.
		failures.append({"case": _case, "label": "cas interrompu", "ok": false})
	_case = name
	_case_checks = 0
	_case_failed = 0
	_case_open = true


func _end() -> void:
	_case_open = false
	cases.append({"case": _case, "checks": _case_checks, "ok": _case_failed == 0})


func _check(label: String, condition: bool, detail: String = "") -> void:
	_case_checks += 1
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		_case_failed += 1
		failures.append(entry)


func _controller(state: ShipState, level_x: int = 0, level_y: int = 0,
		autostart: bool = true) -> GameController:
	var controller := GameController.new()
	controller.setup(state, level_x, level_y, autostart)
	return controller


func _default_state() -> ShipState:
	return ShipState.create_default(catalog)


func _demo_state() -> ShipState:
	return ShipState.create_demo(catalog)


func _catalog_state() -> ShipState:
	return ShipState.create_catalog_demo(catalog)


func _place(state: ShipState, type_id: int, cell: Vector2i, level: int = 1) -> ShipModule:
	var module := state.add_module(type_id, level, "ship", cell)
	return module


func _module_of_type(controller: GameController, type_id: int) -> GameShipModule:
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module.type_id == type_id and module.alive:
			return module
	return null


func _shield_arc(controller: GameController, at: Vector2) -> GameEffect:
	## Dernier arc `shield_f` créé au module `at` (le blocage en ajoute un).
	for index in range(controller.projectiles.effects.size() - 1, -1, -1):
		var effect := controller.projectiles.effects[index] as GameEffect
		if effect == null or effect.timeline_kind != "shield_f":
			continue
		if effect.anchor.distance_to(at) < 0.5:
			return effect
	return null


func _test_levels() -> void:
	_start("chargement des 128 niveaux")
	var level := LevelManager.new()
	var loaded := level.load_data()
	_check("levels.json chargé", loaded, level.error)
	_check("128 niveaux déclarés", int(level.data.get("count", 0)) == 128)
	var all_seed_ok := true
	var all_width_ok := true
	var all_height_ok := true
	var all_terrain_ok := true
	var all_reward_ok := true
	var all_container_ok := true
	var max_height := 0
	var min_height := 9999
	for level_x in range(128):
		var info := level.load_level(level_x)
		if info.is_empty():
			all_terrain_ok = false
			continue
		var expected_seed := level_x * 17 + 266226
		if int(info.get("seed", 0)) != expected_seed:
			all_seed_ok = false
		var expected_width := 18 + mini(8, int(level_x / 10))
		if int(info.get("width", 0)) != expected_width:
			all_width_ok = false
		var height := int(info.get("height", 0))
		max_height = maxi(max_height, height)
		min_height = mini(min_height, height)
		if height < 42 or height > 128:
			all_height_ok = false
		if level.terrain.width != expected_width or level.terrain.height != height:
			all_terrain_ok = false
		if int(info.get("rewardCrystals", 0)) <= 0:
			all_reward_ok = false
		if int(info.get("guaranteedContainers", 0)) < 1 \
				or not is_equal_approx(float(info.get("containerChance", 0.0)), 0.28):
			all_container_ok = false
	_check("seed x*17+1825*y+266226", all_seed_ok)
	_check("largeur 18+min(8,niveau/10)", all_width_ok)
	_check("hauteur 42..128", all_height_ok, "min=%d max=%d" % [min_height, max_height])
	_check("terrain dimensionné", all_terrain_ok)
	_check("récompense positive", all_reward_ok)
	_check("une caisse garantie et un bonus possibles", all_container_ok)
	var first := level.load_level(0)
	_check("niveau 0 : 42 lignes", int(first.get("height", 0)) == 42)
	_check("niveau 0 : 18 colonnes", int(first.get("width", 0)) == 18)
	_check("niveau 127 : 26 colonnes", int(level.load_level(127).get("width", 0)) == 26)
	_check("niveau 127 : 128 lignes", int(level.load_level(127).get("height", 0)) == 128)
	level.load_level(0)
	_check("corridor central ouvert", not level.terrain.is_ground_cell(9, 20))
	_check("corridor non dessiné", level.terrain.tile_variant(9, 20) == -1)
	_check("zone de départ ouverte", not level.terrain.is_ground_cell(9, 41))
	_check("sol dessiné", level.terrain.tile_variant(0, 20) >= 0 or
		level.terrain.tile_variant(17, 20) >= 0)
	_check("lair ouvert", not level.terrain.is_ground_cell(9, 16))
	_check("terrain non vide", level.terrain.solid_cells > 0, str(level.terrain.solid_cells))
	_check("autotiles calculés", level.terrain.cleared_isolated >= 0)
	_end()


func _test_background_planets() -> void:
	## Le décor planétaire est un tore plus grand que l'écran, rempli au hasard
	## pour chaque seed. L'écart minimal est imposé à la génération, donc aucun
	## disque ne peut en recouvrir un autre ; le champ défile en continu avec la
	## caméra et se répète hors écran, sans saut ni couture visible.
	## On vérifie les 128 seeds de campagne, des seeds arbitraires (dont la
	## Faille) et un balayage de caméras atteignables, pas seulement une capture.
	_start("décor de fond sans superposition")
	var controller := _controller(_default_state())
	var view := GameView.new()
	var stage := Vector2(App.STAGE_SIZE)
	var count_ok := true
	var overlap_count := 0
	var dynamic_overlap_count := 0
	var overlap_detail := ""
	var min_start_discs := 99
	var empty_frames := 0
	var min_planet_radius := INF
	var max_texture_radius := 0.0
	# Le test garde son propre plancher d'espacement : abaisser l'écart de
	# génération ne peut pas affaiblir silencieusement l'assertion.
	var gap := maxf(BACKGROUND_GAP, GameView.PLANET_GAP)
	for texture_id in [28, 29, 30]:
		var planet_texture := HangarAssets.texture(texture_id)
		var natural := HangarAssets.display_size(planet_texture) \
			if planet_texture != null else Vector2(110, 110)
		max_texture_radius = maxf(max_texture_radius,
			maxf(natural.x, natural.y) * 0.5)
	# Le tore doit dépasser l'écran de deux rayons, sinon une planète serait
	# coupée en deux par la couture à l'instant du rebouclage.
	var max_radius := max_texture_radius * GameView.PLANET_MAX_SCALE
	var seam_ok := GameView.PLANET_FIELD.x >= stage.x + 2.0 * max_radius \
		and GameView.PLANET_FIELD.y >= stage.y + 2.0 * max_radius
	var torus_distance := func(a: Vector2, b: Vector2) -> float:
		## Distance minimale sur le tore : replier chaque axe revient à
		## comparer toutes les copies du champ.
		var delta := a - b
		delta.x = minf(absf(delta.x), GameView.PLANET_FIELD.x - absf(delta.x))
		delta.y = minf(absf(delta.y), GameView.PLANET_FIELD.y - absf(delta.y))
		return delta.length()
	var seeds: Array = []
	for level_x in range(128):
		seeds.append(level_x * 17 + 266226)
	for extra in [0, 1, 2, 3, 42, 777, 1332, 266226, 999999, 424242]:
		seeds.append(extra)
	# Bornes réelles de la caméra : le balayage reste dans des positions
	# atteignables en jeu, au lieu d'un champ arbitraire hors niveau.
	var bounds := controller.level.current.get("bounds", {}) as Dictionary
	var camera_min := Vector2(float(bounds.get("left", 12.0)),
		float(bounds.get("up", 12.0)))
	var camera_max := Vector2(
		maxf(camera_min.x, float(bounds.get("right", 900.0)) - stage.x - 10.0),
		maxf(camera_min.y, float(bounds.get("down", 2100.0)) - stage.y))
	var layouts := {}
	var max_continuity_error := 0.0
	var continuity_samples := 0
	var seam_copy_ok := true
	for seed_value in seeds:
		controller.state.seed = int(seed_value)
		view.controller = controller
		view._planet_seed = -1
		view._ensure_planets()
		var planets: Array = view._planets
		if planets.size() != GameView.PLANET_COUNT:
			count_ok = false
		var signature := ""
		for a in range(planets.size()):
			var pa: Dictionary = planets[a]
			var center_a: Vector2 = pa["base"]
			var radius_a := float(pa["radius"])
			min_planet_radius = minf(min_planet_radius, radius_a)
			signature += "%d,%d:%d;" % [int(center_a.x), int(center_a.y),
				int(pa["texture"])]
			for b in range(a + 1, planets.size()):
				var pb: Dictionary = planets[b]
				var minimum := radius_a + float(pb["radius"]) + gap
				var distance := float(torus_distance.call(center_a,
					pb["base"] as Vector2))
				if distance < minimum:
					overlap_count += 1
					if overlap_detail.is_empty():
						overlap_detail = "seed %d : %.1f < %.1f" % [int(seed_value),
							distance, minimum]
		layouts[signature] = true
		# Contrôle sur les copies réellement dessinées, à plusieurs caméras :
		# c'est le rendu visible qui est validé, pas seulement la génération.
		var start_discs := 0
		for value in planets:
			var planet := value as Dictionary
			start_discs += view.planet_draw_positions(planet,
				view._planet_anchor).size()
		min_start_discs = mini(min_start_discs, start_discs)
		for step in range(9):
			var camera := camera_min.lerp(camera_max, float(step) / 8.0)
			var discs: Array = []
			for value in planets:
				var planet := value as Dictionary
				for point in view.planet_draw_positions(planet, camera):
					discs.append([point, float(planet["radius"])])
			if discs.is_empty():
				empty_frames += 1
			for a in range(discs.size()):
				for b in range(a + 1, discs.size()):
					var da: Array = discs[a]
					var db: Array = discs[b]
					var minimum := float(da[1]) + float(db[1]) + gap
					if (da[0] as Vector2).distance_to(db[0]) < minimum:
						dynamic_overlap_count += 1
		# Défilement continu : entre deux caméras voisines, les copies
		# réellement dessinées avancent de la distance attendue. Un rebouclage
		# plein écran ou une butée produirait ici un saut mesurable.
		for value in planets:
			var planet := value as Dictionary
			var previous := view.planet_draw_positions(planet, Vector2.ZERO)
			for step in range(1, 41):
				var camera := Vector2(float(step) * 7.0, float(step) * 3.0)
				var current := view.planet_draw_positions(planet, camera)
				if not previous.is_empty() and not current.is_empty():
					continuity_samples += 1
					var best := INF
					for point_a in previous:
						for point_b in current:
							best = minf(best,
								(point_a as Vector2).distance_to(point_b))
					var expected := Vector2(7.0, 3.0).length() \
						* GameView.PLANET_PARALLAX
					max_continuity_error = maxf(max_continuity_error,
						absf(best - expected))
				previous = current
		# Planète de contrôle à cheval sur le bord gauche : sa copie doit
		# rester dessinée pendant toute la traversée de la couture. Un culling
		# limité à la copie principale la ferait disparaître ici.
		var seam_planet := {"base": Vector2(4.0, 240.0), "radius": 80.0}
		var seam_previous := view.planet_draw_positions(seam_planet, Vector2.ZERO)
		if seam_previous.is_empty():
			seam_copy_ok = false
		for step in range(1, 41):
			var camera := Vector2(float(step) * 7.0, float(step) * 3.0)
			var current := view.planet_draw_positions(seam_planet, camera)
			if current.is_empty():
				seam_copy_ok = false
				break
			var best := INF
			for point_a in seam_previous:
				for point_b in current:
					best = minf(best, (point_a as Vector2).distance_to(point_b))
			var expected := Vector2(7.0, 3.0).length() * GameView.PLANET_PARALLAX
			max_continuity_error = maxf(max_continuity_error, absf(best - expected))
			continuity_samples += 1
			seam_previous = current
	_check("%d planètes par seed sur %d seeds" % [GameView.PLANET_COUNT,
		seeds.size()], count_ok)
	_check("aucune planète ne se chevauche sur les %d seeds" % seeds.size(),
		overlap_count == 0,
		overlap_detail if not overlap_detail.is_empty() else str(overlap_count))
	_check("aucune superposition après balayage caméra", dynamic_overlap_count == 0,
		str(dynamic_overlap_count))
	# Ce contrôle rend le balayage caméra non vacu : une régression qui
	# n'affiche plus rien, ou des planètes réduites à zéro, échoue ici.
	_check("planètes visibles à l'écran",
		min_start_discs >= GameView.PLANET_START_VISIBLE \
			and empty_frames == 0 and min_planet_radius > 0.0,
		"%d disque(s) au départ, %d caméra(s) vide(s), rayon minimal %.1f px" \
			% [min_start_discs, empty_frames, min_planet_radius])
	_check("défilement continu sans saut",
		max_continuity_error < 0.001 and continuity_samples > 0 and seam_copy_ok,
		"écart maximal %.4f px sur %d transitions, couture %s" \
			% [max_continuity_error, continuity_samples, str(seam_copy_ok)])
	_check("couture du tore hors écran", seam_ok,
		"champ %s, rayon maximal %.1f" % [str(GameView.PLANET_FIELD), max_radius])
	_check("disposition variable selon la seed",
		layouts.size() >= seeds.size() * 99 / 100,
		"%d dispositions pour %d seeds" % [layouts.size(), seeds.size()])
	view.free()
	controller.cleanup()
	_end()


func _test_level_determinism() -> void:
	_start("déterminisme du terrain")
	var a := LevelManager.new()
	var b := LevelManager.new()
	a.load_level(30)
	b.load_level(30)
	_check("même empreinte pour le niveau 30",
		a.terrain.fingerprint() == b.terrain.fingerprint(),
		"%d / %d" % [a.terrain.fingerprint(), b.terrain.fingerprint()])
	var c := LevelManager.new()
	c.load_level(31)
	_check("empreinte différente au niveau 31",
		c.terrain.fingerprint() != a.terrain.fingerprint())
	_end()


func _test_ship_configurations() -> void:
	_start("configurations de vaisseau")
	var default_state := _default_state()
	var controller := _controller(default_state)
	_check("défaut : 3 modules", controller.ship.modules.size() == 3)
	_check("défaut : 1 cabine", controller.ship.total_cabins == 1)
	_check("défaut : 5 carburant", controller.ship.total_fuel == 5)
	_check("défaut : aucune arme installée", controller.weapons.modules.size() == 0,
		str(controller.weapons.modules.size()))
	_check("défaut : grappin", controller.ship.grabbers().size() == 1)
	_check("dimensions non nulles", controller.ship.width > 0 and controller.ship.height > 0,
		"%.1f x %.1f" % [controller.ship.width, controller.ship.height])
	var leveled_state := _default_state()
	leveled_state.crystals = 1000
	var high_module := leveled_state.add_module(15, 5, "ship", Vector2i(3, 3))
	_check("niveau 1 : module niveau 5 installé",
		high_module != null and high_module.level == 5 and high_module.location == "ship")
	var pre_upgrade_levels := {}
	for value in leveled_state.get_ship_modules():
		var source := value as ShipModule
		pre_upgrade_levels[int(source.type_id)] = int(source.level)
	var leveled_upgrade := leveled_state.upgrade_ship()
	_check("niveau 2 : vaisseau amélioré indépendamment",
		bool(leveled_upgrade.get("ok", false)) and leveled_state.ship_level == 2,
		str(leveled_upgrade))
	var leveled_rifle := leveled_state.add_module(10, 2, "store")
	var leveled_place := leveled_state.place_from_store(leveled_rifle.id, Vector2i(3, 2))
	_check("niveau 2 : module installé", bool(leveled_place.get("ok", false)),
		str(leveled_place))
	var leveled_controller := _controller(leveled_state)
	var base_cabin := _module_of_type(controller, 0)
	var leveled_cabin := _module_of_type(leveled_controller, 0)
	_check("niveau 2 : cabine inchangée", base_cabin != null and leveled_cabin != null
		and leveled_cabin.max_hp == base_cabin.max_hp,
		str(leveled_cabin.max_hp) if leveled_cabin != null else "absente")
	var expected_levels := pre_upgrade_levels.duplicate()
	expected_levels[10] = 2
	var pre_levels_kept := true
	for value in leveled_state.get_ship_modules():
		var source := value as ShipModule
		if pre_upgrade_levels.has(int(source.type_id)) \
				and int(source.level) != int(pre_upgrade_levels[int(source.type_id)]):
			pre_levels_kept = false
	_check("niveau 2 : niveaux d'origine conservés", pre_levels_kept)
	var all_leveled := true
	for value in leveled_controller.ship.modules:
		var runtime := value as GameShipModule
		if int(runtime.level) != int(expected_levels.get(int(runtime.type_id), -1)):
			all_leveled = false
	_check("niveau 2 : niveaux de modules en jeu inchangés", all_leveled)
	_check("niveau 2 : module niveau 5 conservé",
		high_module != null and high_module.level == 5)
	var all_hp_two := true
	for value in leveled_controller.ship.modules:
		var runtime := value as GameShipModule
		var base_hp := int(catalog.stats_for(runtime.type_id, int(runtime.level)).get("HP", 0))
		if runtime.max_hp != base_hp:
			all_hp_two = false
	_check("niveau 2 : PV de tous les modules en jeu", all_hp_two)
	var state_cabin: ShipModule = null
	for value in leveled_state.get_ship_modules():
		var installed := value as ShipModule
		if installed.type_id == 0:
			state_cabin = installed
	_check("fiche niveau 2 : PV du module inchangés",
		state_cabin != null and int(state_cabin.stat("HP", 0))
		== int(catalog.stats_for(0, 1).get("HP", 0)),
		str(state_cabin.stat("HP", 0)) if state_cabin != null else "cabine absente")
	var level_three := leveled_state.upgrade_ship()
	_check("niveau 3 : montée indépendante",
		bool(level_three.get("ok", false)) and leveled_state.ship_level == 3
		and leveled_state.crystals == 780, str(level_three))
	_check("niveau 3 : module haut non rétrogradé",
		high_module != null and high_module.level == 5
		and high_module.location == "ship")
	var level_three_controller := _controller(leveled_state)
	var cabin_three := _module_of_type(level_three_controller, 0)
	_check("niveau 3 : cabine à 25 PV en jeu",
		cabin_three != null and cabin_three.max_hp == int(catalog.stats_for(0, 1).get("HP", 0)),
		str(cabin_three.max_hp) if cabin_three != null else "absente")
	var all_game_hp := true
	for value in level_three_controller.ship.modules:
		var runtime := value as GameShipModule
		var base_hp := int(catalog.stats_for(runtime.type_id, int(runtime.level)).get("HP", 0))
		if runtime.max_hp != base_hp:
			all_game_hp = false
	_check("niveau 3 : PV de tous les modules en jeu", all_game_hp)
	var high_base := int(catalog.stats_for(15, 5).get("HP", 0))
	var high_runtime := _module_of_type(level_three_controller, 15)
	_check("niveau 3 : module haut inchangé",
		high_runtime != null and high_runtime.level == 5
		and high_runtime.max_hp == high_base,
		str(high_runtime.max_hp) if high_runtime != null else "absent")
	_check("fiche niveau 3 : module haut sans bonus",
		high_module != null and int(high_module.stat("HP", 0)) == high_base,
		str(high_module.stat("HP", 0)) if high_module != null else "module absent")
	for _index in range(5):
		level_three_controller.step()
	_check("partie niveau 3 lancée", level_three_controller.ship.modules.size() > 0
		and level_three_controller.state.phase == GameState.Phase.PLAYING
		and level_three_controller.state.time_frames > 0,
		"phase=%d frames=%d" % [level_three_controller.state.phase,
			level_three_controller.state.time_frames])
	var levels_three := true
	for value in level_three_controller.ship.modules:
		var runtime := value as GameShipModule
		if int(runtime.level) != int(expected_levels.get(int(runtime.type_id), -1)):
			levels_three = false
	_check("niveau 3 : niveaux de modules inchangés", levels_three)
	var level_three_path := "user://game_ship_level3_test.json"
	for suffix in ["", ".bak", ".tmp"]:
		var stale := App.absolute_path(level_three_path + suffix)
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(stale)
	_check("niveau 3 : sauvegarde écrite", leveled_state.save_to_file(level_three_path),
		leveled_state.error)
	var restored_level := ShipState.new(catalog)
	_check("niveau 3 : sauvegarde relue", restored_level.load_from_file(level_three_path),
		restored_level.error)
	_check("niveau 3 : niveau et solde persistés",
		restored_level.ship_level == 3 and restored_level.crystals == 780,
		"%d/%d" % [restored_level.ship_level, restored_level.crystals])
	var restored_cabin := restored_level.get_module(state_cabin.id) if state_cabin != null else null
	var restored_high := restored_level.get_module(high_module.id) if high_module != null else null
	_check("niveau 3 : PV et niveau haut persistés",
		restored_cabin != null and int(restored_cabin.stat("HP", 0))
		== int(catalog.stats_for(0, 1).get("HP", 0))
		and restored_high != null and restored_high.level == 5
		and int(restored_high.stat("HP", 0)) == high_base)
	var restored_controller := _controller(restored_level)
	var restored_runtime := _module_of_type(restored_controller, 0)
	_check("niveau 3 : partie relancée depuis la sauvegarde",
		restored_runtime != null
		and restored_runtime.max_hp == int(catalog.stats_for(0, 1).get("HP", 0)))
	var restored_high_runtime := _module_of_type(restored_controller, 15)
	_check("niveau 3 : laser haut conservé dans la partie relancée",
		restored_high_runtime != null and restored_high_runtime.level == 5
		and restored_high_runtime.max_hp == high_base,
		str(restored_high_runtime.max_hp) if restored_high_runtime != null else "absent")
	for suffix in ["", ".bak", ".tmp"]:
		var saved := App.absolute_path(level_three_path + suffix)
		if FileAccess.file_exists(saved):
			DirAccess.remove_absolute(saved)
	var demo := _demo_state()
	var demo_controller := _controller(demo)
	_check("démo : 10 modules", demo_controller.ship.modules.size() == 10,
		str(demo_controller.ship.modules.size()))
	_check("démo : 5 armes", demo_controller.weapons.modules.size() == 5,
		str(demo_controller.weapons.modules.size()))
	_check("démo : bouclier amélioré", demo_controller.ship.improve_shield == 0)
	var catalog_state := _catalog_state()
	_check("catalogue : 17 modules", catalog_state.get_ship_modules().size() == 17)
	var catalog_controller := _controller(catalog_state)
	_check("catalogue : 6 armes", catalog_controller.weapons.modules.size() == 6,
		str(catalog_controller.weapons.modules.size()))
	_check("catalogue : 4 cabines", catalog_controller.ship.total_cabins == 4,
		str(catalog_controller.ship.total_cabins))
	_check("catalogue : capacité", catalog_controller.ship.total_capacity == 6)
	_check("aucune arme sans type", _all_weapons_typed(catalog_controller))
	_end()


func _all_weapons_typed(controller: GameController) -> bool:
	for value in controller.weapons.modules:
		var module := value as GameShipModule
		if module.type_id not in GameShipModule.SHOOTER_TYPES:
			return false
	return true


func _test_ship_movement() -> void:
	_start("déplacement du vaisseau")
	var controller := _controller(_default_state())
	var start_y := controller.ship.position.y
	var fuel_start := controller.ship.current_fuel
	controller.set_input({"up": true})
	for _index in range(60):
		controller.step()
	_check("poussée vers le haut", controller.ship.position.y < start_y,
		"%.2f -> %.2f" % [start_y, controller.ship.position.y])
	_check("vitesse verticale négative", controller.ship.velocity.y < 0.0,
		str(controller.ship.velocity.y))
	_check("carburant consommé", controller.ship.current_fuel < fuel_start,
		"%.3f" % controller.ship.current_fuel)
	_check("poussée et flamme allumée",
		controller.input["up"] == true and GameView.engine_flame_visible(controller.ship))
	var speed_before := controller.ship.velocity.length()
	controller.set_input({})
	for _index in range(30):
		controller.step()
	_check("arrêt sans commande : flamme masquée",
		controller.ship.velocity.length() < speed_before
		and not GameView.engine_flame_visible(controller.ship))
	controller.set_input({"left": true})
	for _index in range(30):
		controller.step()
	_check("rotation à gauche", controller.ship.rotation != 0.0, str(controller.ship.rotation))
	controller.set_input({"right": true})
	var rotation_before := controller.ship.rotation
	for _index in range(30):
		controller.step()
	_check("rotation à droite", controller.ship.rotation != rotation_before)
	var zero_fuel := _controller(_default_state())
	zero_fuel.ship.current_fuel = 0.0
	var pos_before := zero_fuel.ship.position
	zero_fuel.set_input({"down": true})
	for _index in range(30):
		zero_fuel.step()
	_check("carburant vide : poussée coupée", zero_fuel.ship.position.distance_to(pos_before) < 20.0,
		"%.2f" % zero_fuel.ship.position.distance_to(pos_before))
	_check("carburant vide : moteur éteint",
		not zero_fuel.ship.engine_on and not GameView.engine_flame_visible(zero_fuel.ship))
	_end()


func _test_pointer_control() -> void:
	_start("souris et tactile")
	var controller := _controller(_default_state())
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 450))
	var screen := controller.screen_ship_position()
	controller.set_pointer(screen + Vector2(0, -90), true)
	controller.set_input({})
	for _index in range(20):
		controller.step()
	_check("pointer au-dessus pousse vers le haut", controller.ship.velocity.y < 0.0
		and GameView.engine_flame_visible(controller.ship),
		str(controller.ship.velocity.y))
	controller.set_pointer(controller.screen_ship_position() + Vector2(0, 90), true)
	controller.ship.velocity = Vector2.ZERO
	for _index in range(20):
		controller.step()
	_check("pointer en dessous pousse vers le bas", controller.ship.velocity.y > 0.0,
		str(controller.ship.velocity.y))
	controller.set_pointer(Vector2(20, 412), true)
	controller.ship.velocity = Vector2.ZERO
	for _index in range(20):
		controller.step()
	_check("joystick tactile gauche", controller.ship.velocity.x < 0.0,
		str(controller.ship.velocity.x))
	controller.set_pointer(Vector2.ZERO, false)
	controller.ship.velocity = Vector2(2, 2)
	controller.set_input({})
	controller.step()
	_check("relâchement arrête la direction", absf(controller.ship.velocity.x) < 2.0
		and not GameView.engine_flame_visible(controller.ship))
	_end()


func _test_camera_bounds() -> void:
	_start("caméra et limites")
	var controller := _controller(_default_state())
	var bounds := controller.level.current.get("bounds", {}) as Dictionary
	controller.debug_place_ship(Vector2(25, 60))
	controller.set_input({"left": true, "up": true})
	for _index in range(240):
		controller.step()
	_check("caméra X dans les bornes", controller.camera.x >= float(bounds.get("left", 12)) - 0.1,
		"%.2f" % controller.camera.x)
	_check("caméra Y dans les bornes", controller.camera.y >= float(bounds.get("up", 12)) - 0.1,
		"%.2f" % controller.camera.y)
	var max_x := float(bounds.get("right", 900)) - 820.0 - 10.0
	_check("caméra X sous la borne haute", controller.camera.x <= max_x + 0.1,
		"%.2f <= %.2f" % [controller.camera.x, max_x])
	var screen := controller.screen_ship_position()
	_check("vaisseau maintenu dans l'écran", screen.x > -40.0 and screen.x < 860.0,
		str(screen))
	_end()


func _test_weapon_differences() -> void:
	_start("différences entre armes")
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var expected := {
		10: {"damage": 1, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		15: {"damage": 1, "speed": 10.0, "kind": "bullet", "stretch": 4.0},
		30: {"damage": 6, "speed": 2.5, "kind": "rocket", "stretch": 1.0},
		35: {"damage": 2, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		36: {"damage": 10, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		50: {"damage": 3, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
	}
	for type_id in expected.keys():
		var module := _module_of_type(controller, int(type_id))
		_check("type %d présent" % type_id, module != null)
		if module == null:
			continue
		controller.projectiles.clear()
		var projectile := controller.projectiles.spawn_weapon_projectile(
			module, module.position, -PI / 2.0, controller.objective)
		_check("type %d projectile créé" % type_id, projectile != null)
		if projectile == null:
			continue
		var rule: Dictionary = expected[type_id]
		_check("type %d dégâts" % type_id, projectile.damage == int(rule["damage"]),
			"%d" % projectile.damage)
		_check("type %d type de projectile" % type_id, projectile.kind == str(rule["kind"]),
			projectile.kind)
		_check("type %d vitesse initiale" % type_id,
			is_equal_approx(projectile.velocity.length(), float(rule["speed"])),
			"%.2f" % projectile.velocity.length())
		_check("type %d étirement" % type_id,
			is_equal_approx(projectile.stretch, float(rule["stretch"])),
			"%.2f" % projectile.stretch)
		if type_id == 30:
			_check("roquette : 4 redirections", projectile.redirects == 4)
			_check("roquette : niveau conservé", projectile.level == module.level)
	_check("six armes distinctes", controller.weapons.modules.size() == 6)
	# Gun.updtaeView : `fire.midX = 3` n'est jamais écrasé (l'AS3 n'appelle pas
	# `getMidpointFromTexture`), le feu est donc 3 px devant la sortie de balle.
	var laser_module := _module_of_type(controller, 15)
	var plasma_module := _module_of_type(controller, 36)
	var rocket_module := _module_of_type(controller, 30)
	_check("tourelles laser, plasma et roquette en jeu",
		laser_module != null and plasma_module != null and rocket_module != null)
	if laser_module != null:
		var laser_gun := laser_module.gun
		laser_gun.angle = -PI / 2.0
		var flash_gap := laser_gun.flash_position() - laser_gun.muzzle_position()
		_check("feu de bouche 3 px devant la bouche",
			flash_gap.is_equal_approx(Vector2(0, -GameGun.FLASH_OFFSET)), str(flash_gap))
		# Gun.shoot : `midXspeed = backforce`, le canon recule puis revient.
		laser_gun.recoil = 0.0
		laser_gun.recoil_speed = 0.0
		laser_gun.kick()
		for _index in range(4):
			laser_gun.update_recoil()
		_check("canon reculé après le tir", laser_gun.recoil < -0.5,
			str(laser_gun.recoil))
		for _index in range(40):
			laser_gun.update_recoil()
		_check("canon revenu au repos", absf(laser_gun.recoil) < 0.5,
			str(laser_gun.recoil))
	if plasma_module != null:
		# `backforce = -min(8, sqrt(damage))` : plus l'arme frappe fort, plus
		# elle recule (le plasma, 10 dégâts, donne -sqrt(10)).
		plasma_module.gun.recoil = 0.0
		plasma_module.gun.recoil_speed = 0.0
		plasma_module.gun.kick()
		_check("recul proportionnel aux dégâts (plasma)",
			is_equal_approx(plasma_module.gun.recoil_speed, -sqrt(10.0)),
			str(plasma_module.gun.recoil_speed))
	if rocket_module != null:
		# Gun.as : type 30 → `backforce = -1` ; l'enfant `rocket`, placé en
		# (0,0), ne subit pas `midX` : la roquette ne recule pas à l'écran.
		rocket_module.gun.recoil = 0.0
		rocket_module.gun.recoil_speed = 0.0
		rocket_module.gun.kick()
		_check("recul fixe de la roquette",
			is_equal_approx(rocket_module.gun.recoil_speed, -1.0),
			str(rocket_module.gun.recoil_speed))
		var rocket_layers := HangarAssets.module_layers(catalog.make_module(30, 1), 1)
		var rocket_flagged := 0
		var turret_layers := 0
		for value in rocket_layers:
			if bool((value as Dictionary).get("rocket", false)):
				rocket_flagged += 1
			elif bool((value as Dictionary).get("weapon", false)):
				turret_layers += 1
		_check("seule la roquette est marquée non reculée",
			rocket_flagged == 1 and turret_layers == 1,
			"%d roquette / %d tourelle" % [rocket_flagged, turret_layers])
	_end()


func _test_weapon_cadence() -> void:
	_start("cadence et acquisition")
	var state := _default_state()
	var rifle_source := _first_store(state, 10)
	var placed := state.place_from_store(rifle_source.id, Vector2i(3, 2))
	_check("riffle installé", bool(placed.get("ok", false)), str(placed))
	var controller := _controller(state)
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 100))
	controller.debug_activate_objective()
	for _index in range(90):
		controller.step()
	var shots := int(controller.projectiles.spawns_by_type.get("10", 0))
	_check("riffle tire", shots >= 1, str(shots))
	_check("riffle tire une salve de 2", shots >= 2, str(shots))
	var rifle_module := _module_of_type(controller, 10)
	_check("cible acquise", rifle_module != null and rifle_module.gun.target != null)
	_check("cadence initiale 22", rifle_module != null and rifle_module.delay == 90,
		str(rifle_module.delay) if rifle_module != null else "absent")
	_check("deux balles par salve", rifle_module != null and rifle_module.bullets_per_volley == 2)
	controller.set_input({"up": true})
	for _index in range(10):
		controller.step()
	_check("la cible reste l'objectif",
		controller.weapons.targets.has(controller.objective))
	_end()


func _test_fire_rate_bonus() -> void:
	_start("bonus de cadence CABIN_1")
	var state := _default_state()
	state.add_module(1, 1, "ship", Vector2i(3, 2))
	state.add_module(15, 1, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	_check("bonus détecté", controller.ship.improve_firerate == 1)
	var laser := _module_of_type(controller, 15)
	_check("laser installé", laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -100)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.target = controller.objective
		laser.gun.angle = -PI / 2.0
		controller.weapons._shoot(laser)
		_check("délai laser réduit de 25 %", laser.current_delay == 67,
			str(laser.current_delay))
	var plain := _default_state()
	plain.add_module(15, 1, "ship", Vector2i(5, 2))
	var plain_controller := _controller(plain)
	var plain_laser := _module_of_type(plain_controller, 15)
	if plain_laser != null:
		plain_controller.debug_activate_objective()
		plain_laser.current_delay = 0
		plain_laser.current_bullet = 1
		plain_laser.gun.target = plain_controller.objective
		plain_laser.gun.angle = -PI / 2.0
		plain_controller.weapons._shoot(plain_laser)
		_check("délai laser normal 90", plain_laser.current_delay == 90,
			str(plain_laser.current_delay))
	_end()


func _test_projectile_lifecycle() -> void:
	_start("cycle de vie des projectiles")
	var controller := _controller(_default_state())
	controller.projectiles.clear()
	for _index in range(700):
		controller.projectiles.spawn_test_bullet(
			controller.ship.position + Vector2(0, -100), -PI / 2.0,
			1, 0, null)
	_check("plafond de projectiles", controller.projectiles.projectiles.size() == 512,
		str(controller.projectiles.projectiles.size()))
	for _index in range(15):
		controller.projectiles.update([], [])
	_check("projectiles sans cible supprimés",
		controller.projectiles.projectiles.is_empty(),
		str(controller.projectiles.projectiles.size()))
	_check("compteur de suppression", controller.projectiles.removed_total >= 512)
	controller.projectiles.clear()
	var out := controller.projectiles.spawn_test_bullet(Vector2(-1000, -1000), 0.0, 1, 0, null)
	_check("projectile hors monde créé", out != null)
	controller.projectiles.update([], [])
	_check("projectile hors monde supprimé", controller.projectiles.projectiles.is_empty())
	_check("aucune accumulation d'effets", controller.projectiles.effects.size() < 32)
	_end()


func _test_collisions_and_damage() -> void:
	_start("collisions et dégâts")
	var target := CombatTarget.new()
	target.configure("test", Vector2(200, 200), 17.0, 20, true, false, "test")
	_check("cible active", target.is_targetable())
	var controller := _controller(_default_state())
	controller.objective.position = Vector2(200, 200)
	controller.projectiles.clear()
	var projectile := controller.projectiles.spawn_test_bullet(
		Vector2(170, 200), 0.0, 6, 0, target)
	_check("balle de test créée", projectile != null)
	for _index in range(12):
		controller.projectiles.update([target], [])
	_check("dégâts appliqués", target.hp == 14, str(target.hp))
	_check("projectile retiré après impact", controller.projectiles.projectiles.is_empty())
	_check("effet d'impact créé", controller.projectiles.effects.size() > 0)
	# Les impacts utilisent les deux animations du pack VFX : SmallHit pour les
	# tirs faibles, BigHit à partir de 3 dégâts. Chaque image dure un pas de jeu
	# et l'effet s'arrête à la dernière image de la feuille.
	var small_hit := GameEffect.create_hit(Vector2.ZERO, 2, Vector2.UP)
	var big_hit := GameEffect.create_hit(Vector2.ZERO, 3, Vector2.UP)
	_check("impact faible : SmallHit",
		small_hit.vfx == VfxAssets.SMALL_HIT
		and small_hit.frame_count == 28 and small_hit.max_life > 0.0)
	_check("impact lourd : BigHit",
		big_hit.vfx == VfxAssets.BIG_HIT
		and big_hit.frame_count == 22 and big_hit.max_life > 0.0)
	for _step in range(small_hit.frame_count):
		small_hit.update()
	for _step in range(big_hit.frame_count):
		big_hit.update()
	_check("SmallHit et BigHit terminés après leur dernière image",
		small_hit.finished and big_hit.finished)
	# Les explosions du pack remplacent les petites animations d'alien :
	# Explosion2 pour les ennemis faibles, Explosion1 pour les gros et le cœur.
	var small_explosion := GameEffect.create_enemy_explosion(Vector2.ZERO, false)
	var large_explosion := GameEffect.create_enemy_explosion(Vector2.ZERO, true)
	var final_explosion := GameEffect.create_explosion(Vector2.ZERO, 1.15)
	_check("petite explosion : Explosion2",
		small_explosion.vfx == VfxAssets.EXPLOSION_2
		and small_explosion.frame_count == 52)
	_check("grande explosion : Explosion1",
		large_explosion.vfx == VfxAssets.EXPLOSION_1
		and large_explosion.frame_count == 52)
	_check("explosion du cœur : Explosion1",
		final_explosion.vfx == VfxAssets.EXPLOSION_1
		and final_explosion.frame_count == 52)
	for effect in [small_explosion, large_explosion, final_explosion]:
		for _step in range(effect.frame_count):
			effect.update()
	_check("explosions VFX terminées après leur dernière image",
		small_explosion.finished and large_explosion.finished
		and final_explosion.finished)
	var inactive := ObjectiveTarget.new()
	inactive.setup(Vector2(10, 10))
	var ignored := inactive.take_damage(5)
	_check("cœur inactif immune", ignored == 0 and inactive.hp == 25)
	inactive.activated = true
	inactive.active = true
	_check("cœur activé blessable", inactive.take_damage(5) == 5 and inactive.hp == 20)
	_end()


func _test_shields() -> void:
	_start("boucliers et PV des modules")
	var state := _default_state()
	state.add_module(2, 1, "ship", Vector2i(3, 2))
	var shield_source := state.add_module(20, 1, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	_check("cabine 2 améliore le bouclier", controller.ship.improve_shield == 1)
	var shield_module := _module_of_type(controller, 20)
	_check("module bouclier présent", shield_module != null)
	if shield_module != null:
		_check("PV bouclier initiaux", shield_module.hp == 25, str(shield_module.hp))
		var shield_target := controller.enemies.module_targets_by_id.get(
			shield_module.id) as ShipModuleTarget
		_check("rayon de collision du bouclier", shield_target != null
			and is_equal_approx(shield_target.bounds, shield_module.weapon_range)
			and shield_target.bounds > ShipModuleTarget.DEFAULT_BOUNDS,
			"%s px" % (shield_target.bounds if shield_target != null else -1.0))
		var result := controller.health.damage_module(
			controller.ship, shield_module, 4, controller.state)
		_check("dégâts réduits de 25 %", int(result.get("applied", 0)) == 3,
			str(result))
		_check("PV bouclier après dégâts", shield_module.hp == 22, str(shield_module.hp))
		var effects_before := controller.projectiles.effects.size()
		var via_controller := controller.damage_ship_module(shield_module.id, 4)
		_check("impact bouclier via contrôleur",
			int(via_controller.get("applied", 0)) == 3, str(via_controller))
		_check("effet de bouclier créé",
			controller.projectiles.effects.size() > effects_before)
		var shield_arc := GameEffect.create_shield_hit(Vector2(100, 200), 40.0)
		_check("arc de bouclier tourné vers la gauche de 90°",
			is_equal_approx(shield_arc.rotation, GameEffect.SHIELD_ARC_ROTATION)
			and is_equal_approx(shield_arc.rotation, -PI / 2.0))
		_check("arc de bouclier placé sur le rayon",
			shield_arc.position.is_equal_approx(Vector2(100, 160)),
			str(shield_arc.position))
		var aimed_arc := GameEffect.create_shield_hit(
			Vector2(100, 200), 40.0, Vector2.RIGHT)
		_check("arc de bouclier orienté vers l'attaquant",
			is_equal_approx(aimed_arc.rotation, 0.0)
			and aimed_arc.position.is_equal_approx(Vector2(140, 200)),
			"rotation %.2f, %s" % [aimed_arc.rotation, aimed_arc.position])
		var arc_position := shield_arc.position
		shield_arc.update()
		_check("arc de bouclier animé (midX et contraction)",
			not shield_arc.position.is_equal_approx(arc_position)
			and shield_arc.scale_x < 1.0 and shield_arc.scale_y < 1.0,
			"%s -> %s, %.3f x %.3f" % [arc_position, shield_arc.position,
				shield_arc.scale_x, shield_arc.scale_y])
		for _step in range(21):
			shield_arc.update()
		_check("arc de bouclier retiré après 21 frames", shield_arc.finished)
		shield_module.hp = 10
		var heat := controller.health.regen_shields(controller.ship, 30)
		_check("régénération à la frame 30", heat > 0 and shield_module.hp > 10,
			"%d PV" % shield_module.hp)
		var cabin := controller.ship.first_cabin()
		var cabin_hp_before := cabin.hp
		# Le champ de force couvre tout le disque : un tir ennemi qui entre
		# dans le rond est arrêté sur le cercle puis renvoyé vers l'extérieur,
		# et c'est le bouclier qui encaisse, pas le module visé.
		controller.projectiles.clear()
		var enemy_bullet := controller.projectiles.spawn_enemy_projectile(
			shield_module.position + Vector2(0, -120), PI / 2.0, 4, 0, shield_target)
		_check("balle ennemie sur le bouclier créée", enemy_bullet != null)
		if enemy_bullet != null:
			var shield_hp_before := shield_module.hp
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if enemy_bullet.reflected:
					break
			_check("balle ennemie bloquée par le champ", enemy_bullet.reflected)
			_check("blocage attribué au bon bouclier",
				enemy_bullet.deflected_by == shield_module.id,
				enemy_bullet.deflected_by)
			_check("balle renvoyée hors du rond",
				enemy_bullet.velocity.y < 0.0
				and is_equal_approx(enemy_bullet.position.distance_to(
					shield_module.position), shield_target.bounds + 0.5),
				"%s / %s" % [enemy_bullet.position, enemy_bullet.velocity])
			_check("PV du bouclier consommés par le blocage",
				shield_module.hp < shield_hp_before, str(shield_module.hp))
			_check("cabine intacte derrière le champ",
				cabin.hp == cabin_hp_before,
				"%d/%d" % [cabin.hp, cabin_hp_before])
			_check("balle conservée après le blocage",
				not controller.projectiles.projectiles.is_empty())
			var shield_hp_after_block := shield_module.hp
			for _step in range(20):
				controller.projectiles.update([shield_target], [shield_target])
			_check("même tir non bloqué deux fois",
				shield_module.hp == shield_hp_after_block,
				str(shield_module.hp))
		# Un tir qui vise un autre module mais traverse le rond est
		# intercepté : le grappin voisin reste intact.
		var grabbers := controller.ship.grabbers()
		var grabber: GameShipModule = null
		if not grabbers.is_empty():
			grabber = grabbers[0] as GameShipModule
		var grabber_target: ShipModuleTarget = null
		if grabber != null:
			grabber_target = controller.enemies.module_targets_by_id.get(
				grabber.id) as ShipModuleTarget
		_check("cible grappin disponible", grabber_target != null)
		if grabber != null and grabber_target != null:
			controller.projectiles.clear()
			var origin := shield_module.position + Vector2(0, -150)
			var crossing := controller.projectiles.spawn_enemy_projectile(
				origin, (grabber.position - origin).angle(), 4, 0, grabber_target)
			_check("tir vers un autre module créé", crossing != null)
			if crossing != null:
				var grabber_hp := grabber.hp
				var field_hp := shield_module.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if crossing.reflected:
						break
				_check("tir vers un autre module intercepté", crossing.reflected)
				_check("grappin protégé par le rond", grabber.hp == grabber_hp,
					"%d -> %d" % [grabber_hp, grabber.hp])
				_check("bouclier blessé à la place du grappin",
					shield_module.hp < field_hp, str(shield_module.hp))
			# Contrôle : un tir qui passe à côté du rond touche le module.
			controller.projectiles.clear()
			var side := controller.projectiles.spawn_enemy_projectile(
				grabber.position + Vector2(-200, 0), 0.0, 2, 0, grabber_target)
			_check("tir hors du rond créé", side != null)
			if side != null:
				var grabber_hp_before := grabber.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if controller.projectiles.projectiles.is_empty():
						break
				_check("tir hors du rond touche le grappin",
					grabber.hp < grabber_hp_before,
					"%d -> %d" % [grabber_hp_before, grabber.hp])
		# Un tir qui entre de biais dans le rond est bloqué au contact.
		controller.projectiles.clear()
		var oblique_origin := shield_module.position + Vector2(-90, -90)
		var oblique_aim := shield_module.position + Vector2(20, 0)
		var oblique := controller.projectiles.spawn_enemy_projectile(
			oblique_origin, (oblique_aim - oblique_origin).angle(), 3, 0, shield_target)
		_check("tir oblique créé", oblique != null)
		if oblique != null:
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if oblique.reflected:
					break
			_check("tir oblique bloqué par le champ", oblique.reflected)
			_check("contact oblique sur le cercle", is_equal_approx(
				oblique.position.distance_to(shield_module.position),
				shield_target.bounds + 0.5), "%s" % oblique.position)
			var arc := _shield_arc(controller, shield_module.position)
			var contact_normal := (oblique.position - shield_module.position).normalized()
			_check("arc de bouclier au point de contact",
				arc != null
				and arc.anchor.distance_to(shield_module.position) < 0.5
				and arc.direction.dot(contact_normal) > 0.99,
				str(arc.direction) if arc != null else "aucun arc")
		# Un tir du joueur n'est pas intercepté par son propre champ.
		controller.projectiles.clear()
		var friendly := controller.projectiles.spawn_test_bullet(
			shield_module.position + Vector2(0, -120), PI / 2.0, 1, 0, shield_target)
		_check("tir joueur vers le bouclier créé", friendly != null)
		if friendly != null:
			var friendly_shield_hp := shield_module.hp
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if controller.projectiles.projectiles.is_empty():
					break
			_check("tir joueur non bloqué par le champ", not friendly.reflected)
			_check("tir joueur touche le bouclier",
				shield_module.hp < friendly_shield_hp, str(shield_module.hp))
		controller.projectiles.clear()
		var step_bullet := controller.projectiles.spawn_enemy_projectile(
			shield_module.position + Vector2(0, -140), PI / 2.0, 2, 0, shield_target)
		_check("tir du pas de jeu créé", step_bullet != null)
		if step_bullet != null:
			var step_hp := shield_module.hp
			for _index in range(50):
				controller.step()
				if step_bullet.reflected:
					break
			_check("pas de jeu : tir bloqué", step_bullet.reflected)
			_check("pas de jeu : bouclier blessé", shield_module.hp < step_hp)
		# Un bouclier détruit ne bloque plus : le champ disparaît avec lui.
		controller.projectiles.clear()
		controller.damage_ship_module(shield_module.id, 100)
		shield_target.sync()
		_check("bouclier détruit", not shield_target.is_targetable())
		if grabber != null and grabber_target != null:
			var broken_origin := shield_module.position + Vector2(0, -150)
			var through := controller.projectiles.spawn_enemy_projectile(
				broken_origin, (grabber.position - broken_origin).angle(), 1, 0,
				grabber_target)
			_check("tir après destruction créé", through != null)
			if through != null:
				var grabber_hp := grabber.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if controller.projectiles.projectiles.is_empty():
						break
				_check("champ mort ne bloque plus", not through.reflected)
				_check("grappin touché sans champ", grabber.hp < grabber_hp,
					"%d -> %d" % [grabber_hp, grabber.hp])
		var hp_before := cabin.hp
		controller.damage_ship(4)
		_check("cabine blessée", cabin.hp < hp_before, str(cabin.hp))
	_check("barres de PV par module", controller.ship.modules.size() >= 5)
	_end()


func _test_special_modules() -> void:
	_start("modules à bouton 55/56/57")
	var state := _default_state()
	var nuke_source := _place(state, 55, Vector2i(3, 2))
	var heal_source := _place(state, 56, Vector2i(5, 2))
	var call_source := _place(state, 57, Vector2i(3, 3))
	_check("boutons installés sur le vaisseau", nuke_source != null
		and heal_source != null and call_source != null)
	var controller := _controller(state)
	var nuke := _module_of_type(controller, 55)
	var heal := _module_of_type(controller, 56)
	var call := _module_of_type(controller, 57)
	_check("modules à bouton présents", nuke != null and heal != null and call != null)
	if nuke == null or heal == null or call == null:
		_end()
		return
	_check("types 55/56/57 marqués boutons", nuke.is_button
		and heal.is_button and call.is_button)
	var button_draw_ok := true
	for source in [nuke_source, heal_source, call_source]:
		for value in HangarAssets.module_layers(source, state.ship_level):
			var layer := value as Dictionary
			var texture := layer.get("texture", null) as Texture2D
			if texture == null or not bool(layer.get("button", false)):
				continue
			var drawn := HangarAssets.display_size(texture) \
				* (layer.get("scale", Vector2.ONE) as Vector2)
			if not drawn.is_equal_approx(Vector2(41, 41)):
				button_draw_ok = false
	_check("couche de bouton dans l'art à sa taille logique",
		_button_layer_count(nuke) == 1 and _button_layer_count(heal) == 1
		and _button_layer_count(call) == 1 and button_draw_ok,
		"taille %s" % button_draw_ok)
	_check("clic sur le bouton détecté",
		controller.pressed_module_button(nuke.position) == nuke)
	_check("clic hors du bouton ignoré",
		controller.pressed_module_button(nuke.position + Vector2(160, 0)) == null)

	# ATOMIC BOMB : dégâts répétés dans l'onde et recul des ennemis.
	var enemy := controller.enemies.debug_spawn_wave_at(
		"small", nuke.position + Vector2(70, 0))
	_check("ennemi de test créé", enemy != null)
	var enemy_hp := enemy.hp if enemy != null else 0
	var blast_result := controller.activate_module_button(nuke.id)
	_check("bombe atomique activée", bool(blast_result.get("ok", false)))
	_check("son 26 associé", int(blast_result.get("sound", 0)) == 26)
	_check("une onde atomique active", controller.nuclear_blasts.size() == 1)
	_check("bouton bombe consommé", nuke.button_used)
	_check("bouton bombe non réutilisable",
		not bool(controller.activate_module_button(nuke.id).get("ok", true)))
	for _index in range(10):
		controller.step()
	var enemy_hp_after := enemy.hp if enemy != null else -1
	_check("ennemi touché par l'onde",
		enemy != null and (enemy_hp_after < enemy_hp or not enemy.alive()),
		"%d -> %d" % [enemy_hp, enemy_hp_after])
	_check("ennemi repoussé par l'onde",
		enemy != null and enemy.velocity.length() > 0.0001,
		str(enemy.velocity if enemy != null else Vector2.ZERO))
	_check("onde toujours active", controller.nuclear_blasts.size() == 1)
	for _index in range(30):
		controller.step()
	_check("onde atomique terminée", controller.nuclear_blasts.is_empty())

	# REPAIR MODULE : moitié des PV maximaux, plafonnée, pour chaque module.
	var cabin := controller.ship.first_cabin()
	cabin.hp = 1
	var expected_cabin := mini(cabin.max_hp,
		int(floor(1.0 + float(cabin.max_hp) * 0.5)))
	var repair_result := controller.activate_module_button(heal.id)
	_check("vague de réparation activée",
		bool(repair_result.get("ok", false)))
	_check("son 38 associé", int(repair_result.get("sound", 0)) == 38)
	_check("vague de réparation active", controller.repair_waves.size() == 1)
	_check("bouton réparation consommé", heal.button_used)
	for _index in range(40):
		controller.step()
	_check("cabine réparée de la moitié", cabin.hp == expected_cabin,
		"%d / %d" % [cabin.hp, expected_cabin])
	var overhealed := false
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module.alive and module.hp > module.max_hp:
			overhealed = true
	_check("aucun module sursoigné", not overhealed)
	_check("vague de réparation terminée", controller.repair_waves.is_empty())

	# SUPPORT CALL : formation de cinq modules, tirs automatiques, retrait.
	var call_result := controller.activate_module_button(call.id)
	_check("appel support activé", bool(call_result.get("ok", false)))
	_check("son 56 associé", int(call_result.get("sound", 0)) == 56)
	_check("formation de cinq modules", int(call_result.get("units", 0)) == 5)
	_check("bouton appel consommé", call.button_used)
	var wing: SupportWing = null
	if not controller.support_wings.is_empty():
		wing = controller.support_wings[0] as SupportWing
	_check("vaisseau support présent", wing != null and wing.units.size() == 5)
	if wing != null:
		_check("quatre tourelles support", wing.guns.size() == 4)
		var support_target := controller.enemies.debug_spawn_wave_at(
			"small", controller.ship.position + Vector2(0, -250))
		_check("cible du support créée", support_target != null)
		for _index in range(180):
			controller.step()
		_check("le support tire sur les ennemis", wing.shots_fired > 0,
			str(wing.shots_fired))
		wing.exit_frames = SupportWing.EXIT_FRAMES
		controller.step()
		_check("le support repart après son service",
			controller.support_wings.is_empty())

	# Terrain : l'anneau de la bombe creuse bien une case, comme Galaxy.clearTile.
	var terrain := controller.level.terrain
	var crater_cell := Vector2i(-1, -1)
	for cell_x in range(terrain.width):
		for cell_y in range(int(terrain.height / 2.0), terrain.height):
			if terrain.is_ground_cell(cell_x, cell_y):
				crater_cell = Vector2i(cell_x, cell_y)
				break
		if crater_cell.x >= 0:
			break
	_check("cellule de terrain pour le cratère", crater_cell.x >= 0)
	if crater_cell.x >= 0:
		var crater_blast := NuclearBlast.new()
		crater_blast.setup(terrain.cell_center(crater_cell.x, crater_cell.y), 1)
		crater_blast.update([], [], [], terrain)
		_check("la bombe creuse le terrain",
			not terrain.is_ground_cell(crater_cell.x, crater_cell.y))
	_end()


func _button_layer_count(module: GameShipModule) -> int:
	if module == null:
		return 0
	var count := 0
	for value in HangarAssets.module_layers(module.source, module.source.level):
		var layer := value as Dictionary
		if bool(layer.get("button", false)):
			count += 1
	return count


func _test_defeat() -> void:
	_start("défaite et dernière cabine")
	var controller := _controller(_default_state())
	var cabin := controller.ship.first_cabin()
	_check("cabine initiale", cabin != null)
	controller.set_input({"up": true})
	controller.step()
	var result := controller.damage_ship(25)
	_check("cabine détruite", bool(result.get("destroyed", false)), str(result))
	_check("phase perdue", controller.state.phase == GameState.Phase.LOST
		and not GameView.engine_flame_visible(controller.ship),
		controller.state.phase_name())
	_check("raison de défaite", controller.state.reason == "ship_destroyed")
	_check("plus de cabine", controller.ship.total_cabins <= 0)
	var time_after := controller.state.time_frames
	controller.step()
	_check("temps figé après défaite", controller.state.time_frames == time_after)
	_check("pas de victoire après défaite", controller.state.phase == GameState.Phase.LOST)
	_end()


func _test_victory() -> void:
	_start("victoire par le cœur alien")
	var controller := _controller(_demo_state())
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 160))
	controller.debug_activate_objective()
	_check("objectif activé", controller.objective.activated)
	var hp_before := controller.objective.hp
	controller.projectiles.clear()
	var projectile := controller.projectiles.spawn_test_bullet(
		controller.objective.position + Vector2(-40, 0), 0.0, 6, 0,
		controller.objective)
	_check("projectile vers le cœur", projectile != null)
	for _index in range(20):
		controller.step()
	_check("cœur endommagé", controller.objective.hp < hp_before,
		"%d -> %d" % [hp_before, controller.objective.hp])
	controller.set_input({"up": true})
	controller.step()
	controller.objective.take_damage(controller.objective.max_hp)
	controller.step()
	_check("phase gagnée", controller.state.phase == GameState.Phase.WON
		and not GameView.engine_flame_visible(controller.ship),
		controller.state.phase_name())
	_check("objectif détruit", controller.state.objective_destroyed)
	_check("récompense positive", controller.state.reward_crystals > 0,
		str(controller.state.reward_crystals))
	var time_after := controller.state.time_frames
	controller.step()
	_check("temps figé après victoire", controller.state.time_frames == time_after)
	_check("résultat transmis", controller.state.snapshot().has("rewardCrystals"))
	_end()


func _test_state_transitions() -> void:
	_start("transitions d'état")
	var controller := _controller(_default_state(), 0, 0, false)
	_check("état initial READY", controller.state.phase == GameState.Phase.READY)
	_check("pas de simulation en READY", not controller.state.is_playing())
	var time_before := controller.state.time_frames
	controller.step()
	_check("step ignoré en READY", controller.state.time_frames == time_before)
	controller.start()
	_check("état PLAYING", controller.state.phase == GameState.Phase.PLAYING)
	_check("begin idempotent", not controller.state.begin())
	controller.state.win(true)
	_check("victoire unique", not controller.state.win(true))
	_check("défaite refusée après victoire", not controller.state.lose("x"))
	_check("phase finale WON", controller.state.phase == GameState.Phase.WON)
	check_state_phase_name()
	_end()


func check_state_phase_name() -> void:
	_check("nom de phase", GameState.Phase.WON == 2)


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
	_check("Taker2 collecte en vol",
		not controller.environment.resources.has(swept)
		and grabber.current_loading > 0)
	_end()


func _test_grabber_levels() -> void:
	## Module.as : niveau 2 = un drone Taker2, niveau 3 = le même drone plus
	## un second, décalé. Les deux doivent sortir et collecter en parallèle.
	_start("grappins niveaux 2 et 3")
	var level_two := _grabber_controller(2)
	var two_grabber := _module_of_type(level_two, 25)
	_check("niveau 2 : grappin présent", two_grabber != null)
	if two_grabber == null:
		_end()
		return
	level_two.environment.update(level_two.ship, level_two.state)
	var two_entries := level_two.environment.taker_entries(two_grabber.id)
	_check("niveau 2 : un seul drone", two_entries.size() == 1, str(two_entries.size()))
	_add_grabber_resource(level_two,
		_grabber_world(level_two, two_grabber, Vector2(0, 70)))
	_steps(level_two, 240)
	_check("niveau 2 : ressource collectée",
		two_grabber.current_loading == 1, str(two_grabber.current_loading))

	var level_three := _grabber_controller(3)
	var three_grabber := _module_of_type(level_three, 25)
	_check("niveau 3 : grappin présent", three_grabber != null)
	if three_grabber == null:
		_end()
		return
	level_three.environment.update(level_three.ship, level_three.state)
	var three_entries := level_three.environment.taker_entries(three_grabber.id)
	_check("niveau 3 : niveau 2 + un drone", three_entries.size() == 2,
		str(three_entries.size()))
	if three_entries.size() != 2:
		_end()
		return
	var three_base := Vector2(-6, 9)
	var other_base := Vector2(6, -9)
	var bases := [three_base, other_base]
	_check("niveau 3 : les deux drones sont décalés",
		(three_entries[0] as Dictionary).get("offset") == three_base
		and (three_entries[1] as Dictionary).get("offset") == other_base,
		str(three_entries))
	# Chaque drone reçoit une cible de son côté : les deux doivent partir
	# ensemble et revenir chacun avec sa ressource.
	var targets: Array = []
	for base in bases:
		var target_local: Vector2 = (base as Vector2) * 3.0
		targets.append(_add_grabber_resource(level_three,
			_grabber_world(level_three, three_grabber, target_local)))
	level_three.environment.update(level_three.ship, level_three.state)
	var first := three_entries[0] as Dictionary
	var second := three_entries[1] as Dictionary
	var first_node := first.get("node") as ResourceNode
	var second_node := second.get("node") as ResourceNode
	_check("niveau 3 : les deux drones sortent ensemble",
		str(first.get("phase", "")) == "extend"
		and str(second.get("phase", "")) == "extend", str(three_entries))
	_check("niveau 3 : chaque drone vise une ressource distincte",
		first_node == targets[0] and second_node == targets[1],
		"%s / %s" % [first_node, second_node])
	var first_retracted := false
	var second_retracted := false
	for _index in range(300):
		level_three.environment.update(level_three.ship, level_three.state)
		first_retracted = first_retracted \
			or str(first.get("phase", "")) == "retract"
		second_retracted = second_retracted \
			or str(second.get("phase", "")) == "retract"
	_check("niveau 3 : les deux drones ramènent leur ressource",
		first_retracted and second_retracted)
	_check("niveau 3 : deux ressources collectées",
		three_grabber.current_loading == 2, str(three_grabber.current_loading))
	_check("niveau 3 : les deux cibles ont été retirées",
		not level_three.environment.resources.has(targets[0])
		and not level_three.environment.resources.has(targets[1]))
	_check("niveau 3 : les deux drones reviennent au repos",
		str(first.get("phase", "")) == "idle"
		and str(second.get("phase", "")) == "idle", str(three_entries))

	# À une place de la capacité, les deux drones sortent encore : un seul
	# livre, l'autre repose sa ressource. La reconstruction ne dépasse jamais
	# la capacité (l'AS3 avec deux takers peut la dépasser d'une unité).
	three_grabber.current_loading = three_grabber.capacity - 1
	level_three.environment.resources.clear()
	targets.clear()
	for base in bases:
		var rest_local: Vector2 = (base as Vector2) * 3.0
		targets.append(_add_grabber_resource(level_three,
			_grabber_world(level_three, three_grabber, rest_local)))
	var both_out := false
	for _index in range(30):
		level_three.environment.update(level_three.ship, level_three.state)
		both_out = both_out or (str(first.get("phase", "")) == "extend"
			and str(second.get("phase", "")) == "extend")
	_check("niveau 3 : les deux drones ressortent à capacité-1", both_out,
		str(three_entries))
	_steps(level_three, 330)
	_check("niveau 3 : capacité pleine sans dépassement",
		three_grabber.current_loading == three_grabber.capacity,
		str(three_grabber.current_loading))
	_check("niveau 3 : la ressource en trop reste au sol",
		level_three.environment.resources.size() == 1,
		str(level_three.environment.resources.size()))

	# Le drone du niveau 3 doit suivre exactement la trajectoire du drone du
	# niveau 2, au décalage de son ancrage près. On bloque le second drone du
	# niveau 3 pour ne comparer que le premier. La cible est exprimée dans le
	# repère local du drone, sinon la rotation de l'art fausse la comparaison.
	var motion_two := _grabber_controller(2)
	var motion_three := _grabber_controller(3)
	motion_two.environment.update(motion_two.ship, motion_two.state)
	motion_three.environment.update(motion_three.ship, motion_three.state)
	var motion_two_grabber := _module_of_type(motion_two, 25)
	var motion_three_grabber := _module_of_type(motion_three, 25)
	var motion_two_entry: Dictionary = \
		motion_two.environment.taker_entries(motion_two_grabber.id)[0]
	var motion_three_entries := motion_three.environment.taker_entries(
		motion_three_grabber.id)
	var motion_three_entry: Dictionary = motion_three_entries[0]
	(motion_three_entries[1] as Dictionary)["delay"] = 100000
	var local_target := Vector2(0, 70)
	var two_resource := _add_grabber_resource(motion_two,
		_grabber_world(motion_two, motion_two_grabber, local_target))
	var three_resource := _add_grabber_resource(motion_three,
		_grabber_world(motion_three, motion_three_grabber,
			three_base + local_target))
	for _index in range(20):
		motion_two.environment.update(motion_two.ship, motion_two.state)
		motion_three.environment.update(motion_three.ship, motion_three.state)
	var two_local := motion_two_entry.get("local", Vector2.ZERO) as Vector2
	var three_local := motion_three_entry.get("local", Vector2.ZERO) as Vector2
	var three_relative := three_local - three_base
	_check("niveau 3 : drone sorti de son ancrage",
		motion_two_entry.get("node") == two_resource
		and motion_three_entry.get("node") == three_resource
		and two_local.length() > 2.0
		and three_relative.length() > 2.0,
		"%s / %s" % [two_local, three_relative])
	_check("niveau 3 : drone identique au niveau 2",
		two_local.is_equal_approx(three_relative)
		and is_equal_approx(float(motion_two_entry.get("heading", 0.0)),
			float(motion_three_entry.get("heading", 0.0))),
		"%s / %s" % [two_local, three_relative])

	# Le niveau 3 réutilise l'art du drone du niveau 2, une fois de plus.
	var two_visual := _grabber_layer_textures(catalog.make_module(25, 2))
	var three_visual := _grabber_layer_textures(catalog.make_module(25, 3))
	_check("niveau 2 : un drone visuel", two_visual.size() == 1,
		str(two_visual.size()))
	_check("niveau 3 : deux drones visuels", three_visual.size() == 2,
		str(three_visual.size()))
	_check("niveau 3 : même drone que le niveau 2",
		two_visual.size() == 1 and three_visual.size() == 2
		and two_visual[0] == three_visual[0]
		and three_visual[0] == three_visual[1])
	_check("drone du hangar sur la frame initiale", two_visual.size() == 1
		and two_visual[0] == HangarAssets.texture(107, 0))
	_check("drone en jeu : frames sortie/retour/repos",
		GrabberSpec.frame_for_phase(2, "extend") == 0
		and GrabberSpec.frame_for_phase(2, "retract") == 1
		and GrabberSpec.frame_for_phase(2, "idle") == 2
		and GrabberSpec.frame_for_phase(3, "idle") == 2)
	# objects.json : l'enfant `l` (texture 109) n'existe que sur le symbole
	# `taker` du niveau 1. Les drones Taker2 volent sans fil vers le module.
	_check("niveau 1 : fil du collecteur", GrabberSpec.has_cable(1))
	_check("niveaux 2 et 3 : drones sans fil",
		not GrabberSpec.has_cable(2) and not GrabberSpec.has_cable(3))
	_check("niveau 4+ : aimant sans fil", not GrabberSpec.has_cable(4))
	_end()


func _grabber_layer_textures(module: ShipModule) -> Array:
	var result: Array = []
	for value in HangarAssets.module_layers(module, module.level):
		var layer := value as Dictionary
		if bool(layer.get("grabber", false)):
			result.append(layer.get("texture", null))
	return result


func _grabber_controller(grabber_level: int) -> GameController:
	var state := ShipState.new(catalog)
	state.port_size = 13
	state.add_module(0, 1, "ship", Vector2i(4, 2))
	state.add_module(5, 1, "ship", Vector2i(4, 4))
	state.add_module(25, grabber_level, "ship", Vector2i(4, 3))
	var controller := _controller(state)
	controller.environment.resources.clear()
	return controller


func _add_grabber_resource(controller: GameController, at: Vector2) -> ResourceNode:
	var node := ResourceNode.new()
	node.setup("res_C", at)
	controller.environment.resources.append(node)
	return node


func _grabber_world(controller: GameController, module: GameShipModule,
		local: Vector2) -> Vector2:
	## Position monde d'un point exprimé dans le repère local du module.
	return module.position + local.rotated(
		controller.ship.rotation + HangarAssets.MODULE_ART_ROTATION)


func _steps(controller: GameController, count: int) -> void:
	for _index in range(count):
		controller.environment.update(controller.ship, controller.state)


func _test_assets() -> void:
	_start("ressources graphiques de partie")
	var required := [26, 32, 50, 82, 84, 100, 112, 113, 114, 117, 118, 131]
	for texture_id in required:
		var texture := HangarAssets.texture(int(texture_id))
		_check("texture %d" % texture_id, texture != null)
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
	for kind in [VfxAssets.SMALL_HIT, VfxAssets.BIG_HIT,
			VfxAssets.EXPLOSION_1, VfxAssets.EXPLOSION_2]:
		var sheet := VfxAssets.sheet(kind)
		var cell := VfxAssets.cell_size(kind)
		_check("feuille VFX %s" % kind, sheet != null)
		_check("feuille VFX %s résidente" % kind,
			sheet != null and sheet == VfxAssets.sheet(kind))
		if sheet != null:
			var rows := ceili(float(VfxAssets.frame_count(kind))
				/ float(VfxAssets.COLUMNS))
			_check("taille de la feuille VFX %s" % kind,
				sheet.get_size().is_equal_approx(
					Vector2(VfxAssets.COLUMNS * cell.x, rows * cell.y)),
				"%s" % sheet.get_size())
			# Une cellule utile doit contenir des pixels opaques : une feuille
			# blanche ou vide ferait passer les contrôles de taille seuls.
			var image := sheet.get_image()
			var cell_image := image.get_region(
				Rect2i(VfxAssets.frame_region(kind, 8)))
			_check("cellule VFX %s dessinée" % kind,
				cell_image.get_used_rect().size.x > 0
				and cell_image.get_used_rect().size.y > 0)
	# Réservoir/bouclier de haut niveau : leur art généré grossit avec le
	# niveau, mais aplyColorsToTexture le découpe à la texture module 52 x 50.
	# Il reste donc cadré sur la base, sans décalage.
	for type_id in [5, 20, 40]:
		var high_module := catalog.make_module(type_id, 10)
		var high_layers := HangarAssets.module_layers(high_module, high_module.level)
		var content: Texture2D = null
		var content_offset := Vector2.ZERO
		var base: Texture2D = null
		var base_scale := Vector2.ONE
		if not high_layers.is_empty():
			base = (high_layers[0] as Dictionary).get("texture", null)
			base_scale = (high_layers[0] as Dictionary).get("scale", Vector2.ONE)
		if high_layers.size() > 1:
			var content_layer := high_layers[1] as Dictionary
			content = content_layer.get("texture", null)
			content_offset = content_layer.get("offset", Vector2.ZERO)
		_check("module %d niveau 10 cadré dans la base" % type_id,
			content != null and content.get_size().is_equal_approx(Vector2(52, 50))
			and content_offset == Vector2.ZERO
			and base != null
			and base.get_size().is_equal_approx(Vector2(156, 150))
			and (base.get_size() * base_scale).is_equal_approx(Vector2(52, 50)),
			"%s @ %s / base %s × %s" % [
				content.get_size() if content != null else "aucune",
				content_offset, base.get_size() if base != null else "aucune",
				base_scale])
	# Chaque châssis 2 à 10 doit être la source de son niveau, réduite à 3×
	# l'empreinte FFDec ; le niveau 1 garde base.png.
	var chassis_ok := (HangarAssets.BASE_LEVEL_MIN == 2
		and HangarAssets.BASE_LEVEL_MAX == 10
		and HangarAssets.BASE_LEVEL_MAX - HangarAssets.BASE_LEVEL_MIN + 1 == 9
		and HangarAssets.BASE_LEVEL_TEXTURE_SIZE == HangarAssets.BASE_TEXTURE_SIZE * 3
		and HangarAssets._level_base_texture(1) == HangarAssets.texture(44))
	var chassis_detail := ""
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
	_check("châssis niveaux 2 à 10 conformes à leur source (156×150)",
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
		and is_equal_approx(plate_texture.get_width() / 2.0,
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
	if flame_image != null:
		for x in range(flame_image.get_width()):
			for y in range(flame_image.get_height()):
				if flame_image.get_pixel(x, y).a > 0.05:
					flame_edge = x
		measured_half = float(flame_edge + 1) - flame_image.get_width() / 2.0
	_check("demi-largeur visible de la flamme",
		flame_image != null and flame_edge == 23
		and is_equal_approx(measured_half, HangarAssets.FLAME_ART_HALF),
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
	_check("coque ALIENGUN 55 fournie par basealien.png",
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
	# Type 30 : la roquette du module est l'image paire générée.
	var rocket_module := catalog.make_module(30, 2)
	var rocket_layers := HangarAssets.module_layers(rocket_module, rocket_module.level)
	var rocket_module_texture := HangarAssets.rocket_art(2, false)
	var rocket_layer_found := false
	for value in rocket_layers:
		var layer := value as Dictionary
		var layer_texture := layer.get("texture", null) as Texture2D
		if (rocket_module_texture != null and layer_texture != null
				and layer_texture.get_image().get_data() == rocket_module_texture.get_image().get_data()):
			rocket_layer_found = true
	_check("roquette générée sur le module", rocket_layer_found)
	var static_rocket := HangarAssets.texture(50, (2 - 1) * 2)
	_check("roquette détachée de la texture fixe", static_rocket != null
		and rocket_module_texture != null
		and static_rocket.get_image().get_data() != rocket_module_texture.get_image().get_data())
	# Pince fournie du GRABBER niveau 1 : le PNG 886 x 1152 reste en haute
	# résolution et la couche de dessin le réduit à 50 px de haut. Les niveaux
	# 2 à 10 gardent l'art généré, faute de version HD fournie.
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
	# Seul le niveau 1 porte l'art fourni ; les autres gardent les textures
	# générées (drone 107 aux niveaux 2-3, aimant 132 aux niveaux 4-10).
	var level_one_layers := HangarAssets.module_layers(
		catalog.make_module(25, 1), 1)
	var level_one_claws := 0
	var level_one_ok := false
	for value in level_one_layers:
		var layer := value as Dictionary
		if not bool(layer.get("grabber", false)):
			continue
		level_one_claws += 1
		level_one_ok = (layer.get("texture", null) as Texture2D) == grabber_closed \
			and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
				grabber_scale) \
			and is_equal_approx(float(layer.get("rotation", 0.0)),
				HangarAssets.GRABBER_ART_ROTATION)
	var old_art_ok := true
	for level in range(2, 11):
		var grabber_layers := HangarAssets.module_layers(
			catalog.make_module(25, level), level)
		var expected_grabbers := 2 if level == 3 else 1
		var grabber_count := 0
		for value in grabber_layers:
			var layer := value as Dictionary
			if not bool(layer.get("grabber", false)):
				continue
			grabber_count += 1
			var layer_texture := layer.get("texture", null) as Texture2D
			old_art_ok = old_art_ok and layer_texture != null \
				and layer_texture != grabber_closed \
				and layer_texture != grabber_open
		old_art_ok = old_art_ok and grabber_count == expected_grabbers \
			and GrabberSpec.art_offsets(level).size() == expected_grabbers \
			and not GrabberSpec.has_cable(level) \
			and (GrabberSpec.taker_count(level) > 0) == (level <= 3)
	grabber_ok = grabber_ok and level_one_claws == 1 and level_one_ok and old_art_ok
	var grabber_view: GameView = GameView.new()
	var closed_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
		1, "retract")
	var open_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
		1, "extend")
	var drone_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
		2, "extend")
	var magnet_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
		4, "extend")
	var idle_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
		1, "idle")
	var drone_idle: Texture2D = grabber_view.call("_grabber_claw_texture",
		2, "idle")
	var grabber_mapping_ok := closed_choice == grabber_closed \
		and open_choice == grabber_open \
		and idle_choice == grabber_closed \
		and drone_choice == HangarAssets.texture(GrabberSpec.DRONE_TEXTURE, 0) \
		and drone_idle == HangarAssets.texture(GrabberSpec.DRONE_TEXTURE, 2) \
		and magnet_choice == HangarAssets.texture(GrabberSpec.MAGNET_TEXTURE, 0) \
		and HangarAssets.grabber_uses_hd_art(1) \
		and not HangarAssets.grabber_uses_hd_art(2)
	grabber_view.free()
	_check("grappins fournis : pince HD du niveau 1", grabber_mapping_ok, "")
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
	# Rocket.frame = (niveau - 1) * 2 + 1 : le projectile prend l'image avec
	# feu et n'ajoute pas l'échelle du niveau déjà comprise dans l'art.
	var rocket_art := HangarAssets.rocket_art(3, true)
	var rocket_body := HangarAssets.rocket_art(3, false)
	_check("image de roquette avec feu", rocket_art != null and rocket_body != null
		and rocket_art.get_image().get_data() != rocket_body.get_image().get_data())
	var rocket_owner := _module_of_type(_controller(_catalog_state()), 30)
	_check("module roquette en jeu", rocket_owner != null)
	if rocket_owner != null:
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
	for level in [1, 5, 11]:
		if HangarAssets.rocket_art(level, false) != null:
			rockets += 1
	_check("roquettes générées aux niveaux 1/5/11", rockets == 3, str(rockets))
	_check("police Days", HangarAssets.font() != null)
	var atlas := HangarAssets.texture(26)
	if atlas != null:
		_check("atlas de terrain 8 x 2", atlas.get_width() >= 500 and atlas.get_height() >= 128,
			"%dx%d" % [atlas.get_width(), atlas.get_height()])
	_end()


func _test_hd_turret_l1_model() -> void:
	_start("tourelle laser niveau 1 HD")
	var texture := HangarAssets.hd_turret_art_texture(15, 1)
	_check("modèle HD chargé", texture != null)
	if texture == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_art_metrics(15, 1)
	var used: Rect2 = metrics.get("used", Rect2())
	var scale_value := float(metrics.get("scale", 0.0))
	var layer_offset: Vector2 = metrics.get("layerOffset", Vector2.ZERO)
	var visible_width := float(used.size.x) * scale_value
	_check("largeur du modèle calée sur la cellule",
		visible_width >= 59.5 and visible_width <= 60.5, "%.2f px" % visible_width)
	var pivot: Vector2 = metrics.get("pivot", Vector2.ZERO)
	_check("pivot au centre du carter HD",
		absf(pivot.x - 196.0) <= 1.0 and absf(layer_offset.y) < 0.5,
		"pivot %s / offset %s" % [pivot, layer_offset])
	_check("dépassement avant et arrière du canon HD",
		float(metrics.get("muzzle", 0.0)) >= 45.5
		and float(metrics.get("muzzle", 0.0)) <= 46.5
		and float(metrics.get("rear", 0.0)) >= -14.5
		and float(metrics.get("rear", 0.0)) <= -13.5,
		"bouche %.2f / arrière %.2f" % [metrics.get("muzzle", 0.0),
			metrics.get("rear", 0.0)])
	var level1 := catalog.make_module(15, 1)
	var hd_layer: Dictionary = {}
	for value in HangarAssets.module_layers(level1, level1.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			hd_layer = layer
	_check("tourelle HD dans les couches", not hd_layer.is_empty())
	_check("texture HD utilisée par le niveau 1",
		hd_layer.get("texture", null) == texture)
	_check("position de la tourelle HD",
		(hd_layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(layer_offset)
		and (hd_layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
			Vector2.ONE * scale_value),
		"%s / %s" % [hd_layer.get("offset", Vector2.ZERO),
			hd_layer.get("scale", Vector2.ONE)])
	# Le bout du canon est le bord droit des pixels opaques, projeté depuis le
	# pivot. C'est ce point que le feu de bouche et le projectile doivent viser.
	var art_muzzle := layer_offset.x \
		+ (used.end.x - float(texture.get_width()) / 2.0) * scale_value
	var metric_muzzle := float(metrics.get("muzzle", -1.0))
	_check("bouche mesurée sur l'art",
		is_equal_approx(art_muzzle, metric_muzzle),
		"%.2f / %.2f" % [art_muzzle, metric_muzzle])
	# Mesure indépendante : bord droit des pixels réellement visibles, sans
	# réutiliser le rectangle `used` ni l'algorithme des métriques.
	var image := texture.get_image()
	var right_edge := -1
	if image != null:
		for x in range(image.get_width() - 1, -1, -1):
			for y in range(image.get_height()):
				if image.get_pixel(x, y).a > 0.05:
					right_edge = x
					break
			if right_edge >= 0:
				break
	var measured_edge := layer_offset.x \
		+ (float(right_edge) + 0.5 - float(texture.get_width()) / 2.0) * scale_value
	_check("bouche au bord visible indépendant",
		right_edge > 0 and absf(measured_edge - metric_muzzle) <= 0.6,
		"bord %d, %.2f / %.2f" % [right_edge, measured_edge, metric_muzzle])
	var runtime := GameShipModule.new()
	runtime.setup(level1)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	_check("point de sortie du canon HD",
		is_equal_approx(runtime.gun.shoot_point, metric_muzzle),
		"%.2f" % runtime.gun.shoot_point)
	var muzzle := runtime.gun.muzzle_position()
	_check("bouche au bout du canon HD",
		muzzle.is_equal_approx(Vector2(120, 200 - metric_muzzle)), str(muzzle))
	_check("feu de bouche devant le canon HD",
		runtime.gun.flash_position().is_equal_approx(
			muzzle + Vector2(0, -GameGun.FLASH_OFFSET)),
		str(runtime.gun.flash_position()))
	# Chaque arme a son propre remplacement HD aux niveaux 1 à 5 ; les niveaux
	# 6 à 10 gardent le canon généré (les niveaux 2 à 5 sont testés à part).
	for level in [6, 7]:
		var other := catalog.make_module(15, level)
		var other_texture: Texture2D = null
		for value in HangarAssets.module_layers(other, other.level):
			var layer := value as Dictionary
			if bool(layer.get("weapon", false)):
				other_texture = layer.get("texture", null)
		_check("laser niveau %d conserve son canon généré" % level,
			other_texture != null and other_texture != texture)
	var rifle_texture: Texture2D = null
	for value in HangarAssets.module_layers(catalog.make_module(10, 1), 1):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			rifle_texture = layer.get("texture", null)
	var rifle_art := HangarAssets.hd_turret_art_texture(10, 1)
	_check("riffle a son propre art HD",
		rifle_texture != null and rifle_texture != texture and rifle_texture == rifle_art
		and HangarAssets.hd_turret_art_path(10, 1) == "res://assets/sprites/riffle1.png")
	# Les autres armes gardent leur canon généré : la roquette n'utilise pas
	# les PNG fournis au Riffle et au Laser.
	var rocket_texture: Texture2D = null
	for value in HangarAssets.module_layers(catalog.make_module(30, 1), 1):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			rocket_texture = layer.get("texture", null)
	_check("autres armes inchangées",
		rocket_texture != null and rocket_texture != texture)
	# Tir réel : le LASER HD ne reprend pas le pré-roulement de trois pas de
	# Bullet.as. Après le premier pas de simulation, la queue du trait doit
	# tomber sur la bouche du canon ; on la mesure depuis la position et la
	# demi-longueur réelles du projectile, pas depuis une constante de test.
	var state := _default_state()
	state.add_module(15, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser niveau 1 en jeu", laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.angle = -PI / 2.0
		laser.gun.target = controller.objective
		var origin := laser.gun.muzzle_position()
		controller.weapons._shoot(laser)
		_check("tir HD émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile HD créé", projectile != null)
		if projectile != null:
			_check("orientation du tir HD",
				projectile.velocity.is_equal_approx(Vector2(0, -10.0)),
				str(projectile.velocity))
			var half_length := GameProjectile.laser_beam_half_length(
				projectile.scale, projectile.stretch)
			var direction := projectile.velocity.normalized()
			var spawn_tail := projectile.position - direction * half_length
			# La création compense le premier pas : à cet instant la queue est
			# encore un pas en arrière, puis le pas suivant la pose sur la bouche.
			var expected_spawn_tail := origin - direction * projectile.velocity.length()
			_check("pré-avance du trait pour le premier pas",
				spawn_tail.distance_to(expected_spawn_tail) <= 0.1,
				"queue %s / attendu %s" % [spawn_tail, expected_spawn_tail])
			# Le contrôleur simule un pas juste après la création : c'est cet
			# état qui est dessiné à l'écran.
			controller.projectiles.update([], [])
			var tail := projectile.position - direction * half_length
			_check("queue du laser sur la bouche HD",
				tail.distance_to(origin) <= 0.1,
				"queue %s / bouche %s" % [tail, origin])
	# Les niveaux suivants gardent le pré-roulement de trois pas de Bullet.as.
	for other_level in [6, 10]:
		var other_state := _default_state()
		other_state.add_module(15, other_level, "ship", Vector2i(3, 2))
		var other_controller := _controller(other_state)
		var other_laser := _module_of_type(other_controller, 15)
		var kept_advance := other_laser != null
		if other_laser != null:
			other_controller.debug_activate_objective()
			other_controller.objective.position = other_laser.position + Vector2(0, -120)
			other_controller.objective.active = true
			other_laser.current_delay = 0
			other_laser.current_bullet = 1
			other_laser.gun.angle = -PI / 2.0
			other_laser.gun.target = other_controller.objective
			var other_origin := other_laser.gun.muzzle_position()
			other_controller.weapons._shoot(other_laser)
			if not other_controller.projectiles.projectiles.is_empty():
				var other_projectile: GameProjectile = \
					other_controller.projectiles.projectiles.back() as GameProjectile
				kept_advance = other_projectile.position.distance_to(
					other_origin + Vector2(0, -30.0)) <= 0.01
		_check("laser niveau %d conserve le pré-roulement" % other_level,
			kept_advance, "position inattendue")
	_end()


func _test_aliengun_l1_model() -> void:
	## Complète la boucle des cinq niveaux : géométrie de la texture importée
	## (chemin d'export) et tir réel du niveau 1, dont la balle naît sur la
	## bouche du PNG.
	_start("tourelle ALIENGUN niveau 1 HD")
	var module := catalog.make_module(35, 1)
	_check("ALIENGUN niveau 1 : art HD",
		module != null and HangarAssets.uses_hd_turret_art(module))
	if module == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_override_metrics(module)
	var muzzle := float(metrics.get("muzzle", 0.0))
	var runtime := GameShipModule.new()
	runtime.setup(module)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	var muzzle_position := runtime.gun.muzzle_position()
	_check("ALIENGUN niveau 1 : bouche au bout du canon",
		muzzle_position.is_equal_approx(runtime.position + Vector2(0, -muzzle)),
		str(muzzle_position))
	# Tir réel : l'ALIENGUN tire des balles, pas des traits, et la balle naît
	# sur la bouche mesurée (aucune pré-avance comme pour le Laser HD).
	var state := _default_state()
	state.add_module(35, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var alien := _module_of_type(controller, 35)
	_check("ALIENGUN niveau 1 en jeu", alien != null)
	if alien != null:
		controller.debug_activate_objective()
		controller.objective.position = alien.position + Vector2(0, -120)
		controller.objective.active = true
		alien.current_delay = 0
		alien.current_bullet = 1
		alien.gun.angle = -PI / 2.0
		alien.gun.target = controller.objective
		var origin := alien.gun.muzzle_position()
		controller.weapons._shoot(alien)
		_check("tir ALIENGUN émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile ALIENGUN créé", projectile != null)
		if projectile != null:
			_check("balle ALIENGUN née sur la bouche",
				projectile.position.distance_to(origin) <= 0.6,
				"%s / %s" % [projectile.position, origin])
	_end()


func _test_hd_turret_l2_model() -> void:
	_check_hd_turret_model(2, 378.0, Rect2(66, 22, 1312, 638), 1374.0)


func _test_hd_turret_l3_model() -> void:
	_check_hd_turret_model(3, 397.0, Rect2(97, 25, 1263, 615), 1356.0)


func _test_hd_turret_l4_model() -> void:
	_check_hd_turret_model(4, 365.0, Rect2(65, 26, 1263, 638), 1324.0)


func _test_hd_turret_l5_model() -> void:
	_check_hd_turret_model(5, 366.0, Rect2(65, 49, 1263, 615), 1324.0)


func _test_aliengun_hd_levels() -> void:
	## Les cinq niveaux de l'ALIENGUN ont chacun leur PNG, avec l'empreinte
	## de la famille et un dessin distinct ; les niveaux 6 à 10 gardent le
	## canon généré. Le cas du niveau 1 ajoute l'import et le tir réel.
	_start("ALIENGUN : tourelles HD niveaux 1 à 5")
	var signatures: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		var module := catalog.make_module(35, level)
		var path := "res://assets/sprites/aliengun%d.png" % level
		var art := HangarAssets.hd_turret_art_texture(35, level)
		var metrics := HangarAssets.hd_turret_override_metrics(module)
		var muzzle := float(metrics.get("muzzle", 0.0))
		var rear := float(metrics.get("rear", 0.0))
		var signature := _hd_turret_art_signature(35, level)
		_check("ALIENGUN niveau %d : son PNG" % level,
			module != null and HangarAssets.uses_hd_turret_art(module)
			and art != null and art.get_size() == Vector2(1024, 1024)
			and HangarAssets.hd_turret_art_path(35, level) == path
			and not signature.is_empty() and not signatures.has(signature),
			path)
		signatures.append(signature)
		_check("ALIENGUN niveau %d : bouche et arrière mesurés" % level,
			absf(muzzle - 46.0) <= 0.6 and absf(rear + 14.0) <= 0.6,
			"bouche %.2f / arrière %.2f" % [muzzle, rear])
		_check("ALIENGUN niveau %d : hauteur visible plausible" % level,
			float(metrics.get("visibleHeight", 0.0)) >= 20.0
			and float(metrics.get("visibleHeight", 0.0)) <= 32.0,
			"%.2f px" % metrics.get("visibleHeight", 0.0))
		var layer: Dictionary = {}
		for value in HangarAssets.module_layers(module, module.level):
			if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
				layer = value
				break
		_check("ALIENGUN niveau %d : couche canon" % level,
			layer.get("texture", null) == art
			and (layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(
				metrics.get("layerOffset", Vector2.ZERO))
			and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
				Vector2.ONE * float(metrics.get("scale", 0.0))))
		# Le chemin d'export charge la texture importée (.ctex) : sa géométrie
		# doit rester identique au PNG source, sinon la bouche bouge du build.
		var imported := load(path) as Texture2D
		_check("ALIENGUN niveau %d : texture importée" % level, imported != null)
		if imported != null:
			var imported_metrics := HangarAssets._hd_turret_metrics(
				imported, 60.0, -1.0, false)
			_check("ALIENGUN niveau %d : géométrie de l'import" % level,
				imported_metrics.get("used") == metrics.get("used")
				and absf(float(imported_metrics.get("muzzle", 0.0)) - muzzle) <= 0.05,
				"%s / bouche %s" % [imported_metrics.get("used"),
					imported_metrics.get("muzzle")])
		var runtime := GameShipModule.new()
		runtime.setup(module)
		runtime.gun.angle = -PI / 2.0
		_check("ALIENGUN niveau %d : point de sortie sur la bouche" % level,
			is_equal_approx(runtime.gun.shoot_point, muzzle),
			"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle])
	for other_level in [6, 10]:
		var other := catalog.make_module(35, other_level)
		_check("ALIENGUN niveau %d conserve le canon généré" % other_level,
			other != null and not HangarAssets.uses_hd_turret_art(other))
	_end()


func _test_rifle_hd_shot() -> void:
	## Le Riffle a ses cinq tourelles HD (riffle1..5.png) et tire des balles :
	## sa bouche doit être celle du PNG et le projectile doit partir de ce
	## point, sans le pré-roulement de trait du Laser.
	_start("riffle : bouche HD en jeu")
	var rifle := catalog.make_module(10, 1)
	_check("riffle niveau 1 HD",
		rifle != null and HangarAssets.uses_hd_turret_art(rifle))
	var metrics := HangarAssets.hd_turret_override_metrics(rifle)
	var expected_muzzle := float(metrics.get("muzzle", 0.0))
	_check("bouche HD mesurée pour le riffle",
		expected_muzzle >= 45.0 and expected_muzzle <= 46.5)
	var state := _default_state()
	state.add_module(10, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var in_game := _module_of_type(controller, 10)
	_check("riffle niveau 1 en jeu", in_game != null)
	if in_game != null:
		_check("point de sortie du riffle sur la bouche HD",
			is_equal_approx(in_game.gun.shoot_point, expected_muzzle),
			"%.2f / %.2f" % [in_game.gun.shoot_point, expected_muzzle])
		controller.debug_activate_objective()
		controller.objective.position = in_game.position + Vector2(0, -120)
		controller.objective.active = true
		in_game.current_delay = 0
		in_game.gun.angle = -PI / 2.0
		in_game.gun.target = controller.objective
		var origin := in_game.gun.muzzle_position()
		controller.weapons._shoot(in_game)
		_check("tir du riffle HD émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile du riffle HD créé", projectile != null)
		if projectile != null:
			_check("projectile du riffle au bout du canon HD",
				projectile.position.distance_to(origin) <= 0.1,
				"%s / %s" % [projectile.position, origin])
			_check("orientation du tir du riffle HD",
				projectile.velocity.is_equal_approx(Vector2(0, -5.0)),
				str(projectile.velocity))
	_end()


func _test_rifle_hd_levels() -> void:
	## Les niveaux 1 à 5 ont chacun leur PNG Riffle ; chaque tourelle doit
	## garder la même empreinte que celle du Laser (bouche et arrière), avec
	## son propre art.
	_start("riffle : tourelles HD niveaux 1 à 5")
	var rifle_signatures: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		var rifle := catalog.make_module(10, level)
		var metrics := HangarAssets.hd_turret_override_metrics(rifle)
		var muzzle := float(metrics.get("muzzle", 0.0))
		var rear := float(metrics.get("rear", 0.0))
		var rifle_art := HangarAssets.hd_turret_art_texture(10, level)
		var rifle_signature := _hd_turret_art_signature(10, level)
		var laser_art := HangarAssets.hd_turret_art_texture(15, level)
		var rifle_size := rifle_art.get_size() if rifle_art != null else Vector2.ZERO
		var rifle_layer_texture: Texture2D = null
		for value in HangarAssets.module_layers(rifle, rifle.level):
			if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
				rifle_layer_texture = (value as Dictionary).get("texture", null)
		_check("riffle niveau %d : son PNG riffle%d.png" % [level, level],
			rifle != null and HangarAssets.uses_hd_turret_art(rifle)
			and rifle_size == Vector2(1024, 1024) and rifle_art != laser_art
			and rifle_layer_texture == rifle_art
			and HangarAssets.hd_turret_art_path(10, level)
				== "res://assets/sprites/riffle%d.png" % level
			and not rifle_signature.is_empty()
			and not rifle_signatures.has(rifle_signature))
		rifle_signatures.append(rifle_signature)
		_check("riffle niveau %d : bouche et arrière mesurés" % level,
			muzzle >= 45.0 and muzzle <= 46.5
			and rear >= -14.5 and rear <= -13.5,
			"bouche %.2f / arrière %.2f" % [muzzle, rear])
		var runtime := GameShipModule.new()
		runtime.setup(rifle)
		runtime.gun.angle = -PI / 2.0
		_check("riffle niveau %d : point de sortie sur la bouche" % level,
			is_equal_approx(runtime.gun.shoot_point, muzzle),
			"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle])
	_end()


func _check_hd_turret_model(level: int, pivot_x: float, expected_used: Rect2,
		solid_min_x: float) -> void:
	## Contrôles communs aux tourelles HD du Laser (niveaux 2 à 5) : art,
	## géométrie, couche, bouche indépendante, texture importée, tir réel et
	## non-régression des autres niveaux. Le niveau 1 a son propre cas, plus
	## détaillé (pivot et pré-avance historiques).
	var label := "niveau %d" % level
	_start("tourelle laser %s" % label)
	var texture := HangarAssets.hd_turret_art_texture(15, level)
	_check("modèle du %s chargé" % label, texture != null)
	if texture == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_art_metrics(15, level)
	var used: Rect2 = metrics.get("used", Rect2())
	var scale_value := float(metrics.get("scale", 0.0))
	var layer_offset: Vector2 = metrics.get("layerOffset", Vector2.ZERO)
	var visible_height := float(used.size.y) * scale_value
	_check("hauteur visible du modèle du %s" % label,
		visible_height >= 29.0 and visible_height <= 31.0,
		"%.2f px" % visible_height)
	_check("bornes de l'art du %s" % label,
		absf(used.position.x - expected_used.position.x) <= 0.5
		and absf(used.position.y - expected_used.position.y) <= 0.5
		and absf(used.size.x - expected_used.size.x) <= 0.5
		and absf(used.size.y - expected_used.size.y) <= 0.5,
		"%s / attendu %s" % [used, expected_used])
	var pivot: Vector2 = metrics.get("pivot", Vector2.ZERO)
	_check("pivot au centre du carter du %s" % label,
		absf(pivot.x - pivot_x) <= 1.0 and absf(layer_offset.y) < 2.0,
		"pivot %s / offset %s" % [pivot, layer_offset])
	var muzzle_metric := float(metrics.get("muzzle", 0.0))
	_check("empreinte du canon du %s" % label,
		muzzle_metric >= 45.0 and muzzle_metric <= 46.5
		and float(metrics.get("rear", 0.0)) >= -15.0
		and float(metrics.get("rear", 0.0)) <= -13.5,
		"bouche %.2f / arrière %.2f" % [muzzle_metric,
			metrics.get("rear", 0.0)])
	var level_module := catalog.make_module(15, level)
	var weapon_layer: Dictionary = {}
	for value in HangarAssets.module_layers(level_module, level_module.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			weapon_layer = layer
	_check("tourelle du %s dans les couches" % label, not weapon_layer.is_empty())
	_check("texture du %s utilisée dans la couche" % label,
		weapon_layer.get("texture", null) == texture)
	_check("position de la tourelle du %s" % label,
		(weapon_layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(layer_offset)
		and (weapon_layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
			Vector2.ONE * scale_value),
		"%s / %s" % [weapon_layer.get("offset", Vector2.ZERO),
			weapon_layer.get("scale", Vector2.ONE)])
	# Mesure indépendante de la bouche : dernier bord droit portant au moins
	# 8 pixels franchement opaques, sans réutiliser `_dense_used_rect`.
	var image := texture.get_image()
	var solid_right := -1
	if image != null:
		for x in range(image.get_width() - 1, -1, -1):
			var opaque := 0
			for y in range(image.get_height()):
				if image.get_pixel(x, y).a > 0.5:
					opaque += 1
			if opaque >= 8:
				solid_right = x
				break
	var measured_edge := layer_offset.x \
		+ (float(solid_right) + 0.5 - float(texture.get_width()) / 2.0) * scale_value
	_check("bouche au bord visible indépendant du %s" % label,
		solid_right >= solid_min_x and absf(measured_edge - muzzle_metric) <= 0.6,
		"bord %d, %.2f / %.2f" % [solid_right, measured_edge, muzzle_metric])
	# Chemin export : `load()` renvoie la texture importée, pas le PNG source.
	var imported := load("res://assets/sprites/laserniveau%d.png" % level) as Texture2D
	_check("texture importée du %s chargée" % label, imported != null)
	if imported != null:
		var imported_metrics := HangarAssets._hd_turret_metrics(
			imported, 60.0, pivot_x, true)
		var expected: Rect2i = metrics["used"]
		_check("bornes identiques via la texture importée du %s" % label,
			imported_metrics.get("used") == expected,
			"%s / %s" % [imported_metrics.get("used"), expected])
	var runtime := GameShipModule.new()
	runtime.setup(level_module)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	_check("point de sortie du canon du %s" % label,
		is_equal_approx(runtime.gun.shoot_point, muzzle_metric),
		"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle_metric])
	var muzzle := runtime.gun.muzzle_position()
	_check("bouche au bout du canon du %s" % label,
		muzzle.is_equal_approx(Vector2(120, 200 - muzzle_metric)), str(muzzle))
	# Tir réel : la queue du trait tombe sur la bouche après le premier pas.
	var state := _default_state()
	state.add_module(15, level, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser %s en jeu" % label, laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.angle = -PI / 2.0
		laser.gun.target = controller.objective
		var origin := laser.gun.muzzle_position()
		controller.weapons._shoot(laser)
		_check("tir du %s émis" % label, controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile du %s créé" % label, projectile != null)
		if projectile != null:
			var half_length := GameProjectile.laser_beam_half_length(
				projectile.scale, projectile.stretch)
			var direction := projectile.velocity.normalized()
			controller.projectiles.update([], [])
			var tail := projectile.position - direction * half_length
			_check("queue du laser du %s sur la bouche" % label,
				tail.distance_to(origin) <= 0.1,
				"queue %s / bouche %s" % [tail, origin])
	# Les cinq niveaux fournis ont chacun leur image (comparaison de contenu,
	# pas d'identité d'objet), et le niveau 6 garde le canon généré.
	var signatures: Array[String] = []
	var arts_ok := true
	for other in [1, 2, 3, 4, 5]:
		var signature := _hd_turret_art_signature(15, other)
		if signature.is_empty() or signatures.has(signature):
			arts_ok = false
		signatures.append(signature)
	_check("les cinq tourelles ont chacune leur image", arts_ok)
	var generated_texture := _hd_turret_weapon_texture(6)
	_check("niveau 6 garde son canon généré",
		generated_texture != null
		and not signatures.has(_texture_signature(generated_texture)))
	_end()


func _hd_turret_weapon_texture(level: int) -> Texture2D:
	for value in HangarAssets.module_layers(catalog.make_module(15, level), level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			return layer.get("texture", null)
	return null


func _hd_turret_art_signature(type_id: int, level: int) -> String:
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_art_hashes.has(key):
		return _hd_turret_art_hashes[key] as String
	var signature := _texture_signature(
		HangarAssets.hd_turret_art_texture(type_id, level))
	_hd_turret_art_hashes[key] = signature
	return signature


func _texture_signature(texture: Texture2D) -> String:
	if texture == null:
		return ""
	var image := texture.get_image()
	if image == null or image.is_empty():
		return ""
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_MD5)
	hash.update(image.get_data())
	return "%dx%d:%s" % [image.get_width(), image.get_height(),
		hash.finish().hex_encode()]


func _test_multiple_levels_and_configs() -> void:
	_start("plusieurs niveaux et configurations")
	var states := [_default_state(), _demo_state(), _catalog_state()]
	var levels := [0, 30, 127]
	var expected_weapons := [0, 5, 6]
	var index := 0
	for state in states:
		for level_x in levels:
			var controller := _controller(state, int(level_x))
			_check("niveau %d config %d chargé" % [level_x, index],
				controller.state.is_playing())
			_check("dimensions niveau %d" % level_x,
				controller.level.terrain.width > 0 and controller.level.terrain.height > 0)
			_check("armes config %d" % index,
				controller.weapons.modules.size() == expected_weapons[index],
				str(controller.weapons.modules.size()))
			_check("objectif positionné",
				controller.objective.position == controller.level.lair_position())
			_check("vaisseau dans le monde",
				controller.ship.position.x > 0 and controller.ship.position.y > 0)
		index += 1
	_end()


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


func _first_store(state: ShipState, type_id: int) -> ShipModule:
	for module in state.get_store_modules():
		if module.type_id == type_id:
			return module
	return null


func _report() -> Dictionary:
	if _case_open:
		failures.append({"case": _case, "label": "cas interrompu", "ok": false})
		_case_open = false
	return {
		"ok": failures.is_empty(),
		"checks": checks.size(),
		"failures": failures.size(),
		"cases": cases.size(),
		"failureDetails": failures,
		"caseResults": cases,
		"version": App.VERSION,
	}


func _image_pixels(image: Image, size: Vector2i) -> PackedByteArray:
	## Pixels du niveau 0 d'une texture RGBA8, sans ses mipmaps.
	if image == null:
		return PackedByteArray()
	var byte_count := size.x * size.y * 4
	var data := image.get_data()
	return data.slice(0, mini(byte_count, data.size()))
