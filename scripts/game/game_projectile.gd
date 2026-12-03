class_name GameProjectile
extends RefCounted
## Projectile runtime : Bullet.as et Rocket.as réunis.
##
## - balle standard : vitesse 5, poursuite de la cible, alpha -0.1 quand la
##   cible meurt ;
## - laser (frame 1) : vitesse 10, étirement x4, décalage de 3 pas ;
## - roquette : vitesse initiale 2,5 (composantes sin/cos comme Rocket.as),
##   accélération vers 8 par pas de 0,2, quatre redirections, cône d'explosion ;
## - champ de force : un tir ennemi qui entre dans le rond d'un bouclier 20/40
##   est arrêté sur le cercle puis renvoyé vers l'extérieur.

const MAX_REDIRECTS := 4
const WORLD_MARGIN := 400.0

var kind := "bullet"
var position := Vector2.ZERO
var previous_position := Vector2.ZERO
var velocity := Vector2.ZERO
var speed := 5.0
var damage := 1
var target: CombatTarget = null
var bullet_type := 0
var level := 1
var redirects := MAX_REDIRECTS
var alpha := 1.0
var scale := 0.6
var stretch := 1.0
var rotation := 0.0
var lifetime := 0
var finished := false
var owner_type := 0
var owner_id := ""
var is_enemy := false
## `reflected` : le tir a été bloqué par un champ de force et ne poursuit plus
## de cible ; `deflected_by` garde l'identifiant du bouclier touché.
var reflected := false
var deflected_by := ""


func setup_bullet(origin: Vector2, angle: float, damage_value: int,
		bullet_type_value: int, target_ref: CombatTarget, owner_module: GameShipModule,
		world_size: Vector2) -> void:
	kind = "bullet"
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	bullet_type = bullet_type_value
	target = target_ref
	owner_type = owner_module.type_id
	owner_id = owner_module.id
	speed = 5.0
	velocity = Vector2(cos(angle), sin(angle)) * speed
	scale = 0.2 + sqrt(float(damage)) * 0.4
	rotation = angle
	alpha = 1.0
	lifetime = 0
	finished = false
	redirects = MAX_REDIRECTS
	if bullet_type == 1:
		# Bullet.init : frame 1, scaleX * 4, vitesse * 2, avance de 3 pas.
		stretch = 4.0
		speed *= 2.0
		velocity *= 2.0
		position += velocity * 3.0
		previous_position = position


func setup_enemy(origin: Vector2, angle: float, damage_value: int,
		bullet_type_value: int, target_ref: CombatTarget) -> void:
	kind = "enemy_bullet"
	is_enemy = true
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	bullet_type = bullet_type_value
	target = target_ref
	owner_type = -1
	owner_id = "enemy"
	speed = 5.0
	velocity = Vector2(cos(angle), sin(angle)) * speed
	scale = 0.2 + sqrt(float(damage)) * 0.4
	rotation = angle
	alpha = 1.0
	lifetime = 0
	finished = false
	redirects = 0


func setup_rocket(origin: Vector2, angle: float, damage_value: int,
		level_value: int, target_ref: CombatTarget, owner_module: GameShipModule,
		world_size: Vector2) -> void:
	kind = "rocket"
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	level = level_value
	target = target_ref
	owner_type = owner_module.type_id
	owner_id = owner_module.id
	redirects = MAX_REDIRECTS
	speed = 2.5
	# Rocket.init utilise sin pour X et cos pour Y, contrairement aux balles.
	velocity = Vector2(sin(angle), cos(angle)) * speed
	rotation = angle
	# L'échelle du niveau est déjà dans la texture générée (generateRocket) ;
	# Rocket.init ne change pas scale, seule sa décroissance l'anime.
	scale = 1.0
	alpha = 1.0
	lifetime = 0
	finished = false


func update_logic(world_size: Vector2, targets: Array, effects: Array,
		shields: Array = []) -> void:
	previous_position = position
	lifetime += 1
	if is_enemy and not reflected and not shields.is_empty():
		# Champ de force : le tir est arrêté sur le cercle du bouclier puis
		# renvoyé, au lieu de traverser le rond pour atteindre son module.
		if _block_on_shields(shields):
			return
	if kind == "rocket":
		_update_rocket(world_size, targets, effects)
	else:
		_update_bullet(world_size, targets, effects)


func _update_bullet(world_size: Vector2, targets: Array, effects: Array) -> void:
	if target != null and target.is_targetable():
		if CollisionSystem.projectile_hits_target(position, target):
			CollisionSystem.apply_projectile_damage(self, target, effects)
			return
		var direction := position.direction_to(target.position)
		velocity = direction * speed
		rotation = direction.angle()
	else:
		target = null
		# Un tir renvoyé reste visible (et inoffensif) jusqu'à sortir du monde.
		if not reflected:
			alpha -= 0.1
			if alpha <= 0.0:
				finished = true
				return
	position += velocity
	_check_bounds(world_size)


