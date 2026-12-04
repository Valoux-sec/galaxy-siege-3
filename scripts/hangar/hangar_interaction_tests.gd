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
				var before := profile.get_store_modules().size()
				var touch := InputEventScreenTouch.new()
				touch.pressed = true
				touch.position = stage.get_global_transform_with_canvas() * GameUI.REWARD_RECTS[1].get_center()
				get_viewport().push_input(touch, true)
				_check("seconde récompense validée", bool(game.get("_outcome_claimed")))
				# LevelCongrats ne fait qu'unlockModule : le module reste à acheter.
				_check("aucun module offert par la victoire",
					profile.get_store_modules().size() == before)
				_check("niveau choisi débloqué", ProgressRules.is_unlocked(profile,
					int(choice["type"]), int(choice["level"])))

	_start("réacteurs et orientation du hangar")
	# Module.getNew : `r = 4.71238898`, identique à la vue en vol.
	_check("modules tournés de -90°",
		is_equal_approx(HangarAssets.MODULE_ART_ROTATION, -PI / 2.0)
		and is_equal_approx(HangarAssets.MODULE_ART_ROTATION, GameView.MODULE_ART_ROTATION))
	_check("textures de réacteur", HangarAssets.texture(79) != null
		and HangarAssets.texture(119) != null)
	var engines: Array = _overlay.call("_engine_module_ids")
	_check("au moins un réacteur", engines.size() >= 1, str(engines.size()))
	_check("au plus deux réacteurs", engines.size() <= 2, str(engines.size()))
	for module_id in engines:
		var module: ShipModule = _state.get_module(str(module_id))
		_check("réacteur sur un module du bas", module != null
			and _state.grid.module_at(module.cell + Vector2i.DOWN).is_empty())
	# Flammes : la timeline `engine.f.tl` tourne dans le hangar de l'original ;
	# elle doit s'animer, rester collée à la buse et se figer en mode rendu pour
	# garder les captures reproductibles.
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	var rest_flame := _overlay.call("flame_pose") as Vector2
	_overlay.flame_clock = 29.0 / 60.0
	var deep_flame := _overlay.call("flame_pose") as Vector2
	_check("flamme du hangar animée",
		is_equal_approx(rest_flame.x, 0.99) and is_equal_approx(deep_flame.x, 0.58),
		"%s / %s" % [rest_flame, deep_flame])
	_check("flamme du hangar collée à la buse",
		is_equal_approx(rest_flame.y, HangarAssets.flame_offset(0.99))
		and is_equal_approx(deep_flame.y, HangarAssets.flame_offset(deep_flame.x))
		and deep_flame.y < rest_flame.y, "%s / %s" % [rest_flame, deep_flame])
	_overlay.call("_process", 0.5)
	_check("flamme du hangar avance avec le temps",
		is_equal_approx(float(_overlay.get("flame_clock")), 0.5 + 29.0 / 60.0),
		str(_overlay.get("flame_clock")))
	_overlay.set_render_mode(true)
	_overlay.call("_process", 1.0)
	var frozen_flame := _overlay.call("flame_pose") as Vector2
	_check("flamme figée en mode rendu", bool(_overlay.call("is_frozen_at", 0.0))
		and frozen_flame.is_equal_approx(rest_flame), "%s / %s" % [frozen_flame, rest_flame])
	_check("horloge du hangar figée en mode rendu",
		is_zero_approx(float(_overlay.get("flame_clock"))),
		str(_overlay.get("flame_clock")))
	# Une capture de pulsation doit pouvoir viser une frame précise : la pose
	# est alors calculée depuis l'horloge figée, pas forcément la frame 0.
	_overlay.call("freeze_flame", 29.0)
	var pulse_flame := _overlay.call("flame_pose") as Vector2
	_check("pose figée sur une frame de pulsation",
		bool(_overlay.call("is_frozen_at", 29.0))
		and not bool(_overlay.call("is_frozen_at", 0.0))
		and is_equal_approx(pulse_flame.x, 0.58)
		and is_equal_approx(pulse_flame.y, HangarAssets.flame_offset(0.58))
		and not pulse_flame.is_equal_approx(frozen_flame),
		"%s / %s" % [pulse_flame, frozen_flame])
	_overlay.call("_process", 1.0)
	_check("pulsation figée stable",
		bool(_overlay.call("is_frozen_at", 29.0)), str(_overlay.get("flame_clock")))
	_overlay.call("set_render_mode", true)
	_check("le mode rendu ramène la flamme au repos",
		bool(_overlay.call("is_frozen_at", 0.0)), str(_overlay.get("flame_clock")))
	_overlay.set_render_mode(false)
	_overlay.flame_clock = 0.0
	# Le gel vient de l'écran, pas d'un réglage manuel : sans ce câblage, une
	# régression rendrait les captures instables sans qu'aucun test ne bronche.
	var render_host := Control.new()
	render_host.size = Vector2(App.STAGE_SIZE)
	add_child(render_host)
	var render_screen: Control = HANGAR_SCREEN.new()
	render_screen.size = Vector2(App.STAGE_SIZE)
	render_host.add_child(render_screen)
	render_screen.call("setup", {"renderMode": true})
	var render_overlay := render_screen.get("overlay") as HangarOverlay
	_check("écran de rendu fige les flammes", render_overlay != null
		and render_overlay.time_frozen and is_zero_approx(render_overlay.flame_clock))
	var demo_host := Control.new()
	demo_host.size = Vector2(App.STAGE_SIZE)
	add_child(demo_host)
	var demo_screen: Control = HANGAR_SCREEN.new()
	demo_screen.size = Vector2(App.STAGE_SIZE)
	demo_host.add_child(demo_screen)
	demo_screen.call("setup", {"demo": true, "savePath": "user://hangar_flame_test.json"})
	var demo_overlay := demo_screen.get("overlay") as HangarOverlay
	_check("hangar joué anime les flammes", demo_overlay != null
		and not demo_overlay.time_frozen)
	if demo_overlay != null:
		demo_screen.call("set_preview_state", _state, "")
		_check("aperçu des rendus fige les flammes", demo_overlay.time_frozen
			and is_zero_approx(demo_overlay.flame_clock))

	_start("atelier : répartition et fabrication")
	_state.engineers = 4
	_state.crystals_r = 2
	_state.crystals_g = 2
	_state.crystals_b = 2
	var craft := CraftOverlay.new()
	craft.size = Vector2(App.STAGE_SIZE)
	add_child(craft)
	craft.set_state(_state)
	_check("répartition initiale vide", craft.red == 0 and craft.green == 0 and craft.blue == 0)
	_check("ajout libre quand la couleur est à zéro", craft.can_increase("R"))
	craft.call("_begin_press", (CraftOverlay.ADD_RECTS["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.ADD_RECTS["R"] as Rect2).get_center())
	_check("cristal R alloué", craft.red == 1)
	_check("aperçu incomplet", craft.preview_module() == null and craft.error_key() == "NEED_GC")
	for color in ["G", "B"]:
		var add_rect: Rect2 = CraftOverlay.ADD_RECTS[color]
		craft.call("_begin_press", add_rect.get_center())
		craft.call("_end_press", add_rect.get_center())
	_check("un cristal de chaque couleur", craft.red == 1 and craft.green == 1
		and craft.blue == 1)
	var preview: ShipModule = craft.preview_module()
	_check("aperçu type 50 niveau 1", preview != null and preview.type_id == 50
		and preview.level == 1)
	craft.call("_begin_press", (CraftOverlay.ADD_RECTS["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.ADD_RECTS["R"] as Rect2).get_center())
	_check("second cristal R accepté", craft.red == 2)
	_check("limite d'ingénieurs atteinte", not craft.can_increase("R"))
	craft.call("_begin_press", (CraftOverlay.ADD_RECTS["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.ADD_RECTS["R"] as Rect2).get_center())
	_check("troisième cristal R refusé", craft.red == 2)
	_check("alerte ingénieurs", float(craft.get("_alert_timer")) > 0.0)
	craft.call("_begin_press", (CraftOverlay.REMOVE_RECTS["R"] as Rect2).get_center())
	craft.call("_end_press", (CraftOverlay.REMOVE_RECTS["R"] as Rect2).get_center())
	_check("cristal R retiré", craft.red == 1)
	_check("retrait impossible sous un cristal", not craft.remove("R") and craft.red == 1)
	var store_before := _state.get_store_modules().size()
	var ok_center := CraftOverlay.OK_RECT.get_center()
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	var crafted_module: ShipModule = _state.get_store_modules().back()
	_check("module type 50 dans le stock",
		_state.get_store_modules().size() == store_before + 1
		and crafted_module.type_id == 50 and crafted_module.level == 1)
	_check("cristaux débités", _state.crystals_r == 1 and _state.crystals_g == 1
		and _state.crystals_b == 1)
	_check("répartition remise à zéro", craft.red == 0 and craft.green == 0
		and craft.blue == 0)
	craft.call("_begin_press", ok_center)
	craft.call("_end_press", ok_center)
	_check("fabrication sans répartition refusée",
		_state.get_store_modules().size() == store_before + 1
		and craft.error_key() == "NEED_RC")
	var dry_state := ShipState.create_default()
	dry_state.engineers = 4
	dry_state.crystals_r = 1
	var dry := CraftOverlay.new()
	dry.size = Vector2(App.STAGE_SIZE)
	add_child(dry)
	dry.set_state(dry_state)
	dry.call("add", "R")
	dry.call("add", "R")
	_check("cristaux épuisés refusés", dry.red == 1
		and dry.status_message == DataStore.get_text("NOCRYSTALS"))
	dry.queue_free()
	var backs: Array = []
	craft.back_requested.connect(func() -> void: backs.append(true))
	craft.call("_begin_press", CraftOverlay.BACK_RECT.get_center())
	craft.call("_end_press", CraftOverlay.BACK_RECT.get_center())
	_check("retour vers le hangar", backs.size() == 1)
	craft.queue_free()

	_start("atelier : bouton du hangar")
	var craft_events: Array = []
	_overlay.craft_requested.connect(func() -> void: craft_events.append(true))
	_state.engineers = 3
	_overlay.set_state(_state)
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("bouton masqué avec trois ingénieurs", craft_events.is_empty())
	_state.engineers = 4
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("bouton atelier actif", craft_events.size() == 1, str(craft_events.size()))

	_start("atelier : retour visuel au déblocage")
	var unlock_state := ShipState.create_default()
	unlock_state.engineers = 3
	unlock_state.containers.append(-30)
	var unlock_overlay := HangarOverlay.new()
	unlock_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(unlock_overlay)
	unlock_overlay.set_state(unlock_state, "")
	_check("atelier fermé à trois ingénieurs", not unlock_overlay.lab_visible())
	unlock_overlay.call("_open_container")
	_check("quatre ingénieurs après le conteneur", unlock_state.engineers == 4,
		str(unlock_state.engineers))
	_check("message de déblocage",
		str(unlock_overlay.get("_status_message")).contains("atelier"),
		str(unlock_overlay.get("_status_message")))
	_check("cadre animé sur le bouton atelier",
		float(unlock_overlay.get("_lab_flash_timer")) > 0.0)
	unlock_overlay.call("_process", HangarOverlay.LAB_FLASH_DURATION + 0.1)
	_check("cadre éteint après le délai",
		is_zero_approx(float(unlock_overlay.get("_lab_flash_timer"))))
	var again_state := ShipState.create_default()
	again_state.engineers = 4
	again_state.containers.append(-30)
	var again_overlay := HangarOverlay.new()
	again_overlay.size = Vector2(App.STAGE_SIZE)
	add_child(again_overlay)
	again_overlay.set_state(again_state, "")
	again_overlay.call("_open_container")
	_check("pas de cadre quand l'atelier est déjà ouvert",
		is_zero_approx(float(again_overlay.get("_lab_flash_timer"))))
	_check("message d'ingénieur simple",
		str(again_overlay.get("_status_message")) == "Ingénieur recruté (5)",
		str(again_overlay.get("_status_message")))
	unlock_overlay.queue_free()
	again_overlay.queue_free()

	_start("inspection des modules : bouton du hangar")
	var module_events: Array = []
	_overlay.modules_requested.connect(func() -> void: module_events.append(true))
	_check("zones des deux boutons disjointes",
		not HangarOverlay.MODULES_RECT.intersects(HangarOverlay.LAB_RECT))
	_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	_check("le bouton LAB n'ouvre pas l'inspection", module_events.is_empty(),
		str(module_events.size()))
	_overlay.call("_begin_press", HangarOverlay.MODULES_RECT.get_center())
	_overlay.call("_end_press", HangarOverlay.MODULES_RECT.get_center())
	_check("bouton inspection actif", module_events.size() == 1,
		str(module_events.size()))

	_start("atelier : entrée depuis le hangar")
	var lab_state := ShipState.create_default()
	lab_state.engineers = 4
	var lab_hangar: Control = HANGAR_SCREEN.new()
	lab_hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(lab_hangar)
	lab_hangar.call("setup", {"state": lab_state, "savePath": "user://craft_route_test.json"})
	await get_tree().process_frame
	var lab_overlay := lab_hangar.get("overlay") as HangarOverlay
	var lab_view: Node = lab_hangar.get("_base_view")
	var hidden_names: Variant = lab_view.get("hidden_names")
	_check("bouton atelier visible dans le décor", not hidden_names.has("labBtn"))
	var lab_button := _lab_button_attrs()
	_check("bouton atelier présent dans la scène", not lab_button.is_empty())
	_check("icône du bouton atelier", int(lab_button.get("animation", 0)) == 143,
		str(lab_button.get("animation")))
	var drawn_lab := _button_rect(lab_button)
	_check("zone cliquable sur le bouton dessiné", drawn_lab == HangarOverlay.LAB_RECT,
		"%s vs %s" % [drawn_lab, HangarOverlay.LAB_RECT])
	lab_state.engineers = 3
	lab_hangar.call("_refresh_lab_button")
	hidden_names = lab_view.get("hidden_names")
	_check("bouton atelier masqué dans le décor", hidden_names.has("labBtn"))
	lab_state.engineers = 4
	lab_hangar.call("_refresh_lab_button")
	lab_overlay.call("_begin_press", HangarOverlay.LAB_RECT.get_center())
	lab_overlay.call("_end_press", HangarOverlay.LAB_RECT.get_center())
	await get_tree().process_frame
	_check("route craft active", Router.current_route == "craft", Router.current_route)
	var craft_screen := Router.current_screen
	_check("écran atelier instancié", craft_screen != null and craft_screen.get("overlay") != null)
	_check("état de l'atelier transmis", craft_screen != null
		and craft_screen.call("get_state") == lab_state)
	for suffix in ["", ".bak", ".tmp"]:
		var path := ProjectSettings.globalize_path("user://craft_route_test.json" + suffix)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

	_start("inspection des modules : entrée depuis le hangar")
	var modules_hangar: Control = HANGAR_SCREEN.new()
	modules_hangar.size = Vector2(App.STAGE_SIZE)
	host.add_child(modules_hangar)
	modules_hangar.call("setup", {"state": lab_state,
		"savePath": "user://modules_route_test.json"})
	await get_tree().process_frame
	var modules_overlay := modules_hangar.get("overlay") as HangarOverlay
	modules_overlay.call("_begin_press", HangarOverlay.MODULES_RECT.get_center())
	modules_overlay.call("_end_press", HangarOverlay.MODULES_RECT.get_center())
	await get_tree().process_frame
	_check("route modules active", Router.current_route == "modules", Router.current_route)
	_check("écran d'inspection instancié", Router.current_screen != null \
		and Router.current_screen.scene_file_path == "res://scenes/module_lab.tscn",
		str(Router.current_screen))
	for suffix in ["", ".bak", ".tmp"]:
		var modules_path := ProjectSettings.globalize_path(
			"user://modules_route_test.json" + suffix)
		if FileAccess.file_exists(modules_path):
			DirAccess.remove_absolute(modules_path)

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


func _lab_button_attrs() -> Dictionary:
	## Bouton `labBtn` du décor : un MMovieClip qui porte un MButton
	## (animation 143 = `Btn_craft`). C'est lui que `_refresh_lab_button`
	## montre ou cache, et il doit correspondre à `LAB_RECT`.
	var clip := _find_scene_node(DataStore.get_scene("hangar"), "labBtn")
	var children: Array = clip.get("children", [])
	if children.is_empty():
		return {}
	return children[0].get("attrs", {})


func _find_scene_node(node: Dictionary, name: String) -> Dictionary:
	if str(node.get("attrs", {}).get("name", "")) == name:
		return node
	for child in node.get("children", []):
		var found := _find_scene_node(child, name)
		if not found.is_empty():
			return found
	return {}


func _button_rect(attrs: Dictionary) -> Rect2:
	## `rect` de MButton : "xDyDwDh" relatif à l'origine du bouton (x, y).
	var box := str(attrs.get("rect", "")).split("d")
	if box.size() != 4:
		return Rect2()
	return Rect2(float(attrs.get("x", 0.0)) + float(box[0]),
		float(attrs.get("y", 0.0)) + float(box[1]),
		float(box[2]), float(box[3]))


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
