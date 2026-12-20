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
## La cadence du cœur d'origine dépend de `currentHP / HP` via
## `beamFrequ = ratio² * 200 + 10`. La phase 3 ajoute, par-dessus les états
## AS3 ci-dessus, trois paliers de combat (`combat_stage`) : assaut (> 66 %),
## pression (≤ 66 %), dernier souffle (≤ 33 %). Chaque palier lance des
## attaques de zone télégraphiées, puis ouvre une fenêtre de vulnérabilité où
## faisceaux, parties, rayons et bras sont suspendus et le cœur subit des
## dégâts accrus. La récompense de boss gagne un palier par phase franchie.
## Les seuils, télégraphes et bonus sont dans `EnemyLevelConfig.BOSS_STAGES`.
##
## Les faisceaux, rayons et bras reprennent les classes AlienBeamer,
## AlienBaseRay et AlieBaseTaker. Leurs trajectoires exactes viennent des
## timelines d'objets (non exécutées par Godot) : elles sont reconstruites avec
## les mêmes durées, portées et dégâts, avec une amplitude documentée.

## Émetteurs mobiles (AlienBeamer) : les bras oscillent lentement autour de
## leur angle de repos, comme les timelines lair_i_p2/p/p3/p4/p5 (période
## de 177 ou 199 frames selon l'index), au lieu de tourner en continu. Ils
## forment un éventail bas autour de la verticale : ±(0,4 + 0,24 × rang).
const BEAM_ORBIT_RADIUS := 70.0
const BEAM_SWAY_BASE := 0.4
const BEAM_SWAY_ROW_STEP := 0.24
const BEAM_SWAY_MIN := 0.5
const BEAM_SWAY_STEP := 0.08
const BEAM_SWAY_PERIOD := 177.0
const BEAM_SWAY_PERIOD_STEP := 22.0
const BEAM_LENGTH := 290.0
## Le faisceau blessé est le segment visible `mount -> end` : marge de 6 px
## autour du disque de cible du module pour coller au dessin.
const BEAM_HIT_PADDING := 6.0
## Recharge entre deux impacts d'un même faisceau : 36 frames (0,6 s).
## Un faisceau ne blesse qu'un module à la fois et ne mitraille pas : le
## joueur garde le temps de sortir du laser.
const BEAM_HIT_COOLDOWN := 36
## Délai avant la première attaque de zone d'un boss fraîchement activé.
const STRIKE_INITIAL_DELAY := 180
## Délai raccourci après un changement de palier pour annoncer le nouveau kit.
const STAGE_CHANGE_STRIKE_DELAY := 60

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
## Palier de combat 1..3 (indépendant de `phase` : 0 dormant, 2 actif, 3
## détruit) et fenêtre de vulnérabilité courante.
var combat_stage := 1
var stage_reached := 1
var vulnerability_frames := 0
var vulnerability_total := 0
var vulnerability_bonus := 0.0
var strikes: Array = []
var strike_cooldown := STRIKE_INITIAL_DELAY
var strike_sequence := 0
var reward_claimed := false

var beams: Array = []
## Dernier impact de faisceau par cible (module ou bouclier) : comme le
## `tint` d'AlienBeamer, une cible touchée ne peut plus l'être par un autre
## faisceau pendant la recharge. Plusieurs lasers superposés ne cumulent
## donc pas leurs dégâts sur la même frame.
var beam_target_cooldowns: Dictionary = {}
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
var ship_position := Vector2.ZERO
var drag_callback: Callable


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
	combat_stage = 1
	stage_reached = 1
	vulnerability_frames = 0
	vulnerability_total = 0
	vulnerability_bonus = 0.0
	strikes.clear()
	strike_cooldown = STRIKE_INITIAL_DELAY
	strike_sequence = 0
	reward_claimed = false
	heart.damage_taken_scale = 1.0
	beams.clear()
	beam_target_cooldowns.clear()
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
		if absf(float(config.boss_hp_scale) - 1.0) > 0.001:
			part.max_hp = maxi(1, int(ceil(float(part.max_hp) * float(config.boss_hp_scale))))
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
	ship_position = context.get("ship_position", Vector2.ZERO)
	drag_callback = context.get("drag_ship", Callable())
	_update_stage(frame, ratio)
	_update_vulnerability(frame)
	_update_strikes(frame)
	if is_vulnerable():
		# Fenêtre de vulnérabilité : la base est exposée, ses armes sont
		# réellement figées (orbite, délais, rayons et pince ne progressent
		# pas) mais restent visibles, et le cœur encaisse davantage.
		_pause_hazards()
		_update_paused_parts()
		return
	if strikes.is_empty():
		strike_cooldown = maxi(0, strike_cooldown - 1)
		if strike_cooldown <= 0:
			_launch_strike_wave(frame)
	_update_parts(frame, context)
	_update_beams(frame, true)
	_update_rays(frame, true)
	_update_taker(frame)


