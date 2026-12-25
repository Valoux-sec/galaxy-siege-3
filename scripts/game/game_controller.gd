class_name GameController
extends RefCounted
## Orchestrateur d'une partie : chargement, boucle fixe, caméra et transitions.
##
## Reprend GameplayScene.update :
## - la caméra suit le vaisseau avec inertie (facteurs 1/90 puis 0.7) ;
## - la cible verticale de la caméra est 300 px, l'horizontale 375 px ;
## - la caméra est bornée par `boundLeft/Right/Up/Down` ;
## - une seule cabine détruite en dernier provoque la défaite ;
## - la destruction du cœur alien provoque la victoire.
## Depuis l'étape 5, `EnemySystem` exécute les vagues, les aliens, les espions
## et la base-boss dans la même boucle fixe. Les projectiles ennemis réutilisent
## `ProjectileSystem` et les cibles sont les modules de l'étape 4.

signal phase_changed(phase: int)
signal objective_activated

const FIXED_STEP := 1.0 / 60.0
const CAMERA_TARGET := Vector2(375, 300)
const CAMERA_LOCK_FRICTION := 0.98
const CAMERA_START_Y := 240.0
const SCREEN_SIZE := Vector2(820, 480)
## Rayon tactile autour du joystick fixe : zone assez large pour poser le
## pouce sans viser, sans voler les boutons du HUD.
const FIXED_STICK_TOUCH_RADIUS := 112.0
const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")

var state: GameState = GameState.new()
var level: LevelManager = LevelManager.new()
var ship: ShipController = ShipController.new()
var weapons: WeaponSystem = WeaponSystem.new()
var projectiles: ProjectileSystem = ProjectileSystem.new()
var collisions: CollisionSystem = CollisionSystem.new()
var health: HealthSystem = HealthSystem.new()
var environment: EnvironmentController = EnvironmentController.new()
## Environnement de niveau (astéroïdes, turbulence, gravité). Les tests de
## boss isolés peuvent le désactiver avant `setup()` pour ne mesurer que le
## combat ; la Faille reste toujours neutre.
var environments_enabled := true
var level_environment: LevelEnvironment = LevelEnvironment.new()
var objective: ObjectiveTarget = ObjectiveTarget.new()
var enemies: EnemySystem = EnemySystem.new()
var effects: Effects = Effects.new()

var camera := Vector2.ZERO
var camera_speed := Vector2.ZERO
## Décalage des seules couches parallaxe. Le rebase décale la caméra monde de
## 1 500 px ; sans ce contrepoids, les planètes sauteraient de 270 px.
var background_offset := Vector2.ZERO
var input: Dictionary = {"up": false, "down": false, "left": false, "right": false}
var key_input: Dictionary = {"up": false, "down": false, "left": false, "right": false}
var pointer := Vector2.ZERO
var pointer_down := false
## Joystick tactile libre : le centre est le point de contact initial et le
## vecteur est borné à `HUD_GEOMETRY.JOYSTICK_LIMIT`. Il reste actif pendant
## toute la durée du glissement, sans changer de mode en sortant d'une zone.
var joystick_active := false
var joystick_origin := Vector2.ZERO
var joystick_offset := Vector2.ZERO
## Préférences tactiles recopiées de `ShipState` au démarrage : mode libre ou
## fixe, côté gaucher, position, taille, opacité, sensibilité et effets réduits.
var touch_mode := "float"
var touch_left_handed := false
var touch_anchor_slot := 0
var touch_scale := 1.0
var touch_opacity := 1.0
var touch_sensitivity := 1.0
var reduced_effects := false
var effects_quality := "high"
var fps_cap := 60
var module_hit_events: Array = []
var objective_events: Array = []
## Dernier total de projectiles joueurs comptabilisé dans la télémétrie.
var _last_player_shots_total := 0
## Copie du réglage de vibrations pour les replis sans profil (tests, écrans).
var haptics_enabled := true
var audio_events: Array = []
## Sons produits hors pas de jeu (clic sur un bouton de module) : ils sont
## recopiés dans `audio_events` au début du pas suivant, avant que l'écran ne
## les consomme, au lieu d'être effacés par `audio_events.clear()`.
var queued_audio: Array = []
var nuclear_blasts: Array = []
var repair_waves: Array = []
var support_wings: Array = []
var special_events: Array = []
var title := ""
## Mode Faille : aucune planète, aucun objectif de campagne ; un boss de
## palier apparaît toutes les 5 vagues. Le directeur de
## vagues de FarmRun remplace WaveManager et les récompenses de campagne.
var farm_mode := false
var farm_seed := 0
var farm_result: Dictionary = {}


