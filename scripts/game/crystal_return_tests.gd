extends Node
## Vérifie les cristaux en partie et leur sauvegarde au retour au hangar.
## Lancer : godot --headless --path . -- --verify-crystal-return

const TEST_ROOT := "res://.crystal-return-test-%d"

var checks := 0
var failures: Array[String] = []
var test_dir := ""
var host: Control
var catalog: ModuleCatalog
var _fx_before := true
var _music_before := true


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool, detail: String = "") -> void:
	checks += 1
	if not condition:
		var text := label if detail.is_empty() else "%s (%s)" % [label, detail]
		failures.append(text)
		push_error("[CrystalReturn] " + text)


func _run() -> void:
	## Scénarios de progression, pas d'audio : aucune lecture de fixture ne
	## doit rester référencée après `quit`.
	_fx_before = Audio.fx_enabled
	_music_before = Audio.music_enabled
	Audio.fx_enabled = false
	Audio.music_enabled = false
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	test_dir = TEST_ROOT % Time.get_ticks_usec()
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(test_dir)):
		push_error("[CrystalReturn] répertoire de test déjà présent")
		get_tree().quit(1)
		return
	var error := DirAccess.make_dir_absolute(ProjectSettings.globalize_path(test_dir))
	if error != OK:
		push_error("[CrystalReturn] création du profil isolé impossible : %s" % error_string(error))
		get_tree().quit(1)
		return
	catalog = ModuleCatalog.new()
	_check("catalogue disponible", catalog.loaded)
	if not catalog.loaded:
		_finish()
		return
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	Router.set_host(host)
	for scenario in ["intact", "lost", "recovered", "victory", "defeat"]:
		await _test_return(scenario)
	await _test_victory_leftovers()
	await _test_victory_after_drop()
	await _test_crew_generation()
	await _test_crew_recovery()
	await _test_container_persistence_flow()
	await _test_defeat_ok_button()
	await _finish()


