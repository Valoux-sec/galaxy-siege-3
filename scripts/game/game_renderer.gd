class_name GameRenderer
extends Node
## Rendus de référence de l'étape 4 dans des PNG 820 x 480.
##
## Lancer :
##   godot --path . -- --render-game=docs/renders/game
##
## Après le rendu, chaque capture est comparée pixel à pixel à son PNG de
## `docs/renders/game/baseline/` (0,2 % de pixels différents au maximum,
## réglable avec `--game-compare-threshold=` et désactivable avec
## `--no-game-compare`). Après un changement visuel voulu, copier les PNG
## validés dans `baseline/` pour figer le nouvel état.
##
## Chaque capture part d'un GameState neuf. Le renderer n'utilise jamais le
## réseau : il place explicitement le vaisseau, avance un nombre fixe de frames
## puis enregistre l'état complet à côté de l'image.

const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")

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
	await _capture_rocket_high(catalog)
	await _capture_victory(catalog)
	await _capture_victory_single(catalog)
	await _capture_victory_boss(catalog)
	await _capture_defeat(catalog)
	await _capture_level30(catalog)
	await _capture_level127(catalog)
	await _capture_hud_scales(catalog)
	await _capture_back_button_states(catalog)
	await _capture_grabber_hold(catalog)
	await _capture_grabber_magnet_level4(catalog)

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
	## `free()` immédiat : les captures s'enchaînent et `queue_free()` laissait
	## les nœuds d'effets vivants jusqu'à la sortie du processus, ce qui
	## produisait des erreurs « resources still in use at exit ».
	_viewport.remove_child(screen)
	screen.free()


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
	await _capture_rocket_level(catalog, 1, "weapon-rocket", "weapon-rocket-flight",
		"ROCKET : lance-roquettes monté avec son boîtier-tourelle, roquette chargée dans le boîtier",
		"ROCKET : projectile complet en vol, module vide pendant la recharge")


func _capture_rocket_high(catalog: ModuleCatalog) -> void:
	## Paliers du kit lance-roquettes : niveau 7 (palier 1, canard), niveau 10
	## (palier 2, noyau central), niveau 15 (palier 3, or) et niveau 20 (or et
	## trois tuyères), avec leur boîtier de lancement et la flamme en vol.
	await _capture_rocket_level(catalog, 10, "weapon-rocket-level10",
		"weapon-rocket-level10-flight",
		"ROCKET niveau 10 : roquette et boîtier HD chargés sur le module",
		"ROCKET niveau 10 : projectile HD en vol avec sa flamme")
	await _capture_rocket_level(catalog, 7, "", "weapon-rocket-level7-flight", "",
		"ROCKET niveau 7 : roquette du palier 1, canard avant et flamme ancrée sur la tuyère",
		false)
	await _capture_rocket_level(catalog, 15, "weapon-rocket-level15",
		"weapon-rocket-level15-flight",
		"ROCKET niveau 15 : premier niveau du palier or, roquette et boîtier chargés",
		"ROCKET niveau 15 : projectile or en vol avec sa flamme")
	await _capture_rocket_level(catalog, 20, "weapon-rocket-level20",
		"weapon-rocket-level20-flight",
		"ROCKET niveau 20 : roquette et boîtier les plus évolués du kit",
		"ROCKET niveau 20 : projectile à trois tuyères en vol avec sa flamme")


