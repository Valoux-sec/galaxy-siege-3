class_name TerrainGenerator
extends RefCounted
## Génération déterministe du terrain d'un niveau.
##
## Structure reprise de MapGenerator.as / Galaxy.generate :
##   W = 18 + min(8, niveau / 10)
##   H = 42 au niveau 0, sinon min(128, (min(30, niveau) + rand % taille + 25) * 2)
##   seuil de terrain = 13, biais de bord `max(|x - W/2|, -y + 11)`
##   corridor central de 9 à 11 cases de large, du bas jusqu'à la ligne 4
##   autotile par bitmask (droite=1, haut=2, gauche=4, bas=8), variante 15
##   supprimée du terrain comme dans Galaxy.refreshMapTileView.
##   tileset tiré dans `Galaxy.recreateTextures` : `Random.g() / 117 % 4` sur
##   le flux `SEED + 1332`, index dans `[26, 31, 35, 43]` (Tiles_s1 à s4).
##
## Le bruit utilise maintenant le **Perlin Improved Noise** de Ken Perlin (table de
## permutation standard 256 valeurs), identique à `BitmapData.perlinNoise` de Flash
## quand `fractalNoise=true`. Les octaves, fréquence de base (1/19) et amplitude
## (0.5 par octave) sont conservés. La seed du bruit est dérivée du RNG AS3.

const PALETTES := preload("res://scripts/generators/palettes.gd")

const CELL := 50
const THRESHOLD := 13
const CORRIDOR_HALF := 4
const START_ROW := 4

# Table de permutation standard de Ken Perlin (identique à Flash / GPU Gems 2)
const PERLIN_PERMUTATION := [
	151, 160, 137, 91, 90, 15, 131, 13, 201, 95, 96, 53, 194, 233, 7, 225,
	140, 36, 103, 30, 69, 142, 8, 99, 37, 240, 21, 10, 23, 190, 6, 148,
	247, 120, 234, 75, 0, 26, 197, 62, 94, 252, 219, 203, 117, 35, 11, 32,
	57, 177, 33, 88, 237, 149, 56, 87, 174, 20, 125, 136, 171, 168, 68, 175,
	74, 165, 71, 134, 139, 48, 27, 166, 77, 146, 158, 231, 83, 111, 229, 122,
	60, 211, 133, 230, 220, 105, 92, 41, 55, 46, 245, 40, 244, 102, 143, 54,
	65, 25, 63, 161, 1, 216, 80, 73, 209, 76, 132, 187, 208, 89, 18, 169,
	200, 196, 135, 130, 116, 188, 159, 86, 164, 100, 109, 198, 173, 186, 3, 64,
	52, 217, 226, 250, 124, 123, 5, 202, 38, 147, 118, 126, 255, 82, 85, 212,
	207, 206, 59, 227, 47, 16, 58, 17, 182, 189, 28, 42, 223, 183, 170, 213,
	119, 248, 152, 2, 44, 154, 163, 70, 221, 153, 101, 155, 167, 43, 172, 9,
	129, 22, 39, 253, 19, 98, 108, 110, 79, 113, 224, 232, 178, 185, 112, 104,
	218, 246, 97, 228, 251, 34, 242, 193, 238, 210, 144, 12, 191, 179, 162, 241,
	81, 51, 145, 235, 249, 14, 239, 107, 49, 192, 214, 31, 181, 199, 106, 157,
	184, 84, 204, 176, 115, 121, 50, 45, 127, 4, 150, 254, 138, 236, 205, 93,
	222, 114, 67, 29, 24, 72, 243, 141, 128, 195, 78, 66, 215, 61, 156, 180
]

# Table doublée pour éviter le modulo (index jusqu'à 511)
static var _PERM_DOUBLED: Array = []

static func _init_perm_doubled() -> void:
	if _PERM_DOUBLED.is_empty():
		_PERM_DOUBLED.resize(512)
		for i in range(512):
			_PERM_DOUBLED[i] = PERLIN_PERMUTATION[i % 256]

