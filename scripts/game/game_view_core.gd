extends Control
## Feuilles VFX : chargées par preload, pas par autoload ni class_name
## (un autoload nommé comme la classe est refusé, et un class_name n'est
## pas enregistré dans un export PCK).
const VFX := preload("res://scripts/game/vfx_assets.gd")
## Kit de calques animés des tourelles 60/61/62 (même source que les écrans
## statiques : `HangarAssets` construit les couches, `GameView` les anime).
const TURRET_KIT := preload("res://scripts/game/turret_kit.gd")
## Galerie des palettes et des atlas de sol : le tirage du tileset vient de
## `Galaxy.recreateTextures`, donc de la même source que les teintes d'aliens.
const PALETTES := preload("res://scripts/generators/palettes.gd")
## Rendu du monde de jeu : décor, terrain, vaisseau, projectiles et ressources.
##
## Les images viennent de l'APK via `HangarAssets.texture` ; les modules
## réutilisent les textures générées à l'étape 2. Les impacts et explosions
## utilisent les feuilles du pack VFX via `VfxAssets`. Le rendu est séparé de
## la simulation : `GameView` ne modifie jamais l'état du contrôleur.

const CELL := 50.0
const TILE_DRAW := 64.0
## Grille logique des atlas Tiles_s1..s4 : 8 × 2 cadres de 64 px (tuile de
## 50 px + 7 px de débord de chaque côté). L'export HD rogne les bords
## transparents de l'atlas : il faut découper sur cette grille logique, pas
## sur la taille réelle du PNG (sinon les cadres glissent et se coupent).
const TERRAIN_ATLAS_COLUMNS := 8
const TERRAIN_TILE_SOURCE := 64.0
## Décalage (px logiques) entre le bord gauche/haut de la feuille 512 × 128
## d'origine et le PNG exporté par FFDec, pour Tiles_s1..s4. L'export recadre
## chaque atlas sur son contenu : sans ce recalage, les tuiles glissent par
## rapport aux cases de 50 px (bords des tuiles à bosse décalés des carrées).
const TERRAIN_ATLAS_CROPS := [
	Vector2(5.5, 0.0), Vector2(6.0, 1.0), Vector2(5.5, -2.5), Vector2(4.95, 5.3),
]
## Les sprites de modules viennent du jeu d'origine, où le vaisseau pointe
## vers la droite. En jeu il pointe vers le haut : on compense d'un quart de
## tour vers la gauche. Les flammes ont déjà leur propre compensation.
const MODULE_ART_ROTATION := -PI / 2.0
## Bits du plan de dessin mémorisé d'un module (voir `_build_module_plan`).
const PLAN_ROCKET := 1
const PLAN_GRABBER := 2
const PLAN_BUTTON := 4
const PLAN_WEAPON := 8
## Couche du kit 60/61/62 : le groupe est dessiné une fois par `TURRET_KIT.draw`
## au premier calque rencontré (ordre z du plan : foyer, canons, socle, effets).
const PLAN_KIT := 16
const PLAN_PIVOT := 32
const PLAN_ROTOR := 64
const EQUIPMENT := preload("res://scripts/hangar/equipment.gd")
## Fenêtre maximale (en pas de jeu) du télégraphe de chargement des tourelles
## 60/61/62 : l'anneau du kit apparaît quand la cible est acquise et que le
## tir est proche. La fenêtre vaut la moitié du cooldown, plafonnée à 16 frames
## et jamais moins de 4 (les tirs rapides gardent une charge lisible).
const KIT_CHARGE_FRAMES := 16.0
## Barre de vie du cœur alien. La caméra du boss cadre le cœur à (375, 40) :
## la barre est placée sous le sprite, sinon elle sort de l'écran par le haut.
const BOSS_BAR_SIZE := Vector2(120.0, 7.0)
const BOSS_BAR_OFFSET := Vector2(0.0, 40.0)
## Résolution maximale gardée pour une tuile de nébuleuse. La tuile est dessinée
## sur 512 px logiques, soit ~1200 px physiques à 1080p : une source 2048 garde
## du détail au lieu d'être réduite à 512 puis agrandie 2,3x (l'ancien flou).
const SPACE_TILE_SOURCE_MAX := 2048
## Formes déterministes des astéroïdes (8 sommets, multiplicateurs de rayon).
## Aucune texture : quelques polygones suffisent, même en profil faible.
const ASTEROID_SHAPES := [
	[1.0, 0.86, 1.06, 0.82, 0.94, 1.1, 0.84, 0.9],
	[0.9, 1.05, 0.8, 0.98, 1.08, 0.86, 1.0, 0.88],
	[1.05, 0.9, 0.96, 1.08, 0.82, 0.94, 1.04, 0.86],
	[0.86, 0.94, 1.1, 0.88, 1.0, 0.84, 1.06, 0.96],
	[0.95, 1.08, 0.84, 1.0, 0.9, 1.04, 0.86, 0.94],
	[1.0, 0.84, 0.98, 1.06, 0.88, 0.92, 1.1, 0.86],
]
const ASTEROID_FILL := Color(0.24, 0.21, 0.24, 0.97)
const ASTEROID_FACET := Color(0.38, 0.32, 0.31, 0.92)
const ASTEROID_OUTLINE := Color(0.88, 0.76, 0.64, 0.88)
const ASTEROID_CRATER := Color(0.17, 0.15, 0.18, 0.85)

var controller: GameController = null
var show_debug := false
## Marge de décor ajoutée de chaque côté du cadre de jeu 820 x 480 quand le
## stage étend sa largeur logique (mobile 20:9) : le fond, les planètes et le
## terrain débordent dans les marges, la simulation reste dans le cadre.
var backdrop_margin := 0.0
var _planets: Array = []
var _planet_seed := -1