func _test_return(scenario: String) -> void:
	var path := test_dir.path_join(scenario + ".json")
	var profile := ShipState.create_default(catalog)
	profile.crystals = 10
	# Deux grappins permettent de vérifier la récupération après destruction.
	var extra_grabber: ShipModule = null
	for module in profile.get_store_modules():
		if module.type_id == 25:
			extra_grabber = module
			break
	_check(scenario + ": grappin supplémentaire disponible", extra_grabber != null)
	if extra_grabber == null:
		return
	var placement := profile.place_from_store(extra_grabber.id, Vector2i(3, 2))
	_check(scenario + ": deuxième grappin installé", bool(placement.get("ok", false)))
	if not bool(placement.get("ok", false)):
		return
	if not Router.goto("game", {"state": profile, "savePath": path, "returnRoute": "hangar"}):
		_check(scenario + ": lancement du jeu", false)
		return
	var game := Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check(scenario + ": contrôleur disponible", false)
		return
	game.set_process(false)
	var controller := game.controller
	controller.environment.resources.clear()
	var grabbers := controller.ship.grabbers()
	_check(scenario + ": deux grappins actifs", grabbers.size() == 2)
	if grabbers.size() != 2:
		return
	var first := grabbers[0] as GameShipModule
	var second := grabbers[1] as GameShipModule
	_collect(controller, first, "res_C")
	_collect(controller, first, "res_C")
	_collect(controller, first, "res_R")
	_collect(controller, second, "res_C")
	_check(scenario + ": compteur au ramassage", controller.crystals_display() == 13)
	_check(scenario + ": solde non crédité deux fois en vol", profile.crystals == 10)
	if scenario in ["lost", "recovered"]:
		var result := controller.damage_ship_module(first.id, first.hp)
		_check(scenario + ": grappin détruit", bool(result.get("destroyed", false)))
		_check(scenario + ": seuls ses cristaux sont retirés", controller.crystals_display() == 11 \
			and controller.environment.crystals_collected == 1 and controller.state.crystals_collected == 1)
		var dropped := result.get("drops", []) as Array
		_check(scenario + ": cristaux et ressource colorée lâchés", dropped.count("res_C") == 2 \
			and dropped.count("res_R") == 1)
		_check(scenario + ": butin stocké décrémenté après destruction",
			controller.environment.resources_stored == 1)
		controller.damage_ship_module(first.id, 1)
		_check(scenario + ": destruction répétée sans double retrait", controller.crystals_display() == 11)
		if scenario == "recovered":
			var recovered: ResourceNode = null
			for node in controller.environment.resources:
				if node.kind == "res_C" and node.state == "moving":
					recovered = node
					break
			_check(scenario + ": cristal lâché récupérable", recovered != null)
			if recovered != null:
				recovered.state = "tractor"
				recovered.module_id = second.id
				recovered.position = second.position
				controller.environment.update(controller.ship, controller.state)
				_check(scenario + ": compteur après récupération", controller.crystals_display() == 12)
	var expected := 13
	if scenario == "lost":
		expected = 11
	elif scenario == "recovered":
		expected = 12
	if scenario == "victory":
		controller.state.win()
		var reward := controller.state.reward_crystals
		var options: Array = game.get("_reward_options")
		_check(scenario + ": choix de récompense disponible", not options.is_empty())
		if options.is_empty():
			return
		expected += reward
		game.call("_claim_reward", 0)
	elif scenario == "defeat":
		controller.state.lose("test")
		game.call("_return_to_hangar")
	else:
		if scenario == "intact":
			game.call("handle_app_pause")
			var paused_before := bool(game.get("_paused"))
			var resumed := bool(game.call("handle_back"))
			_check(scenario + ": reprise après pause d'arrière-plan",
				paused_before and resumed and not bool(game.get("_paused"))
					and not bool(game.get("_leaving")),
				"avant=%s repris=%s paused=%s leaving=%s" % [paused_before,
					resumed, game.get("_paused"), game.get("_leaving")])
			game.call("_begin_pointer", GameUI.BACK_RECT.get_center())
			_check(scenario + ": flèche rouge sans menu de pause",
				not bool(game.get("_paused")) and bool(game.get("_leaving")),
				"paused=%s leaving=%s" % [game.get("_paused"), game.get("_leaving")])
		elif scenario == "lost":
			game.call("_handle_escape")
			_check(scenario + ": Échap sans menu de pause",
				not bool(game.get("_paused")) and bool(game.get("_leaving")),
				"paused=%s leaving=%s" % [game.get("_paused"), game.get("_leaving")])
		elif scenario == "recovered":
			var handled := bool(game.call("handle_back"))
			_check(scenario + ": retour Android sans menu de pause",
				handled and not bool(game.get("_paused")) and bool(game.get("_leaving")),
				"handled=%s paused=%s leaving=%s" % [handled,
					game.get("_paused"), game.get("_leaving")])
		else:
			game.call("_return_to_hangar")
	# Un second appel ne doit pas créditer une deuxième fois le chargement.
	game.call("_apply_loot")
	_check(scenario + ": crédit exact et unique", profile.crystals == expected)
	_check(scenario + ": compteur cohérent pendant la transition", controller.crystals_display() == expected)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(scenario + ": retour au hangar", Router.current_route == "hangar")
	_check(scenario + ": chemin isolé transmis", Router.current_screen != null \
		and str(Router.current_screen.get("_save_path")) == path)
	var reloaded := ShipState.new(catalog)
	_check(scenario + ": profil isolé relu", reloaded.load_from_file(path))
	_check(scenario + ": solde sauvegardé", reloaded.crystals == expected)
	_check(scenario + ": cristal coloré inchangé par le correctif", reloaded.crystals_r \
		== (1 if scenario in ["lost", "recovered"] else 2))
	if scenario == "victory":
		var hangar_screen := Router.current_screen
		hangar_screen.call("_on_shop_requested")
		await get_tree().process_frame
		_check(scenario + ": boutique ouverte depuis le hangar", Router.current_route == "shop")
		var shop := Router.current_screen
		var shop_state = shop.call("get_state") \
			if shop != null and shop.has_method("get_state") else null
		_check(scenario + ": solde des cristaux du niveau dans la boutique",
			shop_state is ShipState and shop_state == profile
			and shop_state.crystals == expected,
			"%d attendu" % expected)


