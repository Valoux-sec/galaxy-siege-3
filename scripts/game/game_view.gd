class_name GameView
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


func _draw() -> void:
	draw_rect(Rect2(-backdrop_margin, 0.0, _frame_width(), 480.0),
		Color("03060d"))
	if controller == null:
		return
	_draw_background()
	# Contraste constant derrière les projectiles, quelle que soit la nébuleuse.
	draw_rect(Rect2(-backdrop_margin, 0, _frame_width(), 480), Color("020e2559"))
	_draw_terrain()
	_draw_environment()
	_draw_boss_background()
	_draw_objective()
	_draw_ship_body()
	# Espions, aliens et parties du boss passent au-dessus de la coque ; la
	# pince et la barre de vie de la base restent dessinées ensuite, par-dessus
	# les ennemis. Les télégraphes des rôles viennent plus bas, au-dessus du
	# vaisseau et des boucliers, pour garder leurs traits lisibles.
	_draw_enemies()
	_draw_boss_taker()
	_draw_boss_health()
	_draw_laser_charges()
	_draw_turret_charges()
	# Le champ de force reste au-dessus de la coque, mais assez transparent
	# pour laisser lire les modules.
	_draw_shield_fields()
	_draw_support_wings()
	# GameplayScene.spawnResource ajoute chaque ressource à `mainLayer` après
	# le vaisseau : elles doivent donc passer au-dessus de la coque et des
	# modules, notamment pendant le tractage.
	_draw_resources()
	_draw_grabbers()
	# Taker.as ajoute la cible comme enfant de la pince : la ressource tenue
	# repasse au-dessus de l'art de la pince, sinon la moitié cachée par
	# l'anneau laisse un vide entre les mâchoires.
	_draw_resources(true)
	_draw_projectiles()
	_draw_special_waves()
	_draw_effects()
	_draw_alien_telegraphs(controller.camera)
	_draw_farm_boss_hazards()
	_draw_farm_boss_bar()
	_draw_danger_vignette()
	if show_debug:
		_draw_debug_grid()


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


func _draw_background() -> void:
	# Le fond parallaxe ne subit pas le décalage du rebase de la Faille.
	var camera := controller.background_camera()
	var level_number := int(controller.state.level_number)
	var palette := PALETTES.zone_palette(level_number)
	var primary_tint: Color = palette["primary"] as Color
	var accent_tint: Color = palette["accent"] as Color
	_draw_space_layer(camera * 0.018, HangarAssets.NEBULA_TILE_SIZE, primary_tint)
	# Deuxième nébuleuse, plus lente et plus large, teintée par l'ambiance du
	# secteur : deux niveaux voisins n'ont plus le même fond même quand ils
	# partagent la même image de base.
	var accent_offset := camera * 0.042 \
		+ Vector2(float(level_number % 7) * 73.0, float(level_number % 5) * 61.0)
	_draw_nebula_layer(_space_accent_texture, accent_offset,
		HangarAssets.NEBULA_TILE_SIZE * 1.35,
		Color(accent_tint.r, accent_tint.g, accent_tint.b, 0.34))
	var detail_level := ambient_detail_level(controller)
	if detail_level >= 1:
		_draw_star_dust(camera, level_number, palette)
	if detail_level >= 2:
		_draw_aurora_bands(camera, palette)
		_draw_background_meteors(camera, level_number, palette)
	_ensure_planets()
	for value in _planets:
		var planet := value as Dictionary
		var base := planet["base"] as Vector2
		var scale_value := float(planet["scale"])
		var size := (planet["size"] as Vector2) * scale_value
		var drift := camera * 0.18
		var position := _wrap_screen(base - drift, size)
		var texture := HangarAssets.texture(int(planet["texture"]))
		if texture != null:
			var tint: Color = planet["tint"]
			_draw_texture_centered(texture, position, 0.0,
				Vector2(scale_value, scale_value), tint)
	# Bande de sol lointaine : `bgGround` est une texture 1 x 1 teintée dans
	# Background/Galaxy. On garde son défilement vertical d'origine, avec la
	# couleur de l'ambiance du secteur.
	var ground_y := fposmod(camera.y * 0.8, 600.0) + 540.0
	if ground_y < 520.0:
		var ground: Color = palette["ground"] as Color
		draw_rect(Rect2(-backdrop_margin, ground_y, _frame_width(),
			480 - ground_y + 40), Color(ground.r, ground.g, ground.b, 0.40))


static func accent_nebula_key(level_number: int) -> int:
	## Clé de la nébuleuse secondaire : décalée de 3 dans la table de 10, donc
	## toujours différente de la nébuleuse principale du même niveau.
	return level_number + 3


func _draw_space_layer(offset: Vector2, tile_size: float,
		tint: Color = Color.WHITE) -> void:
	## Fond principal du niveau : une nébuleuse copiée en grille. Les textures
	## sont seamless, donc aucun raccord ne se voit entre les tuiles.
	_ensure_space_texture()
	_draw_nebula_layer(_space_texture, offset, tile_size, tint)


func _draw_nebula_layer(texture: Texture2D, offset: Vector2, tile_size: float,
		tint: Color) -> void:
	if texture == null:
		return
	var phase_x := -fposmod(offset.x, tile_size)
	# La grille de tuiles reste calée sur la même phase dans les marges du
	# décor : aucun raccord visible au bord du cadre 820 x 480.
	var start_x := phase_x + floorf((-backdrop_margin - phase_x) / tile_size) * tile_size
	var start_y := -fposmod(offset.y, tile_size)
	var columns := int(ceil((820.0 + backdrop_margin - start_x) / tile_size)) + 1
	var rows := int(ceil(480.0 / tile_size)) + 1
	for column in range(columns):
		for row in range(rows):
			draw_texture_rect(texture,
				Rect2(start_x + column * tile_size, start_y + row * tile_size,
					tile_size, tile_size), false, tint)


func _draw_star_dust(camera: Vector2, level_number: int, palette: Dictionary) -> void:
	## Poussière d'étoiles colorée propre au niveau, en parallaxe lente. Les
	## positions sont déterministes : un rendu hors écran reste reproductible.
	var star_seed := level_number * 7919 + 1337
	if controller.level != null:
		star_seed = star_seed * 31 + int(controller.level.current.get("seed", 0))
	if _star_dust_seed != star_seed:
		var accent: Color = palette["accent"] as Color
		var light := accent.lerp(Color.WHITE, 0.55)
		var stars: Array = []
		for index in range(26):
			var hash_a := _variety_hash(star_seed + index * 19, index * 7, 5)
			var hash_b := _variety_hash(star_seed + index * 43, index * 13, 11)
			var fraction_x := float(hash_a % 10000) / 10000.0
			var base_y := float(hash_b % 10000) / 10000.0 * 480.0
			var star_alpha := 0.22 + float((hash_a >> 5) % 45) / 100.0
			var radius := 0.7 + float((hash_b >> 4) % 3) * 0.25
			stars.append([fraction_x, base_y, float(index) * 1.7, light,
				star_alpha, radius])
		_star_dust_seed = star_seed
		_star_dust_stars = stars
	var frames := float(controller.state.time_frames)
	var margin := backdrop_margin
	var span_x := 820.0 + margin * 2.0
	var drift_x := frames * 0.012
	var drift_y := frames * 0.025
	var time_base := frames * 0.035
	var scroll_x := camera.x * 0.06
	var scroll_y := camera.y * 0.06
	for value in _star_dust_stars:
		var star := value as Array
		var base_x := float(star[0]) * span_x - margin
		var base_y := float(star[1])
		var x := -margin + fposmod(base_x + margin - scroll_x - drift_x, span_x)
		var y := fposmod(base_y - scroll_y - drift_y, 480.0)
		var pulse := 0.55 + 0.45 * sin(time_base + float(star[2]))
		var light := star[3] as Color
		var alpha_value := float(star[4]) * pulse
		# Même géométrie que `draw_circle(..., antialiased = true)` : disque à
		# 64 segments et couronne de feather, mais le maillage est construit une
		# fois par rayon puis réutilisé avec translation et modulate.
		draw_mesh(_star_dust_mesh(float(star[5])), null,
			Transform2D(0.0, Vector2(x, y)),
			Color(light.r, light.g, light.b, alpha_value))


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


func _draw_aurora_bands(camera: Vector2, palette: Dictionary) -> void:
	## Rubans translucides lentement ondulants dans la nébuleuse : une touche
	## d'ambiance par secteur, derrière les planètes et le terrain.
	var frames := float(controller.state.time_frames)
	var accent: Color = palette["accent"] as Color
	var primary: Color = palette["primary"] as Color
	var span := 820.0 + backdrop_margin * 2.0
	for band in range(2):
		var color := accent.lerp(primary, 0.22 + 0.15 * float(band))
		var points := PackedVector2Array()
		var phase := frames * 0.006 + float(band) * 1.9
		var base_y := 95.0 + float(band) * 58.0 - camera.y * 0.018
		for step in range(25):
			var x := -backdrop_margin - 20.0 + (span + 40.0) * float(step) / 24.0
			var world_x := x + camera.x * 0.025
			var y := base_y + sin(world_x * 0.0085 + phase) * 22.0 \
				+ sin(world_x * 0.021 - phase * 1.7) * 9.0
			points.append(Vector2(x, y))
		draw_polyline(points,
			Color(color.r, color.g, color.b, 0.055 - 0.015 * float(band)),
			20.0 - float(band) * 8.0, true)


func _draw_background_meteors(camera: Vector2, level_number: int,
		palette: Dictionary) -> void:
	## Étoiles filantes : trois cycles déterministes par niveau, en parallaxe
	## lente dans le fond.
	var frames := float(controller.state.time_frames)
	var accent: Color = palette["accent"] as Color
	var light := accent.lerp(Color.WHITE, 0.65)
	var span := 820.0 + backdrop_margin * 2.0
	for index in range(3):
		var period := 340.0 + float(index) * 137.0
		var seed_base := level_number * 97 + index * 53
		var offset := float((seed_base * 37) % int(period))
		var phase := fposmod(frames + offset, period) / period
		if phase > 0.26:
			continue
		var travel := phase / 0.26
		var hash_a := _variety_hash(seed_base, index, 17)
		var start_x := -backdrop_margin - 80.0 \
			+ float(hash_a % 1000) / 1000.0 * (span * 0.55)
		var start_y := 20.0 + float((hash_a >> 7) % 1000) / 1000.0 * 170.0
		var angle := 0.24 + float(index) * 0.07
		var direction := Vector2(cos(angle), sin(angle))
		var travel_distance := 170.0 + float(index) * 50.0
		var head := Vector2(start_x, start_y) - camera * 0.03 \
			+ direction * (travel * travel_distance)
		if head.x < -backdrop_margin - 120.0 \
				or head.x > 940.0 + backdrop_margin or head.y > 520.0:
			continue
		var fade := sin(PI * travel)
		var tail_len := 46.0 + travel * 30.0
		draw_line(head - direction * tail_len, head,
			Color(accent.r, accent.g, accent.b, 0.22 * fade), 3.5, true)
		draw_line(head - direction * (tail_len * 0.55), head,
			Color(light.r, light.g, light.b, 0.65 * fade), 1.8, true)
		draw_line(head - direction * (tail_len * 0.28), head,
			Color(1.0, 1.0, 1.0, 0.85 * fade), 0.9, true)
		draw_circle(head, 4.8, Color(accent.r, accent.g, accent.b, 0.16 * fade),
			true, -1.0, true)
		draw_circle(head, 2.2 + 0.8 * fade,
			Color(light.r, light.g, light.b, 0.9 * fade), true, -1.0, true)


func _draw_danger_vignette() -> void:
	## Voile d'alerte sur les bords de l'écran : rouge quand la coque est
	## abîmée, ambre quand le carburant manque. Il pulse avec les frames de jeu.
	if controller == null or controller.ship == null or controller.state == null:
		return
	if not controller.state.is_playing():
		return
	var total_max := 0.0
	var total_hp := 0.0
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null:
			continue
		total_max += float(module.max_hp)
		if module.alive:
			total_hp += float(maxi(0, module.hp))
	var hull_ratio := total_hp / maxf(1.0, total_max)
	var fuel_ratio := _player_fuel_ratio()
	var strength := danger_strength(hull_ratio, fuel_ratio)
	if strength <= 0.01:
		return
	var hull_risk := clampf((0.55 - hull_ratio) / 0.55, 0.0, 1.0)
	var fuel_risk := clampf((0.25 - fuel_ratio) / 0.25, 0.0, 1.0) * 0.75
	var base_color := Color(1.0, 0.16, 0.14) if hull_risk >= fuel_risk \
		else Color(1.0, 0.62, 0.12)
	var pulse := 0.68 + 0.32 * sin(float(controller.state.time_frames) * 0.16)
	var left := -backdrop_margin
	var full_width := _frame_width()
	for band in range(3):
		var thickness := 12.0 + float(band) * 14.0
		var alpha_value := strength * pulse * (0.22 - float(band) * 0.06)
		var color := Color(base_color.r, base_color.g, base_color.b, alpha_value)
		draw_rect(Rect2(left, 0.0, full_width, thickness), color, true)
		draw_rect(Rect2(left, 480.0 - thickness, full_width, thickness), color, true)
		var side := thickness * 0.62
		draw_rect(Rect2(left, 0.0, side, 480.0), color, true)
		draw_rect(Rect2(left + full_width - side, 0.0, side, 480.0), color, true)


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


