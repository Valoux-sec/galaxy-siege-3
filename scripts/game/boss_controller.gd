class_name BossController
extends RefCounted
## Base alien complète : cœur, œufs, tourelles, blocs, bras et rayons.
##
## États réellement présents dans l'AS3 :
##   0 dormante (`AlienHeart.started == 0`) ;
##   `started == 1` est l'état de ciblage / attente du verrou d'écran, replié
##   ici dans la phase 0 pour conserver le comportement observé ;
##   2 active (`started == 2`) ;
##   3 destruction (`AlienHeart.onDie`).
## Il n'existe pas de phase « enragée » inventée : la cadence du cœur dépend
## seulement de `currentHP / HP` via `beamFrequ = ratio² * 200 + 10`.
##
## Les faisceaux, rayons et bras reprennent les classes AlienBeamer,
## AlienBaseRay et AlieBaseTaker. Leurs trajectoires exactes viennent des
## timelines d'objets (non exécutées par Godot) : elles sont reconstruites avec
## les mêmes durées, portées et dégâts, avec une amplitude documentée.

var config: EnemyLevelConfig = null
var heart: ObjectiveTarget = null
var parts: Array = []
var side_parts: Array = []
var plan: Dictionary = {}
var phase := 0
var started := 0
var defeated := false
var camera_locked := false
var heart_pulse := 1.0
var beam_frequency := 1000000000.0
var heart_delay := 0
var beam_phase := 0
var parts_frame2 := 0
var last_heart_hp := 25

var beams: Array = []
var rays: Array = []
var taker: Dictionary = {}
var rng: AS3Random = null
var events: Array = []
var attack_events: Array = []
var audio_events: Array = []
var explosions: Array = []
var damage_callback: Callable
var shoot_callback: Callable
var module_targets: Array = []
## Champs de force 20/40 lus dans le contexte : ils arrêtent aussi les
## rayons de la base, comme les projectiles.
var shield_fields: Array = []
var level_number := 0
## Rotation monde du vaisseau pour `target.r_Global` (AlieBaseTaker).
var ship_rotation := 0.0


func setup(config_value: EnemyLevelConfig, heart_target: ObjectiveTarget) -> void:
	config = config_value
	heart = heart_target
	plan = config.boss.duplicate(true)
	level_number = config.level_number
	parts.clear()
	side_parts = (plan.get("sideParts", []) as Array).duplicate(true)
	phase = 0
	started = 0
	defeated = false
	camera_locked = false
	heart_pulse = 1.0
	beam_frequency = 1000000000.0
	heart_delay = 0
	beam_phase = 0
	parts_frame2 = 0
	last_heart_hp = heart.hp
	beams.clear()
	rays.clear()
	taker = {}
	events.clear()
	attack_events.clear()
	audio_events.clear()
	explosions.clear()
	rng = AS3Random.new(int(config.seed_value) + 911)
	for value in plan.get("parts", []):
		var entry := value as Dictionary
		var profile := config.database.get_profile(str(entry.get("profile", "")))
		if profile.is_empty():
			continue
		var part := BossPart.new()
		var offset := Vector2(float(entry.get("offset", [0, 0])[0]),
			float(entry.get("offset", [0, 0])[1]))
		part.setup_part(profile, heart.position + offset, level_number)
		part.offset = offset
		part.max_hp = int(entry.get("hp", part.max_hp))
		part.hp = part.max_hp
		parts.append(part)


func update(frame: int, context: Dictionary) -> void:
	audio_events.clear()
	module_targets = context.get("module_targets", [])
	shield_fields = context.get("shields", [])
	damage_callback = context.get("damage_module", Callable())
	shoot_callback = context.get("shoot", Callable())
	if heart == null:
		return
	if heart.hp <= 0 and not defeated:
		_defeat()
		return
	if defeated:
		_update_heart_pulse()
		return
	# AlienHeart.damageIt ignore les dégâts tant que started != 2. On garde
	# `activated` (détection) mais la cible reste inactive pendant le verrou
	# d'écran de la vague en cours, comme `lockScreenCounter`.
	if not heart.activated:
		heart.active = false
		return
	if phase == 0:
		heart.active = false
		if int(context.get("screen_lock", 0)) <= 0:
			activate(frame)
		return
	if phase != 2:
		return
	if heart.hp < last_heart_hp:
		# AlienBaseItem.frame2forAll() : les parties clignotent 30 frames.
		parts_frame2 = 30
	last_heart_hp = heart.hp
	if parts_frame2 > 0:
		parts_frame2 -= 1
	# `AlienHeart.damageIt` recalcule la fréquence à chaque impact.
	var ratio := heartbeat_ratio()
	beam_frequency = ratio * ratio * 200.0 + 10.0
	_update_heart_pulse()
	ship_rotation = float(context.get("ship_rotation", 0.0))
	_update_parts(frame, context)
	_update_beams(frame)
	_update_rays(frame)
	_update_taker(frame)


