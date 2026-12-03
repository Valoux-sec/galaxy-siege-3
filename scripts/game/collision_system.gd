class_name CollisionSystem
extends RefCounted
## Collisions et application des dégâts.
##
## L'original n'utilise pas de moteur physique : Bullet.as compare la distance
## au carré avec `target.bounds²`, Rocket.as fait de même, et Unit.damageIt
## applique les boucliers puis les PV. On conserve ces primitives, ce qui rend
## les collisions déterministes et indépendantes du framerate de rendu.

const SHIELD_TYPES := [20, 40]


static func circle_hit(point: Vector2, radius: float, target: CombatTarget) -> bool:
	if target == null or not target.is_targetable():
		return false
	return point.distance_squared_to(target.position) < radius * radius


static func projectile_hits_target(point: Vector2, target: CombatTarget) -> bool:
	return circle_hit(point, target.bounds, target)


static func segment_hits_ground(start: Vector2, end: Vector2, terrain: TerrainGenerator,
		step: float = 10.0) -> bool:
	if terrain == null:
		return false
	var distance := start.distance_to(end)
	if distance <= 0.001:
		return terrain.is_ground_world(end)
	var samples := maxi(1, int(ceil(distance / step)))
	for index in range(samples + 1):
		var point := start.lerp(end, float(index) / float(samples))
		if terrain.is_ground_world(point):
			return true
	return false


static func apply_projectile_damage(projectile, target: CombatTarget, effects: Array) -> bool:
	if projectile == null or target == null:
		return false
	if not target.is_targetable():
		return false
	if target.has_method("set_hit_direction"):
		target.set_hit_direction(projectile.velocity)
	var applied := target.take_damage(int(projectile.damage))
	if applied <= 0:
		return false
	if target.has_method("apply_impact"):
		target.apply_impact(projectile.velocity / 3.0)
	effects.append(GameEffect.create_hit(target.position, int(projectile.damage),
		projectile.position.direction_to(target.position)))
	projectile.finished = true
	return true
