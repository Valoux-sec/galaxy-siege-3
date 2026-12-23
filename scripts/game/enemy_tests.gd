extends Node
## Vérification automatisée de l'étape 5 : ennemis, vagues et base-boss.
##
## Les contrôles comparent les formules et les données extraites, puis font
## tourner les mêmes objets que le jeu. Aucun rendu n'est nécessaire.

var cases: Array = []
var checks: Array = []
var failures: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0
var db: EnemyDatabase = null
var catalog: ModuleCatalog = null
var _controllers: Array = []


func run() -> Dictionary:
	db = EnemyDatabase.new()
	db.load_data()
	catalog = ModuleCatalog.new()
	_test_inventory()
	_test_configuration()
	_test_waves()
	_test_aliens()
	_test_enemy_roles()
	_test_role_behaviors_phase3()
	_test_spy()
	_test_boss_structure()
	_test_boss_phases_and_rewards()
	_test_boss_stage_cycles()
	_test_boss_attacks()
	_test_boss_combat_simulation()
	_test_full_boss_simulation()
	_test_projectiles()
	_test_lifecycle()
	_test_levels_and_configs()
	_test_level_formulas()

	_test_balance_scales()
	_test_wave_side_order()
	_test_boss_reference()
	_test_appearances()
	_test_assets()
	_test_determinism()
	_release_controllers()
	return {
		"version": App.VERSION,
		"cases": cases.size(),
		"checks": checks.size(),
		"failures": failures.size(),
		"failureDetails": failures,
		"caseResults": cases,
		"ok": failures.is_empty(),
	}


func _start(name: String) -> void:
	_case = name
	_case_checks = 0
	_case_failed = 0


func _end() -> void:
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


func _state() -> ShipState:
	return ShipState.create_default(catalog)


func _controller(level_x: int = 0, state: ShipState = null,
		level_y: int = 0) -> GameController:
	var controller := GameController.new()
	var used_state := state if state != null else _state()
	# Cette suite mesure le combat et les boss : les environnements de niveau
	# (astéroïdes, turbulence, gravité) sont testés dans --verify-game.
	controller.environments_enabled = false
	controller.setup(used_state, level_x, level_y, true)
	_controllers.append(controller)
	return controller


func _release_controllers() -> void:
	for controller in _controllers:
		var game := controller as GameController
		var detached := game.effects
		game.cleanup()
		if detached != null and not detached.is_inside_tree():
			detached.free()
	_controllers.clear()


func _last_shield_arc(controller: GameController, at: Vector2) -> GameEffect:
	## Dernier arc `shield_f` créé au module `at` (le blocage en ajoute un).
	for index in range(controller.projectiles.effects.size() - 1, -1, -1):
		var effect := controller.projectiles.effects[index] as GameEffect
		if effect == null or effect.timeline_kind != "shield_f":
			continue
		if effect.anchor.distance_to(at) < 0.5:
			return effect
	return null


func _test_inventory() -> void:
	_start("inventaire des ennemis")
	_check("base chargée", db != null and db.loaded)
	_check("18 profils documentés", db.profiles.size() == 18, str(db.profiles.size()))
	for profile_id in ["alien_small", "alien_middle", "alien_big", "alien_spy",
			"alien_fast", "alien_tank", "alien_ranged", "alien_support",
			"lair_heart", "lair_egg", "lair_shoot", "lair_base",
			"lair_beamer", "lair_ray", "lair_taker"]:
		_check("profil " + profile_id, db.has_profile(profile_id))
	for role_id in EnemyLevelConfig.ROLE_IDS:
		var role_profile := db.get_profile("alien_" + str(role_id))
		_check("rôle profil " + str(role_id),
			str(role_profile.get("role", "")) == str(role_id)
			and str(role_profile.get("certainty", "")) == "extension"
			and str(role_profile.get("waveKey", ""))
				== EnemyLevelConfig.role_wave_key(str(role_id)))
	_check("tailles des rôles 1/64/8/8",
		[int(db.get_profile("alien_fast").get("size", 0)),
		int(db.get_profile("alien_tank").get("size", 0)),
		int(db.get_profile("alien_ranged").get("size", 0)),
		int(db.get_profile("alien_support").get("size", 0))] == [1, 64, 8, 8])
	var small := db.get_profile("alien_small")
	var middle := db.get_profile("alien_middle")
	var big := db.get_profile("alien_big")
	_check("taille petite 1", int(small.get("size", 0)) == 1)
	_check("taille moyenne 8", int(middle.get("size", 0)) == 8)
	_check("taille grande 64", int(big.get("size", 0)) == 64)
	_check("bounds 15/24/35", [float(small.get("bounds", 0)),
		float(middle.get("bounds", 0)), float(big.get("bounds", 0))]
		== [15.0, 24.0, 35.0])
	_check("classe Alien commune", str(small.get("as3", "")) == "gameObjects.Alien"
		and str(middle.get("as3", "")) == "gameObjects.Alien"
		and str(big.get("as3", "")) == "gameObjects.Alien")
	_check("objets alien_small/medium/large_body", [small.get("object"), middle.get("object"),
		big.get("object")] == ["alien_small_body", "alien_medium_body", "alien_large_body"])
	_check("animations 33/36/38", [int(small.get("texture", 0)),
		int(middle.get("texture", 0)), int(big.get("texture", 0))] == [33, 36, 38])
	var spy := db.get_profile("alien_spy")
	_check("espion AlienSpy", str(spy.get("as3", "")) == "gameObjects.AlienSpy")
	_check("espion textures 186/187/188", int(spy.get("texture", 0)) == 186
		and int(spy.get("textureAttached", 0)) == 187
		and int(spy.get("textureHead", 0)) == 188)
	for profile_id in ["lair_egg", "lair_shoot", "lair_base"]:
		var profile := db.get_profile(profile_id)
		_check(profile_id + " statique", str(profile.get("role", "")).begins_with("boss_"))
	_check("cœur HP 25", int(db.get_profile("lair_heart").get("hpBase", 0)) == 25)
	_check("œuf délai 169", int(db.get_profile("lair_egg").get("delay", 0)) == 169)
	_check("tourelle portée 1000", float(db.get_profile("lair_shoot").get("range", 0)) == 1000.0)
	_check("inventaire sérialisable", db.inventory().size() == db.profiles.size())
	_end()


func _test_configuration() -> void:
	_start("configuration Galaxy et AlienSettings")
	var configurations := {}
	for level_x in [0, 1, 2, 4, 30, 127]:
		var level := LevelManager.new()
		var data := level.load_level(level_x)
		var config := EnemyLevelConfig.new()
		_check("config niveau %d" % level_x, config.configure(data, db), config.error)
		configurations[level_x] = config
	var c0 := configurations[0] as EnemyLevelConfig
	var c1 := configurations[1] as EnemyLevelConfig
	var c2 := configurations[2] as EnemyLevelConfig
	var c30 := configurations[30] as EnemyLevelConfig
	_check("niveau 0 : petit seulement", bool(c0.presence["small"])
		and not bool(c0.presence["middle"]) and not bool(c0.presence["big"]))
	_check("niveau 1 : petit seulement", bool(c1.presence["small"])
		and not bool(c1.presence["middle"]) and not bool(c1.presence["big"]))
	_check("niveau 2 : grand absent", not bool(c2.presence["big"]))
	_check("niveau 2 : moyen présent", bool(c2.presence["middle"]))
	_check("niveau 30 : petites settings", c30.settings.has("small"))
	_check("niveau 30 : aucune erreur", c30.error.is_empty(), c30.error)
	var s0 := c0.settings_for("small")
	_check("HP petit niveau 0", int(s0.get("hp", 0)) == 1)
	var s30 := c30.settings_for("small")
	_check("HP petit niveau 30", int(s30.get("hp", 0)) == 4, str(s30.get("hp")))
	var middle := c30.settings_for("middle") if c30.settings.has("middle") else {}
	if not middle.is_empty():
		_check("HP moyen = 4 × niveau", int(middle.get("hp", 0)) == 16,
			str(middle.get("hp")))
	var big := c30.settings_for("big") if c30.settings.has("big") else {}
	if not big.is_empty():
		_check("HP grand = 32 × niveau", int(big.get("hp", 0)) == 128,
			str(big.get("hp")))
		_check("dégâts grand", int(big.get("damage", 0)) >= 7)
		_check("portée grand", int(big.get("range", 0)) >= 80)
	_check("wavePower borne", float(s0.get("wavePower", 0)) >= 0.05
		and float(s0.get("wavePower", 0)) <= 0.35)
	_check("waveFrequ borne", float(s0.get("waveFrequ", 0)) >= 0.02)
	_check("vitesse minimale", float(s0.get("speed", 0)) >= 0.02)
	_check("cadence minimale", float(s0.get("attackSpeed", 0)) >= 0.04)
	# recreateTextures remplace attackPoint par celui du corps généré.
	_check("attackPoint = apparence générée",
		float(s0.get("attackPoint", -1)) == float(c0.appearance_for("small").get("attackPoint", -2)))
	_check("taille settings", int(s0.get("size", 0)) == 1)
	_check("bulletType 2..17", c0.bullet_type >= 2 and c0.bullet_type <= 17,
		str(c0.bullet_type))
	_check("vitesses cible globales", c0.global_target_speed1 != 0.0
		and c0.global_target_speed2 > 0.0)
	_check("ressources niveau 0 = 6", c0.resource_spawn_quantity == 6)
	_check("ressources niveau 2 = 16", (configurations[2] as EnemyLevelConfig).resource_spawn_quantity == 16)
	_check("ressources niveau 30 = 90", c30.resource_spawn_quantity == 90)
	for level_x in [0, 30, 127]:
		var config := configurations[level_x] as EnemyLevelConfig
		_check("2 ou 3 vagues niveau %d" % level_x,
			config.waves.size() == 2 or config.waves.size() == 3, str(config.waves.size()))
		var sorted := true
		var previous := -1.0
		for wave in config.waves:
			if float(wave.get("trigger", 0)) < previous:
				sorted = false
			previous = float(wave.get("trigger", 0))
		_check("vagues triées niveau %d" % level_x, sorted)
		_check("vague globale niveau %d" % level_x,
			not config.global_wave.is_empty()
			and absf(float(config.global_wave.get("trigger", 0)) - config.galaxy_size / 10.0) < 0.01)
		_check("puissance globale non négative niveau %d" % level_x,
			int(config.global_wave.get("power", -1)) >= 0)
	var duplicate := EnemyLevelConfig.new()
	duplicate.configure(c30.level_data, db)
	_check("même seed = même plan", duplicate.summary()["waves"] == c30.summary()["waves"])
	_check("même seed = même boss", duplicate.summary()["boss"] == c30.summary()["boss"])
	_end()


func _test_waves() -> void:
	_start("vagues et apparitions")
	var level := LevelManager.new()
	var data := level.load_level(30)
	var config := EnemyLevelConfig.new()
	config.configure(data, db)
	var manager := WaveManager.new()
	manager.setup(config)
	var spawned: Array = []
	manager.spawn_callback = func(kind: String, _side: int, _offset: float) -> void:
		spawned.append(kind)
	manager.population_callback = func() -> int:
		return spawned.size()
	manager.update(0.0)
	_check("aucune vague à la progression 0", spawned.is_empty())
	_check("bannière vide", manager.wave_banner.is_empty())
	manager.update(config.galaxy_size + 1000.0)
	_check("première vague déclenchée", not manager.events.is_empty())
	_check("bannière WAVE 1", manager.wave_banner == "WAVE 1", manager.wave_banner)
	_check("verrou caméra 35", manager.camera_lock_frames == 35)
	for _index in range(12):
		manager.update(config.galaxy_size + 1000.0)
	var has_started := false
	var has_cleared := false
	var has_global := false
	for event in manager.events:
		if str(event.get("type", "")) == "wave_started":
			has_started = true
		if str(event.get("type", "")) == "wave_cleared":
			has_cleared = true
		if str(event.get("type", "")) == "global_wave_started":
			has_global = true
	_check("événement wave_started", has_started)
	_check("événement wave_cleared", has_cleared)
	_check("vague globale déclenchée", has_global)
	_check("apparitions non vides", not spawned.is_empty(), str(spawned.size()))
	var valid := true
	for kind in spawned:
		if str(kind) not in ["small", "middle", "big"]:
			valid = false
	_check("types d'apparition valides", valid)
	_check("plafond local 130", manager.local_spawned <= 130,
		str(manager.local_spawned))
	_check("vague globale une par frame", manager.global_spawned <= 13,
		str(manager.global_spawned))
	var remaining := int(manager.global_pending.get("big", 0)) \
		+ int(manager.global_pending.get("middle", 0)) \
		+ int(manager.global_pending.get("small", 0))
	_check("compteurs globaux cohérents", remaining >= 0)
	_check("config et exécution séparées", manager.config != null
		and manager.local_waves.size() == config.waves.size())
	var first := manager.events[0] as Dictionary
	_check("premier événement vague", str(first.get("type", "")) == "wave_started")
	_check("trigger dans la galaxie", float(first.get("frameProgress", 0)) >= 0.0)
	# GameplayScene.update : le verrou reste à 35 tant qu'un ennemi vit, puis
	# descend d'une frame par frame quand la population est nulle.
	manager.active_plan = {}
	manager.next_local = manager.local_waves.size()
	manager.population_callback = func() -> int:
		return 1
	manager.camera_lock_frames = 35
	manager.update(config.galaxy_size + 1000.0)
	_check("verrou maintenu avec ennemis", manager.camera_lock_frames == 35,
		str(manager.camera_lock_frames))
	manager.population_callback = func() -> int:
		return 0
	manager.update(config.galaxy_size + 1000.0)
	_check("verrou décroît sans ennemi", manager.camera_lock_frames == 34,
		str(manager.camera_lock_frames))
	# Niveau 4 (Polyizos) : l'espion reste en vie quand les vagues sont finies.
	# Il n'est pas dans `Unit.enemies` (AlienSpy ne passe pas par init(true)) :
	# il ne doit ni compter dans la population ni maintenir le verrou caméra
	# après la mort de tous les aliens.
	var polyzos := _controller(4)
	_check("niveau 4 : espion présent", polyzos.enemies.spies.size() == 1,
		str(polyzos.enemies.spies.size()))
	for value in polyzos.enemies.enemies.duplicate():
		(value as EnemyAlien).take_damage(999)
	polyzos.enemies.post_projectiles(1)
	var poly_waves := polyzos.enemies.waves
	poly_waves.active_plan = {}
	poly_waves.next_local = poly_waves.local_waves.size()
	poly_waves.global_started = true
	poly_waves.global_pending = {"big": 0, "middle": 0, "small": 0}
	_check("population Unit.enemies ignore l'espion",
		polyzos.enemies._population() == 0,
		"population=%d" % polyzos.enemies._population())
	poly_waves.camera_lock_frames = 35
	poly_waves.update(0.0)
	_check("espion vivant ne bloque pas le verrou caméra",
		poly_waves.camera_lock_frames == 34,
		"verrou=%d population=%d" % [poly_waves.camera_lock_frames,
			polyzos.enemies._population()])
	# Intégration : le vrai pas de jeu libère le verrou puis la caméra suit le
	# vaisseau, alors que l'espion est toujours vivant hors de l'écran.
	polyzos.ship.position = Vector2(450.0, 1500.0)
	polyzos.ship.velocity = Vector2.ZERO
	polyzos.ship.update_module_positions()
	polyzos.camera = Vector2(150.0, 1300.0)
	polyzos.camera_speed = Vector2.ZERO
	for value in polyzos.enemies.spies:
		var alive_spy := value as EnemySpy
		alive_spy.position = polyzos.camera + Vector2(400.0, -100.0)
	poly_waves.camera_lock_frames = 35
	for _step in range(35):
		polyzos.step()
	var camera_after_lock := polyzos.camera
	for _step in range(12):
		polyzos.step()
	var spy_still_alive := false
	for value in polyzos.enemies.spies:
		var spy_now := value as EnemySpy
		if spy_now != null and spy_now.alive():
			spy_still_alive = true
	_check("caméra niveau 4 suit après le verrou malgré l'espion",
		polyzos.enemies.screen_lock_frames() == 0 and spy_still_alive \
			and polyzos.camera.y < camera_after_lock.y,
		"verrou=%d espion=%s caméra=%s->%s" % [
			polyzos.enemies.screen_lock_frames(), str(spy_still_alive),
			str(camera_after_lock), str(polyzos.camera)])
	_end()


func _test_aliens() -> void:
	_start("déplacements et comportements Alien")
	var controller := _controller(0)
	_check("contrôleur créé", controller != null and controller.enemies != null)
	if controller == null:
		_end()
		return
	var profile := db.get_profile("alien_small")
	var settings := controller.enemies.config.settings_for("small")
	settings["range"] = 500
	settings["delay"] = 1
	settings["isShoot"] = false
	settings["isCamicadze"] = false
	var alien := controller.enemies.spawn_alien(profile, settings,
		controller.ship.position + Vector2(100, 0))
	_check("alien créé", alien != null)
	if alien == null:
		_end()
		return
	_check("identité", alien.profile_id == "alien_small" and alien.size == 1)
	_check("PV", alien.hp == 1)
	_check("bounds", alien.bounds == 15.0)
	_check("cible enregistrée", controller.weapons.targets.has(alien))
	alien.phase = TAU - 0.01
	var before := alien.position
	for _index in range(30):
		controller.enemies.update(controller.state.time_frames + _index)
	_check("déplacement", alien.position.distance_to(before) > 0.0)
	_check("cible acquise", alien.target != null or alien.age > 0)
	var heading := alien.velocity.length()
	_check("vitesse bornée", heading < 200.0)
	alien.take_damage(1)
	_check("destruction alien", alien.dead and not alien.alive())
	controller.enemies.post_projectiles(controller.state.time_frames)
	_check("alien retiré", not controller.enemies.enemies.has(alien))
	_check("cible retirée", not controller.weapons.targets.has(alien))
	_check("score incrémenté", controller.state.score == 1)
	_check("compteur de destruction", controller.state.enemies_destroyed == 1)
	_check("événement de destruction", _has_event(controller.enemies.events, "enemy_destroyed"))
	# Les trois tailles utilisent la même classe et des settings différents.
	for size_id in ["alien_middle", "alien_big"]:
		var profile_value := db.get_profile(size_id)
		var settings_value := controller.enemies.config.settings_for(
			"middle" if size_id == "alien_middle" else "big")
		if settings_value.is_empty():
			continue
		var other := controller.enemies.spawn_alien(profile_value, settings_value,
			Vector2(400, 500))
		_check(size_id + " même classe", other != null and other.as3_class == "gameObjects.Alien")
		_check(size_id + " taille", other.size == int(profile_value.get("size", 0)))
	_check("grands bras documentés", db.get_profile("alien_big").get("parts") == [40, 42])
	# Galaxy.recreateTextures : le corps dessiné est celui du niveau.
	var configured := _controller(30)
	var generated := configured.enemies.config.appearance_for("small")
	var decorated := configured.enemies.spawn_alien(db.get_profile("alien_small"),
		configured.enemies.config.settings_for("small"), Vector2(300, 300))
	_check("apparence du niveau transmise", decorated != null
		and decorated.appearance.get("texture") != null
		and decorated.appearance.get("texture") == generated.get("texture"))
	_end()