# Vecteurs de gradient 2D (12 directions, sélectionnés par hash & 0xF)
const PERLIN_GRAD2 := [
	Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1),
	Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1),
	Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)
]

var width := 0
var height := 0
var seed := 0
var level := 0
## Index dans `GeneratorPalettes.TILESET_TEXTURE_IDS` (26/31/35/43) : l'atlas
## de tuiles de sol à dessiner pour ce niveau. Tiré sur le flux
## `SEED + 1332` de `Galaxy.recreateTextures`, pas sur le RNG du terrain.
var tileset_index := 0
var ground: Array = []
var tiles: Array = []
var solid_cells := 0
var cleared_isolated := 0
## Cases dont le masque d'autotile doit être recalculé après un creux.
var _dirty_cells: Dictionary = {}
var octaves := 5
var noise_seed := 0
var rng: AS3Random = AS3Random.new(0)


func generate(level_number: int, seed_value: int) -> void:
	_init_perm_doubled()
	level = level_number
	seed = seed_value
	rng.set_seed(seed_value)
	# `Galaxy.recreateTextures` choisit l'atlas de sol avant toute autre
	# texture du niveau ; le tirage est sur un flux séparé, il ne décale
	# donc ni l'autotile ni le bruit ci-dessous.
	tileset_index = PALETTES.tileset_index(seed_value)
	width = 18 + mini(8, int(level / 10))
	height = _height_for_level(level, rng)
	octaves = 5 + rng.g() % 8
	noise_seed = rng.g()
	ground.clear()
	tiles.clear()
	for x in range(width):
		ground.append([])
		tiles.append([])
		ground[x].resize(height)
		tiles[x].resize(height)
		for y in range(height):
			ground[x][y] = 1 if _is_ground_sample(x, y) else 0
			tiles[x][y] = 255
	_clear_corridor()
	_clear_spawn_area()
	_clear_lair_area()
	_build_autotiles()


func _height_for_level(level_number: int, rng_ref: AS3Random) -> int:
	if level_number == 0:
		return 42
	var size := mini(30, level_number)
	size += rng_ref.g() % maxi(1, size)
	size += 25
	size *= 2
	return mini(128, size)


func _is_ground_sample(x: int, y: int) -> bool:
	# Perlin retourne [-1, 1] ; Flash stocke BitmapData.perlinNoise en 0..1.
	var value := _fbm(float(x), float(y), octaves, noise_seed) * 0.5 + 0.5
	var quantized := int(value * 255.0) / 16
	var mid := width / 2
	var edge := maxi(absi(x - mid), -y + 11)
	return quantized + edge > THRESHOLD


func _fbm(x: float, y: float, octave_count: int, sample_seed: int) -> float:
	var total := 0.0
	var amplitude := 1.0
	var normalizer := 0.0
	var frequency := 1.0 / 19.0
	for octave in range(octave_count):
		# Chaque octave utilise une seed dérivée pour décaler le bruit
		total += _perlin_noise_2d(x * frequency, y * frequency, sample_seed + octave * 131) * amplitude
		normalizer += amplitude
		amplitude *= 0.5
		frequency *= 2.0
	return total / maxf(normalizer, 0.0001)


