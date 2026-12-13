extends Node
## Lancer : godot --headless --path . -- --verify-reward-recovery

var test_dir := ""
var catalog: ModuleCatalog
var host: Control
var checks := 0
var failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("[RewardRecovery] " + label)


func _run() -> void:
	test_dir = "res://.reward-recovery-test-%d" % Time.get_ticks_usec()
	var root := ProjectSettings.globalize_path(test_dir)
	if DirAccess.dir_exists_absolute(root) or DirAccess.make_dir_absolute(root) != OK:
		push_error("[RewardRecovery] création du répertoire isolé impossible")
		get_tree().quit(1)
		return
	catalog = ModuleCatalog.new()
	_check("catalogue disponible", catalog.loaded)
	if catalog.loaded:
		host = Control.new()
		host.size = Vector2(App.STAGE_SIZE)
		add_child(host)
		Router.set_host(host)
		await _test_recovery()
		await _test_single_choice()
		await _test_no_choice()
		await _test_completed_level()
	await _finish()


func _start_game(profile: ShipState, path: String) -> GameScreen:
	if not Router.goto("game", {"state": profile, "savePath": path, "returnRoute": "hangar"}):
		_check("lancement de la partie", false)
		return null
	var game := Router.current_screen as GameScreen
	_check("contrôleur de partie disponible", game != null and game.controller != null)
	if game != null:
		game.set_process(false)
	return game


func _read(path: String) -> ShipState:
	var state := ShipState.new(catalog)
	_check("relecture du profil isolé", state.load_from_file(path))
	return state


func _test_recovery() -> void:
	var path := test_dir.path_join("recovery.json")
	var profile := ShipState.create_default(catalog)
	profile.crystals = 10
	var game := _start_game(profile, path)
	if game == null or game.controller == null:
		return
	var controller := game.controller
	controller.environment.resources.clear()
	var grabber := controller.ship.grabbers()[0] as GameShipModule
	var resource := ResourceNode.new()
	resource.setup("res_C", grabber.position)
	resource.state = "tractor"
	resource.module_id = grabber.id
	controller.environment.resources.append(resource)
	controller.environment.update(controller.ship, controller.state)
	var reward := controller.state.reward_crystals
	controller.state.win()
	var initial_choices: Array = game.get("_reward_options")
	_check("deux choix initiaux", initial_choices.size() == 2)
	if initial_choices.size() != 2:
		return
	var expected_choices: Variant = JSON.parse_string(JSON.stringify(initial_choices))
	var persisted := _read(path)
	_check("victoire enregistrée avant sélection", persisted.is_level_completed(0, 0))
	_check("grappin 2 débloqué avec la victoire",
		ProgressRules.is_unlocked(persisted, 25, 2)
		and int(persisted.pending_reward.get("grabber", 0)) == 2)
	_check("butin sauvegardé avec la victoire", persisted.crystals == 11)
	_check("compteur de butin sauvegardé avec la récompense",
		int(persisted.pending_reward.get("stored", -1)) == 1)
	_check("récompense et choix conservés", int(persisted.pending_reward.get("crystals", -1)) == reward \
		and persisted.pending_reward.get("options", []) == expected_choices)
	# Simule une fermeture brutale : aucune méthode de retour ou de sélection.
	Router.current_screen.queue_free()
	Router.current_screen = null
	await get_tree().process_frame
	persisted = _read(path)
	_check("menu chargé depuis le profil isolé", Router.goto("main_menu", {"savePath": path}))
	var menu := Router.current_screen
	_check("continuer reprend le choix", str(menu.call("continue_route")) == "game")
	menu.call("_on_continue_requested")
	game = Router.current_screen as GameScreen
	_check("écran de choix restauré", game != null and game.controller.state.phase == GameState.Phase.WON)
	if game == null:
		return
	game.set_process(false)
	_check("choix identiques après redémarrage", game.get("_reward_options") == expected_choices)
	_check("tentatives non incrémentées à la reprise", game.controller.ship.source_state.tries == persisted.tries)
	var card_right := GameUI.reward_card_rect(1, 2)
	game.call("_update_ui_hover", card_right.get_center())
	_check("survol de la seconde carte", str(game.get("_ui_hover")) == "reward:1")
	game.call("_begin_pointer", Vector2(410, card_right.get_center().y))
	_check("clic entre les cartes ignoré", not bool(game.get("_outcome_claimed")))
	_check("compteur de butin restauré",
		game.controller.environment.resources_stored == 1)
	_check("butin non recrédité au redémarrage",
		game.controller.ship.source_state.crystals == 11)
	game.call("_return_to_hangar")
	_check("retour ne choisit pas automatiquement", not bool(game.get("_outcome_claimed")) \
		and not game.controller.ship.source_state.pending_reward.is_empty())
	var before := game.controller.ship.source_state.get_store_modules().size()
	var chosen: Dictionary = initial_choices[1]
	# Provoque une erreur d'écriture en prenant un fichier existant comme dossier.
	game.set("_save_path", path.path_join("impossible.json"))
	game.call("_claim_reward", 1)
	_check("échec d'écriture : choix conservé en mémoire", not bool(game.get("_outcome_claimed")) \
		and not game.controller.ship.source_state.pending_reward.is_empty() \
		and game.controller.ship.source_state.get_store_modules().size() == before \
		and game.controller.ship.source_state.crystals == 11)
	var after_failure := _read(path)
	_check("échec d'écriture : choix conservé sur disque", not after_failure.pending_reward.is_empty() \
		and after_failure.crystals == 11)
	game.set("_save_path", path)
	game.call("_begin_pointer", GameUI.reward_button_rect(1, 2).get_center())
	var selected := game.controller.ship.source_state
	_check("second choix sélectionné", bool(game.get("_outcome_claimed")))
	_check("récompense créditée une fois", selected.crystals == 11 + reward)
	_check("déblocage attribué sans module offert",
		selected.get_store_modules().size() == before \
		and ProgressRules.is_unlocked(selected, int(chosen["type"]), int(chosen["level"])))
	game.call("_claim_reward", 1)
	_check("sélection répétée sans double crédit", selected.crystals == 11 + reward)
	await get_tree().process_frame
	await get_tree().process_frame
	var reloaded := _read(path)
	_check("choix validé supprimé du profil", reloaded.pending_reward.is_empty())
	_check("montant final conservé", reloaded.crystals == 11 + reward)
	_check("déblocage conservé", ProgressRules.is_unlocked(reloaded, int(chosen["type"]), int(chosen["level"])))