func release() -> void:
	## AlieBaseTaker/EnemySystem arment des Callable liés (damage_callback vers
	## GameController, shoot/drag vers EnemySystem). Les remettre à vide coupe
	## le cycle avant la libération du contrôleur.
	damage_callback = Callable()
	shoot_callback = Callable()
	drag_callback = Callable()
	module_targets.clear()
	shield_fields.clear()
	parts.clear()
	side_parts.clear()
	beams.clear()
	beam_target_cooldowns.clear()
	rays.clear()
	strikes.clear()
	taker.clear()
	events.clear()
	attack_events.clear()
	audio_events.clear()
	explosions.clear()
	heart = null
	config = null
	plan.clear()
	rng = null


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
	var activation := {
		"type": "boss_activated", "frame": frame,
		"parts": parts.size(), "interior": plan.get("interior", ""),
		"combatStage": combat_stage, "stageName": stage_name(),
		"stageCount": stage_plans().size(),
	}
	events.append(activation.duplicate(true))
	attack_events.append(activation)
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
						var spawned = spawn_small.call(part.position, part.rotation)
						if spawned != null:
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



func _build_hazards() -> void:
	beams.clear()
	beam_target_cooldowns.clear()
	rays.clear()
	taker = {}
	var heart_position := heart.position
	var beam_count := int(plan.get("beamCount", 0))
	for index in range(beam_count):
		# AlienBeamer : émetteur mobile porté par un bras. Les bras d'origine
		# (lair_i_p2, lair_i_p, ...) oscillent de part et d'autre sous le cœur
		# en environ 177 frames ; on reprend ce balancement lent autour d'un
		# éventail bas, sans faire tourner les faisceaux en continu.
		var side := -1.0 if index % 2 == 0 else 1.0
		var row := float(index / 2)
		var base := PI / 2.0 \
			+ side * (BEAM_SWAY_BASE + BEAM_SWAY_ROW_STEP * row)
		var swing := BEAM_SWAY_MIN + BEAM_SWAY_STEP * float(index % 3)
		var sway_speed := TAU \
			/ (BEAM_SWAY_PERIOD + BEAM_SWAY_PERIOD_STEP * float(index % 2))
		var phase := float(index) * 0.7
		var orbit_angle := base + sin(phase) * swing
		var mount := heart_position \
			+ Vector2(cos(orbit_angle), sin(orbit_angle)) * BEAM_ORBIT_RADIUS
		beams.append({
			"mount": mount,
			"orbitAngle": orbit_angle,
			"baseAngle": base,
			"swing": swing,
			"phase": phase,
			"speed": sway_speed,
			"length": BEAM_LENGTH,
			"paused": false,
			# Grâce à l'apparition : le temps de voir le faisceau et de sortir.
			"damageDelay": BEAM_HIT_COOLDOWN,
		})
	var ray_count := int(plan.get("rayCount", 0))
	for index in range(ray_count):
		var left := index % 2 == 0
		rays.append({
			"start": heart_position + Vector2(-105.0 if left else 105.0, 40.0),
			"angle": PI / 2.0,
			"delay": 30,
			"cw": 0.0,
			"firing": false,
			"length": 440.0,
			"dark": false,
			"paused": false,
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


func _tick_beam_target_cooldowns() -> void:
	if beam_target_cooldowns.is_empty():
		return
	for target_id in beam_target_cooldowns.keys():
		var remaining := int(beam_target_cooldowns[target_id]) - 1
		if remaining <= 0:
			beam_target_cooldowns.erase(target_id)
		else:
			beam_target_cooldowns[target_id] = remaining


func _update_beams(frame: int, allow_damage: bool = true) -> void:
	_tick_beam_target_cooldowns()
	for value in beams:
		var beam := value as Dictionary
		beam["paused"] = not allow_damage
		var phase := float(beam.get("phase", 0.0)) + float(beam.get("speed", 0.0))
		beam["phase"] = phase
		var orbit_angle := float(beam.get("baseAngle", 0.0)) \
			+ sin(phase) * float(beam.get("swing", 0.0))
		beam["orbitAngle"] = orbit_angle
		var mount := heart.position \
			+ Vector2(cos(orbit_angle), sin(orbit_angle)) * BEAM_ORBIT_RADIUS
		beam["mount"] = mount
		var direction := Vector2(cos(orbit_angle), sin(orbit_angle))
		var endpoint := mount + direction * float(beam.get("length", BEAM_LENGTH))
		var blocker := _shield_blocking(mount, endpoint)
		var end := blocker.get("point", endpoint) as Vector2
		beam["end"] = end
		if not allow_damage:
			continue
		var delay := int(beam.get("damageDelay", 0))
		if delay > 0:
			delay -= 1
			beam["damageDelay"] = delay
			if delay > 0:
				continue
		if not blocker.is_empty():
			# Le champ arrête le faisceau : le bouclier encaisse, et l'arc au
			# contact regarde l'émetteur du faisceau.
			var field := blocker.get("target") as CombatTarget
			if field == null or beam_target_cooldowns.has(field.id):
				continue
			var shield_amount := 1 + int(float(level_number) / 3.0)
			if _hit_shield(mount, blocker, shield_amount, frame, "beam_hit"):
				beam["damageDelay"] = BEAM_HIT_COOLDOWN
				beam_target_cooldowns[field.id] = BEAM_HIT_COOLDOWN
				var shield_volume := minf(1.0, 0.3 + float(shield_amount) / 7.0)
				audio_events.append({"id": _beam_sound_id(),
					"volume": shield_volume})
			continue
		# Le trait visible blesse le premier module qu'il traverse, même
		# loin de l'émetteur ; un seul module par impact, puis recharge.
		var target := _first_module_on_segment(mount, end, BEAM_HIT_PADDING)
		if target == null or not damage_callback.is_valid() \
				or beam_target_cooldowns.has(target.module_id):
			continue
		var amount := 1 + int(float(level_number) / 3.0)
		damage_callback.call(target, amount, direction * 8.0)
		beam["damageDelay"] = BEAM_HIT_COOLDOWN
		beam_target_cooldowns[target.module_id] = BEAM_HIT_COOLDOWN
		attack_events.append({
			"type": "beam_hit", "frame": frame, "target": target.module_id})
		var hit_volume := minf(1.0, 0.3 + float(amount) / 7.0)
		audio_events.append({"id": _beam_sound_id(), "volume": hit_volume})


func _update_rays(frame: int, allow_damage: bool = true) -> void:
	for value in rays:
		var ray := value as Dictionary
		ray["paused"] = not allow_damage
		var delay := int(ray.get("delay", 30))
		var cw := float(ray.get("cw", 0.0))
		if delay > 0:
			# AlienBaseRay : hors tir, CW revient à zéro par pas de 0,05 et
			# le compte à rebours passe de 30 à -200.
			cw = move_toward(cw, 0.0, 0.05)
			delay -= 1
			if delay == 0:
				delay = -200
		if delay < 0:
			var amount := 1 + int(level_number / 5.0)
			var target_cw := sqrt(float(amount)) / 3.0
			cw = move_toward(cw, target_cw, 0.05)
			var start: Vector2 = ray["start"] as Vector2
			var direction := Vector2(cos(float(ray["angle"])),
				sin(float(ray["angle"])))
			var full_end := start + direction * float(ray["length"])
			var blocker := _shield_blocking(start, full_end)
			var hit_target: ShipModuleTarget = null
			var hit_point := full_end
			if not blocker.is_empty():
				hit_point = blocker.get("point", full_end) as Vector2
			else:
				# AlienBaseRay : 44 pas de 10 px, test carré ±25 px sur chaque
				# module, arrêt au premier module rencontré.
				var cursor := start
				var step := direction * 10.0
				for _step_index in range(44):
					cursor += step
					var found := _module_at_square(cursor, 25.0)
					if found != null:
						hit_target = found
						hit_point = cursor
						break
			ray["end"] = hit_point
			ray["cw"] = cw
			ray["firing"] = cw > 0.0
			var cadence := delay & 0x0F
			if cadence == 2 and allow_damage:
				if not blocker.is_empty():
					# Le champ arrête le rayon : le bouclier encaisse à la place.
					_hit_shield(start, blocker, amount, frame, "ray_hit")
				elif hit_target != null and damage_callback.is_valid():
					damage_callback.call(hit_target, amount,
						direction * (float(amount) / 2.0))
					attack_events.append({
						"type": "ray_hit", "frame": frame,
						"target": hit_target.module_id})
			if cadence == 1 and allow_damage:
				audio_events.append({"id": 28,
					"volume": clampf(cw, 0.0, 1.0)})
			delay += 1
			if delay == 0:
				delay = maxi(60, 240 - level_number * 5)
		else:
			ray["cw"] = cw
			ray["firing"] = cw > 0.0
			var start: Vector2 = ray["start"] as Vector2
			var direction := Vector2(cos(float(ray["angle"])),
				sin(float(ray["angle"])))
			ray["end"] = start + direction * float(ray["length"])
		ray["delay"] = delay


func _module_at_square(center: Vector2, half_size: float) -> ShipModuleTarget:
	for value in module_targets:
		var target := value as ShipModuleTarget
		if target == null or not target.is_targetable():
			continue
		if absf(center.x - target.position.x) <= half_size \
				and absf(center.y - target.position.y) <= half_size:
			return target
	return null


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
		var drag_timer := int(taker["timer"])
		# AlieBaseTaker.dragTarget : à delay 80, 60, 40 puis 20, la pince
		# secoue le module et imprime un rSpeed au vaisseau :
		# (x_Global - ship.x_Global) * param1 / 60000.
		if drag_timer in [80, 60, 40]:
			var pull := 20.0 if drag_timer != 60 else -20.0
			_taker_drag(pull, target, frame)
		if drag_timer == 20:
			_taker_drag(-20.0, target, frame)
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


func _taker_drag(amount: float, target: ShipModuleTarget, frame: int) -> void:
	audio_events.append({"id": 20, "volume": 0.8})
	if target == null:
		return
	var arm_position: Vector2 = taker.get("position", heart.position) as Vector2
	var rotation_speed := (arm_position.x - ship_position.x) * amount / 60000.0
	if drag_callback.is_valid():
		drag_callback.call(rotation_speed)
	attack_events.append({
		"type": "taker_drag", "frame": frame,
		"target": target.module_id, "amount": amount,
		"rotationSpeed": rotation_speed,
	})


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


func _first_module_on_segment(start: Vector2, end: Vector2,
		padding: float) -> ShipModuleTarget:
	## Premier module dont le disque de cible touche le segment visible du
	## faisceau, en partant de l'émetteur : le laser blesse ce qu'il traverse
	## et le module le plus proche protège ceux qui sont derrière lui.
	var segment := end - start
	var length_squared := segment.length_squared()
	var best: ShipModuleTarget = null
	var best_t := INF
	for value in module_targets:
		var target := value as ShipModuleTarget
		if target == null or not target.is_targetable():
			continue
		if not CollisionSystem.segment_hits_target(start, end, target, padding):
			continue
		var t := 0.0
		if length_squared > 0.000001:
			t = clampf((target.position - start).dot(segment) / length_squared,
				0.0, 1.0)
		if t < best_t:
			best_t = t
			best = target
	return best


func _defeat() -> void:
	if defeated:
		return
	defeated = true
	phase = 3
	camera_locked = true
	if heart != null:
		heart.damage_taken_scale = 1.0
	vulnerability_frames = 0
	vulnerability_total = 0
	vulnerability_bonus = 0.0
	strikes.clear()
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
		"stage": combat_stage, "stages": stage_reached,
		"rewardBonus": reward_bonus_total(),
	})
	attack_events.append({"type": "boss_destroyed", "frame": -1,
		"stage": combat_stage, "stages": stage_reached,
		"rewardBonus": reward_bonus_total()})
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