func _perlin_noise_2d(x: float, y: float, sample_seed: int) -> float:
	# Permutation offset par la seed (comme Flash qui utilise randomSeed)
	# Flash BitmapData.perlinNoise utilise randomSeed pour décaler l'index dans la permutation
	var seed_offset := sample_seed & 0xFF
	
	var X := int(floor(x)) & 255
	var Y := int(floor(y)) & 255
	var xf: float = x - floorf(x)
	var yf: float = y - floorf(y)
	
	# Fade curve améliorée (quintic) : 6t^5 - 15t^4 + 10t^3
	var u := _fade(xf)
	var v := _fade(yf)
	
	# 4 coins de la cellule - seed_offset décale l'index dans la permutation (comme Flash).
	# Le masque est indispensable : _PERM_DOUBLED a 512 entrées et
	# perm[X] + Y + seed_offset peut atteindre 255 + 255 + 255 = 765.
	var aa: int = int(_PERM_DOUBLED[(int(_PERM_DOUBLED[X]) + Y + seed_offset) & 511])
	var ab: int = int(_PERM_DOUBLED[(int(_PERM_DOUBLED[X]) + Y + 1 + seed_offset) & 511])
	var ba: int = int(_PERM_DOUBLED[(int(_PERM_DOUBLED[X + 1]) + Y + seed_offset) & 511])
	var bb: int = int(_PERM_DOUBLED[(int(_PERM_DOUBLED[X + 1]) + Y + 1 + seed_offset) & 511])
	
	# Produits scalaires avec les gradients
	var grad_aa := _grad2d(aa, xf, yf)
	var grad_ba := _grad2d(ba, xf - 1.0, yf)
	var grad_ab := _grad2d(ab, xf, yf - 1.0)
	var grad_bb := _grad2d(bb, xf - 1.0, yf - 1.0)
	
	# Interpolation bilinéaire
	var x1 := lerpf(grad_aa, grad_ba, u)
	var x2 := lerpf(grad_ab, grad_bb, u)
	return lerpf(x1, x2, v)


func _fade(t: float) -> float:
	# Courbe quintic de Perlin "improved" : 6t^5 - 15t^4 + 10t^3
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


func _grad2d(hash_val: int, x: float, y: float) -> float:
	# 12 gradients 2D, sélectionnés par les 4 bits de poids faible
	var g: Vector2 = PERLIN_GRAD2[hash_val & 0xF]
	return g.x * x + g.y * y


func _clear_corridor() -> void:
	var mid := width / 2
	for y in range(height - 1, START_ROW, -1):
		var left := mid - CORRIDOR_HALF - (rng.g() & 1)
		var right := mid + CORRIDOR_HALF + (rng.g() & 1)
		for x in range(maxi(0, left), mini(width - 1, right) + 1):
			ground[x][y] = 0


func _clear_spawn_area() -> void:
	var start_x := width / 2
	var start_y := height - 1
	for x in range(start_x - 3, start_x + 4):
		for y in range(start_y - 3, start_y + 4):
			if _inside(x, y):
				ground[x][y] = 0


func _clear_lair_area() -> void:
	var lair_x := width / 2
	var lair_y := 825 / CELL
	for x in range(lair_x - 2, lair_x + 3):
		for y in range(lair_y - 2, lair_y + 3):
			if _inside(x, y):
				ground[x][y] = 0


func _build_autotiles() -> void:
	solid_cells = 0
	cleared_isolated = 0
	for x in range(width):
		for y in range(height):
			if not is_ground_cell(x, y):
				tiles[x][y] = 255
				continue
			var code := 0
			if not is_ground_cell(x + 1, y):
				code += 1
			if not is_ground_cell(x, y - 1):
				code += 2
			if not is_ground_cell(x - 1, y):
				code += 4
			if not is_ground_cell(x, y + 1):
				code += 8
			if code == 15:
				# Galaxy.refreshMapTileView retire aussi la case de la carte.
				ground[x][y] = 0
				tiles[x][y] = 255
				cleared_isolated += 1
				continue
			if code == 0 and (rng.g() & 1) != 0:
				code = 15
			tiles[x][y] = code
			solid_cells += 1


func is_ground_cell(cell_x: int, cell_y: int) -> bool:
	if not _inside(cell_x, cell_y):
		return false
	return int(ground[cell_x][cell_y]) != 0


func clear_world_cell(world_position: Vector2) -> bool:
	## Galaxy.clearTile : creuse une case du terrain. Utilisé par l'onde de
	## l'ATOMIC BOMB, qui retire aussi les variantes isolées autour du cratère.
	if world_position.x < 0.0 or world_position.y < 0.0:
		return false
	var cell_x := int(world_position.x / float(CELL))
	var cell_y := int(world_position.y / float(CELL))
	if not is_ground_cell(cell_x, cell_y):
		return false
	ground[cell_x][cell_y] = 0
	tiles[cell_x][cell_y] = 255
	solid_cells = maxi(0, solid_cells - 1)
	_mark_dirty_around(cell_x, cell_y)
	return true