func activate(frame: int) -> void:
	if phase != 0 or heart == null:
		return
	phase = 2
	started = 2
	camera_locked = true
	heart.active = true
	for part in parts:
		var value := part as BossPart
		if value == null:
			continue
		# AlienHeart.init(true) réinitialise les parties ; StaticUnit.init tire
		# currentDelay = Math.random() * delay. On utilise le RNG du boss pour
		# conserver un scénario reproductible.
		value.activate()
		value.current_attack_delay = int(rng.rnd() * float(maxi(1, value.delay)))
	_build_hazards()
	events.append({
		"type": "boss_activated", "frame": frame,
		"parts": parts.size(), "interior": plan.get("interior", ""),
	})
	attack_events.append({"type": "boss_activated", "frame": frame})
	audio_events.append({"id": _activate_sound_id(), "volume": 1.0})


func heartbeat_ratio() -> float:
	if heart == null:
		return 0.0
	return clampf(float(heart.hp) / float(maxi(1, heart.max_hp)), 0.0, 1.0)


func _beam_sound_id() -> int:
	## Identifiant sonore déterministe via rng (remplace 29 + randi() % 3).
	var roll := maxi(0, rng.g() % 3)
	return (29 + roll) as int


func _activate_sound_id() -> int:
	## Identifiant sonore déterministe via rng (remplace 52 + randi() % 3).
	var roll := maxi(0, rng.g() % 3)
	return (52 + roll) as int


func _update_heart_pulse() -> void:
	# AlienHeart.updateLogic : impulsion de 8 frames quand delay atteint
	# beamFrequ, puis retour progressif vers scale 1.
	if heart == null:
		return
	if heart.hp > 0:
		heart_delay += 1
		if float(heart_delay) >= beam_frequency:
			heart_delay = 0
			beam_phase = 8
		var scale_speed := 0.0
		if beam_phase > 0:
			beam_phase -= 1
			scale_speed = (0.76 - heart_pulse) / 5.0
			if (beam_phase & 2) != 0:
				heart_pulse += 0.03
		else:
			scale_speed = (1.0 - heart_pulse) / 10.0
		scale_speed *= 0.9
		heart_pulse += scale_speed


func _update_parts(frame: int, context: Dictionary) -> void:
	for value in parts:
		var part := value as BossPart
		if part == null or not part.is_targetable():
			continue
		part.age += 1
		part.tick_visual()
		if part.role == "boss_egg":
			if part.tick_attack():
				var population := int(context.get("population", 0))
				if population < 120:
					var spawn_small: Callable = context.get("spawn_small", Callable())
					if spawn_small.is_valid():
						spawn_small.call(part.position, part.rotation)
						part.attack_count += 1
						attack_events.append({
							"type": "egg_spawn", "frame": frame,
							"part": part.profile_id, "position": [part.position.x, part.position.y]})
				part.reset_attack_delay(rng)
				part.visual_frame = 1
		elif part.role == "boss_shooter":
			if part.tick_attack():
				var target := _closest_module(part.position, 1000.0)
				if target != null and shoot_callback.is_valid():
					var origin := part.position + Vector2(cos(part.rotation), sin(part.rotation)) * 18.0
					shoot_callback.call(self, origin, part.rotation, int(config.boss.get("damage", 1)), target)
					part.attack_count += 1
					attack_events.append({
						"type": "lair_shot", "frame": frame,
						"part": part.profile_id, "target": target.module_id})
				part.reset_attack_delay(rng)
				part.visual_frame = 1
		if part.profile_id == "lair_egg" and part.visual_frame == 1:
			part.visual_frame = 0


