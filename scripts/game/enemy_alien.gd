class_name EnemyAlien
extends EnemyBase
## Alien de vague, transcription de `Alien.updateLogic`.
##
## Les trois tailles partagent ce comportement ; les différences viennent
## exclusivement d'AlienSettings (PV, portée, dégâts, vitesse, cadence,
## oscillation). Un alien peut être tireur OU corps-à-corps. Le petit alien
## peut être kamikaze. Aucun tir générique n'est ajouté.
##
## Rôles étendus (hors AS3, assignés par EnemyLevelConfig) : chaque variante
## conserve l'apparence de sa taille et annonce son attaque par un télégraphe
## visuel avant l'effet. Aucun rôle ne consomme le RNG AS3 de configuration.

const ROLE_FAST := "fast"
const ROLE_TANK := "tank"
const ROLE_RANGED := "ranged"
const ROLE_SUPPORT := "support"

const FAST_TELEGRAPH_FRAMES := 32
const FAST_DASH_FRAMES := 22
const FAST_TRIGGER_GAP := 70.0
const TANK_TELEGRAPH_FRAMES := 42
const TANK_DASH_FRAMES := 20
const TANK_TRIGGER_GAP := 26.0
const TANK_ARMOR := 0.2
const TANK_HP_SCALE := 1.6
const RANGED_TELEGRAPH_FRAMES := 42
const RANGED_MIN_RANGE := 150.0
const RANGED_MAX_RANGE := 280.0
const RANGED_LINE_LENGTH := 360.0
const SUPPORT_TELEGRAPH_FRAMES := 48
const SUPPORT_RADIUS := 170.0
const SUPPORT_HEAL_RATIO := 0.2
const SUPPORT_COOLDOWN := 300
const SUPPORT_INITIAL_COOLDOWN := 120
const SUPPORT_FLASH_FRAMES := 20
const SUPPORT_STANDOFF := 170.0
## Renforts de la phase 3 : fureur sous 50 % des PV, récupération exposée
## après une ruée rapide manquée, surcharge des alliés soignés.
const ENRAGE_THRESHOLD := 0.5
const ENRAGE_SPEED_SCALE := 1.25
const ENRAGE_ATTACK_SCALE := 1.15
const FAST_RECOVERY_FRAMES := 24
const FAST_EXPOSED_DAMAGE_SCALE := 1.25
const OVERCHARGE_FRAMES := 90
const OVERCHARGE_SCALE := 1.15
const OVERCHARGE_FLASH_FRAMES := 20

## Paramètres de `_update_melee_role` : rapide et résistant partagent la même
## machine de ruée, seuls les réglages changent.
const MELEE_CONFIG := {
	ROLE_FAST: {
		"kind": "dash", "frames": FAST_TELEGRAPH_FRAMES, "sway": 1.0,
		"kamikaze": true, "trigger_gap": FAST_TRIGGER_GAP, "min_trigger": 140.0,
		"range_from_trigger": true, "range_extra": 20.0,
		"hold_damp": 0.6, "chase_damp": 0.86, "end_damp": 0.55, "run_damp": 0.95,
		"sidestep": 0.4, "recovery": FAST_RECOVERY_FRAMES,
	},
	ROLE_TANK: {
		"kind": "slam", "frames": TANK_TELEGRAPH_FRAMES, "sway": 0.8,
		"kamikaze": false, "trigger_gap": TANK_TRIGGER_GAP, "min_trigger": 0.0,
		"range_from_trigger": false, "range_extra": 60.0,
		"hold_damp": 0.5, "chase_damp": 0.82, "end_damp": 0.5, "run_damp": 0.94,
	},
}

var phase := 0.0
var wave_power := 0.0
var wave_frequency := 0.0
var order := Vector2.ZERO
var attack_state := false
var attack_distance := 0.0
var rotation_speed := 0.0
var rng: AS3Random = null
var target: ShipModuleTarget = null
## Apparence du niveau (Galaxy.recreateTextures / generateAlienBody) :
## {"texture", "attackPoint", "tint", "size"}. Vide = textures fixes.
var appearance: Dictionary = {}
## Télégraphe en cours : "dash", "slam", "shot" ou "heal" ; vide sinon.
var telegraph_kind := ""
var telegraph_frames := 0
var telegraph_total := 0
var telegraph_angle := 0.0
var telegraph_target: ShipModuleTarget = null
var telegraph_target_position := Vector2.ZERO
var telegraph_range := 0.0
var dash_frames := 0
var heal_cooldown := 0
var heal_flash_frames := 0
var last_attack_kind := ""
var enraged := false
var recovery_frames := 0
var overcharge_frames := 0
var overcharge_total := 0
var overcharge_flash_frames := 0
var shots_fired := 0
var cadence_scale := 1.0
var _overcharge_applied := false


