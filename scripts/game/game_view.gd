class_name GameView
extends Control
## Feuilles VFX : chargées par preload, pas par autoload ni class_name
## (un autoload nommé comme la classe est refusé, et un class_name n'est
## pas enregistré dans un export PCK).
const VFX := preload("res://scripts/game/vfx_assets.gd")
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
## Barre de vie du cœur alien. La caméra du boss cadre le cœur à (375, 40) :
## la barre est placée sous le sprite, sinon elle sort de l'écran par le haut.
const BOSS_BAR_SIZE := Vector2(120.0, 7.0)
const BOSS_BAR_OFFSET := Vector2(0.0, 40.0)
## Résolution maximale gardée pour une tuile de nébuleuse. La tuile est dessinée
## sur 512 px logiques, soit ~1200 px physiques à 1080p : une source 2048 garde
## du détail au lieu d'être réduite à 512 puis agrandie 2,3x (l'ancien flou).
const SPACE_TILE_SOURCE_MAX := 2048

var controller: GameController = null
var show_debug := false
## Marge de décor ajoutée de chaque côté du cadre de jeu 820 x 480 quand le
## stage étend sa largeur logique (mobile 20:9) : le fond, les planètes et le
## terrain débordent dans les marges, la simulation reste dans le cadre.
var backdrop_margin := 0.0
var _planets: Array = []
var _planet_seed := -1

var _space_texture: Texture2D = null
var _space_texture_level := -1
## Caches de rendu : couches de modules, tailles logiques des textures,
## données de tuiles du terrain et cellules de liens du vaisseau.
var _layers_cache: Dictionary = {}
var _display_sizes: Dictionary = {}
var _terrain_frames_cache: Dictionary = {}
var _link_cells: Array[Vector2i] = []
var _link_offsets: Array[Vector2] = []
var _link_frames: PackedInt32Array = PackedInt32Array()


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
	_space_texture_level = -1
	_layers_cache.clear()
	_display_sizes.clear()
	_link_cells.clear()
	_link_offsets.clear()
	_link_frames.clear()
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
	_draw_terrain()
	_draw_boss_background()
	_draw_objective()
	_draw_enemies()
	# AlieBaseTaker est un enfant de la base ajouté après le cœur : le bras
	# passe donc au-dessus du cœur et des aliens, sous la barre de vie.
	_draw_boss_taker()
	_draw_boss_health()
	_draw_ship_body()
	_draw_laser_charges()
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
	_draw_farm_boss_hazards()
	_draw_farm_boss_bar()
	if show_debug:
		_draw_debug_grid()


# --- Décor ------------------------------------------------------------------

func _draw_background() -> void:
	# Le fond parallaxe ne subit pas le décalage du rebase de la Faille.
	var camera := controller.background_camera()
	_draw_space_layer(camera * 0.018, HangarAssets.NEBULA_TILE_SIZE)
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
	# Background/Galaxy. On garde son défilement vertical d'origine.
	var ground_y := fposmod(camera.y * 0.8, 600.0) + 540.0
	if ground_y < 520.0:
		draw_rect(Rect2(-backdrop_margin, ground_y, _frame_width(),
			480 - ground_y + 40), Color(0.08, 0.11, 0.13, 0.34))


func _draw_space_layer(offset: Vector2, tile_size: float) -> void:
	## Fond du niveau : une seule nébuleuse, copiée en grille. Les textures
	## sont seamless, donc aucun raccord ne se voit entre les tuiles.
	_ensure_space_texture()
	if _space_texture == null:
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
			draw_texture_rect(_space_texture,
				Rect2(start_x + column * tile_size, start_y + row * tile_size,
					tile_size, tile_size), false, Color.WHITE)


func _ensure_space_texture() -> void:
	if controller == null:
		return
	# La nébuleuse dépend du NIVEAU, plus de la graine : deux niveaux de la même
	# partie partageaient auparavant la même teinte.
	var level_number := int(controller.state.level_number)
	if _space_texture != null and _space_texture_level == level_number:
		return
	_space_texture_level = level_number
	var source := HangarAssets.nebula_art(level_number)
	if source == null:
		_space_texture = null
		return
	var image := source.get_image()
	if image == null or image.is_empty():
		_space_texture = null
		return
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
	_space_texture = ImageTexture.create_from_image(image)


