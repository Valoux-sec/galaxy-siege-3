class_name EnemyAlien
extends EnemyBase
## Alien de vague, transcription de `Alien.updateLogic`.
##
## Les trois tailles partagent ce comportement ; les différences viennent
## exclusivement d'AlienSettings (PV, portée, dégâts, vitesse, cadence,
## oscillation). Un alien peut être tireur OU corps-à-corps. Le petit alien
## peut être kamikaze. Aucun tir générique n'est ajouté.

var phase := 0.0
var wave_power := 0.0
var wave_frequency := 0.0
var order := Vector2.ZERO
var attack_state := false
var attack_distance := 0.0
var rotation_speed := 0.0
var rng: AS3Random = null
var target: ShipModuleTarget = null
var body_texture: Texture2D = null
var hand_texture: Texture2D = null
var neck_texture: Texture2D = null


func setup_alien(profile: Dictionary, settings: Dictionary, at: Vector2,
		seed_rng: AS3Random, spawn_index: int = 0, appearance: Dictionary = {}) -> void:
	setup_from_profile(profile, at, int(settings.get("hp", 1)))
	body_texture = appearance.get("texture", null) as Texture2D
	hand_texture = appearance.get("handTexture", null) as Texture2D
	neck_texture = appearance.get("neckTexture", null) as Texture2D
	wave_power = float(settings.get("wavePower", 0.07))
	wave_frequency = float(settings.get("waveFrequ", 0.1))
	speed = float(settings.get("speed", 0.2))
	attack_speed = float(settings.get("attackSpeed", 0.4))
	range = float(settings.get("range", 50))
	damage = int(settings.get("damage", 1))
	delay = maxi(1, int(settings.get("delay", 180)))
	is_shooter = bool(settings.get("isShoot", false))
	is_kamikaze = bool(settings.get("isCamicadze", false))
	is_spy = false
	attack_point = float(settings.get("attackPoint", bounds))
	current_delay = int(delay / 4.0)
	rng = seed_rng
	# Alien.constructor utilise Math.random() pour la phase, non seedé. On la
	# rend reproductible avec l'index de spawn sans consommer le RNG AS3, pour
	# que orderX/orderY puis r/xSpeed/ySpeed gardent la séquence originale.
	phase = fmod(float(spawn_index) * 2.399963229728653, TAU)
	order = Vector2(float((rng.g() & 0x7F) - 64) if rng != null else 0.0,
		float((rng.g() & 0x7F) - 64) if rng != null else 0.0)
	rotation = rng.rnd() * TAU if rng != null else 0.0
	velocity = Vector2(
		rng.rnd() - 0.5 if rng != null else 0.0,
		rng.rnd() - 0.5 if rng != null else 0.0)
	spawn_frame = spawn_index
	visual_frame = 0
	visual_scale = 1.0


func update_logic(context: Dictionary) -> void:
	if not alive():
		return
	age += 1
	if damage_flash > 0.0:
		damage_flash = maxf(0.0, damage_flash - 0.1)
	if target != null and not target.is_targetable():
		target = null
	# Unit.update : le compteur de salve revient à zéro après le délai.
	if current_delay < -delay:
		current_delay = 0
	else:
		current_delay -= 1
	var steer := 0.0
	if target != null:
		steer = rotation_to(target.position)
	else:
		attack_state = false
		var global_target: Vector2 = context.get("global_target", position)
		steer = rotation_to(global_target + order)
	if not attack_state:
		steer += sin(phase) * wave_power
		if _rng_value() > 0.99:
			visual_frame = 1
			if size >= 64 and _rng_value() > 0.9:
				var scream: Callable = context.get("scream", Callable())
				if scream.is_valid():
					scream.call(position)
	phase += wave_frequency
	if phase > TAU:
		_find_closest_target(context)
		if target != null:
			attack_distance = maxf(range if is_shooter else attack_point,
				target.bounds) + 24.0
		phase -= TAU
	rotation_speed += steer / 80.0
	rotation_speed *= 0.9
	rotation += rotation_speed
	if attack_state:
		velocity.x += cos(rotation) * attack_speed
		velocity.y += sin(rotation) * attack_speed
		if target != null and position.distance_to(target.position) \
				<= attack_point + target.bounds:
			var damage_module: Callable = context.get("damage_module", Callable())
			if damage_module.is_valid():
				damage_module.call(target, damage, velocity)
			velocity = -velocity
			var effect: Callable = context.get("melee_effect", Callable())
			if effect.is_valid():
				effect.call(position, rotation, damage)
			if is_kamikaze:
				take_damage(hp)
			else:
				rotation_speed = _rng_value() * 0.2 - 0.1
				attack_state = false
				visual_frame = 1
	else:
		if visual_frame == 0:
			visual_frame = 0
		if target != null and position.distance_to(target.position) \
				<= attack_distance:
			if current_delay <= 0:
				if is_shooter:
					var shoot: Callable = context.get("shoot", Callable())
					if shoot.is_valid():
						var origin := position + Vector2(cos(rotation), sin(rotation)) * attack_point
						shoot.call(self, origin, rotation, damage, target)
				else:
					attack_state = true
					velocity = Vector2(cos(rotation), sin(rotation)) * speed * 30.0
				current_delay = delay
			velocity.x -= cos(rotation) * speed
			velocity.y -= sin(rotation) * speed
		else:
			velocity.x += cos(rotation) * speed
			velocity.y += sin(rotation) * speed
	velocity *= 0.95
	position += velocity
	# Alien.updateLogic : y_Global > 520 est ramené à 520 pour garder
	# l'unité dans la zone de jeu visible.
	var camera: Vector2 = context.get("camera", Vector2.ZERO)
	if position.y - camera.y > 520.0:
		position.y = camera.y + 520.0


func _find_closest_target(context: Dictionary) -> void:
	var candidates: Array = context.get("module_targets", [])
	var best_distance := range
	var best: ShipModuleTarget = null
	for value in candidates:
		var candidate := value as ShipModuleTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := position.distance_to(candidate.position) - candidate.bounds
		if distance < best_distance:
			best_distance = distance
			best = candidate
	target = best


func rotation_to(point: Vector2) -> float:
	var angle := atan2(point.y - position.y, point.x - position.x) - rotation
	while angle > PI:
		angle -= TAU
	while angle < -PI:
		angle += TAU
	return angle


func _rng_value() -> float:
	return rng.rnd() if rng != null else 0.5


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["shooter"] = is_shooter
	result["kamikaze"] = is_kamikaze
	result["attackState"] = attack_state
	result["phase"] = phase
	result["target"] = target.module_id if target != null else ""
	return result