func setup(ship_state: ShipState, level_x: int = 0, level_y: int = 0,
		autostart: bool = true, defer_appearances: bool = false) -> bool:
	if ship_state == null:
		return false
	farm_mode = false
	farm_result.clear()
	if not level.load_data():
		return false
	var level_data := level.load_level(level_x, level_y)
	if level_data.is_empty():
		return false
	level_x = int(level_data.get("x", level_x))
	state = GameState.new()
	state.configure(level_data, int(level_data.get("seed", 0)),
		int(level_data.get("rewardCrystals", 0)))
	ship.setup(ship_state)
	apply_touch_settings(ship_state.touch_settings())
	ship.unlimited_fuel = false
	ship.position = level.ship_start(ship.height)
	ship.update_module_positions()
	ship.current_fuel = float(ship.total_fuel)
	objective.setup(level.lair_position())
	projectiles.setup(level.terrain.world_size())
	_last_player_shots_total = 0
	weapons.setup(ship, projectiles)
	environment.setup(level_data, level.terrain, ship_state)
	level_environment.setup(level_data, not environments_enabled)
	enemies.setup(level_data, ship, projectiles, health, state, environment,
		objective, weapons, Callable(self, "damage_ship_module"), -1,
		defer_appearances)
	enemies.effects = effects
	weapons.register_target(objective)
	camera = ship.position - Vector2(CAMERA_TARGET.x, CAMERA_START_Y)
	camera_speed = Vector2.ZERO
	background_offset = Vector2.ZERO
	_clamp_camera()
	cancel_pointer()
	module_hit_events.clear()
	objective_events.clear()
	audio_events.clear()
	queued_audio.clear()
	nuclear_blasts.clear()
	repair_waves.clear()
	for wing in support_wings:
		(wing as SupportWing).release()
	support_wings.clear()
	special_events.clear()
	title = "SECTEUR %02d" % state.level_number
	state.phase_changed.connect(_on_state_phase)
	if autostart:
		start()
	return true


func setup_farm(ship_state: ShipState, seed_value: int = 424242) -> bool:
	## Même vaisseau, mêmes modules et mêmes collisions que les planètes, mais
	## un niveau ouvert dédié et un directeur infini. `state.level_x` reste -1 : rien
	## dans `complete_level`, `award_choices` ou les trophées ne peut être
	## déclenché par une session de Faille.
	if ship_state == null:
		return false
	if not level.load_data():
		return false
	var level_data := level.load_farm(seed_value)
	if level_data.is_empty():
		return false
	farm_mode = true
	farm_seed = seed_value
	farm_result.clear()
	state = GameState.new()
	state.configure(level_data, seed_value, 0)
	ship.setup(ship_state)
	apply_touch_settings(ship_state.touch_settings())
	ship.unlimited_fuel = true
	ship.position = level.ship_start(ship.height)
	ship.update_module_positions()
	ship.current_fuel = maxf(float(ship.total_fuel), 1.0)
	objective.setup(level.lair_position())
	projectiles.setup(level.terrain.world_size())
	_last_player_shots_total = 0
	weapons.setup(ship, projectiles)
	environment.setup(level_data, level.terrain, ship_state)
	# La Faille ne reçoit jamais d'environnement de campagne : son équilibre
	# et sa montée libre restent inchangés.
	level_environment.setup(level_data, true)
	enemies.setup(level_data, ship, projectiles, health, state, environment,
		objective, weapons, Callable(self, "damage_ship_module"), seed_value)
	enemies.effects = effects
	# Ne pas enregistrer l'objectif lointain : il n'existe aucun cœur alien
	# dans la Faille, et les tourelles ne doivent pas consommer un verrou de
	# ciblage dessus.
	camera = ship.position - Vector2(CAMERA_TARGET.x, CAMERA_START_Y)
	camera_speed = Vector2.ZERO
	background_offset = Vector2.ZERO
	_clamp_camera()
	cancel_pointer()
	module_hit_events.clear()
	objective_events.clear()
	audio_events.clear()
	queued_audio.clear()
	nuclear_blasts.clear()
	repair_waves.clear()
	for wing in support_wings:
		(wing as SupportWing).release()
	support_wings.clear()
	special_events.clear()
	title = "FAILLE DE CRISTAUX"
	state.phase_changed.connect(_on_state_phase)
	start()
	return true


func start() -> void:
	if state.begin():
		camera = ship.position - Vector2(CAMERA_TARGET.x, CAMERA_START_Y)
		background_offset = Vector2.ZERO
		_clamp_camera()


