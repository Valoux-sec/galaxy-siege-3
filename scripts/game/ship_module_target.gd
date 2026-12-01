class_name ShipModuleTarget
extends CombatTarget
## Adaptateur CombatTarget -> Module du vaisseau.
##
## Les projectiles ennemis réutilisent `GameProjectile` et `ProjectileSystem`
## de l'étape 4. Cet adaptateur expose un module comme cible sans modifier
## GameShipModule ni HealthSystem. Le callback applique les dégâts réels et
## renvoie le résultat de `HealthSystem.damage_module`.

var module: GameShipModule = null
var module_id := ""
var hurt_callback: Callable


func setup(value: GameShipModule, callback: Callable) -> void:
	module = value
	module_id = value.id if value != null else ""
	hurt_callback = callback
	configure(module_id, value.position if value != null else Vector2.ZERO,
		22.0, value.hp if value != null else 1, false, false, "ship_module")
	active = module != null and module.alive


func sync() -> void:
	if module == null:
		active = false
		return
	position = module.position
	bounds = 22.0
	max_hp = maxi(1, module.max_hp)
	hp = module.hp
	active = module.alive and hp > 0


func is_targetable() -> bool:
	return module != null and module.alive and hp > 0


func can_receive_damage() -> bool:
	return is_targetable()


func take_damage(amount: int) -> int:
	if not can_receive_damage():
		return 0
	var applied := maxi(0, amount)
	if hurt_callback.is_valid():
		var result: Variant = hurt_callback.call(module_id, applied)
		if typeof(result) == TYPE_DICTIONARY:
			applied = int((result as Dictionary).get("applied", applied))
	sync()
	return applied


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["module"] = module_id
	result["moduleHp"] = module.hp if module != null else 0
	return result
