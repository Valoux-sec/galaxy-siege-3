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


## Galaxy.recreateTextures : `private static var tilesets:Array = new
## Array(26, 31, 35, 43)`, soit Tiles_s1 à Tiles_s4 dans l'ordre. Le tirage
## choisit l'index dans cette table, pas l'ID lui-même.
const TILESET_TEXTURE_IDS := [26, 31, 35, 43]


static func tileset_index(galaxy_seed: int) -> int:
	## Galaxy.recreateTextures : `_loc15_ = Random.g() / 117 % tilesets.length`.
	## Le dessin est le premier `g()` après Random.seed(SEED + 1332) et les
	## 6 rnd() de la matrice de fond. Il ne consomme donc pas le RNG du
	## terrain (`Galaxy.generate`) ni celui de la génération : l'empreinte du
	## terrain reste intacte quand on ajoute ce tirage.
	var rng := AS3R.new(galaxy_seed + 1332)
	for _i in range(6):
		rng.rnd()
	var draw := rng.g()
	return int(float(draw) / 117.0) % TILESET_TEXTURE_IDS.size()


static func grayscale(matrix: Array) -> Array:
	## Galaxy.aplyColorsToTexture : matrice d'archive quand `isGrayScale` est
	## vrai (fiche de planète). Les lignes 0/1/2 sont moyennées puis
	## recombinées en gris-vert, comme dans l'original.
	if matrix.size() < 15:
		return matrix.duplicate()
	var r := (float(matrix[0]) + float(matrix[5]) + float(matrix[10])) / 3.0
	var g := (float(matrix[1]) + float(matrix[6]) + float(matrix[11])) / 3.0
	var b := (float(matrix[2]) + float(matrix[7]) + float(matrix[12])) / 3.0
	return [
		r * 0.5, g * 0.5, b * 0.5, 0.0, 0.0,
		r * 2.0, g * 2.0, b * 2.0, 0.0, 0.0,
		r * 0.5, g * 0.5, b * 0.5, 0.0, 0.0,
		0.0, 0.0, 0.0, 1.0, 0.0,
	]


static func alien(galaxy_seed: int) -> Array:
	## Galaxy.recreateTextures : Random.seed(SEED + 1332), puis 6 rnd() pour
	## la matrice de fond, 1 g() pour le tileset, puis 9 rnd() pour aliensColor.
	var rng := AS3R.new(galaxy_seed + 1332)
	for _i in range(6):
		rng.rnd()
	# Dessin du tileset : consumé pour avancer le flux, valeur inutile ici.
	# `tileset_index()` refait le même tirage depuis la graine.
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