func _on_state_phase(phase: int) -> void:
	# `step()` s'arrête dès que la partie est finie : sans cette remise à zéro,
	# une commande maintenue au moment de la victoire ou de la défaite laisserait
	# la flamme allumée derrière le panneau de fin.
	if ship != null and (phase == GameState.Phase.WON or phase == GameState.Phase.LOST):
		ship.disable_engines()
	phase_changed.emit(phase)


func set_input(value: Dictionary) -> void:
	var up := bool(value.get("up", false))
	var down := bool(value.get("down", false))
	var left := bool(value.get("left", false))
	var right := bool(value.get("right", false))
	key_input["up"] = up
	key_input["down"] = down
	key_input["left"] = left
	key_input["right"] = right
	input["up"] = up
	input["down"] = down
	input["left"] = left
	input["right"] = right


func apply_touch_settings(settings: Dictionary) -> void:
	var mode := str(settings.get("touchMode", "float"))
	touch_mode = mode if mode in ["fixed", "dynamic"] else "float"
	touch_left_handed = bool(settings.get("leftHanded", false))
	touch_anchor_slot = clampi(int(settings.get("anchorSlot", 0)), 0, 1)
	touch_scale = clampf(float(settings.get("scale", 1.0)), 0.75, 1.35)
	touch_opacity = clampf(float(settings.get("opacity", 1.0)), 0.25, 1.0)
	touch_sensitivity = clampf(float(settings.get("sensitivity", 1.0)), 0.5, 2.0)
	var quality := str(settings.get("effectsQuality", ""))
	if quality not in ["low", "medium", "high"]:
		quality = "low" if bool(settings.get("reducedEffects", false)) else "high"
	effects_quality = quality
	reduced_effects = quality == "low"
	fps_cap = 30 if int(settings.get("fpsCap", 60)) == 30 else 60
	haptics_enabled = bool(settings.get("haptics", true))
	if joystick_active and touch_mode == "fixed":
		joystick_origin = stick_center()
		joystick_offset = Vector2.ZERO
	elif joystick_active and touch_mode == "dynamic":
		# La base reste sous le pouce ; le décalage est recalculé depuis
		# cette base pour conserver une direction continue.
		joystick_offset = (pointer - joystick_origin).limit_length(stick_limit())


func stick_center() -> Vector2:
	## Ancre du joystick en repère de jeu 820 x 480 : gauche/bas par défaut
	## (repère historique), miroir à droite en mode gaucher, variante milieu.
	var center_x := 750.0 if touch_left_handed else 70.0
	var center_y := 240.0 if touch_anchor_slot == 1 else 412.0
	return Vector2(center_x, center_y)


func stick_limit() -> float:
	return HUD_GEOMETRY.JOYSTICK_LIMIT * touch_scale


func stick_deadzone() -> float:
	## La sensibilité élargit ou resserre la zone morte : à 130 %, un petit
	## geste suffit ; à 70 %, il faut pousser plus loin pour partir.
	return HUD_GEOMETRY.JOYSTICK_DEADZONE * touch_scale / maxf(0.1, touch_sensitivity)


func inside_fixed_stick_zone(point: Vector2) -> bool:
	return point.distance_to(stick_center()) <= FIXED_STICK_TOUCH_RADIUS * touch_scale


func _clear_joystick() -> void:
	joystick_active = false
	joystick_origin = Vector2.ZERO
	joystick_offset = Vector2.ZERO


func set_pointer(value: Vector2, down: bool) -> void:
	## Entrée souris (ou test) : elle remplace toujours un joystick tactile en cours.
	pointer = value
	pointer_down = down
	_clear_joystick()


func begin_joystick(origin: Vector2) -> void:
	## Début d'un glissement tactile. En mode libre, le joystick naît sous le
	## doigt ; en mode fixe, il reste ancré à sa base et le glissement se
	## mesure depuis cette base (le pouce peut se poser dans la zone large).
	joystick_active = true
	joystick_origin = stick_center() if touch_mode == "fixed" else origin
	joystick_offset = Vector2.ZERO
	pointer = origin
	pointer_down = true


func move_joystick(value: Vector2) -> void:
	if not joystick_active:
		return
	pointer = value
	var delta := value - joystick_origin
	var limit := stick_limit()
	if touch_mode == "dynamic" and delta.length() > limit:
		# Joystick dynamique : en butée, la base suit le doigt pour rester
		# sous le pouce ; inverser le geste répond sans avoir à lever le doigt.
		var direction := delta.normalized()
		joystick_origin = value - direction * limit
		joystick_offset = direction * limit
	else:
		joystick_offset = delta.limit_length(limit)


