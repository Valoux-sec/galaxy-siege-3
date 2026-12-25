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
		var charged_laser := module.uses_charged_laser()
		if charged_laser:
			_update_charged_laser_timers(module)
		else:
			_update_standard_timers(module)
		if gun.target != null:
			if not gun.target.is_targetable():
				gun.target = null
			elif module.position.distance_to(gun.target.position) > module.weapon_range + gun.target.bounds:
				gun.target = null
		if gun.target == null and (time_frames & TARGET_SCAN_MASK) == TARGET_SCAN_VALUE:
			gun.target = _find_target(module)
			if gun.target != null:
				acquisition_events += 1
		# Une cible perdue pendant la charge annule la charge ; le faisceau
		# déjà actif, lui, termine sa durée puis laisse la recharge repartir.
		if charged_laser and module.laser_charge_frames > 0 \
				and gun.target == null:
			module.reset_laser_state()
			module.current_delay = 0
		gun.rotate_step(gun.rotation_speed)
		gun.update_recoil()
		if charged_laser:
			_update_charged_laser(module)
		elif module.current_delay <= 0 and gun.target != null:
			if gun.aim_error() <= gun.rotation_speed + 0.0001:
				_shoot(module)


func _update_standard_timers(module: GameShipModule) -> void:
	## Comportement historique des armes à projectile : le compteur peut
	## devenir négatif et remettre une salve en réserve.
	var cooldown := module.effective_cooldown_frames()
	if module.current_delay < -cooldown:
		module.current_bullet = module.bullets_per_volley
	else:
		module.current_delay -= 1


func _update_charged_laser_timers(module: GameShipModule) -> void:
	## Le Laser chargé ne décrémente pas `current_delay` pendant la charge ni
	## pendant le faisceau : la recharge ne commence qu'à la fin du faisceau.
	if module.laser_beam_frames > 0:
		module.laser_beam_frames -= 1
		if module.laser_beam_frames <= 0:
			_set_charged_cooldown(module)
	elif module.laser_charge_frames > 0:
		module.laser_charge_frames -= 1
	elif module.current_delay > 0:
		module.current_delay -= 1


func _update_charged_laser(module: GameShipModule) -> void:
	var gun := module.gun
	if gun == null or module.laser_beam_frames > 0:
		return
	# Une charge en cours est identifiée par son total non nul. Quand le
	# compteur atteint zéro, le faisceau démarre dans cette même frame.
	if module.laser_charge_total > 0:
		if gun.target == null:
			module.reset_laser_state()
			return
		if module.laser_charge_frames <= 0:
			_start_charged_beam(module)
		return
	if module.current_delay > 0:
		return
	if gun.target == null or gun.aim_error() > gun.rotation_speed + 0.0001:
		return
	module.laser_charge_total = module.charged_laser_charge_frames()
	module.laser_charge_frames = module.laser_charge_total


func _start_charged_beam(module: GameShipModule) -> void:
	## Appelé quand la charge vient d'atteindre zéro. Le projectile-faisceau
	## garde la durée et se met à jour dans ProjectileSystem.
	var gun := module.gun
	if gun == null or projectiles == null:
		module.reset_laser_state()
		return
	var duration := module.charged_laser_beam_frames()
	module.reset_laser_state()
	# Le module est l'unique horloge du faisceau : le projectile lit ce
	# compteur et `WeaponSystem` le fait avancer jusqu'à la recharge.
	module.laser_beam_frames = duration
	var projectile := projectiles.spawn_laser_beam(module, gun.muzzle_position(),
		gun.angle)
	if projectile == null:
		module.reset_laser_state()
		return
	gun.kick()
	_emit_shot(module, {
		"module": module.id,
		"type": module.type_id,
		"damage": module.damage,
		"angle": gun.angle,
		"target": gun.target.id if gun.target != null else "",
		"projectile": "laser_beam",
		"bulletType": module.bullet_type,
		"muzzleFrame": module.muzzle_frame(),
		"cooldown": 0,
		"beam": true,
		"duration": duration,
	})


func _set_charged_cooldown(module: GameShipModule) -> void:
	module.current_delay = module.effective_cooldown_frames()
	module.current_bullet = module.bullets_per_volley
	if ship != null and ship.improve_firerate > 0:
		module.current_delay = maxi(1, int(float(module.current_delay)
			- float(module.current_delay) / 4.0 * float(ship.improve_firerate)))


func _shoot(module: GameShipModule) -> void:
	var gun := module.gun
	module.current_bullet -= 1
	if module.current_bullet <= 0:
		module.current_delay = module.effective_cooldown_frames()
		module.current_bullet = module.bullets_per_volley
	else:
		# L'espacement de salve suit aussi la remise Feu concentré (9 images
		# au lieu de 10) : sans cela, les armes rapides ne gagnaient rien.
		var volley_delay := float(VOLLEY_DELAY)
		if module.synergy_delay_scale < 0.999:
			volley_delay = maxf(1.0, floor(volley_delay * module.synergy_delay_scale))
		module.current_delay = int(volley_delay)
	if ship != null and ship.improve_firerate > 0:
		# Unit.shoot : currentDelay -= currentDelay / 4 * IMPROVE_FIRERATE.
		module.current_delay = maxi(1, int(float(module.current_delay)
			- float(module.current_delay) / 4.0 * float(ship.improve_firerate)))
	var origin := gun.muzzle_position()
	var created_before := projectiles.created_total
	var projectile := projectiles.spawn_weapon_projectile(module, origin, gun.angle,
		gun.target, targets)
	if projectile == null:
		return
	var pellets := maxi(1, projectiles.created_total - created_before)
	gun.kick()
	var event := {
		"module": module.id,
		"type": module.type_id,
		"damage": module.damage,
		"angle": gun.angle,
		"target": gun.target.id,
		"projectile": projectile.kind,
		"bulletType": module.bullet_type,
		"muzzleFrame": module.muzzle_frame(),
		"cooldown": module.current_delay,
	}
	if module.is_scatter():
		event["pellets"] = pellets
	_emit_shot(module, event)


func _emit_shot(module: GameShipModule, event: Dictionary) -> void:
	## Enregistre le tir et crée son effet visuel tout de suite, sans dépendre
	## de l'écran ni de l'audio (donc aussi en mode rendu) : flash du kit ancré
	## sur la bouche pour 60/61/62, animation 87 Bullet_shoot sinon ; la
	## roquette 30 n'a pas de feu de bouche.
	shot_events.append(event)
	if module.type_id == 30 or projectiles == null or module.gun == null:
		return
	var gun := module.gun
	var flash := GameEffect.create_shot_muzzle(module.type_id,
		gun.muzzle_position(), gun.flash_position(),
		float(event.get("angle", 0.0)), int(event.get("damage", 1)),
		int(event.get("muzzleFrame", event.get("bulletType", 0))))
	flash.shot_family = module.type_id
	flash.shot_level = module.level
	projectiles.effects.append(flash)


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