func _build_hazards() -> void:
	beams.clear()
	rays.clear()
	taker = {}
	var heart_position := heart.position
	var beam_count := int(plan.get("beamCount", 0))
	for index in range(beam_count):
		var base := -PI + (float(index) + 1.0) * TAU / float(beam_count + 2)
		beams.append({
			"mount": heart_position + Vector2(cos(base) * 35.0, sin(base) * 35.0 - 10.0),
			"angle": base,
			"baseAngle": base,
			"sweep": 0.5 + 0.1 * float(index % 3),
			"phase": float(index) * 0.7,
			"speed": 0.012 + 0.003 * float(index % 2),
			"length": 290.0,
			"damageDelay": 0,
		})
	var ray_count := int(plan.get("rayCount", 0))
	for index in range(ray_count):
		var left := index % 2 == 0
		rays.append({
			"start": heart_position + Vector2(-105.0 if left else 105.0, 40.0),
			"angle": PI / 2.0,
			"timer": 30,
			"firing": false,
			"damageDelay": 0,
			"soundDelay": 16,
			"length": 440.0,
			"dark": false,
		})
	if bool(plan.get("taker", false)):
		# AlieBaseTaker : la pince oscille autour de la bouche de la base
		# (phaseX/phaseY), puis poursuit sa cible avec l'inertie d'origine
		# (xSpeed += (cible - x) / 40 ; xSpeed *= 0.8).
							taker = {
			"state": "idle", "timer": 70 + int(rng.g() % 80),
			"target": null, "progress": 0.0,
			# AlieBaseTaker : la pince démarre à (0,0) et le lien s'ancre à
			# (0,-40) dans le repère de la base.
			"origin": heart_position + Vector2(0, -40),
			"position": heart_position,
			"velocity": Vector2.ZERO,
			"rotation": 0.0, "frame": 0,
			"phaseX": rng.rnd() * TAU, "phaseY": rng.rnd() * TAU,
		}


func _update_beams(frame: int) -> void:
	for value in beams:
		var beam := value as Dictionary
		beam["phase"] = float(beam["phase"]) + float(beam["speed"])
		beam["angle"] = float(beam["baseAngle"]) \
			+ sin(float(beam["phase"])) * float(beam["sweep"]) * 0.5
		var mount: Vector2 = beam["mount"]
		var endpoint := mount + Vector2(cos(float(beam["angle"])),
			sin(float(beam["angle"]))) * float(beam["length"])
		var blocker := _shield_blocking(mount, endpoint)
		beam["end"] = blocker.get("point", endpoint)
		if int(beam["damageDelay"]) > 0:
			beam["damageDelay"] = int(beam["damageDelay"]) - 1
			continue
		if not blocker.is_empty():
			# Le champ arrête le faisceau : le bouclier encaisse, et l'arc au
			# contact regarde la monture du faisceau.
			var amount := 1 + int(float(level_number) / 3.0)
			if _hit_shield(mount, blocker, amount, frame, "beam_hit"):
				# maxi(0, ...) : au-delà du niveau 20 la formule AS3 devient
				# négative, et un délai négatif ignorait toute recharge.
				beam["damageDelay"] = maxi(0, mini(4, 20 - level_number))
				var hit_volume := minf(1.0, 0.3 + float(amount) / 7.0)
				audio_events.append({
					"id": _beam_sound_id(),
					"volume": hit_volume,
				})
			continue
		var target := _closest_module(endpoint, 30.0)
		if target != null and damage_callback.is_valid():
			# AlienBeamer.damage += level / 3 ; délai après impact
			# max(0, min(4, 20 - niveau)), soit 4 dès le niveau 1.
			var amount := 1 + int(float(level_number) / 3.0)
			damage_callback.call(target, amount, Vector2.ZERO)
			beam["damageDelay"] = maxi(0, mini(4, 20 - level_number))
			attack_events.append({
				"type": "beam_hit", "frame": frame, "target": target.module_id})
			var hit_volume := minf(1.0, 0.3 + float(amount) / 7.0)
			audio_events.append({"id": _beam_sound_id(),
				"volume": hit_volume})


func _update_rays(frame: int) -> void:
	for value in rays:
		var ray := value as Dictionary
		ray["timer"] = int(ray["timer"]) - 1
		if int(ray["timer"]) <= 0:
			if bool(ray["firing"]):
				ray["firing"] = false
				ray["timer"] = maxi(60, 240 - level_number * 5)
			else:
				ray["firing"] = true
				ray["timer"] = 200
		if not bool(ray["firing"]):
			ray["soundDelay"] = 16
			continue
		ray["soundDelay"] = int(ray.get("soundDelay", 16)) - 1
		if int(ray["soundDelay"]) <= 0:
			ray["soundDelay"] = 16
			audio_events.append({"id": 28, "volume": 0.6})
		var start: Vector2 = ray["start"]
		var endpoint := start + Vector2(cos(float(ray["angle"])),
			sin(float(ray["angle"]))) * float(ray["length"])
		var blocker := _shield_blocking(start, endpoint)
		ray["end"] = blocker.get("point", endpoint)
		ray["damageDelay"] = int(ray["damageDelay"]) - 1
		if int(ray["damageDelay"]) > 0:
			continue
		if not blocker.is_empty():
			# Le champ arrête le rayon : le bouclier encaisse, et l'arc au
			# contact regarde le départ du rayon.
			var amount := 1 + int(level_number / 5.0)
			if _hit_shield(start, blocker, amount, frame, "ray_hit"):
				ray["damageDelay"] = 16
			continue
		var target := _closest_to_segment(start, endpoint, 25.0)
		if target != null and damage_callback.is_valid():
			var amount := 1 + int(level_number / 5.0)
			damage_callback.call(target, amount,
				Vector2(cos(float(ray["angle"])), sin(float(ray["angle"]))) * amount)
			ray["damageDelay"] = 16
			attack_events.append({
				"type": "ray_hit", "frame": frame, "target": target.module_id})