func end_joystick() -> void:
	_clear_joystick()
	pointer_down = false


func cancel_pointer() -> void:
	pointer_down = false
	_clear_joystick()


func _apply_stick_direction(delta: Vector2) -> void:
	if delta.length() <= stick_deadzone():
		return
	if absf(delta.x) > absf(delta.y) * 0.5:
		input["right" if delta.x > 0 else "left"] = true
	if absf(delta.y) > absf(delta.x) * 0.5:
		input["down" if delta.y > 0 else "up"] = true


func _apply_pointer_input() -> void:
	if not pointer_down:
		return
	if joystick_active:
		_apply_stick_direction(joystick_offset)
		return
	if touch_mode == "fixed":
		var fixed_center := stick_center()
		if pointer.distance_to(fixed_center) <= FIXED_STICK_TOUCH_RADIUS * touch_scale:
			_apply_stick_direction(pointer - fixed_center)
		return
	var screen_ship := ship.screen_position(camera)
	if pointer.x < HUD_GEOMETRY.JOYSTICK_TOUCH_X \
			and pointer.y > HUD_GEOMETRY.JOYSTICK_TOUCH_Y:
		# Zone du joystick fixe de UIpanel (70, 412), rect 140 x 125.
		_apply_stick_direction(pointer - HUD_GEOMETRY.JOYSTICK_CENTER)
		return
	# GameplayScene.update : la souris maintient une direction par rapport au
	# vaisseau, avec une zone morte de 20 px.
	if pointer.y < screen_ship.y - 20.0:
		input["up"] = true
	elif pointer.y > screen_ship.y + 20.0:
		input["down"] = true
	if pointer.x < screen_ship.x - 20.0:
		input["left"] = true
	elif pointer.x > screen_ship.x + 20.0:
		input["right"] = true


func step() -> void:
	if not state.is_playing():
		return
	audio_events.clear()
	for cue in queued_audio:
		audio_events.append(cue)
	queued_audio.clear()
	if farm_mode and ship != null and ship.position.y < LevelManager.FARM_REBASE_Y:
		_extend_farm_world()
	# Une seule valeur de `lockScreenCounter` pour le vaisseau et la caméra.
	# Wave.spawnProcess ne remet le verrou de vague à 35 qu'en fin de frame ;
	# AlienHeart expose 56120 après l'éveil du boss.
	var screen_lock := 0
	if enemies != null:
		screen_lock = enemies.screen_lock_frames()
	state.time_frames += 1
	input["up"] = key_input["up"]
	input["down"] = key_input["down"]
	input["left"] = key_input["left"]
	input["right"] = key_input["right"]
	_apply_pointer_input()
	# Poussée de rafale ou attraction gravitationnelle avant le pas du vaisseau.
	level_environment.apply_forces(ship)
	ship.step(state, level, camera, input, screen_lock > 0)
	# Ship.as : alerte unique lorsque le carburant atteint zéro.
	if ship.current_fuel <= 0.0 and not ship.fuel_alerted:
		ship.fuel_alerted = true
		audio_events.append({"id": 25, "volume": 1.0})
	if not farm_mode:
		# Le cœur s'éveille à moins de 500 x 300 px, avant les IA ennemies.
		var activated := objective.update_activation(ship.position, state.time_frames)
		if activated:
			objective_events.append({"type": "activated", "frame": state.time_frames})
			objective_activated.emit()
	enemies.set_camera(camera)
	# Les cibles sont recalées avant le contexte : les disques de collision des
	# boucliers sont ceux de cette frame, comme les cercles dessinés.
	enemies.sync_module_targets()
	enemies.update(state.time_frames)
	weapons.update(state.time_frames)
	# Les tirs créés cette frame sont comptés avant toute résolution de
	# victoire par projectile, pour que le rapport les inclue.
	_record_player_shots()
	# Le champ de force des boucliers est vérifié avant les modules : un tir
	# ennemi qui entre dans le rond est bloqué et renvoyé, même s'il visait
	# une autre pièce. Les cibles ont été recalées avant le contexte, donc le
	# disque de collision est le cercle dessiné à cette frame.
	projectiles.update(weapons.targets, enemies.shield_fields)
	level_environment.resolve_projectile_hits(projectiles,
		projectiles.effects)
	_resolve_projectile_hits()
	# Bombes, vagues de réparation et vaisseaux support agissent après les
	# projectiles mais avant le nettoyage des ennemis, pour que les morts de
	# l'onde atomique soient comptées dans la même frame.
	_update_special_modules()
	_record_player_shots()
	enemies.post_projectiles(state.time_frames)
	health.regen_shields(ship, state.time_frames)
	environment.update(ship, state)
	level_environment.update(ship, camera,
		Callable(self, "damage_ship_module"))
	if not farm_mode:
		_resolve_objective()
	_update_camera(screen_lock)