func setup_alien(profile: Dictionary, settings: Dictionary, at: Vector2,
		seed_rng: AS3Random, spawn_index: int = 0,
		balance_hp_scale: float = 1.0, balance_damage_scale: float = 1.0) -> void:
	var base_hp := int(settings.get("hp", 1))
	if absf(balance_hp_scale - 1.0) > 0.001:
		base_hp = maxi(1, int(ceil(float(base_hp) * balance_hp_scale)))
	setup_from_profile(profile, at, base_hp)
	wave_power = float(settings.get("wavePower", 0.07))
	wave_frequency = float(settings.get("waveFrequ", 0.1))
	speed = float(settings.get("speed", 0.2))
	attack_speed = float(settings.get("attackSpeed", 0.4))
	range = float(settings.get("range", 50))
	damage = int(settings.get("damage", 1))
	if absf(balance_damage_scale - 1.0) > 0.001 and damage > 0:
		damage = maxi(1, int(ceil(float(damage) * balance_damage_scale)))
	delay = maxi(1, int(settings.get("delay", 180)))
	is_shooter = bool(settings.get("isShoot", false))
	is_kamikaze = bool(settings.get("isCamicadze", false))
	is_spy = false
	attack_point = float(settings.get("attackPoint", bounds))
	_reset_telegraph()
	dash_frames = 0
	heal_cooldown = 0
	heal_flash_frames = 0
	last_attack_kind = ""
	enraged = false
	recovery_frames = 0
	overcharge_frames = 0
	overcharge_total = 0
	overcharge_flash_frames = 0
	shots_fired = 0
	cadence_scale = 1.0
	_overcharge_applied = false
	_apply_role(spawn_index)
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


func _apply_role(spawn_index: int) -> void:
	damage_reduction = 0.0
	match role:
		ROLE_FAST:
			max_hp = maxi(1, int(ceil(float(max_hp) * 0.8)))
			hp = max_hp
			speed *= 1.45
			attack_speed *= 1.35
			damage = maxi(1, int(ceil(float(damage) * 0.75)))
			is_shooter = false
			is_kamikaze = true
		ROLE_TANK:
			max_hp = maxi(1, int(ceil(float(max_hp) * TANK_HP_SCALE)))
			hp = max_hp
			damage_reduction = TANK_ARMOR
			speed *= 0.65
			attack_speed *= 0.7
			damage = damage + maxi(1, int(ceil(float(damage) * 0.35)))
			is_shooter = false
			is_kamikaze = false
			delay = maxi(30, int(ceil(float(delay) * 1.15)))
		ROLE_RANGED:
			max_hp = maxi(1, int(ceil(float(max_hp) * 0.9)))
			hp = max_hp
			is_shooter = true
			is_kamikaze = false
			range = clampf(maxf(range, 120.0) + 30.0,
				RANGED_MIN_RANGE, RANGED_MAX_RANGE)
			speed *= 0.9
			damage = maxi(1, damage)
			delay = maxi(60, int(ceil(float(delay) * 1.1)))
		ROLE_SUPPORT:
			max_hp = maxi(1, int(ceil(float(max_hp) * 1.25)))
			hp = max_hp
			is_shooter = false
			is_kamikaze = false
			range = maxf(range, SUPPORT_STANDOFF + 90.0)
			speed *= 0.9
			damage = 0
			heal_cooldown = SUPPORT_INITIAL_COOLDOWN + (spawn_index % 90)


func is_telegraphing() -> bool:
	return not telegraph_kind.is_empty()


func is_exposed() -> bool:
	## Rapide en récupération après une ruée manquée : plus vulnérable.
	return role == ROLE_FAST and recovery_frames > 0


