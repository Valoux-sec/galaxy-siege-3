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
	await _capture_fuel_low(catalog)
	await _capture_fuel_empty(catalog)
	await _capture_flight(catalog)
	await _capture_combat(catalog)
	await _capture_rifle(catalog)
	await _capture_laser(catalog)
	await _capture_laser_charge(catalog)
	await _capture_laser_beam(catalog)
	await _capture_shield(catalog)
	await _capture_protoshield(catalog)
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




func _capture_fuel_low(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen)
	# 10 % : sous le seuil de 18 %, le remplissage passe au rouge pulsé.
	screen.controller.ship.current_fuel = float(screen.controller.ship.total_fuel) * 0.1
	await _capture(screen, "fuel-low", "Jauge globale de carburant à 10 %, alerte rouge")
	_dispose(screen)


func _capture_fuel_empty(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen)
	screen.controller.ship.current_fuel = 0.0
	await _capture(screen, "fuel-empty", "Jauge globale de carburant vide")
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
	await _capture(screen, "level1-combat", "Quatre projectiles laser/plasma vers le cœur alien ; roquette chargée au repos")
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


func _capture_laser_charge(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	state.add_module(1, 1, "ship", Vector2i(3, 2))
	state.add_module(15, 6, "ship", Vector2i(5, 2))
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 150))
	screen.controller.debug_activate_objective()
	screen.advance_frames(35)
	await _capture(screen, "weapon-laser-charge",
		"LASER niveau 6 : charge du canon avant le faisceau")
	_dispose(screen)


func _capture_laser_beam(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	state.add_module(1, 1, "ship", Vector2i(3, 2))
	state.add_module(15, 6, "ship", Vector2i(5, 2))
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 150))
	screen.controller.debug_activate_objective()
	screen.advance_frames(55)
	await _capture(screen, "weapon-laser-beam",
		"LASER niveau 6 : faisceau continu après la charge")
	_dispose(screen)


func _capture_shield(catalog: ModuleCatalog) -> void:
	## Boucliers fournis aux niveaux 1 et 10 : la capture passe par le vrai
	## GameView, avec le vaisseau tourné, et vérifie que l'art reste droit
	## (rotation de couche + MODULE_ART_ROTATION + rotation de la coque).
	var state := ShipState.create_default(catalog)
	var low := state.add_module(20, 1, "ship", Vector2i(3, 2))
	var high := state.add_module(20, 10, "ship", Vector2i(5, 2))
	if low == null or high == null:
		_fail_capture(null, "modules bouclier non plaçables : %s" % state.error)
		return
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 250))
	screen.advance_frames(90)
	screen.controller.ship.rotation = -PI / 2.0
	screen.controller.ship.update_module_positions()
	var shield_report: Array = []
	for value in screen.controller.ship.modules:
		var module := value as GameShipModule
		if module == null or module.type_id != 20:
			continue
		var texture := HangarAssets.shield_art(module.level)
		if texture == null:
			_fail_capture(screen, "art du bouclier niveau %d absent" % module.level)
			return
		var layer_found := false
		for layer_value in HangarAssets.module_layers(module.source,
				screen.controller.ship.source_state.ship_level):
			var layer := layer_value as Dictionary
			if layer.get("texture", null) != texture:
				continue
			layer_found = true
			var net_rotation := float(layer.get("rotation", 0.0)) \
				+ screen.controller.ship.rotation + HangarAssets.MODULE_ART_ROTATION
			var drawn_size := texture.get_size() \
				* (layer.get("scale", Vector2.ONE) as Vector2)
			shield_report.append({
				"level": module.level,
				"shipRotation": screen.controller.ship.rotation,
				"netRotation": net_rotation,
				"drawnSize": [drawn_size.x, drawn_size.y],
			})
			if not is_equal_approx(net_rotation, screen.controller.ship.rotation) \
					or not drawn_size.is_equal_approx(
						Vector2.ONE * HangarAssets.SHIELD_DRAW_SIZE):
				_fail_capture(screen, "bouclier niveau %d mal orienté ou mal dimensionné" % module.level)
				return
		if not layer_found:
			_fail_capture(screen, "couche bouclier absente au niveau %d" % module.level)
			return
	await _capture(screen, "shield-module",
		"SHIELD niveaux 1 et 10 : art fourni droit sur un vaisseau tourné")
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["shields"] = shield_report
	_dispose(screen)


