class_name SupportWing
extends RefCounted
## Vaisseau support du module SUPPORT CALL (57), d'après `GameplayScene
## .callSupport()` et les objets `supportShip_1/2/3`.
##
## L'objet d'origine est une formation de cinq modules : un bouclier 40 au
## centre et quatre tourelles ALIENGUN 35 (niveau 3) aux quatre points
## cardinaux. Elle entre par le bas, se place au-dessus du vaisseau, tire sur
## les ennemis pendant 25 secondes puis repart. Les modules du support ne sont
## pas ciblés par les aliens dans l'AS3 (`SceneBase.playerShip.modules`), donc
## la formation reste invulnérable ici aussi.

const LIFETIME_FRAMES := 1500
const EXIT_FRAMES := 120
const FORMATION_OFFSETS := [
	Vector2(-50, 0), Vector2(0, -50), Vector2(50, 0), Vector2(0, 50),
]
## supportShip_1/2/3 embarquent des modules de niveau 3, 8 et 10 (16 pour
## les tourelles du 3, au-delà du catalogue calculé plafonné à 10).
const GEAR_LEVELS := [3, 8, 10]
const TARGET_SCAN_MASK := 0x0F
const TARGET_SCAN_VALUE := 6

static var _next_wing := 1

var level := 1
var center := Vector2.ZERO
var velocity := Vector2.ZERO
var target_offset := Vector2.ZERO
var frames_left := LIFETIME_FRAMES
var exit_frames := -1
var finished := false
var units: Array = []
var guns: Array = []
var shield_unit: GameShipModule = null
var projectiles: ProjectileSystem = null
var shot_events: Array = []
var shots_fired := 0


func setup(module_level: int, at: Vector2, ship: ShipController,
		projectile_ref: ProjectileSystem, catalog: ModuleCatalog) -> void:
	level = clampi(module_level, 1, 3)
	projectiles = projectile_ref
	finished = false
	frames_left = LIFETIME_FRAMES
	exit_frames = -1
	shots_fired = 0
	shot_events.clear()
	units.clear()
	guns.clear()
	shield_unit = null
	# supportShip_1 reste à gauche, supportShip_2 traverse, supportShip_3
	# reste à droite. Ce décalage reproduit leurs trois points d'entrée.
	target_offset = Vector2([-60.0, 0.0, 60.0][level - 1], -110.0)
	center = at + Vector2(0, 220)
	var gear_level: int = GEAR_LEVELS[level - 1]
	velocity = Vector2(0, -2)
	if catalog == null:
		return
	var wing_id := _next_wing
	_next_wing += 1
	var shield_source := catalog.make_module(40, gear_level)
	if shield_source != null:
		shield_source.id = "support_%d_shield" % wing_id
		shield_unit = GameShipModule.new()
		shield_unit.setup(shield_source)
		shield_unit.position = center
		units.append(shield_unit)
	for index in range(FORMATION_OFFSETS.size()):
		var source := catalog.make_module(35, gear_level)
		if source == null:
			continue
		source.id = "support_%d_gun_%d" % [wing_id, index]
		var module := GameShipModule.new()
		module.setup(source)
		module.position = center + FORMATION_OFFSETS[index]
		units.append(module)
		guns.append(module)


func update(frame: int, ship_position: Vector2, targets: Array) -> void:
	if finished:
		return
	shot_events.clear()
	frames_left -= 1
	if frames_left <= 0 and exit_frames < 0:
		exit_frames = 0
	var desired := ship_position + target_offset
	if exit_frames >= 0:
		exit_frames += 1
		velocity.y -= 0.2
		velocity.x += target_offset.x / 100.0
		velocity *= 0.985
		center += velocity
		if exit_frames >= EXIT_FRAMES:
			finished = true
			return
	else:
		# ShipDuty : `xSpeed = (toX - x) / 90`, `ySpeed = (toY - y) / 70`,
		# puis `* 0.85` sur les deux axes.
		velocity.x += (desired.x - center.x) / 90.0
		velocity.y += (desired.y - center.y) / 70.0
		velocity *= 0.85
		center += velocity
	_place_units()
	_update_weapons(frame, targets)


func _place_units() -> void:
	if shield_unit != null:
		shield_unit.position = center
	for index in range(guns.size()):
		var module := guns[index] as GameShipModule
		module.position = center + FORMATION_OFFSETS[index]


func _update_weapons(frame: int, targets: Array) -> void:
	for value in guns:
		var module := value as GameShipModule
		if module == null or not module.can_shoot():
			continue
		var gun := module.gun
		if module.current_delay < -module.delay:
			module.current_delay = 0
		else:
			module.current_delay -= 1
		if gun.target != null:
			if not gun.target.is_targetable():
				gun.target = null
			elif module.position.distance_to(gun.target.position) \
					> module.weapon_range + gun.target.bounds:
				gun.target = null
		if gun.target == null and (frame & TARGET_SCAN_MASK) == TARGET_SCAN_VALUE:
			gun.target = _find_target(module, targets)
		gun.rotate_step(gun.rotation_speed)
		gun.update_recoil()
		if module.current_delay <= 0 and gun.target != null \
				and gun.aim_error() <= gun.rotation_speed + 0.0001:
			_shoot(module, gun)


func _find_target(module: GameShipModule, targets: Array) -> CombatTarget:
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


func _shoot(module: GameShipModule, gun: GameGun) -> void:
	var projectile := projectiles.spawn_weapon_projectile(
		module, gun.muzzle_position(), gun.angle, gun.target)
	if projectile == null:
		return
	gun.kick()
	module.current_delay = maxi(module.delay, 10)
	shots_fired += 1
	shot_events.append({
		"module": module.id,
		"type": module.type_id,
		"damage": module.damage,
		"angle": gun.angle,
		"bulletType": module.bullet_type,
		"muzzleFrame": module.muzzle_frame(),
		"position": gun.flash_position(),
	})


func release() -> void:
	## Coupe les cycles GameShipModule <-> GameGun quand la formation repart.
	for value in units:
		var module := value as GameShipModule
		if module != null:
			module.release()
	units.clear()
	guns.clear()
	shield_unit = null
	projectiles = null
	shot_events.clear()
	finished = true


func shield_radius() -> float:
	if shield_unit == null:
		return 0.0
	return shield_unit.shield_field_radius()


func summary() -> Dictionary:
	return {
		"level": level,
		"center": [center.x, center.y],
		"units": units.size(),
		"shots": shots_fired,
		"framesLeft": frames_left,
		"leaving": exit_frames >= 0,
		"finished": finished,
	}
