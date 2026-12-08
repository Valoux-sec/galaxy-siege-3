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


static func point_segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	## Distance minimale d'un point au segment, utilisée par les faisceaux.
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.000001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)


static func segment_hits_target(start: Vector2, end: Vector2, target: CombatTarget,
		padding: float = 0.0) -> bool:
	## Un faisceau touche un disque de combat si son axe passe à moins de
	## `bounds + padding` du centre.
	if target == null or not target.is_targetable():
		return false
	return point_segment_distance(target.position, start, end) \
		<= target.bounds + maxf(0.0, padding)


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


static func segment_circle_entry(start: Vector2, end: Vector2, center: Vector2,
		radius: float) -> Dictionary:
	## Entrée d'un segment dans un disque. Renvoie `{"hit": bool, "point": ...}`
	## avec le point exact sur le cercle ; si le segment part déjà de
	## l'intérieur, le point renvoyé est sa position de départ.
	var delta := end - start
	var offset := start - center
	if delta.length_squared() <= 0.000001:
		return {"hit": false, "point": start}
	var outside := offset.length_squared() - radius * radius
	if outside <= 0.0:
		return {"hit": true, "point": start}
	var b := 2.0 * offset.dot(delta)
	var discriminant := b * b - 4.0 * delta.length_squared() * outside
	if discriminant < 0.0:
		return {"hit": false, "point": start}
	var root := (-b - sqrt(discriminant)) / (2.0 * delta.length_squared())
	if root < 0.0 or root > 1.0:
		return {"hit": false, "point": start}
	return {"hit": true, "point": start + delta * root}


static func field_entry(start: Vector2, end: Vector2, fields: Array) -> Dictionary:
	## Premier bouclier 20/40 dont le disque est croisé par le segment.
	## Renvoie `{"target", "point", "normal"}` : la cible, le point d'entrée
	## sur le cercle et la normale extérieure, ou un dictionnaire vide.
	var step := end - start
	if step.length_squared() <= 0.000001:
		return {}
	var best := {}
	var best_distance := INF
	for value in fields:
		var field := value as CombatTarget
		if field == null or not field.is_targetable():
			continue
		var radius := field.bounds
		if radius <= 0.0:
			continue
		if step.dot(field.position - start) <= 0.0:
			# Le tir s'éloigne déjà du champ : il ne peut pas y entrer.
			continue
		var entry := segment_circle_entry(start, end, field.position, radius)
		if not bool(entry.get("hit", false)):
			continue
		var point: Vector2 = entry.get("point", start)
		var distance := start.distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best = {"target": field, "point": point,
				"normal": (point - field.position).normalized()}
	return best


static func reflect_direction(direction: Vector2, normal: Vector2) -> Vector2:
	## Réflexion d'une direction sur la normale extérieure du champ.
	if direction.length_squared() <= 0.000001 or normal.length_squared() <= 0.000001:
		return direction
	var axis := normal.normalized()
	return direction - 2.0 * direction.dot(axis) * axis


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