func _capture_protoshield(catalog: ModuleCatalog) -> void:
	## Protoboucliers fournis aux niveaux 1 et 5 : même contrôle que le SHIELD,
	## avec la rotation et la taille propres au type 40.
	var state := ShipState.create_default(catalog)
	var low := state.add_module(40, 1, "ship", Vector2i(3, 2))
	var high := state.add_module(40, 5, "ship", Vector2i(5, 2))
	if low == null or high == null:
		_fail_capture(null, "modules protobouclier non plaçables : %s" % state.error)
		return
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 250))
	screen.advance_frames(90)
	screen.controller.ship.rotation = -PI / 2.0
	screen.controller.ship.update_module_positions()
	var proto_report: Array = []
	for value in screen.controller.ship.modules:
		var module := value as GameShipModule
		if module == null or module.type_id != 40:
			continue
		var texture := HangarAssets.protoshield_art(module.level)
		if texture == null:
			_fail_capture(screen, "art du protobouclier niveau %d absent" % module.level)
			return
		var layer_found := false
		for layer_value in HangarAssets.module_layers(module.source,
				screen.controller.ship.source_state.ship_level):
			var layer := layer_value as Dictionary
			if layer.get("texture", null) != texture:
				continue
			layer_found = true
			var net_rotation := float(layer.get("rotation", 0.0)) \
				+ screen.controller.ship.rotation + HangarAssets.MODULE_ART_ROTATION
			var drawn_size := texture.get_size() \
				* (layer.get("scale", Vector2.ONE) as Vector2)
			proto_report.append({
				"level": module.level,
				"shipRotation": screen.controller.ship.rotation,
				"netRotation": net_rotation,
				"drawnSize": [drawn_size.x, drawn_size.y],
			})
			if not is_equal_approx(net_rotation, screen.controller.ship.rotation) \
					or not drawn_size.is_equal_approx(
						Vector2.ONE * HangarAssets.PROTOSHIELD_DRAW_SIZE):
				_fail_capture(screen, "protobouclier niveau %d mal orienté ou mal dimensionné" % module.level)
				return
		if not layer_found:
			_fail_capture(screen, "couche protobouclier absente au niveau %d" % module.level)
			return
	await _capture(screen, "protoshield-module",
		"PROTOSHIELD niveaux 1 et 5 : art fourni droit sur un vaisseau tourné")
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["protoshields"] = proto_report
	_dispose(screen)


