class_name HangarAssets
extends RefCounted
## Chargement et composition des visuels du hangar.
##
## Les cellules, liens et cabines sont les textures FFDec d'origine ; les
## boutons utilisent les PNG HD de `assets/sprites/hd_buttons` quand ils
## existent, avec repli sur la texture FFDec.
## Les armes, réservoirs et boucliers passent par les générateurs de l'étape 2
## (mêmes seeds et mêmes paramètres que Module.updateView / Gun.updtaeView).

const TG := preload("res://scripts/generators/texture_generator.gd")
const GrabberSpec := preload("res://scripts/game/grabber_spec.gd")
const FONT_PATH := "res://assets/fonts/172_Days.ttf"
# Base de module personnalisée : le fichier source est le grand PNG du dépôt,
# tandis que les données d'origine pointent vers le sprite FFDec 52 x 50.
const BASE_OVERRIDE_PATH := "res://assets/sprites/base.png"
const BASE_LEVEL_PATH := "res://assets/sprites/baseniveau%d.png"
const BASE_LEVEL_MIN := 2
const BASE_LEVEL_MAX := 10
const BASE_TEXTURE_SIZE := Vector2i(52, 50)
# Les châssis 2 à 10 sont affichés à 3× dans l'atelier des modules : on
# les garde à 3× l'empreinte FFDec (156×150) avec mipmaps, et le hangar
# les réduit à 52×50 au dessin.
const BASE_LEVEL_TEXTURE_SIZE := Vector2i(156, 150)
# Coque alien fournie : le PNG 1024×1024 remplace le sprite FFDec
# Module_alienBase 53×53. Comme les châssis 44, elle est gardée à 3×
# (159×159) avec mipmaps et dessinée à 53×53.
const ALIEN_BASE_OVERRIDE_PATH := "res://assets/sprites/basealien.png"
const ALIEN_BASE_TEXTURE_SIZE := Vector2i(53, 53)
const ALIEN_BASE_CACHE_SIZE := ALIEN_BASE_TEXTURE_SIZE * 3
# Module détruit personnalisé : le grand PNG du dépôt remplace le sprite FFDec
# Module_dead (53 x 50). L'art fourni est la première image de la séquence.
const DEAD_OVERRIDE_PATH := "res://assets/sprites/dead.png"
const DEAD_TEXTURE_SIZE := Vector2i(53, 50)
# Cabine personnalisée : le PNG du dépôt est droit, alors que le sprite FFDec est
# tourné de -90° par Module.getNew ; on compense et on le ramène à la zone
# utile du sprite (54 x 53 dans une cellule de 63 x 61).
const CABIN_OVERRIDE_PATH := "res://assets/sprites/cockpit.png"
const CABIN_TEXTURE_SIZE := Vector2i(54, 53)
const CABIN_ART_ROTATION := PI / 2.0
# Tourelles HD fournies par le joueur, par type d'arme puis par niveau.
# Le Riffle (type 10) utilise riffle1.png à riffle5.png ; le Laser (type 15)
# garde newmodelelaserniveau1hd.png puis laserniveau2..5.png ; l'ALIENGUN
# (type 35) reprend aliengun1..5.png. Ces trois armes à tir direct partagent
# la même empreinte : 60 px visibles, bouche ~46 px, arrière ~-14 px. Chaque
# PNG regarde vers la droite, comme les canons générés. Le pivot est le
# centre de masse du carter, pas le centre de l'image : chaque niveau garde
# donc un pivot explicite, mesuré sur l'art (Riffle, Laser) ou déduit de son
# empreinte pour l'ALIENGUN, afin que la rotation, le recul et le point de
# sortie restent solidaires du châssis. L'art du Riffle touche les deux bords
# du PNG 1024 x 1024 : son pivot est à 239 px, ce qui redonne exactement la
# bouche et l'arrière du Laser. Les PNG laser des niveaux 2 à 5 font
# 1440 x 720 ou 1376 x 768 (le niveau 1 est le même dessin en 746 x 373).
# Les trois armes gardent l'art généré à partir du niveau 6.
const HD_TURRET_OVERRIDES := {
	10: {
		1: {
			"path": "res://assets/sprites/riffle1.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		2: {
			"path": "res://assets/sprites/riffle2.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		3: {
			"path": "res://assets/sprites/riffle3.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		4: {
			"path": "res://assets/sprites/riffle4.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		5: {
			"path": "res://assets/sprites/riffle5.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
	},
	15: {
		1: {
			"path": "res://assets/sprites/newmodelelaserniveau1hd.png",
			"visibleWidth": 60.0,
			"pivotX": 196.0,
			"dense": false,
		},
		2: {
			"path": "res://assets/sprites/laserniveau2.png",
			"visibleWidth": 60.0,
			"pivotX": 378.0,
			"dense": true,
		},
		3: {
			"path": "res://assets/sprites/laserniveau3.png",
			"visibleWidth": 60.0,
			"pivotX": 397.0,
			"dense": true,
		},
		4: {
			"path": "res://assets/sprites/laserniveau4.png",
			"visibleWidth": 60.0,
			"pivotX": 365.0,
			"dense": true,
		},
		5: {
			"path": "res://assets/sprites/laserniveau5.png",
			"visibleWidth": 60.0,
			"pivotX": 366.0,
			"dense": true,
		},
	},
	35: {
		# Sans `pivotX`, la bouche de la famille (46 px) déduit le pivot de
		# l'empreinte de chaque PNG : 235 px pour le niveau 1 (1007 px utiles),
		# 239 px pour les niveaux 2 à 5 (1024 px utiles).
		1: {"path": "res://assets/sprites/aliengun1.png"},
		2: {"path": "res://assets/sprites/aliengun2.png"},
		3: {"path": "res://assets/sprites/aliengun3.png"},
		4: {"path": "res://assets/sprites/aliengun4.png"},
		5: {"path": "res://assets/sprites/aliengun5.png"},
	},
}
## Nombre minimal de pixels opaques pour retenir une colonne ou une ligne de
## l'art fourni : écarte les reflets et pixels isolés du bord du PNG.
const HD_TURRET_DENSE_MIN_PIXELS := 8
## Empreinte et bouche communes aux tourelles HD fournies : l'art est
## dessiné à 60 px de large, bouche à 46 px du pivot. Une entrée sans
## `pivotX` déduit le pivot pour retrouver exactement ces deux valeurs.
const HD_TURRET_VISIBLE_WIDTH := 60.0
const HD_TURRET_MUZZLE := 46.0
# Pince fournie du GRABBER niveau 1 (type 25). Les deux PNG font 886 x 1152 et
# regardent vers la droite ; l'art source reste intact et la couche de dessin
# le réduit à 50 px de haut. L'art est droit, d'où la rotation +90° qui
# compense MODULE_ART_ROTATION (-90°) dans le hangar. Le fil fourni est une
# texture métallique de 1152 x 864, étirée sur la longueur du câble.
const GRABBER_CLOSED_PATH := "res://assets/sprites/grabberferme.png"
const GRABBER_OPEN_PATH := "res://assets/sprites/grabberouvert.png"
const GRABBER_WIRE_PATH := "res://assets/sprites/filgrabber.png"
const GRABBER_DRAW_HEIGHT := 50.0
const GRABBER_WIRE_WIDTH := 8.0
const GRABBER_ART_ROTATION := PI / 2.0
## Module.getNew fixe `r = 4.71238898` sur chaque module : le hangar doit
## tourner l'art exactement comme le jeu (GameView.MODULE_ART_ROTATION).
const MODULE_ART_ROTATION := -PI / 2.0
## Ship.addEngine : plaque 79 à midX -27, flamme 119 à midX -43. Le port
## remonte les deux de 3 px : le réacteur pendait sous la coque.
## La plaque `Ship_engine` (8 x 32) fait 4 px le long de l'axe de poussée, et
## l'art visible de la flamme `Module_eng_fire` occupe 24 des 25 colonnes de
## sa texture : son bord visible (dernière colonne alpha > 0,05) est à 11,5 px
## du centre. L'original compensait la rétraction avec `midX` (-43 -> -38) pour
## garder la flamme collée à la buse ; on cale directement ce bord sur celui
## de la plaque, ce qui donne le contact à toutes les frames.
const FLAME_PLATE_HALF := 4.0
const FLAME_ART_HALF := 11.5
const ENGINE_PLATE_OFFSET := Vector2(-24, 0)
## Timeline de la flamme (`Data/objects.json`, objet `engine`, enfant `f`) :
## sept keyframes linéaires sur 59 frames, puis bouclage. La pulsation est
## asymétrique (deux creux par cycle, 0,8 puis 0,58).
const FLAME_CYCLE := 59.0
const FLAME_SCALE_KEYS := [
	Vector2(0.0, 0.99), Vector2(10.0, 0.8), Vector2(20.0, 0.99),
	Vector2(29.0, 0.58), Vector2(38.0, 0.99), Vector2(49.0, 0.8),
	Vector2(59.0, 0.99),
]


static var _textures: Dictionary = {}
static var _generated: Dictionary = {}
# Player.recreateTextures : dix roquettes générées à la suite avec Random.seed(7).
static var _rocket_art: Array = []
static var _font: FontFile = null
static var _font_attempted := false
static var _base_override: Texture2D = null
static var _base_override_attempted := false
static var _level_bases: Dictionary = {}
static var _alien_base_override: Texture2D = null
static var _alien_base_attempted := false
static var _dead_override: Texture2D = null
static var _dead_override_attempted := false
static var _cabin_override: Texture2D = null
static var _cabin_override_attempted := false
static var _hd_turret_textures: Dictionary = {}
static var _hd_turret_texture_attempted: Dictionary = {}
static var _hd_turret_metrics_cache: Dictionary = {}
static var _grabber_textures: Dictionary = {}


static func flame_scale_x(frame: float) -> float:
	return _flame_key(FLAME_SCALE_KEYS, frame)


static func flame_offset(scale_x: float) -> float:
	## Distance entre le centre de la plaque et celui de la flamme pour que le
	## bord visible de la flamme touche la plaque : plus elle se rétracte, plus
	## elle se rapproche de la buse au lieu de rétrécir sur place.
	return FLAME_PLATE_HALF + FLAME_ART_HALF * scale_x


static func flame_center_x(scale_x: float) -> float:
	## Centre de la flamme sur l'axe de poussée, par rapport au centre du
	## module : son bord visible reste collé à la plaque à toutes les frames.
	return ENGINE_PLATE_OFFSET.x - flame_offset(scale_x)


static func _flame_key(keys: Array, frame: float) -> float:
	var phase := fposmod(frame, FLAME_CYCLE)
	for index in range(keys.size() - 1):
		var current: Vector2 = keys[index]
		var next: Vector2 = keys[index + 1]
		if phase < next.x:
			return lerpf(current.y, next.y, (phase - current.x) / (next.x - current.x))
	return float((keys[keys.size() - 1] as Vector2).y)


static func is_button_art(texture_name: String) -> bool:
	## Tous les PNG de boutons de l'APK partagent ces conventions de nom.
	var lower := texture_name.to_lower()
	return lower.begins_with("btn_") or lower.contains("_btn") \
		or lower.ends_with("btn") or lower.contains("ui_resume") \
		or lower.contains("pic_button") or lower.contains("ui_cryg") \
		or lower.contains("ui_cryr") or lower.contains("ui_cryy") \
		or lower.contains("ui_m_settings") or lower.contains("ui_mm_info") \
		or lower.contains("pic_add")


static func display_size(texture: Texture2D) -> Vector2:
	## Les PNG HD rapportent leur taille logique (celle de l'APK) pour que les
	## écrans continuent de dessiner les boutons à leur taille d'origine.
	if texture != null and texture.has_meta("logical_size"):
		return texture.get_meta("logical_size")
	return texture.get_size() if texture != null else Vector2.ZERO


static func hd_button_path(sprite_dir: String, frame: int) -> String:
	return "res://assets/sprites/hd_buttons/%s/%d.png" % [sprite_dir, frame + 1]


static func hd_button_texture(sprite_dir: String, frame: int,
		logical_size: Vector2) -> Texture2D:
	if not is_button_art(sprite_dir):
		return null
	var path := hd_button_path(sprite_dir, frame)
	if not ResourceLoader.exists(path):
		return null
	var source := App.load_texture(path)
	if source == null:
		return null
	var image := source.get_image()
	if image == null:
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	result.set_meta("logical_size", logical_size)
	return result


static func texture(animation_id: int, frame: int = 0) -> Texture2D:
	var key := "%d:%d" % [animation_id, frame]
	if _textures.has(key):
		return _textures[key] as Texture2D
	if animation_id == 44 and frame == 0:
		var base_override := _base_override_texture()
		if base_override != null:
			_textures[key] = base_override
			return base_override
	if animation_id == 55 and frame == 0:
		var alien_base_override := _alien_base_override_texture()
		if alien_base_override != null:
			_textures[key] = alien_base_override
			return alien_base_override
	if animation_id == 182 and frame == 0:
		var cabin_override := _cabin_override_texture()
		if cabin_override != null:
			_textures[key] = cabin_override
			return cabin_override
	# Module_dead n'a qu'une image upscalée : elle sert pour les quatre images
	# de la séquence de destruction.
	if animation_id == 81:
		var dead_override := _dead_override_texture()
		if dead_override != null:
			_textures[key] = dead_override
			return dead_override
	var data := DataStore.get_texture(animation_id)
	var sprite := _dict(data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		_textures[key] = null
		return null
	var sprite_size := _array_from(sprite.get("size", []))
	var logical_size := Vector2(
		float(sprite_size[0]) if sprite_size.size() > 0 else 0.0,
		float(sprite_size[1]) if sprite_size.size() > 1 else 0.0)
	var hd_button := hd_button_texture(str(sprite.get("dir", "")), frame, logical_size)
	if hd_button != null:
		_textures[key] = hd_button
		return hd_button
	var index := clampi(frame, 0, int(sprite["frames"]) - 1) + 1
	var path := "%s/%s/%d.png" % [App.SPRITE_DIR, str(sprite["dir"]), index]
	var image_texture := App.load_texture(path)
	if image_texture == null:
		_textures[key] = null
		return null
	_textures[key] = image_texture
	return image_texture


static func _base_override_texture() -> Texture2D:
	if _base_override_attempted:
		return _base_override
	_base_override_attempted = true
	var image := _override_image(BASE_OVERRIDE_PATH)
	if image != null:
		_base_override = ImageTexture.create_from_image(image)
	return _base_override


static func _alien_base_override_texture() -> Texture2D:
	if _alien_base_attempted:
		return _alien_base_override
	_alien_base_attempted = true
	# Pas de mipmaps sur la source 1024×1024 : elles seraient jetées par le
	# redimensionnement. On les génère une fois la coque à sa taille finale.
	var image := _override_image(ALIEN_BASE_OVERRIDE_PATH, false, false)
	if image != null:
		if image.get_size() != ALIEN_BASE_CACHE_SIZE:
			image.resize(ALIEN_BASE_CACHE_SIZE.x, ALIEN_BASE_CACHE_SIZE.y,
				Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		_alien_base_override = ImageTexture.create_from_image(image)
	return _alien_base_override


static func _level_base_texture(level: int) -> Texture2D:
	## Châssis fourni pour les niveaux 2 à 10 ; le niveau 1 garde base.png.
	## Les modules fabriqués (type 50) montent au niveau 37 : faute d'art
	## au-delà de 10, ils gardent le châssis du niveau 10.
	if level < BASE_LEVEL_MIN:
		return _base_override_texture()
	var index := clampi(level, BASE_LEVEL_MIN, BASE_LEVEL_MAX)
	if _level_bases.has(index):
		return _level_bases[index] as Texture2D
	# Pas de mipmaps sur la source 970×970 : elles seraient jetées par le
	# redimensionnement. On les génère une fois la texture à sa taille finale.
	var image := _override_image(BASE_LEVEL_PATH % index, false, false)
	var base: Texture2D = null
	if image != null:
		if image.get_size() != BASE_LEVEL_TEXTURE_SIZE:
			image.resize(BASE_LEVEL_TEXTURE_SIZE.x, BASE_LEVEL_TEXTURE_SIZE.y,
				Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		base = ImageTexture.create_from_image(image)
	_level_bases[index] = base
	return base


static func _dead_override_texture() -> Texture2D:
	if _dead_override_attempted:
		return _dead_override
	_dead_override_attempted = true
	var image := _override_image(DEAD_OVERRIDE_PATH)
	if image != null:
		_dead_override = ImageTexture.create_from_image(image)
	return _dead_override


static func _cabin_override_texture() -> Texture2D:
	if _cabin_override_attempted:
		return _cabin_override
	_cabin_override_attempted = true
	var image := _override_image(CABIN_OVERRIDE_PATH, true)
	if image != null:
		_cabin_override = ImageTexture.create_from_image(image)
	return _cabin_override


static func _hd_turret_spec(type_id: int, level: int) -> Dictionary:
	## Entrée complétée avec les valeurs de la famille : largeur visible,
	## mode dense et pivot. Un `pivotX` absent vaut -1 et sera déduit de
	## l'empreinte du PNG pour retrouver la bouche de `HD_TURRET_MUZZLE`.
	var by_level: Variant = HD_TURRET_OVERRIDES.get(type_id, {})
	if typeof(by_level) != TYPE_DICTIONARY:
		return {}
	var value: Variant = (by_level as Dictionary).get(level, {})
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	var spec := (value as Dictionary).duplicate()
	if not spec.has("path"):
		return {}
	if not spec.has("visibleWidth"):
		spec["visibleWidth"] = HD_TURRET_VISIBLE_WIDTH
	if not spec.has("dense"):
		spec["dense"] = false
	if not spec.has("pivotX"):
		spec["pivotX"] = -1.0
	return spec


static func hd_turret_art_path(type_id: int, level: int) -> String:
	## Chemin du PNG fourni pour une arme et un niveau (vide si aucun).
	return str(_hd_turret_spec(type_id, level).get("path", ""))


static func hd_turret_art_texture(type_id: int, level: int) -> Texture2D:
	## Art fourni d'un niveau pour une arme. Le chargement direct du PNG évite
	## de dépendre du cache .ctex en développement ; l'export retombe sur la
	## texture importée, comme pour la base et la cabine personnalisées.
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_textures.has(key):
		return _hd_turret_textures[key] as Texture2D
	if _hd_turret_texture_attempted.has(key):
		return null
	_hd_turret_texture_attempted[key] = true
	var spec := _hd_turret_spec(type_id, level)
	if spec.is_empty():
		return null
	var image := _override_image(str(spec["path"]))
	var texture: Texture2D = null
	if image != null:
		texture = ImageTexture.create_from_image(image)
	_hd_turret_textures[key] = texture
	return texture


static func hd_turret_art_metrics(type_id: int, level: int) -> Dictionary:
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_metrics_cache.has(key):
		return (_hd_turret_metrics_cache[key] as Dictionary).duplicate()
	var spec := _hd_turret_spec(type_id, level)
	if spec.is_empty():
		return {}
	var metrics := _hd_turret_metrics(hd_turret_art_texture(type_id, level),
		float(spec["visibleWidth"]), float(spec["pivotX"]), bool(spec["dense"]))
	if not metrics.is_empty():
		_hd_turret_metrics_cache[key] = metrics
	return metrics.duplicate()


static func _hd_turret_metrics(texture: Texture2D, visible_width: float,
		pivot_x: float, dense: bool) -> Dictionary:
	## Géométrie d'une tourelle fournie, exprimée dans le repère du canon
	## orienté vers la droite : `layerOffset` place le pivot sur le module,
	## `muzzle` donne la distance du bout du canon et `rear` l'arrière de la
	## coque. Les valeurs sont déduites des pixels opaques du PNG, pas d'une
	## constante qui pourrait diverger de l'image livrée. `dense` écarte les
	## colonnes et lignes isolées que `get_used_rect` conserverait. Un
	## `pivot_x` négatif cale la bouche sur `HD_TURRET_MUZZLE`.
	if texture == null:
		return {}
	var image := texture.get_image()
	if image == null or image.is_empty():
		return {}
	var used := _dense_used_rect(image) if dense else image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return {}
	var scale_value := visible_width / float(used.size.x)
	var pivot := Vector2(pivot_x, used.get_center().y)
	if pivot_x < 0.0:
		# `pivotX` absent : la bouche de la famille fixe le pivot.
		pivot.x = float(used.end.x) - HD_TURRET_MUZZLE / scale_value
	var center := Vector2(texture.get_width(), texture.get_height()) * 0.5
	return {
		"texture": texture,
		"used": used,
		"pivot": pivot,
		"scale": scale_value,
		"layerOffset": (center - pivot) * scale_value,
		"muzzle": (used.end.x - pivot.x) * scale_value,
		"rear": (used.position.x - pivot.x) * scale_value,
		"visibleWidth": float(used.size.x) * scale_value,
		"visibleHeight": float(used.size.y) * scale_value,
	}


static func _dense_used_rect(image: Image,
		min_pixels: int = HD_TURRET_DENSE_MIN_PIXELS) -> Rect2i:
	## Rectangle des pixels opaques en écartant les colonnes et les lignes qui
	## n'en portent pas au moins `min_pixels` : un reflet isolé ne doit pas
	## déplacer la bouche ni l'échelle de l'art.
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return Rect2i()
	var source := image
	if source.get_format() != Image.FORMAT_RGBA8:
		source = image.duplicate()
		source.convert(Image.FORMAT_RGBA8)
	var data := source.get_data()
	if data.size() < width * height * 4:
		return image.get_used_rect()
	var columns := PackedInt32Array()
	columns.resize(width)
	var rows := PackedInt32Array()
	rows.resize(height)
	for y in range(height):
		var row_offset := y * width * 4
		for x in range(width):
			if data[row_offset + x * 4 + 3] > 12:
				columns[x] += 1
				rows[y] += 1
	var min_x := -1
	var max_x := -1
	for x in range(width):
		if columns[x] >= min_pixels:
			if min_x < 0:
				min_x = x
			max_x = x
	var min_y := -1
	var max_y := -1
	for y in range(height):
		if rows[y] >= min_pixels:
			if min_y < 0:
				min_y = y
			max_y = y
	if min_x < 0 or max_x < min_x or min_y < 0 or max_y < min_y:
		return image.get_used_rect()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func uses_hd_turret_art(module: ShipModule) -> bool:
	## Vrai quand `HD_TURRET_OVERRIDES` fournit un PNG pour cette arme et ce
	## niveau : la table est la seule source des niveaux couverts.
	return module != null and not _hd_turret_spec(module.type_id, module.level).is_empty()


static func hd_turret_override_metrics(module: ShipModule) -> Dictionary:
	## Géométrie de l'art fourni pour ce niveau, vide aux niveaux 6 à 10 qui
	## gardent le canon généré.
	if not uses_hd_turret_art(module):
		return {}
	return hd_turret_art_metrics(module.type_id, module.level)


static func _override_image(path: String, trim := false, mipmaps := true) -> Image:
	var image: Image = null
	# En développement, lire le PNG source évite de dépendre du cache .ctex
	# s'il n'a pas encore été réimporté. Dans un export, le fichier source
	# n'est pas dans le PCK : on retombe sur la texture importée.
	var absolute := App.absolute_path(path)
	if FileAccess.file_exists(absolute):
		image = Image.load_from_file(absolute)
	if image == null or image.is_empty():
		var imported := App.load_texture(path)
		if imported != null:
			image = imported.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	# Le PNG de la cabine garde une marge transparente : on ne garde que la
	# zone utile pour la caler sur celle du sprite FFDec.
	if trim:
		var used := image.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			image = image.get_region(used)
	# La texture reste en haute résolution ; c'est la couche de dessin qui
	# l'échelle à la taille du sprite. Les mipmaps évitent l'aliasing ; les
	# châssis par niveau, réduits après chargement, les demandent plus tard.
	if mipmaps and not image.has_mipmaps():
		image.generate_mipmaps()
	return image


static func _base_scale_for(base_texture: Texture2D) -> Vector2:
	return _texture_scale(base_texture, BASE_TEXTURE_SIZE)


static func base_draw_scale() -> Vector2:
	return _base_scale_for(texture(44, 0))


static func cabin_draw_scale() -> Vector2:
	return _texture_scale(texture(182, 0), CABIN_TEXTURE_SIZE)


static func dead_draw_scale() -> Vector2:
	return _texture_scale(texture(81, 0), DEAD_TEXTURE_SIZE)


static func _texture_scale(value: Texture2D, target: Vector2i) -> Vector2:
	if value == null:
		return Vector2.ONE
	var size := value.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ONE
	return Vector2(float(target.x), float(target.y)) / size


static func grabber_art(closed: bool) -> Texture2D:
	## Pince fournie du GRABBER. Le PNG 886 x 1152 est recadré sur son alpha
	## et garde sa haute résolution ; la couche de dessin l'échelle à
	## GRABBER_DRAW_HEIGHT. La pince ouverte sert pendant la sortie, la pince
	## fermée au repos, pendant la prise et pendant le retour.
	var key := "closed" if closed else "open"
	if _grabber_textures.has(key):
		return _grabber_textures[key] as Texture2D
	var path := GRABBER_CLOSED_PATH if closed else GRABBER_OPEN_PATH
	var image := _override_image(path, true, true)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	_grabber_textures[key] = texture
	return texture


static func grabber_wire() -> Texture2D:
	## Fil fourni du Taker niveau 1. La texture est un dégradé métallique :
	## la largeur du câble est fixée au dessin, la longueur suit la distance.
	if _grabber_textures.has("wire"):
		return _grabber_textures["wire"] as Texture2D
	var image := _override_image(GRABBER_WIRE_PATH, false, true)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	_grabber_textures["wire"] = texture
	return texture


static func grabber_draw_scale() -> Vector2:
	## Hauteur visible de la pince : 50 px, comme la cellule du module. La
	## pince ouverte et la pince fermée partagent cette échelle.
	var art := grabber_art(true)
	if art == null or art.get_height() <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (GRABBER_DRAW_HEIGHT / float(art.get_height()))


static func grabber_uses_hd_art(level: int) -> bool:
	## Seul le niveau 1 a reçu une version HD de la pince.
	return level == 1


static func layer_pose(offset: Vector2, rotation: float) -> Dictionary:
	## Position et rotation d'une couche dans le repère du module tourné.
	return {
		"offset": offset.rotated(MODULE_ART_ROTATION),
		"rotation": MODULE_ART_ROTATION + rotation,
	}


static func draw_layers(canvas: CanvasItem, center: Vector2, layers: Array,
		factor: float = 1.0, alpha: float = 1.0) -> void:
	## Dessine les couches d'un module autour de `center` à l'échelle `factor`
	## (offsets compris), même règle que Module.getNew : rotation -90° puis
	## décalage de couche tourné. Utilisé par le hangar, l'atelier de craft et
	## l'atelier d'inspection, pour qu'ils ne puissent pas diverger.
	for value in layers:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		var offset: Vector2 = layer.get("offset", Vector2.ZERO)
		var scale_value: Vector2 = layer.get("scale", Vector2.ONE) * factor
		var pose := layer_pose(offset, float(layer.get("rotation", 0.0)))
		var size := display_size(texture)
		canvas.draw_set_transform(center + (pose["offset"] as Vector2) * factor,
			float(pose["rotation"]), scale_value)
		canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func rocket_art(level: int, with_fire: bool) -> Texture2D:
	## Rocket.frame = (niveau - 1) * 2 + 1 pour le projectile (avec feu) ; le
	## module du hangar utilise l'image paire, sans feu.
	var frames := _rocket_frames()
	if frames.is_empty():
		return null
	var key := "rocket:%d:%s" % [level, with_fire]
	if _textures.has(key):
		return _textures[key] as Texture2D
	var entry: Dictionary = frames[clampi(level - 1, 0, frames.size() - 1)]
	var image: Image = entry.get("image" if with_fire else "baseImage", null)
	if image == null:
		return null
	var result := ImageTexture.create_from_image(image)
	_textures[key] = result
	return result


static func _rocket_frames() -> Array:
	if not _rocket_art.is_empty():
		return _rocket_art
	var rng := AS3Random.new(7)
	for index in range(10):
		var generated := TG.generate_rocket(index, 7, true, rng)
		if generated.is_empty():
			break
		_rocket_art.append(generated)
	return _rocket_art


static func font() -> Font:
	if not _font_attempted:
		_font_attempted = true
		var loaded := load(FONT_PATH)
		if loaded is FontFile:
			_font = loaded as FontFile
	if _font != null:
		return _font
	return ThemeDB.fallback_font


static func module_layers(module: ShipModule, base_level: int) -> Array:
	## `base_level` est toujours fourni explicitement : niveau du vaisseau pour
	## les écrans de jeu, niveau propre du module pour le viewer catalogue. Le
	## châssis (baseniveau2..10.png) suit ce niveau de base et jamais le niveau
	## du module : améliorer le vaisseau ne monte ni ne rétrograde les modules.
	if module == null:
		return []
	var generated_key := _generated_key(module, base_level)
	if _generated.has(generated_key):
		return (_generated[generated_key] as Array).duplicate()
	var layers: Array = []
	match module.type_id:
		0:
			# Cabine personnalisée : art droit, réduit à la zone utile du sprite.
			_add(layers, texture(182, 0), Vector2.ZERO, CABIN_ART_ROTATION,
				cabin_draw_scale())
		1:
			_add(layers, texture(196, 0))
		2:
			_add(layers, texture(197, 0))
		3:
			_add(layers, texture(198, 0))
		5, 20, 40:
			var base_id := 54
			var seed := 54330
			if module.type_id == 20:
				base_id = 52
				seed = 33
			elif module.type_id == 40:
				base_id = 138
				seed = 33
			# Le générateur ne fournit que le réservoir/bouclier : le cadre est
			# la base de module personnalisée, comme pour les autres modules.
			var result := TG.generate_module_content(base_id, seed, module.level)
			var image: Image = result.get("image", null)
			if image != null:
				_add_module_base(layers, base_level)
				_add(layers, _image_texture("%s:%d" % [generated_key, base_id], image))
		25:
			_add_module_base(layers, base_level)
			_add_grabber(layers, module)
		35:
			# Module.updateView : animation = 55 (Module_alienBase).
			_add_module_base(layers, base_level, 55)
			_add_gun(layers, module, generated_key)
		10, 15, 30, 36, 50:
			_add_module_base(layers, base_level)
			_add_gun(layers, module, generated_key)
		55, 56, 57:
			_add(layers, texture(154, 0))
			var button_texture := 155
			if module.type_id == 56:
				button_texture = 158
			elif module.type_id == 57:
				button_texture = 160
			_add(layers, texture(button_texture, 0), Vector2.ZERO, 0.0,
				Vector2.ONE, false, false, false, true)
		_:
			_add_module_base(layers, base_level)
	# Module.updateView ajoute toujours la barre de PV, pleine dans le hangar.
	_add(layers, texture(84, 4), Vector2(-18, 0), 0.0, Vector2(1, 1.5))
	_generated[generated_key] = layers.duplicate()
	return layers


static func _add_module_base(layers: Array, level: int = 1, base_id: int = 44) -> void:
	var base_texture: Texture2D = null
	var draw_scale := Vector2.ONE
	if base_id == 44:
		base_texture = _level_base_texture(level)
		if base_texture == null:
			base_texture = texture(44, 0)
		draw_scale = _base_scale_for(base_texture)
	elif base_id == 55:
		base_texture = texture(55, 0)
		draw_scale = _texture_scale(base_texture, ALIEN_BASE_TEXTURE_SIZE)
	else:
		base_texture = texture(base_id, 0)
	if base_texture == null:
		return
	# Les châssis 44 sont réduits à 156×150 puis ramenés à 52×50 ; la coque
	# alien 55 est réduite à 159×159 puis ramenée à 53×53. Les autres bases
	# gardent le format du sprite d'origine.
	_add(layers, base_texture, Vector2.ZERO, 0.0, draw_scale)


static func gun_metrics(module: ShipModule) -> Dictionary:
	## Valeurs de Gun.updtaeView : `midX` décale le centre de la texture du
	## canon, et `shootPoint` inclut ce même décalage. Les deux sont exprimés
	## dans le repère local du canon, orienté vers la droite.
	if uses_hd_turret_art(module):
		var hd_metrics := hd_turret_override_metrics(module)
		if not hd_metrics.is_empty():
			return {
				"midPoint": (hd_metrics["layerOffset"] as Vector2).x,
				"shootPoint": float(hd_metrics["muzzle"]),
			}
	var spec := _gun_spec(module)
	if spec.is_empty():
		return {}
	var result := TG.generate_gun(int(spec["base"]), int(spec["seed"]), module.level)
	if result.is_empty():
		return {}
	var mid_point := float(result.get("midPoint", 0.0))
	return {
		"midPoint": mid_point,
		"shootPoint": float(result.get("shootPoint", 0.0)) + mid_point,
	}


static func _gun_spec(module: ShipModule) -> Dictionary:
	if module == null:
		return {}
	var base_id := 37
	var seed := 53
	match module.type_id:
		15:
			base_id = 39
			seed = 7960
		30:
			base_id = 34
			seed = 0
		35:
			base_id = 41
			seed = 8099 + module.level * 7
		36:
			base_id = 163
			seed = 92173
		50:
			base_id = 45
			seed = int(module.stat("range", 0)) + int(module.stat("damage", 0)) * 107 \
				+ int(module.stat("bulletsCount", 0)) * 10009
		10:
			base_id = 37
			seed = 2221 if module.level == 2 else 53
	return {"base": base_id, "seed": seed}


static func _add_gun(layers: Array, module: ShipModule, generated_key: String) -> void:
	if uses_hd_turret_art(module):
		var hd_metrics := hd_turret_override_metrics(module)
		if not hd_metrics.is_empty():
			# Le pivot du PNG est déjà placé sur le module par `layerOffset` ;
			# le dessin garde la rotation de visée du canon en vol.
			var hd_scale := Vector2.ONE * float(hd_metrics["scale"])
			_add(layers, hd_metrics["texture"], hd_metrics["layerOffset"],
				0.0, hd_scale, true)
			return
	var spec := _gun_spec(module)
	if spec.is_empty():
		return
	var base_id := int(spec["base"])
	var result := TG.generate_gun(base_id, int(spec["seed"]), module.level)
	var image: Image = result.get("image", null)
	if image == null:
		return
	# Le canon est dessiné vers la droite, comme le châssis dans le hangar.
	# En vol, la couche `weapon` suit l'angle de visée, pas cette rotation.
	# Gun.update place le centre de la texture à `module + midX` : sans ce
	# décalage, la tourelle paraît légèrement en arrière du châssis.
	var mid_point := float(result.get("midPoint", 0.0))
	_add(layers, _image_texture("%s:gun:%d" % [generated_key, base_id], image),
		Vector2(mid_point, 0), 0.0, Vector2.ONE, true)
	if module.type_id == 30:
		# Gun.updtaeView : rocketHolder.frame = (niveau - 1) * 2, image paire
		# (sans feu) de la séquence générée par Player.recreateTextures.
		var rocket := rocket_art(module.level, false)
		if rocket != null:
			# La roquette est enfant du canon dans Gun.as : elle vise avec lui
			# mais ne subit pas `midX` (contrairement à la tourelle 34).
			_add_rocket_child(layers, rocket)


static func _add_rocket_child(layers: Array, rocket: Texture2D) -> void:
	## Enfant `rocket` du lance-roquettes : couche `weapon` marquée `rocket` pour
	## que GameView ne lui applique pas le recul du canon.
	_add(layers, rocket, Vector2.ZERO, 0.0, Vector2.ONE, true, false, true)


static func _add_grabber(layers: Array, module: ShipModule) -> void:
	# Niveau 1 : la pince fournie. Les niveaux 2 à 10 n'ont pas d'art HD :
	# ils gardent le drone ou l'aimant généré et leurs frames d'origine.
	if grabber_uses_hd_art(module.level):
		var hd_art := grabber_art(true)
		if hd_art == null:
			return
		_add(layers, hd_art, Vector2.ZERO, GRABBER_ART_ROTATION,
			grabber_draw_scale(), false, true)
		return
	var art_id := GrabberSpec.texture_id(module.level)
	for offset in GrabberSpec.art_offsets(module.level):
		_add(layers, texture(art_id, GrabberSpec.HANGAR_FRAME), offset, 0.0,
			Vector2.ONE, false, true)


static func _add(layers: Array, value: Texture2D, offset: Vector2 = Vector2.ZERO,
		rotation: float = 0.0, scale: Vector2 = Vector2.ONE,
		weapon: bool = false, grabber: bool = false,
		rocket: bool = false, button: bool = false) -> void:
	if value == null:
		return
	# L'échelle reste celle des données ; les renderers appliquent
	# `display_size()` pour les boutons HD.
	var layer := {"texture": value, "offset": offset, "rotation": rotation,
		"scale": scale, "weapon": weapon}
	if grabber:
		layer["grabber"] = true
	if rocket:
		layer["rocket"] = true
	if button:
		layer["button"] = true
	layers.append(layer)


static func _image_texture(key: String, image: Image) -> Texture2D:
	if image == null or image.is_empty():
		return null
	var cache_key := "img:" + key
	if _textures.has(cache_key):
		return _textures[cache_key] as Texture2D
	var value := ImageTexture.create_from_image(image)
	_textures[cache_key] = value
	return value


static func _generated_key(module: ShipModule, base_level: int) -> String:
	## `base_level` fait partie de la clé : deux modules identiques montés sur
	## des vaisseaux de niveaux différents ont des châssis différents.
	return "%d:%d:%d:%d:%d:%d" % [
		module.type_id, module.level, int(module.stat("damage", 0)),
		int(module.stat("range", 0)), int(module.stat("bulletsCount", 0)),
		base_level,
	]


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func _array_from(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
