class_name EnemySystem
extends RefCounted
const FarmRun := preload("res://scripts/game/farm_run.gd")
## AlienHeart.updateLogic : une fois éveillé, `lockScreenCounter = 56120`.
const BOSS_SCREEN_LOCK_FRAMES := 56120
## Gestionnaire des ennemis, des vagues et de la base-boss.
##
## Il crée et met à jour les entités, enregistre leurs cibles auprès de
## WeaponSystem, réutilise ProjectileSystem pour les tirs ennemis et transmet
## les dégâts au HealthSystem du vaisseau. Aucun nœud de scène n'est créé par
## frame : ennemis, tirs et événements restent des objets légers.
##
## FarmRun est chargé par `preload`, pas par `class_name` : une classe globale
## Godot n'est enregistrée que dans `.godot/global_script_class_cache.cfg`,
## absent d'un export PCK, donc introuvable au chargement (même piège que
## `docs/UI-SCREEN-PATTERN.md`). `WaveManager` et `BossController` sont chargés
## de la même façon : ils n'ont pas de `class_name`.

var database: EnemyDatabase = EnemyDatabase.new()
var config: EnemyLevelConfig = EnemyLevelConfig.new()
var waves: WaveManager = WaveManager.new()
var boss: BossController = BossController.new()
## Mode Faille : `waves` reste inutilisé et FarmRun pilote les apparitions.
var farm_mode := false
var farm: FarmRun = null

var level: Dictionary = {}
var ship: ShipController = null
var projectiles: ProjectileSystem = null
var health: HealthSystem = null
var state: GameState = null
var environment: EnvironmentController = null
var weapons: WeaponSystem = null
var objective: ObjectiveTarget = null
## Effets visuels partagés (cri des aliens, pièces lâchées), fournis par le
## contrôleur après `setup`.
var effects: Effects = null

var enemies: Array = []
var spies: Array = []
var module_targets: Array = []
var module_targets_by_id: Dictionary = {}
## Champs de force 20/40 déjà filtrés : évite une allocation par frame.
var shield_fields: Array = []
var enemy_projectiles: Array = []
var events: Array = []
var hit_events: Array = []
var drop_events: Array = []
var audio_events: Array = []
var wave_banner := ""
var wave_banner_frames := 0
var camera := Vector2.ZERO
var global_target := Vector2.ZERO
var global_phase := 0.0
var global_phase2 := 0.0
var rng: AS3Random = AS3Random.new(0)
var score := 0
var destroyed_total := 0
var dropped_total := 0
var spawned_total := 0
## Ordinal par taille pour l'assignation déterministe des rôles de vague.
var role_spawn_counts := {"small": 0, "middle": 0, "big": 0}
var role_spawns := {"fast": 0, "tank": 0, "ranged": 0, "support": 0}
var last_error := ""
var _setup_done := false
## Dictionnaire de contexte réutilisé à chaque frame (aucune allocation de
## dictionnaire ni de Callable dans `update`).
var _context_data: Dictionary = {}


func _init() -> void:
	_context_data = {
		"frame": 0,
		"global_target": Vector2.ZERO,
		"camera": Vector2.ZERO,
		"ship_rotation": 0.0,
		"ship_position": Vector2.ZERO,
		"module_targets": module_targets,
		"shields": shield_fields,
		"population": 0,
		"screen_lock": 0,
		"damage_module": Callable(self, "_damage_module_target"),
		"drag_ship": Callable(self, "_drag_ship"),
		"shoot": Callable(self, "_shoot_enemy"),
		"melee_effect": Callable(self, "_melee_effect"),
		"scream": Callable(self, "_scream"),
		"spawn_small": Callable(self, "_spawn_small_from_boss"),
		"spy_attached": Callable(self, "_on_spy_attached"),
		"spy_target": Callable(self, "_on_spy_target"),
		"allies": enemies,
		"telegraph": Callable(self, "_on_enemy_telegraph"),
		"heal_pulse": Callable(self, "_on_enemy_heal_pulse"),
		"enraged": Callable(self, "_on_enemy_enraged"),
	}




