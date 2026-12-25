class_name GameProjectile
extends RefCounted
## Projectile runtime : Bullet.as et Rocket.as réunis.
##
## - balle standard : vitesse 5, poursuite de la cible, alpha -0.1 quand la
##   cible meurt ;
## - laser (frame 1) : vitesse 10, étirement x4, décalage de 3 pas (supprimé
##   pour les canons HD fournis des niveaux 1 à 5, afin d'aligner la queue sur
##   la bouche) ;
## - roquette : vitesse initiale 2,5 (composantes sin/cos comme Rocket.as),
##   accélération vers 8 par pas de 0,2, quatre redirections, cône d'explosion ;
## - laser chargé (niveaux 6 à 10) : faisceau ancré à la bouche du canon,
##   qui blesse les cibles traversées à intervalle régulier pendant sa durée ;
## - champ de force : un tir ennemi qui entre dans le rond d'un bouclier 20/40
##   est arrêté sur le cercle puis renvoyé vers l'extérieur.

const MAX_REDIRECTS := 4
const WORLD_MARGIN := 400.0
## Largeur de l'image 82 frame 1 (`Bullet_1`, 9 x 8) : elle sert à placer la
## queue du trait sur la bouche quand le canon HD est plus long que la
## distance de pré-roulement d'origine.
const LASER_BEAM_WIDTH := 9.0
## Cadence de dégâts du faisceau chargé : une frappe toutes les 6 frames.
const LASER_BEAM_TICK_FRAMES := 6
## Railgun (type 60) : trait perforant rapide, limité à la portée du module.
const RAIL_SPEED := 18.0
const RAIL_WIDTH := 4.0
## Tesla (type 62) : éclair instantané en chaîne, visible quelques frames.
const TESLA_CHAIN_RANGE := 140.0
const TESLA_ARC_FRAMES := 8

var kind := "bullet"
var position := Vector2.ZERO
var previous_position := Vector2.ZERO
var velocity := Vector2.ZERO
var speed := 5.0
var damage := 1
var target: CombatTarget = null
## Les plombs du canon 61 gardent leur angle d'éventail : ils ne poursuivent
## pas la cible et touchent le premier ennemi croisé.
var homing := true
var bullet_type := 0
## Trame affichée de la texture 82 : couleur du tir alignée sur la tourelle.
var bullet_frame := 0
var level := 1
var redirects := MAX_REDIRECTS
var alpha := 1.0
var scale := 0.6
var stretch := 1.0
# Faisceau chargé : il reste attaché au canon pendant que le module compte
# `laser_beam_frames`, son unique horloge de durée. `beam_hit_events` est vidé
# par ProjectileSystem après chaque frame.
var beam_owner: GameShipModule = null
var beam_length := 0.0
var beam_width := 10.0
var beam_tick := 0
var beam_damage := 1
var beam_hit_events: Array = []
## Railgun : cibles déjà traversées et impacts remontés au contrôleur.
var rail_hit_events: Array = []
var rail_hit_ids: Dictionary = {}
var rail_distance := 0.0
var rail_max_distance := 0.0
var rail_width := RAIL_WIDTH
## Tesla : points de l'éclair (bouche puis cibles enchaînées).
var arc_points: Array = []
var arc_frames := 0
var arc_hit_events: Array = []
## Portée maximale des projectiles à durée limitée (plombs du canon 61).
var max_distance := 0.0
var traveled := 0.0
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
## Télémétrie : numéro unique du projectile joueur (0 = ennemi/test) et
## dernier impact réellement appliqué, renseigné par CollisionSystem.
var shot_id := 0
var last_hit_target := ""
var last_hit_damage := 0


func setup_bullet(origin: Vector2, angle: float, damage_value: int,
		bullet_type_value: int, target_ref: CombatTarget, owner_module: GameShipModule,
		world_size: Vector2, align_tail_to_muzzle := false,
		frame_value: int = -1) -> void:
	kind = "bullet"
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	bullet_type = bullet_type_value
	# Trame d'affichage : celle du module (couleur de la tourelle) pour un tir
	# réel ; les balles de test ou ennemies gardent `bullet_type_value`.
	bullet_frame = clampi(frame_value if frame_value >= 0 else bullet_type_value,
		0, 17)
	target = target_ref
	homing = true
	owner_type = owner_module.type_id
	level = owner_module.level
	owner_id = owner_module.id
	speed = 5.0
	velocity = Vector2(cos(angle), sin(angle)) * speed
	scale = 0.2 + sqrt(float(damage)) * 0.4
	rotation = angle
	alpha = 1.0
	lifetime = 0
	finished = false
	redirects = MAX_REDIRECTS
	max_distance = 0.0
	traveled = 0.0
	if bullet_type == 1:
		# Bullet.init : frame 1, scaleX * 4, vitesse * 2, avance de 3 pas.
		stretch = 4.0
		speed *= 2.0
		velocity *= 2.0
		# Les tourelles HD du Laser (niveaux 1 à 5) ont un canon beaucoup plus
		# long : le pré-roulement d'origine laisserait un vide
		# entre la bouche et la queue du trait. On avance le centre de la
		# demi-longueur du trait moins le premier pas de simulation, pour que
		# ce pas place exactement la queue sur la bouche, quelle que soit
		# l'échelle du projectile.
		var advance := 3.0
		if align_tail_to_muzzle:
			var half_length := laser_beam_half_length(scale, stretch)
			advance = maxf(0.0, half_length / speed - 1.0)
		position += velocity * advance
		previous_position = position