func _test_enemy_roles() -> void:
	_start("rôles d'ennemis et attaques télégraphiées")
	# 1. Assignation déterministe, sans RNG supplémentaire.
	_check("niveau 0 sans rôle", EnemyLevelConfig.role_for_spawn(0, "small", 0) == ""
		and EnemyLevelConfig.role_for_spawn(0, "small", 3) == "")
	_check("rapide niveau 1 : un petit sur trois",
		EnemyLevelConfig.role_for_spawn(1, "small", 0) == "fast"
		and EnemyLevelConfig.role_for_spawn(1, "small", 1) == ""
		and EnemyLevelConfig.role_for_spawn(1, "small", 2) == ""
		and EnemyLevelConfig.role_for_spawn(1, "small", 3) == "fast")
	_check("distance niveau 2 : un moyen sur quatre",
		EnemyLevelConfig.role_for_spawn(2, "middle", 0) == "ranged"
		and EnemyLevelConfig.role_for_spawn(2, "middle", 1) == ""
		and EnemyLevelConfig.role_for_spawn(2, "middle", 4) == "ranged")
	_check("soutien avant niveau 5 (affiché 6) interdit",
		EnemyLevelConfig.role_for_spawn(2, "middle", 1) == ""
		and EnemyLevelConfig.role_for_spawn(3, "middle", 5) == ""
		and EnemyLevelConfig.role_for_spawn(4, "middle", 1) == "")
	_check("soutien niveau 5 (affiché 6) : deuxième moyen",
		EnemyLevelConfig.role_for_spawn(5, "middle", 1) == "support"
		and EnemyLevelConfig.role_for_spawn(5, "middle", 2) == ""
		and EnemyLevelConfig.role_for_spawn(5, "middle", 5) == "support")
	_check("résistant niveau 4 : un grand sur trois",
		EnemyLevelConfig.role_for_spawn(3, "big", 0) == ""
		and EnemyLevelConfig.role_for_spawn(4, "big", 0) == "tank"
		and EnemyLevelConfig.role_for_spawn(4, "big", 1) == ""
		and EnemyLevelConfig.role_for_spawn(4, "big", 3) == "tank")
	var sample_counts := EnemyLevelConfig.role_counts_for_wave_counts(30,
		{"small": 7, "middle": 5, "big": 3})
	_check("comptage rôles sur 7/5/3",
		int(sample_counts["fast"]) == 3 and int(sample_counts["ranged"]) == 2
		and int(sample_counts["support"]) == 1 and int(sample_counts["tank"]) == 1,
		str(sample_counts))
	_check("profils de rôle mappés",
		EnemyLevelConfig.role_profile_id("fast") == "alien_fast"
		and EnemyLevelConfig.role_profile_id("tank") == "alien_tank"
		and EnemyLevelConfig.role_profile_id("ranged") == "alien_ranged"
		and EnemyLevelConfig.role_profile_id("support") == "alien_support"
		and EnemyLevelConfig.role_profile_id("inconnu") == "")
	# 2. Les 128 niveaux : niveau 0 neutre, rôles présents et seuils respectés.
	var levels := LevelManager.new()
	var roles_level_counts := {"fast": 0, "tank": 0, "ranged": 0, "support": 0}
	var level_zero_roles := -1
	var early_roles := false
	var early_ranged := false
	var levels_configured := true
	for level_x in range(128):
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db, false):
			levels_configured = false
			continue
		var totals := {"small": 0, "middle": 0, "big": 0}
		for wave in config.waves:
			var entry := wave as Dictionary
			for key in totals.keys():
				totals[key] = int(totals[key]) + int(entry.get(key, 0))
		for key in totals.keys():
			totals[key] = int(totals[key]) + int(config.global_wave.get(key, 0))
		var counts := EnemyLevelConfig.role_counts_for_wave_counts(level_x, totals)
		if level_x == 0:
			level_zero_roles = int(counts["fast"]) + int(counts["tank"]) + int(counts["ranged"]) + int(counts["support"])
		if int(counts["ranged"]) > 0 and level_x < 2:
			early_ranged = true
		if int(counts["fast"]) > 0 and level_x < 1:
			early_roles = true
		if (int(counts["tank"]) > 0 and level_x < 4) \
				or (int(counts["support"]) > 0 and level_x < 5):
			early_roles = true
		for role_id in roles_level_counts.keys():
			if int(counts[role_id]) > 0:
				roles_level_counts[role_id] = int(roles_level_counts[role_id]) + 1
	_check("128 configurations pour les rôles", levels_configured)
	_check("niveau 0 : aucun rôle planifié", level_zero_roles == 0, str(level_zero_roles))
	_check("rôles absents avant leur niveau minimal", not early_roles
		and not early_ranged)
	_check("quatre rôles présents dans les 128 niveaux",
		int(roles_level_counts["fast"]) > 0 and int(roles_level_counts["tank"]) > 0
		and int(roles_level_counts["ranged"]) > 0
		and int(roles_level_counts["support"]) > 0, str(roles_level_counts))

	# 3. Rapide : ruée télégraphiée 32 images, kamikaze, plus rapide et plus fragile.
	var fast_controller := _quiet_controller(1)
	var fast_target := _cabin_target(fast_controller)
	_check("cible module pour les rôles", fast_target != null)
	if fast_target != null:
		var small_settings := fast_controller.enemies.config.settings_for("small")
		var reference_small := fast_controller.enemies.spawn_alien(
			db.get_profile("alien_small"), small_settings,
			fast_target.position + Vector2(-300, -80))
		var fast := fast_controller.enemies.spawn_alien(db.get_profile("alien_fast"),
			small_settings, fast_target.position + Vector2(120, 0))
		_check("rapide : profil et rôle", fast != null and fast.profile_id == "alien_fast"
			and fast.role == "fast")
		_check("rapide : plus rapide et plus fragile",
			fast.speed > reference_small.speed and fast.max_hp <= reference_small.max_hp
			and fast.is_kamikaze and fast.damage >= 1,
			"vitesse %.3f/%.3f PV %d/%d" % [fast.speed, reference_small.speed,
				fast.max_hp, reference_small.max_hp])
		reference_small.take_damage(999)
		fast_controller.enemies.post_projectiles(0)
		fast.target = fast_target
		fast.current_delay = 0
		fast.position = fast_target.position + Vector2(120, 0)
		fast.velocity = Vector2.ZERO
		var fast_frame := 1
		for _step in range(8):
			if fast.is_telegraphing():
				break
			fast_controller.enemies.update(fast_frame)
			fast_frame += 1
		_check("rapide : télégraphe de ruée", fast.telegraph_kind == "dash"
			and fast.telegraph_total == 32
			and fast.telegraph_total == EnemyAlien.FAST_TELEGRAPH_FRAMES
			and fast.telegraph_frames == fast.telegraph_total)
		_check("rapide : événement télégraphe",
			_has_event_field(fast_controller.enemies.events, "enemy_telegraph",
				"kind", "dash")
			and _has_event_field(fast_controller.enemies.events, "enemy_telegraph",
				"profile", "alien_fast"))
		var fast_hold := fast.position
		for _step in range(5):
			fast_controller.enemies.update(fast_frame)
			fast_frame += 1
		_check("rapide : télégraphe en cours et freinage",
			fast.is_telegraphing() and fast.telegraph_frames < fast.telegraph_total
			and fast.position.distance_to(fast_hold) < 30.0)
		for _step in range(EnemyAlien.FAST_TELEGRAPH_FRAMES + 4):
			if not fast.is_telegraphing():
				break
			fast_controller.enemies.update(fast_frame)
			fast_frame += 1
		_check("rapide : ruée après le télégraphe",
			not fast.is_telegraphing() and fast.attack_state
			and fast.last_attack_kind == "dash"
			and fast.velocity.length() > fast.speed * 20.0,
			"vitesse %.2f" % fast.velocity.length())
		var cabin_fast := fast_target.module
		var hp_before_fast := cabin_fast.hp
		for _step in range(50):
			if not fast.alive() and cabin_fast.hp < hp_before_fast:
				break
			fast_controller.enemies.update(fast_frame)
			fast_frame += 1
		_check("rapide : impact télégraphié et mort kamikaze",
			cabin_fast.hp < hp_before_fast and fast.dead,
			"PV module %d -> %d" % [hp_before_fast, cabin_fast.hp])

	# 4. Résistant : blindage 20 %, PV ×1,6, coup lourd télégraphié 42 images.
	var tank_controller := _quiet_controller(30)
	var tank_target := _cabin_target(tank_controller)
	if tank_target != null:
		var big_settings := tank_controller.enemies.config.settings_for("big")
		var reference_big := tank_controller.enemies.spawn_alien(
			db.get_profile("alien_big"), big_settings,
			tank_target.position + Vector2(-300, -80))
		var tank := tank_controller.enemies.spawn_alien(db.get_profile("alien_tank"),
			big_settings, tank_target.position + Vector2(70, 0))
		_check("résistant : profil et rôle", tank != null
			and tank.profile_id == "alien_tank" and tank.role == "tank")
		_check("résistant : PV ×1,6 et lent",
			tank.max_hp == int(ceil(float(reference_big.max_hp) * EnemyAlien.TANK_HP_SCALE))
			and tank.speed < reference_big.speed and tank.damage > reference_big.damage
			and not tank.is_shooter and not tank.is_kamikaze,
			"PV %d/%d vitesse %.3f/%.3f dégâts %d/%d" % [tank.max_hp,
				reference_big.max_hp, tank.speed, reference_big.speed,
				tank.damage, reference_big.damage])
		_check("résistant : blindage 20 %",
			absf(tank.damage_reduction - EnemyAlien.TANK_ARMOR) < 0.001
			and reference_big.take_damage(10) == 10 and tank.take_damage(10) == 8,
			"tank appliqué=%d" % (tank.max_hp - tank.hp))
		tank.hp = tank.max_hp
		reference_big.take_damage(999)
		tank_controller.enemies.post_projectiles(0)
		tank.target = tank_target
		tank.current_delay = 0
		tank.position = tank_target.position + Vector2(
			tank.attack_point + tank_target.bounds + 10.0, 0)
		tank.velocity = Vector2.ZERO
		var tank_frame := 1
		for _step in range(8):
			if tank.is_telegraphing():
				break
			tank_controller.enemies.update(tank_frame)
			tank_frame += 1
		_check("résistant : télégraphe de coup lourd", tank.telegraph_kind == "slam"
			and tank.telegraph_total == 42
			and tank.telegraph_total == EnemyAlien.TANK_TELEGRAPH_FRAMES)
		_check("résistant : événement télégraphe",
			_has_event_field(tank_controller.enemies.events, "enemy_telegraph",
				"kind", "slam")
			and _has_event_field(tank_controller.enemies.events, "enemy_telegraph",
				"profile", "alien_tank"))
		for _step in range(EnemyAlien.TANK_TELEGRAPH_FRAMES + 4):
			if not tank.is_telegraphing():
				break
			tank_controller.enemies.update(tank_frame)
			tank_frame += 1
		_check("résistant : coup lourd après télégraphe",
			not tank.is_telegraphing() and tank.attack_state
			and tank.last_attack_kind == "slam")
		var cabin_tank := tank_target.module
		var hp_before_tank := cabin_tank.hp
		for _step in range(50):
			if cabin_tank.hp < hp_before_tank and not tank.attack_state:
				break
			tank_controller.enemies.update(tank_frame)
			tank_frame += 1
		var hit_delay_ok := tank.current_delay > 0
		tank.current_delay = 0
		tank._release_slam(0.0)
		var missed_delay_ok := tank.current_delay > 0
		tank.attack_state = false
		_check("résistant : impact lourd, survivant et recharge même ratée",
			cabin_tank.hp < hp_before_tank and tank.alive()
			and not tank.attack_state and hit_delay_ok and missed_delay_ok,
			"PV module %d -> %d" % [hp_before_tank, cabin_tank.hp])

	# 5. À distance : portée 150-280 px, visée télégraphiée 42 images avant tir.
	var ranged_controller := _quiet_controller(30)
	var ranged_target := _cabin_target(ranged_controller)
	if ranged_target != null:
		var middle_settings := ranged_controller.enemies.config.settings_for("middle")
		var reference_middle := ranged_controller.enemies.spawn_alien(
			db.get_profile("alien_middle"), middle_settings,
			ranged_target.position + Vector2(-300, -80))
		var ranged := ranged_controller.enemies.spawn_alien(
			db.get_profile("alien_ranged"), middle_settings,
			ranged_target.position + Vector2(110, 0))
		_check("distance : profil et rôle", ranged != null
			and ranged.profile_id == "alien_ranged" and ranged.role == "ranged")
		_check("distance : portée étendue et fragile", ranged.is_shooter
			and ranged.range >= EnemyAlien.RANGED_MIN_RANGE
			and ranged.range <= EnemyAlien.RANGED_MAX_RANGE
			and ranged.max_hp <= reference_middle.max_hp
			and not ranged.is_kamikaze,
			"portée %.0f PV %d/%d" % [ranged.range, ranged.max_hp,
				reference_middle.max_hp])
		reference_middle.take_damage(999)
		ranged_controller.enemies.post_projectiles(0)
		ranged.target = ranged_target
		ranged.current_delay = 0
		ranged.position = ranged_target.position + Vector2(110, 0)
		ranged.velocity = Vector2.ZERO
		var ranged_frame := 1
		for _step in range(8):
			if ranged.is_telegraphing():
				break
			ranged_controller.enemies.update(ranged_frame)
			ranged_frame += 1
		_check("distance : télégraphe de visée", ranged.telegraph_kind == "shot"
			and ranged.telegraph_total == 42
			and ranged.telegraph_total == EnemyAlien.RANGED_TELEGRAPH_FRAMES)
		_check("distance : événement télégraphe",
			_has_event_field(ranged_controller.enemies.events, "enemy_telegraph",
				"kind", "shot")
			and _has_event_field(ranged_controller.enemies.events, "enemy_telegraph",
				"profile", "alien_ranged"))
		var shots_before := ranged_controller.projectiles.enemy_shots
		for _step in range(8):
			ranged_controller.enemies.update(ranged_frame)
			ranged_frame += 1
		_check("distance : aucun tir pendant le télégraphe",
			ranged.is_telegraphing() and ranged_controller.projectiles.enemy_shots == shots_before)
		for _step in range(EnemyAlien.RANGED_TELEGRAPH_FRAMES + 4):
			if not ranged.is_telegraphing():
				break
			ranged_controller.enemies.update(ranged_frame)
			ranged_frame += 1
		var last_projectile: GameProjectile = null
		if not ranged_controller.projectiles.projectiles.is_empty():
			last_projectile = ranged_controller.projectiles.projectiles[
				ranged_controller.projectiles.projectiles.size() - 1] as GameProjectile
		_check("distance : tir après le télégraphe",
			not ranged.is_telegraphing() and ranged.alive()
			and ranged.last_attack_kind == "shot" and ranged.current_delay > 0
			and ranged_controller.projectiles.enemy_shots == shots_before + 1
			and last_projectile != null and last_projectile.is_enemy
			and _has_event_field(ranged_controller.enemies.events, "enemy_shot",
				"target", ranged_target.module_id))

	# 6. Soutien : soin télégraphié 48 images, 20 % dans 170 px, sans attaque.
	var support_controller := _quiet_controller(30)
	var support_target := _cabin_target(support_controller)
	if support_target != null:
		var support_settings := support_controller.enemies.config.settings_for("middle")
		var reference_support := support_controller.enemies.spawn_alien(
			db.get_profile("alien_middle"), support_settings,
			support_target.position + Vector2(-300, -80))
		var support := support_controller.enemies.spawn_alien(
			db.get_profile("alien_support"), support_settings,
			support_target.position + Vector2(260, 0))
		_check("soutien : profil et rôle", support != null
			and support.profile_id == "alien_support" and support.role == "support")
		_check("soutien : inoffensif et plus résistant",
			support.damage == 0 and not support.is_shooter
			and not support.is_kamikaze
			and support.max_hp == int(ceil(float(reference_support.max_hp) * 1.25))
			and support.range >= EnemyAlien.SUPPORT_STANDOFF + 90.0,
			"PV %d/%d portée %.0f" % [support.max_hp, reference_support.max_hp,
				support.range])
		var ally := support_controller.enemies.spawn_alien(db.get_profile("alien_middle"),
			support_settings, support.position + Vector2(40, 0))
		var far_ally := support_controller.enemies.spawn_alien(db.get_profile("alien_middle"),
			support_settings, support.position + Vector2(420, 0))
		reference_support.take_damage(999)
		support_controller.enemies.post_projectiles(0)
		var support_heal := maxi(1, int(ceil(float(ally.max_hp)
			* EnemyAlien.SUPPORT_HEAL_RATIO)))
		var damaged_hp := maxi(1, ally.max_hp - support_heal)
		ally.hp = damaged_hp
		far_ally.hp = damaged_hp
		support.target = support_target
		support.heal_cooldown = 1
		var support_frame := 1
		for _step in range(10):
			if support.is_telegraphing():
				break
			support_controller.enemies.update(support_frame)
			support_frame += 1
		_check("soutien : télégraphe de soin", support.telegraph_kind == "heal"
			and support.telegraph_total == 48
			and support.telegraph_total == EnemyAlien.SUPPORT_TELEGRAPH_FRAMES)
		_check("soutien : événement télégraphe",
			_has_event_field(support_controller.enemies.events, "enemy_telegraph",
				"kind", "heal")
			and _has_event_field(support_controller.enemies.events, "enemy_telegraph",
				"profile", "alien_support"))
		for _step in range(10):
			support_controller.enemies.update(support_frame)
			support_frame += 1
		_check("soutien : aucun soin pendant le télégraphe",
			support.is_telegraphing() and ally.hp == damaged_hp
			and far_ally.hp == damaged_hp)
		for _step in range(EnemyAlien.SUPPORT_TELEGRAPH_FRAMES + 4):
			if not support.is_telegraphing():
				break
			support_controller.enemies.update(support_frame)
			support_frame += 1
		var expected_ally := mini(ally.max_hp, damaged_hp
			+ maxi(1, int(ceil(float(ally.max_hp) * EnemyAlien.SUPPORT_HEAL_RATIO))))
		_check("soutien : allié proche soigné, allié éloigné intact",
			not support.is_telegraphing() and ally.hp == expected_ally
			and far_ally.hp == damaged_hp and support.last_attack_kind == "heal",
			"proche %d/%d attendu %d, loin %d" % [ally.hp, ally.max_hp,
				expected_ally, far_ally.hp])
		_check("soutien : éclat, recharge et événement de soin",
			support.heal_flash_frames > 0
			and support.heal_cooldown == EnemyAlien.SUPPORT_COOLDOWN
			and _has_event_field(support_controller.enemies.events, "enemy_heal",
				"healed", expected_ally - damaged_hp))
		support.heal_cooldown = 0
		for _step in range(10):
			support_controller.enemies.update(support_frame)
			support_frame += 1
		_check("soutien : pas de pulsation sans allié blessé à portée",
			not support.is_telegraphing() and support.heal_cooldown > 0
			and not support.attack_state)

	# 7. Intégration aux vagues : profils et rôles déterministes, niveau 0 neutre.
	var campaign_a := _quiet_controller(30)
	var campaign_b := _quiet_controller(30)
	for _index in range(6):
		campaign_a.enemies._spawn_wave_unit("middle", 0, -15.0)
		campaign_b.enemies._spawn_wave_unit("middle", 0, -15.0)
	var campaign_profiles: Array = []
	var campaign_roles: Array = []
	var repeated_profiles: Array = []
	for value in campaign_a.enemies.enemies:
		var alien := value as EnemyAlien
		campaign_profiles.append(alien.profile_id)
		campaign_roles.append(alien.role)
	for value in campaign_b.enemies.enemies:
		repeated_profiles.append((value as EnemyAlien).profile_id)
	_check("vagues : ordre des rôles moyens",
		campaign_profiles == ["alien_ranged", "alien_support", "alien_middle",
			"alien_middle", "alien_ranged", "alien_support"], str(campaign_profiles))
	_check("vagues : déterminisme des rôles",
		campaign_profiles == repeated_profiles and campaign_roles == ["ranged", "support",
			"alien", "alien", "ranged", "support"])
	_check("vagues : compteurs de rôles",
		int(campaign_a.enemies.role_spawn_counts["middle"]) == 6
		and int(campaign_a.enemies.role_spawns["ranged"]) == 2
		and int(campaign_a.enemies.role_spawns["support"]) == 2
		and int(campaign_a.enemies.summary().get("roleSpawns", {}).get("ranged", 0)) == 2)
	for _index in range(3):
		campaign_a.enemies._spawn_wave_unit("small", 0, 0.0)
	campaign_a.enemies._spawn_wave_unit("big", 0, -35.0)
	var small_profiles: Array = []
	var big_profiles: Array = []
	for value in campaign_a.enemies.enemies:
		var alien := value as EnemyAlien
		if alien.profile_id.begins_with("alien_fast") or alien.profile_id == "alien_small":
			small_profiles.append(alien.profile_id)
		elif alien.profile_id == "alien_tank" or alien.profile_id == "alien_big":
			big_profiles.append(alien.profile_id)
	_check("vagues : rapide puis grands résistants",
		small_profiles == ["alien_fast", "alien_small", "alien_small"]
		and big_profiles == ["alien_tank"],
		"petits %s grands %s" % [str(small_profiles), str(big_profiles)])
	var neutral_controller := _quiet_controller(0)
	neutral_controller.enemies._spawn_wave_unit("small", 0, 0.0)
	var neutral_alien := neutral_controller.enemies.enemies[0] as EnemyAlien
	_check("vagues : niveau 0 sans rôle", neutral_alien != null
		and neutral_alien.profile_id == "alien_small" and neutral_alien.role == "alien"
		and int(neutral_controller.enemies.role_spawns["fast"]) == 0)
	_end()