func _test_victory_leftovers() -> void:
	## Une victoire récupère les matériaux encore sur la planète, en plus du
	## chargement des grappins, et ne les compte qu'une fois.
	var path := test_dir.path_join("leftovers.json")
	var profile := ShipState.create_default(catalog)
	profile.crystals = 5
	if not Router.goto("game", {"state": profile, "savePath": path, "returnRoute": "hangar"}):
		_check("butin restant : lancement du jeu", false)
		return
	var game := Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check("butin restant : contrôleur disponible", false)
		return
	game.set_process(false)
	var controller := game.controller
	controller.environment.resources.clear()
	var kinds := ["res_C", "res_C", "res_R", "res_G", "res_B", "res_cont",
		"res_aust", "res_enginer", "res_f"]
	for index in range(kinds.size()):
		var node := ResourceNode.new()
		node.setup(str(kinds[index]), Vector2(120.0 + index * 9.0, 90.0))
		if index == 0:
			node.state = "moving"
		elif index == 1:
			node.state = "tractor"
		controller.environment.resources.append(node)
	var grabbers := controller.ship.grabbers()
	_check("butin restant : grappin disponible", not grabbers.is_empty())
	if grabbers.is_empty():
		return
	_collect(controller, grabbers[0] as GameShipModule, "res_B")
	_check("butin restant : chargement compté",
		controller.environment.resources_stored == 1,
		str(controller.environment.resources_stored))
	var reward := controller.state.reward_crystals
	controller.state.win()
	var total_reward := int(profile.pending_reward.get("crystals", 0))
	_check("butin restant : bonus de performance ajouté à la récompense",
		total_reward == reward + 5,
		"%d / base %d" % [total_reward, reward])
	_check("butin restant : res_C crédités", profile.crystals == 7, str(profile.crystals))
	_check("butin restant : R/G/B crédités", profile.crystals_r == 2
		and profile.crystals_g == 2 and profile.crystals_b == 3)
	var loot_entry: Dictionary = profile.economy_history[0] if profile.economy_history.size() >= 1 else {}
	var gather_entries: Array = profile.economy_history.slice(1) if profile.economy_history.size() >= 4 else []
	_check("butin restant : historique loot puis récoltes R/G/B",
		profile.economy_history.size() == 4
		and str(loot_entry.get("kind", "")) == "loot" and int(loot_entry.get("amount", 0)) == 2
		and int(loot_entry.get("balance", -1)) == 7
		and str(gather_entries[0].get("kind", "")) == "gather"
		and str(gather_entries[0].get("currency", "")) == "R"
		and int(gather_entries[0].get("amount", 0)) == 1
		and str(gather_entries[1].get("currency", "")) == "G"
		and int(gather_entries[1].get("balance", -1)) == 2
		and str(gather_entries[2].get("currency", "")) == "B"
		and int(gather_entries[2].get("amount", 0)) == 2,
		str(profile.economy_history))
	_check("butin restant : conteneurs crédités", profile.containers.size() == 3
		and profile.containers.count(-20) == 1 and profile.containers.count(-30) == 1)
	_check("butin restant : sauvetages comptés",
		profile.achievement_progress("SAVE20") == 2,
		str(profile.achievement_progress("SAVE20")))
	_check("butin restant : carburant non stocké",
		controller.environment.resources_stored == 9,
		str(controller.environment.resources_stored))
	game.call("_apply_loot")
	_check("butin restant : pas de double crédit", profile.crystals == 7
		and profile.crystals_r == 2 and profile.containers.size() == 3
		and controller.environment.resources_stored == 9
		and profile.economy_history.size() == 4)
	_check("butin restant : niveau non rejouable avec les restes",
		not profile.has_level_resources(0, 0))
	game.call("_claim_reward", 0)
	_check("butin restant : récompense validée", bool(game.get("_outcome_claimed")))
	await get_tree().process_frame
	await get_tree().process_frame
	var reloaded := ShipState.new(catalog)
	_check("butin restant : profil relu", reloaded.load_from_file(path))
	_check("butin restant : crédit persisté", reloaded.crystals == 7 + total_reward,
		"%d != %d" % [reloaded.crystals, 7 + total_reward])
	var reward_entry: Dictionary = reloaded.economy_history.back() \
		if reloaded.economy_history.size() == 5 else {}
	_check("butin restant : récompense de niveau tracée et persistée",
		reloaded.economy_history.size() == 5
		and str(reward_entry.get("kind", "")) == "reward"
		and int(reward_entry.get("amount", 0)) == total_reward
		and int(reward_entry.get("balance", -1)) == reloaded.crystals
		and int((reward_entry.get("detail", {}) as Dictionary).get("level", 0)) == 1,
		str(reloaded.economy_history))
	_check("butin restant : couleurs persistées", reloaded.crystals_r == 2
		and reloaded.crystals_g == 2 and reloaded.crystals_b == 3)
	_check("butin restant : conteneurs persistés", reloaded.containers.size() == 3)
	_check("butin restant : niveau terminé", reloaded.is_level_completed(0, 0))
	_check("butin restant : restes non sauvegardés",
		not reloaded.has_level_resources(0, 0))