func _capture_rocket_level(catalog: ModuleCatalog, level: int, module_name: String,
		flight_name: String, module_description: String, flight_description: String,
		capture_module: bool = true) -> void:
	var state := ShipState.create_default(catalog)
	# Le module 30 doit être accolé au vaisseau : à (2, 0), il flottait à
	# l'écart et la capture ne montrait pas un tir représentatif.
	var rocket_module := state.add_module(30, level, "ship", Vector2i(4, 1))
	if rocket_module == null:
		_fail_capture(null, "module roquette niveau %d non plaçable : %s" % [level, state.error])
		return
	# ShipGrid accepte une case isolée : sans ce contrôle, le bug du module
	# détaché pourrait revenir sans que la capture échoue.
	var attached := false
	for offset in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not state.grid.module_at(rocket_module.cell + offset).is_empty():
			attached = true
			break
	if not attached:
		_fail_capture(null, "module roquette niveau %d détaché du vaisseau" % level)
		return
	var screen := _new_screen(state)
	var shooter: GameShipModule = null
	for value in screen.controller.ship.modules:
		if (value as GameShipModule).type_id == 30:
			shooter = value
	if shooter == null:
		_fail_capture(screen, "lance-roquettes niveau %d absent du vaisseau" % level)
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
		_fail_capture(screen, "roquette niveau %d chargée masquée au repos" % level)
		return
	var loaded_texture := HangarAssets.rocket_module_art(level)
	var loaded_size := HangarAssets.rocket_module_size(level)
	var projectile_texture := HangarAssets.rocket_art(level, true)
	var housing_texture := HangarAssets.rocket_base_art(level)
	var flame_texture := HangarAssets.rocket_flame_art()
	var expected_housing := Vector2(HangarAssets.ROCKET_BASE_TEXTURE_SIZE)
	var expected_width := float(HangarAssets.rocket_module_width())
	var expects_flame := level > 1
	if loaded_texture == null or projectile_texture == null or housing_texture == null \
			or loaded_texture.get_size() != HangarAssets.rocket_module_source_size(level) \
			or not is_equal_approx(loaded_size.x, expected_width) \
			or loaded_size.x <= 0.0 or loaded_size.y <= 0.0 \
			or loaded_size.x > expected_housing.x \
			or loaded_size.y > expected_housing.y \
			or loaded_size.x < expected_housing.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO \
			or not is_equal_approx(
				loaded_texture.get_size().x * HangarAssets.rocket_module_draw_scale(level).x,
				expected_width) \
			or projectile_texture.get_width() < 64.0 \
			or housing_texture.get_size() != expected_housing \
			or HangarAssets.rocket_has_flame(level) != expects_flame \
			or (expects_flame and flame_texture == null):
		_fail_capture(screen, "tailles de roquette niveau %d inattendues : module=%s projectile=%s boîtier=%s flamme=%s" % [
			level,
			loaded_texture.get_size() if loaded_texture != null else Vector2.ZERO,
			projectile_texture.get_size() if projectile_texture != null else Vector2.ZERO,
			housing_texture.get_size() if housing_texture != null else Vector2.ZERO,
			flame_texture.get_size() if flame_texture != null else Vector2.ZERO])
		return
	if capture_module:
		await _capture(screen, module_name, module_description)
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
		_fail_capture(screen, "aucun tir de roquette niveau %d créé" % level)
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
		_fail_capture(screen, "roquette niveau %d retirée avant la capture" % level)
		return
	if shooter.loaded_rocket_visible():
		_fail_capture(screen, "roquette niveau %d chargée encore visible après le tir" % level)
		return
	if active_rocket.level != level:
		_fail_capture(screen, "roquette niveau %d attendue, reçu %d" % [level, active_rocket.level])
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
		_fail_capture(screen, "roquette niveau %d trop proche du boîtier : %.1f px" % [
			level, tail_clearance])
		return
	if rocket_screen.x - half_width < 0.0 or rocket_screen.y - half_height < 0.0 \
			or rocket_screen.x + half_width > App.STAGE_SIZE.x \
			or rocket_screen.y + half_height > App.STAGE_SIZE.y:
		_fail_capture(screen, "roquette niveau %d hors du viewport : %s" % [
			level, rocket_screen])
		return
	print("[GameRender] roquette niveau %d : module=%s projectile=%s dessin=%s boîtier=%s dégagement=%.1f tuyère=%.1f" % [
		level, loaded_texture.get_size(), projectile_texture.get_size(), projectile_size,
		housing_texture.get_size(), tail_clearance,
		HangarAssets.rocket_tail_anchor(level)])
	await _capture(screen, flight_name, flight_description)
	_dispose(screen)


func _fail_capture(screen: GameScreen, message: String) -> void:
	push_error("[GameRender] " + message)
	_failures += 1
	if screen != null:
		_dispose(screen)


func _victory_screen_for(state: ShipState, level_x: int = 0) -> GameScreen:
	## Écran prêt à vaincre : vaisseau placé et cœur activé, comme en fin de
	## combat, pour les captures de victoire. La télémétrie de combat est
	## renseignée avant la destruction pour que les captures montrent des
	## statistiques réelles de mission (durée, tirs, dégâts, éliminations) et
	## non des zéros de debug.
	var screen := _new_screen(state, level_x)
	_center(screen, Vector2(0, 180))
	screen.controller.debug_activate_objective()
	var combat := screen.controller.state
	combat.time_frames = 3120
	combat.shots_fired = 318
	combat.shots_hit = 221
	combat.damage_dealt = 4820
	combat.damage_received = 760
	combat.enemies_destroyed = 37
	combat.modules_lost = 0
	combat.damage_by_weapon = {
		"10": {"damage": 3120, "hits": 180},
		"15": {"damage": 1700, "hits": 41},
	}
	return screen


func _prepare_win_preview(screen: GameScreen) -> void:
	## Horloge du panneau gelée à un instant où l'attribution des récompenses
	## est terminée (count-up fini, pulsation discrète déterministe).
	if screen != null and screen.ui != null:
		screen.ui.set_render_mode(true)
		screen.ui.set_win_preview_time(1.5)


func _capture_victory(catalog: ModuleCatalog) -> void:
	var screen := _victory_screen_for(ShipState.create_demo(catalog))
	screen.controller.debug_destroy_objective()
	_prepare_win_preview(screen)
	await _capture(screen, "victory", "Cœur alien détruit, panneau de résultats")
	_dispose(screen)