func stage_plans() -> Array:
	var raw: Variant = plan.get("stages", [])
	if typeof(raw) == TYPE_ARRAY and not (raw as Array).is_empty():
		return raw as Array
	return EnemyLevelConfig.BOSS_STAGES


func stage_plan_for(stage: int) -> Dictionary:
	for value in stage_plans():
		var entry := value as Dictionary
		if int(entry.get("stage", 0)) == stage:
			return entry
	return {}


func stage_name() -> String:
	var entry := stage_plan_for(combat_stage)
	if entry.is_empty():
		return "assaut"
	return str(entry.get("name", "assaut"))


func is_vulnerable() -> bool:
	return vulnerability_frames > 0 and phase == 2


func vulnerability_ratio() -> float:
	if vulnerability_total <= 0:
		return 0.0
	return clampf(float(vulnerability_frames) / float(vulnerability_total), 0.0, 1.0)


func reward_base() -> int:
	return maxi(0, int(plan.get("rewardBonus", 0)))


func phase_reward() -> int:
	return maxi(0, stage_reached - 1)


func reward_bonus_total() -> int:
	return reward_base() + phase_reward()


func claim_reward() -> int:
	## Récompense de boss réclamée une seule fois, à la victoire.
	if not defeated or reward_claimed:
		return 0
	reward_claimed = true
	return reward_bonus_total()


