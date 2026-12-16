extends Control
## Décor HD de l'écran `details` : une nébuleuse du jeu, une grille discrète
## et des planètes HD de la carte. Remplace la scène SWF d'origine, dont les
## planètes et le fond étaient en 820 x 480.
##
## Pas de `class_name` (même raison que les autres écrans).

const PLANET_TEXTURE := 96
const MOON_FRAME := 4
## La fiche occupe la gauche : la planète générée reste seule à droite.
const MAIN_CENTER := Vector2(590, 250)
## 200 px de scène : la source HD de la planète (449 px) reste nette à 1080p.
const MAIN_SIZE := 200.0
const MOON_CENTER := Vector2(736, 104)
const MOON_SIZE := 76.0
## La graine du niveau choisit la nébuleuse, comme `Background.seed(SEED)`
## dans `PlanetDetails.onShow` : le fond n'est plus fixe, et deux graines
## différentes peuvent choisir deux nébuleuses différentes.
const TILE_SIZE := 512.0
const NEBULA_SOURCE_MAX := 2048
const GRID_STEP := 64.0
const GRID_COLOR := Color(0.35, 0.58, 0.82, 0.10)
const SPACE_TINT := Color(0.72, 0.84, 1.0, 1.0)
const VEIL_COLOR := Color(0.02, 0.04, 0.08, 0.20)

## Nébuleuses préparées (bornées à 2048 px, mipmaps), partagées entre les
## ouvertures de la fiche : la même graine réutilise la texture et son envoi GPU.
static var _nebula_cache: Dictionary = {}

var _glow_texture: GradientTexture2D = null
var _nebula_texture: ImageTexture = null
## Graine du niveau (`GameplayScene.xyToSeed`), appliquée par `set_seed`.
var seed_value := 0
## Index réellement chargé, pas seulement recalculé depuis la graine.
var nebula_index := -1
## Image de la planète lue sur la carte (LevelSelector.init).
var planet_frame := 0


func set_seed(value: int) -> void:
	## `PlanetDetails.onShow` : `bg.seed(SEED)` avec `SEED = xyToSeed(lX, lY)`.
	var next := maxi(0, value)
	if next == seed_value and _nebula_texture != null:
		return
	seed_value = next
	_nebula_texture = _make_nebula_texture()
	queue_redraw()


func current_nebula_index() -> int:
	return nebula_index


func set_planet(frame: int) -> void:
	planet_frame = maxi(0, frame)
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	_glow_texture = _make_glow_texture()
	_nebula_texture = _make_nebula_texture()


func _make_glow_texture() -> GradientTexture2D:
	## Dégradé radial : un halo lisse, sans les cercles visibles de `draw_circle`.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.30))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 256
	glow.height = 256
	return glow


func _make_nebula_texture() -> ImageTexture:
	## Même préparation que le fond des niveaux : source bornée à 2048 px et
	## mipmaps, pour un fond 1080p lisse et sans scintillement. La graine sert
	## de clé de décor : approximation discrète du décor seedé AS3
	## (`Random.seed(SEED)`).
	nebula_index = HangarAssets.nebula_index(seed_value)
	if _nebula_cache.has(nebula_index):
		return _nebula_cache[nebula_index] as ImageTexture
	var source := HangarAssets.nebula_art(seed_value)
	if source == null:
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	if image.get_width() > NEBULA_SOURCE_MAX:
		var ratio := float(NEBULA_SOURCE_MAX) / float(image.get_width())
		image.resize(NEBULA_SOURCE_MAX,
			maxi(1, roundi(float(image.get_height()) * ratio)),
			Image.INTERPOLATE_LANCZOS)
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_nebula_cache[nebula_index] = texture
	return texture


func _draw() -> void:
	_draw_nebula()
	_draw_grid()
	_draw_planet(MAIN_CENTER, MAIN_SIZE, planet_frame, Color(0.78, 0.92, 1.0, 1.0))
	_draw_planet(MOON_CENTER, MOON_SIZE, MOON_FRAME, Color(0.68, 0.84, 0.96, 0.92))


func _draw_nebula() -> void:
	if _nebula_texture == null:
		draw_rect(Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE)), Color("#080d18"))
		return
	# Deux tuiles de 512 px couvrent les 820 px de scène ; une seule rangée
	# suffit pour 480 px.
	for column in range(0, 2):
		draw_texture_rect(_nebula_texture,
			Rect2(column * TILE_SIZE, 0.0, TILE_SIZE, TILE_SIZE),
			false, SPACE_TINT)
	draw_rect(Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE)), VEIL_COLOR)


func _draw_grid() -> void:
	var size := Vector2(App.STAGE_SIZE)
	for x in range(0, int(size.x) + 1, int(GRID_STEP)):
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID_COLOR, 1.0)
	for y in range(0, int(size.y) + 1, int(GRID_STEP)):
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID_COLOR, 1.0)


func _draw_planet(center: Vector2, diameter: float, frame: int, tint: Color) -> void:
	var texture := HangarAssets.texture(PLANET_TEXTURE, frame)
	if texture == null:
		return
	var natural := texture.get_size()
	var scale_value := diameter / maxf(natural.x, natural.y)
	# Halo doux derrière la planète.
	if _glow_texture != null:
		var radius := diameter * 0.85
		draw_texture_rect(_glow_texture, Rect2(center - Vector2(radius, radius),
			Vector2(radius * 2.0, radius * 2.0)), false, tint)
	# Anneau fin, dessiné derrière la planète.
	draw_set_transform(center, -0.26, Vector2(1.0, 0.28))
	draw_arc(Vector2.ZERO, diameter * 0.68, 0.0, TAU, 128,
		Color(0.55, 0.8, 1.0, 0.28), 1.6, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(center, 0.0, Vector2.ONE * scale_value)
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
