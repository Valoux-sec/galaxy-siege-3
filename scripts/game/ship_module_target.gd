class_name ShipModuleTarget
extends CombatTarget
## Adaptateur CombatTarget -> Module du vaisseau.
##
## Les projectiles ennemis réutilisent `GameProjectile` et `ProjectileSystem`
## de l'étape 4. Cet adaptateur expose un module comme cible sans modifier
## GameShipModule ni HealthSystem. Le callback applique les dégâts réels et
## renvoie le résultat de `HealthSystem.damage_module`.

const DEFAULT_BOUNDS := 22.0

var module: GameShipModule = null
var module_id := ""
var hurt_callback: Callable
## Direction module -> attaquant, utilisée par l'arc `shield_f`.
var hurt_direction := Vector2.UP


func setup(value: GameShipModule, callback: Callable) -> void:
	module = value
	module_id = value.id if value != null else ""
	hurt_callback = callback
	configure(module_id, value.position if value != null else Vector2.ZERO,
		_target_bounds(), value.hp if value != null else 1, false, false, "ship_module")
	active = module != null and module.alive


func release() -> void:
	## Coupe le callback vers GameController et détache le module : sans cela
	## ModuleTarget -> GameController -> EnemySystem -> ModuleTarget forme un
	## cycle RefCounted qui survit à cleanup().
	hurt_callback = Callable()
	module = null
	module_id = ""
	active = false


func set_hit_direction(projectile_velocity: Vector2) -> void:
	## Le projectile va vers le module : l'attaquant est à l'opposé.
	if projectile_velocity.length_squared() > 0.0001:
		hurt_direction = -projectile_velocity.normalized()


func sync() -> void:
	if module == null:
		active = false
		return
	position = module.position
	bounds = _target_bounds()
	max_hp = maxi(1, module.max_hp)
	hp = module.hp
	active = module.alive and hp > 0


func _target_bounds() -> float:
	# Module.as : `bounds = range` pour SHIELD (20) et SHIELD2 (40). Le
	# bouclier est donc une cible ronde de 40 à 140 px de rayon selon le
	# niveau, et les ennemis le visent avant les modules plus petits.
	if module != null and module.is_shield:
		# Le disque visé par les ennemis et le champ dessiné sont la même
		# zone : le rayon suit la portée des armes du module.
		return module.shield_field_radius()
	return DEFAULT_BOUNDS


func is_targetable() -> bool:
	return module != null and module.alive and hp > 0


func can_receive_damage() -> bool:
	return is_targetable()


func take_damage(amount: int) -> int:
	if not can_receive_damage():
		return 0
	var applied := maxi(0, amount)
	if hurt_callback.is_valid():
		var result: Variant = hurt_callback.call(module_id, applied, hurt_direction)
		if typeof(result) == TYPE_DICTIONARY:
			applied = int((result as Dictionary).get("applied", applied))
	sync()
	return applied


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["module"] = module_id
	result["moduleHp"] = module.hp if module != null else 0
	return result