func setup(level_data: Dictionary, ship_ref: ShipController,
		projectile_ref: ProjectileSystem, health_ref: HealthSystem,
		state_ref: GameState, environment_ref: EnvironmentController,
		objective_ref: ObjectiveTarget, weapons_ref: WeaponSystem,
		damage_module_callback: Callable, farm_seed: int = -1,
		defer_appearances: bool = false) -> bool:
	level = level_data
	ship = ship_ref
	projectiles = projectile_ref
	health = health_ref
	state = state_ref
	environment = environment_ref
	objective = objective_ref
	weapons = weapons_ref
	database = EnemyDatabase.new()
	if not database.load_data():
		last_error = database.error
		return false
	config = EnemyLevelConfig.new()
	if farm_seed >= 0:
		if not config.configure_farm(level_data, database, farm_seed):
			last_error = config.error
			return false
	else:
		if not config.configure(level_data, database, not defer_appearances):
			last_error = config.error
			return false
		if defer_appearances:
			config.begin_appearances_async()
	waves = WaveManager.new()
	waves.setup(config)
	farm_mode = farm_seed >= 0
	farm = null
	rng = AS3Random.new(int(config.seed_value) + 0x5EED)
	global_phase = 0.0
	global_phase2 = 0.0
	global_target = ship.position
	enemies.clear()
	spies.clear()
	module_targets.clear()
	module_targets_by_id.clear()
	shield_fields.clear()
	enemy_projectiles.clear()
	events.clear()
	hit_events.clear()
	drop_events.clear()
	audio_events.clear()
	wave_banner = ""
	wave_banner_frames = 0
	score = 0
	destroyed_total = 0
	dropped_total = 0
	spawned_total = 0
	role_spawn_counts = {"small": 0, "middle": 0, "big": 0}
	role_spawns = {"fast": 0, "tank": 0, "ranged": 0, "support": 0}
	camera = ship.position - Vector2(375, 300)
	_build_module_targets(damage_module_callback)
	boss = BossController.new()
	boss.setup(config, objective)
	waves.spawn_callback = _spawn_wave_unit
	waves.population_callback = _population
	for value in boss.parts:
		weapons.register_target(value as BossPart)
	if farm_mode:
		farm = FarmRun.new()
		farm.setup(self, farm_seed)
	else:
		_spawn_level_spies()
	_setup_done = true
	return true


func _build_module_targets(callback: Callable) -> void:
	for value in ship.modules:
		var module := value as GameShipModule
		if module == null:
			continue
		var target := ShipModuleTarget.new()
		target.setup(module, callback)
		module_targets.append(target)
		module_targets_by_id[module.id] = target
		if module.is_shield:
			shield_fields.append(target)


func release() -> void:
	## Libère les callbacks liés (boss, vagues, cibles de modules, FarmRun)
	## qui maintiennent sinon un cycle avec GameController après cleanup().
	if boss != null:
		boss.release()
		boss = null
	if waves != null:
		waves.release()
		waves = null
	if farm != null:
		farm.enemies = null
		farm = null
	for value in module_targets:
		var target := value as ShipModuleTarget
		if target != null:
			target.release()
	module_targets.clear()
	module_targets_by_id.clear()
	enemies.clear()
	spies.clear()
	shield_fields.clear()
	enemy_projectiles.clear()
	events.clear()
	hit_events.clear()
	drop_events.clear()
	audio_events.clear()
	ship = null
	projectiles = null
	health = null
	state = null
	environment = null
	objective = null
	weapons = null
	effects = null
	database = null
	if config != null:
		config.wait_appearances()
	config = null
	rng = null
	level = {}


func set_camera(value: Vector2) -> void:
	camera = value