func _test_victory_after_drop() -> void:
	## Un grappin détruit relâche son chargement ; la victoire le récupère
	## sans le compter deux fois dans le panneau.
	var path := test_dir.path_join("dropped.json")
	var profile := ShipState.create_default(catalog)
	profile.crystals = 5
	if not Router.goto("game", {"state": profile, "savePath": path, "returnRoute": "hangar"}):
		_check("grappin détruit : lancement du jeu", false)
		return
	var game := Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check("grappin détruit : contrôleur disponible", false)
		return
	game.set_process(false)
	var controller := game.controller
	controller.environment.resources.clear()
	var grabbers := controller.ship.grabbers()
	_check("grappin détruit : grappin disponible", not grabbers.is_empty())
	if grabbers.is_empty():
		return
	var grabber := grabbers[0] as GameShipModule
	_collect(controller, grabber, "res_C")
	_collect(controller, grabber, "res_C")
	_collect(controller, grabber, "res_R")
	_check("grappin détruit : butin stocké",
		controller.environment.resources_stored == 3,
		str(controller.environment.resources_stored))
	var target := controller.enemies.module_targets_by_id.get(grabber.id) as ShipModuleTarget
	_check("grappin détruit : cible ennemie disponible", target != null)
	if target == null:
		return
	# Force le fallback d'EnemySystem, qui ne passe pas par le callback du
	# contrôleur : c'est le second chemin de destruction d'un grappin.
	target.hurt_callback = Callable()
	var result := controller.enemies._damage_module_target(target, grabber.hp, Vector2.UP)
	_check("grappin détruit : destruction", bool(result.get("destroyed", false)))
	_check("grappin détruit : compteur décrémenté",
		controller.environment.resources_stored == 0,
		str(controller.environment.resources_stored))
	var reward := controller.state.reward_crystals
	controller.state.win()
	var total_reward := int(profile.pending_reward.get("crystals", 0))
	_check("grappin détruit : bonus sans perte retiré",
		total_reward == reward + 2,
		"%d / base %d" % [total_reward, reward])
	_check("grappin détruit : restes crédités", profile.crystals == 7
		and profile.crystals_r == 2,
		"%d / %d" % [profile.crystals, profile.crystals_r])
	_check("grappin détruit : total exact",
		controller.environment.resources_stored == 3,
		str(controller.environment.resources_stored))
	_check("grappin détruit : affichage exact", controller.crystals_display() == 7,
		str(controller.crystals_display()))
	game.call("_apply_loot")
	_check("grappin détruit : pas de double crédit", profile.crystals == 7
		and controller.environment.resources_stored == 3)
	game.call("_claim_reward", 0)
	await get_tree().process_frame
	await get_tree().process_frame
	var reloaded := ShipState.new(catalog)
	_check("grappin détruit : profil relu", reloaded.load_from_file(path))
	_check("grappin détruit : crédit persisté", reloaded.crystals == 7 + total_reward)
	_check("grappin détruit : restes non sauvegardés",
		not reloaded.has_level_resources(0, 0))