func _capture_victory_single(catalog: ModuleCatalog) -> void:
	## Une seule récompense : tous les autres types proposables sont déjà au
	## niveau maximal, donc le tirage ne laisse que le RIFLE niveau 2. La
	## référence couvre le dessin du module, du nom et du bouton OK unique.
	var state := ShipState.create_demo(catalog)
	state.unlocked_modules = [
		[5, 20], [10, 1], [15, 20], [20, 20], [25, 20],
		[30, 20], [40, 20], [55, 2], [56, 1], [57, 3],
		[60, 20], [61, 20], [62, 20],
	]
	var screen := _victory_screen_for(state)
	screen.controller.debug_destroy_objective()
	var options: Array = screen.ui.reward_options
	if options.size() != 1:
		_fail_capture(screen, "récompense unique attendue, %d obtenue(s)" % options.size())
		return
	var panel_rect: Rect2 = WIN_PANEL.defaults().panel
	var card_rect := GameUI.reward_card_rect(0, 1)
	if not panel_rect.encloses(card_rect) or card_rect.intersects(GameUI.WIN_OK_RECT) \
			or screen.ui.reward_selected != 0:
		_fail_capture(screen, "récompense unique : carte sélectionnée ou géométrie invalide (%s / %s)" % [
			card_rect, screen.ui.reward_selected])
		return
	_prepare_win_preview(screen)
	await _capture(screen, "victory-single",
		"Victoire à une récompense : carte d'amélioration unique sélectionnée, bouton CONFIRMER")
	_dispose(screen)


func _capture_victory_boss(catalog: ModuleCatalog) -> void:
	## Victoire contre un vrai boss (niveau 3, deux pièces) menée par les trois
	## paliers : le panneau d'amélioration doit proposer deux choix lisibles,
	## créditer la récompense de boss et valider un choix.
	var screen := _victory_screen_for(ShipState.create_demo(catalog), 2)
	var boss = screen.controller.enemies.boss if screen.controller.enemies != null else null
	if boss == null or boss.parts.is_empty():
		_fail_capture(screen, "niveau 3 : boss absent pour la capture de victoire")
		return
	boss.beams.clear()
	boss.rays.clear()
	boss.taker.clear()
	var max_hp: int = maxi(1, int(screen.controller.objective.max_hp))
	screen.controller.objective.hp = maxi(1, int(ceil(float(max_hp) * 0.60)))
	boss.update(1, screen.controller.enemies._context(1))
	screen.controller.objective.hp = maxi(1, int(ceil(float(max_hp) * 0.30)))
	boss.update(2, screen.controller.enemies._context(2))
	screen.controller.objective.take_damage(max_hp * 2)
	screen.controller.step()
	var options: Array = screen.ui.reward_options
	var state = screen.controller.state
	if state.phase != GameState.Phase.WON or options.size() != 2:
		_fail_capture(screen, "panneau d'amélioration après boss incomplet : phase %s, %d choix" % [
			state.phase_name(), options.size()])
		return
	if boss.stage_reached != 3 or state.boss_stage_reached != 3 \
			or state.boss_stage_bonus != 2 \
			or state.boss_reward_bonus != boss.reward_base() + 2:
		_fail_capture(screen, "boss : paliers ou récompense incomplets (palier %d, bonus %d)" % [
			state.boss_stage_reached, state.boss_reward_bonus])
		return
	var geom = WIN_PANEL.defaults()
	var panel_rect: Rect2 = geom.panel
	var pick_rect: Rect2 = geom.pick
	var slots: Array = geom.slots
	var geometry_ok: bool = slots.size() >= 2
	for index in range(mini(2, slots.size())):
		var slot: Dictionary = slots[index]
		var button: Rect2 = slot["button"]
		var name_rect: Rect2 = slot["name"]
		if not panel_rect.encloses(button) \
				or name_rect.position.x < panel_rect.position.x \
				or name_rect.end.x > panel_rect.end.x:
			geometry_ok = false
	if slots.size() >= 2 and (slots[0]["button"] as Rect2).intersects(slots[1]["button"] as Rect2):
		geometry_ok = false
	# Le titre des cartes est exactement « Choisissez une amélioration : » ;
	# le grappin débloqué reste une ligne de statut séparée.
	var pick_text := DataStore.get_text("UI_WIN_PICK", "default")
	var font := HangarAssets.font()
	var pick_width := font.get_string_size(pick_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		10).x
	var pick_ok: bool = not pick_text.strip_edges().is_empty() \
		and pick_width <= pick_rect.size.x - 9.0 \
		and pick_rect.position.y + font.get_descent(10) \
			<= (slots[0]["button"] as Rect2).position.y + 1.0 \
		and not pick_text.contains(HUD_SKIN._win_status_text(screen.controller)) \
		and panel_rect.encloses(geom.ok)
	if not geometry_ok or not pick_ok:
		_fail_capture(screen, "panneau d'amélioration après boss : géométrie ou consigne invalide (%s)" % pick_text)
		return
	_prepare_win_preview(screen)
	await _capture(screen, "victory-boss",
		"Boss du niveau 3 détruit, panneau d'amélioration à deux choix")
	var profile: ShipState = screen.controller.ship.source_state
	var before_crystals := int(profile.crystals)
	var pending_crystals := maxi(0, int(profile.pending_reward.get("crystals", 0)))
	# Parcours tactile complet : un clic sur la seconde carte ne fait que la
	# sélectionner ; seul le bouton de confirmation engage la récompense.
	screen._begin_pointer(screen._reward_card_rect(1, 2).get_center())
	if bool(screen.get("_outcome_claimed")) \
			or int(screen.ui.reward_selected) != 1 \
			or not profile.pending_reward.has("crystals"):
		push_error("[GameRender] sélection de carte sans confirmation incorrecte")
		_failures += 1
		_dispose(screen)
		return
	var chosen: Dictionary = options[1]
	screen._begin_pointer(screen._win_ok_rect().get_center())
	# Double appui rapide : ne doit ni créditer deux fois ni débloquer deux modules.
	screen._begin_pointer(screen._win_ok_rect().get_center())
	if not bool(screen.get("_outcome_claimed")) or not profile.pending_reward.is_empty() \
			or profile.crystals != before_crystals + pending_crystals \
			or not ProgressRules.is_unlocked(profile, int(chosen.get("type", -1)),
				int(chosen.get("level", 1))):
		push_error("[GameRender] récompense de boss non réclamée : %s" % chosen)
		_failures += 1
	_dispose(screen)


