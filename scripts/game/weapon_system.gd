class_name WeaponSystem
extends RefCounted
## Armes et ciblage, d'après Gun.as / Module.updateLogic / Unit.as.
##
## Chaque module conserve son propre délai, son nombre de balles par salve et
## son projectile. Il n'existe pas de « tir générique » : RIFFLE, LASER,
## ROCKET, ALIENGUN, PLASMA et CRAFTED passent par les mêmes règles de cadence
## mais gardent leurs dégâts, portées et projectiles distincts.

const TARGET_SCAN_MASK := 0x0F
const TARGET_SCAN_VALUE := 6
const VOLLEY_DELAY := 10

var modules: Array = []
var targets: Array = []
var projectiles: ProjectileSystem = null
var ship: ShipController = null
var shot_events: Array = []
var acquisition_events: int = 0


func setup(ship_ref: ShipController, projectile_ref: ProjectileSystem) -> void:
	ship = ship_ref
	projectiles = projectile_ref
	modules = ship.shooters()
	targets.clear()
	shot_events.clear()
	acquisition_events = 0


func register_target(target: CombatTarget) -> void:
	if target != null and not targets.has(target):
		targets.append(target)


func clear_targets() -> void:
	targets.clear()
	for module in modules:
		module.gun.target = null


func update(time_frames: int) -> void:
	shot_events.clear()
	for value in modules:
		var module := value as GameShipModule
		if module == null or not module.can_shoot():
			continue
		var gun := module.gun
		if module.current_delay < -module.delay:
			module.current_bullet = module.bullets_per_volley
		else:
			module.current_delay -= 1
		if gun.target != null:
			if not gun.target.is_targetable():
				gun.target = null
			elif module.position.distance_to(gun.target.position) > module.weapon_range + gun.target.bounds:
				gun.target = null
		if gun.target == null and (time_frames & TARGET_SCAN_MASK) == TARGET_SCAN_VALUE:
			gun.target = _find_target(module)
			if gun.target != null:
				acquisition_events += 1
		gun.rotate_step(gun.rotation_speed)
		gun.update_recoil()
		if module.current_delay <= 0 and gun.target != null:
			if gun.aim_error() <= gun.rotation_speed + 0.0001:
				_shoot(module)


func _shoot(module: GameShipModule) -> void:
	var gun := module.gun
	module.current_bullet -= 1
	if module.current_bullet <= 0:
		module.current_delay = maxi(module.delay, 10)
		module.current_bullet = module.bullets_per_volley
	else:
		module.current_delay = VOLLEY_DELAY
	if ship != null and ship.improve_firerate > 0:
		# Unit.shoot : currentDelay -= currentDelay / 4 * IMPROVE_FIRERATE.
		module.current_delay = int(float(module.current_delay)
			- float(module.current_delay) / 4.0 * float(ship.improve_firerate))
	var origin := gun.muzzle_position()
	var projectile := projectiles.spawn_weapon_projectile(module, origin, gun.angle, gun.target)
	if projectile == null:
		return
	gun.kick()
	shot_events.append({
		"module": module.id,
		"type": module.type_id,
		"damage": module.damage,
		"angle": gun.angle,
		"target": gun.target.id,
		"projectile": projectile.kind,
		"bulletType": module.bullet_type,
		"cooldown": module.current_delay,
	})


func _find_target(module: GameShipModule) -> CombatTarget:
	var best: CombatTarget = null
	if module.type_id == 30:
		best = _find_biggest(module)
	elif module.type_id == 15:
		best = _find_shooter_first(module)
	else:
		best = _find_closest(module)
	return best


func _find_closest(module: GameShipModule) -> CombatTarget:
	var best: CombatTarget = null
	var best_distance := module.weapon_range
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := module.position.distance_to(candidate.position) - candidate.bounds
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _find_biggest(module: GameShipModule) -> CombatTarget:
	var best: CombatTarget = null
	var best_bounds := 0.0
	var best_distance := module.weapon_range
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := module.position.distance_to(candidate.position) - candidate.bounds
		if candidate.bounds > best_bounds and distance <= module.weapon_range:
			best_bounds = candidate.bounds
			best = candidate
			best_distance = distance
		elif candidate.bounds == best_bounds and distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _find_shooter_first(module: GameShipModule) -> CombatTarget:
	var shooter: CombatTarget = null
	var shooter_distance := module.weapon_range
	var other: CombatTarget = null
	var other_distance := module.weapon_range
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := module.position.distance_to(candidate.position) - candidate.bounds
		if candidate.is_shooter:
			if distance < shooter_distance:
				shooter_distance = distance
				shooter = candidate
		elif distance < other_distance:
			other_distance = distance
			other = candidate
	return shooter if shooter != null else other


func target_for(module_id: String) -> CombatTarget:
	for value in modules:
		var module := value as GameShipModule
		if module.id == module_id and module.gun != null:
			return module.gun.target
	return null


func summary() -> Dictionary:
	var ready := 0
	var targets_count := 0
	for value in modules:
		var module := value as GameShipModule
		if module.gun != null and module.gun.target != null:
			targets_count += 1
		if module.current_delay <= 0:
			ready += 1
	return {
		"weapons": modules.size(),
		"withTarget": targets_count,
		"ready": ready,
		"shots": shot_events.size(),
		"acquisitions": acquisition_events,
	}