var _space_texture: Texture2D = null
var _space_accent_texture: Texture2D = null
var _space_texture_level := -1
## Caches de rendu : couches de modules, tailles logiques des textures,
## maillage et variantes du terrain, cellules de liens du vaisseau.
var _layers_cache: Dictionary = {}
var _display_sizes: Dictionary = {}
var _texture_rects: Dictionary = {}
var _terrain_frames_cache: Dictionary = {}
## Atlas de terrain colorisable (luminance neutre), dérivé une fois par atlas :
## les tuiles rouges d'origine ne peuvent pas recevoir une teinte cyan ou
## verte par simple multiplication.
## Cache partagé entre les vues : le même atlas de secteur (2010 x 469)
## coûtait 365 ms de conversion par pixel à chaque nouvelle partie.
static var _terrain_variation_cache: Dictionary = {}
## Angles de base des sommets d'astéroïdes, calculés une fois par nombre de
## sommets (tous les contours ont 8 sommets).
static var _asteroid_angle_cache: Dictionary = {}
## Cache LRU des nébuleuses retraitées (2048 px + mipmaps) : deux entrées
## gardent la principale et l'accent d'un secteur, toujours demandés ensemble
## par `_ensure_space_texture()`, sans recalculer 35 ms à chaque lancement.
## Sources 1024 px : ~6 Mo par texture avec mipmaps, y compris sur mobile.
const NEBULA_CACHE_LIMIT := 2
static var _nebula_processed_cache: Dictionary = {}
var _link_cells: Array[Vector2i] = []
var _link_offsets: Array[Vector2] = []
var _link_frames: PackedInt32Array = PackedInt32Array()
## Caches de rendu par image : modules du bas et bas visuel des modules ne
## changent qu'à l'achat, à la vente ou à une amélioration. Le cache des
## variantes de terrain est reconstruit quand le terrain change.
var _engine_base_modules: Array = []
var _engine_modules_cache: Array = []
var _engine_bottoms_cache: Array = []
var _engine_modules_valid := false
var _engine_order_rotation := 0.0
var _engine_order_valid := false
var _module_bottom_cache: Dictionary = {}
var _terrain_grid_terrain: Object = null
var _terrain_grid_revision := -1
var _terrain_grid_extended := false
var _terrain_grid_width := -1
var _terrain_grid_height := -1
var _terrain_grid_rows: Array = []
var _terrain_draw_terrain: Object = null
var _terrain_draw_revision := -1
var _terrain_draw_extended := false
var _terrain_draw_width := -1
var _terrain_draw_height := -1
var _terrain_draw_atlas_index := -999
var _terrain_draw_atlas: Texture2D = null
var _terrain_draw_tiles: Array = []
var _terrain_draw_rows: PackedInt32Array = PackedInt32Array()
var _terrain_draw_starts: PackedInt32Array = PackedInt32Array()
var _star_dust_seed := -1
var _star_dust_stars: Array = []
var _star_dust_mesh_cache: Dictionary = {}
var _resource_glow_level := -1
var _resource_glow_color := Color.WHITE
var _held_resources_cache: Array = []




func _base_level() -> int:
	## Niveau global du vaisseau : le châssis des modules le suit, pas leur
	## niveau propre (comme le hangar et la boutique).
	if controller != null and controller.ship != null \
			and controller.ship.source_state != null:
		return controller.ship.source_state.ship_level
	return 1



func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# La base, la cabine et le module détruit sont des PNG haute résolution
	# réduits au dessin : les mipmaps évitent le scintillement.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	set_process(true)



func set_controller(value: GameController) -> void:
	controller = value
	_planet_seed = -1
	_space_texture = null
	_space_accent_texture = null
	_space_texture_level = -1
	_layers_cache.clear()
	_display_sizes.clear()
	_texture_rects.clear()
	_link_cells.clear()
	_link_offsets.clear()
	_link_frames.clear()
	_engine_base_modules.clear()
	_engine_modules_cache.clear()
	_engine_bottoms_cache.clear()
	_engine_modules_valid = false
	_engine_order_valid = false
	_module_bottom_cache.clear()
	_terrain_grid_terrain = null
	_terrain_grid_revision = -1
	_terrain_grid_rows.clear()
	_terrain_draw_terrain = null
	_terrain_draw_revision = -1
	_terrain_draw_atlas = null
	_terrain_draw_tiles.clear()
	_terrain_draw_rows.clear()
	_terrain_draw_starts.clear()
	_star_dust_seed = -1
	_star_dust_stars.clear()
	_star_dust_mesh_cache.clear()
	_resource_glow_level = -1
	_held_resources_cache.clear()
	if controller != null:
		_ensure_planets()
	queue_redraw()



func _process(_delta: float) -> void:
	## Rien d'animé ici ne dépend de l'horloge murale : pulsations et flammes
	## suivent `state.time_frames`, donc un rendu hors écran est reproductible.
	if controller != null:
		queue_redraw()



func _frame_width() -> float:
	return 820.0 + backdrop_margin * 2.0



# --- Décor ------------------------------------------------------------------

static func _variety_hash(first: int, second: int, third: int) -> int:
	## Hachage stable et léger pour les variations visuelles : il ne touche ni
	## au RNG du terrain ni à la grille de jeu.
	var value := (first * 73856093) ^ (second * 19349663) ^ (third * 83492791)
	return absi(value)



static func sparkle_alpha(time_frames: int, phase: float, speed: float = 0.12) -> float:
	## Pulsation d'animation entre 0 et 1, pilotée par les frames de simulation :
	## les rendus hors écran restent reproductibles.
	return clampf(0.5 + 0.5 * sin(float(time_frames) * speed + phase), 0.0, 1.0)



static func danger_strength(hull_ratio: float, fuel_ratio: float) -> float:
	## Intensité du voile d'alerte : 0 quand la coque et le carburant vont bien,
	## 1 quand la coque est détruite. Le carburant seul pèse un peu moins.
	var hull_risk := clampf((0.55 - hull_ratio) / 0.55, 0.0, 1.0)
	var fuel_risk := clampf((0.25 - fuel_ratio) / 0.25, 0.0, 1.0) * 0.75
	return clampf(maxf(hull_risk, fuel_risk), 0.0, 1.0)



