extends RefCounted
## Règle unique du grappin (Module.as, type 25) : nombre de collecteurs,
## ancrages et frames d'art. La simulation, le hangar et la vue en jeu la
## partagent pour ne pas diverger.
##
## Module.as :
##   niveau 1 -> addTaker("taker", 0, 0)
##   niveau 2 -> addTaker("taker2", 0, 0)
##   niveau 3 -> addTaker("taker2", -6, 9, 1) + addTaker("taker2", 6, -9, 1)
##   niveau 4+ -> addTaker("takerM", 0, 0)
##
## objects.json : seul le symbole `taker` (niveau 1) porte l'enfant `l`,
## l'animation 109 qui relie la pince au module. `taker2` (niveaux 2-3) et
## `takerM` (niveau 4+) n'ont aucun enfant : leurs collecteurs volent sans fil.

const CLAW_TEXTURE := 108
const DRONE_TEXTURE := 107
const MAGNET_TEXTURE := 132
const CABLE_TEXTURE := 109
const LEVEL_THREE_OFFSETS := [Vector2(-6, 9), Vector2(6, -9)]
## Le hangar ne fait pas tourner Taker.update : l'art y garde la frame
## initiale du sprite. En jeu, la frame de repos est 2 (frame_for_phase).
const HANGAR_FRAME := 0


static func taker_count(level_value: int) -> int:
	## Collecteurs mobiles : 0 pour l'aimant, 1 pour la pince/le drone,
	## 2 pour le niveau 3.
	if level_value >= 4:
		return 0
	return 2 if level_value == 3 else 1


static func is_drone(level_value: int) -> bool:
	## Niveaux 2 et 3 : Taker2, le collecteur mobile à inertie.
	return level_value == 2 or level_value == 3


static func has_cable(level_value: int) -> bool:
	## Le fil (texture 109) est l'enfant `l` du symbole `taker` du niveau 1.
	## Taker2 n'en a pas : les drones des niveaux 2 et 3 ne sont pas reliés
	## au module, même pendant leur sortie.
	return level_value == 1


static func taker_offsets(level_value: int) -> Array:
	## Ancrages des collecteurs mobiles, dans le repère du module.
	if level_value == 3:
		return LEVEL_THREE_OFFSETS.duplicate()
	if taker_count(level_value) == 1:
		return [Vector2.ZERO]
	return []


static func art_offsets(level_value: int) -> Array:
	## Le niveau 4+ garde l'aimant fixe dessiné sur le module.
	var offsets := taker_offsets(level_value)
	return offsets if not offsets.is_empty() else [Vector2.ZERO]


static func texture_id(level_value: int) -> int:
	if is_drone(level_value):
		return DRONE_TEXTURE
	if level_value == 1:
		return CLAW_TEXTURE
	return MAGNET_TEXTURE


static func frame_for_phase(level_value: int, phase: String) -> int:
	if not is_drone(level_value):
		return 0 if phase == "extend" else 1
	if phase == "extend":
		return 0
	if phase == "retract":
		return 1
	return 2