func _draw_terrain() -> void:
	var terrain := controller.level.terrain
	if terrain == null:
		return
	var atlas_index := terrain_atlas_index(terrain)
	var atlas := terrain_atlas(terrain)
	if atlas == null:
		return
	var drawn_atlas: Texture2D = _variation_atlas(atlas)
	var tile_half := Vector2(TILE_DRAW / 2.0, TILE_DRAW / 2.0)
	var banks := int(atlas.get_meta("terrain_banks",1))
	var sector := terrain_tint(int(controller.state.level_number))
	var tile_tint := Color.WHITE.lerp(sector,0.24) if banks>1 else sector.darkened(0.32)
	var extended := backdrop_margin > 0.0
	var revision := terrain.render_revision
	# Les variantes d'autotile et les bords décoratifs ne dépendent que du
	# terrain : les tuiles non nulles sont mises à plat par colonne (lignes
	# triées et bornes de colonnes en tableaux compactés) une fois par
	# révision, puis chaque tuile est décalée par la caméra avec le même
	# appel `draw_texture_rect_region` et le même ordre qu'auparavant pour
	# garder un rendu identique au pixel près. Un creusement ou une
	# extension de la Faille incrémente `render_revision` et reconstruit
	# les listes.
	var tiles: Array = _terrain_draw_tiles
	var rows_flat: PackedInt32Array = _terrain_draw_rows
	var starts: PackedInt32Array = _terrain_draw_starts
	if _terrain_draw_terrain != terrain \
			or _terrain_draw_revision != revision \
			or _terrain_draw_extended != extended \
			or _terrain_draw_width != terrain.width \
			or _terrain_draw_height != terrain.height \
			or _terrain_draw_atlas_index != atlas_index \
			or _terrain_draw_atlas != drawn_atlas:
		var crop := terrain_atlas_crop(atlas_index)
		var frame_data: Array = []
		var cached: Variant = _terrain_frames_cache.get(atlas_index, null)
		if cached is Dictionary \
				and (cached as Dictionary).get("atlas", null) == atlas:
			frame_data = (cached as Dictionary)["frames"] as Array
		else:
			var frame_size := Vector2.ONE * (TERRAIN_TILE_SOURCE * terrain_atlas_zoom(atlas))
			var dest_scale := Vector2(TILE_DRAW / frame_size.x, TILE_DRAW / frame_size.y)
			var atlas_bounds := Rect2(Vector2.ZERO, atlas.get_size())
			for frame in range(16*banks):
				var source := terrain_source_rect(frame, frame_size, crop)
				var visible_source := source.intersection(atlas_bounds)
				if visible_source.size.x <= 0.0 or visible_source.size.y <= 0.0:
					frame_data.append(null)
					continue
				frame_data.append([visible_source, visible_source.size * dest_scale,
					(visible_source.position - source.position) * dest_scale])
			_terrain_frames_cache[atlas_index] = {"atlas": atlas, "frames": frame_data}
		tiles = []
		rows_flat = PackedInt32Array()
		starts = PackedInt32Array()
		var variant_rows := _terrain_variant_rows(terrain, extended)
		var variant_offset := TerrainGenerator.SIDE_PAD if extended else 0
		for cell_x in range(-variant_offset, terrain.width + variant_offset):
			var cache_x := cell_x + variant_offset
			var variants: PackedInt32Array = variant_rows[cache_x]
			var world_x := (float(cell_x) + 0.5) * CELL
			starts.append(tiles.size())
			for cell_y in range(terrain.height):
				var variant := int(variants[cell_y])
				if variant < 0 or variant >= 255:
					continue
				var frame := clampi(variant, 0, 15)
				# Les six régions partagent leur bord avec leurs voisines. Leur
				# position dépend du monde, jamais du défilement de la caméra.
				if banks==6:
					frame += 16*(posmod(cell_x,2)+2*posmod(cell_y,3))
				var info: Variant = frame_data[frame]
				if info == null:
					continue
				var tile := info as Array
				rows_flat.append(cell_y)
				tiles.append([Vector2(world_x, (float(cell_y) + 0.5) * CELL),
					tile[2] as Vector2, tile[1] as Vector2, tile[0] as Rect2])
		starts.append(tiles.size())
		_terrain_draw_terrain = terrain
		_terrain_draw_revision = revision
		_terrain_draw_extended = extended
		_terrain_draw_width = terrain.width
		_terrain_draw_height = terrain.height
		_terrain_draw_atlas_index = atlas_index
		_terrain_draw_atlas = drawn_atlas
		_terrain_draw_tiles = tiles
		_terrain_draw_rows = rows_flat
		_terrain_draw_starts = starts
	var camera := controller.camera
	var min_x := int(floor((camera.x - backdrop_margin) / CELL)) - 1
	var max_x := int(floor((camera.x + 820.0 + backdrop_margin) / CELL)) + 1
	if not extended:
		min_x = maxi(0, min_x)
		max_x = mini(terrain.width - 1, max_x)
	var min_y := maxi(0, int(floor(camera.y / CELL)) - 1)
	var max_y := mini(terrain.height - 1, int(floor((camera.y + 480.0) / CELL)) + 1)
	var column_offset := TerrainGenerator.SIDE_PAD if extended else 0
	var camera_x := camera.x
	var camera_y := camera.y
	var column_count := starts.size() - 1
	for cell_x in range(min_x, max_x + 1):
		var cache_x := cell_x + column_offset
		if cache_x < 0 or cache_x >= column_count:
			continue
		var start := starts[cache_x]
		var finish := starts[cache_x + 1]
		if start == finish:
			continue
		var index := start
		if finish - start > 16:
			var lo := start
			var hi := finish
			while lo < hi:
				var mid := (lo + hi) >> 1
				if rows_flat[mid] < min_y:
					lo = mid + 1
				else:
					hi = mid
			index = lo
		while index < finish:
			var cell_y := rows_flat[index]
			if cell_y > max_y:
				break
			if cell_y >= min_y:
				var tile := tiles[index] as Array
				var world_center := tile[0] as Vector2
				var center := Vector2(world_center.x - camera_x, world_center.y - camera_y)
				draw_texture_rect_region(drawn_atlas,
					Rect2(center - tile_half + (tile[1] as Vector2), tile[2] as Vector2),
					tile[3] as Rect2, tile_tint)
			index += 1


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


func _draw_environment() -> void:
	if controller == null or controller.level_environment == null:
		return
	var env: LevelEnvironment = controller.level_environment
	# Le décor connaît sa marge 20:9 : les rochers naissent hors de la zone
	# réellement visible et les repères couvrent les marges.
	env.view_margin = backdrop_margin
	if env.kind == LevelEnvironment.Kind.NONE:
		return
	var quality := str(controller.effects_quality)
	if quality.is_empty():
		quality = "low" if controller.reduced_effects else "high"
	if not environment_cue_visible(quality):
		return
	var detail := ambient_detail_level(controller)
	match env.kind:
		LevelEnvironment.Kind.ASTEROIDS:
			_draw_asteroid_telegraph(env)
			_draw_asteroids(env, detail)
		LevelEnvironment.Kind.TURBULENCE:
			_draw_turbulence(env, detail)
		LevelEnvironment.Kind.GRAVITY:
			_draw_gravity_wells(env, detail)


func _draw_asteroid_telegraph(env: LevelEnvironment) -> void:
	## Annonce d'une vague : ligne de couloir pointillée et balise pulsée sur
	## le bord d'où les rochers vont entrer. Toujours dessinée, quel que soit
	## le profil graphique.
	if env.asteroid_phase != "telegraph" or env.asteroid_telegraph.is_empty():
		return
	var info := env.asteroid_telegraph
	var lane_y := float(info.get("lane_y", controller.camera.y + 240.0)) \
		- controller.camera.y
	if lane_y < -20.0 or lane_y > 500.0:
		return
	var direction := float(info.get("direction", 1.0))
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.28)
	var warn := Color(1.0, 0.56, 0.24)
	var guide_alpha := 0.14 + 0.10 * pulse
	var x := -backdrop_margin + 12.0
	var right := 820.0 + backdrop_margin - 12.0
	while x < right:
		draw_line(Vector2(x, lane_y), Vector2(minf(x + 22.0, right), lane_y),
			Color(warn.r, warn.g, warn.b, guide_alpha), 1.2, true)
		x += 46.0
	var left_edge := -backdrop_margin + 4.0
	var right_edge := 820.0 + backdrop_margin - 14.0
	var edge_x := left_edge if direction > 0.0 else right_edge
	draw_rect(Rect2(edge_x, lane_y - 38.0, 10.0, 76.0),
		Color(1.0, 0.5, 0.2, 0.30 + 0.35 * pulse), true)
	draw_rect(Rect2(edge_x, lane_y - 38.0, 10.0, 76.0),
		Color(1.0, 0.72, 0.4, 0.9), false, 1.0)
	var chevron_x := (left_edge + 18.0) if direction > 0.0 \
		else (right_edge - 8.0)
	for index in range(2):
		var base := Vector2(chevron_x + direction * float(index) * 13.0, lane_y)
		var tip := base + Vector2(direction * 9.0, 0.0)
		var arrow_color := Color(1.0, 0.76, 0.42, 0.5 + 0.4 * pulse)
		draw_line(base + Vector2(0.0, -10.0), tip, arrow_color, 2.2, true)
		draw_line(base + Vector2(0.0, 10.0), tip, arrow_color, 2.2, true)


func _draw_asteroids(env: LevelEnvironment, detail: int) -> void:
	for value in env.asteroids:
		var rock := value as Dictionary
		var screen := (rock["position"] as Vector2) - controller.camera
		var radius := float(rock["radius"])
		if screen.x < -60.0 - backdrop_margin \
				or screen.x > 880.0 + backdrop_margin \
				or screen.y < -60.0 or screen.y > 540.0:
			continue
		var rotation := float(rock["rotation"])
		var shape_index := int(rock["shape"])
		var points := _asteroid_polygon(screen, radius, rotation, shape_index)
		draw_colored_polygon(points, ASTEROID_FILL)
		if detail >= 1:
			var facet := _asteroid_polygon(screen
				+ Vector2(-radius * 0.18, -radius * 0.14), radius * 0.52,
				rotation + 0.5, shape_index + 2)
			draw_colored_polygon(facet, ASTEROID_FACET)
		draw_polyline(_closed_polyline(points), ASTEROID_OUTLINE, 1.6, true)
		if detail >= 2:
			var crater := _asteroid_polygon(screen
				+ Vector2(radius * 0.28, radius * 0.18), radius * 0.16, rotation,
				shape_index)
			draw_colored_polygon(crater, ASTEROID_CRATER)


func _draw_turbulence(env: LevelEnvironment, detail: int) -> void:
	## Rafale : quatre flèches pendant l'annonce, puis traînées courtes
	## (5 à 12 selon le profil) qui défilent dans le sens du vent. Aucun voile
	## plein écran : les projectiles restent lisibles.
	if env.turbulence_phase != "warning" and env.turbulence_phase != "gust":
		return
	var direction := env.turbulence_direction
	if direction.length_squared() < 0.01:
		return
	var perp := Vector2(-direction.y, direction.x)
	var active := env.turbulence_phase == "gust"
	var frames := float(controller.state.time_frames)
	if not active:
		var arrow_color := Color(0.66, 0.93, 1.0, 0.5)
		var origin_center := Vector2(410.0, 240.0) - direction * 150.0
		for index in range(4):
			var origin := origin_center + perp * (float(index) - 1.5) * 86.0
			var tip := origin + direction * 70.0
			draw_line(origin, tip, arrow_color, 2.4, true)
			draw_line(tip, tip - direction * 16.0 + perp * 9.0, arrow_color,
				2.4, true)
			draw_line(tip, tip - direction * 16.0 - perp * 9.0, arrow_color,
				2.4, true)
		return
	var quality := str(controller.effects_quality)
	if quality.is_empty():
		quality = "low" if controller.reduced_effects else "high"
	var count := environment_streak_count(quality)
	var base_color := Color(0.55, 0.9, 1.0)
	var span := 820.0 + backdrop_margin * 2.0
	var streak_edge := 120.0
	for index in range(count):
		var hash_a := _variety_hash(index * 37 + 11, 3, 17)
		var hash_b := _variety_hash(index * 53 + 7, 19, 29)
		var speed := 7.0 + float(index % 3) * 2.5
		var travel := fposmod(float(index) * 61.0 + frames * speed,
			span + streak_edge * 2.0)
		var lateral := (float(hash_a % 1000) / 1000.0 - 0.5) * 520.0
		var center := Vector2(410.0, 240.0) + perp * lateral \
			+ direction * (travel - (span * 0.5 + streak_edge))
		var half_length := 14.0 + float(hash_b % 12)
		var alpha := 0.24 + float(hash_a % 24) * 0.004
		draw_line(center - direction * half_length,
			center + direction * half_length,
			Color(base_color.r, base_color.g, base_color.b, alpha), 1.6, true)
		if detail >= 1:
			draw_line(center - direction * half_length,
				center + direction * (half_length - 7.0),
				Color(0.86, 0.97, 1.0, alpha + 0.16), 1.2, true)