static func terrain_tint(level_number: int) -> Color:
	## Teinte unique du terrain pour le secteur : toutes les cases et tous les
	## cadres (bordure ou tuile pleine) reçoivent exactement cette couleur unie.
	## Les côtés de la carte forment ainsi un mur lisse et uniforme, sans blocs
	## de couleurs différentes ni variation par case.
	return PALETTES.zone_palette(level_number)["terrain"] as Color



static func ambient_detail_level(controller_ref) -> int:
	## Profils graphiques : 0 faible (aucune couche d'ambiance), 1 moyen
	## (poussière d'étoiles seule), 2 élevé (aurore, poussière et météores).
	## Les projectiles, les boucliers et les avertissements de boss ne sont
	## jamais coupés par ce réglage.
	if controller_ref == null:
		return 2
	var quality := ""
	if "effects_quality" in controller_ref:
		quality = str(controller_ref.effects_quality)
	if quality == "low":
		return 0
	if quality == "medium":
		return 1
	if quality == "high":
		return 2
	return 0 if bool(controller_ref.reduced_effects) else 2



static func ambient_layers_enabled(controller_ref) -> bool:
	## Compatibilité booléenne : faux uniquement en profil faible.
	return ambient_detail_level(controller_ref) > 0



static func accent_nebula_key(level_number: int) -> int:
	## Clé de la nébuleuse secondaire : décalée de 3 dans la table de 10, donc
	## toujours différente de la nébuleuse principale du même niveau.
	return level_number + 3



static func _f32(value: float) -> float:
	## Arrondit au float32 comme les `float`/`real_t` du renderer C++ de Godot :
	## les sommets du maillage doivent coïncider au bit près avec ceux de
	## `canvas_item_add_ellipse` pour garder une couverture antialiasing identique.
	var packed := PackedFloat32Array([value])
	return packed[0]



func _star_dust_mesh(radius_value: float) -> ArrayMesh:
	## Maillage d'une étoile pour un rayon donné, calqué sur
	## `RendererCanvasCull::canvas_item_add_ellipse` de Godot 4.7 : 64 segments,
	## rayon réduit d'un quart de la marge (`FEATHER_SIZE` = 1,25 px), bordure
	## réduite avec le rayon sous 1 px, couleurs blanches et modulation par la
	## teinte et l'alpha de l'étoile. Trois maillages (0,7 / 0,95 / 1,2 px) sont
	## mis en cache et réutilisés pour les 26 étoiles.
	var radius := _f32(radius_value)
	var cached: Variant = _star_dust_mesh_cache.get(radius, null)
	if cached != null:
		return cached as ArrayMesh
	const FEATHER_SIZE := 1.25
	const SEGMENTS := 64
	var major := _f32(maxf(0.0, radius - _f32(FEATHER_SIZE * 0.25)))
	var border := _f32(FEATHER_SIZE)
	var max_axis := _f32(major * 2.0)
	if max_axis >= 0.0 and max_axis < 1.0:
		border = _f32(border * _f32(max_axis * 0.5))
	var outer := _f32(major + border)
	var step := _f32(TAU / float(SEGMENTS))
	var inner_ring := PackedVector2Array()
	var outer_ring := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		var angle := _f32(float(i) * step)
		var c := _f32(cos(angle))
		var s := _f32(sin(angle))
		inner_ring.append(Vector2(_f32(c * major), _f32(s * major)))
		outer_ring.append(Vector2(_f32(c * outer), _f32(s * outer)))
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for point in inner_ring:
		points.append(point)
		colors.append(Color.WHITE)
	points.append(Vector2.ZERO)
	colors.append(Color.WHITE)
	for i in range(SEGMENTS):
		indices.append(SEGMENTS + 1)
		indices.append(i)
		indices.append(i + 1)
	var feather_base := points.size()
	for i in range(SEGMENTS + 1):
		points.append(inner_ring[i])
		colors.append(Color.WHITE)
		points.append(outer_ring[i])
		colors.append(Color(1.0, 1.0, 1.0, 0.0))
	for i in range(SEGMENTS * 2):
		if i % 2 == 0:
			indices.append(feather_base + i)
			indices.append(feather_base + i + 1)
			indices.append(feather_base + i + 2)
		else:
			indices.append(feather_base + i + 2)
			indices.append(feather_base + i + 1)
			indices.append(feather_base + i)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_star_dust_mesh_cache[radius] = mesh
	return mesh



func _ensure_space_texture() -> void:
	if controller == null:
		return
	# La nébuleuse dépend du NIVEAU, plus de la graine : deux niveaux de la même
	# partie partageaient auparavant la même teinte.
	var level_number := int(controller.state.level_number)
	if _space_texture != null and _space_texture_level == level_number:
		return
	_space_texture_level = level_number
	_space_texture = _nebula_texture_for(level_number)
	_space_accent_texture = _nebula_texture_for(accent_nebula_key(level_number))



func _nebula_texture_for(key: int) -> Texture2D:
	var index := HangarAssets.nebula_index(key)
	if _nebula_processed_cache.has(index):
		var cached := _nebula_processed_cache[index] as Texture2D
		_nebula_processed_cache.erase(index)
		_nebula_processed_cache[index] = cached
		return cached
	var source := HangarAssets.nebula_art(key)
	if source == null:
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	# Les PNG font 1024 ou 4096 de côté. On garde la source haute résolution
	# (bornée à 2048) au lieu de la ramener à la tuile de 512 : la tuile est
	# dessinée sur ~1200 px physiques à 1080p, donc une source 512 serait
	# agrandie et floue. Les mipmaps évitent le scintillement au défilement.
	if image.get_width() > SPACE_TILE_SOURCE_MAX:
		var ratio := float(SPACE_TILE_SOURCE_MAX) / float(image.get_width())
		image.resize(SPACE_TILE_SOURCE_MAX,
			maxi(1, roundi(float(image.get_height()) * ratio)),
			Image.INTERPOLATE_LANCZOS)
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	while _nebula_processed_cache.size() >= NEBULA_CACHE_LIMIT:
		var oldest: Variant = _nebula_processed_cache.keys()[0]
		_nebula_processed_cache.erase(oldest)
	_nebula_processed_cache[index] = texture
	return texture