func _ensure_planets() -> void:
	if controller == null:
		return
	var seed_value := int(controller.state.seed) + 1332
	if _planet_seed == seed_value:
		return
	_planet_seed = seed_value
	_planets.clear()
	var rng := AS3Random.new(seed_value)
	for index in range(5):
		var texture_id := 28 + index % 3
		var planet_texture := HangarAssets.texture(texture_id)
		var natural := Vector2(110, 110)
		if planet_texture != null:
			# Taille logique : les planètes de fond sont en HD (4x pour Space_p1, 8x pour Space_p2/p3).
			natural = HangarAssets.display_size(planet_texture)
		# Les trois planètes de fond ont la même base redessinée en trois
		# palettes et variations (anneau, tempête, calotte). On garde les
		# mêmes tirages que l'ancienne teinte pour ne pas déplacer les
		# positions et les échelles : seules la transparence et la couleur
		# naturelle de l'image changent.
		rng.rnd()
		rng.rnd()
		var alpha_value := 0.70 + rng.rnd() * 0.14
		_planets.append({
			"texture": texture_id,
			"base": Vector2(float(rng.g() % 820), float(rng.g() % 480)),
			"scale": 0.3 + rng.rnd() * 0.75,
			"size": natural,
			"tint": Color(1.0, 1.0, 1.0, alpha_value),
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
	var crop := terrain_atlas_crop(atlas_index)
	# Les 16 variantes d'autotile sont indépendantes de la caméra : on
	# précalcule source visible, taille destination et décalage une fois.
	var frame_data: Array = []
	var cached: Variant = _terrain_frames_cache.get(atlas_index, null)
	if cached is Dictionary \
			and (cached as Dictionary).get("atlas", null) == atlas:
		frame_data = (cached as Dictionary)["frames"] as Array
	else:
		var frame_size := Vector2.ONE * (TERRAIN_TILE_SOURCE * terrain_atlas_zoom(atlas))
		var dest_scale := Vector2(TILE_DRAW / frame_size.x, TILE_DRAW / frame_size.y)
		var atlas_bounds := Rect2(Vector2.ZERO, atlas.get_size())
		for frame in range(16):
			var source := terrain_source_rect(frame, frame_size, crop)
			var visible_source := source.intersection(atlas_bounds)
			if visible_source.size.x <= 0.0 or visible_source.size.y <= 0.0:
				frame_data.append(null)
				continue
			frame_data.append([visible_source, visible_source.size * dest_scale,
				(visible_source.position - source.position) * dest_scale])
		_terrain_frames_cache[atlas_index] = {"atlas": atlas, "frames": frame_data}
	var camera := controller.camera
	var extended := backdrop_margin > 0.0
	var min_x := int(floor((camera.x - backdrop_margin) / CELL)) - 1
	var max_x := int(floor((camera.x + 820.0 + backdrop_margin) / CELL)) + 1
	if not extended:
		min_x = maxi(0, min_x)
		max_x = mini(terrain.width - 1, max_x)
	var min_y := maxi(0, int(floor(camera.y / CELL)) - 1)
	var max_y := mini(terrain.height - 1, int(floor((camera.y + 480.0) / CELL)) + 1)
	var tile_half := Vector2(TILE_DRAW / 2.0, TILE_DRAW / 2.0)
	for cell_x in range(min_x, max_x + 1):
		for cell_y in range(min_y, max_y + 1):
			var variant := terrain.render_variant(cell_x, cell_y, extended)
			if variant < 0 or variant >= 255:
				continue
			var frame := clampi(variant, 0, 15)
			var info: Variant = frame_data[frame]
			if info == null:
				continue
			var tile := info as Array
			var center := terrain.cell_center(cell_x, cell_y) - camera
			draw_texture_rect_region(atlas,
				Rect2(center - tile_half + (tile[2] as Vector2), tile[1] as Vector2),
				tile[0] as Rect2)


func _draw_resources(held_only := false) -> void:
	## Deux passes : les ressources libres sous la pince, les ressources tenues
	## au-dessus. Un Taker porte sa cible comme un enfant ; l'objet tenu doit
	## donc rester visible entre les mâchoires, pas disparaître derrière elles.
	var camera := controller.camera
	for value in controller.environment.resources:
		var node := value as ResourceNode
		if node == null:
			continue
		if (node.state == "tractor") != held_only:
			continue
		# Une ressource tenue ne flotte pas : le cristal doit rester fixé dans
		# les mâchoires pendant toute la rentrée, sans oscillation verticale.
		var world := node.position
		if node.state != "tractor":
			world += ResourceNode.bob_offset(node.bob_phase)
		var screen := world - camera
		if screen.x < -50 - backdrop_margin or screen.y < -50 \
				or screen.x > 870 + backdrop_margin or screen.y > 530:
			continue
		var texture := HangarAssets.texture(ResourceNode.texture_id(node.kind))
		if texture == null:
			continue
		var scale_value := ResourceNode.draw_scale(node.kind)
		_draw_texture_centered(texture, screen, 0.0,
			Vector2(scale_value, scale_value), Color(1, 1, 1, 0.92))


func _draw_objective() -> void:
	var target := controller.objective
	if target == null:
		return
	var screen := target.position - controller.camera
	if screen.x < -120 - backdrop_margin or screen.y < -120 \
			or screen.x > 940 + backdrop_margin or screen.y > 600:
		return
	var boss_pulse := controller.enemies.boss.heart_pulse if controller.enemies != null else 1.0
	var pulse := boss_pulse * (1.0 + sin(float(controller.state.time_frames) * 0.1) * 0.04)
	var alpha := 0.95 if target.activated else 0.48
	var scale_value := pulse * (1.0 if target.activated else 0.75)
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
	draw_rect(rect.grow(1.0), Color(0, 0, 0, 0.7))
	draw_rect(rect, Color(0.12, 0.04, 0.06, 0.9))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)),
		Color(0.95, 0.2, 0.25, 0.95))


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
		var profile := controller.enemies.database.get_profile(part.profile_id)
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
	var profile := controller.enemies.database.get_profile(alien.profile_id)
	var texture_id := int(profile.get("texture", 33))
	var frames := maxi(1, int(profile.get("frames", 2)))
	var frame := clampi(alien.visual_frame, 0, frames - 1)
	# Galaxy.recreateTextures régénère le corps de chaque niveau ; les
	# textures 33/36/38 ne servent plus que de secours.
	var texture := alien.appearance.get("texture", null) as Texture2D
	if texture == null:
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
	_draw_texture_centered(texture, screen, alien.rotation,
		Vector2.ONE * alien.visual_scale, tint)
	if alien.size >= 64:
		# AlienPart : bras (42) et mains (40) du grand alien, recolorés par
		# la matrice du niveau comme aplyColorsToTexture dans l'original. Les
		# membres suivent l'échelle du boss pour rester solidaires du corps.
		var part_tint: Color = alien.appearance.get("tint", Color.WHITE) as Color
		var hand := HangarAssets.texture(40, 0)
		var neck := HangarAssets.texture(42, 0)
		for side in [-1.0, 1.0]:
			var angle: float = alien.rotation + float(side) * 0.55
			if neck != null:
				_draw_texture_centered(neck, screen
					+ Vector2(cos(angle), sin(angle)) * 17.0 * limb_scale, angle,
					Vector2(0.9, 0.9) * limb_scale, tint * part_tint)
			if hand != null:
				_draw_texture_centered(hand, screen
					+ Vector2(cos(angle), sin(angle)) * 32.0 * limb_scale, angle,
					Vector2(0.85, 0.85) * limb_scale, tint * part_tint)
	_draw_enemy_health(alien, screen)
	if alien.is_shooter:
		var marker := HangarAssets.texture(87, 0)
		if marker != null:
			_draw_texture_centered(marker, screen + Vector2(0, -alien.bounds - 6),
				0.0, Vector2(0.35, 0.35), Color(1, 0.4, 0.35, 0.7))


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