func _test_role_behaviors_phase3() -> void:
	_start("renforts des rôles : fureur, ciblage, surcharge, exposition")
	# 1. Fureur : rapide, résistant et tireur accélèrent sous 50 % des PV.
	var tank_controller := _quiet_controller(30)
	var tank_target := _cabin_target(tank_controller)
	if tank_target != null:
		var big_settings := tank_controller.enemies.config.settings_for("big")
		var tank := tank_controller.enemies.spawn_alien(db.get_profile("alien_tank"),
			big_settings, tank_target.position + Vector2(120, 0))
		var reference_big := tank_controller.enemies.spawn_alien(
			db.get_profile("alien_big"), big_settings,
			tank_target.position + Vector2(-300, -80))
		tank.hp = maxi(1, int(tank.max_hp / 2))
		var speed_before := tank.speed
		var cooldown_before := tank._cooldown_frames()
		tank_controller.enemies.update(1)
		_check("fureur : déclenchée sous 50 % des PV",
			tank.enraged and tank.speed > speed_before
			and is_equal_approx(tank.speed, speed_before * EnemyAlien.ENRAGE_SPEED_SCALE)
			and is_equal_approx(tank.cadence_scale, EnemyAlien.ENRAGE_ATTACK_SCALE)
			and tank._cooldown_frames() < cooldown_before
			and tank._cooldown_frames() == maxi(1, int(ceil(float(tank.delay) / EnemyAlien.ENRAGE_ATTACK_SCALE)))
			and _has_event_field(tank_controller.enemies.events, "enemy_enraged",
				"role", "tank"),
			"vitesse %.3f -> %.3f, recharge %d -> %d" % [speed_before,
				tank.speed, cooldown_before, tank._cooldown_frames()])
		_check("fureur : blindage 20 % conservé",
			absf(tank.damage_reduction - EnemyAlien.TANK_ARMOR) < 0.001)
		reference_big.take_damage(999)
		tank_controller.enemies.post_projectiles(0)
	# 2. Tireur : préfère la cible la plus éloignée encore à portée.
	var far_state := ShipState.new(catalog)
	var first_ok := far_state.add_module(0, 1, "ship", Vector2i(1, 2)) != null
	var second_ok := far_state.add_module(0, 1, "ship", Vector2i(6, 2)) != null
	_check("distance : vaisseau à deux modules", first_ok and second_ok,
		far_state.error)
	if first_ok and second_ok:
		var ranged_controller := _controller(30, far_state)
		ranged_controller.enemies.waves.local_waves.clear()
		ranged_controller.enemies.waves.global_wave["trigger"] = 1000000000.0
		var module_targets := ranged_controller.enemies.module_targets
		var aimed_at := (module_targets[0] as ShipModuleTarget).position + Vector2(0, -150)
		var ranged := ranged_controller.enemies.spawn_alien(
			db.get_profile("alien_ranged"),
			ranged_controller.enemies.config.settings_for("middle"), aimed_at)
		ranged.range = 320.0
		ranged.current_delay = 9999
		ranged.target = null
		var farthest: ShipModuleTarget = null
		var farthest_distance := -1.0
		for value in module_targets:
			var candidate := value as ShipModuleTarget
			if candidate == null or not candidate.is_targetable():
				continue
			var distance := aimed_at.distance_to(candidate.position)
			if distance > farthest_distance:
				farthest_distance = distance
				farthest = candidate
		ranged_controller.enemies.update(1)
		_check("distance : cible la plus éloignée à portée",
			ranged.target != null and ranged.target == farthest
				and farthest_distance > 250.0 and farthest_distance < 300.0,
			"cible=%s attendue=%s distance=%.1f" % [
				str(ranged.target.id if ranged.target != null else ""),
				str(farthest.id if farthest != null else ""), farthest_distance])
		var side_before := ranged._orbit_side()
		ranged._release_shot({}, 0.0, ranged.target)
		_check("distance : tir compté et côté de contournement inversé",
			ranged.shots_fired == 1 and int(ranged.to_dict().get("shotsFired", 0)) == 1
				and ranged.last_attack_kind == "shot"
				and ranged._orbit_side() == -side_before
				and ranged.current_delay == ranged._cooldown_frames(),
			"tirs=%d côté=%.0f->%.0f recharge=%d" % [ranged.shots_fired,
				side_before, ranged._orbit_side(), ranged.current_delay])
	# 3. Soutien : les alliés soignés reçoivent une surcharge de 90 images.
	var support_controller := _quiet_controller(30)
	var support_target := _cabin_target(support_controller)
	if support_target != null:
		var support_settings := support_controller.enemies.config.settings_for("middle")
		var support := support_controller.enemies.spawn_alien(
			db.get_profile("alien_support"), support_settings,
			support_target.position + Vector2(260, 0))
		var ally := support_controller.enemies.spawn_alien(
			db.get_profile("alien_middle"), support_settings,
			support.position + Vector2(40, 0))
		ally.hp = maxi(1, ally.max_hp - 4)
		var ally_speed := ally.speed
		var ally_cooldown := ally._cooldown_frames()
		support.target = support_target
		support.heal_cooldown = 1
		var support_frame := 1
		for _step in range(EnemyAlien.SUPPORT_TELEGRAPH_FRAMES + 12):
			if support.last_attack_kind == "heal":
				break
			support_controller.enemies.update(support_frame)
			support_frame += 1
		_check("surcharge : allié soigné accéléré",
			ally.overcharge_frames > 0 and ally.speed > ally_speed
				and is_equal_approx(ally.speed, ally_speed * EnemyAlien.OVERCHARGE_SCALE)
				and is_equal_approx(ally.cadence_scale, EnemyAlien.OVERCHARGE_SCALE)
				and ally._cooldown_frames() < ally_cooldown
				and _has_event_field(support_controller.enemies.events, "enemy_heal",
					"overcharged", 1),
			"surcharge=%d vitesse %.3f -> %.3f, recharge %d -> %d" % [
				ally.overcharge_frames, ally_speed, ally.speed,
				ally_cooldown, ally._cooldown_frames()])
		for _step in range(EnemyAlien.OVERCHARGE_FRAMES + 4):
			support_controller.enemies.update(support_frame)
			support_frame += 1
		_check("surcharge : expire et rend la vitesse d'origine",
			ally.overcharge_frames == 0 and is_equal_approx(ally.speed, ally_speed)
				and is_equal_approx(ally.cadence_scale, 1.0)
				and ally.overcharge_total == 0
				and ally._cooldown_frames() == ally_cooldown,
			"vitesse %.4f attendue %.4f, cadence %.4f" % [ally.speed, ally_speed,
				ally.cadence_scale])
	# 4. Rapide : une ruée manquée laisse une récupération exposée (+25 %).
	var fast_controller := _quiet_controller(1)
	var fast_target := _cabin_target(fast_controller)
	if fast_target != null:
		var fast_settings := fast_controller.enemies.config.settings_for("small")
		var fast := fast_controller.enemies.spawn_alien(db.get_profile("alien_fast"),
			fast_settings, fast_target.position + Vector2(-400, 0))
		fast.max_hp = 40
		fast.hp = 40
		fast.target = fast_target
		fast.current_delay = 9999
		fast._release_dash(PI)
		for step in range(EnemyAlien.FAST_DASH_FRAMES + 2):
			fast_controller.enemies.update(step + 1)
		var exposed := fast.is_exposed()
		var applied := fast.take_damage(10)
		_check("rapide : ruée manquée exposée et dégâts accrus",
			exposed and fast.recovery_frames > 0 and applied == 13
				and fast.hp == 27 and bool(fast.to_dict().get("exposed", false)),
			"exposé=%s récup=%d appliqué=%d PV=%d" % [str(exposed),
				fast.recovery_frames, applied, fast.hp])
	# 5. Rapide : zigzag alterné selon la parité de spawn avant la ruée.
	var zig_controller := _quiet_controller(1)
	var zig_target := _cabin_target(zig_controller)
	if zig_target != null:
		var zig_settings := zig_controller.enemies.config.settings_for("small")
		var zig_a := zig_controller.enemies.spawn_alien(db.get_profile("alien_fast"),
			zig_settings, zig_target.position + Vector2(-400, 0))
		var zig_b := zig_controller.enemies.spawn_alien(db.get_profile("alien_fast"),
			zig_settings, zig_target.position + Vector2(-400, 0))
		zig_a.spawn_frame = 0
		zig_b.spawn_frame = 1
		for zig in [zig_a, zig_b]:
			zig.velocity = Vector2.ZERO
			zig.rotation = 0.0
			zig.target = zig_target
			zig.current_delay = 9999
		var zig_context := zig_controller.enemies._context(1)
		zig_a.update_logic(zig_context)
		zig_b.update_logic(zig_context)
		_check("rapide : zigzag latéral alterné",
			zig_a.velocity.y > 0.01 and zig_b.velocity.y < -0.01,
			"vitesses latérales %.3f / %.3f" % [zig_a.velocity.y, zig_b.velocity.y])
	_end()


func _quiet_controller(level_x: int) -> GameController:
	var controller := _controller(level_x)
	controller.enemies.waves.local_waves.clear()
	controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	for value in controller.enemies.spies.duplicate():
		var spy := value as EnemySpy
		if spy != null:
			spy.take_damage(spy.hp)
	controller.enemies.post_projectiles(0)
	return controller


func _cabin_target(controller: GameController) -> ShipModuleTarget:
	var cabin := controller.ship.first_cabin()
	if cabin == null:
		return null
	return _module_target(controller, cabin)


func _has_event_field(events: Array, event_type: String, field: String,
		expected: Variant) -> bool:
	for value in events:
		if not value is Dictionary:
			continue
		var entry := value as Dictionary
		if str(entry.get("type", "")) != event_type:
			continue
		var actual: Variant = entry.get(field, null)
		if typeof(actual) == typeof(expected) and actual == expected:
			return true
		if str(actual) == str(expected) and typeof(expected) == TYPE_STRING:
			return true
	return false


func _test_spy() -> void:
	_start("espion alien")
	var controller := _controller(0)
	var spy := controller.enemies.spawn_spy(controller.ship.position + Vector2(80, 0))
	_check("espion créé", spy != null)
	_check("PV espion", spy.hp == 5)
	_check("phase initiale", spy.phase == 0)
	var context := controller.enemies._context(controller.state.time_frames)
	context["frame"] = 6
	context["camera"] = controller.camera
	spy.update_logic(context)
	_check("cible détectée", spy.target != null)
	if spy.target == null:
		spy.target = controller.enemies.module_targets[0]
	_check("phase approche", spy.phase == 1)
	for _index in range(40):
		spy.update_logic(context)
	_check("accroché", spy.phase == 2, str(spy.phase))
	_check("module ralenti", spy.target.module.delay >= 200)
	_check("événement d'accroche", _has_event(controller.enemies.events, "spy_attached"))
	var attached_target := spy.target
	for _index in range(2500):
		spy.update_logic(context)
		if spy.dead or spy.target == null:
			break
	_check("dégâts ou mort de l'espion", spy.dead or attached_target.module.hp < 22)
	spy.take_damage(spy.hp)
	controller.enemies.post_projectiles(controller.state.time_frames)
	_check("espion retiré", not controller.enemies.spies.has(spy))
	_check("trois explosions", controller.projectiles.effects.size() >= 3)
	_end()


func _test_boss_structure() -> void:
	_start("base-boss et phases")
	var controller := _controller(0)
	_check("cœur présent", controller.objective != null)
	_check("cœur initialement dormant", controller.enemies.boss.phase == 0)
	_check("parties non ciblables", not controller.objective.is_targetable())
	var part_count_zero := controller.enemies.boss.parts.size()
	_check("niveau 0 sans partie", part_count_zero == 0, str(part_count_zero))
	controller.debug_activate_boss()
	_check("phase active", controller.enemies.boss.phase == 2)
	_check("cœur ciblable", controller.objective.is_targetable())
	_check("caméra verrouillée", bool(controller.enemies.camera_lock().get("locked", false)))
	_check("deux faisceaux p2", controller.enemies.boss.beams.size() == 2,
		str(controller.enemies.boss.beams.size()))
	# Les faisceaux oscillent lentement autour du cœur (timelines ~177 frames)
	# au lieu de tourner en continu : un pas d'angle reste faible et borné.
	var sway_boss := controller.enemies.boss
	var sway_max_step := 0.0
	var sway_min := INF
	var sway_max := -INF
	var sway_travel := 0.0
	for _step in range(60):
		var before_angles: Array = []
		for value in sway_boss.beams:
			before_angles.append(float((value as Dictionary).get("orbitAngle", 0.0)))
		sway_boss._update_beams(0)
		for index in range(sway_boss.beams.size()):
			var entry := sway_boss.beams[index] as Dictionary
			var before := float(before_angles[index])
			var after := float(entry.get("orbitAngle", 0.0))
			var step_angle := absf(after - before)
			sway_max_step = maxf(sway_max_step, step_angle)
			sway_min = minf(sway_min, after)
			sway_max = maxf(sway_max, after)
			sway_travel += step_angle
	_check("faisceaux : oscillation lente des émetteurs",
		sway_max_step > 0.0 and sway_max_step <= 0.03 \
			and sway_travel >= 0.1 and (sway_max - sway_min) < PI,
		"pas=%.4f course=%.3f" % [sway_max_step, sway_max - sway_min])
	_check("aucun rayon niveau 0", controller.enemies.boss.rays.is_empty())
	var target: Vector2 = controller.enemies.camera_lock().get("target", Vector2.ZERO)
	var expected := controller.objective.position - Vector2(375, 40)
	_check("cadrage cœur", target.is_equal_approx(expected), str(target))
	# La barre de vie doit rester dans l'écran malgré le cadrage du cœur à 40 px
	# du haut : elle est dessinée sous le sprite.
	var stage := Rect2(Vector2.ZERO, Vector2(820, 480))
	var bar := GameView.boss_bar_rect(Vector2(375, 40))
	_check("barre de vie du boss à l'écran", stage.encloses(bar), str(bar))
	_check("barre de vie sous le cœur", bar.position.y > 40.0, str(bar))
	# Niveau 30 : parties, tourelles et œufs.
	var high := _controller(30)
	_check("base niveau 30 peuplée", high.enemies.boss.parts.size() >= 1,
		str(high.enemies.boss.parts.size()))
	for value in high.enemies.boss.parts:
		var part := value as BossPart
		_check("partie dormante " + part.profile_id, not part.is_targetable())
	_check("parties dormantes non ciblables",
		high.enemies.boss.active_part_count() == 0)
	high.debug_activate_boss()
	_check("parties activées", high.enemies.boss.active_part_count() > 0)
	for value in high.enemies.boss.parts:
		var part := value as BossPart
		_check("PV partie niveau", part.max_hp >= int(part.to_dict().get("maxHp", 1)))
		var applied := part.take_damage(1)
		_check("dégâts partie " + part.profile_id, applied == 1)
		break
	# Verrou de vague : le cœur n'est pas encore une cible.
	var gated := _controller(1)
	gated.enemies.waves.camera_lock_frames = 1
	gated.objective.activated = true
	gated.objective.active = true
	gated.enemies.boss.update(1, gated.enemies._context(1))
	_check("activation retardée par verrou", gated.enemies.boss.phase == 0)
	_check("cœur non ciblable sous verrou", not gated.objective.is_targetable())
	gated.enemies.waves.camera_lock_frames = 0
	gated.enemies.boss.update(2, gated.enemies._context(2))
	_check("activation après verrou", gated.enemies.boss.phase == 2)
	_check("fin de combat", gated.enemies.boss.phase_name() == "active")
	_end()


