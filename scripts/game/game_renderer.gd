class_name GameRenderer
extends Node
## Rendus de référence de l'étape 4 dans des PNG 820 x 480.
##
## Lancer :
##   godot --path . -- --render-game=docs/renders/game
##
## Chaque capture part d'un GameState neuf. Le renderer n'utilise jamais le
## réseau : il place explicitement le vaisseau, avance un nombre fixe de frames
## puis enregistre l'état complet à côté de l'image.

var output_dir := "docs/renders/game"
var _viewport: SubViewport
var _captures: Array = []
var _failures := 0


func _ready() -> void:
	_run()


func _run() -> void:
	output_dir = App.absolute_path(App.game_output)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[GameRender] dossier impossible : %s (%s)" %
			[output_dir, error_string(mkdir_error)])
		get_tree().quit(2)
		return
	var catalog := ModuleCatalog.new()
	if not catalog.loaded:
		push_error("[GameRender] catalogue illisible : %s" % catalog.error)
		get_tree().quit(2)
		return

	_viewport = SubViewport.new()
	_viewport.size = Vector2i(App.STAGE_SIZE)
	_viewport.transparent_bg = false
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	await _capture_launch(catalog)
	await _capture_start(catalog)
	await _capture_flight(catalog)
	await _capture_combat(catalog)
	await _capture_rifle(catalog)
	await _capture_laser(catalog)
	await _capture_rocket(catalog)
	await _capture_victory(catalog)
	await _capture_defeat(catalog)
	await _capture_level30(catalog)
	await _capture_level127(catalog)

	var report := {
		"ok": _failures == 0,
		"version": App.VERSION,
		"viewport": [App.STAGE_SIZE.x, App.STAGE_SIZE.y],
		"captures": _captures,
		"failures": _failures,
	}
	var report_path := output_dir.path_join("render-report.json")
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("[GameRender] %d capture(s), %d échec(s) -> %s" %
		[_captures.size(), _failures, output_dir])
	get_tree().quit(0 if _failures == 0 else 1)


func _new_screen(state: ShipState, level_x: int = 0, level_y: int = 0) -> GameScreen:
	var screen := GameScreen.new()
	screen.size = Vector2(App.STAGE_SIZE)
	_viewport.add_child(screen)
	screen.setup({
		"state": state,
		"level": level_x,
		"levelY": level_y,
		"renderMode": true,
	})
	return screen


func _dispose(screen: GameScreen) -> void:
	_viewport.remove_child(screen)
	screen.queue_free()


func _center(screen: GameScreen, offset: Vector2 = Vector2(0, 450)) -> void:
	screen.controller.debug_place_ship(screen.controller.level.lair_position() + offset)


func _capture_launch(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	var screen := _new_screen(state)
	await _capture(screen, "launch-default", "Lancement réel : vaisseau par défaut en bas du niveau 1")
	_dispose(screen)


func _capture_start(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen)
	await _capture(screen, "level1-start", "Vaisseau de démonstration au centre du niveau 1")
	_dispose(screen)


func _capture_flight(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 470))
	screen.controller.set_input({"up": true, "right": true})
	screen.advance_frames(72)
	screen.controller.set_input({})
	screen.advance_frames(6)
	await _capture(screen, "level1-flight", "Poussée simultanée haut/droite, inertie et rotation")
	_dispose(screen)


func _capture_combat(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 250))
	screen.advance_frames(120)
	screen.controller.debug_activate_objective()
	screen.advance_frames(15)
	await _capture(screen, "level1-combat", "Tirs des cinq modules offensifs vers le cœur alien")
	_dispose(screen)


func _capture_rifle(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	state.add_module(10, 1, "ship", Vector2i(3, 2))
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 150))
	screen.advance_frames(120)
	screen.controller.debug_activate_objective()
	screen.advance_frames(22)
	await _capture(screen, "weapon-rifle", "RIFLE : deux balles rapides par salve")
	_dispose(screen)


func _capture_laser(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	state.add_module(1, 1, "ship", Vector2i(3, 2))
	state.add_module(15, 1, "ship", Vector2i(5, 2))
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 150))
	screen.advance_frames(120)
	screen.controller.debug_activate_objective()
	screen.advance_frames(12)
	await _capture(screen, "weapon-laser", "LASER : trait étiré, cadence réduite par CABIN_1")
	_dispose(screen)


func _capture_rocket(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	state.add_module(30, 1, "ship", Vector2i(2, 0))
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 135))
	screen.advance_frames(120)
	screen.controller.debug_activate_objective()
	screen.advance_frames(8)
	await _capture(screen, "weapon-rocket", "ROCKET : projectile lent à tête chercheuse")
	_dispose(screen)


func _capture_victory(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 180))
	screen.controller.debug_activate_objective()
	screen.controller.debug_destroy_objective()
	await _capture(screen, "victory", "Cœur alien détruit, panneau de résultats")
	_dispose(screen)


func _capture_defeat(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 350))
	screen.controller.debug_lose()
	await _capture(screen, "defeat", "Dernière cabine détruite, panneau de défaite")
	_dispose(screen)


func _capture_level30(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_catalog_demo(catalog)
	var screen := _new_screen(state, 30)
	_center(screen, Vector2(0, 450))
	screen.advance_frames(24)
	await _capture(screen, "level30-catalog", "Niveau 30, configuration catalogue complète")
	_dispose(screen)


func _capture_level127(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state, 127)
	_center(screen, Vector2(0, 500))
	screen.controller.debug_activate_objective()
	screen.advance_frames(50)
	await _capture(screen, "level127", "Niveau 127, 26 x 128 cellules de terrain")
	_dispose(screen)


func _capture(screen: GameScreen, name: String, description: String) -> void:
	# La vue ne lit que `state.time_frames` (flammes, pulsations) : le figer
	# pendant l'attente suffit à rendre les PNG reproductibles. S'il bougeait
	# ici, un rendu en mode `_render_mode` avancerait le jeu et les captures
	# diffèreraient d'une exécution à l'autre.
	var frozen_frames: int = screen.controller.state.time_frames
	for _index in range(4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if screen.controller.state.time_frames != frozen_frames:
		push_error("[GameRender] time_frames avancé pendant le rendu de %s (%d -> %d)" %
			[name, frozen_frames, screen.controller.state.time_frames])
		_failures += 1
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("[GameRender] image vide : %s" % name)
		_failures += 1
		return
	var path := output_dir.path_join("%s.png" % name)
	var save_error := image.save_png(path)
	if save_error != OK:
		push_error("[GameRender] écriture impossible : %s (%s)" %
			[path, error_string(save_error)])
		_failures += 1
		return
	var snapshot := screen.controller.snapshot()
	_captures.append({
		"name": name,
		"file": path.get_file(),
		"description": description,
		"level": screen.controller.state.level_number,
		"phase": screen.controller.state.phase_name(),
		"image": [image.get_width(), image.get_height()],
		"camera": snapshot.get("camera", []),
		"ship": snapshot.get("ship", {}),
		"objective": snapshot.get("objective", {}),
		"weapons": snapshot.get("weaponSummary", {}),
		"projectiles": snapshot.get("projectiles", {}),
		"environment": snapshot.get("environment", {}),
	})
	print("[GameRender] %s -> %s" % [name, path])