func background_camera() -> Vector2:
	## Caméra des couches parallaxe. Le fond ne suit pas le décalage du rebase :
	## sinon les planètes et la nébuleuse sautent à chaque extension.
	return camera + background_offset


func _extend_farm_world() -> void:
	## Le vaisseau approche du sommet de la fenêtre : le niveau ajoute des
	## rangées et tout le monde est décalé vers le bas. La scène visible, fond
	## compris, reste la même, mais la montée n'a plus de plafond.
	var delta := level.extend_farm_top(LevelManager.FARM_REBASE_ROWS)
	if delta <= 0.0:
		return
	ship.position.y += delta
	ship.update_module_positions()
	camera.y += delta
	camera_speed = Vector2.ZERO
	background_offset.y -= delta
	if enemies != null:
		enemies.camera = camera
		for value in enemies.enemies:
			var enemy := value as EnemyBase
			if enemy != null:
				enemy.position.y += delta
		for value in enemies.spies:
			var spy := value as EnemyBase
			if spy != null:
				spy.position.y += delta
		for value in enemies.boss.parts:
			var part := value as BossPart
			if part != null:
				part.position.y += delta
		if enemies.farm != null:
			for value in enemies.farm.boss_attacks:
				var attack: Variant = value
				attack.center.y += delta
				attack.source.y += delta
	projectiles.world_size = level.terrain.world_size()
	for value in projectiles.projectiles:
		var projectile := value as GameProjectile
		if projectile != null:
			projectile.position.y += delta
			projectile.previous_position.y += delta
			# Les points d'un éclair Tesla sont dans le monde : sans ce
			# décalage, un arc encore visible sautait après une extension.
			for point_index in range(projectile.arc_points.size()):
				var point: Variant = projectile.arc_points[point_index]
				if point is Vector2:
					projectile.arc_points[point_index] = (point as Vector2) + Vector2(0.0, delta)
	for value in projectiles.effects:
		var effect := value as GameEffect
		if effect != null:
			effect.position.y += delta
			# L'arc de bouclier relit sa position depuis son ancre à chaque frame.
			if effect.timeline_kind == "shield_f":
				effect.anchor.y += delta
	if effects != null:
		effects.shift(Vector2(0.0, delta))
	for value in environment.resources:
		var node := value as ResourceNode
		if node != null:
			node.position.y += delta
	for value in nuclear_blasts:
		var blast := value as NuclearBlast
		if blast != null:
			blast.position.y += delta
	for value in repair_waves:
		var wave := value as RepairWave
		if wave != null:
			wave.center.y += delta
	for value in support_wings:
		var wing := value as SupportWing
		if wing != null:
			wing.center.y += delta
			wing._place_units()


func _record_player_shots() -> void:
	var total := projectiles.player_shots_total
	var delta := total - _last_player_shots_total
	_last_player_shots_total = total
	if delta > 0:
		state.record_player_shots(delta)


func _resolve_projectile_hits() -> void:
	for hit in projectiles.hits:
		var entry := hit as Dictionary
		module_hit_events.append(entry)
		# Seuls les projectiles joueurs (ownerType >= 0) alimentent le rapport.
		# Les tirs ennemis touchant les modules sont comptés par HealthSystem.
		var owner_type := int(entry.get("ownerType", -1))
		if owner_type < 0:
			continue
		state.record_player_hit(owner_type, int(entry.get("damage", 0)),
			int(entry.get("shotId", 0)))


func _resolve_objective() -> void:
	if not objective.activated:
		return
	if objective.hp > 0 or state.is_finished():
		return
	objective.active = false
	if enemies != null:
		enemies.finish_boss()
		var boss := enemies.boss
		if boss != null and boss.defeated and boss.claim_reward() > 0:
			state.record_boss_reward(boss.reward_base(), boss.phase_reward(),
				boss.stage_reached)
	projectiles.effects.append(GameEffect.create_explosion(objective.position, 1.15))
	objective_events.append({"type": "destroyed", "frame": state.time_frames})
	audio_events.append({"id": 50, "volume": 1.0, "delay": 0.65})
	state.win(true)


