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

## Huit ambiances de secteur, une par tranche de 16 niveaux (0-15, 16-31, ...
## 112-127). Chaque ambiance teinte le fond de jeu, la nébuleuse secondaire,
## la bande de sol et les tuiles de bordure. Les couleurs restent assez
## claires pour être multipliées avec les textures existantes.
const ZONE_LEVELS := 16
const ZONE_PALETTES := [
	{
		"name": "cyan",
		"primary": Color(0.84, 0.94, 1.0),
		"accent": Color(0.24, 0.80, 1.0),
		"ground": Color(0.06, 0.16, 0.22),
		"borders": [Color(0.55, 0.94, 1.0), Color(0.30, 0.72, 0.96),
			Color(0.68, 1.0, 0.95), Color(0.38, 0.86, 0.92)],
	},
	{
		"name": "violet",
		"primary": Color(0.93, 0.86, 1.0),
		"accent": Color(0.74, 0.36, 1.0),
		"ground": Color(0.12, 0.07, 0.19),
		"borders": [Color(0.84, 0.62, 1.0), Color(0.98, 0.48, 0.92),
			Color(0.72, 0.70, 1.0), Color(0.64, 0.50, 0.98)],
	},
	{
		"name": "emerald",
		"primary": Color(0.84, 1.0, 0.91),
		"accent": Color(0.22, 0.95, 0.60),
		"ground": Color(0.05, 0.16, 0.12),
		"borders": [Color(0.48, 1.0, 0.72), Color(0.70, 0.98, 0.52),
			Color(0.36, 0.90, 0.78), Color(0.60, 0.94, 0.84)],
	},
	{
		"name": "amber",
		"primary": Color(1.0, 0.92, 0.82),
		"accent": Color(1.0, 0.58, 0.20),
		"ground": Color(0.18, 0.11, 0.06),
		"borders": [Color(1.0, 0.74, 0.34), Color(1.0, 0.56, 0.32),
			Color(1.0, 0.86, 0.48), Color(0.98, 0.64, 0.44)],
	},
	{
		"name": "crimson",
		"primary": Color(1.0, 0.84, 0.88),
		"accent": Color(1.0, 0.24, 0.40),
		"ground": Color(0.18, 0.06, 0.10),
		"borders": [Color(1.0, 0.48, 0.56), Color(1.0, 0.66, 0.44),
			Color(0.98, 0.36, 0.62), Color(1.0, 0.58, 0.72)],
	},
	{
		"name": "solar",
		"primary": Color(1.0, 0.97, 0.80),
		"accent": Color(1.0, 0.86, 0.24),
		"ground": Color(0.17, 0.14, 0.06),
		"borders": [Color(1.0, 0.92, 0.44), Color(0.96, 0.98, 0.52),
			Color(1.0, 0.78, 0.42), Color(0.86, 0.96, 0.58)],
	},
	{
		"name": "ice",
		"primary": Color(0.88, 0.93, 1.0),
		"accent": Color(0.52, 0.72, 1.0),
		"ground": Color(0.07, 0.11, 0.19),
		"borders": [Color(0.74, 0.88, 1.0), Color(0.56, 0.72, 0.98),
			Color(0.86, 0.96, 1.0), Color(0.62, 0.84, 0.96)],
	},
	{
		"name": "royal",
		"primary": Color(0.89, 0.84, 1.0),
		"accent": Color(0.48, 0.28, 0.96),
		"ground": Color(0.10, 0.07, 0.18),
		"borders": [Color(0.68, 0.60, 1.0), Color(0.84, 0.52, 0.98),
			Color(0.58, 0.72, 1.0), Color(0.74, 0.66, 1.0)],
	},
]


static func zone_index(level_number: int) -> int:
	## Tranche de 16 niveaux, bornée à la campagne (128 niveaux, 8 ambiances).
	return clampi(int(floor(float(level_number) / float(ZONE_LEVELS))),
		0, ZONE_PALETTES.size() - 1)


static func zone_palette(level_number: int) -> Dictionary:
	return ZONE_PALETTES[zone_index(level_number)] as Dictionary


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
