class_name GeneratorPalettes
extends RefCounted
## Matrices ColorMatrixFilter extraites de Player.as, Galaxy.as et des
## constantes de génération. Les offsets sont exprimés dans la plage Flash
## [-255, 255] ; GenImageOps les divise par 255.

const AS3R := preload("res://scripts/generators/as3_random.gd")

const GUN_LASER := [
	0.5, 0.0, 1.0, 0.0, -20.0, 0.1, 1.0, 1.0, 0.0, -20.0,
	1.0, 1.0, 1.0, 0.0, -20.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const GUN_PLASMA := [
	0.1, 1.0, 1.0, 0.0, -20.0, 0.8, 0.7, 1.0, 0.0, -20.0,
	0.3, 0.0, 1.0, 0.0, -20.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const GUN_RIFLE := [
	1.0, 0.2, 1.0, 0.0, -20.0, 0.5, 0.1, 1.0, 0.0, -20.0,
	0.1, 0.0, 1.0, 0.0, -20.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const GUN_ROCKET_LAUNCHER := [
	1.0, 0.9, 1.0, 0.0, 0.0, 0.8, 0.1, 1.0, 0.0, -20.0,
	0.7, 0.1, 1.0, 0.0, -20.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const GUN_CUSTOM := [
	0.25, 0.7, 1.0, 0.0, -20.0, 0.2, 0.4, 1.0, 0.0, -20.0,
	0.3, 0.0, 1.0, 0.0, -20.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const GUN_ALIEN := [
	0.6, 1.0, 1.0, 0.0, 0.0, 0.1, 0.3, 1.0, 0.0, 0.0,
	0.1, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const MODULE_CABIN := [
	0.7, 0.8, 1.0, 0.0, -20.0, 0.7, 0.0, 1.0, 0.0, -20.0,
	0.73, 0.8, 1.0, 0.0, -20.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const MODULE_SHIELD := [
	0.5, 0.0, 1.0, 0.0, -30.0, 0.5, 0.8, 1.0, 0.0, -30.0,
	0.5, 0.8, 1.0, 0.0, -30.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const MODULE_SHIELD2 := [
	0.2, 0.0, 1.0, 0.0, -30.0, 0.4, 1.0, 1.0, 0.0, -30.0,
	0.3, 0.4, 1.0, 0.0, -30.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const MODULE_FUEL := [
	0.3, 0.5, 1.0, 0.0, -10.0, 0.3, 0.3, 1.0, 0.0, -10.0,
	0.3, 0.1, 1.0, 0.0, -10.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const ROCKET := [
	1.0, 0.9, 1.0, 0.0, 20.0, 0.8, 0.1, 1.0, 0.0, -30.0,
	0.7, 0.1, 1.0, 0.0, -30.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]
const TITLE := [
	0.3, 1.0, 1.0, 0.0, -10.0, 0.3, 0.7, 1.0, 0.0, -10.0,
	0.5, 0.2, 1.0, 0.0, -10.0, 0.0, 0.0, 0.0, 1.0, 0.0,
]


static func for_gun(name: String) -> Array:
	match name:
		"laser":
			return GUN_LASER.duplicate()
		"plasma":
			return GUN_PLASMA.duplicate()
		"rifle":
			return GUN_RIFLE.duplicate()
		"rocket_launcher":
			return GUN_ROCKET_LAUNCHER.duplicate()
		"alien":
			return GUN_ALIEN.duplicate()
		_:
			return GUN_CUSTOM.duplicate()


static func for_module(name: String) -> Array:
	match name:
		"cabin":
			return MODULE_CABIN.duplicate()
		"shield":
			return MODULE_SHIELD.duplicate()
		"shield2":
			return MODULE_SHIELD2.duplicate()
		"fuel":
			return MODULE_FUEL.duplicate()
		_:
			return GUN_CUSTOM.duplicate()


static func alien(galaxy_seed: int) -> Array:
	## Galaxy.recreateTextures : Random.seed(SEED + 1332), puis 6 rnd() pour
	## la matrice de fond, 1 g() pour le tileset, puis 9 rnd() pour aliensColor.
	var rng := AS3R.new(galaxy_seed + 1332)
	for _i in range(6):
		rng.rnd()
	rng.g()
	var matrix: Array = []
	for _row in range(3):
		matrix.append(rng.rnd() * 0.7)
		matrix.append(rng.rnd() * 0.7 + 0.2)
		matrix.append(1.0)
		matrix.append(0.0)
		matrix.append(0.0)
	matrix.append_array([0.0, 0.0, 0.0, 1.0, 0.0])
	return matrix
