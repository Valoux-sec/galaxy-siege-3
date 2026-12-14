class_name AS3Random
extends RefCounted
## Réplique de Random.as (LCG 32 bits) utilisée par Galaxy Siege 3.
##
## AS3 :
##   r = r * 1500130885 + 1645853339 >> 6;   // uint, décalage signé
##   return r / 7493;                         // retour int (tronqué)
##
## Deux variantes pour le débordement uint (non confirmées sur appareil) :
##
## **Variante A** (modulo 2^32 immédiat, mode strict uint) :
##   Le produit `r * 1500130885 + 1645853339` est ramené modulo 2^32 AVANT
##   le décalage. C'est le comportement uint strict d'AS3 (wrap-around).
##
## **Variante B** (ToInt32 / Number 64 bits, mode non-strict, ACTUELLE) :
##   Le produit complet 64 bits est calculé, puis converti en int32 signé
##   (sémantique ToInt32 d'AS3), décalé arithmétiquement, puis ramené en uint.
##
## La variante B est utilisée par défaut car elle correspond à la sémantique
## Number/ToInt32 d'AS3 (utilisée quand le compilateur n'est pas en mode strict).
## `docs/module_stats.json` contient les deux variantes (clés "A" et "B") pour
## comparaison. Le bon comportement doit être validé sur l'APK original.

enum Variant { A, B }

var state: int = 0
## Variante du débordement uint : A = modulo 2^32 immédiat, B = ToInt32 64 bits.
var variant: Variant = Variant.B


func _init(seed_value: int = 0, rng_variant: Variant = Variant.B) -> void:
	variant = rng_variant
	set_seed(seed_value)


func set_seed(seed_value: int) -> void:
	state = seed_value & 0xFFFFFFFF


func clone() -> AS3Random:
	## Copie l'état courant : deux tirages indépendants depuis le même point.
	var copy := AS3Random.new(0, variant)
	copy.state = state
	return copy


func _next_state() -> void:
	var product: int
	if variant == Variant.A:
		# Variante A : modulo 2^32 immédiat (wrap-around uint strict)
		product = (state * 1500130885 + 1645853339) & 0xFFFFFFFF
	else:
		# Variante B : produit 64 bits puis ToInt32 (sémantique Number/ToInt32)
		# Note: state max 0xFFFFFFFF, product max ≈ 6.44e18 < 2^63-1 (9.22e18), tient en i64 signé
		product = state * 1500130885 + 1645853339
	
	var unsigned := product & 0xFFFFFFFF
	var signed := unsigned if unsigned < 0x80000000 else unsigned - 0x100000000
	state = (signed >> 6) & 0xFFFFFFFF


func g() -> int:
	_next_state()
	return int(state / 7493.0)


func rnd() -> float:
	return float(g() % 200) / 199.0


func hash(value: int) -> int:
	var product: int
	if variant == Variant.A:
		product = (value * 1500130885 + 1645853339) & 0xFFFFFFFF
	else:
		product = value * 1500130885 + 1645853339
	var unsigned := product & 0xFFFFFFFF
	var signed := unsigned if unsigned < 0x80000000 else unsigned - 0x100000000
	return int(((signed >> 6) & 0xFFFFFFFF) / 7493.0)


## Crée une instance avec la variante A (modulo 2^32 immédiat).
static func create_variant_a(seed_value: int = 0) -> AS3Random:
	return AS3Random.new(seed_value, Variant.A)


## Crée une instance avec la variante B (ToInt32 64 bits, défaut).
static func create_variant_b(seed_value: int = 0) -> AS3Random:
	return AS3Random.new(seed_value, Variant.B)