func _draw_gravity_wells(env: LevelEnvironment, detail: int) -> void:
	## Puits gravitationnels : anneaux concentriques et cœur en losange. En
	## profil faible, deux anneaux et le cœur restent visibles ; les flèches
	## d'attraction et l'anneau interne s'ajoutent au-dessus.
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.08)
	for index in range(env.gravity_wells.size()):
		var well := env.gravity_wells[index] as Dictionary
		var screen := (well["position"] as Vector2) - controller.camera
		var radius := float(well["radius"])
		if screen.x < -radius - 20.0 - backdrop_margin \
				or screen.x > 840.0 + radius + backdrop_margin \
				or screen.y < -radius - 20.0 or screen.y > 500.0 + radius:
			continue
		var active := env.gravity_in_field and env.gravity_field_index == index
		var base := Color(0.62, 0.48, 1.0)
		var alpha := (0.42 if active else 0.24) + 0.10 * pulse
		draw_arc(screen, radius, 0.0, TAU, 48,
			Color(base.r, base.g, base.b, alpha), 2.0 if active else 1.5, true)
		draw_arc(screen, radius * 0.62, 0.0, TAU, 36,
			Color(base.r, base.g, base.b, alpha * 0.75), 1.2, true)
		if detail >= 1:
			draw_arc(screen, radius * 0.31, 0.0, TAU, 28,
				Color(base.r, base.g, base.b, alpha * 0.65), 1.0, true)
		var core := radius * 0.08 + 2.5 * pulse
		draw_colored_polygon(PackedVector2Array([
			screen + Vector2(0.0, -core), screen + Vector2(core, 0.0),
			screen + Vector2(0.0, core), screen + Vector2(-core, 0.0)]),
			Color(0.88, 0.8, 1.0, 0.94))
		if active and detail >= 1:
			for tick in range(4):
				var angle := TAU * float(tick) / 4.0 + frames * 0.01
				var direction := Vector2(cos(angle), sin(angle))
				var tail := screen + direction * radius * 0.92
				var tip := screen + direction * radius * 0.76
				var side := Vector2(-direction.y, direction.x) * 5.0
				var pull_color := Color(0.84, 0.74, 1.0, 0.55)
				draw_line(tail, tip, pull_color, 1.6, true)
				draw_line(tip, tip + direction * 8.0 + side, pull_color, 1.5, true)
				draw_line(tip, tip + direction * 8.0 - side, pull_color, 1.5, true)


func _draw_resources(held_only := false) -> void:
	## Deux passes : les ressources libres sous la pince, les ressources tenues
	## au-dessus. Un Taker porte sa cible comme un enfant ; l'objet tenu doit
	## donc rester visible entre les mâchoires, pas disparaître derrière elles.
	## La première passe mémorise les rares ressources tenues : la seconde ne
	## relit pas toute la liste du niveau.
	var camera := controller.camera
	if held_only:
		for value in _held_resources_cache:
			var held := value as ResourceNode
			if held == null:
				continue
			var held_screen := held.position - camera
			if held_screen.x < -50 - backdrop_margin or held_screen.y < -50 \
					or held_screen.x > 870 + backdrop_margin or held_screen.y > 530:
				continue
			var held_texture := HangarAssets.texture(ResourceNode.texture_id(held.kind))
			if held_texture == null:
				continue
			var held_scale := ResourceNode.draw_scale(held.kind)
			_draw_texture_centered(held_texture, held_screen, 0.0,
				Vector2(held_scale, held_scale), Color(1, 1, 1, 0.92))
		_held_resources_cache.clear()
		return
	_held_resources_cache.clear()
	var frames := float(controller.state.time_frames)
	var level_number := int(controller.state.level_number)
	if level_number != _resource_glow_level:
		_resource_glow_level = level_number
		_resource_glow_color = PALETTES.zone_palette(level_number)["accent"] as Color
	var glow_color := _resource_glow_color
	for value in controller.environment.resources:
		var node := value as ResourceNode
		if node == null:
			continue
		if node.state == "tractor":
			_held_resources_cache.append(node)
			continue
		# Une ressource tenue ne flotte pas : le cristal doit rester fixé dans
		# les mâchoires pendant toute la rentrée, sans oscillation verticale.
		var world := node.position + ResourceNode.bob_offset(node.bob_phase)
		var screen := world - camera
		if screen.x < -50 - backdrop_margin or screen.y < -50 \
				or screen.x > 870 + backdrop_margin or screen.y > 530:
			continue
		var texture := HangarAssets.texture(ResourceNode.texture_id(node.kind))
		if texture == null:
			continue
		var scale_value := ResourceNode.draw_scale(node.kind)
		# Halo et éclats en orbite : les ressources flottantes respirent.
		var pulse := sparkle_alpha(controller.state.time_frames,
			node.bob_phase, 0.09)
		draw_circle(screen, 16.0 + 2.0 * pulse,
			Color(glow_color.r, glow_color.g, glow_color.b,
				0.10 + 0.06 * pulse), true, -1.0, true)
		draw_arc(screen, 14.0 + 3.0 * pulse, 0.0, TAU, 20,
			Color(glow_color.r, glow_color.g, glow_color.b,
				0.20 + 0.16 * pulse), 1.2, true)
		for spark_index in range(2):
			var angle := frames * 0.05 + node.bob_phase \
				+ float(spark_index) * PI
			var orbit := Vector2.RIGHT.rotated(angle) \
				* (15.5 + 2.5 * sin(frames * 0.07 + float(spark_index)))
			var sparkle := 0.5 + 0.5 * sin(frames * 0.11
				+ float(spark_index) * 2.1 + node.bob_phase)
			var sparkle_at := screen + orbit
			draw_circle(sparkle_at, 1.4,
				Color(1.0, 1.0, 0.92, 0.35 + 0.5 * sparkle),
				true, -1.0, true)
			draw_line(sparkle_at - Vector2(2.6, 0.0),
				sparkle_at + Vector2(2.6, 0.0),
				Color(1.0, 0.98, 0.85, 0.28 * sparkle), 1.0, true)
			draw_line(sparkle_at - Vector2(0.0, 2.6),
				sparkle_at + Vector2(0.0, 2.6),
				Color(1.0, 0.98, 0.85, 0.28 * sparkle), 1.0, true)
		_draw_texture_centered(texture, screen, 0.0,
			Vector2(scale_value, scale_value), Color(1, 1, 1, 0.92))


func _draw_objective() -> void:
	var target := controller.objective
	if target == null or target.hp <= 0:
		# Cœur détruit : plus de sprite ni d'anneaux, seules restent les
		# explosions de la séquence de destruction.
		return
	var screen := target.position - controller.camera
	if screen.x < -120 - backdrop_margin or screen.y < -120 \
			or screen.x > 940 + backdrop_margin or screen.y > 600:
		return
	var boss_pulse := controller.enemies.boss.heart_pulse if controller.enemies != null else 1.0
	var pulse := boss_pulse * (1.0 + sin(float(controller.state.time_frames) * 0.1) * 0.04)
	var alpha := 0.95 if target.activated else 0.48
	var scale_value := pulse * (1.0 if target.activated else 0.75)
	if target.activated:
		var frames_now := float(controller.state.time_frames)
		for ring in range(2):
			var ring_phase := fposmod(frames_now * 0.012 + float(ring) * 0.5, 1.0)
			var ring_radius := 24.0 + ring_phase * 36.0
			draw_arc(screen, ring_radius, 0.0, TAU, 28,
				Color(1.0, 0.42, 0.3, 0.30 * (1.0 - ring_phase)),
				1.8, true)
	for texture_id in [117, 118]:
		var texture := HangarAssets.texture(texture_id)
		if texture == null:
			continue
		var frame := 0
		if controller.state.is_playing():
			var frames_data := DataStore.get_texture(texture_id)
			var sprite := frames_data.get("sprite", {}) as Dictionary
			var frames := maxi(1, int(sprite.get("frames", 1)))
			frame = int(controller.state.time_frames / 8) % frames
		var selected := HangarAssets.texture(texture_id, frame)
		_draw_texture_centered(selected if selected != null else texture, screen, 0.0,
			Vector2(scale_value, scale_value), Color(1, 1, 1, alpha))


func _draw_boss_health() -> void:
	## Barre de vie affichée pendant le combat contre la base-boss, sous le
	## cœur. Dessinée après les parties pour rester lisible par-dessus.
	var target := controller.objective
	if target == null or not target.activated or target.hp <= 0:
		return
	var screen := target.position - controller.camera
	if screen.x < -160.0 - backdrop_margin or screen.y < -160.0 \
			or screen.x > 980.0 + backdrop_margin or screen.y > 640.0:
		return
	var rect := boss_bar_rect(screen)
	var ratio := target.health_ratio()
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.12)
	var boss := controller.enemies.boss if controller.enemies != null else null
	draw_rect(rect.grow(1.0), Color(0, 0, 0, 0.7))
	draw_rect(rect, Color(0.12, 0.04, 0.06, 0.9))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)),
		Color(0.95, 0.2, 0.25, 0.95))
	if boss != null and boss.is_vulnerable():
		# Fenêtre de vulnérabilité : le cœur et sa barre passent en or.
		var exposed := Color(1.0, 0.82, 0.32, 0.22 + 0.16 * pulse)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)),
			exposed, true)
		draw_rect(rect.grow(2.4 + pulse * 1.4),
			Color(1.0, 0.84, 0.38, 0.55 + 0.35 * pulse), false, 1.4)
	else:
		draw_rect(rect.grow(1.5 + pulse),
			Color(1.0, 0.38, 0.32, 0.14 + 0.18 * pulse), false, 1.0)
	var edge_x := rect.position.x + rect.size.x * ratio
	draw_line(Vector2(edge_x, rect.position.y - 2.0),
		Vector2(edge_x, rect.end.y + 2.0),
		Color(1.0, 0.93, 0.72, 0.45 + 0.45 * sin(frames * 0.22)), 2.0, true)
	if boss != null:
		# Trois témoins de palier sous la barre : le palier courant est allumé.
		var pip_width := 10.0
		var pip_height := 3.0
		var pip_gap := 4.0
		var total_width := 3.0 * pip_width + 2.0 * pip_gap
		var pip_x := rect.position.x + (rect.size.x - total_width) * 0.5
		var pip_y := rect.end.y + 4.0
		for index in range(3):
			var pip_rect := Rect2(pip_x + float(index) * (pip_width + pip_gap),
				pip_y, pip_width, pip_height)
			draw_rect(pip_rect.grow(1.0), Color(0, 0, 0, 0.65))
			if index < boss.combat_stage:
				var pip_color := Color(1.0, 0.56, 0.26, 0.95)
				if index == 1:
					pip_color = Color(1.0, 0.38, 0.52, 0.95)
				elif index == 2:
					pip_color = Color(1.0, 0.24, 0.22, 0.95)
				draw_rect(pip_rect, pip_color, true)
			else:
				draw_rect(pip_rect, Color(0.28, 0.14, 0.18, 0.9), true)


static func boss_bar_rect(screen_position: Vector2) -> Rect2:
	return Rect2(screen_position + BOSS_BAR_OFFSET
		- Vector2(BOSS_BAR_SIZE.x / 2.0, 0.0), BOSS_BAR_SIZE)


# --- Ennemis et base ---------------------------------------------------------

func _draw_boss_background() -> void:
	if controller.enemies == null or controller.enemies.boss == null:
		return
	var boss := controller.enemies.boss
	if boss.plan.is_empty():
		return
	var camera := controller.camera
	var heart := boss.heart
	if heart == null:
		return
	var center := heart.position - camera
	# Conduits et parois ajoutés par AlienBaseGenerator.addSides/addLairObj.
	for value in boss.plan.get("sideParts", []):
		var side := value as Dictionary
		var offset_value := side.get("offset", [0, 0]) as Array
		var offset := Vector2(float(offset_value[0]), float(offset_value[1]))
		var texture := HangarAssets.texture(127)
		if texture != null:
			var at := center + offset
			_draw_texture_centered(texture, at, 0.0, Vector2.ONE,
				Color(0.62, 0.38, 0.52, 0.88))
	for value in boss.parts:
		var part := value as BossPart
		if part == null or part.dead:
			continue
		var pipe := HangarAssets.texture(126)
		if pipe != null:
			_draw_texture_centered(pipe, part.position - camera, 0.0,
				Vector2.ONE, Color(0.38, 0.22, 0.32, 0.8))


func _draw_enemies() -> void:
	if controller.enemies == null:
		return
	var camera := controller.camera
	# Partie statique de la base.
	for value in controller.enemies.boss.parts:
		var part := value as BossPart
		if part == null or part.dead:
			continue
		var profile := controller.enemies.database.get_profile_shared(part.profile_id)
		if profile.is_empty():
			continue
		var screen := part.position - camera
		if screen.x < -100 - backdrop_margin or screen.y < -100 \
				or screen.x > 920 + backdrop_margin or screen.y > 600:
			continue
		var texture_id := int(profile.get("texture", 0))
		var frames := maxi(1, int(profile.get("frames", 1)))
		var frame := 0
		if frames > 1 and (part.damage_flash > 0.0
				or controller.enemies.boss.parts_frame2 > 0):
			frame = 1
		var texture := HangarAssets.texture(texture_id, frame)
		if texture == null:
			continue
		var tint := Color(1, 0.55, 0.55) if part.damage_flash > 0.0 else Color(1, 1, 1, 0.94)
		_draw_texture_centered(texture, screen, part.rotation, Vector2.ONE, tint)
		_draw_enemy_health(part, screen)
	# Aliens mobiles.
	for value in controller.enemies.enemies:
		var alien := value as EnemyAlien
		if alien == null or not alien.alive():
			continue
		var screen := alien.position - camera
		if screen.x < -100 - backdrop_margin or screen.y < -100 \
				or screen.x > 920 + backdrop_margin or screen.y > 540:
			continue
		_draw_alien(alien, screen)
	# Espions.
	for value in controller.enemies.spies:
		var spy := value as EnemySpy
		if spy == null or not spy.alive():
			continue
		var screen := spy.position - camera
		var texture_id := 186
		if spy.phase == 2:
			texture_id = 187
		var texture := HangarAssets.texture(texture_id)
		if texture != null:
			_draw_texture_centered(texture, screen, spy.rotation, Vector2.ONE,
				Color(1, 0.62, 0.8, 0.96))
		if spy.phase == 1:
			var head := HangarAssets.texture(188)
			if head != null:
				_draw_texture_centered(head, screen + Vector2(0, -18), 0.0,
					Vector2.ONE, Color(1, 0.7, 0.9, 0.9))
	# Faisceaux, rayons et bras ravisseur.
	_draw_boss_hazards()