func _test_single_choice() -> void:
	var path := test_dir.path_join("single.json")
	var profile := ShipState.create_default(catalog)
	profile.unlocked_modules = [[5, 10], [10, 20], [15, 20], [20, 10], [25, 10], [30, 19], [40, 10], [55, 2], [56, 1], [57, 3]]
	var game := _start_game(profile, path)
	if game == null or game.controller == null:
		return
	# Isole le scénario du butin restant sur la planète.
	game.controller.environment.resources.clear()
	game.controller.state.win()
	var options: Array = game.get("_reward_options")
	_check("une seule option affichée", options.size() == 1)
	if options.size() != 1:
		return
	var card := GameUI.reward_card_rect(0, 1)
	_check("carte unique centrée", is_equal_approx(card.get_center().x, 410.0))
	_check("bouton unique aligné sur OK", GameUI.reward_button_rect(0, 1) == GameUI.WIN_OK_RECT)
	var outside := Vector2(200, card.get_center().y)
	game.call("_update_ui_hover", outside)
	_check("aucun survol hors du bouton", str(game.get("_ui_hover")) == "")
	game.call("_begin_pointer", outside)
	_check("clic hors du bouton ignoré", not bool(game.get("_outcome_claimed")) \
		and not profile.pending_reward.is_empty())
	game.call("_claim_reward", 1)
	_check("index inexistant refusé", not bool(game.get("_outcome_claimed")))
	# L'ancien bouton du slot gauche n'est plus dessiné : il ne doit plus rien faire.
	var old_button := Vector2(280, 336)
	game.call("_update_ui_hover", old_button)
	_check("aucun survol de l'ancien bouton", str(game.get("_ui_hover")) == "")
	game.call("_begin_pointer", old_button)
	_check("clic sur l'ancien bouton ignoré", not bool(game.get("_outcome_claimed")))
	# La carte n'est plus la zone de clic : seul le bouton OK la valide.
	game.call("_update_ui_hover", card.get_center())
	_check("aucun survol de la carte sans bouton", str(game.get("_ui_hover")) == "")
	game.call("_begin_pointer", card.get_center())
	_check("clic sur la carte sans bouton ignoré", not bool(game.get("_outcome_claimed")))
	game.call("_update_ui_hover", GameUI.WIN_OK_RECT.get_center())
	_check("survol du bouton unique", str(game.get("_ui_hover")) == "reward:0")
	game.call("_begin_pointer", GameUI.WIN_OK_RECT.get_center())
	_check("clic sur le bouton OK accepté", bool(game.get("_outcome_claimed")))
	await get_tree().process_frame
	await get_tree().process_frame