func _draw_boss_hazards() -> void:
	var boss := controller.enemies.boss
	var camera := controller.camera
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
			draw_set_transform(midpoint, direction.angle(),
				Vector2(length / 16.0, 1.2))
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 0.3, 0.35, 0.68))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(end, 4.0, Color(1, 0.55, 0.45, 0.8))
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
			draw_set_transform((start + end) / 2.0, direction.angle(),
				Vector2(start.distance_to(end) / 128.0, 0.8))
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 0.38, 0.3, 0.72))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var end_texture := HangarAssets.texture(125)
		if end_texture != null:
			_draw_texture_centered(end_texture, end, 0.0, Vector2(0.7, 0.7),
				Color(1, 0.55, 0.35, 0.8))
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
	_draw_links()
	_draw_engines()
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null:
			continue
		if not module.alive:
			_draw_dead_module(module)
			continue
		_draw_module(module)


func _draw_shield_fields() -> void:
	## Champ de force permanent des modules 20/40. Il réutilise l'arc
	## `Module_shield_f` (111) de l'APK, répété autour du rayon de protection :
	## la texture regarde vers +x, chaque segment est donc tourné vers
	## l'extérieur. La pulsation et le scintillement suivent les frames de
	## simulation, ce qui rend l'animation reproductible dans les rendus.
	if controller == null or controller.ship == null:
		return
	var frames := float(controller.state.time_frames)
	var texture := HangarAssets.texture(111)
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
		# Voile intérieur : deux disques légers donnent l'épaisseur du champ
		# sans masquer les modules.
		draw_circle(center, field_radius,
			Color(0.32, 0.66, 1.0, 0.028 + 0.045 * ratio), true, -1.0, true)
		draw_circle(center, field_radius * 0.78,
			Color(0.22, 0.5, 0.95, 0.02 + 0.03 * ratio), true, -1.0, true)
		if texture != null:
			var segments := 12 if radius < 60.0 else 16
			var tangent := TAU * field_radius / float(segments)
			var segment_scale := clampf(tangent / 64.0 * 1.25, 0.18, 0.9)
			var spin := frames * 0.009
			var base_alpha := 0.18 + 0.42 * ratio
			for index in range(segments):
				var angle := TAU * float(index) / float(segments) + spin
				var at := center + Vector2.RIGHT.rotated(angle) * field_radius
				var shimmer := 0.7 + 0.3 * sin(frames * 0.11 \
					+ float(index) * 2.1 + phase)
				_draw_texture_centered(texture, at, angle,
					Vector2(segment_scale, segment_scale),
					Color(0.62, 0.88, 1.0, base_alpha * shimmer))
		# Balayage brillant : un arc partiel tourne lentement autour du champ.
		var sweep := fposmod(frames * 0.02 + phase, TAU)
		draw_arc(center, field_radius * 0.985, sweep, sweep + PI * 0.7, 24,
			Color(0.78, 0.95, 1.0, 0.10 + 0.22 * ratio), 1.5, true)