func _draw_alien(alien: EnemyAlien, screen: Vector2) -> void:
	# Galaxy.recreateTextures régénère le corps de chaque niveau ; les
	# textures 33/36/38 ne servent plus que de secours. Le profil n'est lu en
	# référence (sans copie profonde) que lorsque cette texture manque.
	var texture := alien.appearance.get("texture", null) as Texture2D
	if texture == null:
		var profile := controller.enemies.database.get_profile_shared(alien.profile_id)
		var texture_id := int(profile.get("texture", 33))
		var frames := maxi(1, int(profile.get("frames", 2)))
		var frame := clampi(alien.visual_frame, 0, frames - 1)
		texture = HangarAssets.texture(texture_id, frame)
	if texture == null:
		return
	var tint := Color(1, 0.5, 0.5) if alien.damage_flash > 0.0 else Color.WHITE
	var limb_scale := 1.0
	if alien.is_farm_boss:
		# Aura lisible autour du boss mobile, sans nouvelle texture : le coût
		# reste deux primitives et le boss se distingue des gros aliens.
		var frames_now := float(controller.state.time_frames)
		var pulse := 0.9 + 0.1 * sin(frames_now * 0.22)
		var aura := alien.bounds * alien.visual_scale
		draw_circle(screen, aura * 1.45 * pulse,
			Color(0.95, 0.16, 0.08, 0.10), true, -1.0, true)
		draw_arc(screen, aura * 1.5 * pulse, 0.0, TAU, 40,
			Color(1.0, 0.38, 0.22, 0.48), 2.0, true)
		if alien.damage_flash <= 0.0:
			tint = Color(1.0, 0.8, 0.7, 1.0)
		limb_scale = alien.visual_scale
	draw_set_transform(screen, alien.rotation,
		Vector2.ONE * alien.visual_scale)
	draw_texture_rect(texture, _texture_rect(texture), false, tint)
	if alien.size >= 64:
		# AlienPart : bras (42) et mains (40) du grand alien, recolorés par
		# la matrice du niveau comme aplyColorsToTexture dans l'original. Les
		# membres suivent l'échelle du boss pour rester solidaires du corps.
		var part_tint: Color = alien.appearance.get("tint", Color.WHITE) as Color
		var hand := HangarAssets.texture(40, 0)
		var neck := HangarAssets.texture(42, 0)
		var limb_tint := tint * part_tint
		var hand_rect := _texture_rect(hand) if hand != null else Rect2()
		var neck_rect := _texture_rect(neck) if neck != null else Rect2()
		for side in [-1.0, 1.0]:
			var angle: float = alien.rotation + float(side) * 0.55
			var direction := Vector2(cos(angle), sin(angle))
			if neck != null:
				draw_set_transform(screen + direction * 17.0 * limb_scale,
					angle, Vector2(0.9, 0.9) * limb_scale)
				draw_texture_rect(neck, neck_rect, false, limb_tint)
			if hand != null:
				draw_set_transform(screen + direction * 32.0 * limb_scale,
					angle, Vector2(0.85, 0.85) * limb_scale)
				draw_texture_rect(hand, hand_rect, false, limb_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_enemy_health(alien, screen)
	_draw_role_marker(alien, screen)
	if alien.is_shooter:
		var marker := HangarAssets.texture(87, 0)
		if marker != null:
			_draw_texture_centered(marker, screen + Vector2(0, -alien.bounds - 6),
				0.0, Vector2(0.35, 0.35), Color(1, 0.4, 0.35, 0.7))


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


func _draw_role_marker(alien: EnemyAlien, screen: Vector2) -> void:
	## Marqueur discret du rôle : arcs colorés ou pictogramme, sans texture.
	var color := _enemy_role_color(str(alien.role))
	if color == Color.WHITE:
		return
	var radius := alien.bounds * alien.visual_scale
	match str(alien.role):
		EnemyAlien.ROLE_FAST:
			for side in [-0.9, PI - 0.9]:
				draw_arc(screen, radius + 4.0, side, side + 1.8, 8,
					Color(color.r, color.g, color.b, 0.72), 2.0, true)
		EnemyAlien.ROLE_TANK:
			draw_arc(screen, radius + 5.0, 0.0, TAU, 28,
				Color(color.r, color.g, color.b, 0.52), 2.4, true)
			draw_arc(screen, radius + 9.0, -0.65, 0.65, 8,
				Color(color.r, color.g, color.b, 0.85), 2.0, true)
			draw_arc(screen, radius + 9.0, PI - 0.65, PI + 0.65, 8,
				Color(color.r, color.g, color.b, 0.85), 2.0, true)
		EnemyAlien.ROLE_RANGED:
			var top := screen + Vector2(0.0, -radius - 16.0)
			draw_arc(top, 5.0, 0.0, TAU, 12,
				Color(color.r, color.g, color.b, 0.85), 1.6, true)
			draw_line(top + Vector2(-8.0, 0.0), top + Vector2(8.0, 0.0),
				Color(color.r, color.g, color.b, 0.85), 1.4, true)
			draw_line(top + Vector2(0.0, -8.0), top + Vector2(0.0, 8.0),
				Color(color.r, color.g, color.b, 0.85), 1.4, true)
		EnemyAlien.ROLE_SUPPORT:
			var top := screen + Vector2(0.0, -radius - 17.0)
			draw_rect(Rect2(top.x - 5.0, top.y - 1.5, 10.0, 3.0),
				Color(color.r, color.g, color.b, 0.88), true)
			draw_rect(Rect2(top.x - 1.5, top.y - 5.0, 3.0, 10.0),
				Color(color.r, color.g, color.b, 0.88), true)


func _draw_alien_telegraphs(camera: Vector2) -> void:
	## Avertissements des rôles : appelés après les effets, donc au-dessus du
	## vaisseau, des boucliers et des projectiles, mais sous les hazards du boss
	## et les HUD. Uniquement des primitives vectorielles.
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.32)
	for value in controller.enemies.enemies:
		var alien := value as EnemyAlien
		if alien == null or not alien.alive():
			continue
		var screen := alien.position - camera
		if screen.x < -440.0 - backdrop_margin or screen.y < -440.0 \
				or screen.x > 1260.0 + backdrop_margin or screen.y > 1000.0:
			continue
		if alien.is_telegraphing():
			_draw_enemy_telegraph(alien, screen, camera, pulse)
		if alien.heal_flash_frames > 0:
			var flash := clampf(float(alien.heal_flash_frames)
				/ float(EnemyAlien.SUPPORT_FLASH_FRAMES), 0.0, 1.0)
			var ring := 24.0 + (1.0 - flash) \
				* maxf(40.0, EnemyAlien.SUPPORT_RADIUS - 24.0)
			draw_arc(screen, ring, 0.0, TAU, 36,
				Color(0.45, 1.0, 0.62, flash * 0.82), 2.6, true)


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


func _draw_enemy_telegraph(alien: EnemyAlien, screen: Vector2,
		camera: Vector2, pulse: float) -> void:
	var progress := alien.telegraph_progress()
	var color := _enemy_role_color(str(alien.role))
	var direction := Vector2(cos(alien.telegraph_angle), sin(alien.telegraph_angle))
	match alien.telegraph_kind:
		"dash":
			var length := maxf(60.0, alien.telegraph_range)
			var tip := screen + direction * length
			var perp := Vector2(-direction.y, direction.x)
			_draw_telegraph_line(screen, tip, color,
				0.30 + progress * 0.28, 3.4 + progress * 3.2)
			draw_line(screen, tip,
				Color(1.0, 0.96, 0.85, 0.30 + progress * 0.34), 1.1, true)
			draw_line(tip + perp * 12.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.2, true)
			draw_line(tip - perp * 12.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.2, true)
			draw_line(tip + perp * 12.0, tip,
				Color(color.r, color.g, color.b, 0.95), 2.6, true)
			draw_line(tip - perp * 12.0, tip,
				Color(color.r, color.g, color.b, 0.95), 2.6, true)
			_draw_progress_arc(screen, alien.bounds + 8.0, progress, color)
		"slam":
			var radius := maxf(22.0, alien.bounds * alien.visual_scale + 12.0)
			draw_circle(screen, radius * (0.62 + 0.38 * progress),
				Color(color.r, color.g, color.b, 0.07 + 0.14 * progress), true)
			draw_arc(screen, radius, 0.0, TAU, 32,
				Color(0.01, 0.02, 0.05, 0.42), 5.0, true)
			draw_arc(screen, radius, 0.0, TAU, 32,
				Color(color.r, color.g, color.b, 0.52 + 0.34 * pulse), 2.8, true)
			_draw_progress_arc(screen, radius - 4.0, progress, color)
			var tip := screen + direction * maxf(50.0, alien.telegraph_range)
			var perp := Vector2(-direction.y, direction.x)
			_draw_telegraph_line(screen, tip, color,
				0.24 + progress * 0.24, 2.4 + progress * 2.0)
			draw_line(tip + perp * 10.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.0, true)
			draw_line(tip - perp * 10.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.0, true)
			draw_line(tip + perp * 10.0, tip,
				Color(color.r, color.g, color.b, 0.92), 2.4, true)
			draw_line(tip - perp * 10.0, tip,
				Color(color.r, color.g, color.b, 0.92), 2.4, true)
		"shot":
			## Le réticule vise le point annoncé (module ciblé) au lieu de
			## prolonger systématiquement le trait à 360 px au-delà de la cible.
			var aim_point: Vector2 = alien.telegraph_target_position - camera
			var aim_vector: Vector2 = aim_point - screen
			var length := clampf(aim_vector.length(), 48.0,
				maxf(48.0, alien.telegraph_range))
			var tip := screen + direction * length
			_draw_telegraph_line(screen, tip, color,
				0.26 + progress * 0.26, 2.2 + progress * 2.2)
			draw_line(screen, tip,
				Color(1.0, 0.9, 0.94, 0.24 + progress * 0.34), 1.0, true)
			var ring_radius := 9.0 + 4.0 * pulse
			draw_arc(tip, ring_radius, 0.0, TAU, 18,
				Color(0.01, 0.02, 0.05, 0.55), 3.8, true)
			draw_arc(tip, ring_radius, 0.0, TAU, 18,
				Color(color.r, color.g, color.b, 0.95), 2.2, true)
			draw_line(tip + Vector2(-14.0, 0.0), tip + Vector2(-6.0, 0.0),
				Color(0.01, 0.02, 0.05, 0.5), 3.6, true)
			draw_line(tip + Vector2(6.0, 0.0), tip + Vector2(14.0, 0.0),
				Color(0.01, 0.02, 0.05, 0.5), 3.6, true)
			draw_line(tip + Vector2(-14.0, 0.0), tip + Vector2(-6.0, 0.0),
				Color(color.r, color.g, color.b, 0.92), 2.0, true)
			draw_line(tip + Vector2(6.0, 0.0), tip + Vector2(14.0, 0.0),
				Color(color.r, color.g, color.b, 0.92), 2.0, true)
			_draw_progress_arc(screen, alien.bounds + 8.0, progress, color)
		"heal":
			var radius := maxf(30.0, alien.telegraph_range)
			## Zone de soin réelle (170 px) : remplissage plus léger pour ne pas
			## masquer les alliés ni les autres télégraphes qu'elle recouvre.
			draw_circle(screen, radius,
				Color(color.r, color.g, color.b, 0.04 + 0.07 * progress), true)
			draw_arc(screen, radius, 0.0, TAU, 48,
				Color(0.01, 0.02, 0.05, 0.32), 4.4, true)
			draw_arc(screen, radius, 0.0, TAU, 48,
				Color(color.r, color.g, color.b, 0.36 + 0.26 * pulse), 2.2, true)
			draw_arc(screen, radius * (0.35 + 0.6 * progress), 0.0, TAU, 40,
				Color(0.74, 1.0, 0.80, 0.34 + 0.30 * progress), 2.2, true)
			_draw_progress_arc(screen, alien.bounds + 9.0, progress, color)


func _draw_enemy_health(enemy: EnemyBase, screen: Vector2) -> void:
	var alien := enemy as EnemyAlien
	if alien != null and alien.is_farm_boss:
		# Le boss a sa barre pleine largeur en haut de l'écran.
		return
	if enemy.max_hp <= 1 or enemy.hp >= enemy.max_hp:
		return
	var ratio := clampf(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0)
	var width := 26.0 if enemy.size < 8 else 38.0
	draw_rect(Rect2(screen.x - width / 2.0, screen.y - enemy.bounds - 10, width, 3),
		Color(0, 0, 0, 0.65))
	draw_rect(Rect2(screen.x - width / 2.0, screen.y - enemy.bounds - 10, width * ratio, 3),
		Color(1, 0.28, 0.28, 0.95))


func _draw_farm_boss_hazards(canvas = null) -> void:
	var target = canvas if canvas != null else self
	## Avertissements des attaques de palier : le cercle se remplit pendant le
	## délai de garde, puis laisse une onde courte après l'impact. Aucun effet
	## texturé n'est créé ici : le budget du banc reste réservé aux explosions.
	var farm := controller.enemies.farm
	if farm == null:
		return
	var font := HangarAssets.font()
	var frames := float(controller.state.time_frames)
	for value in farm.boss_attacks:
		var attack: Variant = value
		if bool(attack.finished):
			continue
		var center: Vector2 = attack.center - controller.camera
		var radius: float = attack.radius
		if bool(attack.is_telegraphing()):
			var progress: float = attack.progress()
			var pulse := 0.5 + 0.5 * sin(frames * 0.28)
			target.draw_circle(center, radius,
				Color(1.0, 0.12, 0.06, 0.06 + progress * 0.12), true)
			target.draw_arc(center, radius, 0.0, TAU, 64,
				Color(1.0, 0.34, 0.18, 0.42 + progress * 0.35), 2.0, true)
			target.draw_arc(center, radius * (0.45 + progress * 0.45), -PI / 2.0,
				-PI / 2.0 + TAU * maxf(progress, 0.03), 48,
				Color(1.0, 0.72, 0.38, 0.55 + 0.3 * pulse), 3.0, true)
			# Quatre repères fixes : la zone dangereuse reste lisible même
			# quand le remplissage passe sous le vaisseau.
			for tick in range(4):
				var angle := float(tick) * PI / 2.0 + PI / 4.0
				var inner := center + Vector2(cos(angle), sin(angle)) * (radius - 5.0)
				var outer := center + Vector2(cos(angle), sin(angle)) * (radius + 5.0)
				target.draw_line(inner, outer, Color(1.0, 0.55, 0.3, 0.75), 2.0, true)
			var text_color := Color(1.0, 0.78, 0.52, 0.9)
			# Garde le nom de l'attaque dans l'écran, y compris pour une nova
			# centrée près du bord haut.
			var label_x := clampf(center.x - 80.0, 0.0, 660.0)
			var label_y := clampf(center.y - radius - 9.0, 54.0, 470.0)
			target.draw_string(font, Vector2(label_x, label_y),
				str(attack.label()), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 10,
				text_color)
		else:
			var impact: float = attack.impact_progress()
			var alpha := maxf(0.0, 1.0 - impact)
			target.draw_circle(center, radius * (1.0 + impact * 0.28),
				Color(1.0, 0.52, 0.16, alpha * 0.42), false, 3.0, true)
			target.draw_circle(center, radius * 0.72 * (1.0 + impact * 0.15),
				Color(1.0, 0.78, 0.38, alpha * 0.22), true)