func setup_laser_beam(origin: Vector2, angle: float,
		owner_module: GameShipModule) -> void:
	## Faisceau du Laser chargé : sa position et son angle sont relus sur le
	## canon à chaque frame, donc le rayon suit la tourelle et le vaisseau.
	kind = "laser_beam"
	position = origin
	previous_position = origin
	damage = maxi(1, owner_module.damage)
	beam_damage = maxi(1, int(round(float(damage) * 0.5)))
	beam_owner = owner_module
	beam_length = maxf(1.0, owner_module.weapon_range)
	beam_width = 10.0 + float(maxi(0, owner_module.level - 6))
	beam_tick = 0
	beam_hit_events.clear()
	owner_type = owner_module.type_id
	level = owner_module.level
	owner_id = owner_module.id
	bullet_type = owner_module.bullet_type
	target = owner_module.gun.target if owner_module.gun != null else null
	speed = 0.0
	velocity = Vector2.ZERO
	rotation = angle
	scale = 1.0
	alpha = 1.0
	lifetime = 0
	finished = false
	redirects = 0


func setup_rail(origin: Vector2, angle: float, damage_value: int,
		range_value: float, target_ref: CombatTarget, owner_module: GameShipModule,
		world_size: Vector2, frame_value: int = -1) -> void:
	## Railgun : projectile rapide qui traverse toutes les cibles alignées
	## jusqu'à sa portée maximale, sans s'arrêter à la première.
	kind = "rail"
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	bullet_type = 0
	bullet_frame = clampi(frame_value if frame_value >= 0 else 1, 0, 17)
	target = target_ref
	owner_type = owner_module.type_id
	level = owner_module.level
	owner_id = owner_module.id
	speed = RAIL_SPEED
	velocity = Vector2(cos(angle), sin(angle)) * speed
	rotation = angle
	scale = 1.0
	stretch = 1.0
	alpha = 1.0
	lifetime = 0
	finished = false
	redirects = 0
	rail_hit_events.clear()
	rail_hit_ids.clear()
	rail_distance = 0.0
	rail_max_distance = maxf(1.0, range_value)
	rail_width = RAIL_WIDTH
	max_distance = 0.0
	traveled = 0.0


func setup_tesla(origin: Vector2, angle: float, damage_value: int,
		chain_count: int, chain_range: float, range_value: float,
		target_ref: CombatTarget, targets: Array, owner_module: GameShipModule,
		world_size: Vector2, frame_value: int = -1) -> void:
	## Tesla : l'éclair frappe immédiatement la cible puis les cibles les plus
	## proches non encore touchées, dans la limite de `chain_count`.
	kind = "arc"
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	bullet_type = 0
	bullet_frame = clampi(frame_value if frame_value >= 0 else 2, 0, 17)
	target = target_ref
	owner_type = owner_module.type_id
	level = owner_module.level
	owner_id = owner_module.id
	speed = 0.0
	velocity = Vector2.ZERO
	rotation = angle
	scale = 1.0
	stretch = 1.0
	alpha = 1.0
	lifetime = 0
	finished = false
	redirects = 0
	arc_points.clear()
	arc_hit_events.clear()
	arc_frames = TESLA_ARC_FRAMES
	arc_points.append(origin)
	var hit_ids: Dictionary = {}
	var current := target_ref
	var from := origin
	var jumps := maxi(1, chain_count)
	for index in range(jumps):
		if current == null or not current.is_targetable():
			break
		# La portée du premier saut est déjà vérifiée par WeaponSystem avant
		# le tir ; les sauts suivants restent bornés par `chain_range`.
		if index > 0 and from.distance_to(current.position) - current.bounds > chain_range:
			break
		var direction := from.direction_to(current.position)
		if direction.length_squared() <= 0.000001:
			direction = Vector2.RIGHT.rotated(angle)
		if current.has_method("set_hit_direction"):
			current.set_hit_direction(direction)
		var applied := current.take_damage(damage)
		if applied > 0:
			_apply_hit(current, applied)
			if current.has_method("apply_impact"):
				current.apply_impact(direction * 2.0)
			arc_points.append(current.position)
			arc_hit_events.append({
				"target": current.id,
				"damage": applied,
				"kind": "arc",
				"ownerType": owner_type,
				"shotId": shot_id,
				"position": [current.position.x, current.position.y],
			})
		hit_ids[current.id] = true
		from = current.position
		current = _find_chain_target(from, targets, hit_ids, chain_range)