func _test_no_choice() -> void:
	var path := test_dir.path_join("empty.json")
	var profile := ShipState.create_default(catalog)
	profile.unlocked_modules = [[5, 10], [10, 20], [15, 20], [20, 10], [25, 10], [30, 20], [40, 10], [55, 2], [56, 1], [57, 3]]
	var game := _start_game(profile, path)
	if game == null or game.controller == null:
		return
	# Isole le scénario du butin restant sur la planète.
	game.controller.environment.resources.clear()
	var reward := game.controller.state.reward_crystals
	game.controller.state.win()
	_check("aucune option disponible", (game.get("_reward_options") as Array).is_empty())
	Router.current_screen.queue_free()
	Router.current_screen = null
	await get_tree().process_frame
	var resumed := _read(path)
	_check("reprise du cas sans option", Router.goto("game", {"state": resumed, "savePath": path}))
	game = Router.current_screen as GameScreen
	profile = resumed
	_check("écran sans option restauré", game != null \
		and game.controller.state.phase == GameState.Phase.WON \
		and (game.get("_reward_options") as Array).is_empty())
	if game == null:
		return
	game.set_process(false)
	game.call("_begin_pointer", GameUI.WIN_OK_RECT.get_center())
	_check("validation sans option", bool(game.get("_outcome_claimed")))
	_check("cristaux reçus sans option", profile.crystals == reward and profile.pending_reward.is_empty())
	await get_tree().process_frame
	await get_tree().process_frame
	var saved := _read(path)
	_check("validation sans option sauvegardée", saved.crystals == reward and saved.pending_reward.is_empty())


func _test_completed_level() -> void:
	var path := test_dir.path_join("completed.json")
	var profile := ShipState.create_default(catalog)
	profile.complete_level(0, 0)
	_check("niveau terminé indisponible sur la carte", not profile.level_available(0, 0))
	_check("hangar chargé", Router.goto("hangar", {"state": profile, "savePath": path}))
	Router.current_screen.call("_on_launch_requested")
	_check("lancement du niveau terminé redirigé vers carte", Router.current_route == "map")
	_check("aucune récompense rejouée", profile.pending_reward.is_empty() and profile.crystals == 0)
	await get_tree().process_frame


func _finish() -> void:
	if Router.current_screen != null:
		Router.current_screen.queue_free()
		Router.current_screen = null
	Audio.stop_music()
	await get_tree().process_frame
	await get_tree().process_frame
	for scenario in ["recovery", "single", "empty", "completed"]:
		for suffix in [".json", ".json.tmp", ".json.bak"]:
			var path := ProjectSettings.globalize_path(test_dir.path_join(scenario + suffix))
			if FileAccess.file_exists(path):
				_check("suppression fichier isolé", DirAccess.remove_absolute(path) == OK)
	_check("suppression répertoire isolé", DirAccess.remove_absolute(ProjectSettings.globalize_path(test_dir)) == OK)
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.absolute_path("docs/renders/progress/reward-recovery-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var report_file := FileAccess.open(output, FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "  ", false) + "\n")
		report_file.close()
	print("REWARD_RECOVERY_REPORT ", JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