func _draw_farm_boss_bar(canvas = null) -> void:
	var target = canvas if canvas != null else self
	var farm := controller.enemies.farm
	if farm == null or farm.boss == null or not farm.boss.alive():
		return
	var boss := farm.boss
	var ratio := clampf(float(boss.hp) / float(maxi(1, boss.max_hp)), 0.0, 1.0)
	var font := HangarAssets.font()
	var width := 320.0
	var left := (820.0 - width) / 2.0
	# Bandeau sombre : le titre et les PV restent lisibles même quand le
	# boss passe derrière eux.
	target.draw_rect(Rect2(left - 8.0, 4.0, width + 16.0, 44.0),
		Color(0.02, 0.03, 0.05, 0.62), true)
	target.draw_string(font, Vector2(left, 16.0),
		DataStore.get_text("UI_FARM_BOSS_BAR", "default") % farm.wave,
		HORIZONTAL_ALIGNMENT_CENTER, width, 10, Color(1.0, 0.66, 0.5, 0.95))
	target.draw_rect(Rect2(left, 21.0, width, 9.0), Color(0.02, 0.03, 0.05, 0.88), true)
	target.draw_rect(Rect2(left, 21.0, width * ratio, 9.0),
		Color(0.92, 0.24, 0.16, 0.96), true)
	target.draw_rect(Rect2(left, 21.0, width, 9.0), Color(1.0, 0.58, 0.38, 0.5), false, 1.0)
	target.draw_string(font, Vector2(left, 42.0),
		DataStore.get_text("UI_FARM_BOSS_HP", "default") % [boss.hp, boss.max_hp],
		HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(1.0, 0.78, 0.66, 0.8))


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


func _draw_boss_hazards() -> void:
	var boss := controller.enemies.boss
	var camera := controller.camera
	var frames := float(controller.state.time_frames)
	# Fenêtre de vulnérabilité : halo doré autour du cœur exposé.
	if boss != null and boss.heart != null and boss.is_vulnerable():
		var heart_screen := boss.heart.position - camera
		var halo_pulse := 0.5 + 0.5 * sin(frames * 0.2)
		var halo_radius := 30.0 + 5.0 * halo_pulse
		draw_circle(heart_screen, halo_radius,
			Color(1.0, 0.82, 0.34, 0.08 + 0.08 * halo_pulse), true)
		draw_arc(heart_screen, halo_radius, 0.0, TAU, 36,
			Color(0.01, 0.02, 0.05, 0.45), 5.0, true)
		draw_arc(heart_screen, halo_radius, 0.0, TAU, 36,
			Color(1.0, 0.84, 0.38, 0.62 + 0.3 * halo_pulse), 2.8, true)
		for tick in range(3):
			var tick_angle := frames * 0.05 + float(tick) * TAU / 3.0
			var inner := heart_screen + Vector2(cos(tick_angle), sin(tick_angle)) * (halo_radius + 4.0)
			var outer := heart_screen + Vector2(cos(tick_angle), sin(tick_angle)) * (halo_radius + 11.0)
			draw_line(inner, outer, Color(1.0, 0.9, 0.55, 0.9), 2.2, true)
	# Télégraphes des attaques de zone : zone remplie, anneau de progression
	# et repères fixes pour lire le danger avant l'impact.
	for value in boss_strike_telegraphs():
		var telegraph := value as Dictionary
		var center: Vector2 = telegraph["center"]
		var radius := float(telegraph["radius"])
		var progress := float(telegraph["progress"])
		var color: Color = telegraph["color"]
		var pulse := float(telegraph["pulse"])
		draw_circle(center, radius, Color(color.r, color.g, color.b, 0.06 + 0.14 * progress), true)
		draw_circle(center, radius * (0.25 + 0.55 * progress),
			Color(color.r, color.g, color.b, 0.08 + 0.12 * progress), true)
		draw_arc(center, radius, 0.0, TAU, 56, Color(0.01, 0.02, 0.05, 0.5), 5.4, true)
		draw_arc(center, radius, 0.0, TAU, 56,
			Color(color.r, color.g, color.b, 0.55 + 0.32 * pulse), 2.6, true)
		draw_arc(center, radius - 4.0, -PI / 2.0,
			-PI / 2.0 + TAU * maxf(progress, 0.03), 48,
			Color(1.0, 0.94, 0.78, 0.6 + 0.35 * progress), 2.4, true)
		for tick in range(4):
			var angle := PI * 0.25 + float(tick) * PI * 0.5
			var direction := Vector2(cos(angle), sin(angle))
			draw_line(center + direction * (radius - 6.0),
				center + direction * (radius + 6.0),
				Color(color.r, color.g, color.b, 0.8), 2.4, true)
		if str(telegraph["kind"]) == "nova":
			draw_arc(center, radius * 0.66, 0.0, TAU, 40,
				Color(color.r, color.g, color.b, 0.4 + 0.3 * pulse), 1.8, true)
		elif str(telegraph["kind"]) == "deluge":
			draw_arc(center, radius * 0.5, 0.0, TAU, 32,
				Color(1.0, 0.86, 0.5, 0.42 + 0.3 * pulse), 2.0, true)
			draw_line(center + Vector2(-radius * 0.7, 0.0),
				center + Vector2(radius * 0.7, 0.0),
				Color(color.r, color.g, color.b, 0.45), 1.6, true)
			draw_line(center + Vector2(0.0, -radius * 0.7),
				center + Vector2(0.0, radius * 0.7),
				Color(color.r, color.g, color.b, 0.45), 1.6, true)
		var marker := 7.0 + 2.0 * pulse
		draw_rect(Rect2(center - Vector2(marker, marker) * 0.5,
			Vector2(marker, marker)), Color(1.0, 0.95, 0.8, 0.7), false, 1.8)
	# Onde d'impact courte après la résolution.
	for value in boss.strikes:
		var strike := value as Dictionary
		if str(strike.get("state", "")) != "impact":
			continue
		var total := maxi(1, int(strike.get("impactTotal", 18)))
		var left := maxi(0, int(strike.get("impactLeft", 0)))
		var alpha := clampf(float(left) / float(total), 0.0, 1.0)
		var center: Vector2 = (strike.get("center", boss.heart.position) as Vector2) - camera
		var radius := float(strike.get("radius", 64.0))
		draw_circle(center, radius * (1.0 + 0.22 * (1.0 - alpha)),
			Color(1.0, 0.62, 0.24, alpha * 0.32), false, 3.0, true)
		draw_circle(center, radius * 0.6, Color(1.0, 0.86, 0.5, alpha * 0.2), true)
	## Télégraphes des rayons du cœur : pendant le compte à rebours (30 pas),
	## une ligne pointillée pulsée montre exactement la trajectoire avant le tir.
	for value in boss_ray_telegraphs():
		var telegraph := value as Dictionary
		var aim_start: Vector2 = telegraph["start"]
		var aim_direction: Vector2 = telegraph["direction"]
		var aim_length: float = float(telegraph["length"])
		var urgency: float = float(telegraph["urgency"])
		var pulse: float = float(telegraph["pulse"])
		var aim_color: Color = telegraph["color"]
		var aim_alpha: float = aim_color.a
		draw_line(aim_start, aim_start + aim_direction * aim_length,
			telegraph["glow"], 1.2, true)
		var dash_length := 18.0
		var gap := 14.0
		var travelled := 14.0
		while travelled < aim_length:
			var dash_start := aim_start + aim_direction * travelled
			var dash_end := aim_start + aim_direction * minf(travelled + dash_length, aim_length)
			draw_line(dash_start, dash_end, aim_color, 1.8 + urgency * 0.8, true)
			travelled += dash_length + gap
		var aim_tip := aim_start + aim_direction * (aim_length - 18.0)
		var aim_side := Vector2(-aim_direction.y, aim_direction.x) * 7.0
		draw_line(aim_tip, aim_tip - aim_direction * 12.0 + aim_side, aim_color, 2.0, true)
		draw_line(aim_tip, aim_tip - aim_direction * 12.0 - aim_side, aim_color, 2.0, true)
		if urgency > 0.6:
			draw_arc(aim_start, 10.0 + 4.0 * pulse, 0.0, TAU, 16,
				Color(1.0, 0.6, 0.42, 0.7 * urgency), 2.0, true)
	for value in boss.beams:
		var beam := value as Dictionary
		if not beam.has("end"):
			continue
		var start: Vector2 = beam["mount"] - camera
		var end: Vector2 = beam["end"] - camera
		var direction := start.direction_to(end)
		var length := start.distance_to(end)
		var texture := HangarAssets.texture(83)
		if texture != null:
			var midpoint := (start + end) / 2.0
			var natural := _texture_size(texture)
			var beam_alpha := 0.22 if bool(beam.get("paused", false)) else 0.68
			draw_set_transform(midpoint, direction.angle(),
				Vector2(length / 16.0, 0.7 if beam_alpha < 0.5 else 1.2))
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 0.3, 0.35, beam_alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(end, 4.0, Color(1, 0.55, 0.45, 0.35 if bool(beam.get("paused", false)) else 0.8))
	for value in boss.rays:
		var ray := value as Dictionary
		if not bool(ray.get("firing", false)) or not ray.has("end"):
			continue
		var start: Vector2 = ray["start"] - camera
		var end: Vector2 = ray["end"] - camera
		var direction := start.direction_to(end)
		var texture := HangarAssets.texture(124)
		if texture != null:
			var natural := _texture_size(texture)
			var ray_alpha := 0.24 if bool(ray.get("paused", false)) else 0.72
			draw_set_transform((start + end) / 2.0, direction.angle(),
				Vector2(start.distance_to(end) / 128.0, 0.8))
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 0.38, 0.3, ray_alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var end_texture := HangarAssets.texture(125)
		if end_texture != null:
			_draw_texture_centered(end_texture, end, 0.0, Vector2(0.7, 0.7),
				Color(1, 0.55, 0.35, 0.3 if bool(ray.get("paused", false)) else 0.8))
	if not boss.taker.is_empty():
		# AlieBaseTaker : le lien est un enfant de la base, dessiné derrière
		# le cœur, à chaque image et même au repos.
		var link_texture := HangarAssets.texture(184)
		var arm_position: Vector2 = boss.taker.get("position", boss.heart.position)
		var link_position: Vector2 = boss.taker.get("origin",
			boss.heart.position + Vector2(0, -40))
		if link_texture != null:
			var metrics := BossController.link_metrics(link_position - camera,
				arm_position - camera)
			var center: Vector2 = metrics["position"]
			var link_scale: Vector2 = metrics["scale"]
			var link_natural := HangarAssets.display_size(link_texture)
			draw_set_transform(center, float(metrics["rotation"]), link_scale)
			draw_texture_rect(link_texture, Rect2(-link_natural / 2.0, link_natural),
				false, Color(1, 0.5, 0.7, 0.7))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for explosion_value in boss.explosions:
		var explosion := explosion_value as Dictionary
		var at: Vector2 = explosion.get("position", boss.heart.position) - camera
		draw_circle(at, 9.0, Color(1, 0.35, 0.2, 0.65))
		draw_circle(at, 4.0, Color(1, 0.85, 0.45, 0.9))


func _draw_boss_taker() -> void:
	var boss := controller.enemies.boss
	if boss == null or boss.taker.is_empty():
		return
	var camera := controller.camera
	var taker_position: Vector2 = boss.taker.get("position", boss.heart.position)
	# AlieBaseTaker : `midY = -22` pendant la saisie décale le dessin de la
	# pince au-dessus du module, dont les mâchoires refermées occupent le haut.
	# La valeur n'est réinitialisée qu'à la fin de la retraite.
	if str(boss.taker.get("state", "")) in ["drag", "retreat"]:
		taker_position += Vector2(0, -22)
	# La pince suit `r` (oscillation devant la bouche puis module saisi).
	var taker_texture := HangarAssets.texture(183, int(boss.taker.get("frame", 0)))
	if taker_texture == null:
		taker_texture = HangarAssets.texture(183)
	if taker_texture != null:
		_draw_texture_centered(taker_texture, taker_position - camera,
			float(boss.taker.get("rotation", 0.0)), Vector2.ONE,
			Color(1, 0.55, 0.75, 0.92))


# --- Vaisseau ----------------------------------------------------------------