func _test_boss_phases_and_rewards() -> void:
	_start("paliers du boss, télégraphes, vulnérabilité et récompense")
	# 1. Configuration des paliers et transitions par les PV du cœur.
	var phase_controller := _quiet_controller(30)
	var phase_boss := phase_controller.enemies.boss
	_check("boss : trois paliers et assaut initial",
		phase_boss.combat_stage == 1 and phase_boss.stage_reached == 1
			and phase_boss.stage_plans().size() == 3
			and phase_boss.stage_name() == "assaut")
	_check("boss : récompense de base configurée",
		phase_boss.reward_base() > 0
			and phase_boss.reward_base() == int(phase_boss.plan.get("rewardBonus", 0))
			and phase_boss.phase_reward() == 0
			and phase_boss.claim_reward() == 0)
	phase_controller.debug_activate_boss()
	phase_controller.objective.hp = 16
	phase_boss.update(2, phase_controller.enemies._context(2))
	_check("boss : palier 2 sous 66 % des PV",
		phase_boss.combat_stage == 2 and phase_boss.stage_reached == 2
			and phase_boss.stage_name() == "pression"
			and _has_event_field(phase_boss.attack_events, "boss_phase_changed", "to", 2)
			and phase_boss.strike_cooldown <= BossController.STAGE_CHANGE_STRIKE_DELAY,
		"palier=%d nom=%s" % [phase_boss.combat_stage, phase_boss.stage_name()])
	phase_controller.objective.hp = 8
	phase_boss.update(3, phase_controller.enemies._context(3))
	_check("boss : palier 3 sous 33 % des PV",
		phase_boss.combat_stage == 3 and phase_boss.stage_reached == 3
			and phase_boss.stage_name() == "dernier_souffle"
			and _has_event_field(phase_boss.attack_events, "boss_phase_changed", "to", 3)
			and phase_boss.phase_reward() == 2,
		"palier=%d nom=%s" % [phase_boss.combat_stage, phase_boss.stage_name()])
	# 2. Attaque de zone télégraphiée, impact, vulnérabilité et reprise.
	var strike_controller := _quiet_controller(30)
	strike_controller.debug_activate_boss()
	var strike_boss := strike_controller.enemies.boss
	strike_boss.parts.clear()
	strike_boss.rays.clear()
	strike_boss.rays.append({
		"start": strike_boss.heart.position + Vector2(-105.0, 40.0),
		"angle": PI / 2.0, "delay": 30, "cw": 0.0, "firing": false,
		"length": 440.0, "dark": false, "paused": false,
	})
	strike_boss.taker.clear()
	for value in strike_boss.beams:
		(value as Dictionary)["damageDelay"] = 999999
	strike_boss.strike_cooldown = 0
	var frame := 100
	strike_boss.update(frame, strike_controller.enemies._context(frame))
	_check("zone : un télégraphe d'orbe annoncé",
		strike_boss.strikes.size() == 1
			and _has_event_field(strike_boss.attack_events, "boss_strike_telegraph",
				"kind", "orbe")
			and _has_event_field(strike_boss.attack_events, "boss_strike_telegraph",
				"frames", 54))
	if strike_boss.strikes.size() == 1:
		var strike := strike_boss.strikes[0] as Dictionary
		var target_id := str(strike.get("target", ""))
		var struck_target: ShipModuleTarget = null
		for value in strike_controller.enemies.module_targets:
			var candidate := value as ShipModuleTarget
			if candidate != null and candidate.module_id == target_id:
				struck_target = candidate
				break
		var struck_hp := struck_target.module.hp if struck_target != null else 0
		_check("zone : télégraphe lisible, immobile et sans dégât",
			struck_target != null and str(strike.get("state", "")) == "telegraph"
				and int(strike.get("telegraph_total", 0)) == 54
				and int(strike.get("telegraph_frames", 0)) == 54
				and absf(float(strike.get("radius", 0.0)) - 64.0) < 0.01
				and (strike.get("center", Vector2.ZERO) as Vector2).distance_to(struck_target.position) < 0.01,
			"cible=%s rayon=%.1f" % [target_id, float(strike.get("radius", 0.0))])
		var view := GameView.new()
		view.controller = strike_controller
		var telegraphs := view.boss_strike_telegraphs()
		_check("zone : télégraphe rendu pour l'écran",
			telegraphs.size() == 1
				and str((telegraphs[0] as Dictionary).get("kind", "")) == "orbe"
				and absf(float((telegraphs[0] as Dictionary).get("radius", 0.0)) - 64.0) < 0.01
				and float((telegraphs[0] as Dictionary).get("progress", -1.0)) >= 0.0,
			str(telegraphs))
		view.free()
		for _step in range(10):
			frame += 1
			strike_boss.update(frame, strike_controller.enemies._context(frame))
		_check("zone : aucun dégât pendant le télégraphe",
			str(strike.get("state", "")) == "telegraph"
				and int(strike.get("telegraph_frames", 0)) > 0
				and struck_hp > 0 and struck_target.module.hp == struck_hp)
		for _step in range(60):
			if str(strike.get("state", "")) != "telegraph":
				break
			frame += 1
			strike_boss.update(frame, strike_controller.enemies._context(frame))
		var resolved_hits := -1
		for value in strike_boss.attack_events:
			var event_entry := value as Dictionary
			if event_entry != null and str(event_entry.get("type", "")) == "boss_strike_resolved":
				resolved_hits = int(event_entry.get("hits", -1))
		_check("zone : impact télégraphié sur le module",
			str(strike.get("state", "")) == "impact"
				and struck_target.module.hp == struck_hp - int(strike.get("damage", 0))
				and _has_event_field(strike_boss.attack_events, "boss_strike_hit",
					"target", target_id)
				and resolved_hits >= 1,
			"PV module %d -> %d, dégâts=%d, touches=%d" % [struck_hp,
				struck_target.module.hp, int(strike.get("damage", 0)), resolved_hits])
		# Fenêtre de vulnérabilité : cœur exposé, faisceaux et parties en pause.
		var part := BossPart.new()
		part.setup_part(db.get_profile("lair_shoot"),
			strike_boss.heart.position + Vector2(60, 0), 30)
		part.activate()
		part.current_attack_delay = 0
		strike_boss.parts.append(part)
		var heart_hp := strike_controller.objective.hp
		var heart_applied := strike_controller.objective.take_damage(4)
		_check("vulnérabilité : cœur exposé et dégâts accrus",
			strike_boss.is_vulnerable() and heart_applied == 6
				and strike_controller.objective.hp == heart_hp - 6
				and is_equal_approx(strike_controller.objective.damage_taken_scale, 1.5)
				and _has_event_field(strike_boss.attack_events, "boss_vulnerable",
					"frames", 120),
			"appliqué=%d échelle=%.2f" % [heart_applied,
				strike_controller.objective.damage_taken_scale])
		var probe_beam := strike_boss.beams[0] as Dictionary
		var probe_ray := strike_boss.rays[0] as Dictionary
		var beam_phase_before := float(probe_beam.get("phase", 0.0))
		var beam_delay_before := int(probe_beam.get("damageDelay", 0))
		var ray_delay_before := int(probe_ray.get("delay", 0))
		var ray_cw_before := float(probe_ray.get("cw", 0.0))
		frame += 1
		strike_boss.update(frame, strike_controller.enemies._context(frame))
		_check("vulnérabilité : faisceaux, rayons et parties figés",
			bool(probe_beam.get("paused", false))
				and bool(probe_ray.get("paused", false))
				and absf(float(probe_beam.get("phase", 0.0)) - beam_phase_before) < 0.0001
				and int(probe_beam.get("damageDelay", 0)) == beam_delay_before
				and int(probe_ray.get("delay", 0)) == ray_delay_before
				and absf(float(probe_ray.get("cw", 0.0)) - ray_cw_before) < 0.0001
				and part.current_attack_delay == 0
				and not _has_event(strike_boss.attack_events, "lair_shot"),
			"pause faisceau=%s rayon=%s délai partie=%d" % [
				str(probe_beam.get("paused", false)),
				str(probe_ray.get("paused", false)), part.current_attack_delay])
		for _step in range(121):
			frame += 1
			strike_boss.update(frame, strike_controller.enemies._context(frame))
		_check("vulnérabilité : fin, reprise des armes et échelle rendue",
			not strike_boss.is_vulnerable()
				and is_equal_approx(strike_controller.objective.damage_taken_scale, 1.0)
				and _has_event(strike_boss.attack_events, "boss_vulnerable_end")
				and not bool(probe_beam.get("paused", true))
				and not bool(probe_ray.get("paused", true))
				and strike_boss.strikes.is_empty(),
			"vulnérable=%s échelle=%.2f" % [str(strike_boss.is_vulnerable()),
				strike_controller.objective.damage_taken_scale])
	# 3. Récompense adaptée : base + un palier par phase franchie.
	var reward_controller := _quiet_controller(30)
	var reward_boss := reward_controller.enemies.boss
	var base_reward := reward_controller.state.reward_crystals
	var expected_base := reward_boss.reward_base()
	reward_controller.debug_activate_boss()
	reward_boss.beams.clear()
	reward_boss.parts.clear()
	reward_boss.rays.clear()
	reward_boss.taker.clear()
	reward_controller.objective.hp = 16
	reward_boss.update(1, reward_controller.enemies._context(1))
	reward_controller.objective.hp = 8
	reward_boss.update(2, reward_controller.enemies._context(2))
	reward_controller.objective.take_damage(100)
	reward_controller.step()
	_check("récompense : base et bonus des trois paliers",
		reward_controller.state.phase == GameState.Phase.WON
			and reward_boss.stage_reached == 3
			and reward_controller.state.boss_stage_reached == 3
			and reward_controller.state.boss_reward_base == expected_base
			and reward_controller.state.boss_stage_bonus == 2
			and reward_controller.state.boss_reward_bonus == expected_base + 2
			and reward_controller.state.reward_crystals == base_reward + expected_base + 2
			and reward_controller.state.boss_reward_recorded
			and reward_boss.claim_reward() == 0,
		"récompense %d -> %d (base %d + %d)" % [base_reward,
			reward_controller.state.reward_crystals, expected_base,
			reward_controller.state.boss_stage_bonus])
	var second_record := reward_controller.state.record_boss_reward(expected_base, 2, 3)
	_check("récompense : crédit unique même après victoire",
		second_record == 0
			and reward_controller.state.reward_crystals == base_reward + expected_base + 2,
		"second crédit=%d" % second_record)
	var summary := reward_boss.summary()
	_check("boss : résumé complet des paliers et de la récompense",
		int(summary.get("combatStage", 0)) == 3
			and int(summary.get("stageReached", 0)) == 3
			and int(summary.get("stageCount", 0)) == 3
			and int(summary.get("rewardBonus", 0)) == expected_base + 2
			and summary.has("vulnerabilityFrames") and summary.has("strikes"))
	# Victoire directe sans traverser de palier : bonus de base seul.
	var direct_controller := _quiet_controller(30)
	var direct_boss := direct_controller.enemies.boss
	var direct_reward := direct_controller.state.reward_crystals
	var direct_base := direct_boss.reward_base()
	direct_controller.debug_activate_boss()
	direct_controller.objective.take_damage(100)
	direct_controller.step()
	_check("récompense : victoire directe, bonus de base seul",
		direct_controller.state.boss_stage_reached == 1
			and direct_controller.state.boss_stage_bonus == 0
			and direct_controller.state.boss_reward_bonus == direct_base
			and direct_controller.state.reward_crystals == direct_reward + direct_base)
	_end()


func _test_boss_stage_cycles() -> void:
	_start("paliers 2 et 3 du boss : vagues, vulnérabilité et reprise")
	for target_stage in [2, 3]:
		var target_stage_value: int = int(target_stage)
		var spec: Dictionary = EnemyLevelConfig.BOSS_STAGES[target_stage_value - 1] as Dictionary
		var cycle_controller := _quiet_controller(30)
		var cycle_boss := cycle_controller.enemies.boss
		cycle_controller.debug_activate_boss()
		cycle_boss.parts.clear()
		cycle_boss.rays.clear()
		cycle_boss.taker.clear()
		for value in cycle_boss.beams:
			(value as Dictionary)["damageDelay"] = 999999
		var max_hp := maxi(1, cycle_controller.objective.max_hp)
		cycle_controller.objective.hp = maxi(1, int(floor(float(max_hp) * 0.60)))
		cycle_boss.update(1, cycle_controller.enemies._context(1))
		if target_stage_value == 3:
			cycle_controller.objective.hp = maxi(1, int(floor(float(max_hp) * 0.25)))
			cycle_boss.update(2, cycle_controller.enemies._context(2))
		cycle_boss.strike_cooldown = 0
		var launch_frame: int = 10 + target_stage_value
		cycle_boss.update(launch_frame, cycle_controller.enemies._context(launch_frame))
		var expected_count := int(spec.get("strikeCount", 1))
		var kinds_ok := cycle_boss.strikes.size() == expected_count
		for value in cycle_boss.strikes:
			var strike := value as Dictionary
			if str(strike.get("kind", "")) != str(spec.get("kind", "")) \
					or int(strike.get("telegraph_total", 0)) != int(spec.get("telegraphFrames", 0)) \
					or absf(float(strike.get("radius", 0.0)) - float(spec.get("strikeRadius", 0.0))) > 0.01:
				kinds_ok = false
		_check("palier %d : %d zones %s télégraphiées %d images" % [target_stage_value,
			expected_count, str(spec.get("kind", "")), int(spec.get("telegraphFrames", 0))],
			cycle_boss.combat_stage == target_stage_value and kinds_ok
				and _has_event_field(cycle_boss.attack_events, "boss_strike_telegraph",
					"stage", target_stage_value)
				and _has_event_field(cycle_boss.attack_events, "boss_strike_telegraph",
					"frames", int(spec.get("telegraphFrames", 0))),
			"palier=%d zones=%d" % [cycle_boss.combat_stage, cycle_boss.strikes.size()])
		var frame: int = launch_frame + 1
		var guard := 0
		while not cycle_boss.is_vulnerable() and guard < 80:
			cycle_boss.update(frame, cycle_controller.enemies._context(frame))
			frame += 1
			guard += 1
		var expected_frames := int(spec.get("vulnerabilityFrames", 0))
		var expected_bonus := float(spec.get("vulnerabilityBonus", 0.0))
		var heart_before := cycle_controller.objective.hp
		var probe_damage := 4 if target_stage_value == 2 else 2
		var heart_applied := cycle_controller.objective.take_damage(probe_damage)
		var expected_applied := int(round(float(probe_damage) * (1.0 + expected_bonus)))
		_check("palier %d : vulnérabilité %d images, cœur +%.0f %%" % [target_stage_value,
			expected_frames, expected_bonus * 100.0],
			cycle_boss.is_vulnerable()
				and cycle_boss.vulnerability_total == expected_frames
				and absf(cycle_boss.vulnerability_bonus - expected_bonus) < 0.001
				and is_equal_approx(cycle_controller.objective.damage_taken_scale, 1.0 + expected_bonus)
				and heart_applied == expected_applied
				and cycle_controller.objective.hp == heart_before - expected_applied
				and _has_event_field(cycle_boss.attack_events, "boss_vulnerable",
					"frames", expected_frames),
			"vulnérable=%s durée=%d bonus=%.2f appliqué=%d/%d" % [
				str(cycle_boss.is_vulnerable()), cycle_boss.vulnerability_total,
				cycle_boss.vulnerability_bonus, heart_applied, expected_applied])
		var end_guard := 0
		while cycle_boss.is_vulnerable() and end_guard < 130:
			cycle_boss.update(frame, cycle_controller.enemies._context(frame))
			frame += 1
			end_guard += 1
		_check("palier %d : fin de vulnérabilité et reprise" % target_stage_value,
			not cycle_boss.is_vulnerable()
				and is_equal_approx(cycle_controller.objective.damage_taken_scale, 1.0)
				and _has_event_field(cycle_boss.attack_events, "boss_vulnerable_end",
					"stage", target_stage_value)
				and cycle_boss.strike_cooldown > 0
				and cycle_boss.strike_cooldown <= int(spec.get("cooldown", 0)),
			"vulnérable=%s échelle=%.2f recharge=%d" % [
				str(cycle_boss.is_vulnerable()),
				cycle_controller.objective.damage_taken_scale, cycle_boss.strike_cooldown])
	_end()