func _test_crew_generation() -> void:
	var profile := ShipState.create_default(catalog)
	var saw_pilot := false
	var saw_engineer := false
	var saw_both := false
	for level_number in range(0, 32):
		var seed_value := level_number * 17 + 266226
		var level := {"number": level_number, "x": level_number, "y": 0,
			"seed": seed_value, "width": 18, "height": 42}
		var expected_pilot := 0
		var expected_engineer := 0
		if level_number > 1:
			var rng: AS3Random = MapModel.generate_name_with_state(seed_value)["rng"]
			expected_engineer = int(rng.rnd() + 0.33)
			expected_pilot = int(rng.rnd() + 0.7)
		var environment := EnvironmentController.new()
		environment.setup(level, null, profile)
		var actual_pilot := environment.resource_count("res_aust")
		var actual_engineer := environment.resource_count("res_enginer")
		_check("génération équipage niveau %d selon tirages APK" % level_number,
			actual_pilot == expected_pilot and actual_engineer == expected_engineer)
		saw_pilot = saw_pilot or actual_pilot == 1
		saw_engineer = saw_engineer or actual_engineer == 1
		saw_both = saw_both or (actual_pilot == 1 and actual_engineer == 1)
		profile.port_size = 44
		profile.engineers = 39
		environment.setup(level, null, profile)
		_check("une place restante par catégorie niveau %d" % level_number,
			environment.resource_count("res_aust") == expected_pilot \
			and environment.resource_count("res_enginer") == expected_engineer)
		profile.port_size = 45
		profile.engineers = 40
		environment.setup(level, null, profile)
		_check("plafonds port et ingénieurs niveau %d" % level_number,
			environment.resource_count("res_aust") == 0 and environment.resource_count("res_enginer") == 0)
		profile.port_size = 13
		profile.engineers = 3
	_check("au moins un pilote généré", saw_pilot)
	_check("au moins un ingénieur généré", saw_engineer)
	_check("un niveau propose les deux personnages", saw_both)
	var old_save := profile.to_dict()
	old_save.erase("levelResources")
	var legacy := ShipState.new(catalog)
	_check("ancienne sauvegarde acceptée", legacy.from_dict(old_save) \
		and not legacy.has_any_level_resources())
	var boundary := ShipState.create_default(catalog)
	boundary.port_size = 44
	boundary.engineers = 39
	boundary.containers = [-20, -30]
	var pilot_open := boundary.open_container()
	var engineer_open := boundary.open_container()
	_check("ouverture aux plafonds : port 45 et ingénieurs 40", bool(pilot_open.get("ok", false)) \
		and bool(engineer_open.get("ok", false)) and boundary.port_size == 45 \
		and boundary.engineers == 40 and bool(boundary.achievements.get("BUILD45", false)))
	var corrupt := profile.to_dict()
	corrupt["levelResources"] = {"2:0": [{"kind": "res_aust", "x": "invalide", "y": 5}]}
	_check("ressources corrompues refusées transactionnellement", not legacy.from_dict(corrupt) \
		and not legacy.has_any_level_resources() and legacy.port_size == 13)


