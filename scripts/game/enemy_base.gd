class_name EnemyBase
extends CombatTarget
## Base commune des ennemis, compatible avec Unit.as et CombatTarget.
##
## Chaque instance conserve son identité AS3, ses PV, ses dégâts, sa vitesse,
## sa zone de collision et sa rotation. Les comportements concrets vivent dans
## `EnemyAlien`, `EnemySpy` et `BossPart` ; cette classe ne contient que l'état
## partagé et les primitives de dégâts.

var profile_id := ""
var as3_class := ""
var role := ""
var size := 1
var speed := 0.0
var attack_speed := 0.0
var attack_point := 0.0
var range := 0.0
var damage := 0
var delay := 0
var current_delay := 0
var is_kamikaze := false
var is_spy := false
var is_boss_part := false
## Réduction de dégâts des rôles blindés (0 = aucune), appliquée par take_damage.
var damage_reduction := 0.0
## Boss mobile de palier de la Faille : dessin agrandi, barre dédiée et
## attaques télégraphiées pilotées par FarmRun.
var is_farm_boss := false

var rotation := 0.0
var velocity := Vector2.ZERO
var age := 0
var spawn_frame := 0
var death_frame := -1
var dead := false
var death_processed := false
var animation := 0
var visual_frame := 0
var visual_scale := 1.0


func setup_from_profile(profile: Dictionary, at: Vector2, hp_override: int = -1) -> void:
	var profile_id_value := str(profile.get("id", "enemy"))
	var bounds_value := float(profile.get("bounds", 15.0))
	var hp_value := int(profile.get("hpBase", 1))
	if hp_override > 0:
		hp_value = hp_override
	configure(profile_id_value, at, bounds_value, hp_value, true, false,
		str(profile.get("role", "alien")))
	profile_id = profile_id_value
	as3_class = str(profile.get("as3", ""))
	role = str(profile.get("role", "alien"))
	size = int(profile.get("size", 1))
	animation = int(profile.get("texture", 0))
	damage = int(profile.get("damage", 0))
	delay = int(profile.get("delay", 0))
	range = float(profile.get("range", 0.0))
	attack_point = float(profile.get("bounds", 15.0))
	is_shooter = false
	is_kamikaze = false
	damage_reduction = 0.0
	is_spy = role == "spy"
	is_boss_part = role.begins_with("boss_")
	active = true
	hp = max_hp
	dead = false
	death_processed = false
	damage_flash = 0.0
	velocity = Vector2.ZERO
	rotation = 0.0
	age = 0


func take_damage(amount: int) -> int:
	if not can_receive_damage():
		return 0
	var applied := maxi(0, amount)
	if applied > 0 and damage_reduction > 0.0:
		# Réduction entière stable : 10 dégâts avec 20 % retirent 2 PV (8).
		var reduced := int(floor(float(applied)
			* clampf(damage_reduction, 0.0, 0.9) + 0.000001))
		applied = maxi(1, applied - reduced)
	hp = maxi(0, hp - applied)
	damage_flash = 1.0
	if hp <= 0:
		active = false
		dead = true
		death_frame = age
	return applied


func heal(amount: int) -> int:
	## Soin plafonné aux PV maximaux ; renvoie les PV réellement rendus.
	if not alive() or amount <= 0 or hp >= max_hp:
		return 0
	var before := hp
	hp = mini(max_hp, hp + amount)
	return hp - before


func apply_impact(impulse: Vector2) -> void:
	# Unit.damageIt : xSpeed += param2 / size, ySpeed += param3 / size.
	# Les parties statiques de la base ne reçoivent pas ce recul.
	if is_boss_part:
		return
	velocity += impulse / float(maxi(1, size))


func tick_visual() -> void:
	damage_flash = maxf(0.0, damage_flash - 0.08)
	visual_frame = 1 if damage_flash > 0.0 else 0


func alive() -> bool:
	return active and hp > 0


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["profile"] = profile_id
	result["as3"] = as3_class
	result["role"] = role
	result["size"] = size
	result["velocity"] = [velocity.x, velocity.y]
	result["rotation"] = rotation
	result["shooter"] = is_shooter
	result["kamikaze"] = is_kamikaze
	result["damageReduction"] = damage_reduction
	result["farmBoss"] = is_farm_boss
	result["damage"] = damage
	result["delay"] = delay
	result["currentDelay"] = current_delay
	result["age"] = age
	return result