func _ensure_planets() -> void:
	if controller == null:
		return
	var seed_value := int(controller.state.seed) + 1332
	if _planet_seed == seed_value:
		return
	_planet_seed = seed_value
	_planets.clear()
	var rng := AS3Random.new(seed_value)
	# Une planète dominante et deux satellites sur des bandes espacées.
	# La dérive verticale est commune. Les centres ne se superposent plus
	# au lancement, même aux niveaux où les cinq tirages étaient groupés.
	var left := rng.rnd() < 0.5
	for index in range(3):
		var texture_id := 28 + (index + absi(seed_value) % 3) % 3
		var planet_texture := HangarAssets.texture(texture_id)
		var natural := Vector2(110, 110)
		if planet_texture != null:
			natural = HangarAssets.display_size(planet_texture)
		var x := 191.0 + index * 221.0 + rng.rnd() * 36.0
		var base := Vector2(x if left else 820 - x, 70 + rng.rnd() * 335)
		_planets.append({
			"texture": texture_id,
			"base": base,
			"scale": [1.18, 0.33, 0.68][index],
			"size": natural,
			"tint": Color(0.83, 0.9, 1.0, 0.68 if index == 0 else 0.52),
		})



func _wrap_screen(position: Vector2, size: Vector2) -> Vector2:
	var margin := maxf(size.x, size.y) * 0.5 + 20.0
	var width := _frame_width()
	var x := fposmod(position.x + margin + backdrop_margin,
		width + margin * 2.0) - margin - backdrop_margin
	var y := fposmod(position.y + margin, 480.0 + margin * 2.0) - margin
	return Vector2(x, y)



# --- Terrain et ressources ---------------------------------------------------

static func terrain_atlas_index(terrain: TerrainGenerator) -> int:
	## Index du tileset de sol, borné : un terrain corrompu (ou la Faille, qui
	## n'a pas de tirage) retombe sur un atlas existant.
	var index := 0 if terrain == null else terrain.tileset_index
	return clampi(index, 0, PALETTES.TILESET_TEXTURE_IDS.size() - 1)



static func terrain_atlas_texture_id(terrain: TerrainGenerator) -> int:
	## `Galaxy.recreateTextures` tire l'atlas de sol parmi Tiles_s1..s4 ; le
	## port le codait en dur sur s1 (26), ce qui faisait dessiner le même sol
	## sur les 128 niveaux.
	return int(PALETTES.TILESET_TEXTURE_IDS[terrain_atlas_index(terrain)])



static func terrain_atlas_crop(terrain_index: int) -> Vector2:
	## Décalage de rognage de l'atlas (voir TERRAIN_ATLAS_CROPS), borné comme
	## l'index du tileset.
	var texture_id := int(PALETTES.TILESET_TEXTURE_IDS[clampi(terrain_index,0,3)])
	var sheet := HangarAssets.texture(texture_id)
	if sheet != null and sheet.has_meta("terrain_banks"):
		return Vector2.ZERO
	return TERRAIN_ATLAS_CROPS[clampi(terrain_index, 0,
		TERRAIN_ATLAS_CROPS.size() - 1)] as Vector2



static func terrain_atlas(terrain: TerrainGenerator) -> Texture2D:
	## Atlas de tuiles de sol à dessiner pour ce terrain. Point d'entrée
	## unique : `_draw_terrain` et les tests passent par ici.
	return HangarAssets.texture(terrain_atlas_texture_id(terrain))



static func terrain_atlas_zoom(atlas: Texture2D) -> float:
	## Facteur d'échelle du PNG HD par rapport à sa taille logique (4 pour
	## les atlas ré-exportés, 1 pour la frame FFDec de repli).
	if atlas == null:
		return 1.0
	var logical := HangarAssets.display_size(atlas)
	# Les deux axes sont arrondis séparément puis on garde le plus grand :
	# un rognage entier légèrement différent sur un axe ne réduit pas l'échelle.
	var zoom_x := roundf(float(atlas.get_width()) / logical.x) \
		if logical.x > 0.0 else 1.0
	var zoom_y := roundf(float(atlas.get_height()) / logical.y) \
		if logical.y > 0.0 else 1.0
	return maxf(1.0, maxf(zoom_x, zoom_y))