func update(frame: int) -> void:
	if not _setup_done:
		return
	audio_events.clear()
	for target in module_targets:
		(target as ShipModuleTarget).sync()
	_update_global_target()
	var context := _fill_context(frame)
	if farm_mode:
		if farm != null:
			farm.update(frame)
	else:
		wave_banner = waves.wave_banner
		wave_banner_frames = waves.banner_frames
		var progress := _progress()
		waves.update(progress)
		if waves.wave_banner != "" and waves.wave_banner != wave_banner:
			wave_banner = waves.wave_banner
		wave_banner_frames = waves.banner_frames
		boss.update(frame, context)
		for cue in boss.audio_events:
			audio_events.append(cue)
	# Les œufs et tourelles peuvent ajouter des unités en fin de tableau ;
	# aucune unité n'est retirée pendant la boucle, donc l'index suffit.
	var enemy_count := enemies.size()
	for index in range(enemy_count):
		var enemy := enemies[index] as EnemyAlien
		if enemy == null or not enemy.alive():
			continue
		enemy.update_logic(context)
	var spy_count := spies.size()
	for index in range(spy_count):
		var spy := spies[index] as EnemySpy
		if spy != null and spy.alive():
			spy.update_logic(context)
	_cleanup_dead(frame)
	if farm_mode and farm != null:
		farm.after_cleanup(frame)
		wave_banner = farm.banner
		wave_banner_frames = farm.banner_frames


func sync_module_targets() -> void:
	## Recale les cibles sur les positions et PV courants des modules. Le pas
	## de jeu l'appelle avant les projectiles, pour que le disque visé coïncide
	## avec le cercle dessiné, puis après les dégâts.
	for target in module_targets:
		(target as ShipModuleTarget).sync()


func post_projectiles(frame: int) -> void:
	# Les projectiles du joueur ont appliqué leurs dégâts entre-temps.
	_cleanup_dead(frame)
	sync_module_targets()
	if boss.defeated and objective.hp <= 0:
		objective.active = false


func _fill_context(frame: int) -> Dictionary:
	# `target.r_Global` d'AlieBaseTaker : modules et vaisseau tournent
	# ensemble, sans rotation propre.
	_context_data["frame"] = frame
	_context_data["global_target"] = global_target
	_context_data["camera"] = camera
	_context_data["ship_rotation"] = ship.rotation if ship != null else 0.0
	_context_data["ship_position"] = ship.position if ship != null else Vector2.ZERO
	_context_data["population"] = _population()
	_context_data["screen_lock"] = waves.camera_lock_frames
	return _context_data


func _context(frame: int) -> Dictionary:
	## Copie indépendante pour les appelants externes (rendu, tests) : le
	## dictionnaire interne réutilisé par `update` ne doit pas les écraser.
	return _fill_context(frame).duplicate()


func _update_global_target() -> void:
	if ship == null:
		return
	global_phase += config.global_target_speed1
	global_phase2 += config.global_target_speed2
	if global_phase > TAU:
		global_phase -= TAU
	if global_phase2 > TAU:
		global_phase2 -= TAU
	var radius := sin(global_phase2) * 60.0 + 80.0
	global_target = ship.position + Vector2(
		sin(global_phase) * radius,
		cos(global_phase) * radius / 2.0 + 50.0)


func _progress() -> float:
	var world_height := float(level.get("height", 42)) * 50.0
	# MapGenerator.getCurrentPos(-layer.x+375, -layerY+400).
	return absf(world_height - (camera.y + 400.0))


func _spawn_wave_unit(kind: String, _side: int, offset: float) -> void:
	var settings_key := kind if kind in ["small", "middle", "big"] else "small"
	if not config.settings.has(settings_key):
		return
	var profile_id := "alien_" + settings_key
	var ordinal := int(role_spawn_counts.get(settings_key, 0))
	var role_id := EnemyLevelConfig.role_for_spawn(config.level_number, settings_key, ordinal)
	if not role_id.is_empty():
		profile_id = EnemyLevelConfig.role_profile_id(role_id)
	var profile := database.get_profile(profile_id)
	var settings := config.settings_for(settings_key)
	var spawn_rng := waves.active_spawn_rng if waves.active_spawn_rng != null else rng
	var x := camera.x + 50.0 + float(spawn_rng.g() % 650)
	var y := camera.y - 30.0 + offset
	# Wave.spawnGlobal n'est pas soumise au plafond 130 des vagues locales.
	var spawned := spawn_alien(profile, settings, Vector2(x, y), spawn_rng,
		waves.active_global_spawn)
	if spawned == null:
		return
	# L'ordinal avance à chaque apparition réussie de cette taille, rôle ou non.
	role_spawn_counts[settings_key] = ordinal + 1
	if not role_id.is_empty() and role_spawns.has(role_id):
		role_spawns[role_id] = int(role_spawns[role_id]) + 1