func _should_draw_rocket_layer(module: GameShipModule, layer: Dictionary) -> bool:
	## Module.updateLogic : Gun.shoot cache la roquette chargée au tir ; elle
	## réapparaît quand currentDelay < delay / 2. Le test reste unique pour
	## les modules du vaisseau et ceux des ailes de support.
	return not bool(layer.get("rocket", false)) or module.loaded_rocket_visible()


func _draw_support_wings() -> void:
	if controller == null:
		return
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
			for layer_value in _layers_for(module):
				var layer := layer_value as Dictionary
				var texture := layer.get("texture", null) as Texture2D
				if texture == null:
					continue
				if not _should_draw_rocket_layer(module, layer):
					continue
				var offset := layer.get("offset", Vector2.ZERO) as Vector2
				var scale_value := layer.get("scale", Vector2.ONE) as Vector2
				if offset == Vector2(-18, 0) and scale_value == Vector2(1, 1.5):
					continue
				if module.is_shooter and bool(layer.get("weapon", false)) \
						and module.gun != null:
					var weapon_angle := module.gun.angle
					_draw_texture_centered(texture,
						screen + offset.rotated(weapon_angle), weapon_angle,
						scale_value, Color(0.72, 1.0, 0.86, 0.96))
				else:
					var rotation := float(layer.get("rotation", 0.0)) + art_rotation
					_draw_texture_centered(texture, screen + offset.rotated(art_rotation),
						rotation, scale_value, Color(0.72, 1.0, 0.86, 0.96))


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
	# TakerMagnet (niveau 4+) reste fixe : ses couches statiques suffisent.
	for value in controller.ship.modules:
		var module := value as GameShipModule
		# Les niveaux 1-3 ont des entrées de sortie ; les niveaux 4+ (aimant)
		# n'en ont aucune mais doivent être dessinés eux aussi.
		if module == null or not module.alive or not module.is_grabber():
			continue
		if not (HangarAssets.grabber_extends(module.level)
				or HangarAssets.uses_magnet(module.level)):
			continue
		var entries := controller.environment.taker_entries(module.id)
		var art_rotation := controller.ship.rotation + MODULE_ART_ROTATION
		for value_entry in entries:
			var taker := value_entry as Dictionary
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
			# Taker oriente sa pince avec `r`, l'angle de déplacement.
			var heading := float(taker.get("heading", 0.0)) + art_rotation
			# Ouverte pendant la sortie, refermée dès qu'elle tient l'objet.
			var claw := _grabber_claw_texture(module.level, phase == "retract")
			if claw != null:
				# La pince fournie du niveau 1 est réduite de moitié, comme au
				# hangar. Son PNG ouvre vers +x, comme `heading` : aucune
				# correction d'angle, sinon la mâchoire vise 90° à côté de la
				# ressource. La couche statique du hangar suit la même règle :
				# `MODULE_ART_ROTATION` seul, jamais de -90° en plus.
				# Les niveaux 2-3 gardent l'art d'origine.
				var claw_scale := HangarAssets.grabber_claw_scale(module.level)
				_draw_texture_centered(claw, claw_screen, heading,
					claw_scale, Color(1, 1, 1, 1))
		# TakerMagnet (niveau 4+) : troisième mécanique, et c'est pour cela
		# qu'elle se dessine hors de la boucle des entrées - un aimant n'en a
		# aucune. Il ne quitte jamais le module : une tige le relie et il pivote
		# vers la ressource qu'il attire, là où les drones 2-3 s'envolent entiers
		# et que la pince du niveau 1 sort puis revient au module.
		if HangarAssets.uses_magnet(module.level):
			var target := controller.environment.magnet_target(module.id)
			if target != null:
				var magnet_base := module.position - controller.camera
				var magnet_aim := target.position - controller.camera
				var magnet_delta := magnet_aim - magnet_base
				var magnet_distance := magnet_delta.length()
				if magnet_distance > 1.0:
					var magnet_angle := magnet_delta.angle()
					var magnet_reach := minf(magnet_distance,
						float(HangarAssets.MAGNET_REACH_PIXELS))
					var magnet_head := magnet_base \
						+ Vector2.RIGHT.rotated(magnet_angle) * magnet_reach
					var rod := HangarAssets.grabber_wire()
					if rod != null:
						var rod_scale := Vector2(
							magnet_reach / float(rod.get_width()),
							HangarAssets.MAGNET_ROD_WIDTH / float(rod.get_height()))
						_draw_texture_centered(rod, (magnet_base + magnet_head) * 0.5,
							magnet_angle, rod_scale, Color(1, 1, 1, 0.9))
					var magnet := HangarAssets.magnet_art(module.level)
					if magnet != null:
						_draw_texture_centered(magnet, magnet_head, magnet_angle,
							HangarAssets.magnet_draw_scale(module.level),
							Color(1, 1, 1, 1))