func _variation_atlas(atlas: Texture2D) -> Texture2D:
	## Convertit l'atlas en luminance neutre pour que la teinte unie du secteur
	## donne une vraie couleur, sans garder le rouge d'origine. La géométrie,
	## l'alpha et les cadres ne changent pas.
	if atlas == null:
		return null
	if atlas.has_meta("terrain_banks"):
		return atlas
	if _terrain_variation_cache.has(atlas):
		return _terrain_variation_cache[atlas] as Texture2D
	var source := atlas.get_image()
	if source == null or source.is_empty():
		return atlas
	var image := source.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if image.has_mipmaps():
		image.clear_mipmaps()
	var data := image.get_data()
	if data.size() < 4:
		return atlas
	# Première passe : luminance maximale des pixels opaques de l'atlas.
	var max_luma := 1
	var index := 0
	var data_size := data.size()
	while index + 3 < data_size:
		if data[index + 3] > 8:
			var luma := (54 * data[index] + 183 * data[index + 1]
				+ 18 * data[index + 2]) >> 8
			if luma > max_luma:
				max_luma = luma
		index += 4
	# Table de correspondance luminance -> niveau gris : la seconde passe
	# faisait un `pow()` et un arrondi flottant par pixel (279 ms mesurés sur
	# 942 000 pixels). Les 256 entrées couvrent aussi les pixels transparents,
	# dont la luminance n'est pas bornée par `max_luma` (calculée sur les
	# seuls pixels opaques) : la normale est écrêtée à 1, comme avant.
	var luma_lut := PackedByteArray()
	luma_lut.resize(256)
	for luma_value in range(256):
		var norm := clampf(float(luma_value) / float(max_luma), 0.0, 1.0)
		luma_lut[luma_value] = clampi(
			44 + int(round(211.0 * pow(norm, 0.78))), 0, 255)
	# Deuxième passe : luminance normalisée, contraste gardé, éclaircie. Les
	# pixels transparents reçoivent aussi une luminance neutre, sinon leur RGB
	# rouge d'origine (conservé par le lissage alpha) bave en liseré rose le
	# long des coutures et des contours au filtrage et dans les mipmaps.
	index = 0
	while index + 3 < data_size:
		var luma := (54 * data[index] + 183 * data[index + 1]
			+ 18 * data[index + 2]) >> 8
		var value := luma_lut[luma]
		data[index] = value
		data[index + 1] = value
		data[index + 2] = value
		index += 4
	var result := Image.create_from_data(image.get_width(), image.get_height(),
		false, Image.FORMAT_RGBA8, data)
	result.generate_mipmaps()
	var texture: Texture2D = ImageTexture.create_from_image(result)
	_terrain_variation_cache[atlas] = texture
	return texture



static func terrain_source_rect(frame: int, frame_size: Vector2,
		crop: Vector2) -> Rect2:
	## Cadre source d'une variante dans la grille logique 8 × 2, recalé sur la
	## feuille 512 × 128 d'origine par `crop` (décalage de rognage FFDec). Le
	## rectangle peut dépasser du PNG rogné : l'appelant coupe la partie hors
	## du PNG, ce qui décale la destination d'autant et garde la tuile calée.
	var scale := Vector2(frame_size.x / TERRAIN_TILE_SOURCE,
		frame_size.y / TERRAIN_TILE_SOURCE)
	var column := float(frame % TERRAIN_ATLAS_COLUMNS)
	var row := float(frame / TERRAIN_ATLAS_COLUMNS)
	return Rect2((column * TERRAIN_TILE_SOURCE - crop.x) * scale.x,
		(row * TERRAIN_TILE_SOURCE - crop.y) * scale.y,
		frame_size.x, frame_size.y)



func _terrain_variant_rows(terrain: TerrainGenerator, extended: bool) -> Array:
	## Grille des variantes rendues, indexée par colonne puis par ligne. En
	## cadrage étendu, elle couvre aussi les colonnes décoratives latérales.
	var revision := terrain.render_revision
	if _terrain_grid_terrain == terrain \
			and _terrain_grid_revision == revision \
			and _terrain_grid_extended == extended \
			and _terrain_grid_width == terrain.width \
			and _terrain_grid_height == terrain.height:
		return _terrain_grid_rows
	var offset := TerrainGenerator.SIDE_PAD if extended else 0
	var columns := terrain.width + (TerrainGenerator.SIDE_PAD * 2 if extended else 0)
	var rows: Array = []
	rows.resize(columns)
	for column_index in range(columns):
		var cell_x := column_index - offset
		var values := PackedInt32Array()
		values.resize(terrain.height)
		for cell_y in range(terrain.height):
			values[cell_y] = terrain.render_variant(cell_x, cell_y, extended)
		rows[column_index] = values
	_terrain_grid_terrain = terrain
	_terrain_grid_revision = revision
	_terrain_grid_extended = extended
	_terrain_grid_width = terrain.width
	_terrain_grid_height = terrain.height
	_terrain_grid_rows = rows
	return rows



static func environment_cue_visible(quality: String) -> bool:
	## Les repères de gameplay (télégraphe, rochers, rafale, puits) restent
	## toujours dessinés : les profils graphiques ne coupent que le décor.
	return quality in ["low", "medium", "high"] or quality.is_empty()



static func environment_streak_count(quality: String) -> int:
	## Traînées de rafale : 5 en faible, 8 en moyen, 12 en élevé. Plafond dur
	## pour la lisibilité mobile.
	match quality:
		"low":
			return 5
		"medium":
			return 8
	return 12



static func _asteroid_angle_offsets(count: int) -> PackedFloat64Array:
	if _asteroid_angle_cache.has(count):
		var cached: PackedFloat64Array = _asteroid_angle_cache[count]
		return cached
	var offsets := PackedFloat64Array()
	offsets.resize(count)
	for index in range(count):
		offsets[index] = TAU * float(index) / float(count)
	_asteroid_angle_cache[count] = offsets
	return offsets



static func _asteroid_polygon(center: Vector2, radius: float, rotation: float,
		shape_index: int) -> PackedVector2Array:
	var shape: Array = ASTEROID_SHAPES[absi(shape_index) % ASTEROID_SHAPES.size()]
	var offsets := _asteroid_angle_offsets(shape.size())
	var points := PackedVector2Array()
	points.resize(offsets.size())
	for index in range(offsets.size()):
		var angle := offsets[index] + rotation
		points[index] = center + Vector2(cos(angle), sin(angle)) * radius \
			* float(shape[index])
	return points



static func _closed_polyline(points: PackedVector2Array) -> PackedVector2Array:
	## Même contour fermé que `points.duplicate()` + `append(points[0])`, en une
	## seule allocation de capacité exacte.
	var count := points.size()
	var outline := PackedVector2Array()
	outline.resize(count + 1)
	for index in range(count):
		outline[index] = points[index]
	outline[count] = points[0]
	return outline



