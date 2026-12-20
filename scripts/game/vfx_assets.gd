## Sans class_name : une classe globale Godot n'est enregistrée que dans
## .godot/global_script_class_cache.cfg, absent d'un export PCK, donc
## introuvable au chargement (même piège que WaveManager, BossController et
## FarmRun). Le script est exposé par l'autoload `VfxAssets` de project.godot.
## Feuilles d'effets du pack VFX Free Pack : impacts `Effect_SmallHit`,
## `Effect_BigHit` et explosions `Effect_Explosion`, `Effect_Explosion2`.
##
## Les animations 60 fps sont réunies en grille de 7 colonnes, à 50 % de leur
## taille d'origine pour les impacts et à 40 % pour les explosions, avec 2 px
## de marge autour de chaque image. La marge évite que le filtrage linéaire
## tire les pixels d'une image voisine. Chaque image est affichée une fois par
## pas de jeu (60 Hz).

const SMALL_HIT := "small_hit"
const BIG_HIT := "big_hit"
const IMPACT := "impact"
const EXPLOSION_1 := "explosion_1"
const EXPLOSION_2 := "explosion_2"
const COLUMNS := 7
## Chemins des feuilles. Un `load` direct ne marche pas dans un export PCK pour
## un PNG (il n'est pas "importé"), et un `load` fait pendant `_draw` renvoyait
## une texture encore vide au premier impact (rectangle blanc le temps d'une
## image). Les feuilles sont chargées une fois, à la demande, et gardées en cache.
const SHEET_PATHS := {
	SMALL_HIT: "res://assets/sprites/vfx/small_hit.png",
	BIG_HIT: "res://assets/sprites/vfx/big_hit.png",
	IMPACT: "res://assets/sprites/vfx/effect_impact.png",
	EXPLOSION_1: "res://assets/sprites/vfx/explosion_1.png",
	EXPLOSION_2: "res://assets/sprites/vfx/explosion_2.png",
}
static var _sheets: Dictionary = {}
## Demi-diagonale de la cellule par type, calculée une fois : le culling des
## effets n'a pas à refaire la racine carrée à chaque image.
static var _cell_radii: Dictionary = {}
## Taille d'une cellule dans la feuille, marges comprises.
const CELL_SIZES := {
	SMALL_HIT: Vector2(262.0, 235.0),
	BIG_HIT: Vector2(262.0, 268.0),
	IMPACT: Vector2(155.0, 194.0),
	EXPLOSION_1: Vector2(210.0, 210.0),
	EXPLOSION_2: Vector2(146.0, 150.0),
}
const FRAME_COUNTS := {
	SMALL_HIT: 28,
	BIG_HIT: 22,
	IMPACT: 60,
	EXPLOSION_1: 52,
	EXPLOSION_2: 52,
}


static func sheet(kind: String) -> Texture2D:
	if _sheets.has(kind):
		return _sheets[kind] as Texture2D
	var path: Variant = SHEET_PATHS.get(kind, "")
	var texture: Texture2D = null
	if typeof(path) == TYPE_STRING:
		# Le PNG source d'abord (chemin hors PCK), puis la ressource importée :
		# l'ordre qui marche pour les assets ajoutés après l'export, le même que
		# HangarAssets._override_image.
		var image := Image.load_from_file(App.absolute_path(str(path)))
		if (image == null or image.is_empty()) and ResourceLoader.exists(str(path)):
			texture = ResourceLoader.load(str(path), "Texture2D")
		if texture == null and image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	_sheets[kind] = texture
	return texture


static func cell_size(kind: String) -> Vector2:
	return CELL_SIZES.get(kind, Vector2.ZERO)


static func frame_count(kind: String) -> int:
	return int(FRAME_COUNTS.get(kind, 0))


static func cell_radius(kind: String) -> float:
	if _cell_radii.has(kind):
		return float(_cell_radii[kind])
	var radius := cell_size(kind).length() * 0.5
	_cell_radii[kind] = radius
	return radius


static func frame_region(kind: String, index: int) -> Rect2:
	## Rectangle de l'image `index` dans la feuille ; la grille reste ici, pas
	## dans le rendu.
	var cell := cell_size(kind)
	if cell == Vector2.ZERO:
		return Rect2()
	var clamped := clampi(index, 0, frame_count(kind) - 1)
	return Rect2(Vector2(float(clamped % COLUMNS) * cell.x,
		float(clamped / COLUMNS) * cell.y), cell)
