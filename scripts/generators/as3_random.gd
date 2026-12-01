class_name AS3Random
extends RefCounted
## Réplique de Random.as (LCG 32 bits) utilisée par Galaxy Siege 3.
##
## AS3 :
##   r = r * 1500130885 + 1645853339 >> 6;   // uint, décalage signé
##   return r / 7493;                         // retour int (tronqué)
##
## Le produit est calculé en 64 bits puis ramené à 32 bits ; le décalage est
## arithmétique comme en ActionScript, avant conversion uint.

var state: int = 0


func _init(seed_value: int = 0) -> void:
	# Ne pas appeler `seed()` : ce nom entre en collision avec la fonction
	# globale GDScript et laisse l'état à 0.
	set_seed(seed_value)


func set_seed(seed_value: int) -> void:
	state = seed_value & 0xFFFFFFFF


func g() -> int:
	var product := state * 1500130885 + 1645853339
	var unsigned := product & 0xFFFFFFFF
	var signed := unsigned if unsigned < 0x80000000 else unsigned - 0x100000000
	state = (signed >> 6) & 0xFFFFFFFF
	return int(state / 7493.0)


func rnd() -> float:
	return float(g() % 200) / 199.0


func hash(value: int) -> int:
	var product := value * 1500130885 + 1645853339
	var unsigned := product & 0xFFFFFFFF
	var signed := unsigned if unsigned < 0x80000000 else unsigned - 0x100000000
	return int(((signed >> 6) & 0xFFFFFFFF) / 7493.0)