func spawn_alien(profile: Dictionary, settings: Dictionary, at: Vector2,
		rng_override: AS3Random = null, ignore_cap := false) -> EnemyAlien:
	if not ignore_cap and _population() >= EnemyLevelConfig.ENEMY_CAP:
		return null
	var spawn_rng := rng_override if rng_override != null else rng
	var alien := EnemyAlien.new()
	alien.setup_alien(profile, settings, at, spawn_rng, spawned_total,
		config.enemy_hp_scale, config.enemy_damage_scale)
	alien.appearance = config.appearance_for_size(alien.size)
	enemies.append(alien)
	spawned_total += 1
	if weapons != null:
		weapons.register_target(alien)
	events.append({
		"type": "enemy_spawned", "profile": alien.profile_id,
		"position": [at.x, at.y], "shooter": alien.is_shooter,
		"kamikaze": alien.is_kamikaze, "role": alien.role,
		"damageReduction": alien.damage_reduction,
	})
	return alien


func spawn_spy(at: Vector2) -> EnemySpy:
	var profile := database.get_profile("alien_spy")
	var spy := EnemySpy.new()
	spy.setup_spy(profile, at, int(config.level_number), rng)
	spies.append(spy)
	spawned_total += 1
	if weapons != null:
		weapons.register_target(spy)
	events.append({"type": "spy_spawned", "position": [at.x, at.y]})
	return spy


func _spawn_small_from_boss(at: Vector2, rotation_value: float) -> EnemyAlien:
	if _population() >= 120:
		return null
	var profile := database.get_profile("alien_small")
	var settings := config.settings_for("small")
	var spawn_rng := waves.active_spawn_rng if waves.active_spawn_rng != null else rng
	var spawn_at := at + Vector2(cos(rotation_value), sin(rotation_value)) * 34.0
	var alien := EnemyAlien.new()
	alien.setup_alien(profile, settings, spawn_at, spawn_rng, spawned_total,
		config.enemy_hp_scale, config.enemy_damage_scale)
	alien.appearance = config.appearance_for_size(alien.size)
	alien.velocity = Vector2(cos(rotation_value) * 2.0 + spawn_rng.rnd() - 0.5,
		sin(rotation_value) * 2.0 + spawn_rng.rnd() - 0.5)
	enemies.append(alien)
	spawned_total += 1
	if weapons != null:
		weapons.register_target(alien)
	events.append({"type": "egg_spawned", "position": [spawn_at.x, spawn_at.y]})
	return alien


func _spawn_level_spies() -> void:
	# Galaxy.generate : count = min(2, (Random.g() % level) / 15). Le nombre
	# reste un Number : 1.3 produit deux espions avant de passer sous zéro.
	if config.level_number <= 0:
		return
	var count := minf(2.0, float(rng.g() % config.level_number) / 15.0)
	var width := int(level.get("width", 18))
	var height := int(level.get("height", 42))
	var terrain := environment.terrain if environment != null else null
	while count > 0.0:
		var cell_y := int(float(height) / 5.0 + float(rng.g() % int(float(height) * 0.6)))
		cell_y = clampi(cell_y, 0, maxi(0, height - 1))
		var cell_x := int(width / 2)
		var right := (rng.g() & 1) != 0
		if terrain != null:
			if right:
				while cell_x < width and not terrain.is_ground_cell(cell_x, cell_y):
					cell_x += 1
			else:
				while cell_x >= 0 and not terrain.is_ground_cell(cell_x, cell_y):
					cell_x -= 1
				cell_x += 1
		var at := Vector2(float(cell_x * 50), float(cell_y * 50 + 25))
		var spy := spawn_spy(at)
		if spy != null and right:
			spy.rotation = PI
		count -= 1.0


func damage_area(center: Vector2, radius: float, amount: int,
		source: Vector2) -> int:
	## Dégâts d'une attaque de boss à toutes les cibles dans le disque, avec
	## le même chemin de dégâts et les mêmes événements qu'un impact normal.
	## Le boss frappe les modules, pas seulement la coque.
	var hits := 0
	for value in module_targets.duplicate():
		var target := value as ShipModuleTarget
		if target == null or not target.is_targetable():
			continue
		if target.position.distance_to(center) > radius + target.bounds:
			continue
		var impulse := target.position - source
		if impulse.length_squared() < 0.0001:
			impulse = Vector2.UP
		var result := _damage_module_target(target, amount, impulse)
		if int(result.get("applied", 0)) > 0:
			hits += 1
	return hits