func _update_camera(screen_lock: int = 0) -> void:
	# AlienHeart.updateLogic : après l'éveil, `lockScreenCounter = 56120` et la
	# caméra est déplacée directement vers le cœur (375, 40). On conserve ce
	# verrou tant que la base est active.
	if screen_lock > 0 and enemies != null:
		var lock := enemies.camera_lock()
		if bool(lock.get("locked", false)):
			var target: Vector2 = lock.get("target", camera)
			# AlienHeart : tant que |écart| > 5, mainLayer avance d'un pixel
			# par axe et par frame. Ce n'est pas un lerp.
			if absf(target.x - camera.x) > 5.0:
				camera.x += signf(target.x - camera.x)
			if absf(target.y - camera.y) > 5.0:
				camera.y += signf(target.y - camera.y)
			camera_speed = Vector2.ZERO
			_clamp_camera()
			return
	# GameplayScene.update : pendant `lockScreenCounter`, la caméra ne suit plus
	# le vaisseau ; seules les vitesses décroissent de 0.98 par frame.
	if screen_lock > 0:
		camera_speed *= CAMERA_LOCK_FRICTION
		camera += camera_speed
		_clamp_camera()
		return
	# GameplayScene.update (lignes 754-757) : `layer` de Flash est l'opposé
	# de notre caméra. L'erreur est donc ajoutée ici, et la caméra ne peut
	# monter que vers le haut du niveau comme `ySpeed >= 0` dans l'original.
	var screen_ship := ship.position - camera
	camera_speed.x += (screen_ship.x + ship.velocity.x * 100.0 - CAMERA_TARGET.x) / 90.0
	camera_speed.y += (screen_ship.y + ship.velocity.y * 100.0 - CAMERA_TARGET.y) / 90.0
	camera_speed *= 0.7
	if camera_speed.y > 0.0:
		camera_speed.y = 0.0
	camera += camera_speed
	_clamp_camera()


func _clamp_camera() -> void:
	var bounds := level.current.get("bounds", {}) as Dictionary
	var min_x := float(bounds.get("left", 12))
	var max_x := float(bounds.get("right", 900)) - SCREEN_SIZE.x - 10.0
	var min_y := float(bounds.get("up", 12))
	var max_y := float(bounds.get("down", 2100)) - SCREEN_SIZE.y
	if max_x < min_x:
		max_x = min_x
	if max_y < min_y:
		max_y = min_y
	camera.x = clampf(camera.x, min_x, max_x)
	camera.y = clampf(camera.y, min_y, max_y)
	if camera.y <= min_y and camera_speed.y < 0.0:
		camera_speed.y = 0.0
	elif camera.y >= max_y and camera_speed.y > 0.0:
		camera_speed.y = 0.0
	if camera.x <= min_x and camera_speed.x < 0.0:
		camera_speed.x = 0.0
	elif camera.x >= max_x and camera_speed.x > 0.0:
		camera_speed.x = 0.0


# --- Modules à bouton (55/56/57) -------------------------------------------

func pressed_module_button(world_position: Vector2) -> GameShipModule:
	## Bouton `mod_*` dessiné au centre du module (Module.addBtn). Le test est
	## fait en coordonnées monde, avant que le clic ne devienne un ordre de
	## déplacement du vaisseau.
	if ship == null:
		return null
	for index in range(ship.modules.size() - 1, -1, -1):
		var module := ship.modules[index] as GameShipModule
		if module != null and module.button_hit(world_position):
			return module
	return null


func activate_module_button(module_id: String) -> Dictionary:
	## Appuie sur le bouton d'un module 55/56/57. Le bouton est à usage unique
	## (`Module.buttonPressed` retire le bouton) ; le module et ses PV restent.
	if state == null or not state.is_playing():
		return {"ok": false, "reason": "not_playing"}
	var module := ship.module_by_id(module_id)
	if module == null or not module.alive:
		return {"ok": false, "reason": "missing"}
	if not module.is_button:
		return {"ok": false, "reason": "not_button"}
	if module.button_used:
		return {"ok": false, "reason": "used"}
	module.button_used = true
	var result := {"ok": true, "type": module.type_id,
		"module": module.id, "frame": state.time_frames}
	match module.type_id:
		55:
			var blast := NuclearBlast.new()
			blast.setup(module.position, module.level)
			nuclear_blasts.append(blast)
			result["sound"] = 26
			result["damage"] = blast.damage
			result["radiusFrames"] = blast.radius_frames
		56:
			var wave := RepairWave.new()
			wave.setup(module.position)
			repair_waves.append(wave)
			result["sound"] = 38
		57:
			var wing := SupportWing.new()
			var catalog: ModuleCatalog = null
			if ship.source_state != null:
				catalog = ship.source_state.catalog
			wing.setup(module.level, module.position, ship, projectiles, catalog)
			support_wings.append(wing)
			for index in range(6):
				projectiles.effects.append(GameEffect.create_support_streak(
					module.position, TAU * float(index) / 6.0))
			result["sound"] = 56
			result["units"] = wing.units.size()
	special_events.append(result.duplicate())
	if result.has("sound"):
		queued_audio.append({"id": int(result["sound"]), "volume": 1.0})
	return result