static func boss_bar_rect(screen_position: Vector2) -> Rect2:
	return Rect2(screen_position + BOSS_BAR_OFFSET
		- Vector2(BOSS_BAR_SIZE.x / 2.0, 0.0), BOSS_BAR_SIZE)



func _enemy_role_color(role_value: String) -> Color:
	match role_value:
		EnemyAlien.ROLE_FAST:
			return Color(1.0, 0.82, 0.30)
		EnemyAlien.ROLE_TANK:
			return Color(1.0, 0.45, 0.25)
		EnemyAlien.ROLE_RANGED:
			return Color(1.0, 0.35, 0.58)
		EnemyAlien.ROLE_SUPPORT:
			return Color(0.40, 1.0, 0.60)
	return Color.WHITE



func _draw_progress_arc(center: Vector2, radius: float, progress: float,
		color: Color) -> void:
	## Liseré sombre sous l'arc : reste lisible sur les rochers clairs.
	var end := -PI / 2.0 + TAU * maxf(progress, 0.03)
	draw_arc(center, radius, -PI / 2.0, end, 20,
		Color(0.01, 0.02, 0.05, 0.45), 4.6, true)
	draw_arc(center, radius, -PI / 2.0, end, 20,
		Color(color.r, color.g, color.b, 0.95), 2.6, true)



func _draw_telegraph_line(from: Vector2, to: Vector2, color: Color,
		alpha: float, width: float) -> void:
	## Trait d'avertissement avec contour sombre, pour les fonds chargés.
	draw_line(from, to, Color(0.01, 0.02, 0.05, 0.36), width + 2.4, true)
	draw_line(from, to, Color(color.r, color.g, color.b, alpha), width, true)



func boss_ray_telegraphs() -> Array:
	## Télégraphes des rayons du cœur : uniquement pendant le compte à rebours
	## de 30 pas qui précède le tir (delay 1..30). Le long délai de recharge
	## (delay > 30) et le tir en cours ne dessinent aucun télégraphe.
	var result: Array = []
	if controller == null or controller.state == null \
			or controller.enemies == null or controller.enemies.boss == null:
		return result
	var boss := controller.enemies.boss
	var camera := controller.camera
	var frames := float(controller.state.time_frames)
	for value in boss.rays:
		var aiming := value as Dictionary
		if aiming == null or bool(aiming.get("firing", false)):
			continue
		var wait := int(aiming.get("delay", 0))
		if wait <= 0 or wait > 30:
			continue
		var aim_start: Vector2 = aiming.get("start", boss.heart.position) - camera
		var aim_angle := float(aiming.get("angle", 0.0))
		var aim_direction := Vector2(cos(aim_angle), sin(aim_angle))
		var aim_length := float(aiming.get("length", 440.0))
		var urgency := clampf(1.0 - float(wait) / 30.0, 0.0, 1.0)
		var pulse := 0.55 + 0.45 * sin(frames * (0.18 + urgency * 0.22))
		var aim_alpha := 0.18 + 0.34 * urgency + 0.18 * pulse
		result.append({
			"start": aim_start, "direction": aim_direction,
			"length": aim_length, "urgency": urgency, "pulse": pulse,
			"color": Color(1.0, 0.32, 0.24, clampf(aim_alpha, 0.0, 0.86)),
			"glow": Color(1.0, 0.28, 0.2, aim_alpha * 0.32),
		})
	return result



func boss_strike_telegraphs() -> Array:
	## Attaques de zone du boss en cours de télégraphe : le centre est figé au
	## lancement, le rayon et la progression permettent de sortir de la zone.
	var result: Array = []
	if controller == null or controller.state == null \
			or controller.enemies == null or controller.enemies.boss == null:
		return result
	var boss := controller.enemies.boss
	var camera := controller.camera
	var frames := float(controller.state.time_frames)
	for value in boss.strikes:
		var strike := value as Dictionary
		if strike == null or str(strike.get("state", "telegraph")) != "telegraph":
			continue
		var total := maxi(1, int(strike.get("telegraph_total", 1)))
		var left := maxi(0, int(strike.get("telegraph_frames", 0)))
		var progress := clampf(1.0 - float(left) / float(total), 0.0, 1.0)
		var kind := str(strike.get("kind", "orbe"))
		var stage := int(strike.get("stage", 1))
		var color := Color(1.0, 0.62, 0.24, 0.95)
		if kind == "nova":
			color = Color(1.0, 0.36, 0.64, 0.95)
		elif kind == "deluge":
			color = Color(1.0, 0.24, 0.2, 0.95)
		var pulse := 0.5 + 0.5 * sin(frames * (0.26 + progress * 0.3))
		var center: Vector2 = (strike.get("center", boss.heart.position) as Vector2) - camera
		result.append({
			"center": center, "radius": float(strike.get("radius", 64.0)),
			"progress": progress, "kind": kind, "stage": stage,
			"color": color, "framesLeft": left, "framesTotal": total,
			"pulse": pulse, "damage": int(strike.get("damage", 1)),
		})
	return result



func _should_draw_rocket_layer(module: GameShipModule, layer: Dictionary) -> bool:
	## Module.updateLogic : Gun.shoot cache la roquette chargée au tir ; elle
	## réapparaît quand currentDelay < delay / 2. Le test reste unique pour
	## les modules du vaisseau et ceux des ailes de support.
	return not bool(layer.get("rocket", false)) or module.loaded_rocket_visible()



func _grabber_claw_texture(level_value: int, closed: bool) -> Texture2D:
	## Niveau 1 : pince fournie (ouverte pendant la sortie, fermée sinon).
	## Niveaux 2-3 : drones HD grabber2.png / grabber3.png ; leur flamme
	## n'est dessinée qu'en vol par `_draw_grabber_flame`.
	if level_value == 1:
		return HangarAssets.grabber_art(closed)
	if HangarAssets.grabber_uses_drone(level_value):
		return HangarAssets.grabber_drone_art(level_value)
	return null