func _capture_defeat(catalog: ModuleCatalog) -> void:
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen, Vector2(0, 350))
	var combat := screen.controller.state
	combat.time_frames = 1980
	combat.shots_fired = 74
	combat.shots_hit = 39
	combat.damage_dealt = 960
	combat.damage_received = 1240
	combat.enemies_destroyed = 9
	combat.damage_by_weapon = {"10": {"damage": 620, "hits": 28}}
	screen.controller.debug_lose()
	_prepare_win_preview(screen)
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


func _capture_hud_scales(catalog: ModuleCatalog) -> void:
	var specs := [
		{"name": "hud-1280x720", "size": Vector2i(1280, 720),
			"description": "HUD à 1280 x 720 : bouton retour survolé, dans son cadre"},
		{"name": "hud-1920x1080", "size": Vector2i(1920, 1080),
			"description": "HUD à 1920 x 1080 : bouton retour survolé, dans son cadre"},
		{"name": "hud-mobile-720x1280", "size": Vector2i(720, 1280),
			"description": "HUD mobile 720 x 1280 : bouton retour survolé, dans son cadre"},
	]
	for spec in specs:
		await _capture_hud_scale(catalog, spec)


func _capture_hud_scale(catalog: ModuleCatalog, spec: Dictionary) -> void:
	var size: Vector2i = spec["size"]
	var previous := _viewport
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	_viewport = viewport
	var state := ShipState.create_demo(catalog)
	var screen := GameScreen.new()
	screen.size = Vector2(size)
	viewport.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	if screen.controller == null:
		_fail_capture(screen, "écran HUD %s non initialisé" % spec["name"])
		viewport.free()
		_viewport = previous
		return
	_center(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud_report := _hud_scale_report(screen, size)
	if not bool(hud_report["vector"]) or not bool(hud_report["insideFrame"]) \
			or not bool(hud_report["insideViewport"]) \
			or not bool(hud_report["centered"]) or not bool(hud_report["hovered"]):
		_fail_capture(screen, "bouton retour hors cadre à %s : %s" %
			[spec["name"], hud_report])
		viewport.free()
		_viewport = previous
		return
	var before := _captures.size()
	await _capture(screen, str(spec["name"]), str(spec["description"]))
	if _captures.size() > before:
		_captures[-1]["hud"] = hud_report
	_dispose(screen)
	viewport.free()
	_viewport = previous


func _hud_scale_report(screen: GameScreen, size: Vector2i) -> Dictionary:
	var back_rect := HUD_GEOMETRY.back_rect()
	var image := HUD_SKIN.back_button_rect(back_rect, false)
	var stage := screen._stage
	if stage == null:
		return {"vector": true, "insideFrame": false,
			"insideViewport": false, "centered": false, "hovered": false}
	var scale := stage.scale
	var origin := stage.position
	var frame := Rect2(origin + back_rect.position * scale, back_rect.size * scale)
	var drawn := Rect2(origin + image.position * scale, image.size * scale)
	var viewport_rect := Rect2(Vector2.ZERO, Vector2(size))
	var center := frame.get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	screen._gui_input(motion)
	return {
		"size": [size.x, size.y],
		"stageScale": [scale.x, scale.y],
		"stagePosition": [origin.x, origin.y],
		"backFrame": [frame.position.x, frame.position.y, frame.size.x, frame.size.y],
		"backImage": [drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y],
		"vector": true,
		"insideFrame": frame.grow(0.01).encloses(drawn),
		"insideViewport": viewport_rect.grow(0.01).encloses(frame),
		"centered": drawn.get_center().is_equal_approx(frame.get_center()),
		"hovered": screen._ui_hover == "back",
	}


func _capture_grabber_hold(catalog: ModuleCatalog) -> void:
	## Pince du niveau 1 pendant le retour : la ressource tenue doit rester
	## entre les mâchoires. La capture pleine page et l'agrandissement x6 le
	## montrent, avec la mesure de l'écart en pixels.
	var state := ShipState.create_demo(catalog)
	var screen := _new_screen(state)
	_center(screen)
	var controller := screen.controller
	var grabber: GameShipModule = null
	for value in controller.ship.grabbers():
		grabber = value as GameShipModule
		break
	if grabber == null:
		_fail_capture(screen, "grappin absent pour la capture de prise")
		return
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	# Au-dessus du vaisseau, en espace libre : la pince sort de 80 px, dans sa
	# portée de 90 px, et le cristal reste lisible sur le fond étoilé.
	var crystal := ResourceNode.new()
	crystal.setup("res_C", grabber.position + Vector2(0, -80))
	controller.environment.resources.append(crystal)
	# La sortie dure ~42 frames (80 px à 1,9 px par frame), puis la pince garde
	# la ressource 15 frames avant de rentrer. On attend la fin de cette pause
	# et 2 frames de retour : la capture montre la prise en mouvement, pas la
	# seule pause immobile.
	var taker: Dictionary = {}
	for _index in range(90):
		controller.environment.update(controller.ship, controller.state)
		var entries := controller.environment.taker_entries(grabber.id)
		if entries.is_empty():
			continue
		taker = entries[0] as Dictionary
		if str(taker.get("phase", "")) == "retract" \
				and int(taker.get("hold", 0)) == 0:
			break
	if str(taker.get("phase", "")) != "retract" \
			or int(taker.get("hold", 15)) != 0:
		_fail_capture(screen, "pince jamais refermée sur la ressource")
		return
	for _index in range(2):
		controller.environment.update(controller.ship, controller.state)
	if str(taker.get("phase", "")) != "retract" \
			or not controller.environment.resources.has(crystal):
		_fail_capture(screen, "cristal collecté avant la capture")
		return
	screen.view.queue_redraw()
	var art_rotation := controller.ship.rotation + HangarAssets.MODULE_ART_ROTATION
	var heading := float(taker.get("heading", 0.0)) + art_rotation
	var claw_world: Vector2 = taker.get("pos", grabber.position)
	var claw_screen := claw_world - controller.camera
	var crystal_screen := crystal.position - controller.camera
	var claw_scale := HangarAssets.grabber_claw_scale(1)
	var claw_texture := HangarAssets.grabber_art(true)
	var jaw_tip := _jaw_tip_offset(claw_texture) * claw_scale.x
	var crystal_texture := HangarAssets.texture(ResourceNode.texture_id(crystal.kind))
	var crystal_size := Vector2.ZERO
	if crystal_texture != null:
		crystal_size = HangarAssets.display_size(crystal_texture) * 0.9
	var claw_drawn := Vector2.ZERO
	if claw_texture != null:
		claw_drawn = claw_texture.get_size() * claw_scale
	var hold_offset := crystal.position.distance_to(claw_world)
	var drawn_offset := claw_screen.distance_to(crystal_screen)
	# Deux sources pour la même pointe : le ratio du PNG dans HangarAssets et le
	# scan alpha ici. Une divergence de plus de 0,5 px rendrait la capture
	# trompeuse ; on échoue plutôt que de figer une géométrie fausse.
	var expected_tip := HangarAssets.grabber_hold_offset(1)
	if absf(jaw_tip - expected_tip) > 0.5:
		_fail_capture(screen, "pointe des mâchoires à %.2f px, constante %.2f" %
			[jaw_tip, expected_tip])
		return
	if absf(hold_offset - jaw_tip) > 0.5:
		_fail_capture(screen, "cristal %.2f px hors des mâchoires" %
			[hold_offset - jaw_tip])
		return
	if absf(drawn_offset - hold_offset) > 0.1:
		_fail_capture(screen, "cristal dessiné à %.2f px, logique à %.2f" %
			[drawn_offset, hold_offset])
		return
	var report := {
		"clawScreen": [claw_screen.x, claw_screen.y],
		"headingDegrees": rad_to_deg(heading),
		"crystalScreen": [crystal_screen.x, crystal_screen.y],
		"crystalDrawn": [crystal_size.x, crystal_size.y],
		"clawDrawn": [claw_drawn.x, claw_drawn.y],
		"holdOffset": hold_offset,
		"drawnOffset": drawn_offset,
		"jawTip": jaw_tip,
		"centerPastJaws": hold_offset - jaw_tip,
		"returnFrames": 2,
	}
	print("[GameRender] pince : cristal à %.1f px du centre, mâchoires à %.1f px (%+.1f), dessin %.1f" %
		[hold_offset, jaw_tip, hold_offset - jaw_tip, drawn_offset])
	await _capture(screen, "grabber-hold",
		"Pince du niveau 1 en retour : cristal tenu entre les mâchoires")
	if not _captures.is_empty() and str(_captures[-1].get("name", "")) == "grabber-hold":
		_captures[-1]["grabber"] = report
	await _capture_grabber_hold_detail(claw_screen, heading, report)
	_dispose(screen)


func _capture_grabber_magnet_level4(catalog: ModuleCatalog) -> void:
	## Aimant du grappin niveau 4 avec un cristal à portée. L'aimant reste une
	## couche statique du module, solidaire du vaisseau : la ressource se
	## rapproche dans son rayon, mais aucune pince ne sort et aucune tige n'est
	## dessinée. Le rapport attache les mesures à la capture.
	var state := ShipState.new(catalog)
	if state.catalog == null or not state.catalog.loaded:
		_fail_capture(null, "catalogue absent pour la capture de l'aimant niveau 4")
		return
	var cabin := state.add_module(0, 1, "ship", Vector2i(4, 2))
	var source := state.add_module(25, 4, "ship", Vector2i(4, 3))
	var tank := state.add_module(5, 1, "ship", Vector2i(4, 4))
	if cabin == null or source == null or tank == null or not state.is_valid():
		_fail_capture(null, "vaisseau de l'aimant niveau 4 invalide : %s" % state.error)
		return
	var screen := _new_screen(state)
	_center(screen)
	var controller := screen.controller
	var grabber: GameShipModule = null
	for value in controller.ship.grabbers():
		grabber = value as GameShipModule
		break
	if grabber == null or int(grabber.level) != 4 \
			or grabber.source == null or int(grabber.source.level) != 4:
		_fail_capture(screen, "grappin niveau 4 absent de la capture de l'aimant")
		return
	# Vaisseau vertical cabine/grappin/réservoir : la case à droite du
	# grappin est libre, le cristal et l'aimant restent lisibles ensemble.
	controller.environment.resources.clear()
	controller.environment.takers.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var crystal := ResourceNode.new()
	var start := grabber.position + Vector2(76.0, 0.0)
	crystal.setup("res_C", start)
	controller.environment.resources.append(crystal)
	var pull_frames := 12
	for _index in range(pull_frames):
		controller.environment.update(controller.ship, controller.state)
	# Translation du vaisseau : le module et son aimant gardent leur position
	# locale ; aucune entrée de pince n'est créée.
	var module_before := grabber.position
	var local_before := module_before - controller.ship.position
	var ship_before := controller.ship.position
	controller.ship.position = ship_before + Vector2(18.0, -9.0)
	controller.ship.update_module_positions()
	var local_after := grabber.position - controller.ship.position
	var follows_ship := local_after.is_equal_approx(local_before) \
		and grabber.position.is_equal_approx(controller.ship.position + local_before)
	var entries_after_move := controller.environment.taker_entries(grabber.id).size()
	var table_after_move := controller.environment.takers.has(grabber.id)
	controller.ship.position = ship_before
	controller.ship.update_module_positions()
	follows_ship = follows_ship and grabber.position.is_equal_approx(module_before)
	var level := grabber.level
	var magnet := HangarAssets.magnet_art(level)
	var layers := HangarAssets.module_layers(grabber.source,
		controller.ship.source_state.ship_level)
	var magnet_layers := 0
	var magnet_layer_ok := false
	var magnet_offset := Vector2.ZERO
	var tether_layers := 0
	var tether_textures: Array = [HangarAssets.grabber_wire(),
		HangarAssets.grabber_art(true), HangarAssets.grabber_art(false),
		HangarAssets.grabber_drone_art(2), HangarAssets.grabber_drone_art(3),
		HangarAssets.grabber_flame_art()]
	for value in layers:
		var layer := value as Dictionary
		var layer_texture: Variant = layer.get("texture", null)
		if layer_texture != null and tether_textures.has(layer_texture):
			tether_layers += 1
		if not bool(layer.get("grabber", false)):
			continue
		magnet_layers += 1
		var offset := layer.get("offset", Vector2.ZERO) as Vector2
		magnet_offset = offset
		var layer_scale := layer.get("scale", Vector2.ONE) as Vector2
		if magnet != null and layer_texture == magnet and offset == Vector2.ZERO \
				and is_zero_approx(float(layer.get("rotation", 0.0))) \
				and layer_scale.is_equal_approx(HangarAssets.magnet_draw_scale(level)):
			magnet_layer_ok = true
	var static_ok := HangarAssets.uses_magnet(level) \
		and not HangarAssets.grabber_extends(level) \
		and not HangarAssets.grabber_uses_wire(level) \
		and not HangarAssets.grabber_uses_drone(level)
	var taker_entries_final := controller.environment.taker_entries(grabber.id).size()
	var table_final := controller.environment.takers.has(grabber.id)
	var no_taker := entries_after_move == 0 and not table_after_move \
		and taker_entries_final == 0 and not table_final
	var distance := grabber.position.distance_to(crystal.position)
	var pulled := start.distance_to(crystal.position)
	var pull_expected := float(pull_frames) * EnvironmentController.MAGNET_SPEED
	var resource_ok := controller.environment.resources.has(crystal) \
		and crystal.state == "idle" and grabber.current_loading == 0 \
		and distance < grabber.weapon_range \
		and distance > EnvironmentController.TAKER_GRAB_DISTANCE \
		and absf(pulled - pull_expected) < 0.05
	var grabber_screen := grabber.position - controller.camera
	var crystal_screen := crystal.position - controller.camera
	var visible_ok := Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE)).has_point(grabber_screen) \
		and Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE)).has_point(crystal_screen) \
		and crystal_screen.x > grabber_screen.x + 20.0
	if not (static_ok and magnet_layers == 1 and magnet_layer_ok and tether_layers == 0 \
			and no_taker and follows_ship and resource_ok and visible_ok):
		_fail_capture(screen, "aimant niveau 4 incohérent : statique=%s aimants=%d couche=%s tiges=%d pince=%s ancre=%s ressource=%s visible=%s" % [
			static_ok, magnet_layers, magnet_layer_ok, tether_layers, no_taker,
			follows_ship, resource_ok, visible_ok])
		return
	var report := {
		"moduleLevel": grabber.level,
		"sourceLevel": grabber.source.level,
		"range": grabber.weapon_range,
		"usesMagnet": HangarAssets.uses_magnet(level),
		"extends": HangarAssets.grabber_extends(level),
		"usesWire": HangarAssets.grabber_uses_wire(level),
		"takerEntries": taker_entries_final,
		"magnetLayers": magnet_layers,
		"tetherLayers": tether_layers,
		"magnetLayerOffset": [magnet_offset.x, magnet_offset.y],
		"followsShip": follows_ship,
		"resourceInRange": resource_ok,
		"resourceDistance": distance,
		"resourcePulled": pulled,
		"pullFrames": pull_frames,
		"grabberScreen": [grabber_screen.x, grabber_screen.y],
		"resourceScreen": [crystal_screen.x, crystal_screen.y],
		"magnetDrawn": [
			snappedf(magnet.get_size().x * HangarAssets.magnet_draw_scale(level).x, 0.01) if magnet != null else 0.0,
			snappedf(magnet.get_size().y * HangarAssets.magnet_draw_scale(level).y, 0.01) if magnet != null else 0.0],
	}
	print("[GameRender] aimant niveau 4 : ressource à %.1f px (%.1f px tirés), 0 pince, 0 tige" %
		[distance, pulled])
	await _capture(screen, "grabber-magnet-level4",
		"Grappin niveau 4 : aimant fixe sur le vaisseau, cristal à portée sans tige")
	if not _captures.is_empty() \
			and str(_captures[-1].get("name", "")) == "grabber-magnet-level4":
		_captures[-1]["grabber"] = report
	_dispose(screen)