func _find_chain_target(from: Vector2, targets: Array, hit_ids: Dictionary,
		max_range: float) -> CombatTarget:
	var best: CombatTarget = null
	var best_distance := max_range
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable() or hit_ids.has(candidate.id):
			continue
		var distance := from.distance_to(candidate.position) - candidate.bounds
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func setup_enemy(origin: Vector2, angle: float, damage_value: int,
		bullet_type_value: int, target_ref: CombatTarget) -> void:
	kind = "enemy_bullet"
	is_enemy = true
	position = origin
	previous_position = origin
	damage = maxi(1, damage_value)
	bullet_type = bullet_type_value
	bullet_frame = clampi(bullet_type_value, 0, 17)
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
	# Même axe que la visée, le sprite et le guidage dès la première image.
	velocity = Vector2.RIGHT.rotated(angle) * speed
	rotation = angle
	# L'échelle du niveau est déjà dans la texture générée (generateRocket) ;
	# Rocket.init ne change pas scale, seule sa décroissance l'anime.
	scale = 1.0
	alpha = 1.0
	lifetime = 0
	finished = false


func _apply_hit(target_value: CombatTarget, applied: int) -> void:
	if applied > 0:
		last_hit_target = target_value.id
		last_hit_damage = applied


func update_logic(world_size: Vector2, targets: Array, effects: Array,
		shields: Array = []) -> void:
	if kind == "laser_beam":
		_update_laser_beam(targets, effects)
		return
	if kind == "arc":
		previous_position = position
		lifetime += 1
		arc_frames -= 1
		if arc_frames <= 0:
			finished = true
		return
	previous_position = position
	lifetime += 1
	if is_enemy and not reflected and not shields.is_empty():
		# Champ de force : le tir est arrêté sur le cercle du bouclier puis
		# renvoyé, au lieu de traverser le rond pour atteindre son module.
		if _block_on_shields(shields):
			return
	if kind == "rocket":
		_update_rocket(world_size, targets, effects)
	elif kind == "rail":
		_update_rail(world_size, targets, effects)
	else:
		_update_bullet(world_size, targets, effects)


func _update_laser_beam(targets: Array, effects: Array) -> void:
	previous_position = position
	lifetime += 1
	if beam_owner == null or not beam_owner.alive or beam_owner.gun == null:
		finished = true
		return
	# Le faisceau est solidaire de la bouche et de l'angle courant : il suit
	# la tourelle pendant toute sa durée, sans créer de projectile par frame.
	var gun := beam_owner.gun
	position = gun.muzzle_position()
	rotation = gun.angle
	# La durée est vérifiée avant les dégâts : la frame où le module passe à
	# zéro ne doit pas infliger un tick supplémentaire.
	if not beam_owner.is_laser_beam_active():
		finished = true
		return
	if beam_tick <= 0:
		_damage_beam_targets(targets, effects)
		# Le compteur part à 5 pour que deux impacts soient séparés de six
		# frames exactement (le premier tombe à la création du faisceau).
		beam_tick = LASER_BEAM_TICK_FRAMES - 1
	else:
		beam_tick -= 1


func _damage_beam_targets(targets: Array, effects: Array) -> void:
	var start := position
	var end := start + Vector2.RIGHT.rotated(rotation) * beam_length
	var direction := Vector2.RIGHT.rotated(rotation)
	for value in targets:
		var target_value := value as CombatTarget
		if target_value == null \
				or not CollisionSystem.segment_hits_target(start, end, target_value,
					beam_width * 0.5):
			continue
		if target_value.has_method("set_hit_direction"):
			target_value.set_hit_direction(direction)
		var applied := target_value.take_damage(beam_damage)
		if applied <= 0:
			continue
		_apply_hit(target_value, applied)
		effects.append(GameEffect.create_hit(target_value.position, applied, direction))
		beam_hit_events.append({
			"target": target_value.id,
			"damage": applied,
			"kind": "laser_beam",
			"ownerType": owner_type,
			"shotId": shot_id,
			"position": [target_value.position.x, target_value.position.y],
		})


