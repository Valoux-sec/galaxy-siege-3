class_name BossPart
extends EnemyBase
## Partie statique de la base : œuf, tourelle ou bloc.
##
## `AlienEgg`, `AlienShootLair` et `AlienBaseUnit` partagent les mêmes champs
## Unit que `lair_e`, `lair_s` et `lair_b`. La partie reste dormante tant que
## `AlienHeart.started != 2`, exactement comme les StaticUnit enregistrés par
## `AlienHeart.init`.

var awake := false
var offset := Vector2.ZERO
var current_attack_delay := 0
var attack_count := 0
var level_number := 0


func setup_part(profile: Dictionary, at: Vector2, level_value: int) -> void:
	setup_from_profile(profile, at, int(profile.get("hpBase", 1)))
	level_number = level_value
	# AlienBaseGenerator.addLairObj : HP += level * currentHP.
	max_hp += level_value * int(profile.get("hpBase", 1))
	hp = max_hp
	delay = int(profile.get("delay", 0))
	current_attack_delay = int(profile.get("delay", 0))
	awake = false
	active = false
	rotation = PI / 2.0
	visual_scale = 1.0


func activate() -> void:
	awake = true
	active = hp > 0
	current_attack_delay = delay + 1


func is_targetable() -> bool:
	return awake and active and hp > 0


func can_receive_damage() -> bool:
	return is_targetable()


func take_damage(amount: int) -> int:
	if not can_receive_damage():
		return 0
	return super.take_damage(amount)


func tick_attack() -> bool:
	if not is_targetable():
		return false
	current_attack_delay -= 1
	if current_attack_delay <= 0:
		return true
	return false


func reset_attack_delay(rng: AS3Random) -> void:
	current_attack_delay = delay + int(rng.rnd() * 15.0) if rng != null else delay


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["awake"] = awake
	result["offset"] = [offset.x, offset.y]
	result["attackDelay"] = current_attack_delay
	result["level"] = level_number
	return result