func _grabber_claw_texture(level_value: int, closed: bool) -> Texture2D:
	## Seule la pince DU NIVEAU 1 est fournie (grabberferme/grabberouvert) :
	## les niveaux 2-3 gardent le drone d'origine du SWF (animation 107,
	## Ship_droid_1), donc grabber_extends ne suffit plus à choisir l'art.
	if level_value == 1:
		return HangarAssets.grabber_art(closed)
	if level_value == 2 or level_value == 3:
		return HangarAssets.texture(107, 0)
	return null


func _draw_links() -> void:
	var ship := controller.ship
	# La liste des cellules occupées ne change qu'à l'achat ou à la perte
	# d'un module : offsets et frames de liens sont mémorisés.
	if _links_changed(ship.modules):
		_rebuild_links(ship)
	var camera := controller.camera
	for index in range(_link_frames.size()):
		var texture := HangarAssets.texture(53, _link_frames[index])
		if texture == null:
			continue
		var world := ship.position + _link_offsets[index].rotated(ship.rotation)
		_draw_texture_centered(texture, world - camera,
			ship.rotation, Vector2.ONE, Color(1, 1, 1, 0.72))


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


static func engine_modules(modules: Array) -> Array:
	## Chaque module sans voisin directement en dessous reçoit un réacteur.
	## L'original n'en posait que deux aux extrémités ; on équipe ici toute la
	## rangée inférieure pour rester cohérent avec le hangar.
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
	var bottom_modules := engine_modules(controller.ship.modules)
	for value in bottom_modules:
		var module := value as GameShipModule
		var texture := HangarAssets.texture(79)
		if texture == null:
			continue
		var ship_rotation := controller.ship.rotation
		# Le bas du module dépend de sa texture (les cabines sont plus
		# hautes que la base standard) : le réacteur doit rester visible
		# juste sous le module, avant la flamme.
		var bottom := _module_visual_bottom(module)
		# Le réacteur se cale juste sous la coque : la plaque dépassait de
		# 3 px vers le bas, la flamme suivait d'autant.
		var offset := Vector2(0, bottom - 2.0).rotated(ship_rotation)
		var screen := module.position + offset - controller.camera
		# Le réacteur d'origine est une plaque verticale placée derrière le
		# module ; comme le vaisseau vole vers le haut, elle devient
		# horizontale et s'intercale entre le module et la flamme.
		_draw_texture_centered(texture, screen, ship_rotation + MODULE_ART_ROTATION,
			Vector2(1, 1), Color(1, 1, 1, 1))
		var flame := HangarAssets.texture(119)
		if flame == null or not engine_flame_visible(controller.ship):
			continue
		# Timeline de l'objet `engine` d'origine (`engine.f.tl`) : 0,99 -> 0,8 ->
		# 0,99 -> 0,58 -> 0,99 sur 59 frames. La flamme se rétracte vers la buse
		# au lieu de rétrécir sur place : son centre se rapproche de la plaque à
		# mesure qu'elle raccourcit, pour que son bord visible reste collé au
		# réacteur. Tous les réacteurs partagent le cycle du vaisseau.
		var flame_scale := HangarAssets.flame_scale_x(frames)
		# Le sprite d'origine pointe vers la gauche ; le tourner vers l'arrière.
		_draw_texture_centered(flame,
			screen + Vector2(0, HangarAssets.flame_offset(flame_scale)).rotated(ship_rotation),
			ship_rotation + MODULE_ART_ROTATION,
			Vector2(flame_scale, 1),
			Color(1, 1, 1, 1))