func take_damage(amount: int) -> int:
	var adjusted := amount
	if is_exposed() and adjusted > 0:
		adjusted = maxi(1, int(ceil(float(adjusted) * FAST_EXPOSED_DAMAGE_SCALE)))
	return super.take_damage(adjusted)


func apply_overcharge(frames: int) -> void:
	## Surcharge du soutien : +15 % vitesse et cadence pendant `frames`.
	if not alive() or frames <= 0:
		return
	if overcharge_frames <= 0:
		speed *= OVERCHARGE_SCALE
		attack_speed *= OVERCHARGE_SCALE
		cadence_scale *= OVERCHARGE_SCALE
		_overcharge_applied = true
	overcharge_frames = maxi(overcharge_frames, frames)
	overcharge_total = maxi(overcharge_total, frames)
	overcharge_flash_frames = OVERCHARGE_FLASH_FRAMES


func _tick_overcharge() -> void:
	if overcharge_flash_frames > 0:
		overcharge_flash_frames -= 1
	if overcharge_frames <= 0:
		return
	overcharge_frames -= 1
	if overcharge_frames == 0 and _overcharge_applied:
		speed /= OVERCHARGE_SCALE
		attack_speed /= OVERCHARGE_SCALE
		cadence_scale /= OVERCHARGE_SCALE
		overcharge_total = 0
		_overcharge_applied = false


func _cooldown_frames() -> int:
	## Délai réel entre deux attaques : `delay` divisé par la cadence courante
	## (fureur et surcharge accélèrent réellement la recharge).
	return maxi(1, int(ceil(float(delay) / maxf(0.01, cadence_scale))))


func _orbit_side() -> float:
	## Côté de contournement du tireur ; alterne après chaque tir.
	return 1.0 if ((spawn_frame + shots_fired) % 2) == 0 else -1.0


func _maybe_enrage(context: Dictionary) -> void:
	if enraged or role not in [ROLE_FAST, ROLE_TANK, ROLE_RANGED]:
		return
	if max_hp <= 0 or float(hp) / float(max_hp) > ENRAGE_THRESHOLD:
		return
	enraged = true
	speed *= ENRAGE_SPEED_SCALE
	attack_speed *= ENRAGE_ATTACK_SCALE
	cadence_scale *= ENRAGE_ATTACK_SCALE
	var callback: Callable = context.get("enraged", Callable())
	if callback.is_valid():
		callback.call(self)


func telegraph_progress() -> float:
	if telegraph_total <= 0:
		return 0.0
	return clampf(1.0 - float(telegraph_frames) / float(telegraph_total), 0.0, 1.0)


func update_logic(context: Dictionary) -> void:
	if not alive():
		return
	age += 1
	if damage_flash > 0.0:
		damage_flash = maxf(0.0, damage_flash - 0.1)
	_tick_overcharge()
	_maybe_enrage(context)
	if target != null and not target.is_targetable():
		target = null
	# Unit.update : le compteur de salve revient à zéro après le délai.
	if current_delay < -delay:
		current_delay = 0
	else:
		current_delay -= 1
	match role:
		ROLE_FAST:
			_update_fast_role(context)
			return
		ROLE_TANK:
			_update_tank_role(context)
			return
		ROLE_RANGED:
			_update_ranged_role(context)
			return
		ROLE_SUPPORT:
			_update_support_role(context)
			return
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
	_apply_steer(steer)
	if attack_state:
		velocity += _heading(rotation) * attack_speed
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
					velocity = _heading(rotation) * speed * 30.0
				current_delay = _cooldown_frames()
			velocity -= _heading(rotation) * speed
		else:
			_accelerate_forward()
	# Alien.updateLogic : y_Global > 520 est ramené à 520 pour garder
	# l'unité dans la zone de jeu visible.
	_advance_motion(context, 0.95)


func _update_fast_role(context: Dictionary) -> void:
	_update_melee_role(context, MELEE_CONFIG[ROLE_FAST])


func _update_tank_role(context: Dictionary) -> void:
	_update_melee_role(context, MELEE_CONFIG[ROLE_TANK])