func _drag_ship(rotation_delta: float) -> void:
	## AlieBaseTaker.dragTarget : rSpeed = (x_Global - ship.x_Global) * param1 / 60000.
	if ship != null:
		ship.rotation_speed = rotation_delta


func _damage_module_target(target: ShipModuleTarget, amount: int,
		impulse: Vector2) -> Dictionary:
	if target == null or target.module == null or not target.is_targetable():
		return {"applied": 0, "destroyed": false, "gameOver": false, "drops": []}
	var hit_direction := Vector2.UP
	if impulse.length_squared() > 0.0001:
		# `impulse` suit le déplacement de l'attaquant vers le module : la
		# direction module -> attaquant est son opposé.
		hit_direction = -impulse.normalized()
		target.set_hit_direction(impulse)
	var callback: Callable = target.hurt_callback
	if callback.is_valid():
		var result: Variant = callback.call(target.module_id, amount, hit_direction)
		if typeof(result) != TYPE_DICTIONARY:
			# Contrat rompu : on prévient et on SORT. Retomber sur le second
			# chemin appliquerait les dégâts deux fois au même module.
			push_error("[EnemySystem] hurt_callback a renvoyé un %d au lieu d'un Dictionary" % typeof(result))
			return {"applied": 0, "destroyed": false, "gameOver": false,
				"drops": [], "ignored": true}
		var data := result as Dictionary
		hit_events.append({
			"target": target.module_id, "amount": int(data.get("applied", 0)),
			"destroyed": bool(data.get("destroyed", false))})
		target.sync()
		return data
	var result := health.damage_module(ship, target.module, amount, state)
	var drops := result.get("drops", []) as Array
	if not drops.is_empty() and environment != null:
		# Même traitement que GameController.damage_ship_module : le
		# chargement relâché n'est plus stocké et redevient ramassable.
		environment.release_loaded_items(drops, target.module.position, state)
	hit_events.append({"target": target.module_id,
		"amount": int(result.get("applied", amount)),
		"destroyed": bool(result.get("destroyed", false))})
	target.sync()
	return result


func _shoot_enemy(_owner: Variant, origin: Vector2, angle: float, damage: int,
		target: ShipModuleTarget) -> void:
	if projectiles == null or target == null:
		return
	var projectile := projectiles.spawn_enemy_projectile(
		origin, angle, damage, config.bullet_type, target)
	if projectile != null:
		enemy_projectiles.append(projectile)
		events.append({"type": "enemy_shot", "position": [origin.x, origin.y],
			"target": target.module_id, "bulletType": config.bullet_type})


func _melee_effect(at: Vector2, angle: float, damage: int) -> void:
	if projectiles == null:
		return
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 83
	effect.frame_count = 1
	effect.frame_speed = 0.0
	effect.max_life = 0.22
	effect.scale = minf(2.0, 0.3 + float(damage) / 10.0)
	effect.rotation = angle
	projectiles.effects.append(effect)


func _on_enemy_telegraph(owner_enemy: Variant, kind: String) -> void:
	var alien := owner_enemy as EnemyAlien
	if alien == null:
		return
	events.append({
		"type": "enemy_telegraph", "kind": kind, "role": alien.role,
		"profile": alien.profile_id,
		"position": [alien.position.x, alien.position.y],
		"frames": alien.telegraph_total,
	})


func _on_enemy_enraged(owner_enemy: Variant) -> void:
	var alien := owner_enemy as EnemyAlien
	if alien == null:
		return
	events.append({
		"type": "enemy_enraged", "role": alien.role, "profile": alien.profile_id,
		"position": [alien.position.x, alien.position.y],
	})