func _update_special_modules() -> void:
	if not nuclear_blasts.is_empty():
		for value in nuclear_blasts.duplicate():
			var blast := value as NuclearBlast
			if blast == null:
				nuclear_blasts.erase(value)
				continue
			blast.update(enemies.enemies, enemies.spies, enemies.boss.parts,
				level.terrain)
			if blast.finished:
				nuclear_blasts.erase(blast)
	if not repair_waves.is_empty():
		for value in repair_waves.duplicate():
			var wave := value as RepairWave
			if wave == null:
				repair_waves.erase(value)
				continue
			wave.update(ship, projectiles.effects)
			if wave.finished:
				repair_waves.erase(wave)
	if not support_wings.is_empty():
		for value in support_wings.duplicate():
			var wing := value as SupportWing
			if wing == null:
				support_wings.erase(value)
				continue
			wing.update(state.time_frames, ship.position, weapons.targets)
			for shot in wing.shot_events:
				var entry := shot as Dictionary
				var damage := int(entry.get("damage", 1))
				var muzzle: Vector2 = entry.get("position", wing.center)
				audio_events.append({"id": 16,
					"volume": AudioCatalog.weapon_volume(35, damage)})
				projectiles.effects.append(GameEffect.create_muzzle(
					muzzle, float(entry.get("angle", 0.0)),
					damage, int(entry.get("muzzleFrame",
						entry.get("bulletType", 4)))))
			if wing.finished:
				wing.release()
				support_wings.erase(wing)


func damage_ship_module(module_id: String, amount: int,
		direction: Vector2 = Vector2.UP) -> Dictionary:
	var module := ship.module_by_id(module_id)
	var result := health.damage_module(ship, module, amount, state)
	if module == null:
		return result
	var applied := int(result.get("applied", 0))
	if farm_mode and enemies != null and enemies.farm != null and applied > 0:
		# La série de la Faille se casse à la première touche, même si le
		# module survit : c'est le risque qui rend l'extraction intéressante.
		enemies.farm.on_ship_damage(applied)
	var destroyed := bool(result.get("destroyed", false))
	if applied > 0 and destroyed:
		# Module.onDie : explosion du module puis son 37 ; l'alerte 25 suit
		# la destruction de la dernière cabine.
		audio_events.append({"id": 37, "volume": 1.0})
		var drops := result.get("drops", []) as Array
		if not drops.is_empty():
			# Module.dropAllResources : les cristaux perdus ne comptent plus
			# tant qu'un autre grappin ne les a pas récupérés.
			environment.release_loaded_items(drops, module.position, state)
		projectiles.effects.append(GameEffect.create_module_explosion(module.position))
		if module.fuel > 0 or module.control > 0:
			projectiles.effects.append(GameEffect.create_module_fire(module.position))
		# LosedDetail : effet visuel de perte
		if effects != null:
			effects.spawn_losed_detail(module.position)
	elif applied > 0:
		var shield_roll := maxi(0, state.rng.g() % 2)
		var hull_roll := maxi(0, state.rng.g() % 2)
		if module.type_id in [20, 40]:
			audio_events.append({"id": (33 + shield_roll) as int, "volume": 1.0})
			projectiles.effects.append(GameEffect.create_shield_hit(
				module.position, float(module.weapon_range), direction))
		else:
			audio_events.append({"id": (35 + hull_roll) as int, "volume": 1.0})
	if bool(result.get("gameOver", false)):
		audio_events.append({"id": 25, "volume": 1.0})
	return result


func damage_ship(amount: int) -> Dictionary:
	return health.damage_ship_test(ship, state, amount)