func _update_melee_role(context: Dictionary, config: Dictionary) -> void:
	## Machine commune aux rôles rapide (ruée kamikaze) et résistant (coup lourd).
	if _advance_telegraph(context):
		return
	if recovery_frames > 0:
		# Ruée manquée : la récupération freine l'ennemi et l'expose.
		recovery_frames -= 1
		_advance_motion(context, 0.9)
		return
	_acquire_if_needed(context, 12)
	_steer_role(context, float(config["sway"]))
	if attack_state:
		dash_frames -= 1
		velocity += _heading(rotation) * attack_speed * 0.5
		if _try_contact(context, bool(config["kamikaze"])):
			return
		if dash_frames <= 0:
			attack_state = false
			velocity *= float(config["end_damp"])
			var recovery := int(config.get("recovery", 0))
			if recovery > 0:
				recovery_frames = recovery
		_advance_motion(context, float(config["run_damp"]))
		return
	if target != null:
		var distance := position.distance_to(target.position)
		var contact := attack_point + target.bounds
		var trigger := maxf(contact + float(config["trigger_gap"]),
			float(config["min_trigger"]))
		if distance <= trigger:
			if current_delay <= 0:
				var base_range := trigger if bool(config["range_from_trigger"]) else contact
				_begin_targeted_telegraph(str(config["kind"]),
					int(config["frames"]), target,
					base_range + float(config["range_extra"]), context)
				_advance_motion(context, float(config["hold_damp"]))
				return
			velocity *= float(config["chase_damp"])
		else:
			_accelerate_forward()
			var sidestep := float(config.get("sidestep", 0.0))
			if sidestep > 0.0:
				var side := 1.0 if (spawn_frame % 2) == 0 else -1.0
				velocity += _heading(rotation + side * PI * 0.5) * speed * sidestep * (0.65 + 0.35 * sin(float(age) * 0.21))
	else:
		_accelerate_forward()
	_advance_motion(context, 0.95)


func _update_ranged_role(context: Dictionary) -> void:
	if _advance_telegraph(context):
		return
	_acquire_if_needed(context, 8)
	var steer := 0.0
	if target != null:
		var distance := position.distance_to(target.position)
		var aim := _angle_to(target.position)
		steer = rotation_to(target.position)
		var keep_min := maxf(80.0, range * 0.55)
		var side := _orbit_side()
		velocity += _orbit_move(distance, aim, range + target.bounds,
			keep_min, side, 0.45)
		if distance <= maxf(range, target.bounds) + 24.0 and current_delay <= 0:
			_begin_targeted_telegraph("shot", RANGED_TELEGRAPH_FRAMES,
				target, RANGED_LINE_LENGTH, context)
			_advance_motion(context, 0.55)
			return
	else:
		var global_target: Vector2 = context.get("global_target", position)
		steer = rotation_to(global_target + order)
		velocity += _heading(rotation) * speed
	if not attack_state:
		steer += sin(phase) * wave_power * 0.3
	phase += wave_frequency
	if phase > TAU:
		if target == null:
			_find_role_target(context)
		phase -= TAU
	_apply_steer(steer)
	_advance_motion(context, 0.95)


func _update_support_role(context: Dictionary) -> void:
	if heal_flash_frames > 0:
		heal_flash_frames -= 1
	if _advance_telegraph(context):
		return
	_acquire_if_needed(context, 12)
	var steer := 0.0
	if target != null:
		var distance := position.distance_to(target.position)
		var aim := _angle_to(target.position)
		steer = rotation_to(target.position)
		var side := -1.0 if (spawn_frame % 2) == 0 else 1.0
		velocity += _orbit_move(distance, aim, SUPPORT_STANDOFF + 30.0,
			SUPPORT_STANDOFF - 40.0, side, 0.35)
	else:
		var global_target: Vector2 = context.get("global_target", position)
		steer = rotation_to(global_target + order)
		velocity += _heading(rotation) * speed * 0.6
	steer += sin(phase) * wave_power * 0.25
	phase += wave_frequency
	if phase > TAU:
		if target == null:
			_find_closest_target(context)
		phase -= TAU
	_apply_steer(steer)
	if heal_cooldown > 0:
		heal_cooldown -= 1
	elif _has_wounded_ally(context):
		_begin_telegraph("heal", SUPPORT_TELEGRAPH_FRAMES, rotation, null,
			SUPPORT_RADIUS, context)
		_advance_motion(context, 0.4)
		return
	else:
		heal_cooldown = 30
	_advance_motion(context, 0.95)