func _on_enemy_heal_pulse(source_enemy: Variant, radius: float,
		ratio: float) -> int:
	var source := source_enemy as EnemyAlien
	if source == null:
		return 0
	var healed_total := 0
	var target_count := 0
	var overcharged := 0
	var origin := source.position
	for value in enemies:
		var other := value as EnemyAlien
		if other == null or not other.alive() or other.hp >= other.max_hp:
			continue
		if other.position.distance_to(origin) > radius:
			continue
		var amount := maxi(1, int(ceil(float(other.max_hp) * ratio)))
		var healed := other.heal(amount)
		if healed > 0:
			healed_total += healed
			target_count += 1
			# Relais de soutien : l'allié soigné reçoit une surcharge courte.
			other.apply_overcharge(EnemyAlien.OVERCHARGE_FRAMES)
			overcharged += 1
	events.append({
		"type": "enemy_heal", "role": source.role,
		"position": [origin.x, origin.y], "radius": radius,
		"healed": healed_total, "targets": target_count,
		"overcharged": overcharged,
	})
	return healed_total


func _scream(at: Vector2) -> void:
	events.append({"type": "scream", "position": [at.x, at.y]})
	# Spawn visual scream particles via Effects system
	if effects != null:
		effects.spawn_scream(at)
	for value in enemies:
		var other := value as EnemyAlien
		if other == null or other.size >= 2:
			continue
		var delta := other.position - at
		if delta.length() <= 0.001:
			continue
		other.velocity += delta.normalized() / maxf(delta.length(), 1.0)


func _on_spy_attached(module_id: String) -> void:
	events.append({"type": "spy_attached", "target": module_id})
	var spy_roll := maxi(0, rng.g() % 2)
	audio_events.append({"id": (35 + spy_roll) as int, "volume": 0.8})


func _on_spy_target() -> void:
	audio_events.append({"id": 59, "volume": 0.5})


func _cleanup_dead(frame: int) -> void:
	# Compaction en place : les survivants (et les entrées nulles) gardent leur
	# ordre, les morts sont retirés sans `duplicate()` ni `erase()` répétés.
	var enemy_write := 0
	var enemy_count := enemies.size()
	for index in range(enemy_count):
		var enemy := enemies[index] as EnemyAlien
		if enemy == null or not enemy.dead:
			enemies[enemy_write] = enemies[index]
			enemy_write += 1
			continue
		if not enemy.death_processed:
			enemy.death_processed = true
			score += 1
			destroyed_total += 1
			state.score += 1
			state.enemies_destroyed += 1
			state.record_kill(enemy.role)
			_drop_enemy_resources(enemy)
			events.append({
				"type": "enemy_destroyed", "profile": enemy.profile_id,
				"position": [enemy.position.x, enemy.position.y],
				"frame": frame,
			})
			var death_id := AudioCatalog.enemy_death_sound(enemy.profile_id, enemy.bounds)
			var death_volume := clampf(0.5 + float(rng.rnd()) * 0.5, 0.0, 1.0)
			audio_events.append({"id": death_id,
				"volume": minf(1.0, death_volume)})
			if projectiles != null:
				projectiles.effects.append(GameEffect.create_enemy_explosion(
					enemy.position, death_id != 47))
		if weapons != null:
			weapons.targets.erase(enemy)
	enemies.resize(enemy_write)
	var spy_write := 0
	var spy_count := spies.size()
	for index in range(spy_count):
		var spy := spies[index] as EnemySpy
		if spy == null or not spy.dead:
			spies[spy_write] = spies[index]
			spy_write += 1
			continue
		if not spy.death_processed:
			spy.death_processed = true
			destroyed_total += 1
			if projectiles != null:
				for index_effect in range(3):
					projectiles.effects.append(GameEffect.create_enemy_explosion(
						spy.position + Vector2(index_effect - 1, 0) * 4.0, true))
			events.append({"type": "spy_destroyed",
				"position": [spy.position.x, spy.position.y]})
			audio_events.append({"id": 48, "volume": 0.7})
		if weapons != null:
			weapons.targets.erase(spy)
	spies.resize(spy_write)
	# Aucune part n'est retirée de `boss.parts` pendant la boucle.
	for value in boss.parts:
		var part := value as BossPart
		if part != null and part.dead and not part.death_processed:
			part.death_processed = true
			if projectiles != null:
				projectiles.effects.append(GameEffect.create_enemy_explosion(part.position, true))
			events.append({"type": "boss_part_destroyed",
				"profile": part.profile_id, "position": [part.position.x, part.position.y]})
			if weapons != null:
				weapons.targets.erase(part)


