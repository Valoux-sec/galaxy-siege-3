extends Node
## Tests d'intégration de la couche interactive du hangar.
##
## Ils passent par les mêmes gestionnaires que la souris et le tactile
## (`_begin_press` / `_move_pointer` / `_end_press`) sans dépendre du rendu.
## Le dernier cas clique sur LAUNCH et vérifie la route `game`.
## Lancer :
##   godot --headless --path . -- --verify-hangar-ui

const HANGAR_SCREEN := preload("res://scripts/hangar/hangar_screen.gd")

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
	_current = name


func _drag(from: Vector2, to: Vector2) -> void:
	_overlay.call("_begin_press", from)
	_overlay.call("_move_pointer", to)
	_overlay.call("_end_press", to)


func _run() -> void:
	var catalog := ModuleCatalog.new()
	_state = ShipState.create_default(catalog)
	_overlay = HangarOverlay.new()
	_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(_overlay)
	_overlay.set_state(_state, "")
	await get_tree().process_frame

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
		_drag(_overlay.call("cell_center", Vector2i(3, 2)), Vector2(29, 55))
		var stored := _state.get_module(rifle.id)
		_check("riffle revenu au stock", stored != null and stored.location == "store")
		_check("compteur vaisseau après retrait", _state.get_ship_modules().size() == 3)

	_start("refus d'une case occupée")
	var grabber := _store_module(25)
	if grabber != null:
		var index := _store_index(grabber.id)
		var source := _overlay.call("_store_position", index, _state.get_store_modules().size()) as Vector2
		_drag(source, _overlay.call("cell_center", Vector2i(4, 2)))
		var still := _state.get_module(grabber.id)
		_check("grabber non installé", still != null and still.location == "store")
		_check("collision signalée", not (_overlay.get("_flash_cells") as Array).is_empty())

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

	_start("bouton atelier")
	var craft_events: Array = []
	_overlay.craft_requested.connect(func() -> void: craft_events.append(true))
	_overlay.call("_begin_press", Vector2(650, 388))
	_overlay.call("_end_press", Vector2(650, 388))
	_check("clic Btn_craft émet craft_requested", craft_events.size() == 1,
		str(craft_events.size()))

	_start("atelier : répartition et fabrication")
	var craft_state := ShipState.create_default(catalog)
	craft_state.crystals_r = 5
	craft_state.crystals_g = 5
	craft_state.crystals_b = 5
	craft_state.engineers = 6
	var craft := CraftOverlay.new()
	craft.size = Vector2(App.STAGE_SIZE)
	add_child(craft)
	craft.set_state(craft_state)
	await get_tree().process_frame
	craft.call("_click", CraftOverlay.PLUS_R.get_center())
	craft.call("_click", CraftOverlay.PLUS_G.get_center())
	craft.call("_click", CraftOverlay.PLUS_B.get_center())
	_check("un cristal de chaque couleur alloué", int(craft.get("red")) == 1
		and int(craft.get("green")) == 1 and int(craft.get("blue")) == 1)
	var preview := craft.preview_module()
	_check("aperçu au niveau R+G+B-2", preview != null and preview.level == 1)
	craft.call("request_craft")
	craft.set("_play_time", CraftOverlay.CRAFT_DURATION)
	craft.call("_process", 0.0)
	_check("fabrication terminée", not bool(craft.get("_playing")))
	_check("module fabriqué ajouté au stock", _contains_module(craft_state, 50, 1))
	_check("cristaux débités", craft_state.crystals_r == 4
		and craft_state.crystals_g == 4 and craft_state.crystals_b == 4)
	_check("répartition remise à zéro", int(craft.get("red")) == 0
		and int(craft.get("green")) == 0 and int(craft.get("blue")) == 0)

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
				var before := profile.modules.size()
				var touch := InputEventScreenTouch.new()
				touch.pressed = true
				touch.position = stage.get_global_transform_with_canvas() * GameUI.REWARD_RECTS[1].get_center()
				get_viewport().push_input(touch, true)
				_check("seconde récompense validée", bool(game.get("_outcome_claimed")))
				_check("module choisi ajouté au stock", profile.modules.size() == before + 1 \
					and _contains_module(profile, int(choice["type"]), int(choice["level"])))
				_check("niveau choisi débloqué", ProgressRules.is_unlocked(profile,
					int(choice["type"]), int(choice["level"])))

	var report := {
		"ok": _failures == 0,
		"checks": _checks,
		"failures": _failures,
		"failureDetails": _cases,
	}
	var output := App.absolute_path("docs/renders/hangar/hangar-ui-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("HANGAR_UI_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if _failures == 0 else 1)


func _contains_module(state: ShipState, type_id: int, level: int) -> bool:
	for module in state.get_store_modules():
		if module.type_id == type_id and module.level == level:
			return true
	return false


func _store_module(type_id: int) -> ShipModule:
	for module in _state.get_store_modules():
		if module.type_id == type_id:
			return module
	return null


func _store_index(module_id: String) -> int:
	for index in range(_state.get_store_modules().size()):
		if _state.get_store_modules()[index].id == module_id:
			return index
	return 0