func _test_crew_recovery() -> void:
	var path := test_dir.path_join("crew.json")
	var profile := ShipState.create_default(catalog)
	var level_number := -1
	for candidate in range(2, 32):
		var rng: AS3Random = MapModel.generate_name_with_state(candidate * 17 + 266226)["rng"]
		if int(rng.rnd() + 0.33) == 1 and int(rng.rnd() + 0.7) == 1:
			level_number = candidate
			break
	_check("niveau test avec pilote et ingénieur", level_number >= 2)
	if level_number < 2:
		return
	_check("lancement du niveau équipage", Router.goto("game", {
		"state": profile, "savePath": path, "level": level_number, "returnRoute": "hangar"}))
	var game := Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check("contrôleur équipage disponible", false)
		return
	game.set_process(false)
	var controller := game.controller
	_check("personnages présents en partie", controller.environment.resource_count("res_aust") == 1 \
		and controller.environment.resource_count("res_enginer") == 1)
	var pilot: ResourceNode = null
	var engineer: ResourceNode = null
	for node in controller.environment.resources:
		if node.kind == "res_aust":
			pilot = node
		elif node.kind == "res_enginer":
			engineer = node
	if pilot == null or engineer == null:
		return
	var engineer_position := engineer.position
	var grabber := controller.ship.grabbers()[0] as GameShipModule
	pilot.state = "tractor"
	pilot.module_id = grabber.id
	pilot.position = grabber.position
	controller.environment.update(controller.ship, controller.state)
	_check("pilote chargé dans le grappin", grabber.loaded_items.has("res_aust"))
	game.call("_return_to_hangar")
	await get_tree().process_frame
	await get_tree().process_frame
	var loaded := ShipState.new(catalog)
	_check("relecture après retour", loaded.load_from_file(path))
	_check("pilote transformé en conteneur", loaded.containers == [-20])
	_check("ressources restantes sauvegardées", loaded.has_level_resources(level_number, 0))
	_check("relancement du niveau sauvegardé", Router.goto("game", {
		"state": loaded, "savePath": path, "level": level_number, "returnRoute": "hangar"}))
	game = Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check("contrôleur de reprise disponible", false)
		return
	game.set_process(false)
	controller = game.controller
	_check("pilote récupéré ne réapparaît pas", controller.environment.resource_count("res_aust") == 0)
	_check("ingénieur non récupéré conservé", controller.environment.resource_count("res_enginer") == 1)
	engineer = null
	for node in controller.environment.resources:
		if node.kind == "res_enginer":
			engineer = node
			break
	if engineer == null:
		return
	_check("position de l'ingénieur conservée", engineer.position.is_equal_approx(engineer_position))
	grabber = controller.ship.grabbers()[0] as GameShipModule
	engineer.state = "tractor"
	engineer.module_id = grabber.id
	engineer.position = grabber.position
	controller.environment.update(controller.ship, controller.state)
	_check("ingénieur chargé dans le grappin", grabber.loaded_items.has("res_enginer"))
	controller.state.lose("test")
	game.call("_return_to_hangar")
	await get_tree().process_frame
	await get_tree().process_frame
	var hangar := Router.current_screen
	_check("retour au hangar après défaite", Router.current_route == "hangar" and hangar != null)
	_check("deux conteneurs après sauvetage", loaded.containers == [-20, -30])
	if hangar == null:
		return
	var overlay := hangar.get("overlay") as HangarOverlay
	overlay.call("_open_container")
	_check("pilote agrandit le port dans le hangar", loaded.port_size == 14 and loaded.containers == [-30])
	var after_pilot := ShipState.new(catalog)
	_check("agrandissement sauvegardé par le hangar", after_pilot.load_from_file(path) \
		and after_pilot.port_size == 14 and after_pilot.containers == [-30])
	overlay.call("_open_container")
	_check("ingénieur recruté dans le hangar", loaded.engineers == 4 and loaded.containers.is_empty())
	var after_engineer := ShipState.new(catalog)
	_check("recrutement sauvegardé par le hangar", after_engineer.load_from_file(path) \
		and after_engineer.engineers == 4 and after_engineer.port_size == 14 \
		and after_engineer.containers.is_empty())
	_check("les deux sauvetages comptabilisés", after_engineer.achievement_progress("SAVE20") == 2)
	_check("nouvelle reprise sans recréation", Router.goto("game", {
		"state": after_engineer, "savePath": path, "level": level_number}))
	game = Router.current_screen as GameScreen
	if game != null and game.controller != null:
		game.set_process(false)
		_check("aucun personnage ne réapparaît", game.controller.environment.resource_count("res_aust") == 0 \
			and game.controller.environment.resource_count("res_enginer") == 0)
		game.controller.state.win()
		_check("victoire efface les ressources sauvegardées",
			not after_engineer.has_level_resources(level_number, 0))