func _module_visual_bottom(module: GameShipModule) -> float:
	var bottom := 25.0
	for value in _layers_for(module):
		var layer := value as Dictionary
		var texture := layer.get("texture", null) as Texture2D
		if texture == null:
			continue
		var offset := layer.get("offset", Vector2.ZERO) as Vector2
		var scale_value := layer.get("scale", Vector2.ONE) as Vector2
		# La barre de PV est dessinée séparément et ne fait pas partie du module.
		if offset == Vector2(-18, 0) and scale_value == Vector2(1, 1.5):
			continue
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
	return bottom


func _player_fuel_ratio() -> float:
	## Le réservoir du joueur montre le carburant global du vaisseau, pas une
	## valeur par module : tous les réservoirs baissent ensemble quand on vole.
	if controller == null or controller.ship == null:
		return 1.0
	return clampf(controller.ship.current_fuel
		/ float(maxi(1, controller.ship.total_fuel)), 0.0, 1.0)


func _draw_module(module: GameShipModule) -> void:
	var layers := _layers_for(module)
	# Quand un collecteur est sorti, sa couche statique est remplacée dans
	# `_draw_grabbers` : câble + pince au niveau 1, drone sans câble aux
	# niveaux 2-3.
	var grabber_index := 0
	var screen := module.position - controller.camera
	var tint := Color(1, 1, 1, 1)
	if module.damage_flash > 0.0:
		tint = Color(1, 0.52, 0.52, 1)
	var weapon_angle := module.gun.angle if module.is_shooter and module.gun != null else 0.0
	var art_rotation := controller.ship.rotation + MODULE_ART_ROTATION
	for value in layers:
		var layer := value as Dictionary
		# Le fond et l'art du réservoir sont des couches normales ; seule la
		# tranche de liquide est découpée selon le carburant restant.
		if str(layer.get("kind", "")) == "fuel_fill":
			HangarAssets.draw_fuel_fill(self, screen, layer, 1.0, tint.a,
				_player_fuel_ratio())
			continue
		var texture := layer.get("texture", null) as Texture2D
		if texture == null:
			continue
		if not _should_draw_rocket_layer(module, layer):
			continue
		var offset := layer.get("offset", Vector2.ZERO) as Vector2
		var rotation := float(layer.get("rotation", 0.0))
		var scale_value := layer.get("scale", Vector2.ONE) as Vector2
		if bool(layer.get("grabber", false)):
			var is_out := controller.environment.taker_out(module, grabber_index)
			grabber_index += 1
			if is_out:
				continue
		# La dernière couche ajoutée par HangarAssets est la barre de PV ;
		# on la remplace par une barre dynamique.
		if offset == Vector2(-18, 0) and scale_value == Vector2(1, 1.5):
			continue
		# Module.buttonPressed : le bouton 55/56/57 disparaît après usage,
		# le module et sa barre de PV restent.
		if module.button_used and bool(layer.get("button", false)):
			continue
		# Le châssis du module reste solidaire du vaisseau : seule la tourelle
		# (couche marquée `weapon`) suit l'angle de visée du canon.
		if module.is_shooter and bool(layer.get("weapon", false)):
			# Gun.update : `midX` recule de `backforce` au tir puis revient ; le
			# feu de bouche, lui, reste au point de sortie statique. L'enfant
			# `rocket` du lance-roquettes (placé en (0,0) dans Gun.as) ne subit
			# pas ce recul.
			var recoil := 0.0
			if module.gun != null and not bool(layer.get("rocket", false)):
				recoil = module.gun.recoil
			var weapon_offset := offset + Vector2(recoil, 0.0)
			_draw_texture_centered(texture, screen + weapon_offset.rotated(weapon_angle),
				weapon_angle, scale_value, tint)
		else:
			_draw_texture_centered(texture, screen + offset.rotated(art_rotation),
				rotation + art_rotation, scale_value, tint)
	_draw_module_health(module, screen)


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


