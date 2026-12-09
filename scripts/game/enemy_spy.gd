class_name EnemySpy
extends EnemyBase
## Espion alien, transcription de `AlienSpy.updateLogic`.
##
## Phases :
##   0 : vol stationnaire, détection d'un module à moins de sqrt(80000) ;
##   1 : approche à 8 px/frame vers le module ;
##   2 : accroché au module, dégâts périodiques, puis destruction du module.
## Le module ciblé subit `delay += 200` à l'accroche, comme dans l'AS3.

var phase := 0
var target: ShipModuleTarget = null
var head_visible := true
var rng: AS3Random = null
var attached_delay := 0
var attached_link := false


func setup_spy(profile: Dictionary, at: Vector2, level_number: int,
		seed_rng: AS3Random) -> void:
	var hp_value := 5 + int(level_number / 2.0)
	setup_from_profile(profile, at, hp_value)
	is_spy = true
	phase = 0
	target = null
	head_visible = true
	attached_delay = 0
	attached_link = false
	rng = seed_rng
	visual_frame = 0
	visual_scale = 1.0


func update_logic(context: Dictionary) -> void:
	if not alive():
		return
	age += 1
	if damage_flash > 0.0:
		damage_flash = maxf(0.0, damage_flash - 0.1)
	if target != null and not target.is_targetable():
		# Le module porteur a été détruit : l'espion se détache et meurt.
		take_damage(hp)
		return
	if phase == 0:
		var camera: Vector2 = context.get("camera", Vector2.ZERO)
		var screen_y := position.y - camera.y
		if screen_y < 0.0:
			return
		if screen_y > 500.0:
			take_damage(hp)
			return
		if (int(context.get("frame", 0)) & 0x0F) == 6:
			var module := _find_closest_module(context)
			if module != null and position.distance_to(module.position) <= sqrt(80000.0):
				_take_target(module, context)
	elif phase == 1:
		if target == null:
			phase = 0
			return
		var delta := target.position - position
		if delta.length() <= 40.0:
			_attach(context)
		else:
			position += delta.normalized() * 8.0
			rotation = atan2(delta.y, delta.x)
	elif phase == 2:
		attached_delay += 1
		var frequency := rng.rnd() if rng != null else 0.5
		if frequency > 0.975:
			var module := target.module if target != null else null
			if module == null or not module.alive:
				take_damage(hp)
				return
			var amount := maxi(1, mini(20, int(float(module.max_hp) / 6.0)))
			var callback: Callable = context.get("damage_module", Callable())
			if callback.is_valid():
				callback.call(target, amount, Vector2.ZERO)
			if module.hp <= 0:
				take_damage(hp)
				return
			visual_scale = 1.0 - minf(float(module.max_hp - module.hp) / 100.0, 0.2)
		position = target.position if target != null else position


func _find_closest_module(context: Dictionary) -> ShipModuleTarget:
	var candidates: Array = context.get("module_targets", [])
	var best: ShipModuleTarget = null
	var best_distance := INF
	for value in candidates:
		var candidate := value as ShipModuleTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := position.distance_to(candidate.position) - candidate.bounds
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func _take_target(module: ShipModuleTarget, context: Dictionary) -> void:
	if module == null:
		return
	target = module
	phase = 1
	head_visible = false
	visual_frame = 0
	var targeted: Callable = context.get("spy_target", Callable())
	if targeted.is_valid():
		targeted.call()


func _attach(context: Dictionary) -> void:
	if target == null:
		return
	phase = 2
	visual_frame = 1
	attached_delay = 0
	position = target.position
	rotation = 0.0
	# Module.delay += 200 dans AlienSpy : la tourelle est ralentie.
	if target.module != null:
		target.module.delay += 200
		target.module.current_delay = maxi(target.module.current_delay, 20)
	var attached: Callable = context.get("spy_attached", Callable())
	if attached.is_valid():
		attached.call(target.module_id)


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["phase"] = phase
	result["target"] = target.module_id if target != null else ""
	result["headVisible"] = head_visible
	result["attachedFrames"] = attached_delay
	return result