static func _jaw_tip_offset(texture: Texture2D) -> float:
	## Distance, en pixels source, du centre de l'image à la pointe visible des
	## mâchoires. Le PNG de la pince est déjà recadré sur son alpha.
	if texture == null:
		return 0.0
	var image := texture.get_image()
	if image == null or image.is_empty():
		return 0.0
	var width := image.get_width()
	var height := image.get_height()
	for x in range(width - 1, maxi(width - 160, -1), -1):
		for y in range(height):
			if image.get_pixel(x, y).a > 0.125:
				return x - width * 0.5
	return 0.0


func _capture_grabber_hold_detail(claw_screen: Vector2, heading: float,
		report: Dictionary) -> void:
	## Agrandissement x6 autour de la pince : à 820 x 480, la pince fait
	## 19 x 25 px et l'écart de quelques pixels ne se voit pas sur la capture
	## pleine page. L'image est un recadrage de la capture déjà écrite, donc
	## elle reste identique d'une exécution à l'autre.
	var full := Image.load_from_file(output_dir.path_join("grabber-hold.png"))
	if full == null or full.is_empty():
		push_error("[GameRender] capture de pince illisible pour l'agrandissement")
		_failures += 1
		return
	var focus := claw_screen + Vector2(cos(heading), sin(heading)) * 7.5
	var crop_size := Vector2i(120, 96)
	var crop_pos := Vector2i(
		int(clampf(focus.x - crop_size.x * 0.5, 0.0,
			App.STAGE_SIZE.x - crop_size.x)),
		int(clampf(focus.y - crop_size.y * 0.5, 0.0,
			App.STAGE_SIZE.y - crop_size.y)))
	var detail := full.get_region(Rect2i(crop_pos, crop_size))
	detail.resize(crop_size.x * 6, crop_size.y * 6, Image.INTERPOLATE_NEAREST)
	var path := output_dir.path_join("detail-grabber-hold.png")
	var save_error := detail.save_png(path)
	if save_error != OK:
		push_error("[GameRender] écriture impossible : %s (%s)" %
			[path, error_string(save_error)])
		_failures += 1
		return
	_captures.append({
		"name": "detail-grabber-hold",
		"file": path.get_file(),
		"description": "Pince pendant le retour, agrandissement x6 : cristal et mâchoires",
		"detailOf": "grabber-hold",
		"image": [detail.get_width(), detail.get_height()],
		"grabber": report,
	})