func _update_rail(world_size: Vector2, targets: Array, effects: Array) -> void:
	## Le segment parcouru cette frame est testé contre toutes les cibles :
	## chacune n'est touchée qu'une fois, même si elle reste sur le trajet.
	var next := position + velocity
	var direction := velocity.normalized()
	for value in targets:
		var target_value := value as CombatTarget
		if target_value == null or not target_value.is_targetable() \
				or rail_hit_ids.has(target_value.id):
			continue
		if not CollisionSystem.segment_hits_target(position, next, target_value,
				rail_width * 0.5):
			continue
		if target_value.has_method("set_hit_direction"):
			target_value.set_hit_direction(direction)
		var applied := target_value.take_damage(damage)
		if applied > 0:
			_apply_hit(target_value, applied)
			if target_value.has_method("apply_impact"):
				target_value.apply_impact(direction * 3.0)
			effects.append(GameEffect.create_weapon_hit(target_value.position,
				applied, direction, owner_type))
			rail_hit_events.append({
				"target": target_value.id,
				"damage": applied,
				"kind": "rail",
				"ownerType": owner_type,
				"shotId": shot_id,
				"position": [target_value.position.x, target_value.position.y],
			})
		rail_hit_ids[target_value.id] = true
	position = next
	rail_distance += velocity.length()
	if rail_distance >= rail_max_distance:
		finished = true
	_check_bounds(world_size)


func _update_bullet(world_size: Vector2, targets: Array, effects: Array) -> void:
	if not homing:
		for value in targets:
			var candidate := value as CombatTarget
			if CollisionSystem.projectile_hits_target(position, candidate):
				# Bullet.as retire toujours le projectile au contact, même si
				# Unit.damageIt ignore le tir (CABIN_2 à 1 dégât).
				CollisionSystem.apply_projectile_damage(self, candidate, effects)
				finished = true
				return
		position += velocity
		traveled += speed
		if max_distance > 0.0 and traveled >= max_distance:
			finished = true
			return
		_check_bounds(world_size)
		return
	if target != null and target.is_targetable():
		if CollisionSystem.projectile_hits_target(position, target):
			# Le contact consomme le projectile : sans cela, un tir ignoré par
			# CABIN_2 restait collé à la cible à chaque frame.
			CollisionSystem.apply_projectile_damage(self, target, effects)
			finished = true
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
	traveled += speed
	if max_distance > 0.0 and traveled >= max_distance:
		finished = true
		return
	_check_bounds(world_size)


func _update_rocket(world_size: Vector2, targets: Array, effects: Array) -> void:
	if target != null and target.is_targetable():
		rotation = position.angle_to_point(target.position)
		velocity.x = _step_to(velocity.x, cos(rotation) * 8.0, 0.2)
		velocity.y = _step_to(velocity.y, sin(rotation) * 8.0, 0.2)
		if CollisionSystem.projectile_hits_target(position, target):
			# Rocket.as retire la roquette au contact, même si le tir est ignoré.
			CollisionSystem.apply_projectile_damage(self, target, effects)
			finished = true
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
	## Le champ couvre tout le disque (20/40) : le tir est arrêté sur le
	## cercle et renvoyé, et c'est le bouclier qui encaisse les dégâts.
	var blocker := CollisionSystem.field_entry(position, position + velocity, shields)
	if blocker.is_empty():
		return false
	var field := blocker["target"] as CombatTarget
	if field == null:
		return false
	var normal: Vector2 = blocker["normal"]
	return _deflect_on_field(field, normal)


func _deflect_on_field(field: CombatTarget, normal: Vector2) -> bool:
	var incoming := velocity
	var axis := normal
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


static func laser_beam_half_length(scale_value: float, stretch_value: float) -> float:
	## Demi-longueur visible du trait laser, dans le repère du projectile.
	return LASER_BEAM_WIDTH * scale_value * stretch_value * 0.5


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
	var data := {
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
	if kind == "laser_beam":
		data["beamFrames"] = beam_owner.laser_beam_frames if beam_owner != null else 0
		data["beamLength"] = beam_length
	elif kind == "rail":
		data["railDistance"] = rail_distance
		data["railMaxDistance"] = rail_max_distance
	elif kind == "arc":
		data["arcFrames"] = arc_frames
		data["arcPoints"] = arc_points.size()
	return data