func _draw_module_health(module: GameShipModule, screen: Vector2) -> void:
	var ratio := module.health_ratio()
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
	## Le Laser chargé (niveaux 6 à 10) accumule son énergie à la bouche avant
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
		if projectile.kind == "rocket":
			# Roquette HD du niveau (niveaux 1 à 10, puis niveau 10 au-delà) :
			# le PNG contient déjà l'échelle du niveau. La flamme des niveaux
			# 2 à 10 est un calque séparé dessiné derrière, aligné sur la tuyère.
			var texture := HangarAssets.rocket_art(projectile.level, true)
			if texture != null:
				# La texture est en haute résolution : rocket_hd_factor ramène
				# l'échelle du projectile (calibrée sur la largeur de référence).
				var hd := HangarAssets.rocket_hd_factor(projectile.level)
				var scale_value := projectile.scale * hd
				var rocket_width := texture.get_size().x * scale_value
				var flame := HangarAssets.rocket_flame_art() \
					if HangarAssets.rocket_has_flame(projectile.level) else null
				if flame != null and rocket_width > 0.0:
					var direction := Vector2.RIGHT.rotated(projectile.rotation)
					var flame_scale := rocket_width \
						* HangarAssets.ROCKET_FLAME_LENGTH_RATIO / flame.get_size().x
					var flame_length := flame.get_size().x * flame_scale
					# La tuyère peut être en retrait derrière une pointe arrière
					# (niveaux 6 à 9) : on ancre la flamme sur la tuyère réelle.
					var tail_offset := (texture.get_size().x * 0.5 \
						- HangarAssets.rocket_tail_anchor(projectile.level)) * scale_value
					var overlap := rocket_width \
						* HangarAssets.ROCKET_FLAME_OVERLAP_RATIO
					var flame_center := screen - direction \
						* (tail_offset + flame_length * 0.5 - overlap)
					draw_set_transform(flame_center, projectile.rotation,
						Vector2(flame_scale, flame_scale))
					draw_texture_rect(flame, Rect2(-flame.get_size() / 2.0,
						flame.get_size()), false,
						Color(1, 1, 1, projectile.alpha))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				_draw_texture_centered(texture, screen, projectile.rotation,
					Vector2(scale_value, scale_value),
					Color(1, 1, 1, projectile.alpha))
		else:
			# Trame alignée sur la couleur de la tourelle : Laser 1-5 rouge (0),
			# Laser 6-20 bleu (1, feu de bouche ; le faisceau est dessiné à part),
			# ALIENGUN rouge (0), Plasma vert (5), arme artisanale violette (2),
			# Riffle rouge-orangé (0).
			var texture := HangarAssets.texture(82, projectile_frame(projectile))
			if texture != null:
				var size := _texture_size(texture)
				var stretch := projectile.stretch
				draw_set_transform(screen, projectile.rotation,
					Vector2(projectile.scale * stretch, projectile.scale))
				var tint := Color(1, 0.62, 0.52, projectile.alpha) if projectile.is_enemy \
					else Color(1, 1, 1, projectile.alpha)
				draw_texture_rect(texture, Rect2(-size / 2.0, size), false, tint)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
			margin = maxf(margin, VFX.cell_size(effect.vfx).length()
				* effect.scale * 0.5)
		if screen.x < -margin - backdrop_margin or screen.y < -margin \
				or screen.x > 820.0 + margin + backdrop_margin \
				or screen.y > 480.0 + margin:
			continue
		if not effect.vfx.is_empty():
			_draw_vfx(effect, screen)
			continue
		var texture_id := effect.texture_id
		var frame := clampi(int(effect.frame), 0, effect.frame_count - 1)
		var texture := HangarAssets.texture(texture_id, frame)
		if texture == null:
			continue
		_draw_texture_centered(texture, screen, effect.rotation,
			Vector2(effect.scale * effect.scale_x, effect.scale * effect.scale_y),
			Color(effect.tint.r, effect.tint.g, effect.tint.b,
				effect.alpha * effect.tint.a))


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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
	var natural := _texture_size(texture)
	draw_set_transform(at, rotation, scale_value)
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


func _layers_for(module: GameShipModule) -> Array:
	## `HangarAssets.module_layers` duplique le tableau mis en cache : on garde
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
	if cached is Dictionary:
		var entry := cached as Dictionary
		if int(entry["base"]) == base and entry["source"] == source \
				and int(entry["type"]) == source.type_id \
				and int(entry["level"]) == source.level \
				and int(entry["damage"]) == damage \
				and int(entry["range"]) == range_value \
				and int(entry["bullets"]) == bullets:
			return entry["layers"] as Array
	var layers := HangarAssets.module_layers(source, base)
	_layers_cache[key] = {
		"source": source,
		"base": base,
		"type": source.type_id,
		"level": source.level,
		"damage": damage,
		"range": range_value,
		"bullets": bullets,
		"layers": layers,
	}
	return layers