func _test_boss_attacks() -> void:
	_start("attaques de la base")
	# Tourelle : projectile vers un module.
	var shooter_controller := _controller(0)
	shooter_controller.debug_place_ship(shooter_controller.objective.position + Vector2(0, 160))
	for value in shooter_controller.enemies.module_targets:
		(value as ShipModuleTarget).sync()
	shooter_controller.debug_activate_boss()
	var part := BossPart.new()
	var profile := db.get_profile("lair_shoot")
	part.setup_part(profile, shooter_controller.objective.position + Vector2(40, 0), 0)
	part.activate()
	part.current_attack_delay = 0
	shooter_controller.enemies.boss.parts.append(part)
	var shots_before := shooter_controller.projectiles.enemy_shots
	var shoot_context := shooter_controller.enemies._context(1)
	shooter_controller.enemies.boss.update(1, shoot_context)
	_check("tourelle tire", shooter_controller.projectiles.enemy_shots > shots_before)
	_check("événement tir de base", _has_event(shooter_controller.enemies.boss.attack_events, "lair_shot"))
	# Œuf : apparition d'un petit alien.
	var egg := BossPart.new()
	egg.setup_part(db.get_profile("lair_egg"), shooter_controller.objective.position + Vector2(-40, 0), 0)
	egg.activate()
	egg.current_attack_delay = 0
	shooter_controller.enemies.boss.parts.append(egg)
	var population_before := shooter_controller.enemies.enemies.size()
	shooter_controller.enemies.boss.update(2, shooter_controller.enemies._context(2))
	_check("œuf pond", shooter_controller.enemies.enemies.size() > population_before
		or _has_event(shooter_controller.enemies.events, "egg_spawned"))
	# Faisceau : le laser visible blesse le module traversé, même loin de
	# l'émetteur (le faisceau mesure 290 px).
	var beam_controller := _controller(0)
	beam_controller.debug_activate_boss()
	var boss := beam_controller.enemies.boss
	var beam := boss.beams[0] as Dictionary
	while boss.beams.size() > 1:
		boss.beams.remove_at(1)
	# Axe vertical déterministe : émetteur sous le cœur, faisceau vers le bas.
	beam["baseAngle"] = PI / 2.0
	beam["swing"] = 0.0
	beam["phase"] = 0.0
	beam["speed"] = 0.0
	boss._update_beams(0)
	var mount_now: Vector2 = beam.get("mount", Vector2.ZERO)
	var beam_end: Vector2 = beam.get("end", mount_now)
	_check("faisceau vertical de 290 px",
		absf(beam_end.x - mount_now.x) < 0.5 \
			and absf(beam_end.y - mount_now.y - BossController.BEAM_LENGTH) < 0.5,
		"%s -> %s" % [mount_now, beam_end])
	# Module placé à 180 px de l'émetteur, hors du cercle 30 px.
	var module_target := beam_controller.enemies.module_targets[0] as ShipModuleTarget
	_place_module(beam_controller, module_target.module, mount_now + Vector2(0, 180))
	var distant_distance := module_target.position.distance_to(mount_now)
	var module_hp := module_target.module.hp
	# Grâce à l'apparition : le faisceau ne blesse pas encore.
	boss.update(1, beam_controller.enemies._context(1))
	_check("faisceau : aucune blessure pendant la grâce d'apparition",
		module_target.module.hp == module_hp and int(beam.get("damageDelay", 0)) > 0,
		"pv=%d délai=%d" % [module_target.module.hp, int(beam.get("damageDelay", 0))])
	beam["damageDelay"] = 0
	boss.update(2, beam_controller.enemies._context(2))
	_check("faisceau blesse un module loin de l'émetteur",
		module_target.module.hp < module_hp,
		"%d -> %d (distance %.0f)" % [module_hp, module_target.module.hp, distant_distance])
	_check("délai faisceau",
		int(beam.get("damageDelay", 0)) == BossController.BEAM_HIT_COOLDOWN,
		str(beam.get("damageDelay", 0)))
	# Un seul module par impact : le premier le long du faisceau.
	var first_target := module_target
	var other_hp := {}
	for value in beam_controller.enemies.module_targets:
		var other := value as ShipModuleTarget
		if other != null and other != first_target:
			other_hp[other.module_id] = other.module.hp
	var contact_hp := first_target.module.hp
	var contact_events := _event_count(boss.attack_events, "beam_hit",
		first_target.module_id)
	_check("faisceau : un seul événement par impact", contact_events == 1,
		str(contact_events))
	var cooled := true
	for step in range(BossController.BEAM_HIT_COOLDOWN - 2):
		boss.update(3 + step, beam_controller.enemies._context(3 + step))
		if first_target.module.hp != contact_hp:
			cooled = false
	var others_intact := true
	for value in beam_controller.enemies.module_targets:
		var other := value as ShipModuleTarget
		if other != null and other != first_target \
				and other.module.hp != int(other_hp.get(other.module_id, -1)):
			others_intact = false
	_check("faisceau : un seul module par impact", others_intact)
	_check("faisceau : recharge avant un nouvel impact",
		cooled and first_target.module.hp == contact_hp,
		"pv=%d" % first_target.module.hp)
	# Après la recharge (36 frames), un module toujours dans le faisceau est
	# touché de nouveau, avec un seul nouvel événement.
	var rehit_start := 3 + (BossController.BEAM_HIT_COOLDOWN - 2)
	for step in range(4):
		boss.update(rehit_start + step,
			beam_controller.enemies._context(rehit_start + step))
	var rehit_events := _event_count(boss.attack_events, "beam_hit",
		first_target.module_id)
	_check("faisceau : nouvel impact après recharge",
		first_target.module.hp < contact_hp and rehit_events == contact_events + 1,
		"%d -> %d, événements %d -> %d" % [contact_hp, first_target.module.hp,
			contact_events, rehit_events])
	# Hors de l'axe ou au-delà de la portée : aucun dégât.
	var after_rehit_hp := first_target.module.hp
	beam["damageDelay"] = 0
	boss.beam_target_cooldowns.clear()
	_place_module(beam_controller, first_target.module, mount_now + Vector2(80, 100))
	boss.update(80, beam_controller.enemies._context(80))
	var off_axis_hp := first_target.module.hp
	beam["damageDelay"] = 0
	_place_module(beam_controller, first_target.module,
		mount_now + Vector2(0, BossController.BEAM_LENGTH + 80))
	boss.update(81, beam_controller.enemies._context(81))
	_check("faisceau : hors axe ou hors portée sans dégât",
		after_rehit_hp > 0 and off_axis_hp == after_rehit_hp \
			and first_target.module.hp == after_rehit_hp,
		"%d / %d / %d" % [after_rehit_hp, off_axis_hp, first_target.module.hp])
	# Champ de force : un faisceau qui entre dans le rond est arrêté, même
	# avec une cabine réellement alignée derrière le bouclier.
	var shield_state := _state()
	shield_state.add_module(20, 1, "ship", Vector2i(5, 2))
	var field_controller := _controller(0, shield_state)
	field_controller.debug_activate_boss()
	var field_boss := field_controller.enemies.boss
	while field_boss.beams.size() > 1:
		field_boss.beams.remove_at(1)
	var field: ShipModuleTarget = null
	if not field_controller.enemies.shield_fields.is_empty():
		field = field_controller.enemies.shield_fields[0] as ShipModuleTarget
	_check("champ de force de la base", field != null)
	if field != null:
		var field_module := field.module
		var cabin := field_controller.ship.first_cabin()
		var cabin_hp := cabin.hp
		field_boss._update_beams(0)
		var field_beam := field_boss.beams[0] as Dictionary
		var f_phase := float(field_beam.get("phase", 0.0)) \
			+ float(field_beam.get("speed", 0.0))
		var f_orbit := float(field_beam.get("baseAngle", 0.0)) \
			+ sin(f_phase) * float(field_beam.get("swing", 0.0))
		var f_direction := Vector2(cos(f_orbit), sin(f_orbit))
		var f_next_mount := field_boss.heart.position \
			+ f_direction * BossController.BEAM_ORBIT_RADIUS
		var f_next_end := f_next_mount \
			+ f_direction * BossController.BEAM_LENGTH
		# Le bouclier est à 140 px de l'émetteur ; la cabine est 50 px
		# derrière lui sur le même axe, hors du rond de 40 px.
		_place_module(field_controller, field_module,
			f_next_mount + f_direction * 140.0, f_direction.angle() - PI)
		var cabin_axis := CollisionSystem.point_segment_distance(
			cabin.position, f_next_mount, f_next_end)
		_check("cabine alignée derrière le champ sur le faisceau",
			cabin_axis <= ShipModuleTarget.DEFAULT_BOUNDS \
				and cabin.position.distance_to(field_module.position) > field.bounds,
			"écart %.1f, distance au bouclier %.1f" % [cabin_axis,
				cabin.position.distance_to(field_module.position)])
		field_beam["damageDelay"] = 0
		field_boss.beam_target_cooldowns.clear()
		var field_hp := field_module.hp
		field_boss.update(1, field_controller.enemies._context(1))
		_check("faisceau arrêté par le champ", field_module.hp < field_hp,
			"%d -> %d" % [field_hp, field_module.hp])
		_check("cabine intacte derrière le champ", cabin.hp == cabin_hp)
		_check("faisceau coupé sur le cercle",
			(field_beam["end"] as Vector2).distance_to(field_module.position)
				<= field.bounds + 0.5)
	# Rayon : côté 4. On cherche un niveau qui utilise cette variante.
	var ray_controller: GameController = null
	var ray_level := -1
	var levels := LevelManager.new()
	for level_x in range(4, 40):
		# Plan seul : un contrôleur complet par niveau composerait ses
		# textures d'apparences pour un simple test de présence.
		var plan := EnemyLevelConfig.new()
		if not plan.configure(levels.load_level(level_x), db, false):
			continue
		if int(plan.boss.get("rayCount", 0)) > 0:
			ray_level = level_x
			break
	if ray_level >= 0:
		ray_controller = _controller(ray_level)
	_check("variante rayon trouvée", ray_controller != null, str(ray_level))
	if ray_controller != null:
		ray_controller.debug_activate_boss()
		_check("rayons construits", ray_controller.enemies.boss.rays.size() == 2)
		var ray := ray_controller.enemies.boss.rays[0] as Dictionary
		_check("rayon : compte à rebours initial 30",
			int(ray.get("delay", -1)) == 30, str(ray.get("delay", -1)))
		# delay = -14 : (delay & 0x0F) == 2, frame de dégâts AS3.
		ray["delay"] = -14
		ray["cw"] = 1.0
		ray["firing"] = true
		ray_controller.enemies.boss._update_rays(2)
		_check("rayon en tir", bool(ray.get("firing", false))
			and float(ray.get("cw", 0.0)) > 0.0)
		_check("rayon : CW progresse vers sqrt(damage)/3",
			absf(float(ray.get("cw", 0.0)) - 0.95) < 0.001,
			str(ray.get("cw", 0.0)))
	# Rayon de la base arrêté par le champ de force d'un bouclier type 20.
	var ray_guard_state := _state()
	ray_guard_state.add_module(20, 1, "ship", Vector2i(5, 2))
	var ray_guard := _controller(ray_level, ray_guard_state)
	ray_guard.debug_activate_boss()
	# `update` arme le `damage_callback` ; les rayons sont ensuite pilotés seuls.
	ray_guard.enemies.boss.update(1, ray_guard.enemies._context(1))
	ray_guard.enemies.boss._update_rays(1)
	var guard_field: ShipModuleTarget = null
	if not ray_guard.enemies.shield_fields.is_empty():
		guard_field = ray_guard.enemies.shield_fields[0] as ShipModuleTarget
	_check("champ de force du vaisseau rayon", guard_field != null)
	if guard_field != null and not ray_guard.enemies.boss.rays.is_empty():
		var guard_ray := ray_guard.enemies.boss.rays[0] as Dictionary
		guard_ray["delay"] = -13
		guard_ray["cw"] = 0.5
		guard_ray["firing"] = true
		ray_guard.enemies.boss._update_rays(2)
		var path_start: Vector2 = guard_ray["start"]
		var path_end: Vector2 = guard_ray["end"]
		var guard_module := guard_field.module
		# Le bouclier est placé au milieu du rayon : il doit l'arrêter là.
		_place_module(ray_guard, guard_module, (path_start + path_end) / 2.0)
		guard_ray["delay"] = -14
		guard_ray["cw"] = 1.0
		guard_ray["firing"] = true
		var guard_hp := guard_module.hp
		ray_guard.enemies.boss._update_rays(3)
		_check("rayon arrêté par le champ", guard_module.hp < guard_hp,
			"%d -> %d" % [guard_hp, guard_module.hp])
		_check("rayon coupé sur le cercle",
			(guard_ray["end"] as Vector2).distance_to(guard_module.position)
				<= guard_field.bounds + 0.5)
		# L'arc au contact regarde le départ du rayon, pas le haut par défaut.
		var guard_arc := _last_shield_arc(ray_guard, guard_module.position)
		var toward_ray := (path_start - guard_module.position).normalized()
		_check("arc au contact vers le rayon", guard_arc != null
			and guard_arc.direction.dot(toward_ray) > 0.99,
			str(guard_arc.direction if guard_arc != null else Vector2.ZERO))
	# Rayon de la base : un module aligné sans bouclier est bien blessé.
	if ray_level >= 0:
		var ray_hit_controller := _controller(ray_level)
		ray_hit_controller.debug_activate_boss()
		var ray_boss := ray_hit_controller.enemies.boss
		ray_boss.update(1, ray_hit_controller.enemies._context(1))
		var direct_ray := ray_boss.rays[0] as Dictionary
		var direct_start: Vector2 = direct_ray["start"]
		var direct_direction := Vector2(cos(float(direct_ray["angle"])),
			sin(float(direct_ray["angle"])))
		var direct_target := ray_hit_controller.enemies.module_targets[0] as ShipModuleTarget
		_place_module(ray_hit_controller, direct_target.module,
			direct_start + direct_direction * 120.0)
		direct_ray["delay"] = -14
		direct_ray["cw"] = 1.0
		direct_ray["firing"] = true
		var direct_hp := direct_target.module.hp
		ray_boss._update_rays(3)
		var direct_hit := false
		for event_value in ray_boss.attack_events:
			var ray_event := event_value as Dictionary
			if str(ray_event.get("type", "")) == "ray_hit" \
					and str(ray_event.get("target", "")) == direct_target.module_id:
				direct_hit = true
		_check("rayon de la base blesse un module aligné",
			direct_target.module.hp < direct_hp and direct_hit,
			"%d -> %d" % [direct_hp, direct_target.module.hp])
		_check("rayon coupé sur le premier module",
			(direct_ray["end"] as Vector2).distance_to(direct_target.position) <= 36.0,
			str(direct_ray["end"]))
	# Faisceaux superposés (niveau 32 : 4 faisceaux, dégâts 11, cabine 25 PV) :
	# la recharge partagée par cible empêche quatre lasers de tuer la cabine
	# en une frame ; le pas de jeu réel reste jouable.
	var multi_controller := _controller(32)
	multi_controller.enemies.waves.local_waves.clear()
	multi_controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	multi_controller.debug_activate_boss()
	var multi_boss := multi_controller.enemies.boss
	multi_boss.parts.clear()
	multi_controller.enemies.spies.clear()
	var stack_count := multi_boss.beams.size()
	_check("quatre faisceaux superposés au niveau 32", stack_count == 4,
		str(stack_count))
	for value in multi_boss.beams:
		var stacked := value as Dictionary
		stacked["baseAngle"] = PI / 2.0
		stacked["swing"] = 0.0
		stacked["phase"] = 0.0
		stacked["speed"] = 0.0
		stacked["damageDelay"] = 0
	multi_boss._update_beams(0)
	var stack_mount: Vector2 = (multi_boss.beams[0] as Dictionary).get(
		"mount", Vector2.ZERO)
	var stack_cabin := multi_controller.ship.first_cabin()
	_place_module(multi_controller, stack_cabin, stack_mount + Vector2(0, 180))
	var stack_target := _module_target(multi_controller, stack_cabin)
	var stack_target_id := stack_target.module_id if stack_target != null else ""
	var stack_hp := stack_cabin.hp
	var stack_damage := 1 + int(32.0 / 3.0)
	multi_controller.step()
	var stack_events := _event_count(multi_boss.attack_events, "beam_hit",
		stack_target_id)
	_check("faisceaux superposés : un seul impact par frame",
		stack_cabin.alive and stack_cabin.hp == stack_hp - stack_damage \
			and stack_events == 1,
		"%d -> %d, événements=%d" % [stack_hp, stack_cabin.hp, stack_events])
	for _step in range(BossController.BEAM_HIT_COOLDOWN - 1):
		multi_controller.step()
	stack_events = _event_count(multi_boss.attack_events, "beam_hit",
		stack_target_id)
	_check("faisceaux superposés : aucun impact avant recharge",
		stack_cabin.hp == stack_hp - stack_damage and stack_events == 1,
		"pv=%d, événements=%d" % [stack_cabin.hp, stack_events])
	multi_controller.step()
	stack_events = _event_count(multi_boss.attack_events, "beam_hit",
		stack_target_id)
	_check("faisceaux superposés : un seul impact après recharge",
		stack_cabin.alive and stack_cabin.hp == stack_hp - stack_damage * 2 \
			and stack_events == 2,
		"%d -> %d, événements=%d" % [stack_hp, stack_cabin.hp, stack_events])
	# Bras ravisseur niveau 1.
	var taker_controller := _controller(1)
	taker_controller.debug_activate_boss()
	_check("bras ravisseur présent", not taker_controller.enemies.boss.taker.is_empty())
	var taker := taker_controller.enemies.boss.taker
	taker["timer"] = 0
	taker_controller.ship.rotation = 0.5
	# Les cibles suivent la rotation du vaisseau, comme dans GameController.step
	# (sync_module_targets) : le bras accroche un module décalé en x.
	taker_controller.ship.update_module_positions()
	taker_controller.enemies.sync_module_targets()
	for _index in range(800):
		taker_controller.enemies.boss.update(_index + 1,
			taker_controller.enemies._context(_index + 1))
		if _has_event(taker_controller.enemies.boss.attack_events, "taker_destroyed"):
			break
	_check("bras détruit un module",
		_has_event(taker_controller.enemies.boss.attack_events, "taker_destroyed"))
	_check("bras secoue le module (dragTarget)",
		_has_event(taker_controller.enemies.boss.attack_events, "taker_drag"))
	_check("bras imprime rSpeed au vaisseau (dragTarget)",
		not is_zero_approx(taker_controller.ship.rotation_speed),
		str(taker_controller.ship.rotation_speed))
	_check("bras orienté avec le vaisseau",
		is_equal_approx(float(taker.get("rotation", 0.0)), 0.5 + PI / 2.0),
		"%.3f" % float(taker.get("rotation", 0.0)))
	for _index in range(19):
		taker_controller.enemies.boss.update(_index + 1,
			taker_controller.enemies._context(_index + 1))
	_check("retraite encore active à 19 frames",
		str(taker.get("state", "")) == "retreat", str(taker.get("state", "")))
	taker_controller.enemies.boss.update(20,
		taker_controller.enemies._context(20))
	_check("retraite terminée à 20 frames",
		str(taker.get("state", "")) == "idle", str(taker.get("state", "")))
	# AlieBaseTaker : lien permanent vers la bouche et orientation `r`.
	var link_controller := _controller(1)
	link_controller.debug_activate_boss()
	var arm := link_controller.enemies.boss.taker
	_check("bras ravisseur relié à la base",
		arm.has("origin") and arm.has("rotation") and arm.has("velocity"))
	var arm_start: Vector2 = arm.get("position", Vector2.ZERO)
	var arm_origin: Vector2 = arm.get("origin", Vector2.ZERO)
	_check("pince du bras à l'origine de la base",
		arm_start.distance_to(link_controller.enemies.boss.heart.position) < 0.01,
		str(arm_start))
	_check("ancre du lien au-dessus de la base",
		arm_origin.distance_to(link_controller.enemies.boss.heart.position
			+ Vector2(0, -40)) < 0.01, str(arm_origin))
	var rotation_start := float(arm.get("rotation", 0.0))
	for index in range(30):
		link_controller.enemies.boss.update(index + 1,
			link_controller.enemies._context(index + 1))
	var arm_end: Vector2 = arm.get("position", Vector2.ZERO)
	_check("bras ravisseur ondule au repos", arm_end.distance_to(arm_start) > 0.5,
		"%s -> %s" % [arm_start, arm_end])
	_check("lien du bras visible au repos", arm_origin.distance_to(arm_end) > 60.0,
		"%.1f px" % arm_origin.distance_to(arm_end))
	_check("bras ravisseur orienté par r",
		not is_equal_approx(float(arm.get("rotation", 0.0)), rotation_start),
		"%.4f" % float(arm.get("rotation", 0.0)))
	var link := BossController.link_metrics(arm.get("origin", Vector2.ZERO),
		arm_end)
	var link_scale: Vector2 = link["scale"]
	_check("lien du bras aminci en s'allongeant",
		is_equal_approx(link_scale.y, 1.0 / (0.1 + link_scale.x)), str(link_scale))
	# Fréquence cardiaque dépendante des PV.
	var heart_controller := _controller(0)
	heart_controller.debug_activate_boss()
	heart_controller.objective.take_damage(10)
	heart_controller.enemies.boss.update(1, heart_controller.enemies._context(1))
	var frequency := heart_controller.enemies.boss.beam_frequency
	_check("fréquence cardiaque < 1e9", frequency < 1000000000.0, str(frequency))
	_check("fréquence cardiaque formule", absf(frequency
		- (pow(heart_controller.objective.health_ratio(), 2.0) * 200.0 + 10.0)) < 0.001)
	_end()


func _test_boss_combat_simulation() -> void:
	## Combat réel : le vaisseau mobile pilote sous le cœur, son laser chargé
	## vise et blesse le boss pendant que les faisceaux balaient la zone. Le
	## niveau 32 couvre les premiers combats à quatre faisceaux ; le niveau 124
	## couvre le pire cas de la campagne : dix faisceaux et 42 dégâts par
	## impact. Le vaisseau doit rester vivant, armé et contrôlable dans les deux
	## cas, y compris pendant les dernières frames.
	_start("simulation de combat réel avec le boss")
	for scenario in [
		{"level": 32, "beams": 4},
		{"level": 124, "beams": 10},
	]:
		var level_x := int(scenario["level"])
		var expected_beams := int(scenario["beams"])
		var prefix := "niveau %d" % level_x
		var result := _simulate_boss_combat(level_x, 420)
		_check(prefix + " : vaisseau de simulation équipé",
			bool(result.get("ready", false)), str(result.get("error", "")))
		if not bool(result.get("ready", false)):
			continue
		_check(prefix + " : %d faisceaux actifs" % expected_beams,
			int(result.get("beams", 0)) == expected_beams,
			str(result.get("beams", 0)))
		_check(prefix + " : vaisseau réellement déplacé",
			float(result.get("travelled", 0.0)) > 80.0
				and float(result.get("max_away", 0.0)) > 40.0,
			"trajet=%.1f, écart max=%.1f" % [
				float(result.get("travelled", 0.0)),
				float(result.get("max_away", 0.0))])
		_check(prefix + " : le laser joueur blesse le cœur",
			int(result.get("shots", 0)) > 0
				and int(result.get("laser_hits", 0)) > 0
				and int(result.get("heart_after", 0)) < int(result.get("heart_before", 0))
				and int(result.get("heart_after", 0)) > 0,
			"tirs=%d, impacts=%d, PV=%d -> %d" % [
				int(result.get("shots", 0)), int(result.get("laser_hits", 0)),
				int(result.get("heart_before", 0)), int(result.get("heart_after", 0))])
		var expected_damage := 1 + int(level_x / 3)
		_check(prefix + " : les faisceaux blessent plusieurs modules",
			int(result.get("beam_hits", 0)) > 0
				and int(result.get("beam_targets", 0)) > 1
				and int(result.get("hull_after", 0)) < int(result.get("hull_before", 0))
				and bool(result.get("beam_damage_ok", false)),
			"impacts=%d, cibles=%d, dégâts=%d attendus/impact, PV=%d -> %d" % [
				int(result.get("beam_hits", 0)), int(result.get("beam_targets", 0)),
				expected_damage, int(result.get("hull_before", 0)),
				int(result.get("hull_after", 0))])
		_check(prefix + " : partie toujours jouable en fin de combat",
			int(result.get("death_frame", 0)) < 0
				and bool(result.get("playing", false))
				and bool(result.get("laser_alive", false))
				and bool(result.get("cabin_alive", false))
				and str(result.get("boss_phase", "")) == "active"
				and float(result.get("tail_travel", 0.0)) > 3.0
				and int(result.get("tail_shots", 0)) > 0,
			"mort=%d, état=%s, cabine=%s, laser=%s, boss=%s, trajet fin=%.1f, tirs fin=%d" % [
				int(result.get("death_frame", 0)), str(result.get("phase", "")),
				str(result.get("cabin_alive", false)),
				str(result.get("laser_alive", false)),
				str(result.get("boss_phase", "")),
				float(result.get("tail_travel", 0.0)), int(result.get("tail_shots", 0))])
		_check(prefix + " : attaque télégraphiée puis vulnérabilité",
			int(result.get("strike_telegraphs", 0)) >= 1
				and int(result.get("strike_resolved", 0)) >= 1
				and int(result.get("vulnerable_frames", 0)) > 0
				and int(result.get("phase_changes", 0)) >= 1,
			"télégraphes=%d résolutions=%d coups=%d vulnérable=%d paliers=%d" % [
				int(result.get("strike_telegraphs", 0)),
				int(result.get("strike_resolved", 0)),
				int(result.get("strike_hits", 0)),
				int(result.get("vulnerable_frames", 0)),
				int(result.get("phase_changes", 0))])
	_end()