func _shield_blocking(start: Vector2, end: Vector2) -> Dictionary:
	## Champ de force des boucliers 20/40 : un rayon de la base qui entre
	## dans le rond est arrêté sur le cercle et c'est le bouclier qui
	## encaisse, pas le module situé derrière.
	return CollisionSystem.field_entry(start, end, shield_fields)


func _hit_shield(start: Vector2, blocker: Dictionary, amount: int, frame: int,
		kind: String) -> bool:
	## Fait encaisser le bouclier à la place du module. `impulse` suit
	## l'attaquant vers le module (comme `_damage_module_target`) :
	## `create_shield_hit` en tire la direction module -> attaquant et pose
	## l'arc au contact de ce côté. Retourne faux si le champ n'est plus
	## ciblable.
	var field := blocker["target"] as CombatTarget
	if field == null or not damage_callback.is_valid():
		return false
	damage_callback.call(field, amount, field.position - start)
	attack_events.append({"type": kind, "frame": frame, "target": field.id})
	return true


func _update_taker(frame: int) -> void:
	if taker.is_empty():
		return
	var state := str(taker.get("state", "idle"))
	var position := taker.get("position", heart.position) as Vector2
	var desired := position
	if state == "idle":
		taker["timer"] = int(taker["timer"]) - 1
		if int(taker["timer"]) <= 0:
			var target := _closest_module(heart.position, 2000.0)
			if target == null:
				taker["timer"] = 90
			else:
				taker["target"] = target
				taker["state"] = "approach"
				taker["progress"] = 0.0
				attack_events.append({
					"type": "taker_lock", "frame": frame, "target": target.module_id})
		# AlieBaseTaker.phase 0 : la pince ondule devant la bouche.
		var phase_x := wrapf(float(taker.get("phaseX", 0.0)) + 0.04, 0.0, TAU)
		var phase_y := wrapf(float(taker.get("phaseY", 0.0)) + 0.026, 0.0, TAU)
		taker["phaseX"] = phase_x
		taker["phaseY"] = phase_y
		taker["rotation"] = sin(phase_x) / 4.0
		desired = heart.position + Vector2(sin(phase_x) * 50.0,
			40.0 + sin(phase_y) * 20.0)
	elif state == "approach":
		var target := taker.get("target") as ShipModuleTarget
		if target == null or not target.is_targetable():
			taker["state"] = "idle"
			taker["timer"] = 90
			return
		desired = target.position
		if absf(position.x - target.position.x) < 14.0 \
				and absf(position.y - target.position.y) < 14.0:
			# AlieBaseTaker.phase 1 : accroche à moins de 14 px, delay=130.
			taker["state"] = "drag"
			taker["timer"] = 130
			taker["position"] = target.position
			taker["velocity"] = Vector2.ZERO
			taker["rotation"] = ship_rotation + PI / 2.0
			taker["frame"] = 1
			attack_events.append({"type": "taker_grabbed", "frame": frame,
				"target": target.module_id})
			audio_events.append({"id": 35, "volume": 0.9})
			return
	elif state == "drag":
		var target := taker.get("target") as ShipModuleTarget
		if target == null or not target.is_targetable():
			taker["state"] = "idle"
			taker["timer"] = 90
			return
		# La pince reste collée au module saisi et s'oriente avec le vaisseau.
		taker["position"] = target.position
		taker["velocity"] = Vector2.ZERO
		taker["rotation"] = ship_rotation + PI / 2.0
		taker["timer"] = int(taker["timer"]) - 1
		if int(taker["timer"]) == 20:
			# AlieBaseTaker : le module est détruit à delay 20.
			var module := target.module
			if module != null and damage_callback.is_valid():
				damage_callback.call(target, module.hp, Vector2.ZERO)
			attack_events.append({
				"type": "taker_destroyed", "frame": frame,
				"target": target.module_id})
			# `delay` conserve sa valeur (20) en phase 3 : la retraite dure les
			# 19 frames restantes, pas 70.
			taker["state"] = "retreat"
			taker["timer"] = 20
			taker["velocity"] = Vector2(0, -20)
			taker["position"] = target.position
		return
	elif state == "retreat":
		taker["timer"] = int(taker["timer"]) - 1
		desired = heart.position + Vector2(0, 50)
		if int(taker["timer"]) <= 0:
			taker["state"] = "idle"
			taker["timer"] = maxi(70, 300 - level_number * 12)
			taker["target"] = null
			taker["frame"] = 0
	# Intégration inertielle d'AlieBaseTaker, appliquée à toutes les phases
	# sauf la saisie (qui colle la pince au module).
	var velocity := taker.get("velocity", Vector2.ZERO) as Vector2
	velocity += (desired - position) / 40.0
	velocity *= 0.8
	taker["velocity"] = velocity
	taker["position"] = position + velocity