func _capture_back_button_states(catalog: ModuleCatalog) -> void:
	## Trois états du bouton retour, à la résolution de référence bureau. Chaque
	## capture part d'un écran neuf et vérifie que l'image dessinée reste dans
	## le cadre du bouton.
	var specs := [
		{"name": "hud-back-idle", "state": "idle",
			"description": "Bouton retour au repos, pointeur hors du bouton"},
		{"name": "hud-back-hover", "state": "hover",
			"description": "Bouton retour survolé, halo allumé"},
		{"name": "hud-back-pressed", "state": "pressed",
			"description": "Bouton retour enfoncé, image réduite dans son cadre"},
	]
	for spec in specs:
		await _capture_back_button_state(catalog, spec)


func _capture_back_button_state(catalog: ModuleCatalog, spec: Dictionary) -> void:
	var size := Vector2i(1280, 720)
	var previous := _viewport
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	_viewport = viewport
	var state := ShipState.create_demo(catalog)
	var screen := GameScreen.new()
	screen.size = Vector2(size)
	viewport.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	if screen.controller == null:
		_fail_capture(screen, "écran du bouton retour non initialisé (%s)" % spec["name"])
		viewport.free()
		_viewport = previous
		return
	_center(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	var report := _back_button_state_report(screen, size, str(spec["state"]))
	var pressed_ok := str(spec["state"]) != "pressed" \
		or float(report["imageScale"]) <= 0.95
	if not bool(report["vector"]) or not bool(report["insideFrame"]) \
			or not bool(report["insideViewport"]) \
			or not bool(report["centered"]) or not bool(report["stateOk"]) \
			or not pressed_ok:
		_fail_capture(screen, "bouton retour %s hors cadre : %s" %
			[spec["state"], report])
		viewport.free()
		_viewport = previous
		return
	var before := _captures.size()
	await _capture(screen, str(spec["name"]), str(spec["description"]))
	if _captures.size() > before:
		_captures[-1]["hud"] = report
	_dispose(screen)
	viewport.free()
	_viewport = previous


func _back_button_state_report(screen: GameScreen, size: Vector2i,
		button_state: String) -> Dictionary:
	var back_rect := HUD_GEOMETRY.back_rect()
	var pressed := button_state == "pressed"
	var image := HUD_SKIN.back_button_rect(back_rect, pressed)
	var stage := screen._stage
	if stage == null:
		return {"vector": true, "state": button_state,
			"stateOk": false, "insideFrame": false, "insideViewport": false,
			"centered": false, "imageScale": 0.0}
	var scale := stage.scale
	var origin := stage.position
	var frame := Rect2(origin + back_rect.position * scale, back_rect.size * scale)
	var drawn := Rect2(origin + image.position * scale, image.size * scale)
	var viewport_rect := Rect2(Vector2.ZERO, Vector2(size))
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(8, 8) if button_state == "idle" else frame.get_center()
	screen._gui_input(motion)
	screen.ui.back_pressed = pressed
	screen.ui.queue_redraw()
	var hovered := screen._ui_hover == "back"
	var state_ok := false
	match button_state:
		"idle":
			state_ok = not hovered and not screen.ui.back_pressed
		"hover":
			state_ok = hovered and not screen.ui.back_pressed
		"pressed":
			state_ok = hovered and screen.ui.back_pressed
	return {
		"size": [size.x, size.y],
		"state": button_state,
		"stageScale": [scale.x, scale.y],
		"stagePosition": [origin.x, origin.y],
		"backFrame": [frame.position.x, frame.position.y, frame.size.x, frame.size.y],
		"backImage": [drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y],
		"vector": true,
		"insideFrame": back_rect.grow(0.01).encloses(image),
		"insideViewport": viewport_rect.grow(0.01).encloses(frame),
		"centered": drawn.get_center().is_equal_approx(frame.get_center()),
		"hovered": hovered,
		"pressed": screen.ui.back_pressed,
		"stateOk": state_ok,
		"imageScale": image.size.x / maxf(back_rect.size.x, 0.001),
	}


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
