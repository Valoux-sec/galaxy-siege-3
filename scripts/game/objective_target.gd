class_name ObjectiveTarget
extends CombatTarget
## Objectif de niveau de l'étape 4 : le cœur alien isolé.
##
## Le cœur complet (`AlienHeart`, `AlienBaseGenerator`, tourelles et cœur de
## base) appartient à l'étape 5. On reprend ici uniquement les données de
## l'objet `lair_h` (HP 25, bounds 17) et sa règle d'activation observée dans
## AlienHeart.updateLogic : il ne devient une cible que lorsque le vaisseau
## est à moins de 500 px en X et 300 px en Y. La base, les tirs du boss et le
## verrouillage de caméra ne sont pas implémentés.

const HEART_HP := 25
const HEART_BOUNDS := 17.0
const ACTIVATION_X := 500.0
const ACTIVATION_Y := 300.0

var activated := false
var activation_frame := -1


func setup(world_position: Vector2) -> void:
	configure("alien_heart", world_position, HEART_BOUNDS, HEART_HP, true, false, "alien_heart")
	activated = false
	activation_frame = -1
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
	return super.take_damage(amount)


func to_dict() -> Dictionary:
	var result := super.to_dict()
	result["activated"] = activated
	result["activationFrame"] = activation_frame
	return result