func summary() -> Dictionary:
	var part_data: Array = []
	for value in parts:
		part_data.append((value as BossPart).to_dict())
	return {
		"phase": phase_name(),
		"started": started,
		"defeated": defeated,
		"combatStage": combat_stage,
		"stageName": stage_name(),
		"stageReached": stage_reached,
		"stageCount": stage_plans().size(),
		"vulnerable": is_vulnerable(),
		"vulnerabilityFrames": vulnerability_frames,
		"vulnerabilityTotal": vulnerability_total,
		"vulnerabilityBonus": vulnerability_bonus,
		"strikes": strikes.duplicate(true),
		"strikeCooldown": strike_cooldown,
		"rewardBase": reward_base(),
		"rewardPhaseBonus": phase_reward(),
		"rewardBonus": reward_bonus_total(),
		"rewardClaimed": reward_claimed,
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


func _desired_stage(ratio: float) -> int:
	var desired := 1
	for value in stage_plans():
		var entry := value as Dictionary
		var stage := int(entry.get("stage", 1))
		if stage <= 1:
			continue
		if ratio <= float(entry.get("threshold", 0.0)) + 0.000001:
			desired = maxi(desired, stage)
	return desired


func _update_stage(frame: int, ratio: float) -> void:
	var desired := _desired_stage(ratio)
	if desired <= combat_stage:
		return
	var previous := combat_stage
	if vulnerability_frames > 0:
		_end_vulnerability(frame)
	strikes.clear()
	combat_stage = desired
	stage_reached = maxi(stage_reached, desired)
	strike_cooldown = STAGE_CHANGE_STRIKE_DELAY
	var event := {
		"type": "boss_phase_changed", "frame": frame,
		"from": previous, "to": combat_stage, "stage": combat_stage,
		"name": stage_name(),
	}
	events.append(event.duplicate(true))
	attack_events.append(event)


func _update_vulnerability(frame: int) -> void:
	if vulnerability_frames <= 0:
		return
	vulnerability_frames -= 1
	if vulnerability_frames <= 0:
		_end_vulnerability(frame)


func _begin_vulnerability(frame: int, stage: int) -> void:
	if is_vulnerable():
		return
	var entry := stage_plan_for(stage)
	vulnerability_total = maxi(1, int(entry.get("vulnerabilityFrames", 90)))
	vulnerability_frames = vulnerability_total
	vulnerability_bonus = maxf(0.0, float(entry.get("vulnerabilityBonus", 0.5)))
	if heart != null:
		heart.damage_taken_scale = 1.0 + vulnerability_bonus
	var event := {
		"type": "boss_vulnerable", "frame": frame, "stage": combat_stage,
		"frames": vulnerability_total, "bonus": vulnerability_bonus,
	}
	events.append(event.duplicate(true))
	attack_events.append(event)


func _end_vulnerability(frame: int) -> void:
	if vulnerability_frames <= 0 and vulnerability_total <= 0:
		return
	var stage := combat_stage
	vulnerability_frames = 0
	vulnerability_total = 0
	vulnerability_bonus = 0.0
	if heart != null:
		heart.damage_taken_scale = 1.0
	var event := {"type": "boss_vulnerable_end", "frame": frame, "stage": stage}
	events.append(event.duplicate(true))
	attack_events.append(event)
	var entry := stage_plan_for(stage)
	strike_cooldown = maxi(1, int(entry.get("cooldown", 100)))


func _launch_strike_wave(frame: int) -> void:
	var entry := stage_plan_for(combat_stage)
	var targets: Array = []
	for value in module_targets:
		var target := value as ShipModuleTarget
		if target != null and target.is_targetable():
			targets.append(target)
	if targets.is_empty():
		strike_cooldown = 30
		return
	var count := mini(maxi(1, int(entry.get("strikeCount", 1))), targets.size())
	var radius := float(entry.get("strikeRadius", 64.0))
	var telegraph_frames := maxi(1, int(entry.get("telegraphFrames", 54)))
	var impact_frames := maxi(1, int(entry.get("impactFrames", 18)))
	var damage := maxi(1, int(ceil(float(int(plan.get("damage", 1)))
		* float(entry.get("damageScale", 0.5)))))
	var kind := str(entry.get("kind", "orbe"))
	for offset_index in range(count):
		var target := targets[(strike_sequence + offset_index) % targets.size()] as ShipModuleTarget
		var center := target.position
		var strike := {
			"kind": kind, "stage": combat_stage, "center": center,
			"radius": radius, "telegraph_frames": telegraph_frames,
			"telegraph_total": telegraph_frames, "impactLeft": 0,
			"impactTotal": impact_frames, "damage": damage,
			"state": "telegraph", "target": target.module_id,
		}
		strikes.append(strike)
		var event := {
			"type": "boss_strike_telegraph", "frame": frame,
			"stage": combat_stage, "kind": kind, "index": offset_index,
			"target": target.module_id, "center": [center.x, center.y],
			"radius": radius, "frames": telegraph_frames, "damage": damage,
		}
		events.append(event.duplicate(true))
		attack_events.append(event)
	strike_sequence = (strike_sequence + count) % maxi(1, targets.size())


func _update_strikes(frame: int) -> void:
	var index := 0
	while index < strikes.size():
		var strike := strikes[index] as Dictionary
		if str(strike.get("state", "telegraph")) == "telegraph":
			var left := int(strike.get("telegraph_frames", 0)) - 1
			strike["telegraph_frames"] = maxi(0, left)
			if left <= 0:
				strike["state"] = "impact"
				strike["impactLeft"] = int(strike.get("impactTotal", 18))
				_resolve_strike(strike, frame)
		else:
			var impact_left := int(strike.get("impactLeft", 0)) - 1
			strike["impactLeft"] = impact_left
			if impact_left <= 0:
				strikes.remove_at(index)
				continue
		index += 1


func _resolve_strike(strike: Dictionary, frame: int) -> void:
	## Impact de zone : touche les modules dans le rayon au moment de la
	## résolution, puis ouvre la fenêtre de vulnérabilité du palier.
	var center: Vector2 = strike.get("center", heart.position) as Vector2
	var radius := float(strike.get("radius", 64.0))
	var amount := maxi(1, int(strike.get("damage", 1)))
	var kind := str(strike.get("kind", "orbe"))
	var hits := 0
	if damage_callback.is_valid():
		for value in module_targets.duplicate():
			var target := value as ShipModuleTarget
			if target == null or not target.is_targetable():
				continue
			if target.position.distance_to(center) > radius + target.bounds:
				continue
			var impulse := target.position - center
			if impulse.length_squared() < 0.0001:
				impulse = Vector2.UP
			var result: Variant = damage_callback.call(target, amount, impulse)
			var applied := amount
			if typeof(result) == TYPE_DICTIONARY:
				applied = int((result as Dictionary).get("applied", 0))
			if applied > 0:
				hits += 1
				attack_events.append({
					"type": "boss_strike_hit", "frame": frame,
					"stage": combat_stage, "kind": kind,
					"target": target.module_id, "amount": applied,
				})
	var resolved := {
		"type": "boss_strike_resolved", "frame": frame,
		"stage": combat_stage, "kind": kind, "hits": hits,
	}
	events.append(resolved.duplicate(true))
	attack_events.append(resolved)
	_begin_vulnerability(frame, combat_stage)


func _pause_hazards() -> void:
	## Fige faisceaux et rayons sans avancer leur orbite, leurs délais ni
	## leurs recharges ; ils restent visibles et marqués `paused` pour le rendu.
	for value in beams:
		var beam := value as Dictionary
		if beam != null:
			beam["paused"] = true
	for value in rays:
		var ray := value as Dictionary
		if ray != null:
			ray["paused"] = true


func _update_paused_parts() -> void:
	## Pendant la vulnérabilité les parties restent visibles et ciblables,
	## mais leurs compteurs d'attaque sont figés.
	for value in parts:
		var part := value as BossPart
		if part == null or not part.is_targetable():
			continue
		part.age += 1
		part.tick_visual()