func _test_container_persistence_flow() -> void:
	## Parcours réel : GameController forcé à deux caisses, ramassage par la
	## mise à jour du grappin, sauvegarde de pause, rechargement et reprise.
	var path := test_dir.path_join("containers.json")
	var profile := ShipState.create_default(catalog)
	var controller := GameController.new()
	var setup_ok := controller.setup(profile, 2)
	_check("caisses : contrôleur initialisé", setup_ok, controller.level.error)
	if not setup_ok:
		return
	var level_data := controller.environment.level.duplicate(true)
	level_data["containerChance"] = 1.0
	controller.environment.setup(level_data, controller.environment.terrain, profile)
	var crates: Array = []
	for value in controller.environment.resources:
		var node := value as ResourceNode
		if node != null and node.kind == "res_cont":
			crates.append(node)
	_check("caisses : deux caisses présentes", crates.size() == 2, str(crates.size()))
	if crates.size() != 2:
		return
	var picked := crates[0] as ResourceNode
	var survivor := crates[1] as ResourceNode
	var expected_position := survivor.position
	if not Router.goto("game", {"state": profile, "savePath": path, "level": 2,
			"controller": controller, "returnRoute": "hangar"}):
		_check("caisses : lancement du jeu", false)
		return
	var game := Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check("caisses : écran de jeu disponible", false)
		return
	game.set_process(false)
	var grabber := controller.ship.grabbers()[0] as GameShipModule
	if grabber == null:
		_check("caisses : grappin disponible", false)
		return
	picked.state = "tractor"
	picked.module_id = grabber.id
	picked.position = grabber.position
	controller.environment.update(controller.ship, controller.state)
	_check("caisses : caisse ramassée", grabber.loaded_items.has("res_cont"))
	_check("caisses : autre caisse encore au sol", controller.environment.resource_count("res_cont") == 1)
	var crystal: ResourceNode = null
	for value in controller.environment.resources:
		var node := value as ResourceNode
		if node != null and node.kind == "res_C":
			crystal = node
			break
	_check("caisses : cristal disponible", crystal != null)
	if crystal != null:
		crystal.state = "tractor"
		crystal.module_id = grabber.id
		crystal.position = grabber.position
		controller.environment.update(controller.ship, controller.state)
	_check("caisses : cristal normal ramassé après la caisse", grabber.loaded_items.has("res_C"))
	var spawned := controller.environment.spawn_enemy_drop("res_C",
		grabber.position + Vector2(120.0, 0.0), Vector2(1.0, 0.0))
	_check("caisses : butin d'ennemi apparu", spawned != null)
	var expected_snapshot := controller.environment.snapshot_resources()
	game.call("handle_app_pause")
	var loaded := ShipState.new(catalog)
	_check("caisses : profil relu après sauvegarde de pause", loaded.load_from_file(path), loaded.error)
	_check("caisses : ressources sauvegardées",
		JSON.stringify(loaded.saved_level_resources(2, 0))
			== JSON.stringify(expected_snapshot))
	if not Router.goto("game", {"state": loaded, "savePath": path, "level": 2}):
		_check("caisses : reprise du jeu", false)
		return
	var resumed := Router.current_screen as GameScreen
	if resumed == null or resumed.controller == null:
		_check("caisses : contrôleur de reprise disponible", false)
		return
	resumed.set_process(false)
	_check("caisses : instantané complet restauré",
		JSON.stringify(resumed.controller.environment.snapshot_resources())
			== JSON.stringify(expected_snapshot))
	var remaining: ResourceNode = null
	for value in resumed.controller.environment.resources:
		var node := value as ResourceNode
		if node != null and node.kind == "res_cont":
			remaining = node
	_check("caisses : autre caisse restaurée", remaining != null)
	if remaining != null:
		_check("caisses : autre caisse à sa position", remaining.position.is_equal_approx(expected_position),
			"%s != %s" % [str(remaining.position), str(expected_position)])
	_check("caisses : aucune caisse régénérée",
		resumed.controller.environment.resource_count("res_cont") == 1,
		str(resumed.controller.environment.resource_count("res_cont")))