func _simulate_boss_combat(level_x: int, frames: int) -> Dictionary:
	## Prépare le vaisseau de test puis exécute de vrais pas de jeu : entrée
	## clavier simulée, ciblage et tir du laser, faisceaux du boss et résolution
	## des collisions. Retourne les mesures vérifiées par le cas.
	var result := {"ready": false, "error": ""}
	# Vaisseau de haut niveau plausible : trois cabines blindées en première
	# ligne, le laser au centre sous elles, grappin et réservoir au milieu.
	var state := ShipState.new(catalog)
	var hull_ready := true
	for cell in [Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		hull_ready = state.add_module(0, 6, "ship", cell) != null and hull_ready
	hull_ready = state.add_module(25, 1, "ship", Vector2i(4, 3)) != null and hull_ready
	hull_ready = state.add_module(5, 6, "ship", Vector2i(5, 3)) != null and hull_ready
	var laser_source := state.add_module(15, 6, "ship", Vector2i(4, 4))
	result["error"] = state.error
	if not hull_ready or laser_source == null:
		return result
	var controller := _controller(level_x, state)
	controller.enemies.waves.local_waves.clear()
	controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	controller.enemies.spies.clear()
	var boss := controller.enemies.boss
	controller.debug_activate_boss()
	boss.parts.clear()
	var heart := controller.objective
	# Les parties retirées du boss ne doivent plus détourner le ciblage du
	# laser : seule le cœur reste une cible enregistrée.
	controller.weapons.clear_targets()
	controller.weapons.register_target(heart)
	controller.debug_place_ship(heart.position + Vector2(0, 160))
	var laser: GameShipModule = null
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.type_id == 15:
			laser = module
	if laser == null or controller.ship.first_cabin() == null:
		result["error"] = "laser ou cabine absent"
		return result
	result["ready"] = true
	result["beams"] = boss.beams.size()
	var start_position := controller.ship.position
	var last_position := start_position
	var travelled := 0.0
	var tail_travel := 0.0
	var max_away := 0.0
	var shots := 0
	var tail_shots := 0
	var death_frame := -1
	var vulnerable_frames := 0
	var heart_hp_before := heart.hp
	var hull_before := 0
	for value in controller.ship.modules:
		var module_before := value as GameShipModule
		if module_before != null and module_before.alive:
			hull_before += module_before.hp
	for frame in range(frames):
		var command := {}
		if frame % 360 < 180:
			command["right"] = true
		else:
			command["left"] = true
		controller.set_input(command)
		controller.step()
		var step_distance := controller.ship.position.distance_to(last_position)
		travelled += step_distance
		if frame >= frames - 60:
			tail_travel += step_distance
		last_position = controller.ship.position
		var step_shots := controller.weapons.shot_events.size()
		shots += step_shots
		if frame >= frames - 150:
			tail_shots += step_shots
		max_away = maxf(max_away, controller.ship.position.distance_to(start_position))
		if boss.is_vulnerable():
			vulnerable_frames += 1
		if death_frame < 0 and not controller.state.is_playing():
			death_frame = frame
	var hull_after := 0
	for value in controller.ship.modules:
		var module_after := value as GameShipModule
		if module_after != null and module_after.alive:
			hull_after += module_after.hp
	var laser_hits := 0
	for value in controller.module_hit_events:
		var entry := value as Dictionary
		if str(entry.get("target", "")) == heart.id:
			laser_hits += 1
	var beam_hits := _event_count(boss.attack_events, "beam_hit")
	var beam_target_ids := {}
	var strike_telegraphs := 0
	var strike_resolved := 0
	var strike_hits := 0
	var phase_changes := 0
	var strike_pairs: Array = []
	for value in boss.attack_events:
		if not value is Dictionary:
			continue
		var attack := value as Dictionary
		match str(attack.get("type", "")):
			"beam_hit":
				beam_target_ids[str(attack.get("target", ""))] = true
			"boss_strike_telegraph":
				strike_telegraphs += 1
			"boss_strike_resolved":
				strike_resolved += 1
			"boss_strike_hit":
				strike_hits += 1
				strike_pairs.append("%s:%d" % [str(attack.get("target", "")),
					int(attack.get("amount", 0))])
			"boss_phase_changed":
				phase_changes += 1
	var expected_beam_damage := 1 + int(level_x / 3)
	var beam_damage_ok := controller.enemies.hit_events.size() == beam_hits + strike_hits
	for value in controller.enemies.hit_events:
		var entry := value as Dictionary
		var amount := int(entry.get("amount", 0))
		if amount == expected_beam_damage:
			continue
		var key := "%s:%d" % [str(entry.get("target", "")), amount]
		if strike_pairs.has(key):
			strike_pairs.erase(key)
			continue
		beam_damage_ok = false
	if not strike_pairs.is_empty():
		beam_damage_ok = false
	result["travelled"] = travelled
	result["tail_travel"] = tail_travel
	result["max_away"] = max_away
	result["shots"] = shots
	result["tail_shots"] = tail_shots
	result["laser_hits"] = laser_hits
	result["heart_before"] = heart_hp_before
	result["heart_after"] = heart.hp
	result["beam_hits"] = beam_hits
	result["beam_targets"] = beam_target_ids.size()
	result["beam_damage_ok"] = beam_damage_ok
	result["strike_telegraphs"] = strike_telegraphs
	result["strike_resolved"] = strike_resolved
	result["strike_hits"] = strike_hits
	result["vulnerable_frames"] = vulnerable_frames
	result["phase_changes"] = phase_changes
	result["hull_before"] = hull_before
	result["hull_after"] = hull_after
	result["death_frame"] = death_frame
	result["playing"] = controller.state.is_playing()
	result["laser_alive"] = laser.alive
	result["cabin_alive"] = controller.ship.first_cabin() != null
	result["boss_phase"] = boss.phase_name()
	result["phase"] = controller.state.phase
	controller.set_input({})
	return result


func _test_full_boss_simulation() -> void:
	## Scénario sans raccourci : toutes les parties du boss restent en place et
	## enregistrées comme cibles. Le vaisseau part hors de la zone d'éveil,
	## entre par ses propres entrées, puis manoeuvre pendant que le laser
	## acquiert seul sa cible et que le boss complet riposte.
	_start("simulation du boss complet avec vaisseau mobile")
	var result := _simulate_full_boss(32, 420)
	_check("vaisseau de simulation équipé", bool(result.get("ready", false)),
		str(result.get("error", "")))
	if not bool(result.get("ready", false)):
		_end()
		return
	_check("boss complet conservé : parties, tourelles, œufs et blocs",
		int(result.get("parts_before", 0)) >= 20
			and int(result.get("parts_after", 0)) == int(result.get("parts_before", 0))
			and int(result.get("shooters_before", 0)) > 0
			and int(result.get("eggs_before", 0)) > 0
			and int(result.get("blocks_before", 0)) > 0,
		"parties=%d -> %d, tourelles=%d, œufs=%d, blocs=%d" % [
			int(result.get("parts_before", 0)), int(result.get("parts_after", 0)),
			int(result.get("shooters_before", 0)), int(result.get("eggs_before", 0)),
			int(result.get("blocks_before", 0))])
	_check("toutes les parties et le cœur restent enregistrés comme cibles",
		bool(result.get("targets_initial", false))
			and bool(result.get("targets_end", false)),
		"initial=%s, fin=%s" % [str(result.get("targets_initial", false)),
			str(result.get("targets_end", false))])
	_check("boss dormant et hors de portée au départ",
		bool(result.get("dormant_before", false))
			and float(result.get("start_gap", 0.0)) > 300.0,
		"dormant=%s, écart=%.1f" % [str(result.get("dormant_before", false)),
			float(result.get("start_gap", 0.0))])
	_check("activation naturelle par l'approche du vaisseau",
		int(result.get("activation_frame", -1)) > 0
			and bool(result.get("activation_inside", false))
			and int(result.get("activation_events", 0)) == 1
			and bool(result.get("activation_event_frame_ok", false))
			and int(result.get("boss_activated_events", 0)) == 1
			and float(result.get("approach_travel", 0.0)) > 60.0
			and int(result.get("pre_activation_acquisitions", -1)) == 0
			and int(result.get("pre_activation_shots", -1)) == 0,
		"frame=%d, zone=(%.1f×%.1f), événements=%d, activation=%d, approche=%.1f, acquisitions avant=%d, tirs avant=%d" % [
			int(result.get("activation_frame", -1)),
			float(result.get("activation_dx", 0.0)), float(result.get("activation_dy", 0.0)),
			int(result.get("activation_events", 0)), int(result.get("boss_activated_events", 0)),
			float(result.get("approach_travel", 0.0)),
			int(result.get("pre_activation_acquisitions", -1)),
			int(result.get("pre_activation_shots", -1))])
	_check("toutes les parties s'éveillent et le boss passe actif",
		str(result.get("boss_phase", "")) == "active"
			and int(result.get("active_parts_after", 0)) == int(result.get("parts_before", 0))
			and int(result.get("beams", 0)) > 0
			and int(result.get("beams", 0)) == int(result.get("beams_expected", -1)),
		"phase=%s, parties actives=%d/%d, faisceaux=%d attendus=%d" % [
			str(result.get("boss_phase", "")), int(result.get("active_parts_after", 0)),
			int(result.get("parts_before", 0)), int(result.get("beams", 0)),
			int(result.get("beams_expected", -1))])
	_check("ciblage naturel : la plus proche cible valide est acquise",
		int(result.get("first_target_frame", -1)) >= int(result.get("activation_frame", 0))
			and bool(result.get("first_target_is_part", false))
			and bool(result.get("first_target_targetable", false))
			and bool(result.get("first_target_registered", false))
			and int(result.get("first_target_candidates", 0)) >= 3
			and bool(result.get("first_target_expected", false))
			and int(result.get("acquisition_count", 0)) >= 1,
		"cible=%s, partie=%s, cible valide=%s, enregistrée=%s, candidates=%d, attendue=%s, frame=%d" % [
			str(result.get("first_target", "")), str(result.get("first_target_is_part", false)),
			str(result.get("first_target_targetable", false)),
			str(result.get("first_target_registered", false)),
			int(result.get("first_target_candidates", 0)),
			str(result.get("first_target_expected", false)),
			int(result.get("first_target_frame", -1))])
	_check("le laser blesse les parties du boss sans cible forcée",
		int(result.get("shots", 0)) > 0
			and int(result.get("shots_on_boss", 0)) == int(result.get("shots", 0))
			and bool(result.get("first_target_damaged", false))
			and int(result.get("damaged_parts", 0)) > 0
			and int(result.get("part_damage", 0)) > 0
			and int(result.get("heart_after", 0)) > 0,
		"tirs=%d, sur le boss=%d, cible blessée=%s, parties blessées=%d, dégâts=%d, cœur=%d/%d" % [
			int(result.get("shots", 0)), int(result.get("shots_on_boss", 0)),
			str(result.get("first_target_damaged", false)),
			int(result.get("damaged_parts", 0)), int(result.get("part_damage", 0)),
			int(result.get("heart_after", 0)), int(result.get("heart_before", 0))])
	_check("le boss complet attaque : tourelles, œufs et faisceaux",
		int(result.get("lair_shots", 0)) > 0
			and int(result.get("egg_spawns", 0)) > 0
			and int(result.get("beam_hits", 0)) > 0,
		"tourelles=%d, œufs=%d, faisceaux=%d" % [
			int(result.get("lair_shots", 0)), int(result.get("egg_spawns", 0)),
			int(result.get("beam_hits", 0))])
	_check("le boss complet télégraphie ses attaques de zone et s'expose",
		int(result.get("strike_telegraphs", 0)) >= 1
			and int(result.get("strike_resolved", 0)) >= 1
			and int(result.get("vulnerable_frames", 0)) > 0,
		"télégraphes=%d résolutions=%d vulnérable=%d" % [
			int(result.get("strike_telegraphs", 0)),
			int(result.get("strike_resolved", 0)),
			int(result.get("vulnerable_frames", 0))])
	_check("vaisseau mobile et jouable jusqu'à la fin",
		int(result.get("death_frame", 0)) < 0
			and bool(result.get("playing", false))
			and bool(result.get("laser_alive", false))
			and bool(result.get("cabin_alive", false))
			and float(result.get("fuel", 0.0)) > 0.0
			and int(result.get("hull_after", 0)) > 0
			and int(result.get("hull_after", 0)) < int(result.get("hull_before", 0))
			and float(result.get("travelled", 0.0)) > 150.0
			and float(result.get("max_away", 0.0)) > 60.0
			and float(result.get("tail_travel", 0.0)) > 3.0
			and int(result.get("tail_shots", 0)) > 0,
		"mort=%d, en jeu=%s, laser=%s, cabine=%s, carburant=%.1f, coque=%d/%d, trajet=%.1f, écart max=%.1f, fin=%.1f, tirs fin=%d" % [
			int(result.get("death_frame", -1)), str(result.get("playing", false)),
			str(result.get("laser_alive", false)), str(result.get("cabin_alive", false)),
			float(result.get("fuel", 0.0)), int(result.get("hull_after", 0)),
			int(result.get("hull_before", 0)), float(result.get("travelled", 0.0)),
			float(result.get("max_away", 0.0)), float(result.get("tail_travel", 0.0)),
			int(result.get("tail_shots", 0))])
	_end()


func _simulate_full_boss(level_x: int, frames: int) -> Dictionary:
	## Vaisseau de test plausible : trois cabines blindées, laser chargé,
	## grappin et réservoir. Aucun appel de débogage n'active le boss, ne retire
	## une partie ni ne remplace les cibles enregistrées par `EnemySystem`.
	var result := {"ready": false, "error": ""}
	var state := ShipState.new(catalog)
	var hull_ready := true
	for cell in [Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		hull_ready = state.add_module(0, 6, "ship", cell) != null and hull_ready
	hull_ready = state.add_module(25, 1, "ship", Vector2i(4, 3)) != null and hull_ready
	hull_ready = state.add_module(5, 6, "ship", Vector2i(5, 3)) != null and hull_ready
	var laser_source := state.add_module(15, 6, "ship", Vector2i(4, 4))
	result["error"] = state.error
	if not hull_ready or laser_source == null:
		return result
	var controller := _controller(level_x, state)
	# Les vagues et les espions sont écartés pour isoler le boss ; le ciblage
	# des parties reste celui du jeu, sans toucher à `weapons.targets`.
	controller.enemies.waves.local_waves.clear()
	controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	controller.enemies.spies.clear()
	var boss := controller.enemies.boss
	var heart := controller.objective
	var laser: GameShipModule = null
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.type_id == 15:
			laser = module
	if laser == null or controller.ship.first_cabin() == null:
		result["error"] = "laser ou cabine absent"
		return result
	result["ready"] = true
	var parts_before := boss.parts.size()
	var shooters_before := 0
	var eggs_before := 0
	var blocks_before := 0
	for value in boss.parts:
		var part := value as BossPart
		if part == null:
			continue
		if part.role == "boss_shooter":
			shooters_before += 1
		elif part.role == "boss_egg":
			eggs_before += 1
		elif part.role == "boss_block":
			blocks_before += 1
	result["parts_before"] = parts_before
	result["shooters_before"] = shooters_before
	result["eggs_before"] = eggs_before
	result["blocks_before"] = blocks_before
	result["targets_initial"] = _targets_include_boss(
		controller.weapons.targets, boss, heart)
	result["dormant_before"] = not heart.activated \
		and boss.phase_name() == "dormant" and boss.active_part_count() == 0
	result["beams_expected"] = int(boss.plan.get("beamCount", 0))
	# Départ hors de la boîte d'éveil (500 × 300) : le vaisseau doit monter
	# lui-même dans la zone. L'emplacement est un simple cadrage de scénario.
	controller.debug_place_ship(heart.position + Vector2(0, 420))
	result["start_gap"] = absf(controller.ship.position.y - heart.position.y)
	var start_position := controller.ship.position
	var hull_before := 0
	for value in controller.ship.modules:
		var module_before := value as GameShipModule
		if module_before != null and module_before.alive:
			hull_before += module_before.hp
	var heart_before := heart.hp
	var last_position := start_position
	var travelled := 0.0
	var approach_travel := 0.0
	var tail_travel := 0.0
	var max_away := 0.0
	var shots := 0
	var shots_on_boss := 0
	var tail_shots := 0
	var activation_frame := -1
	var activation_time_frame := -1
	var active_frame := -1
	var death_frame := -1
	var vulnerable_frames := 0
	var pre_activation_acquisitions := 0
	var pre_activation_shots := 0
	var first_target_frame := -1
	var first_target: CombatTarget = null
	var first_target_name := ""
	var first_target_is_part := false
	var first_target_targetable := false
	var first_target_registered := false
	var first_target_candidates := 0
	var first_target_expected := false
	for frame in range(1500):
		var command := {}
		if not heart.activated:
			command["up"] = true
		else:
			if frame % 180 < 90:
				command["right"] = true
			else:
				command["left"] = true
			var dy := controller.ship.position.y - heart.position.y
			if dy > 190.0:
				command["up"] = true
			elif dy < 140.0:
				command["down"] = true
		controller.set_input(command)
		if not heart.activated:
			pre_activation_acquisitions = controller.weapons.acquisition_events
			pre_activation_shots = shots
		controller.step()
		var step_distance := controller.ship.position.distance_to(last_position)
		travelled += step_distance
		if activation_frame < 0:
			approach_travel += step_distance
		if active_frame >= 0 and frame >= active_frame + frames - 150:
			tail_travel += step_distance
		last_position = controller.ship.position
		max_away = maxf(max_away, controller.ship.position.distance_to(start_position))
		var step_shots := controller.weapons.shot_events.size()
		shots += step_shots
		if active_frame >= 0 and frame >= active_frame + frames - 150:
			tail_shots += step_shots
		if step_shots > 0 and laser.gun != null and laser.gun.target != null \
				and (boss.parts.has(laser.gun.target) or laser.gun.target == heart):
			shots_on_boss += step_shots
		if heart.activated and activation_frame < 0:
			activation_frame = frame
			activation_time_frame = controller.state.time_frames
			result["activation_dx"] = absf(controller.ship.position.x - heart.position.x)
			result["activation_dy"] = absf(controller.ship.position.y - heart.position.y)
			result["activation_inside"] = float(result["activation_dx"]) < 500.0 \
				and float(result["activation_dy"]) < 300.0
			result["pre_activation_acquisitions"] = pre_activation_acquisitions
			result["pre_activation_shots"] = pre_activation_shots
		if boss.phase_name() == "active" and active_frame < 0:
			active_frame = frame
		if laser.gun != null and laser.gun.target != null:
			var target_now := laser.gun.target as CombatTarget
			if first_target == null:
				first_target = target_now
				first_target_frame = frame
				first_target_name = str(target_now.id)
				first_target_is_part = boss.parts.has(target_now)
				first_target_targetable = target_now.is_targetable()
				first_target_registered = controller.weapons.targets.has(target_now)
				first_target_candidates = _count_laser_candidates(
					laser, controller.weapons.targets)
				first_target_expected = _expected_laser_target(
					laser, controller.weapons.targets) == target_now
		if boss.is_vulnerable():
			vulnerable_frames += 1
		if death_frame < 0 and not controller.state.is_playing():
			death_frame = frame
		if active_frame >= 0 and frame >= active_frame + frames:
			break
	controller.set_input({})
	var first_target_damaged := false
	if first_target is BossPart:
		var first_part := first_target as BossPart
		first_target_damaged = first_part.hp < first_part.max_hp
	var damaged_parts := 0
	var part_damage := 0
	for value in boss.parts:
		var part_after := value as BossPart
		if part_after != null and part_after.hp < part_after.max_hp:
			damaged_parts += 1
			part_damage += part_after.max_hp - part_after.hp
	var hull_after := 0
	for value in controller.ship.modules:
		var module_after := value as GameShipModule
		if module_after != null and module_after.alive:
			hull_after += module_after.hp
	var attack_counts := {}
	for value in boss.attack_events:
		if value is Dictionary:
			var event := value as Dictionary
			var event_type := str(event.get("type", ""))
			attack_counts[event_type] = int(attack_counts.get(event_type, 0)) + 1
	var activation_events := 0
	var activation_event_frame_ok := false
	for value in controller.objective_events:
		if value is Dictionary:
			var event := value as Dictionary
			if str(event.get("type", "")) == "activated":
				activation_events += 1
				if int(event.get("frame", -1)) == activation_time_frame:
					activation_event_frame_ok = true
	result["parts_after"] = boss.parts.size()
	result["active_parts_after"] = boss.active_part_count()
	result["targets_end"] = _targets_include_boss(
		controller.weapons.targets, boss, heart)
	result["activation_frame"] = activation_frame
	result["activation_events"] = activation_events
	result["activation_event_frame_ok"] = activation_event_frame_ok
	result["boss_activated_events"] = int(attack_counts.get("boss_activated", 0))
	result["boss_phase"] = boss.phase_name()
	result["beams"] = boss.beams.size()
	result["first_target_frame"] = first_target_frame
	result["first_target"] = first_target_name
	result["first_target_is_part"] = first_target_is_part
	result["first_target_targetable"] = first_target_targetable
	result["first_target_registered"] = first_target_registered
	result["first_target_candidates"] = first_target_candidates
	result["first_target_expected"] = first_target_expected
	result["acquisition_count"] = controller.weapons.acquisition_events
	result["shots"] = shots
	result["shots_on_boss"] = shots_on_boss
	result["first_target_damaged"] = first_target_damaged
	result["damaged_parts"] = damaged_parts
	result["part_damage"] = part_damage
	result["heart_before"] = heart_before
	result["heart_after"] = heart.hp
	result["lair_shots"] = int(attack_counts.get("lair_shot", 0))
	result["egg_spawns"] = int(attack_counts.get("egg_spawn", 0))
	result["beam_hits"] = int(attack_counts.get("beam_hit", 0))
	result["strike_telegraphs"] = int(attack_counts.get("boss_strike_telegraph", 0))
	result["strike_resolved"] = int(attack_counts.get("boss_strike_resolved", 0))
	result["vulnerable_frames"] = vulnerable_frames
	result["hull_before"] = hull_before
	result["hull_after"] = hull_after
	result["travelled"] = travelled
	result["approach_travel"] = approach_travel
	result["tail_travel"] = tail_travel
	result["max_away"] = max_away
	result["tail_shots"] = tail_shots
	result["death_frame"] = death_frame
	result["playing"] = controller.state.is_playing()
	result["laser_alive"] = laser.alive
	result["cabin_alive"] = controller.ship.first_cabin() != null
	result["fuel"] = controller.ship.current_fuel
	return result


func _targets_include_boss(targets: Array, boss: BossController,
		heart: ObjectiveTarget) -> bool:
	if not targets.has(heart):
		return false
	for value in boss.parts:
		if not targets.has(value):
			return false
	return true


func _expected_laser_target(laser: GameShipModule, targets: Array) -> CombatTarget:
	## Même règle que le laser chargé : priorité aux tireurs, sinon la cible
	## valide la plus proche dans la portée.
	var shooter: CombatTarget = null
	var shooter_distance := laser.weapon_range
	var other: CombatTarget = null
	var other_distance := laser.weapon_range
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := laser.position.distance_to(candidate.position) - candidate.bounds
		if candidate.is_shooter:
			if distance < shooter_distance:
				shooter_distance = distance
				shooter = candidate
		elif distance < other_distance:
			other_distance = distance
			other = candidate
	return shooter if shooter != null else other


func _count_laser_candidates(laser: GameShipModule, targets: Array) -> int:
	var count := 0
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		if laser.position.distance_to(candidate.position) - candidate.bounds \
				<= laser.weapon_range:
			count += 1
	return count


func _test_projectiles() -> void:
	_start("projectiles ennemis")
	var controller := _controller(0)
	var module_target := controller.enemies.module_targets[0] as ShipModuleTarget
	var hp_before := module_target.module.hp
	var projectile := controller.projectiles.spawn_enemy_projectile(
		module_target.position, 0.0, 2, 3, module_target)
	_check("projectile ennemi créé", projectile != null and projectile.is_enemy)
	if projectile == null:
		_end()
		return
	_check("type ennemi", projectile.kind == "enemy_bullet")
	_check("propriétaire ennemi", projectile.owner_type == -1)
	_check("cible module", projectile.target == module_target)
	var enemy_count := controller.projectiles.count_by_kind("enemy_bullet")
	_check("comptage projectiles ennemis", enemy_count >= 1)
	controller.projectiles.update(controller.weapons.targets,
		controller.enemies.shield_fields)
	_check("module endommagé par tir ennemi", module_target.module.hp < hp_before,
		"%d -> %d" % [hp_before, module_target.module.hp])
	_check("résumé inclut les tirs ennemis", int(controller.projectiles.summary().get("enemyShots", 0)) >= 1)
	# Un tir du joueur touche et détruit un alien, avec recul.
	var alien := controller.enemies.spawn_alien(db.get_profile("alien_small"),
		controller.enemies.config.settings_for("small"),
		controller.ship.position + Vector2(160, 0))
	alien.velocity = Vector2.ZERO
	var velocity_before := alien.velocity
	var bullet := controller.projectiles.spawn_test_bullet(
		alien.position, 0.0, 1, 0, alien)
	_check("balle joueur", bullet != null and not bullet.is_enemy)
	controller.projectiles.update(controller.weapons.targets,
		controller.enemies.shield_fields)
	_check("alien touché", alien.dead or alien.velocity != velocity_before)
	controller.enemies.post_projectiles(1)
	_check("score alien", controller.state.score >= 1)
	_check("champ de collision", alien.bounds == 15.0)
	_end()


func _test_lifecycle() -> void:
	_start("cycle de vie et performances")
	var controller := _controller(0)
	var created := 0
	for index in range(150):
		var alien := controller.enemies.spawn_alien(db.get_profile("alien_small"),
			controller.enemies.config.settings_for("small"),
			Vector2(index % 700, 500))
		if alien != null:
			created += 1
	_check("plafond de population", controller.enemies.enemies.size() <= 130,
		str(controller.enemies.enemies.size()))
	_check("créations comptées", created == controller.enemies.enemies.size())
	var projectiles_before := controller.projectiles.projectiles.size()
	for index in range(600):
		controller.projectiles.spawn_test_bullet(Vector2(10, 10), 0.0, 1, 0, null)
	_check("plafond projectiles", controller.projectiles.projectiles.size() <= 512,
		str(controller.projectiles.projectiles.size()))
	_check("pas de croissance illimitée", controller.projectiles.projectiles.size()
		>= projectiles_before)
	# Destruction totale : toutes les cibles doivent être retirées.
	for value in controller.enemies.enemies.duplicate():
		(value as EnemyAlien).take_damage(999)
	controller.enemies.post_projectiles(2)
	_check("ennemis nettoyés", controller.enemies.enemies.is_empty())
	_check("cibles nettoyées", controller.weapons.targets.size() == 1)
	var summary := controller.enemies.summary()
	_check("résumé sérialisable", summary.has("config") and summary.has("boss")
		and summary.has("waves"))
	_check("pas de nœud de scène par ennemi", controller.enemies.enemies is Array)
	_end()


func _test_levels_and_configs() -> void:
	_start("plusieurs niveaux et configurations")
	for level_x in [0, 2, 4, 30, 64, 127]:
		var controller := _controller(level_x)
		var ok := controller != null and controller.enemies != null
		_check("niveau %d intégré" % level_x, ok)
		if not ok:
			continue
		_check("niveau %d configuré" % level_x,
			controller.enemies.config.level_number == level_x)
		for _index in range(8):
			controller.step()
		_check("niveau %d jouable" % level_x, controller.state.is_playing()
			or controller.state.is_finished())
		_check("niveau %d caméra" % level_x, controller.camera.length() >= 0.0)
	var states := [
		ShipState.create_default(catalog),
		ShipState.create_demo(catalog),
		ShipState.create_catalog_demo(catalog),
	]
	var config_case := 0
	for source in states:
		var controller := _controller(4, source)
		_check("configuration vaisseau %d" % config_case,
			controller != null and controller.enemies != null)
		config_case += 1
	var c4 := _controller(4)
	_check("base niveau 4 construite", c4.enemies.boss.plan.get("interior", "") != "")
	_check("parties niveau 4", c4.enemies.boss.parts.size() >= 1,
		str(c4.enemies.boss.parts.size()))
	_check("ciblage du cœur enregistré", c4.weapons.targets.has(c4.objective))
	_end()


func _test_level_formulas() -> void:
	_start("formules AS3 des 128 niveaux")
	var levels := LevelManager.new()
	# Chemin sans textures : les formules restent, les apparences non.
	var light := EnemyLevelConfig.new()
	light.configure(levels.load_level(30), db, false)
	_check("plan sans apparences", light.appearances.is_empty())
	_check("sans apparences, attackPoint du profil",
		float(light.settings_for("small").get("attackPoint", -1)) == 15.0)
	var all_three := 0
	var indices_match := true
	for level_x in range(128):
		var data := levels.load_level(level_x)
		var config := EnemyLevelConfig.new()
		# Les formules ne regardent pas les textures : composer 128 × 3
		# apparences dominerait la suite sans rien vérifier de plus.
		if not config.configure(data, db, false):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		if config.level_number != level_x:
			indices_match = false
		var reference := _reference_presence(config.seed_value, level_x)
		_check("niveau %d présence AS3" % level_x,
			JSON.stringify(config.presence) == JSON.stringify(reference), str(config.presence))
		# Branche AS3 morte (voir EnemyLevelConfig.configure) : la puissance
		# reste 26 + 20 × niveau et aucune taille n'est doublée.
		_check("niveau %d puissance 26+20×niveau" % level_x,
			config.galaxy_power == 26 + level_x * 20, str(config.galaxy_power))
		if bool(config.presence["small"]) and bool(config.presence["middle"]) \
				and bool(config.presence["big"]):
			all_three += 1
		# `AlienSettings.multiply(2)` doublait PV et dégâts ; les dégâts varient
		# selon les modificateurs tirés par `init`, les PV suffisent donc ici.
		var base_hp := true
		var mismatch := ""
		for key in config.settings:
			var entry := config.settings[key] as Dictionary
			var size_value := int(entry.get("size", 1))
			if int(entry.get("hp", 0)) != _reference_hp(level_x, size_value):
				base_hp = false
				mismatch += "%s hp=%d/%d " % [key,
					int(entry.get("hp", 0)), _reference_hp(level_x, size_value)]
		_check("niveau %d PV de base" % level_x, base_hp, mismatch)
	# La division entière AS3 laisse les trois tailles sur 77 niveaux ; un
	# compteur flottant n'en laisse que 74.
	_check("77 niveaux avec les trois tailles", all_three == 77, str(all_three))
	# Les oracles ci-dessus prennent le numéro de boucle pour le numéro de
	# niveau : ce contrôle rend la correspondance explicite.
	_check("numéros de niveau alignés sur Data/levels.json", indices_match)
	var level_30 := EnemyLevelConfig.new()
	level_30.configure(levels.load_level(30), db, false)
	_check("niveau 30 : trois tailles présentes",
		bool(level_30.presence["small"]) and bool(level_30.presence["middle"])
		and bool(level_30.presence["big"]), str(level_30.presence))
	_end()


func _reference_presence(seed_value: int, level_number: int) -> Dictionary:
	var rng := AS3Random.new(seed_value)
	var presence := {"small": true, "middle": true, "big": true}
	if level_number >= 4:
		# Galaxy.generate : `_loc8_` est un int, donc count²/18 est tronqué.
		var count := int(rng.g() & 7)
		count = int(count * count / 18.0)
		while count > 0:
			var roll := rng.g() & 0x7F
			if roll < 42:
				presence["small"] = false
			elif roll < 84:
				presence["middle"] = false
			else:
				presence["big"] = false
			count -= 1
	elif level_number >= 2:
		presence["big"] = false
	else:
		presence["big"] = false
		presence["middle"] = false
	return presence


func _reference_hp(level_number: int, size_value: int) -> int:
	var multiplier := 1 + mini(int(level_number / 10.0), 3)
	return int(multiplier * maxf(1.0, float(size_value) / 2.0))


func _test_wave_side_order() -> void:
	_start("ordre des tirages de côté")
	var levels := LevelManager.new()
	for level_x in [4, 30, 45, 127]:
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		var rng := AS3Random.new(config.seed_value + 44)
		var count := int(2 + rng.rnd() * 2.0)
		_check("niveau %d nombre de vagues" % level_x, count == config.waves.size(),
			str(config.waves.size()))
		# Wave.init compose dans l'ordre des positions décroissantes, puis trie.
		var ordered := config.waves.duplicate()
		ordered.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
			return float(first.get("trigger", 0)) > float(second.get("trigger", 0)))
		for index in range(mini(count, ordered.size())):
			# Wave.init tire la position de la vague avant sa composition.
			rng.rnd()
			var wave := ordered[index] as Dictionary
			var reference := _reference_wave(int(wave.get("power", 0)), config.presence, rng)
			_check("niveau %d vague %d composition AS3" % [level_x, index + 1],
				JSON.stringify(_wave_counts(wave)) == JSON.stringify(_wave_counts(reference)))
			# Wave.as tire bigSide, puis smallSide, puis midSide.
			_check("niveau %d vague %d côtés AS3" % [level_x, index + 1],
				int(wave.get("bigSide", -1)) == int(reference["bigSide"])
				and int(wave.get("smallSide", -1)) == int(reference["smallSide"])
				and int(wave.get("middleSide", -1)) == int(reference["middleSide"]))
		var global_reference := _reference_wave(
			int(config.global_wave.get("power", 0)), config.presence, rng)
		_check("niveau %d côtés de la vague globale AS3" % level_x,
			int(config.global_wave.get("bigSide", -1)) == int(global_reference["bigSide"])
			and int(config.global_wave.get("smallSide", -1)) == int(global_reference["smallSide"])
			and int(config.global_wave.get("middleSide", -1)) == int(global_reference["middleSide"]))
	_end()


func _reference_wave(power: int, presence: Dictionary, rng: AS3Random) -> Dictionary:
	var remaining := maxi(0, power)
	var big := 0
	var middle := 0
	var small := 0
	if bool(presence["big"]):
		big = int(round(rng.rnd() * (float(remaining) / 16.0)))
		remaining -= big * 16
	if bool(presence["middle"]):
		middle = int(round(rng.rnd() * (float(remaining) / 4.0)))
		remaining -= middle * 4
	if bool(presence["small"]):
		small = int(round(rng.rnd() * float(remaining)))
		remaining -= small
	if bool(presence["small"]):
		small += int(ceil(float(remaining)))
	elif bool(presence["middle"]):
		middle += int(ceil(float(remaining) / 4.0))
	elif bool(presence["big"]):
		big += int(ceil(float(remaining) / 16.0))
	return {
		"big": big, "middle": middle, "small": small,
		"bigSide": rng.g(), "smallSide": rng.g(), "middleSide": rng.g(),
	}


func _wave_counts(wave: Dictionary) -> Dictionary:
	return {
		"big": int(wave.get("big", 0)),
		"middle": int(wave.get("middle", 0)),
		"small": int(wave.get("small", 0)),
	}


func _test_boss_reference() -> void:
	_start("base-boss comparée à AlienBaseGenerator")
	var levels := LevelManager.new()
	for level_x in [3, 17, 30, 45, 64, 127]:
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		var reference := _reference_boss(config.seed_value, level_x)
		var parts: Array = config.boss.get("parts", [])
		_check("niveau %d nombre de parties" % level_x,
			parts.size() == (reference["parts"] as Array).size(),
			"%d != %d" % [parts.size(), (reference["parts"] as Array).size()])
		var same := true
		for index in range(mini(parts.size(), (reference["parts"] as Array).size())):
			var actual := parts[index] as Dictionary
			var expected := (reference["parts"] as Array)[index] as Dictionary
			if str(actual.get("profile", "")) != str(expected.get("profile", "")) \
					or not _same_offsets(actual.get("offset", []), expected.get("offset", [])):
				same = false
		_check("niveau %d parties AS3" % level_x, same)
		_check("niveau %d côtés AS3" % level_x,
			_same_sides(config.boss.get("sideParts", []), reference["sideParts"]))
		_check("niveau %d blocs de base" % level_x,
			int(config.boss.get("baseBlocks", -1)) == int(reference["baseBlocks"]))
	_end()


func _same_offsets(a: Variant, b: Variant) -> bool:
	var left := a as Array
	var right := b as Array
	if left.size() != right.size():
		return false
	for index in range(left.size()):
		if absf(float(left[index]) - float(right[index])) > 0.001:
			return false
	return true


func _same_sides(a: Variant, b: Variant) -> bool:
	var left := a as Array
	var right := b as Array
	if left.size() != right.size():
		return false
	for index in range(left.size()):
		var first := left[index] as Dictionary
		var second := right[index] as Dictionary
		if str(first.get("side", "")) != str(second.get("side", "")) \
				or not _same_offsets(first.get("offset", []), second.get("offset", [])) \
				or absf(float(first.get("scaleX", 1)) - float(second.get("scaleX", 1))) > 0.001:
			return false
	return true


func _reference_boss(seed_value: int, level_number: int) -> Dictionary:
	var rng := AS3Random.new(seed_value)
	# generateBaseHere : `_loc10_` est un int, chaque ajout est tronqué.
	var count_parts := -1.0
	count_parts = float(int(count_parts + minf(float(level_number) / 2.0, 5.0)))
	count_parts = float(int(count_parts + minf(float(level_number) / 8.0, 5.0)))
	count_parts = float(int(count_parts + minf(float(level_number) / 16.0, 5.0)))
	count_parts = float(int(count_parts + minf(float(level_number) / 32.0, 5.0)))
	var rolls: Array = []
	var base_blocks := 0
	var remaining := int(count_parts)
	while remaining > 0:
		var roll := rng.g() & 0xFF
		if roll < 50:
			rolls.append("lair_egg")
		elif roll < 170:
			rolls.append("lair_shoot")
		else:
			base_blocks += 1
		remaining -= 1
	if level_number > 1:
		rolls.insert(rng.g() % (rolls.size() + 1), "lair_shoot")
	var queue: Array = []
	for index in range(rolls.size() - 1, -1, -1):
		queue.append(rolls[index])
	for _index in range(base_blocks):
		queue.append("lair_base")
	var parts: Array = []
	var sides: Array = []
	var cur_x := 1
	var cur_y := 0
	var latest_x := 0
	var latest_y := 0
	var eyes_defined := false
	for part_id in queue:
		parts.append({"profile": str(part_id), "offset": [cur_x * 60, cur_y * 55]})
		if cur_x != 0:
			parts.append({"profile": str(part_id), "offset": [-cur_x * 60, cur_y * 55]})
		if latest_y != cur_y:
			_reference_side(sides, latest_x, latest_y, rng, eyes_defined)
			eyes_defined = true
			latest_y = cur_y
		latest_x = cur_x
		cur_x += 1
		if cur_x > 2 + rng.g() % mini(6, 2 + int(level_number / 8.0)):
			cur_x = 0
			cur_y += 1
	_reference_side(sides, latest_x, latest_y, rng, eyes_defined)
	return {"parts": parts, "sideParts": sides, "baseBlocks": base_blocks}


func _reference_side(sides: Array, latest_x: int, latest_y: int,
		rng: AS3Random, eyes_defined: bool) -> void:
	# addSides() : eyeLX vaut NaN au premier appel, donc aucun rnd() consommé.
	if eyes_defined:
		rng.rnd()
	sides.append({"side": "left", "offset": [-latest_x * 60 - 45, latest_y * 55],
		"scaleX": 1})
	sides.append({"side": "right", "offset": [latest_x * 60 + 45, latest_y * 55],
		"scaleX": -1})


func _test_appearances() -> void:
	_start("apparences des aliens par niveau")
	var levels := LevelManager.new()
	var fixed_textures := {"small": 33, "middle": 36, "big": 38}
	var first_images := {}
	for level_x in [4, 30, 45, 127]:
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		var expected_eyes := _reference_eyes_seed(config.seed_value)
		for key in ["small", "middle", "big"]:
			var appearance: Dictionary = config.appearance_for(key)
			if not bool(config.presence.get(key, false)):
				_check("niveau %d %s sans apparence" % [level_x, key], appearance.is_empty())
				continue
			var texture := appearance.get("texture", null) as Texture2D
			_check("niveau %d %s texture générée" % [level_x, key], texture != null)
			if texture == null:
				continue
			_check("niveau %d %s frame des yeux AS3" % [level_x, key],
				int(appearance.get("eyesSeed", -1)) == expected_eyes)
			var settings := config.settings_for(key)
			_check("niveau %d %s attackPoint de l'apparence" % [level_x, key],
				float(settings.get("attackPoint", -1))
				== float(appearance.get("attackPoint", -2)))
			var image := texture.get_image()
			var fixed := HangarAssets.texture(int(fixed_textures[key]), 0)
			_check("niveau %d %s corps régénéré" % [level_x, key],
				image != null and fixed != null
				and image.get_data() != fixed.get_image().get_data())
			var signature := image.get_data() if image != null else PackedByteArray()
			if first_images.has(key):
				_check("niveau %d %s apparence propre au niveau" % [level_x, key],
					first_images[key] != signature)
			else:
				first_images[key] = signature
	var data := levels.load_level(30)
	var a := EnemyLevelConfig.new()
	var b := EnemyLevelConfig.new()
	EnemyLevelConfig.clear_appearance_cache()
	a.configure(data, db)
	EnemyLevelConfig.clear_appearance_cache()
	b.configure(data, db)
	var image_a := (a.appearance_for("small").get("texture", null) as Texture2D)
	var image_b := (b.appearance_for("small").get("texture", null) as Texture2D)
	_check("même seed = même apparence", image_a != null and image_b != null
		and image_a.get_image().get_data() == image_b.get_image().get_data())
	# Cache d'apparences : un second niveau identique réutilise la texture
	# composée (même objet) et réaligne attackPoint dans les réglages.
	EnemyLevelConfig.clear_appearance_cache()
	var cached := EnemyLevelConfig.new()
	cached.configure(data, db)
	var cached_texture := cached.appearance_for("small").get("texture", null) as Texture2D
	var cached_attack := float(cached.appearance_for("small").get("attackPoint", 0.0))
	var cached_arms := (cached.appearance_for("big").get("arms", []) as Array).size()
	var hit := EnemyLevelConfig.new()
	hit.configure(data, db)
	_check("cache : apparence réutilisée",
		cached_texture != null
		and hit.appearance_for("small").get("texture", null) == cached_texture
		and float(hit.settings_for("small").get("attackPoint", -1.0)) == cached_attack)
	# Les dictionnaires rendus à l'appelant sont des copies : les modifier ne
	# doit pas contaminer l'entrée mémorisée.
	hit.appearance_for("small")["attackPoint"] = -999.0
	(hit.appearance_for("big")["arms"] as Array).clear()
	var isolated := EnemyLevelConfig.new()
	isolated.configure(data, db)
	var isolated_appearance: Dictionary = isolated.appearance_for("small")
	_check("cache : copie isolée",
		float(isolated_appearance.get("attackPoint", 0.0)) == cached_attack
		and (isolated.appearance_for("big").get("arms", []) as Array).size() == cached_arms
		and isolated_appearance.get("texture", null) == cached_texture)
	# Cache borné : la première entrée est évincée au-delà de la limite.
	EnemyLevelConfig.clear_appearance_cache()
	var oldest := EnemyLevelConfig.new()
	oldest.configure(levels.load_level(4), db)
	var oldest_seed := oldest.seed_value
	var last_seed := 0
	for level_x in [30, 45, 127, 6, 7, 8]:
		var extra := EnemyLevelConfig.new()
		extra.configure(levels.load_level(level_x), db)
		last_seed = extra.seed_value
	var kept_seeds: Array = []
	for key_value in EnemyLevelConfig._appearance_cache.keys():
		kept_seeds.append(int(str(key_value).split(":")[0]))
	_check("cache : borne FIFO",
		EnemyLevelConfig._appearance_cache.size() == EnemyLevelConfig.APPEARANCE_CACHE_LIMIT
		and not kept_seeds.has(oldest_seed) and kept_seeds.has(last_seed))
	EnemyLevelConfig.clear_appearance_cache()
	_end()


func _reference_eyes_seed(seed_value: int) -> int:
	# recreateTextures : 6 rnd() (matrice de fond), 1 g() (tileset),
	# 6 rnd() (aliensColor), 1 g() (handFrame du cou), puis _loc10_.
	var rng := AS3Random.new(seed_value + EnemyLevelConfig.TEXTURE_SEED_OFFSET)
	for _index in range(6):
		rng.rnd()
	rng.g()
	for _index in range(6):
		rng.rnd()
	rng.g()
	return rng.g()


func _test_assets() -> void:
	_start("ressources graphiques ennemies")
	for animation_id in [33, 36, 38, 40, 42, 82, 83, 117, 118, 121, 122,
			123, 124, 125, 126, 127, 176, 177, 183, 184, 186, 187, 188]:
		var texture := HangarAssets.texture(animation_id, 0)
		_check("texture %d" % animation_id, texture != null)
	var alien := db.get_profile("alien_big")
	for part in alien.get("parts", []):
		_check("main animation %d" % int(part), HangarAssets.texture(int(part), 0) != null)
	for animation_id in [121, 122, 123]:
		var profile := db.get_profile("lair_egg" if animation_id == 121
			else ("lair_shoot" if animation_id == 122 else "lair_base"))
		_check("animation partie %d" % animation_id,
			HangarAssets.texture(int(profile.get("texture", 0)), 1) != null)
	_check("police de bannière", HangarAssets.font() != null)
	_end()


func _test_determinism() -> void:
	_start("déterminisme et répétabilité")
	var a := _controller(30)
	var b := _controller(30)
	_check("mêmes vagues", a.enemies.config.waves == b.enemies.config.waves)
	_check("même boss", a.enemies.config.boss == b.enemies.config.boss)
	_check("même caméra initiale", a.camera.is_equal_approx(b.camera))
	_check("même nombre de parties", a.enemies.boss.parts.size() == b.enemies.boss.parts.size())
	var alien_a := a.enemies.spawn_alien(db.get_profile("alien_small"),
		a.enemies.config.settings_for("small"), Vector2(100, a.camera.y + 100))
	var alien_b := b.enemies.spawn_alien(db.get_profile("alien_small"),
		b.enemies.config.settings_for("small"), Vector2(100, b.camera.y + 100))
	_check("mêmes paramètres alien", alien_a != null and alien_b != null
		and alien_a.hp == alien_b.hp and alien_a.speed == alien_b.speed
		and alien_a.attack_speed == alien_b.attack_speed
		and alien_a.delay == alien_b.delay)
	_check("seed fixe", a.enemies.config.seed_value == b.enemies.config.seed_value)
	_end()




func _simulation_runtime_matches(report: Dictionary, level_x: int,
		controller: GameController) -> bool:
	## Compare la ligne de simulation aux objets runtime réels (config, ennemis,
	## espions, parties du boss et cœur) pour un niveau donné.
	var rows: Array = report.get("levels", [])
	if level_x < 0 or level_x >= rows.size():
		return false
	var row: Dictionary = rows[level_x]
	if int(row.get("level", -1)) != level_x:
		return false
	var config: EnemyLevelConfig = controller.enemies.config
	if config.level_number != level_x \
			or config.level_y != int(row.get("y", 0)):
		return false
	var scales: Dictionary = row.get("balanceScales", {})
	if absf(float(scales.get("enemyHp", -1.0)) - config.enemy_hp_scale) > 0.001 \
			or absf(float(scales.get("enemyDamage", -1.0)) - config.enemy_damage_scale) > 0.001 \
			or absf(float(scales.get("bossHp", -1.0)) - config.boss_hp_scale) > 0.001:
		return false
	var units: Array = row.get("enemyUnits", [])
	if units.is_empty():
		return false
	var current_total := 0.0
	var base_total := 0.0
	for value in units:
		if not (value is Dictionary):
			return false
		var unit := value as Dictionary
		var size_key := str(unit.get("size", ""))
		var role := str(unit.get("role", "plain"))
		var count := int(unit.get("count", 0))
		if count <= 0 or not ["small", "middle", "big"].has(size_key) \
				or not ["plain", "fast", "tank", "ranged", "support"].has(role):
			return false
		var settings := config.settings_for(size_key).duplicate(true)
		var profile_id := "alien_" + (size_key if role == "plain" else role)
		var profile := db.get_profile(profile_id)
		if profile.is_empty():
			return false
		var runtime := EnemyAlien.new()
		runtime.setup_alien(profile, settings, Vector2.ZERO, AS3Random.new(1), 0,
			config.enemy_hp_scale, config.enemy_damage_scale)
		var neutral := EnemyAlien.new()
		neutral.setup_alien(profile, settings, Vector2.ZERO, AS3Random.new(1), 0,
			1.0, 1.0)
		if runtime.max_hp != int(unit.get("hp", -1)) \
				or runtime.damage != int(unit.get("damage", -1)) \
				or runtime.delay != int(unit.get("delay", -1)):
			return false
		current_total += float(count * runtime.max_hp)
		base_total += float(count * neutral.max_hp)
	var spies: Array = controller.enemies.spies
	if spies.size() != int(row.get("setupSpies", -1)):
		return false
	var spy_base_hp := 5 + int(float(config.level_number) / 2.0)
	var spy_total := 0.0
	for value in spies:
		var spy := value as EnemySpy
		if spy == null or spy.max_hp != spy_base_hp or spy.hp != spy_base_hp:
			return false
		spy_total += float(spy.max_hp)
	if absf(current_total + spy_total - float(row.get("enemyHp", -1.0))) > 0.001 \
			or absf(base_total + spy_total - float(row.get("baseEnemyHp", -1.0))) > 0.001:
		return false
	var boss: BossController = controller.enemies.boss
	if boss == null or boss.heart == null:
		return false
	var part_base: Array = row.get("bossPartHpBase", [])
	if boss.parts.size() != part_base.size() \
			or boss.parts.size() != int(row.get("bossParts", -1)):
		return false
	var runtime_part_total := 0.0
	var base_part_total := 0.0
	for index in range(boss.parts.size()):
		var part := boss.parts[index] as BossPart
		var base_hp := int(part_base[index])
		var expected_hp := base_hp
		if absf(float(config.boss_hp_scale) - 1.0) > 0.001:
			expected_hp = maxi(1, int(ceil(float(base_hp) * float(config.boss_hp_scale))))
		if part == null or part.max_hp != expected_hp or part.hp != expected_hp:
			return false
		runtime_part_total += float(part.max_hp)
		base_part_total += float(base_hp)
	if absf(runtime_part_total - float(row.get("bossPartsHpScaled", -1.0))) > 0.001 \
			or absf(base_part_total - float(row.get("bossPartsHp", -1.0))) > 0.001:
		return false
	if boss.heart.max_hp != int(row.get("heartHp", -1)) or boss.heart.max_hp != 25:
		return false
	return absf(runtime_part_total + float(boss.heart.max_hp) \
		- float(row.get("bossHp", -1.0))) <= 0.001


func _test_balance_scales() -> void:
	_start("échelles d'équilibrage")
	var simulation_report: Dictionary = load("res://scripts/audit/balance_simulation.gd").new().run()
	var simulation_levels: Array = simulation_report.get("levels", [])
	var sampled := [0, 7, 16, 17, 52, 61, 120, 126, 127]
	var levels := LevelManager.new()
	var bad := 0
	for level_x in sampled:
		var level_y := MapModel.level_center_y(level_x)
		var data := levels.load_level(level_x, level_y)
		var config := EnemyLevelConfig.new()
		if not config.configure(data, db):
			bad += 1
			continue
		var override: Dictionary = data.get("balanceOverride", {})
		var hp := float(override.get("enemyHpScale", 1.0))
		var dmg := float(override.get("enemyDamageScale", 1.0))
		var boss := float(override.get("bossHpScale", 1.0))
		if absf(config.enemy_hp_scale - hp) > 0.001 \
				or absf(config.enemy_damage_scale - dmg) > 0.001 \
				or absf(config.boss_hp_scale - boss) > 0.001:
			bad += 1
		var summary := config.summary()
		var scales: Dictionary = summary.get("balanceScales", {})
		if absf(float(scales.get("enemyHp", 0.0)) - hp) > 0.001 \
				or absf(float(scales.get("enemyDamage", 0.0)) - dmg) > 0.001 \
				or absf(float(scales.get("bossHp", 0.0)) - boss) > 0.001:
			bad += 1
		if level_x >= simulation_levels.size():
			bad += 1
		else:
			var sim_row: Dictionary = simulation_levels[level_x]
			var sim_scales: Dictionary = sim_row.get("balanceScales", {})
			if int(sim_row.get("level", -1)) != level_x \
					or absf(float(sim_scales.get("enemyHp", 0.0)) - hp) > 0.001 \
					or absf(float(sim_scales.get("enemyDamage", 0.0)) - dmg) > 0.001 \
					or absf(float(sim_scales.get("bossHp", 0.0)) - boss) > 0.001:
				bad += 1
	_check("configs : échelles des overrides (9 niveaux témoins)",
		bad == 0 and bool(simulation_report.get("ok", false))
		and simulation_levels.size() == 128, str(bad))
	var data0 := levels.load_level(0, 0)
	var free_config := EnemyLevelConfig.new()
	_check("config sans override = 1.0", free_config.configure(data0, db)
		and is_equal_approx(free_config.enemy_hp_scale, 1.0)
		and is_equal_approx(free_config.enemy_damage_scale, 1.0)
		and is_equal_approx(free_config.boss_hp_scale, 1.0))
	var clamped_data := data0.duplicate(true)
	clamped_data["balanceOverride"] = {
		"enemyHpScale": 9.0, "enemyDamageScale": 0.01,
		"bossHpScale": 5.0,
	}
	var clamped := EnemyLevelConfig.new()
	_check("échelles bornées [0.25 ; 4.0]", clamped.configure(clamped_data, db)
		and is_equal_approx(clamped.enemy_hp_scale, 4.0)
		and is_equal_approx(clamped.enemy_damage_scale, 0.25)
		and is_equal_approx(clamped.boss_hp_scale, 4.0),
		"%.2f / %.2f / %.2f" % [clamped.enemy_hp_scale,
			clamped.enemy_damage_scale, clamped.boss_hp_scale])
	var data17 := levels.load_level(16, 0)
	var farm := EnemyLevelConfig.new()
	_check("Faille : échelles remises à 1.0", farm.configure_farm(data17, db, 123)
		and is_equal_approx(farm.enemy_hp_scale, 1.0)
		and is_equal_approx(farm.enemy_damage_scale, 1.0)
		and is_equal_approx(farm.boss_hp_scale, 1.0))
	var c17 := _controller(16, null, MapModel.level_center_y(16))
	_check("contrôleur 17 : config 0.30 et simulation exacte",
		is_equal_approx(c17.enemies.config.enemy_hp_scale, 0.30)
		and is_equal_approx(c17.enemies.config.enemy_damage_scale, 0.30)
		and is_equal_approx(c17.enemies.config.boss_hp_scale, 0.30)
		and _simulation_runtime_matches(simulation_report, 16, c17))
	var settings17 := c17.enemies.config.settings_for("big").duplicate(true)
	var base_hp17 := int(settings17.get("hp", 1))
	var base_dmg17 := int(settings17.get("damage", 1))
	var alien17 := c17.enemies.spawn_alien(db.get_profile("alien_big"),
		settings17, c17.ship.position + Vector2(120, 0))
	_check("alien niveau 17 : PV et dégâts x0.30",
		alien17 != null
		and alien17.hp == maxi(1, int(ceil(float(base_hp17) * 0.30)))
		and alien17.max_hp == alien17.hp
		and alien17.damage == maxi(1, int(ceil(float(base_dmg17) * 0.30))),
		"PV %d/%d dégâts %d/%d" % [
			alien17.hp if alien17 != null else -1, base_hp17,
			alien17.damage if alien17 != null else -1, base_dmg17])
	# Arrondi runtime : un petit ennemi garde au moins 1 PV et 1 dégât.
	var small17_settings := c17.enemies.config.settings_for("small").duplicate(true)
	var small17 := c17.enemies.spawn_alien(db.get_profile("alien_small"),
		small17_settings, c17.ship.position + Vector2(-120, 0))
	_check("alien niveau 17 : petit ennemi arrondi ceil()",
		small17 != null
		and small17.hp == maxi(1, int(ceil(float(int(small17_settings.get("hp", 1))) * 0.30)))
		and small17.damage == maxi(1, int(ceil(float(int(small17_settings.get("damage", 1))) * 0.30))),
		"PV %d dégâts %d" % [small17.hp if small17 != null else -1,
			small17.damage if small17 != null else -1])
	var from_boss17 := c17.enemies._spawn_small_from_boss(
		c17.ship.position + Vector2(0, 100), 0.0)
	_check("spawn depuis le boss : échelles appliquées",
		from_boss17 != null
		and from_boss17.hp == maxi(1, int(ceil(float(int(small17_settings.get("hp", 1))) * 0.30)))
		and from_boss17.damage == maxi(1, int(ceil(float(int(small17_settings.get("damage", 1))) * 0.30))))
	var c127 := _controller(126, null, MapModel.level_center_y(126))
	var settings127 := c127.enemies.config.settings_for("middle").duplicate(true)
	var base_hp127 := int(settings127.get("hp", 1))
	var base_dmg127 := int(settings127.get("damage", 1))
	var scale_hp127 := c127.enemies.config.enemy_hp_scale
	var scale_dmg127 := c127.enemies.config.enemy_damage_scale
	var scale_boss127 := c127.enemies.config.boss_hp_scale
	var alien127 := c127.enemies.spawn_alien(db.get_profile("alien_middle"),
		settings127, c127.ship.position + Vector2(120, 0))
	_check("alien niveau 127 : override facile (1.15 / 3.047 / 1.15)",
		alien127 != null
		and is_equal_approx(scale_hp127, 1.15)
		and is_equal_approx(scale_dmg127, 3.047)
		and is_equal_approx(scale_boss127, 1.15)
		and alien127.hp == maxi(1, int(ceil(float(base_hp127) * scale_hp127)))
		and alien127.damage == maxi(1, int(ceil(float(base_dmg127) * scale_dmg127))),
		"échelles %s/%s/%s PV %d/%d dégâts %d/%d" % [
			str(scale_hp127), str(scale_dmg127), str(scale_boss127),
			alien127.hp if alien127 != null else -1, base_hp127,
			alien127.damage if alien127 != null else -1, base_dmg127])
	var tank_profile := db.get_profile("alien_tank")
	var tank_settings := {
		"size": 1, "hp": 20, "damage": 10, "wavePower": 0.1,
		"waveFrequ": 0.1, "speed": 0.2, "attackSpeed": 0.4, "range": 50,
		"delay": 180, "isShoot": false, "isCamicadze": false, "attackPoint": 15.0,
	}
	var unscaled := EnemyAlien.new()
	unscaled.setup_alien(tank_profile, tank_settings, Vector2.ZERO,
		AS3Random.new(7), 0, 1.0, 1.0)
	var scaled := EnemyAlien.new()
	scaled.setup_alien(tank_profile, tank_settings, Vector2.ZERO,
		AS3Random.new(7), 0, 0.5, 0.5)
	var expected_hp := maxi(1, int(ceil(float(maxi(1, int(ceil(20.0 * 0.5))))
		* EnemyAlien.TANK_HP_SCALE)))
	var expected_damage := 5 + maxi(1, int(ceil(5.0 * 0.35)))
	_check("rôle résistant : échelle appliquée avant le rôle",
		scaled.hp == expected_hp and scaled.damage == expected_damage
		and unscaled.hp == maxi(1, int(ceil(20.0 * EnemyAlien.TANK_HP_SCALE)))
		and unscaled.damage == 10 + maxi(1, int(ceil(10.0 * 0.35))),
		"PV %d/%d dégâts %d/%d" % [scaled.hp, expected_hp,
			scaled.damage, expected_damage])
	var boss17_plan: Array = c17.enemies.boss.plan.get("parts", [])
	var boss17_ok := not boss17_plan.is_empty() \
		and c17.enemies.boss.parts.size() == boss17_plan.size()
	if boss17_ok:
		for index in range(boss17_plan.size()):
			var entry: Dictionary = boss17_plan[index]
			var part := c17.enemies.boss.parts[index] as BossPart
			var expected := maxi(1, int(ceil(float(int(entry.get("hp", 1))) * 0.30)))
			if part == null or part.max_hp != expected or part.hp != expected:
				boss17_ok = false
				break
	_check("parties du boss niveau 17 : PV x0.30", boss17_ok)
	var boss127_plan: Array = c127.enemies.boss.plan.get("parts", [])
	var boss127_ok := not boss127_plan.is_empty() \
		and c127.enemies.boss.parts.size() == boss127_plan.size()
	if boss127_ok:
		for index in range(boss127_plan.size()):
			var entry: Dictionary = boss127_plan[index]
			var part := c127.enemies.boss.parts[index] as BossPart
			var expected := maxi(1, int(ceil(float(int(entry.get("hp", 1))) * scale_boss127)))
			if part == null or part.max_hp != expected or part.hp != expected:
				boss127_ok = false
				break
	_check("parties du boss niveau 127 : override facile et simulation exacte",
		boss127_ok and _simulation_runtime_matches(simulation_report, 126, c127))
	var c3 := _controller(2, null, MapModel.level_center_y(2))
	var boss3_plan: Array = c3.enemies.boss.plan.get("parts", [])
	var boss3_ok := not boss3_plan.is_empty() \
		and c3.enemies.boss.parts.size() == boss3_plan.size()
	if boss3_ok:
		for index in range(boss3_plan.size()):
			var entry: Dictionary = boss3_plan[index]
			var part := c3.enemies.boss.parts[index] as BossPart
			if part == null or part.max_hp != int(entry.get("hp", 0)):
				boss3_ok = false
				break
	_check("parties du boss niveau 3 : PV d'origine et simulation exacte",
		boss3_ok and _simulation_runtime_matches(simulation_report, 2, c3))
	_end()

func _has_event(events: Array, kind: String) -> bool:
	for value in events:
		if value is Dictionary and str((value as Dictionary).get("type", "")) == kind:
			return true
	return false


func _event_count(events: Array, kind: String, target_id: String = "") -> int:
	var total := 0
	for value in events:
		if not value is Dictionary:
			continue
		var entry := value as Dictionary
		if str(entry.get("type", "")) == kind \
				and (target_id.is_empty() \
					or str(entry.get("target", "")) == target_id):
			total += 1
	return total


func _place_module(controller: GameController, module: GameShipModule,
		at: Vector2, rotation: float = 0.0) -> void:
	## Place le vaisseau pour que `module` soit exactement en `at`, puis recale
	## les cibles comme le fait GameController.step().
	controller.ship.rotation = rotation
	controller.ship.position = at - module.local_offset.rotated(rotation)
	controller.ship.velocity = Vector2.ZERO
	controller.ship.update_module_positions()
	controller.enemies.sync_module_targets()


func _module_target(controller: GameController,
		module: GameShipModule) -> ShipModuleTarget:
	for value in controller.enemies.module_targets:
		var target := value as ShipModuleTarget
		if target != null and target.module == module:
			return target
	return null
