extends Node
## Lancer : godot --headless --path . -- --verify-reward-recovery

const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")

var test_dir := ""
var catalog: ModuleCatalog
var host: Control
var checks := 0
var failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool, detail: String = "") -> void:
	checks += 1
	if not condition:
		failures.append(label if detail.is_empty() else "%s (%s)" % [label, detail])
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
	var total_reward := int(controller.state.reward_crystals)
	_check("bonus de performance ajouté à la récompense", total_reward == reward + 5)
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
	_check("historique : butin de victoire tracé une fois",
		persisted.economy_history.size() == 1
		and str(persisted.economy_history[0].get("kind", "")) == "loot"
		and int(persisted.economy_history[0].get("amount", 0)) == 1
		and int(persisted.economy_history[0].get("balance", -1)) == 11,
		str(persisted.economy_history))
	_check("compteur de butin sauvegardé avec la récompense",
		int(persisted.pending_reward.get("stored", -1)) == 1)
	_check("récompense et choix conservés", int(persisted.pending_reward.get("crystals", -1)) == total_reward \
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
	_check("musique de victoire restaurée avec le choix",
		Audio.current_music_ids() == [AudioCatalog.WIN_MUSIC_ID, 0],
		str(Audio.current_music_ids()))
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
		and game.controller.ship.source_state.crystals == 11 \
		and game.controller.ship.source_state.economy_history.size() == 1)
	var after_failure := _read(path)
	_check("échec d'écriture : choix conservé sur disque", not after_failure.pending_reward.is_empty() \
		and after_failure.crystals == 11)
	game.set("_save_path", path)
	game.call("_begin_pointer", GameUI.reward_button_rect(1, 2).get_center())
	_check("clic sur la seconde carte : sélection sans dépense",
		not bool(game.get("_outcome_claimed"))
		and int(game.ui.reward_selected) == 1
		and not game.controller.ship.source_state.pending_reward.is_empty(),
		"sélection %d / réclamé %s" % [int(game.ui.reward_selected),
			str(game.get("_outcome_claimed"))])
	game.call("_begin_pointer", GameUI.WIN_OK_RECT.get_center())
	var selected := game.controller.ship.source_state
	_check("second choix confirmé", bool(game.get("_outcome_claimed")))
	_check("récompense créditée une fois", selected.crystals == 11 + total_reward)
	_check("historique : récompense de campagne tracée au niveau 1",
		selected.economy_history.size() == 2
		and str(selected.economy_history[1].get("kind", "")) == "reward"
		and int(selected.economy_history[1].get("amount", 0)) == total_reward
		and int(selected.economy_history[1].get("balance", -1)) == selected.crystals
		and int((selected.economy_history[1].get("detail", {}) as Dictionary).get("level", 0)) == 1,
		str(selected.economy_history))
	_check("déblocage attribué sans module offert",
		selected.get_store_modules().size() == before \
		and ProgressRules.is_unlocked(selected, int(chosen["type"]), int(chosen["level"])))
	game.call("_claim_reward", 1)
	_check("sélection répétée sans double crédit", selected.crystals == 11 + total_reward
		and selected.economy_history.size() == 2)
	await get_tree().process_frame
	await get_tree().process_frame
	var reloaded := _read(path)
	_check("choix validé supprimé du profil", reloaded.pending_reward.is_empty())
	_check("montant final conservé", reloaded.crystals == 11 + total_reward)
	_check("historique final relu sans doublon",
		reloaded.economy_history.size() == 2
		and JSON.stringify(reloaded.economy_history) == JSON.stringify(selected.economy_history))
	_check("déblocage conservé", ProgressRules.is_unlocked(reloaded, int(chosen["type"]), int(chosen["level"])))


func _test_single_choice() -> void:
	var path := test_dir.path_join("single.json")
	var profile := ShipState.create_default(catalog)
	profile.unlocked_modules = [[5, 20], [10, 20], [15, 20], [20, 20], [25, 20], [30, 19], [40, 20], [55, 2], [56, 1], [57, 3]]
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
	_check("carte unique dans la colonne de droite",
		card == GameUI.reward_card_rect(0, 2)
		and WIN_PANEL.defaults().panel.encloses(card)
		and not card.intersects(GameUI.WIN_OK_RECT))
	_check("carte unique entièrement tactile",
		GameUI.reward_button_rect(0, 1) == card)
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
	# La carte est sélectionnable (sélection par défaut) mais un clic seul ne
	# crédite rien : seul le bouton CONFIRMER engage la récompense.
	game.call("_update_ui_hover", card.get_center())
	_check("survol de la carte unique", str(game.get("_ui_hover")) == "reward:0")
	_check("carte unique sélectionnée par défaut", int(game.ui.reward_selected) == 0)
	game.call("_begin_pointer", card.get_center())
	_check("clic sur la carte : sélection sans réclamation",
		not bool(game.get("_outcome_claimed"))
		and not profile.pending_reward.is_empty()
		and int(game.ui.reward_selected) == 0)
	game.call("_update_ui_hover", GameUI.WIN_OK_RECT.get_center())
	_check("survol du bouton de confirmation", str(game.get("_ui_hover")) == "confirm")
	game.call("_begin_pointer", GameUI.WIN_OK_RECT.get_center())
	_check("clic sur CONFIRMER accepté", bool(game.get("_outcome_claimed")))
	await get_tree().process_frame
	await get_tree().process_frame


func _test_no_choice() -> void:
	var path := test_dir.path_join("empty.json")
	var profile := ShipState.create_default(catalog)
	profile.unlocked_modules = [[5, 20], [10, 20], [15, 20], [20, 20], [25, 20], [30, 20], [40, 20], [55, 2], [56, 1], [57, 3]]
	var game := _start_game(profile, path)
	if game == null or game.controller == null:
		return
	# Isole le scénario du butin restant sur la planète.
	game.controller.environment.resources.clear()
	var reward := game.controller.state.reward_crystals
	game.controller.state.win()
	reward = int(game.controller.state.reward_crystals)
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
	await get_tree().process_frame
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	await get_tree().create_timer(0.2).timeout
	for scenario in ["recovery", "single", "empty", "completed"]:
		for suffix in [".json", ".json.tmp", ".json.bak"]:
			var path := ProjectSettings.globalize_path(test_dir.path_join(scenario + suffix))
			if FileAccess.file_exists(path):
				_check("suppression fichier isolé", DirAccess.remove_absolute(path) == OK)
	_check("suppression répertoire isolé", DirAccess.remove_absolute(ProjectSettings.globalize_path(test_dir)) == OK)
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.report_path("progress/reward-recovery-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var report_file := FileAccess.open(output, FileAccess.WRITE)
	if report_file != null:
		report_file.store_string(JSON.stringify(report, "  ", false) + "\n")
		report_file.close()
	print("REWARD_RECOVERY_REPORT ", JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