func _collect(controller: GameController, module: GameShipModule, kind: String) -> void:
	var resource := ResourceNode.new()
	resource.setup(kind, module.position)
	resource.state = "tractor"
	resource.module_id = module.id
	controller.environment.resources.append(resource)
	controller.environment.update(controller.ship, controller.state)


func _test_defeat_ok_button() -> void:
	## Vérifie que le rectangle OK suit le marqueur `WinPanel/OK_RECT` et que
	## le clic en défaite utilise ce rectangle pour revenir au hangar.
	var path := test_dir.path_join("defeat-ok.json")
	var profile := ShipState.create_default(catalog)
	_check("bouton OK défaite : lancement du jeu",
		Router.goto("game", {"state": profile, "savePath": path, "returnRoute": "hangar"}))
	var game := Router.current_screen as GameScreen
	if game == null or game.controller == null:
		_check("bouton OK défaite : contrôleur disponible", false)
		return
	game.set_process(false)
	var layout := game.get_node_or_null("WinPanel") as Control
	var node := game.get_node_or_null("WinPanel/OK_RECT") as Control
	_check("bouton OK défaite : nœud de scène présent", layout != null and node != null)
	if layout == null or node == null:
		return
	var original := node.position
	## Même formule que `set_win_panel_layout` : la position du marqueur
	## est déjà en coordonnées du stage.
	var original_rect := Rect2(original, node.size)
	var previous_rect := GameUI.WIN_OK_RECT
	node.position = original + Vector2(200, 0)
	game.ui.set_win_panel_layout(layout)
	var expected := Rect2(node.position, node.size)
	_check("bouton OK défaite : rectangle synchronisé",
		GameUI.WIN_OK_RECT == expected,
		"%s != %s" % [GameUI.WIN_OK_RECT, expected])
	game.controller.state.lose("test")
	game.call("_begin_pointer", original_rect.get_center())
	await get_tree().process_frame
	await get_tree().process_frame
	_check("bouton OK défaite : ancien rectangle inactif",
		Router.current_route == "game")
	game.call("_begin_pointer", GameUI.WIN_OK_RECT.get_center())
	await get_tree().process_frame
	await get_tree().process_frame
	_check("bouton OK défaite : clic déplacé ramène au hangar",
		Router.current_route == "hangar")
	## Le rectangle statique est partagé : rendre l'état d'avant le test.
	## L'écran est libéré par la sortie vers le hangar : le marqueur n'existe
	## plus, seule la valeur statique reste à remettre.
	if is_instance_valid(game) and is_instance_valid(node):
		node.position = original
		game.ui.set_win_panel_layout(layout)
	GameUI.WIN_OK_RECT = previous_rect


func _finish() -> void:
	if Router.current_screen != null:
		Router.current_screen.queue_free()
		Router.current_screen = null
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	Audio.fx_enabled = _fx_before
	Audio.music_enabled = _music_before
	await get_tree().process_frame
	await get_tree().process_frame
	## Laisse au serveur audio le temps de relâcher les lectures arrêtées.
	await get_tree().create_timer(0.2).timeout
	for scenario in ["intact", "lost", "recovered", "victory", "defeat", "crew", "leftovers", "dropped", "containers", "defeat-ok"]:
		for suffix in [".json", ".json.tmp", ".json.bak"]:
			var file := ProjectSettings.globalize_path(test_dir.path_join(scenario + suffix))
			if FileAccess.file_exists(file):
				var error := DirAccess.remove_absolute(file)
				_check("nettoyage " + scenario + suffix, error == OK)
	var removal := DirAccess.remove_absolute(ProjectSettings.globalize_path(test_dir))
	_check("nettoyage du répertoire de test", removal == OK)
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.report_path("progress/crystal-return-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var report_file := FileAccess.open(output, FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "  ", false) + "\n")
		report_file.close()
	print("CRYSTAL_RETURN_REPORT ", JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