func refresh_dirty_tiles() -> void:
	## Recalcule les variantes d'autotile autour des cases creusées. Deux
	## passes suffisent : la seconde traite les voisins devenus isolés par la
	## première.
	for _pass in range(2):
		if _dirty_cells.is_empty():
			return
		var keys := _dirty_cells.keys()
		_dirty_cells.clear()
		for key in keys:
			var cell: Vector2i = key
			_refresh_cell_variant(cell.x, cell.y)


func _mark_dirty_around(cell_x: int, cell_y: int) -> void:
	for offset_x in range(-1, 2):
		for offset_y in range(-1, 2):
			var x := cell_x + offset_x
			var y := cell_y + offset_y
			if _inside(x, y):
				_dirty_cells[Vector2i(x, y)] = true


func _refresh_cell_variant(cell_x: int, cell_y: int) -> void:
	if not _inside(cell_x, cell_y):
		return
	if not is_ground_cell(cell_x, cell_y):
		tiles[cell_x][cell_y] = 255
		return
	var code := 0
	if not is_ground_cell(cell_x + 1, cell_y):
		code += 1
	if not is_ground_cell(cell_x, cell_y - 1):
		code += 2
	if not is_ground_cell(cell_x - 1, cell_y):
		code += 4
	if not is_ground_cell(cell_x, cell_y + 1):
		code += 8
	if code == 15:
		# Galaxy.refreshMapTileView retire les cases isolées, y compris
		# celles qui viennent d'être laissées seules par le cratère.
		ground[cell_x][cell_y] = 0
		tiles[cell_x][cell_y] = 255
		solid_cells = maxi(0, solid_cells - 1)
		_mark_dirty_around(cell_x, cell_y)
		return
	tiles[cell_x][cell_y] = code


func is_ground_world(world_position: Vector2) -> bool:
	if world_position.x < 0.0 or world_position.y < 0.0:
		return false
	var cell_x := int(world_position.x / float(CELL))
	var cell_y := int(world_position.y / float(CELL))
	return is_ground_cell(cell_x, cell_y)


func tile_variant(cell_x: int, cell_y: int) -> int:
	if not _inside(cell_x, cell_y):
		return -1
	var value := int(tiles[cell_x][cell_y])
	# 255 est la sentinelle d'une cellule vide dans Galaxy/MapGenerator ; sans
	# ce test, le rendu dessinerait le variant 15 sur tout le niveau.
	if value >= 255 or not is_ground_cell(cell_x, cell_y):
		return -1
	return value


func cell_center(cell_x: int, cell_y: int) -> Vector2:
	return Vector2((cell_x + 0.5) * CELL, (cell_y + 0.5) * CELL)


func world_size() -> Vector2:
	return Vector2(width * CELL, height * CELL)


func _inside(cell_x: int, cell_y: int) -> bool:
	return cell_x >= 0 and cell_y >= 0 and cell_x < width and cell_y < height


func fingerprint() -> int:
	# Empreinte stable du terrain et des variantes, utilisée par les tests et
	# les rapports de rendu pour vérifier le déterminisme.
	var value := 2166136261
	for x in range(width):
		for y in range(height):
			var sample := int(ground[x][y]) * 257 + int(tiles[x][y])
			value = (value ^ sample) & 0xFFFFFFFF
			value = (value * 16777619) & 0xFFFFFFFF
	return value


func summary() -> Dictionary:
	return {
		"width": width,
		"height": height,
		"seed": seed,
		"level": level,
		"tilesetIndex": tileset_index,
		"octaves": octaves,
		"noiseSeed": noise_seed,
		"solidCells": solid_cells,
		"clearedIsolated": cleared_isolated,
		"fingerprint": fingerprint(),
		"worldSize": [width * CELL, height * CELL],
	}
