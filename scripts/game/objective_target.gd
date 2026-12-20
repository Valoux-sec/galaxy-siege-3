class_name ObjectiveTarget
extends CombatTarget
## Objectif de niveau : le cœur alien (`AlienHeart`, objet `lair_h`).
##
## Il conserve HP 25, bounds 17 et la règle d'activation d'AlienHeart.updateLogic :
## il ne devient une cible que lorsque le vaisseau est à moins de 500 px en X
## et 300 px en Y. Depuis l'étape 5, `BossController` garde `active=false`
## pendant le verrou d'écran de vague et active les parties de la base ;
## `EnemySystem` et `EnemyRenderer` utilisent le même objectif.

const HEART_HP := 25
const HEART_BOUNDS := 17.0
const ACTIVATION_X := 500.0
const ACTIVATION_Y := 300.0

var activated := false
var activation_frame := -1
## Multiplicateur de dégâts subis pendant une fenêtre de vulnérabilité du boss.
## Vaut 1 hors fenêtre : les dégâts appliqués restent alors identiques.
var damage_taken_scale := 1.0


func setup(world_position: Vector2) -> void:
	configure("alien_heart", world_position, HEART_BOUNDS, HEART_HP, true, false, "alien_heart")
	activated = false
	activation_frame = -1
	damage_taken_scale = 1.0
	# Le cœur n'est pas ciblable avant son réveil, comme `started != 2`.
	active = false


func update_activation(ship_position: Vector2, frame: int) -> bool:
	if activated or hp <= 0:
		return false
	if absf(position.x - ship_position.x) < ACTIVATION_X \
			and absf(position.y - ship_position.y) < ACTIVATION_Y:
		activated = true
		activation_frame = frame
		active = true
		return true
	return false


func is_targetable() -> bool:
	# `AlienHeart.damageIt` ignore les dégâts tant que `started != 2`.
	return activated and active and hp > 0


func can_receive_damage() -> bool:
	return is_targetable()


func take_damage(amount: int) -> int:
	if not can_receive_damage():
		return 0
	var scaled := amount
	if amount > 0 and not is_equal_approx(damage_taken_scale, 1.0):
		scaled = maxi(1, int(round(float(amount) * damage_taken_scale)))
	return super.take_damage(scaled)


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["activated"] = activated
	result["activationFrame"] = activation_frame
	result["damageTakenScale"] = damage_taken_scale
	return result