func _update_rocket(world_size: Vector2, targets: Array, effects: Array) -> void:
	if target != null and target.is_targetable():
		rotation = position.angle_to_point(target.position)
		velocity.x = _step_to(velocity.x, cos(rotation) * 8.0, 0.2)
		velocity.y = _step_to(velocity.y, sin(rotation) * 8.0, 0.2)
		if CollisionSystem.projectile_hits_target(position, target):
			CollisionSystem.apply_projectile_damage(self, target, effects)
			return
	elif target != null:
		redirects -= 1
		target = null
		if redirects > 0:
			target = _find_redirection_target(targets)
			if target == null:
				rotation += -0.13
		else:
			rotation += -0.13
	else:
		velocity *= 0.97
		scale -= 0.008
		alpha -= 0.01
		if alpha <= 0.0:
			finished = true
			return
	position += velocity
	_check_bounds(world_size)


func _block_on_shields(shields: Array) -> bool:
	## Module.damageIt : le champ de force de l'APK est un simple arc visuel.
	## Le joueur a confirmé le comportement perçu : le rond entier bloque le
	## tir et le renvoie, même quand le tir visait un autre module. On garde
	## donc l'arc `shield_f`, le son et les PV du bouclier, mais sur la surface
	## du disque plutôt qu'au centre du module.
	var step := velocity
	if step.length_squared() <= 0.000001:
		return false
	var next := position + step
	var best_field: CombatTarget = null
	var best_point := position
	var best_normal := Vector2.ZERO
	var best_distance := INF
	for value in shields:
		var field := value as CombatTarget
		if field == null or not field.is_targetable():
			continue
		var radius := field.bounds
		if radius <= 0.0:
			continue
		var center := field.position
		if step.dot(center - position) <= 0.0:
			# Le tir s'éloigne déjà du champ : il ne peut pas y entrer.
			continue
		var entry := CollisionSystem.segment_circle_entry(position, next, center, radius)
		if not bool(entry.get("hit", false)):
			continue
		var point: Vector2 = entry.get("point", position)
		var distance := position.distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best_field = field
			best_point = point
			var normal := point - center
			if normal.length_squared() <= 0.000001:
				normal = position - center
			if normal.length_squared() <= 0.000001:
				normal = Vector2.UP
			best_normal = normal.normalized()
	if best_field == null:
		return false
	return _deflect_on_field(best_field, best_point, best_normal)


func _deflect_on_field(field: CombatTarget, contact: Vector2,
		normal: Vector2) -> bool:
	var incoming := velocity
	var axis := normal.normalized()
	if axis.length_squared() <= 0.000001:
		axis = (contact - field.position).normalized()
	if axis.length_squared() <= 0.000001:
		return false
	var outgoing := CollisionSystem.reflect_direction(incoming, axis)
	if outgoing.length_squared() <= 0.000001 or outgoing.dot(axis) <= 0.0:
		outgoing = axis
	outgoing = outgoing.normalized()
	var length := maxf(incoming.length(), 0.001)
	position = field.position + axis * (field.bounds + 0.5)
	previous_position = position
	velocity = outgoing * length
	rotation = velocity.angle()
	target = null
	redirects = 0
	reflected = true
	deflected_by = field.id
	# Module.damageIt : le callback du module crée l'arc `shield_f` et joue
	# le son d'impact. `set_hit_direction(-axis)` donne `hurt_direction =
	# axis`, donc l'arc est posé sur le rayon, du côté du point de contact.
	if field.has_method("set_hit_direction"):
		field.call("set_hit_direction", -axis)
	field.take_damage(damage)
	return true


func _find_redirection_target(targets: Array) -> CombatTarget:
	var best: CombatTarget = null
	var best_distance := 10000.0
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := position.distance_to(candidate.position) - candidate.bounds
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _check_bounds(world_size: Vector2) -> void:
	if position.x < -WORLD_MARGIN or position.y < -WORLD_MARGIN \
			or position.x > world_size.x + WORLD_MARGIN \
			or position.y > world_size.y + WORLD_MARGIN:
		finished = true
	if lifetime > 900:
		finished = true


func _step_to(current: float, goal: float, step: float) -> float:
	if absf(goal - current) <= step:
		return goal
	return current + step if goal > current else current - step


func to_dict() -> Dictionary:
	return {
		"kind": kind,
		"position": [position.x, position.y],
		"velocity": [velocity.x, velocity.y],
		"damage": damage,
		"target": target.id if target != null else "",
		"redirects": redirects,
		"alpha": alpha,
		"ownerType": owner_type,
		"enemy": is_enemy,
		"reflected": reflected,
		"deflectedBy": deflected_by,
	}
