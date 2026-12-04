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
##
## Limite documentée : `BitmapData.perlinNoise` de Flash n'est pas reproduit
## au bit près. Le bruit ci-dessous est un fBm déterministe utilisant le même
## nombre d'octaves et le même seuil, mais pas le même générateur interne Adobe.
## Les dimensions, bornes, corridor et autotiles sont, eux, ceux du jeu.

const CELL := 50
const THRESHOLD := 13
const CORRIDOR_HALF := 4
const START_ROW := 4

var width := 0
var height := 0
var seed := 0
var level := 0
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
	level = level_number
	seed = seed_value
	rng.set_seed(seed_value)
	width = 18 + mini(8, int(level / 10))
	height = _height_for_level(level, rng)
	octaves = 5 + rng.g() % 8
	noise_seed = rng.g()
	ground.clear()
	tiles.clear()
	for x in range(width):
		ground.append(PackedByteArray())
		tiles.append(PackedByteArray())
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
	var value := _fbm(float(x), float(y), octaves, noise_seed)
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
		total += _value_noise(x * frequency, y * frequency, sample_seed + octave * 131) * amplitude
		normalizer += amplitude
		amplitude *= 0.5
		frequency *= 2.0
	return total / maxf(normalizer, 0.0001)


func _value_noise(x: float, y: float, sample_seed: int) -> float:
	var x0 := floori(x)
	var y0 := floori(y)
	var tx := x - float(x0)
	var ty := y - float(y0)
	var sx := tx * tx * (3.0 - 2.0 * tx)
	var sy := ty * ty * (3.0 - 2.0 * ty)
	var n00 := _hash01(x0, y0, sample_seed)
	var n10 := _hash01(x0 + 1, y0, sample_seed)
	var n01 := _hash01(x0, y0 + 1, sample_seed)
	var n11 := _hash01(x0 + 1, y0 + 1, sample_seed)
	var nx0 := lerpf(n00, n10, sx)
	var nx1 := lerpf(n01, n11, sx)
	return lerpf(nx0, nx1, sy)


func _hash01(x: int, y: int, sample_seed: int) -> float:
	var h := (x * 374761393 + y * 668265263 + sample_seed * 69069) & 0xFFFFFFFF
	h = (h ^ (h >> 13)) & 0xFFFFFFFF
	h = (h * 1274126177) & 0xFFFFFFFF
	h = (h ^ (h >> 16)) & 0xFFFFFFFF
	return float(h & 0xFFFF) / 65535.0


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
		"octaves": octaves,
		"noiseSeed": noise_seed,
		"solidCells": solid_cells,
		"clearedIsolated": cleared_isolated,
		"fingerprint": fingerprint(),
		"worldSize": [width * CELL, height * CELL],
	}