func _draw_flame_glow(at: Vector2, radius: float, color: Color) -> void:
	## Halo bleu discret derrière la flamme des drones en vol ; méthode à part
	## pour que les sondes de dessin des tests l'ignorent sans rendre d'image.
	draw_circle(at, radius, color, true, -1.0, true)



func _links_changed(modules: Array) -> bool:
	if modules.size() != _link_cells.size():
		return true
	for index in range(modules.size()):
		var module := modules[index] as GameShipModule
		var cell := module.cell if module != null else Vector2i(-999, -999)
		if cell != _link_cells[index]:
			return true
	return false



func _rebuild_links(ship: ShipController) -> void:
	_link_cells.clear()
	_link_offsets.clear()
	_link_frames.clear()
	_engine_modules_valid = false
	var occupied := {}
	for module in ship.modules:
		if module != null:
			var ship_module := module as GameShipModule
			_link_cells.append(ship_module.cell)
			occupied[ship_module.cell] = ship_module
		else:
			_link_cells.append(Vector2i(-999, -999))
	var center_shift := _ship_center_shift()
	for cell_y in range(-2, 3):
		for cell_x in range(-4, 5):
			var cell := Vector2i(cell_x + 4, cell_y + 2)
			if occupied.has(cell):
				continue
			var code := 0
			if occupied.has(cell + Vector2i.RIGHT):
				code += 1
			if occupied.has(cell + Vector2i.UP):
				code += 2
			if occupied.has(cell + Vector2i.LEFT):
				code += 4
			if occupied.has(cell + Vector2i.DOWN):
				code += 8
			if code <= 2 or code == 4 or code == 8:
				continue
			var frame := code - 3
			if code == 9 and occupied.has(cell + Vector2i.RIGHT) and occupied.has(cell + Vector2i.DOWN):
				frame = 5
			elif code == 12 and occupied.has(cell + Vector2i.LEFT) and occupied.has(cell + Vector2i.DOWN):
				frame = 1
			_link_offsets.append(Vector2(cell_x * 50.0, cell_y * 50.0) + center_shift)
			_link_frames.append(frame)



func _ship_center_shift() -> Vector2:
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for module in controller.ship.modules:
		var raw := Vector2((module.cell.x - 4) * 50.0, (module.cell.y - 2) * 50.0)
		min_x = minf(min_x, raw.x)
		max_x = maxf(max_x, raw.x)
		min_y = minf(min_y, raw.y)
		max_y = maxf(max_y, raw.y)
	if min_x == INF:
		return Vector2.ZERO
	return Vector2(-(max_x + min_x) / 2.0, -(max_y + min_y) / 2.0)



static func _engine_bottom_modules(modules: Array) -> Array:
	## Modules sans voisin directement en dessous, dans l'ordre de la liste
	## d'origine (avant tri par position à l'écran).
	var occupied := {}
	for value in modules:
		var candidate := value as GameShipModule
		if candidate != null:
			occupied[candidate.cell] = true
	var bottom_modules: Array = []
	for value in modules:
		var current := value as GameShipModule
		if current != null and not occupied.has(current.cell + Vector2i.DOWN):
			bottom_modules.append(current)
	return bottom_modules



static func engine_modules(modules: Array) -> Array:
	## Chaque module sans voisin directement en dessous reçoit un réacteur.
	## L'original n'en posait que deux aux extrémités ; on équipe ici toute la
	## rangée inférieure pour rester cohérent avec le hangar.
	var bottom_modules := _engine_bottom_modules(modules)
	bottom_modules.sort_custom(_engine_order)
	return bottom_modules



static func _engine_order(a: GameShipModule, b: GameShipModule) -> bool:
	return a.position.x < b.position.x



static func engine_flame_visible(ship: ShipController) -> bool:
	## `Ship.update` appelle `disableEngines()` à chaque frame et
	## `enableEngines()` seulement sur une commande ; la flamme suit cet état.
	## Le carburant est vérifié aussi : un réservoir peut être détruit entre deux
	## frames, après que `step()` a allumé le moteur.
	return ship != null and ship.engine_on and ship.current_fuel > 0.0



func _module_visual_bottom(module: GameShipModule) -> float:
	# Les couches sont résolues d'abord : si elles ont changé (niveau de base,
	# amélioration), `_layers_for` a vidé l'entrée de ce module.
	var layers := _layers_for(module)
	var cache_key := module.get_instance_id()
	if _module_bottom_cache.has(cache_key):
		return float(_module_bottom_cache[cache_key])
	var bottom := 25.0
	for value in layers:
		var layer := value as Dictionary
		var texture := layer.get("texture", null) as Texture2D
		if texture == null:
			continue
		var offset := layer.get("offset", Vector2.ZERO) as Vector2
		var scale_value := layer.get("scale", Vector2.ONE) as Vector2
		# Les canons dépassent du châssis ; le réacteur se cale sur la coque,
		# pas sur la tourelle (la couche porte désormais l'angle de visée).
		if bool(layer.get("weapon", false)):
			continue
		var source_rotation := float(layer.get("rotation", 0.0))
		var layer_rotation := source_rotation + MODULE_ART_ROTATION
		# Même taille que celle réellement dessinée : sans `display_size`, un
		# bouton HD (328 x 328) repoussait le bas du module à 160 px et décollait
		# le réacteur du vaisseau.
		var size := _texture_size(texture)
		var half_height := (absf(sin(layer_rotation)) * size.x * scale_value.x \
			+ absf(cos(layer_rotation)) * size.y * scale_value.y) * 0.5
		bottom = maxf(bottom, offset.rotated(MODULE_ART_ROTATION).y + half_height)
	_module_bottom_cache[cache_key] = bottom
	return bottom