func _advance_telegraph(context: Dictionary) -> bool:
	if telegraph_kind.is_empty():
		return false
	if telegraph_kind != "heal":
		if telegraph_target == null or not telegraph_target.is_targetable():
			_clear_telegraph()
			attack_state = false
			dash_frames = 0
			current_delay = maxi(current_delay, 20)
			velocity *= 0.5
			return true
	telegraph_frames -= 1
	if telegraph_kind != "heal":
		rotation = telegraph_angle
		rotation_speed = 0.0
	if telegraph_frames > 0:
		_advance_motion(context, 0.78)
		return true
	var finished_kind := telegraph_kind
	var angle := telegraph_angle
	var target_ref := telegraph_target
	var range_value := telegraph_range
	_clear_telegraph()
	match finished_kind:
		"dash":
			_release_dash(angle)
		"slam":
			_release_slam(angle)
		"shot":
			_release_shot(context, angle, target_ref)
		"heal":
			_release_heal(context, range_value)
	_advance_motion(context, 0.9)
	return true


func _begin_targeted_telegraph(kind: String, frames: int,
		target_ref: ShipModuleTarget, range_value: float,
		context: Dictionary) -> void:
	_begin_telegraph(kind, frames, _angle_to(target_ref.position), target_ref,
		range_value, context)


func _begin_telegraph(kind: String, frames: int, angle: float,
		target_ref: ShipModuleTarget, range_value: float,
		context: Dictionary) -> void:
	telegraph_kind = kind
	telegraph_total = frames
	telegraph_frames = frames
	telegraph_angle = angle
	telegraph_target = target_ref
	telegraph_target_position = target_ref.position if target_ref != null else position
	telegraph_range = range_value
	attack_state = false
	dash_frames = 0
	if kind != "heal":
		rotation = angle
		rotation_speed = 0.0
	var callback: Callable = context.get("telegraph", Callable())
	if callback.is_valid():
		callback.call(self, kind)


func _release_dash(angle: float) -> void:
	rotation = angle
	rotation_speed = 0.0
	attack_state = true
	dash_frames = FAST_DASH_FRAMES
	velocity = Vector2(cos(angle), sin(angle)) * maxf(speed * 42.0, 10.0)
	current_delay = _cooldown_frames()
	visual_frame = 1
	last_attack_kind = "dash"


func _release_slam(angle: float) -> void:
	rotation = angle
	rotation_speed = 0.0
	attack_state = true
	dash_frames = TANK_DASH_FRAMES
	velocity = Vector2(cos(angle), sin(angle)) * maxf(speed * 42.0, 4.2)
	# La recharge commence dès le coup lourd, qu'il touche ou non.
	current_delay = _cooldown_frames()
	visual_frame = 1
	last_attack_kind = "slam"


func _release_shot(context: Dictionary, angle: float,
		target_ref: ShipModuleTarget) -> void:
	rotation = angle
	rotation_speed = 0.0
	if target_ref == null or not target_ref.is_targetable():
		current_delay = maxi(20, int(_cooldown_frames() / 4.0))
		return
	var shoot: Callable = context.get("shoot", Callable())
	if shoot.is_valid():
		var origin := position + Vector2(cos(angle), sin(angle)) * attack_point
		shoot.call(self, origin, angle, damage, target_ref)
	shots_fired += 1
	current_delay = _cooldown_frames()
	visual_frame = 1
	last_attack_kind = "shot"


func _release_heal(context: Dictionary, radius: float) -> void:
	var callback: Callable = context.get("heal_pulse", Callable())
	var healed := 0
	if callback.is_valid():
		var result: Variant = callback.call(self, radius, SUPPORT_HEAL_RATIO)
		if typeof(result) == TYPE_INT or typeof(result) == TYPE_FLOAT:
			healed = int(result)
	heal_flash_frames = SUPPORT_FLASH_FRAMES if healed > 0 else 0
	heal_cooldown = SUPPORT_COOLDOWN if healed > 0 else 45
	visual_frame = 1
	last_attack_kind = "heal" if healed > 0 else ""


