class_name CombatTarget
extends RefCounted
## Cible combattante minimale, compatible avec Unit.as.
##
## `Unit.findClosestTarget`, `findBiggestTarget`, `findShooterTarget` et
## `findRedirectionTarget` ne dépendent que de ces champs. Les vagues de
## l'étape 5 pourront fournir des instances de cette classe (ou en dériver)
## sans modifier WeaponSystem ni ProjectileSystem.

var id := ""
var position := Vector2.ZERO
var bounds := 15.0
var max_hp := 1
var hp := 1
var is_enemy := true
var is_shooter := false
var active := true
var kind := "target"
var damage_flash := 0.0


func configure(target_id: String, target_position: Vector2, target_bounds: float,
		target_hp: int, enemy: bool = true, shooter: bool = false,
		target_kind: String = "target") -> void:
	id = target_id
	position = target_position
	bounds = target_bounds
	max_hp = maxi(1, target_hp)
	hp = max_hp
	is_enemy = enemy
	is_shooter = shooter
	active = true
	kind = target_kind
	damage_flash = 0.0


func is_targetable() -> bool:
	return active and hp > 0


static func find_closest(module: GameShipModule, candidates: Array) -> CombatTarget:
	var best: CombatTarget = null
	var best_distance := module.weapon_range
	for value in candidates:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := module.position.distance_to(candidate.position) - candidate.bounds
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func can_receive_damage() -> bool:
	return is_targetable()


func distance_to(point: Vector2) -> float:
	return position.distance_to(point)


func distance_squared_to(point: Vector2) -> float:
	return position.distance_squared_to(point)


func take_damage(amount: int) -> int:
	if not can_receive_damage():
		return 0
	var applied := maxi(0, amount)
	hp = maxi(0, hp - applied)
	damage_flash = 1.0
	if hp <= 0:
		active = false
	return applied


func tick_visual() -> void:
	damage_flash = maxf(0.0, damage_flash - 0.08)


func health_ratio() -> float:
	return clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"position": [position.x, position.y],
		"bounds": bounds,
		"hp": hp,
		"maxHp": max_hp,
		"active": active,
		"targetable": is_targetable(),
	}