func _player_fuel_ratio() -> float:
	## Le réservoir du joueur montre le carburant global du vaisseau, pas une
	## valeur par module : tous les réservoirs baissent ensemble quand on vole.
	if controller == null or controller.ship == null:
		return 1.0
	return clampf(controller.ship.current_fuel
		/ float(maxi(1, controller.ship.total_fuel)), 0.0, 1.0)



func _visual_recoil(module: GameShipModule) -> float:
	# La bouche physique ne bouge pas. Le guide mécanique borne le recul visible.
	var limit := minf(6.0,maxf(1.0,module.gun.shoot_point*0.21))
	return clampf(module.gun.recoil*0.42,-limit,limit*0.22)



static func projectile_frame(projectile: GameProjectile) -> int:
	## Trame de `Bullet_1` dessinée pour un projectile : celle du module,
	## alignée sur la couleur de la tourelle. Les tirs ennemis ou de test
	## gardent leur propre trame.
	return clampi(projectile.bullet_frame, 0, 17)



func _draw_texture_centered(texture: Texture2D, at: Vector2, rotation: float,
		scale_value: Vector2, tint: Color) -> void:
	if texture == null:
		return
	# Taille LOGIQUE, pas celle du PNG : les boutons HD (les modules 55/56/57
	# et leur châssis) font 328 x 328 à 416 x 400 sur le disque, mais doivent
	# être dessinés à leur empreinte d'origine (52 x 50 et 41 x 41). La même
	# règle que `display_size` partout ailleurs.
	_draw_texture_centered_pre(texture, _texture_rect(texture), at, rotation,
		scale_value, tint)



func _draw_texture_centered_pre(texture: Texture2D, rect: Rect2, at: Vector2,
		rotation: float, scale_value: Vector2, tint: Color) -> void:
	if texture == null:
		return
	draw_set_transform(at, rotation, scale_value)
	draw_texture_rect(texture, rect, false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



func _texture_rect(texture: Texture2D) -> Rect2:
	## Rectangle centré en taille logique, mémorisé par instance de texture.
	var key := texture.get_instance_id()
	var cached: Variant = _texture_rects.get(key, null)
	if cached is Array:
		var entry := cached as Array
		if entry[0] == texture:
			return entry[1] as Rect2
	var natural := _texture_size(texture)
	var rect := Rect2(-natural / 2.0, natural)
	_texture_rects[key] = [texture, rect]
	return rect



func _texture_size(texture: Texture2D) -> Vector2:
	## Taille logique d'une texture, mémorisée par instance (la référence est
	## gardée pour qu'un id recyclé ne serve jamais une ancienne taille).
	var key := texture.get_instance_id()
	var cached: Variant = _display_sizes.get(key, null)
	if cached is Array:
		var entry := cached as Array
		if entry[0] == texture:
			return entry[1] as Vector2
	var size := HangarAssets.display_size(texture)
	_display_sizes[key] = [texture, size]
	return size



func _module_plan_for(module: GameShipModule) -> Array:
	var entry := _layers_entry_for(module)
	if entry.is_empty():
		return []
	return entry[8] as Array



func _build_module_plan(layers: Array) -> Array:
	## Décode une fois par liste de couches les propriétés statiques de chaque
	## couche : le dessin par frame ne fait plus de lecture de dictionnaire ni
	## de recherche de taille de texture.
	var plan: Array = []
	for value in layers:
		var layer := value as Dictionary
		if str(layer.get("kind", "")) == "fuel_fill":
			plan.append([1, layer])
			continue
		var texture := layer.get("texture", null) as Texture2D
		if texture == null:
			continue
		var flags := 0
		if bool(layer.get("rocket", false)):
			flags |= PLAN_ROCKET
		if bool(layer.get("grabber", false)):
			flags |= PLAN_GRABBER
		if bool(layer.get("button", false)):
			flags |= PLAN_BUTTON
		if bool(layer.get("weapon", false)):
			flags |= PLAN_WEAPON
		if bool(layer.get("kit", false)):
			flags |= PLAN_KIT
		if layer.get("pivot", false):
			flags |= PLAN_PIVOT
		if layer.get("rotor", false):
			flags |= PLAN_ROTOR
		var offset := layer.get("offset", Vector2.ZERO) as Vector2
		var scale_value := layer.get("scale", Vector2.ONE) as Vector2
		plan.append([0, texture, _texture_rect(texture), offset,
			float(layer.get("rotation", 0.0)), scale_value, flags,
			int(layer.get("grabber_slot", -1))])
	return plan



func _layers_entry_for(module: GameShipModule) -> Array:
	## Le plan partage les textures de la composition. On garde
	## ici la référence tant que la source du module et le niveau de base n'ont
	## pas changé (mêmes entrées que `HangarAssets._generated_key`).
	if module == null or module.source == null:
		return []
	var source := module.source
	var base := _base_level()
	var damage := int(source.stat("damage", 0))
	var range_value := int(source.stat("range", 0))
	var bullets := int(source.stat("bulletsCount", 0))
	var key := module.get_instance_id()
	var cached: Variant = _layers_cache.get(key, null)
	if cached is Array:
		var entry := cached as Array
		if int(entry[3]) == base and entry[0] == source \
				and int(entry[1]) == source.type_id \
				and int(entry[2]) == source.level \
				and int(entry[4]) == damage \
				and int(entry[5]) == range_value \
				and int(entry[6]) == bullets:
			return entry
	var layers := HangarAssets.mounted_layers(source, base)
	# Toute nouvelle liste de couches invalide le bas visuel mémorisé.
	_module_bottom_cache.erase(key)
	_engine_modules_valid = false
	var entry := [source, int(source.type_id), int(source.level), base,
		damage, range_value, bullets, layers, _build_module_plan(layers)]
	_layers_cache[key] = entry
	return entry



func _layers_for(module: GameShipModule) -> Array:
	var entry := _layers_entry_for(module)
	if entry.is_empty():
		return []
	return entry[7] as Array