func cleanup() -> void:
	## Libère les références croisées à la fermeture de l'écran de jeu.
	## Les modules et leurs tourelles forment un cycle RefCounted ; sans cette
	## coupure, chaque session laisserait ses modules vivants jusqu'au processus.
	if state != null:
		var callback := Callable(self, "_on_state_phase")
		if state.phase_changed.is_connected(callback):
			state.phase_changed.disconnect(callback)
	if ship != null:
		for value in ship.modules:
			var module := value as GameShipModule
			if module != null:
				module.release()
		ship.modules.clear()
	nuclear_blasts.clear()
	repair_waves.clear()
	for wing in support_wings:
		(wing as SupportWing).release()
	support_wings.clear()
	queued_audio.clear()
	special_events.clear()
	state = null
	ship = null
	weapons = null
	projectiles = null
	collisions = null
	health = null
	environment = null
	level_environment = null
	objective = null
	if enemies != null:
		enemies.release()
	enemies = null
	level = null
	farm_result.clear()
	# Le nœud de secours n'a pas de parent. Quand un écran a fourni son
	# propre nœud, il reste responsable de sa durée de vie, même hors arbre.
	if is_instance_valid(effects) and effects.get_parent() == null:
		effects.free()
	effects = null
	module_hit_events.clear()
	objective_events.clear()
	audio_events.clear()
	input = {"up": false, "down": false, "left": false, "right": false}
	key_input = {"up": false, "down": false, "left": false, "right": false}


func screen_ship_position() -> Vector2:
	return ship.screen_position(camera)


func farm_extract() -> bool:
	if not farm_can_extract():
		return false
	return state.extract()


func farm_can_extract() -> bool:
	## L'extraction n'est ouverte qu'après le départ de la première vague, et
	## reste possible pendant l'intermission (moment naturel pour partir).
	if not farm_mode or state == null or not state.is_playing() or enemies == null:
		return false
	var farm := enemies.farm
	return farm != null and not farm.finished and farm.phase != "prep"


func crystals_display() -> int:
	# Les cristaux sont crédités au profil avec le butin à la victoire ou au
	# retour (loadResource de l'original ne touche pas Hangar.crystals pour une
	# ressource nommée) : l'affichage additionne donc le butin encore dans les
	# grappins.
	if ship.source_state == null:
		return environment.crystals_collected
	return ship.source_state.crystals + environment.crystals_collected


func snapshot() -> Dictionary:
	return {
		"state": state.snapshot(),
		"level": level.current.duplicate(true),
		"ship": ship.to_dict(),
		"camera": [camera.x, camera.y],
		"objective": objective.to_dict(),
		"weaponSummary": weapons.summary(),
		"projectiles": projectiles.summary(),
		"environment": environment.summary(),
		"levelEnvironment": level_environment.summary() if level_environment != null else {},
		"enemies": enemies.summary(),
		"moduleHits": module_hit_events.size(),
		"objectiveEvents": objective_events.duplicate(true),
		"special": special_summary(),
		"farm": farm_mode,
		"farmRun": enemies.farm.snapshot() if enemies != null and enemies.farm != null else {},
	}


func special_summary() -> Dictionary:
	var blasts: Array = []
	for value in nuclear_blasts:
		blasts.append((value as NuclearBlast).summary())
	var waves: Array = []
	for value in repair_waves:
		waves.append((value as RepairWave).summary())
	var wings: Array = []
	for value in support_wings:
		wings.append((value as SupportWing).summary())
	return {
		"blasts": blasts,
		"repairWaves": waves,
		"supportWings": wings,
		"events": special_events.duplicate(true),
	}


# --- Outils explicites de test et de capture --------------------------------

func debug_place_ship(at: Vector2) -> void:
	ship.position = at
	ship.velocity = Vector2.ZERO
	ship.update_module_positions()
	camera = ship.position - Vector2(CAMERA_TARGET.x, CAMERA_START_Y)
	camera_speed = Vector2.ZERO
	background_offset = Vector2.ZERO
	_clamp_camera()


func debug_activate_objective() -> void:
	objective.activated = true
	objective.active = true
	objective.activation_frame = state.time_frames
	# Hors jeu, le test/capture ne doit pas attendre le verrou de vague :
	# on force la phase active du cœur, comme un joueur déjà sur place.
	if enemies != null and enemies.boss != null and not enemies.boss.defeated:
		enemies.debug_activate_boss()


func debug_activate_boss() -> void:
	debug_activate_objective()


func debug_destroy_objective() -> void:
	debug_activate_objective()
	objective.take_damage(objective.max_hp)
	if enemies != null:
		enemies.finish_boss()
	_resolve_objective()


func debug_lose() -> void:
	if state.is_playing():
		health.destroy_cabins(ship, state)
		if not state.is_finished():
			state.lose("debug_ship_destroyed")