func _draw_ship_body() -> void:
	if controller.ship == null:
		return
	var ship_modules := controller.ship.modules
	# Résoudre les couches avant les réacteurs : une amélioration ou un
	# remplacement sur place invalide ainsi le cache des réacteurs dès cette
	# image, et le plan de dessin n'est validé qu'une fois par module.
	var plans: Array = []
	plans.resize(ship_modules.size())
	for index in range(ship_modules.size()):
		var value := ship_modules[index] as GameShipModule
		if value != null and value.alive:
			plans[index] = _module_plan_for(value)
	_draw_links()
	_draw_engines()
	for index in range(ship_modules.size()):
		var module := ship_modules[index] as GameShipModule
		if module == null:
			continue
		if not module.alive:
			_draw_dead_module(module)
			continue
		_draw_module(module, plans[index])


func _draw_shield_fields() -> void:
	## Le motif circulaire remplace les 12 ou 16 sprites de chaque bouclier.
	if controller == null or controller.ship == null:
		return
	var frames := float(controller.state.time_frames)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.is_shield:
			continue
		var ratio := clampf(float(module.hp) / float(maxi(1, module.max_hp)), 0.0, 1.0)
		if ratio <= 0.001:
			continue
		var center := module.position - controller.camera
		var radius := module.shield_field_radius()
		if center.x < -radius - 40.0 - backdrop_margin or center.y < -radius - 40.0 \
				or center.x > 860.0 + radius + backdrop_margin \
				or center.y > 520.0 + radius:
			continue
		var phase := float(module.cell.x) * 0.9 + float(module.cell.y) * 1.7
		# Un bouclier abîmé respire plus vite et plus fort.
		var breathe := 1.0 + (0.022 + 0.025 * (1.0 - ratio)) \
			* sin(frames * 0.075 + phase)
		var field_radius := radius * breathe
		var color := EQUIPMENT.color(module.type_id,module.level)
		var reduced := controller.reduced_effects
		draw_circle(center,field_radius,Color(color,0.03+ratio*0.035),true,-1.0,true)
		var speed := 0.0065 if module.type_id==20 else -0.009
		var spin := 0.0 if reduced else frames*speed+phase
		_draw_texture_centered(EQUIPMENT.spark(6 if module.type_id==20 else 7),
			center,spin,Vector2.ONE*(field_radius/22.0),Color(1,1,1,0.14+ratio*0.28))
		if not reduced:
			var sweep := fposmod(frames*speed*2.7+phase,TAU)
			draw_arc(center,field_radius*0.98,sweep,sweep+PI*0.52,18,
				Color(color.lightened(0.45),0.12+ratio*0.30),1.6,true)


func _should_draw_rocket_layer(module: GameShipModule, layer: Dictionary) -> bool:
	## Module.updateLogic : Gun.shoot cache la roquette chargée au tir ; elle
	## réapparaît quand currentDelay < delay / 2. Le test reste unique pour
	## les modules du vaisseau et ceux des ailes de support.
	return not bool(layer.get("rocket", false)) or module.loaded_rocket_visible()


func _draw_support_wings() -> void:
	if controller == null:
		return
	var frames := int(controller.state.time_frames) if controller.state != null else 0
	var wing_tint := Color(0.72, 1.0, 0.86, 0.96)
	for value in controller.support_wings:
		var wing := value as SupportWing
		if wing == null:
			continue
		# Champ du bouclier du support : même rond que les modules 40, mais
		# teinté allié et sans collision (les aliens ne ciblent pas le
		# support, comme dans l'AS3).
		if wing.shield_unit != null and wing.shield_unit.alive:
			var shield_screen := wing.shield_unit.position - controller.camera
			var radius := wing.shield_radius()
			draw_circle(shield_screen, radius,
				Color(0.35, 0.95, 0.7, 0.05), true, -1.0, true)
			draw_arc(shield_screen, radius, 0.0, TAU, 40,
				Color(0.55, 1.0, 0.8, 0.35), 1.5, true)
		for unit_value in wing.units:
			var module := unit_value as GameShipModule
			if module == null:
				continue
			var screen := module.position - controller.camera
			if screen.x < -70 - backdrop_margin or screen.y < -70 \
					or screen.x > 890 + backdrop_margin or screen.y > 550:
				continue
			var art_rotation := MODULE_ART_ROTATION
			var kit_drawn := false
			for layer_value in _layers_for(module):
				var layer := layer_value as Dictionary
				var texture := layer.get("texture", null) as Texture2D
				if texture == null:
					continue
				if bool(layer.get("kit", false)):
					if not kit_drawn:
						kit_drawn = true
						var kit_angle := art_rotation
						if module.is_shooter and module.gun != null:
							kit_angle = module.gun.angle
						TURRET_KIT.draw(self, module, screen, kit_angle, frames, wing_tint)
					continue
				if not _should_draw_rocket_layer(module, layer):
					continue
				var offset := layer.get("offset", Vector2.ZERO) as Vector2
				var scale_value := layer.get("scale", Vector2.ONE) as Vector2
				if module.is_shooter and bool(layer.get("weapon", false)) \
						and module.gun != null:
					var weapon_angle := module.gun.angle
					if not layer.get("pivot",false) and not layer.get("rocket",false):
						offset.x += _visual_recoil(module)
					_draw_texture_centered(texture,
						screen + offset.rotated(weapon_angle), weapon_angle,
						scale_value, wing_tint)
				else:
					var rotation := float(layer.get("rotation", 0.0)) + art_rotation
					_draw_texture_centered(texture, screen + offset.rotated(art_rotation),
						rotation, scale_value, wing_tint)


func _draw_special_waves() -> void:
	if controller == null:
		return
	var frames := float(controller.state.time_frames)
	for value in controller.nuclear_blasts:
		var blast := value as NuclearBlast
		if blast == null:
			continue
		var screen := blast.position - controller.camera
		var radius := blast.blast_radius()
		var fade := 1.0 - blast.progress()
		# Pic blanc au centre, puis anneau orange et onde de choc.
		draw_circle(screen, radius,
			Color(1.0, 0.78, 0.45, 0.06 * fade), true, -1.0, true)
		draw_arc(screen, radius, 0.0, TAU, 64,
			Color(1.0, 0.72, 0.35, 0.85 * fade), 3.0, true)
		draw_arc(screen, radius * 0.92, 0.0, TAU, 48,
			Color(1.0, 0.95, 0.7, 0.35 * fade), 1.5, true)
		var core := 26.0 + float(blast.phase) * 6.0
		draw_circle(screen, core, Color(1.0, 0.97, 0.82, 0.8 * fade),
			true, -1.0, true)
	var pulse := 0.6 + 0.4 * sin(frames * 0.2)
	for value in controller.repair_waves:
		var wave := value as RepairWave
		if wave == null:
			continue
		var screen := wave.center - controller.camera
		draw_arc(screen, wave.radius(), 0.0, TAU, 56,
			Color(0.55, 1.0, 0.78, 0.5 * pulse), 2.0, true)


func _draw_grabbers() -> void:
	if controller.ship == null:
		return
	# Taker.as : la pince sort ouverte jusqu'à la ressource, se referme, puis
	# la ramène au module. Seul le taker du niveau 1 porte le fil (enfant `l`
	# de objects.json) ; les drones Taker2 des niveaux 2-3 volent sans câble.
	# Un drone au repos reste sur le module, sans flamme : `_draw_module`
	# dessine sa couche statique et la boucle ci-dessous ignore les entrées
	# `idle`. TakerMagnet (niveau 4+) reste fixe sur le vaisseau : ses couches
	# statiques sont dessinées par `_draw_module`, sans fil, tige ni copie au
	# bout d'un câble.
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.is_grabber():
			continue
		if not HangarAssets.grabber_extends(module.level):
			continue
		var entries := controller.environment.taker_entries(module.id)
		var art_rotation := controller.ship.rotation + MODULE_ART_ROTATION
		var slot := 0
		for value_entry in entries:
			var taker := value_entry as Dictionary
			var entry_slot := slot
			slot += 1
			var phase := str(taker.get("phase", "idle"))
			if phase == "idle":
				continue
			var claw_screen := (taker.get("pos", module.position) as Vector2) \
				- controller.camera
			# Le fil (texture 109) est l'enfant `l` du symbole `taker` du niveau 1.
			# Taker2 n'en a pas : les drones des niveaux 2 et 3 ne sont pas reliés
			# au module, même pendant leur sortie.
			if HangarAssets.grabber_uses_wire(module.level):
				var offset := taker.get("offset", Vector2.ZERO) as Vector2
				var base_screen := module.position + offset.rotated(art_rotation) \
					- controller.camera
				var delta := claw_screen - base_screen
				var distance := delta.length()
				var angle := delta.angle() if distance > 1.0 else art_rotation
				var wire := HangarAssets.grabber_wire()
				if wire != null and distance > 1.0:
					# Le fil source est un dégradé métallique : sa largeur est
					# fixée à GRABBER_WIRE_WIDTH, sa longueur suit la distance.
					var wire_scale := Vector2(
						distance / float(wire.get_width()),
						HangarAssets.GRABBER_WIRE_WIDTH / float(wire.get_height()))
					_draw_texture_centered(wire,
						(base_screen + claw_screen) * 0.5, angle,
						wire_scale, Color(1, 1, 1, 0.95))
					var wire_frames := float(controller.state.time_frames)
					for spark_index in range(2):
						var travel := fposmod(wire_frames * 0.045
							+ float(spark_index) * 0.5, 1.0)
						var spark_at := claw_screen.lerp(base_screen, travel)
						draw_circle(spark_at, 2.0,
							Color(0.55, 0.95, 1.0, 0.75 - 0.45 * travel),
							true, -1.0, true)
						draw_circle(spark_at, 4.6,
							Color(0.35, 0.8, 1.0, 0.16), true, -1.0, true)
			# Taker oriente sa pince avec `r`, l'angle de déplacement.
			var heading := float(taker.get("heading", 0.0)) + art_rotation
			# Les drones 2-3 n'ont de flamme qu'en vol : elle est dessinée
			# ici, derrière le corps, seulement pour une entrée sortie du
			# module (phase non idle). Au repos, aucune flamme.
			if HangarAssets.grabber_uses_drone(module.level):
				_draw_grabber_flame(claw_screen, heading, entry_slot)
			# Ouverte pendant la sortie, refermée dès qu'elle tient l'objet.
			var closed := phase == "retract"
			var claw := EQUIPMENT.texture(25,module.level,1 if closed else 2)
			var claw_scale := Vector2.ONE
			if claw == null:
				claw = _grabber_claw_texture(module.level,closed)
				claw_scale = HangarAssets.grabber_claw_scale(module.level)
			_draw_texture_centered(claw,claw_screen,heading,claw_scale,Color.WHITE)


func _grabber_claw_texture(level_value: int, closed: bool) -> Texture2D:
	## Niveau 1 : pince fournie (ouverte pendant la sortie, fermée sinon).
	## Niveaux 2-3 : drones HD grabber2.png / grabber3.png ; leur flamme
	## n'est dessinée qu'en vol par `_draw_grabber_flame`.
	if level_value == 1:
		return HangarAssets.grabber_art(closed)
	if HangarAssets.grabber_uses_drone(level_value):
		return HangarAssets.grabber_drone_art(level_value)
	return null


func _draw_grabber_flame(center: Vector2, heading: float, slot: int) -> void:
	## Flamme des drones 2-3 en vol uniquement : longueur et léger balancement
	## pilotés par `state.time_frames`, ancrés sur la tuyère (bord droit du
	## PNG).
	var flame := HangarAssets.grabber_flame_art()
	if flame == null:
		return
	var frames := float(controller.state.time_frames)
	var flame_pose := HangarAssets.grabber_flame_pose(center, heading, frames, slot)
	var direction: Vector2 = flame_pose["direction"]
	var scale_x := float(flame_pose["scale_x"])
	var anchor: Vector2 = flame_pose["anchor"]
	_draw_flame_glow(anchor - direction * (HangarAssets.GRABBER_FLAME_DRAW_SIZE.x
		* scale_x * 0.35), 6.0 * scale_x, Color(0.25, 0.58, 1.0, 0.14))
	_draw_texture_centered(flame, flame_pose["center"],
		float(flame_pose["rotation"]), flame_pose["scale"] as Vector2,
		Color(1, 1, 1, 1))


func _draw_flame_glow(at: Vector2, radius: float, color: Color) -> void:
	## Halo bleu discret derrière la flamme des drones en vol ; méthode à part
	## pour que les sondes de dessin des tests l'ignorent sans rendre d'image.
	draw_circle(at, radius, color, true, -1.0, true)