func _steer_role(context: Dictionary, sway_scale: float) -> void:
	var steer := 0.0
	if target != null:
		steer = rotation_to(target.position)
	else:
		var global_target: Vector2 = context.get("global_target", position)
		steer = rotation_to(global_target + order)
	if not attack_state:
		steer += sin(phase) * wave_power * sway_scale
	phase += wave_frequency
	if phase > TAU:
		if target == null:
			_find_closest_target(context)
		phase -= TAU
	_apply_steer(steer)


func _apply_steer(steer: float) -> void:
	rotation_speed += steer / 80.0
	rotation_speed *= 0.9
	rotation += rotation_speed


func _orbit_move(distance: float, aim: float, far_distance: float,
		near_distance: float, side: float, tangent_scale: float) -> Vector2:
	## Déplacement d'approche, de fuite ou de contournement autour de la cible.
	if distance > far_distance:
		return _heading(aim) * speed
	if distance < near_distance:
		return _heading(aim + PI) * speed * 0.9
	return _heading(aim + side * PI * 0.5) * speed * tangent_scale


func _acquire_if_needed(context: Dictionary, interval: int) -> void:
	if target == null and age % maxi(1, interval) == 1:
		_find_role_target(context)


func _find_role_target(context: Dictionary) -> void:
	## Le tireur à distance préfère la cible la plus éloignée encore à portée
	## (ligne arrière) ; les autres rôles gardent la plus proche.
	if role != ROLE_RANGED:
		_find_closest_target(context)
		return
	var candidates: Array = context.get("module_targets", [])
	var best_distance := -1.0
	var best: ShipModuleTarget = null
	for value in candidates:
		var candidate := value as ShipModuleTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := position.distance_to(candidate.position) - candidate.bounds
		if distance <= range and distance > best_distance:
			best_distance = distance
			best = candidate
	if best != null:
		target = best
	else:
		_find_closest_target(context)


func _accelerate_forward() -> void:
	velocity += _heading(rotation) * speed


func _heading(angle: float) -> Vector2:
	return Vector2(cos(angle), sin(angle))


func _advance_motion(context: Dictionary, damp: float = 1.0) -> void:
	velocity *= damp
	position += velocity
	_clamp_bottom(context)


func _try_contact(context: Dictionary, kamikaze_hit: bool) -> bool:
	if target == null or not target.is_targetable():
		return false
	if position.distance_to(target.position) > attack_point + target.bounds:
		return false
	var damage_module: Callable = context.get("damage_module", Callable())
	if damage_module.is_valid():
		damage_module.call(target, damage, velocity)
	var effect: Callable = context.get("melee_effect", Callable())
	if effect.is_valid():
		effect.call(position, rotation, damage)
	if kamikaze_hit:
		velocity = -velocity
		take_damage(hp)
	else:
		attack_state = false
		dash_frames = 0
		velocity = -velocity * 0.5
		current_delay = _cooldown_frames()
		visual_frame = 1
	return true


func _has_wounded_ally(context: Dictionary) -> bool:
	var allies: Array = context.get("allies", [])
	for value in allies:
		var other := value as EnemyAlien
		if other == null or not other.alive() or other.hp >= other.max_hp:
			continue
		if other.position.distance_to(position) <= SUPPORT_RADIUS:
			return true
	return false


func _angle_to(point: Vector2) -> float:
	return atan2(point.y - position.y, point.x - position.x)


func _clear_telegraph() -> void:
	telegraph_kind = ""
	telegraph_frames = 0
	telegraph_total = 0
	telegraph_target = null
	telegraph_range = 0.0


func _reset_telegraph() -> void:
	_clear_telegraph()
	telegraph_angle = 0.0
	telegraph_target_position = Vector2.ZERO


func _clamp_bottom(context: Dictionary) -> void:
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
	result["telegraphKind"] = telegraph_kind
	result["telegraphFrames"] = telegraph_frames
	result["telegraphTotal"] = telegraph_total
	result["telegraphProgress"] = telegraph_progress()
	result["attackKind"] = last_attack_kind
	result["enraged"] = enraged
	result["recoveryFrames"] = recovery_frames
	result["exposed"] = is_exposed()
	result["overchargeFrames"] = overcharge_frames
	result["overchargeTotal"] = overcharge_total
	result["cadenceScale"] = cadence_scale
	result["shotsFired"] = shots_fired
	return result