func _drop_enemy_resources(enemy: EnemyBase) -> void:
	if environment == null:
		return
	var quantity := config.resource_spawn_quantity
	var count := int(float(enemy.size) + rng.rnd() * float(quantity))
	while count >= quantity:
		var kind := "res_C"
		if rng.rnd() <= 0.03:
			match rng.g() % 3:
				0:
					kind = "res_R"
				1:
					kind = "res_G"
				_:
					kind = "res_B"
		var velocity := Vector2(rng.rnd() * 6.0 - 3.0, rng.rnd() * 6.0 - 3.0)
		var spawned := environment.spawn_enemy_drop(kind, enemy.position, velocity)
		var drop_position := spawned.position if spawned != null else enemy.position
		# Spawn Coin.spawn visual effect
		if effects != null:
			effects.spawn_coin(drop_position, kind, velocity)
		dropped_total += 1
		drop_events.append({"kind": kind, "position": [drop_position.x, drop_position.y]})
		count -= 90


func _population() -> int:
	## `Unit.enemies` AS3 : aliens vivants et unités de la base éveillées, cœur
	## compris (`AlienHeart.init(true)`). Les espions n'y figurent pas
	## (`AlienSpy` ne passe jamais par `init(true)`) : ils ne bloquent donc ni
	## `lockScreenCounter` ni les plafonds de vagues et d'œufs.
	var count := enemies.size()
	if boss != null:
		count += boss.active_part_count()
		if boss.phase == 2 and boss.heart != null and boss.heart.hp > 0:
			count += 1
	return count


func screen_lock_frames() -> int:
	## Une seule valeur de `lockScreenCounter` par frame : vague locale (35)
	## ou boss (56120), selon le verrou le plus long.
	var frames := 0
	if waves != null:
		frames = waves.camera_lock_frames
	if boss != null and boss.camera_locked:
		frames = maxi(frames, BOSS_SCREEN_LOCK_FRAMES)
	return frames


func camera_lock() -> Dictionary:
	if farm_mode:
		return {"locked": false, "target": camera}
	return boss.camera_target()


func finish_boss() -> void:
	if boss != null and not boss.defeated:
		boss._defeat()
		# Le cue 51 est créé par _defeat après la copie des cues du boss dans
		# update() : on le remonte pour que l'écran de partie le consomme.
		for cue in boss.audio_events:
			audio_events.append(cue)


func debug_activate_boss() -> void:
	if objective != null:
		objective.activated = true
		objective.active = true
		objective.activation_frame = state.time_frames if state != null else 0
	boss.activate(state.time_frames if state != null else 0)


func debug_spawn_wave_at(kind: String, at: Vector2) -> EnemyAlien:
	var key := "small"
	var profile_id := "alien_small"
	if kind == "middle":
		key = "middle"
		profile_id = "alien_middle"
	elif kind == "big":
		key = "big"
		profile_id = "alien_big"
	if not config.settings.has(key):
		return null
	return spawn_alien(database.get_profile(profile_id), config.settings_for(key), at)


func summary() -> Dictionary:
	var enemy_data: Array = []
	for value in enemies:
		enemy_data.append((value as EnemyAlien).to_dict())
	var spy_data: Array = []
	for value in spies:
		spy_data.append((value as EnemySpy).to_dict())
	return {
		"database": database.summary(),
		"config": config.summary(),
		"enemies": enemy_data,
		"spies": spy_data,
		"enemyCount": enemies.size(),
		"spyCount": spies.size(),
		"population": _population(),
		"spawned": spawned_total,
		"roleSpawns": role_spawns.duplicate(),
		"destroyed": destroyed_total,
		"score": score,
		"dropped": dropped_total,
		"events": events.duplicate(true),
		"hits": hit_events.duplicate(true),
		"waves": waves.summary(),
		"boss": boss.summary(),
		"cameraLock": camera_lock(),
		"waveBanner": wave_banner,
		"waveBannerFrames": wave_banner_frames,
		"farm": farm.snapshot() if farm != null else {},
		"error": last_error,
	}