func _draw_links() -> void:
	var ship := controller.ship
	# La liste des cellules occupées ne change qu'à l'achat ou à la perte
	# d'un module : offsets et frames de liens sont mémorisés.
	if _links_changed(ship.modules):
		_rebuild_links(ship)
	# Le cache des réacteurs dépend de la disposition des modules : il est
	# vidé en même temps que les liens.
	var camera := controller.camera
	var link_tint := Color(1, 1, 1, 0.72)
	var link_rotation := ship.rotation
	for index in range(_link_frames.size()):
		var texture := HangarAssets.texture(53, _link_frames[index])
		if texture == null:
			continue
		var world := ship.position + _link_offsets[index].rotated(link_rotation)
		draw_set_transform(world - camera, link_rotation, Vector2.ONE)
		draw_texture_rect(texture, _texture_rect(texture), false, link_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


func _draw_engines() -> void:
	# La plaque du réacteur reste visible à l'arrêt ; la flamme n'apparaît
	# que pendant une commande de déplacement (`engine_on`), comme dans l'AS3.
	var frames := float(controller.state.time_frames)
	if not _engine_modules_valid:
		_engine_base_modules = _engine_bottom_modules(controller.ship.modules)
		for value in _engine_base_modules:
			var bottom_module := value as GameShipModule
			# Le bas du module dépend de sa texture (les cabines sont plus
			# hautes que la base standard) : le réacteur doit rester visible
			# juste sous le module, avant la flamme.
			_module_visual_bottom(bottom_module)
		_engine_modules_valid = true
		_engine_order_valid = false
	var texture := HangarAssets.texture(79)
	if texture == null:
		return
	var flame := HangarAssets.texture(119)
	var show_flame := flame != null and engine_flame_visible(controller.ship)
	var flame_scale := HangarAssets.flame_scale_x(frames) if show_flame else 1.0
	var flame_offset := HangarAssets.flame_offset(flame_scale) if show_flame else 0.0
	var ambient := ambient_layers_enabled(controller)
	var ship_rotation := controller.ship.rotation
	# L'ordre de dessin des réacteurs dépend de leur position à l'écran
	# (`position.x`), donc de la rotation du vaisseau : il est retri quand la
	# rotation change, comme le faisait `engine_modules` à chaque image.
	if not _engine_order_valid or _engine_order_rotation != ship_rotation:
		_engine_modules_cache = _engine_base_modules.duplicate()
		_engine_modules_cache.sort_custom(_engine_order)
		_engine_bottoms_cache.clear()
		for value in _engine_modules_cache:
			var ordered_module := value as GameShipModule
			_engine_bottoms_cache.append(float(_module_bottom_cache.get(
				ordered_module.get_instance_id(), 25.0)))
		_engine_order_rotation = ship_rotation
		_engine_order_valid = true
	var camera := controller.camera
	var bottom_modules := _engine_modules_cache
	var plate_rect := _texture_rect(texture)
	var plate_tint := Color(1, 1, 1, 1)
	var plate_rotation := ship_rotation + MODULE_ART_ROTATION
	for module_index in range(bottom_modules.size()):
		var module := bottom_modules[module_index] as GameShipModule
		# Le réacteur se cale juste sous la coque : la plaque dépassait de
		# 3 px vers le bas, la flamme suivait d'autant.
		var bottom := float(_engine_bottoms_cache[module_index])
		var offset := Vector2(0, bottom - 2.0).rotated(ship_rotation)
		var screen := module.position + offset - camera
		# Le réacteur d'origine est une plaque verticale placée derrière le
		# module ; comme le vaisseau vole vers le haut, elle devient
		# horizontale et s'intercale entre le module et la flamme.
		draw_set_transform(screen, plate_rotation, Vector2.ONE)
		draw_texture_rect(texture, plate_rect, false, plate_tint)
		if not show_flame:
			continue
		# Timeline de l'objet `engine` d'origine (`engine.f.tl`) : 0,99 -> 0,8 ->
		# 0,99 -> 0,58 -> 0,99 sur 59 frames. La flamme se rétracte vers la buse
		# au lieu de rétrécir sur place : son centre se rapproche de la plaque à
		# mesure qu'elle raccourcit, pour que son bord visible reste collé au
		# réacteur. Tous les réacteurs partagent le cycle du vaisseau.
		# Le sprite d'origine pointe vers la gauche ; le tourner vers l'arrière.
		_draw_texture_centered(flame,
			screen + Vector2(0, flame_offset).rotated(ship_rotation),
			ship_rotation + MODULE_ART_ROTATION,
			Vector2(flame_scale, 1),
			Color(1, 1, 1, 1))
		# Étincelles de propulsion : trois braises par réacteur, en cycle
		# déterministe derrière la flamme (coupées en effets réduits).
		if ambient:
			for spark_index in range(3):
				var cycle := fposmod(frames * 0.055 + float(spark_index) * 0.33
					+ float(module_index) * 0.19, 1.0)
				var side := (float(spark_index) - 1.0) * 5.0 \
					+ sin(frames * 0.2 + float(spark_index) * 1.7
						+ float(module_index)) * 2.2 * cycle
				var ember := screen + Vector2(side, 8.0 + cycle * 27.0).rotated(ship_rotation)
				var ember_alpha := (1.0 - cycle) * 0.8
				if ember_alpha > 0.04:
					draw_circle(ember, 1.0 + 1.5 * (1.0 - cycle),
						Color(1.0, 0.72, 0.32, ember_alpha), true, -1.0, true)
					draw_circle(ember, 0.6 + 0.7 * (1.0 - cycle),
						Color(1.0, 0.96, 0.78, ember_alpha), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


func _draw_module(module: GameShipModule, plan_override: Variant = null) -> void:
	var plan: Array = _module_plan_for(module) if plan_override == null \
		else plan_override as Array
	# Quand un collecteur est sorti, sa couche statique est masquée ici et
	# redessinée dans `_draw_grabbers` : câble + pince au niveau 1, drone +
	# flamme aux niveaux 2-3. Un drone au repos garde sa couche statique,
	# sans flamme.
	var grabber_index := 0
	var camera := controller.camera
	var screen := module.position - camera
	var tint := Color(1, 1, 1, 1)
	if module.damage_flash > 0.0:
		tint = Color(1, 0.52, 0.52, 1)
	var shooter := module.is_shooter
	var weapon_angle := module.gun.angle if shooter and module.gun != null else 0.0
	var art_rotation := controller.ship.rotation + MODULE_ART_ROTATION
	var frames := int(controller.state.time_frames) if controller.state != null else 0
	var button_used := module.button_used
	var fuel_ratio := -1.0
	var kit_drawn := false
	for value in plan:
		var entry := value as Array
		# Le fond et l'art du réservoir sont des couches normales ; seule la
		# tranche de liquide est découpée selon le carburant restant.
		if int(entry[0]) == 1:
			if fuel_ratio < 0.0:
				fuel_ratio = _player_fuel_ratio()
			HangarAssets.draw_fuel_fill(self, screen, entry[1] as Dictionary, 1.0,
				tint.a, fuel_ratio)
			continue
		var flags := int(entry[6])
		if flags & PLAN_KIT:
			# Le kit 60/61/62 dessine son groupe de calques une seule fois, dans
			# l'ordre z du plan, à la place de la boucle de couches ordinaires.
			if not kit_drawn:
				kit_drawn = true
				var kit_angle := art_rotation
				if shooter and module.gun != null:
					kit_angle = weapon_angle
				TURRET_KIT.draw(self, module, screen, kit_angle, frames, tint)
			continue
		if flags & PLAN_ROCKET and not module.loaded_rocket_visible():
			continue
		var offset := entry[3] as Vector2
		if flags & PLAN_GRABBER:
			var slot := int(entry[7])
			if slot < 0:
				slot = grabber_index
			grabber_index += 1
			if controller.environment.taker_out(module, slot):
				continue
		# Module.buttonPressed : le bouton 55/56/57 disparaît après usage,
		# le module et sa barre de PV restent.
		if flags & PLAN_BUTTON and button_used:
			continue
		var texture := entry[1] as Texture2D
		var rect := entry[2] as Rect2
		var scale_value := entry[5] as Vector2
		# Le châssis du module reste solidaire du vaisseau : seule la tourelle
		# (couche marquée `weapon`) suit l'angle de visée du canon.
		if shooter and flags & PLAN_WEAPON:
			# Gun.update : `midX` recule de `backforce` au tir puis revient ; le
			# feu de bouche, lui, reste au point de sortie statique. L'enfant
			# `rocket` du lance-roquettes (placé en (0,0) dans Gun.as) ne subit
			# pas ce recul.
			var recoil := 0.0
			if module.gun != null and not (flags & (PLAN_ROCKET | PLAN_PIVOT)):
				recoil = _visual_recoil(module)
			# La roquette glisse sur les rails pendant la seconde moitié du
			# rechargement. Sa disponibilité et la cadence restent simulées.
			if flags & PLAN_ROCKET and not controller.reduced_effects:
				var reload_ratio := clampf(2.0 * module.current_delay / maxf(1.0,module.delay),0.0,1.0)
				offset.x -= reload_ratio * 6.0
				scale_value *= 1.0 - reload_ratio*0.14
			var weapon_offset := offset + Vector2(recoil, 0.0)
			_draw_texture_centered_pre(texture, rect,
				screen + weapon_offset.rotated(weapon_angle),
				weapon_angle, scale_value, tint)
		else:
			var rotation_value := float(entry[4]) + art_rotation
			if flags & PLAN_ROTOR and not controller.reduced_effects:
				var spin := -0.024 if module.type_id==40 else 0.018
				rotation_value += frames * spin * (1.0+module.level*0.025)
				scale_value *= 1.0 + 0.045*sin(frames*0.11+module.cell.x)
			if flags & PLAN_BUTTON and not controller.reduced_effects:
				scale_value *= 1.0 + 0.025*sin(frames*0.09+module.cell.y)
			_draw_texture_centered_pre(texture, rect,
				screen + offset.rotated(art_rotation),
				rotation_value, scale_value, tint)
	var ratio := clampf(float(module.hp) / float(maxi(1, module.max_hp)), 0.0, 1.0)
	if ratio < 0.999:
		_draw_module_health(module, screen, ratio)
	if module.damage_flash > 0.0 or ratio < 0.45:
		_draw_module_damage_sparks(module, screen, ratio)


func _draw_module_damage_sparks(module: GameShipModule, screen: Vector2,
		ratio: float = -1.0) -> void:
	## Étincelles de panne : elles apparaissent sur un module touché ou très
	## abîmé et changent toutes les 4 frames de simulation.
	if ratio < 0.0:
		ratio = module.health_ratio()
	if module.damage_flash <= 0.0 and ratio >= 0.45:
		return
	var frames := int(controller.state.time_frames)
	var step := int(frames / 4)
	var count := 2 if ratio >= 0.2 else 3
	for index in range(count):
		var seed_a := _variety_hash(step, module.cell.x * 7 + index * 13,
			module.cell.y * 5 + index + 3)
		if seed_a % 6 == 0:
			continue
		var seed_b := _variety_hash(step + 11, module.cell.y * 9 + index * 3,
			module.cell.x + 17)
		var angle := float(seed_a % 628) / 100.0
		var radius := 14.0 + float((seed_b >> 3) % 120) / 10.0
		var at := screen + Vector2(cos(angle), sin(angle)) * radius
		var direction := Vector2.RIGHT.rotated(angle + 1.1)
		var length := 3.5 + float((seed_b >> 7) % 30) / 10.0
		var flicker := 0.65 + 0.35 * sin(float(frames) * 0.3 + float(index) * 2.0)
		var alpha_value := clampf(0.35 + 0.45 * module.damage_flash, 0.0, 0.95) * flicker
		draw_line(at, at + direction * length,
			Color(1.0, 0.8, 0.38, alpha_value), 1.6, true)
		draw_line(at, at - direction * (length * 0.6),
			Color(1.0, 0.97, 0.75, alpha_value * 0.75), 1.0, true)
		draw_circle(at, 1.2, Color(1.0, 0.95, 0.7, alpha_value), true, -1.0, true)


func _draw_dead_module(module: GameShipModule) -> void:
	var texture := HangarAssets.texture(81, 0)
	if texture == null:
		return
	var age := controller.state.time_frames - module.death_frame
	var frame := clampi(int(age / 8), 0, 3)
	var selected := HangarAssets.texture(81, frame)
	if selected == null:
		selected = texture
	# dead.png est en haute résolution : l'échelle du dessin la ramène à
	# l'empreinte 53 x 50 de Module_dead (puis au 0,92 d'origine).
	_draw_texture_centered(selected,
		module.position - controller.camera,
		controller.ship.rotation + MODULE_ART_ROTATION,
		HangarAssets.dead_draw_scale() * 0.92,
		Color(0.5, 0.45, 0.45, 0.75))


func _draw_module_health(module: GameShipModule, screen: Vector2,
		ratio: float = -1.0) -> void:
	if ratio < 0.0:
		ratio = module.health_ratio()
	if ratio >= 0.999:
		return
	var frame := clampi(int(ratio * 4.999), 0, 4)
	var texture := HangarAssets.texture(84, frame)
	if texture == null:
		draw_rect(Rect2(screen.x - 2, screen.y - 18, 4, 14 * ratio), Color(0.75, 0.2, 0.2, 0.9))
		return
	var position := screen + Vector2(-18, (ratio - 1.0) * 12.0).rotated(controller.ship.rotation)
	_draw_texture_centered(texture, position, controller.ship.rotation,
		Vector2(1, ratio * 1.5), Color(1, 1, 1, 0.88))


func _draw_laser_charges() -> void:
	## Le Laser chargé (niveaux 6 à 20) accumule son énergie à la bouche avant
	## le faisceau. Le cercle se ferme et grossit avec `laserCharge`.
	if controller == null or controller.ship == null:
		return
	var frames := float(controller.state.time_frames)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.uses_charged_laser():
			continue
		if module.laser_charge_frames <= 0 or module.gun == null:
			continue
		var muzzle := module.gun.muzzle_position() - controller.camera
		var direction := Vector2.RIGHT.rotated(module.gun.angle)
		var progress := module.laser_charge_ratio()
		var pulse := 0.75 + 0.25 * sin(frames * 0.35)
		var radius := 7.0 + progress * 12.0
		draw_circle(muzzle, radius + 4.0,
			Color(0.18, 0.62, 1.0, (0.10 + progress * 0.14) * pulse),
			true, -1.0, true)
		draw_arc(muzzle, radius + 2.0, 0.0, TAU, 32,
			Color(0.28, 0.62, 1.0, 0.18 + 0.12 * progress), 3.0, true)
		draw_arc(muzzle, radius, -PI / 2.0,
			-PI / 2.0 + TAU * maxf(progress, 0.04), 28,
			Color(0.62, 0.95, 1.0, 0.62 + 0.3 * progress), 2.5, true)
		draw_circle(muzzle, 2.5 + progress * 2.5,
			Color(0.82, 0.99, 1.0, 0.7 + 0.25 * progress), true, -1.0, true)
		draw_line(muzzle, muzzle + direction * (6.0 + progress * 14.0),
			Color(0.5, 0.92, 1.0, 0.42 + 0.3 * progress), 2.0, true)
		for index in range(4):
			var spark_angle := frames * 0.08 + float(index) * PI / 2.0
			var inner := radius + 1.0
			var outer := radius + 4.0 + 3.0 * pulse
			draw_line(muzzle + Vector2.RIGHT.rotated(spark_angle) * inner,
				muzzle + Vector2.RIGHT.rotated(spark_angle) * outer,
				Color(0.6, 0.94, 1.0, 0.35 + 0.35 * progress), 1.2, true)


func _draw_turret_charges() -> void:
	## Anneau de chargement du kit (Railgun, Scatter, Tesla) : dessiné à la
	## bouche pendant les dernières frames avant le tir, quand la tourelle tient
	## une cible. L'anneau grossit et s'opacifie avec l'avancement, avec une
	## pulsation déterministe ; le flash de bouche prend le relais au tir.
	if controller == null or controller.ship == null or not TURRET_KIT.usable():
		return
	var frames := float(controller.state.time_frames)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or module.gun == null:
			continue
		if not TURRET_KIT.is_kit_type(module.type_id):
			continue
		var cooldown := float(module.effective_cooldown_frames())
		var window := minf(KIT_CHARGE_FRAMES, maxf(4.0, cooldown * 0.5))
		if module.gun.target == null or float(module.current_delay) > window:
			continue
		var remaining := maxf(0.0, float(module.current_delay))
		var progress := clampf(1.0 - remaining / window, 0.0, 1.0)
		var key := TURRET_KIT.effect_key(module.type_id, "charge")
		var muzzle := module.gun.muzzle_position() - controller.camera
		var pulse := 0.82 + 0.18 * sin(frames * 0.35 + float(module.cell.x) * 0.9)
		var alpha := clampf((0.28 + 0.62 * progress) * pulse, 0.0, 1.0)
		TURRET_KIT.draw_effect(self, key, muzzle, module.gun.angle,
			0.68 + 0.32 * progress, alpha)


static func projectile_frame(projectile: GameProjectile) -> int:
	## Trame de `Bullet_1` dessinée pour un projectile : celle du module,
	## alignée sur la couleur de la tourelle. Les tirs ennemis ou de test
	## gardent leur propre trame.
	return clampi(projectile.bullet_frame, 0, 17)


func _draw_projectiles() -> void:
	for value in controller.projectiles.projectiles:
		var projectile := value as GameProjectile
		if projectile == null:
			continue
		var screen := projectile.position - controller.camera
		if screen.x < -30 - backdrop_margin or screen.y < -30 \
				or screen.x > 850 + backdrop_margin or screen.y > 510:
			continue
		if projectile.kind == "laser_beam":
			# Faisceau cyan à trois épaisseurs : halo, corps et cœur blanc.
			# L'extrémité est la portée de l'arme, pas un projectile mobile.
			var direction := Vector2.RIGHT.rotated(projectile.rotation)
			var end := screen + direction * projectile.beam_length
			var pulse := 0.82 + 0.18 * sin(float(projectile.lifetime) * 0.7)
			var width := projectile.beam_width
			draw_line(screen, end, Color(0.12, 0.45, 1.0, 0.16 * pulse),
				width * 2.0, true)
			draw_line(screen, end, Color(0.25, 0.82, 1.0, 0.58 * pulse),
				width, true)
			draw_line(screen, end, Color(0.86, 1.0, 1.0, 0.95),
				maxf(2.0, width * 0.32), true)
			draw_circle(screen, 4.0 + width * 0.18,
				Color(0.62, 0.95, 1.0, 0.85), true, -1.0, true)
			draw_circle(end, 3.0, Color(0.55, 0.9, 1.0, 0.7), true, -1.0, true)
			continue
		if projectile.kind == "rail":
			# Railgun : trait bleu-blanc très fin, avec un halo et une traînée.
			var direction := Vector2.RIGHT.rotated(projectile.rotation)
			var tail := screen - direction * minf(projectile.rail_distance, 38.0 + projectile.level*1.35)
			draw_line(tail, screen, Color(0.12, 0.45, 1.0, 0.22), 10.0, true)
			draw_line(tail, screen, Color(0.35, 0.85, 1.0, 0.72), 4.0, true)
			draw_line(tail, screen, Color(0.92, 1.0, 1.0, 0.98), 1.6, true)
			# Tête du projectile : éclair cyan du kit pour le Railgun (60).
			var kit_head := int(projectile.owner_type) == 60 \
				and TURRET_KIT.draw_effect(self, "rail_projectile", screen,
					projectile.rotation, 1.0, projectile.alpha)
			if not kit_head:
				draw_circle(screen, 3.2, Color(0.78, 0.97, 1.0, 0.95), true, -1.0, true)
			continue
		if projectile.kind == "arc":
			# Tesla : éclair violet/cyan en zigzag entre la bouche et les cibles.
			var points: Array = projectile.arc_points
			if points.size() >= 2:
				var pulse := 0.7 + 0.3 * sin(float(projectile.lifetime) * 1.9)
				# L'orbe du projectile Tesla avance le long de l'éclair pendant
				# les 8 frames de l'arc (sinon l'explosion d'impact, dessinée
				# au-dessus, la cacherait entièrement sur la cible).
				var orb_wave := clampf(1.0 - float(projectile.arc_frames - 1) \
					/ float(GameProjectile.TESLA_ARC_FRAMES - 1), 0.0, 1.0)
				var segment_count := points.size() - 1
				for index in range(points.size() - 1):
					var from := (points[index] as Vector2) - controller.camera
					var to := (points[index + 1] as Vector2) - controller.camera
					var segment := to - from
					var normal := Vector2(-segment.y, segment.x).normalized()
					var mid := from + segment * 0.5 \
						+ normal * sin(float(projectile.lifetime) * 1.3 + float(index) * 2.1) * (4.0+0.27*projectile.level)
					draw_line(from, mid, Color(0.45, 0.25, 1.0, 0.22 * pulse), 9.0, true)
					draw_line(mid, to, Color(0.45, 0.25, 1.0, 0.22 * pulse), 9.0, true)
					draw_line(from, mid, Color(0.45, 0.85, 1.0, 0.78 * pulse), 3.0, true)
					draw_line(mid, to, Color(0.45, 0.85, 1.0, 0.78 * pulse), 3.0, true)
					draw_line(from, mid, Color(0.95, 0.98, 1.0, 0.95), 1.2, true)
					draw_line(mid, to, Color(0.95, 0.98, 1.0, 0.95), 1.2, true)
					# Orbe du projectile Tesla (62) : avance de la bouche vers la
					# cible, orienté sur le segment (la queue suit l'éclair).
					var orb_t := clampf(orb_wave * float(segment_count) - float(index),
						0.0, 1.0)
					var along := clampf(orb_t*2.0,0.0,2.0)
					var orb_at := from.lerp(mid,along) if along<=1.0 else mid.lerp(to,along-1.0)
					var kit_orb := int(projectile.owner_type) == 62 and orb_t>0.0 and orb_t<1.0 \
						and TURRET_KIT.draw_effect(self, "tesla_projectile", orb_at,
							segment.angle(), 0.85 + 0.25 * pulse,
							clampf(0.75 + 0.25 * pulse, 0.0, 1.0))
					if not kit_orb:
						draw_circle(to, 3.0, Color(0.8, 0.95, 1.0, 0.85 * pulse), true, -1.0, true)
			continue
		if projectile.kind == "rocket":
			_draw_missile(projectile,screen)
			continue
		if not projectile.is_enemy and _draw_player_bolt(projectile,screen):
			continue
		var texture := HangarAssets.texture(82,projectile_frame(projectile))
		if texture != null:
			var direction := Vector2.RIGHT.rotated(projectile.rotation)
			draw_line(screen-direction*(9.0+projectile.scale*6.0),screen,
				Color(1.0,0.45,0.35,0.26*projectile.alpha),2.6,true)
			var tint := Color(1,0.62,0.52,projectile.alpha) if projectile.is_enemy \
				else Color(1,1,1,projectile.alpha)
			_draw_texture_centered(texture,screen,projectile.rotation,
				Vector2(projectile.scale*projectile.stretch,projectile.scale),tint)


func _draw_player_bolt(p: GameProjectile, at: Vector2) -> bool:
	var slot := -1
	match p.owner_type:
		10: slot=0
		15: slot=1
		35: slot=2
		36: slot=3
		50: slot=4
		61: slot=9
		_: return false
	# Les cinq variantes avancées sont groupées par rang sur la même planche.
	if p.level>5 and slot!=1:
		var column := 4 if slot==9 else maxi(0,slot-1)
		slot = 10 + 5*clampi((p.level-6)/5,0,2) + column
	var sprite := EQUIPMENT.spark(slot)
	if sprite == null:
		return false
	var weight := clampf(0.57+p.level*0.017+sqrt(maxf(p.scale,0.0))*0.09,0.6,1.17)
	var size := Vector2(weight,weight)
	if p.bullet_type==1:
		# La queue du trait part exactement de la bouche à la première image.
		size.x=GameProjectile.laser_beam_half_length(p.scale,p.stretch)/25.0
	elif p.owner_type==36 and not controller.reduced_effects:
		size *= 1.0+sin(p.lifetime*0.44)*0.07
	elif p.owner_type==61:
		size *= 0.78
	_draw_texture_centered(sprite,at,p.rotation,size,Color(1,1,1,p.alpha))
	return true


func _draw_missile(p: GameProjectile, at: Vector2) -> void:
	# La même charge quitte le berceau. Allumage lié au départ, puis la flamme
	# suit la direction du corps et se raccourcit si le propulseur s'éteint.
	var missile := EQUIPMENT.texture(30,p.level,2)
	var lift := clampf(float(p.lifetime)/6.0,0.0,1.0)
	var size := lerpf(1.0,0.57+0.009*p.level,lift)*maxf(p.scale,0.0)
	var direction := Vector2.RIGHT.rotated(p.rotation)
	var tint := Color(1,1,1,p.alpha)
	if missile==null:
		var old := HangarAssets.rocket_art(p.level,true)
		_draw_texture_centered(old,at,p.rotation,Vector2.ONE*p.scale*HangarAssets.rocket_hd_factor(p.level),tint)
		return
	var length := size*(0.36+minf(0.22,p.velocity.length()*0.03))
	if not controller.reduced_effects:
		length *= 1.0+0.11*sin(p.lifetime*0.87)
	var tail := 17.0*(.90+float((p.level-1)/5)*.06)
	var flame := at-direction*(tail*size+length*22.0)
	_draw_texture_centered(EQUIPMENT.spark(8),flame,p.rotation,Vector2(length,size*0.72),tint)
	_draw_texture_centered(missile,at,p.rotation,Vector2.ONE*size,tint)


func _draw_effects() -> void:
	for value in controller.projectiles.effects:
		var effect := value as GameEffect
		if effect == null:
			continue
		var screen := effect.position - controller.camera
		var margin := 80.0
		if not effect.vfx.is_empty():
			# La feuille VFX est plus large que les anciens impacts : le
			# culling doit couvrir toute la cellule visible.
			margin = maxf(margin, VFX.cell_radius(effect.vfx) * effect.scale)
		if screen.x < -margin - backdrop_margin or screen.y < -margin \
				or screen.x > 820.0 + margin + backdrop_margin \
				or screen.y > 480.0 + margin:
			continue
		if effect.shot_family>0 and effect.kit_effect.is_empty():
			var intensity := clampf(effect.alpha,0.0,1.0)
			var power := clampf(0.38+effect.shot_level*0.016,0.4,0.92)
			var hue := EQUIPMENT.color(effect.shot_family,effect.shot_level)
			if controller.reduced_effects:
				power *= 0.68
			var flash_size := Vector2(power*(0.6+intensity*0.56),power*intensity)
			_draw_texture_centered(EQUIPMENT.spark(5),screen,effect.rotation,flash_size,
				Color(hue.lightened(0.24),intensity))
			continue
		if not effect.kit_effect.is_empty():
			# Effet partagé du kit (flash de bouche, explosion) : ancre fixée
			# par le manifeste, croissance et fondu pendant la vie.
			var progress := clampf(effect.life / maxf(effect.max_life, 0.001),
				0.0, 1.0)
			TURRET_KIT.draw_effect(self, effect.kit_effect, screen,
				effect.rotation, 1.0 + effect.kit_grow * progress, effect.alpha,
				effect.tint)
			continue
		if not effect.vfx.is_empty():
			_draw_vfx(effect, screen)
			continue
		var texture_id := effect.texture_id
		var frame := clampi(int(effect.frame), 0, effect.frame_count - 1)
		var texture := HangarAssets.texture(texture_id, frame)
		if texture == null:
			continue
		draw_set_transform(screen, effect.rotation,
			Vector2(effect.scale * effect.scale_x, effect.scale * effect.scale_y))
		draw_texture_rect(texture, _texture_rect(texture), false,
			Color(effect.tint.r, effect.tint.g, effect.tint.b,
				effect.alpha * effect.tint.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_vfx(effect: GameEffect, screen: Vector2) -> void:
	var texture := VFX.sheet(effect.vfx)
	var cell := VFX.cell_size(effect.vfx)
	if texture == null or cell == Vector2.ZERO:
		return
	var source := VFX.frame_region(effect.vfx, int(effect.frame))
	draw_set_transform(screen, effect.rotation,
		Vector2(effect.scale * effect.scale_x, effect.scale * effect.scale_y))
	draw_texture_rect_region(texture, Rect2(-cell / 2.0, cell), source,
		Color(effect.tint.r, effect.tint.g, effect.tint.b,
			effect.alpha * effect.tint.a))


func _draw_debug_grid() -> void:
	var camera := controller.camera
	draw_rect(Rect2(0, 0, 820, 480), Color(0.1, 0.8, 0.5, 0.35), false, 1.0)
	draw_string(HangarAssets.font(), Vector2(8, 16),
		"dbg ship %.0f,%.0f cam %.0f,%.0f proj %d" % [
			controller.ship.position.x, controller.ship.position.y,
			camera.x, camera.y, controller.projectiles.projectiles.size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 1, 0.7))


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