static func link_metrics(anchor: Vector2, arm: Vector2) -> Dictionary:
	## AlieBaseTaker.linkPonts : le lien est centré entre la bouche et la
	## pince, étiré sur la longueur, et aminci quand il s'allonge.
	var delta := arm - anchor
	var scale_x := delta.length() / 118.0
	return {
		"position": (anchor + arm) * 0.5,
		"rotation": delta.angle() if delta.length() > 0.001 else 0.0,
		"scale": Vector2(scale_x, 1.0 / (0.1 + scale_x)),
	}


func _closest_module(from: Vector2, radius: float) -> ShipModuleTarget:
	var best: ShipModuleTarget = null
	var best_distance := radius
	for value in module_targets:
		var target := value as ShipModuleTarget
		if target == null or not target.is_targetable():
			continue
		var distance := from.distance_to(target.position) - target.bounds
		if distance < best_distance:
			best_distance = distance
			best = target
	return best


func _closest_to_segment(start: Vector2, end: Vector2, radius: float) -> ShipModuleTarget:
	var best: ShipModuleTarget = null
	var best_distance := radius
	for value in module_targets:
		var target := value as ShipModuleTarget
		if target == null or not target.is_targetable():
			continue
		var distance := _point_segment_distance(target.position, start, end)
		if distance < best_distance:
			best_distance = distance
			best = target
	return best


func _point_segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.001:
		return point.distance_to(start)
	var t := clampf((point - start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(start + segment * t)


func _defeat() -> void:
	if defeated:
		return
	defeated = true
	phase = 3
	camera_locked = true
	beams.clear()
	rays.clear()
	taker = {}
	for value in parts:
		var part := value as BossPart
		if part == null:
			continue
		part.take_damage(part.hp)
		part.awake = false
		part.active = false
	for index in range(7):
		var angle := TAU * float(index) / 7.0
		explosions.append({
			"position": heart.position + Vector2(cos(angle), sin(angle)) * 8.0,
			"velocity": Vector2(cos(angle), sin(angle)) * 8.0,
			"angle": angle,
		})
	events.append({
		"type": "boss_destroyed", "parts": parts.size(),
		"position": [heart.position.x, heart.position.y],
	})
	attack_events.append({"type": "boss_destroyed", "frame": -1})
	audio_events.append({"id": 51, "volume": 1.0})


func active_part_count() -> int:
	var count := 0
	for value in parts:
		var part := value as BossPart
		if part != null and part.is_targetable():
			count += 1
	return count


func camera_target() -> Dictionary:
	if heart == null or not camera_locked:
		return {"locked": false, "target": Vector2.ZERO}
	# AlienHeart.posY = -200 : le cœur est cadré à 375,40.
	return {"locked": true, "target": heart.position - Vector2(375, 40)}


func phase_name() -> String:
	match phase:
		0:
			return "dormant"
		1:
			return "awakening"
		2:
			return "active"
		3:
			return "destroyed"
	return "unknown"


func summary() -> Dictionary:
	var part_data: Array = []
	for value in parts:
		part_data.append((value as BossPart).to_dict())
	return {
		"phase": phase_name(),
		"started": started,
		"defeated": defeated,
		"heart": heart.to_dict() if heart != null else {},
		"parts": part_data,
		"partCount": parts.size(),
		"activeParts": active_part_count(),
		"beams": beams.size(),
		"rays": rays.size(),
		"taker": taker.duplicate(true),
		"plan": plan.duplicate(true),
		"beamFrequency": beam_frequency,
		"heartPulse": heart_pulse,
		"heartDelay": heart_delay,
		"beamPhase": beam_phase,
		"partsFrame2": parts_frame2,
		"events": events.duplicate(true),
		"attackEvents": attack_events.duplicate(true),
	}