func _capture_rocket(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_default(catalog)
	# Le module 30 doit être accolé au vaisseau : à (2, 0), il flottait à
	# l'écart et la capture ne montrait pas un tir représentatif.
	var rocket_module := state.add_module(30, 1, "ship", Vector2i(4, 1))
	if rocket_module == null:
		_fail_capture(null, "module roquette non plaçable : %s" % state.error)
		return
	# ShipGrid accepte une case isolée : sans ce contrôle, le bug du module
	# détaché pourrait revenir sans que la capture échoue.
	var attached := false
	for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not state.grid.module_at(rocket_module.cell + offset).is_empty():
			attached = true
			break
	if not attached:
		_fail_capture(null, "module roquette détaché du vaisseau")
		return
	var screen := _new_screen(state)
	var shooter: GameShipModule = null
	for value in screen.controller.ship.modules:
		if (value as GameShipModule).type_id == 30:
			shooter = value
	if shooter == null:
		_fail_capture(screen, "lance-roquettes absent du vaisseau")
		return
	# Chauffe hors de portée (150 px) avec l'arme au repos : sans cela, la
	# roquette part sur une cible proche et son délai de 250 frames empêche
	# le tir que l'on veut photographier.
	shooter.current_delay = 250
	_center(screen, Vector2(0, 420))
	screen.advance_frames(120)
	# Module.updateLogic : à un quart du délai, la roquette chargée est visible.
	shooter.current_delay = int(shooter.delay / 4.0)
	screen.advance_frames(1)
	if not shooter.loaded_rocket_visible():
		_fail_capture(screen, "roquette chargée masquée au repos")
		return
	var loaded_texture := HangarAssets.rocket_module_art(1)
	var loaded_size := HangarAssets.rocket_module_size(1)
	var projectile_texture := HangarAssets.rocket_art(1, true)
	var housing_texture := HangarAssets.rocket_base_art()
	var expected_housing := Vector2(
		float(HangarAssets.BASE_TEXTURE_SIZE.x) - 2.0 * float(HangarAssets.ROCKET_BASE_INSET),
		float(HangarAssets.BASE_TEXTURE_SIZE.y) - 2.0 * float(HangarAssets.ROCKET_BASE_INSET))
	if loaded_texture == null or projectile_texture == null or housing_texture == null \
			or loaded_texture.get_size() != HangarAssets.rocket_module_source_size(1) \
			or loaded_size != Vector2(52, 13) \
			or not is_equal_approx(
				loaded_texture.get_size().x * HangarAssets.rocket_module_draw_scale(1).x, 52.0) \
			or projectile_texture.get_width() < 64.0 \
			or housing_texture.get_size() != expected_housing:
		_fail_capture(screen, "tailles de roquette inattendues : module=%s projectile=%s boîtier=%s" % [
			loaded_texture.get_size() if loaded_texture != null else Vector2.ZERO,
			projectile_texture.get_size() if projectile_texture != null else Vector2.ZERO,
			housing_texture.get_size() if housing_texture != null else Vector2.ZERO])
		return
	await _capture(screen, "weapon-rocket", "ROCKET : lance-roquettes monté avec tourelle réduite, roquette chargée à l'échelle du module")
	# Le cœur reste visible en haut de l'écran, assez loin pour que la
	# roquette soit encore en vol au moment de la capture. On remet l'arme
	# prête et on la pointe sur le cœur activé : le projectile est créé par
	# le vrai WeaponSystem, seul le moment du tir est fixé.
	screen.controller.debug_activate_objective()
	_center(screen, Vector2(0, 220))
	shooter.gun.target = screen.controller.objective
	shooter.gun.angle = -PI / 2.0
	shooter.current_delay = 0
	shooter.current_bullet = shooter.bullets_per_volley
	var fired := false
	for _index in range(10):
		screen.advance_frames(1)
		if screen.controller.projectiles.count_by_kind("rocket") > 0:
			fired = true
			break
	if not fired:
		_fail_capture(screen, "aucun tir de roquette créé")
		return
	# La roquette démarre latéralement (sin/cos, comme Rocket.as) puis se
	# redresse ; 24 frames dégagent son culot du boîtier sans que la barre de
	# vie du cœur traverse le projectile.
	screen.advance_frames(24)
	var active_rocket: GameProjectile = null
	for value in screen.controller.projectiles.projectiles:
		var candidate := value as GameProjectile
		if candidate != null and candidate.kind == "rocket":
			active_rocket = candidate
			break
	if active_rocket == null:
		_fail_capture(screen, "roquette retirée avant la capture")
		return
	if shooter.loaded_rocket_visible():
		_fail_capture(screen, "roquette chargée encore visible après le tir")
		return
	# Dégagement réel entre le culot du projectile et le haut du boîtier :
	# une simple distance au centre ne garantirait pas que le dessin soit
	# détaché, surtout avec la rotation de la roquette.
	# La texture est en haute résolution : le contrôle doit mesurer l'image
	# réellement dessinée, pas les pixels de la source.
	var projectile_draw_scale := HangarAssets.rocket_hd_factor(active_rocket.level) \
		* active_rocket.scale
	var projectile_size := projectile_texture.get_size() * projectile_draw_scale
	var angle := active_rocket.rotation
	var half_height := (projectile_size.x * absf(sin(angle))
		+ projectile_size.y * absf(cos(angle))) * 0.5
	var half_width := (projectile_size.x * absf(cos(angle))
		+ projectile_size.y * absf(sin(angle))) * 0.5
	# Le boîtier tourne avec le module : sa hauteur à l'écran est sa largeur.
	var housing_vertical := housing_texture.get_size().x
	var housing_top := shooter.position.y - housing_vertical * 0.5
	var tail_clearance := housing_top - (active_rocket.position.y + half_height)
	var rocket_screen := active_rocket.position - screen.controller.camera
	if tail_clearance < 6.0:
		_fail_capture(screen, "roquette trop proche du boîtier : %.1f px" % tail_clearance)
		return
	if rocket_screen.x - half_width < 0.0 or rocket_screen.y - half_height < 0.0 \
			or rocket_screen.x + half_width > App.STAGE_SIZE.x \
			or rocket_screen.y + half_height > App.STAGE_SIZE.y:
		_fail_capture(screen, "roquette hors du viewport : %s" % rocket_screen)
		return
	print("[GameRender] roquette : module=%s projectile=%s dessin=%s boîtier=%s dégagement=%.1f" % [
		loaded_texture.get_size(), projectile_texture.get_size(), projectile_size,
		housing_texture.get_size(), tail_clearance])
	await _capture(screen, "weapon-rocket-flight", "ROCKET : projectile complet en vol, module vide pendant la recharge")
	_dispose(screen)


func _fail_capture(screen: GameScreen, message: String) -> void:
	push_error("[GameRender] " + message)
	_failures += 1
	if screen != null:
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
