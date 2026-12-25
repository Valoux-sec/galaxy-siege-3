@tool
extends Node
## Charge les métadonnées d'ancrage produites lors de l'extraction (outil retiré
## le 25 décembre 2026) et fournit les images de base/pièces aux générateurs.
##
## Les images renvoyées sont en cache : les appelants doivent les dupliquer
## avant de les modifier. Aucun PNG d'origine n'est copié ni altéré.

const METADATA_PATH := "res://Data/generator_parts.json"
## Corps HD 8x des aliens 33/36/38 (enemy_s/m/b). Les images gardent la
## disposition de la frame d'origine ; la composition les met à l'échelle
## demandée (5x en jeu, 8x pour les contrôles HD) pour ne pas changer la
## taille des ennemis.
const HD_ENEMY_PATHS := {
	33: "res://assets/sprites/enemy_s.png",
	36: "res://assets/sprites/enemy_m.png",
	38: "res://assets/sprites/enemy_b.png",
}
## Pièces vectorielles ré-exportées à 8x par tools/build_hd_enemy_assets.py.
## Elles remplacent les frames FFDec 1x dans la composition HD des aliens.
const HD_ALIEN_PART_DIRS := {
	"enemy_spike": "DefineSprite_937__enemy_spike",
	"enemy_eye": "DefineSprite_874__enemy_eye",
	"enemy_jaws": "DefineSprite_912__enemy_jaws",
}
## Détails des tourelles : mêmes frames 1x, ré-exportées à 8x pour que les
## canons générés (Riffle 6-20, ALIENGUN 6-10, Laser 11-20, Plasma 1-10,
## Arme artisanale 1-38) restent nets.
const HD_GUN_PART_DIRS := {
	"turret_detail": "DefineSprite_972__ship_detail_s",
	"alien_detail": "DefineSprite_826__alien_details1",
	"hp_bar_frame": "DefineSprite_435__hp_back_bg",
}
## Corps des tourelles déjà exportés par la passe complète (texture 8x).
const HD_GUN_BASE_DIRS := {
	34: "DefineSprite_425_ModuleT_rocket",
	37: "DefineSprite_421_ModuleT_rifle",
	39: "DefineSprite_413_ModuleT_laser",
	41: "DefineSprite_404_ModuleT_aliengun",
	45: "DefineSprite_493_Module_gun",
	163: "DefineSprite_417_ModuleT_plasma",
}
const HD_SPRITE_ROOT := "res://assets/sprites/hd"

var base_textures: Dictionary = {}
var parts: Dictionary = {}
var errors: PackedStringArray = PackedStringArray()
var loaded := false

var _image_cache: Dictionary = {}
var _hd_enemy_cache: Dictionary = {}
var _hd_part_cache: Dictionary = {}
var _hd_gun_base_cache: Dictionary = {}
## Le thread de composition des apparences lit ces caches en même temps que
## le rendu principal (HangarAssets) : un verrou unique protège les quatre.
var _cache_mutex := Mutex.new()


func _ready() -> void:
	load_metadata()


func load_metadata() -> bool:
	base_textures.clear()
	parts.clear()
	errors.clear()
	loaded = false
	if not FileAccess.file_exists(METADATA_PATH):
		errors.append("métadonnées absentes : %s" % METADATA_PATH)
		return false
	var file := FileAccess.open(METADATA_PATH, FileAccess.READ)
	if file == null:
		errors.append("métadonnées illisibles : %s" % METADATA_PATH)
		return false
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	file.close()
	if parse_error != OK:
		errors.append("métadonnées invalides ligne %d : %s" % [
			json.get_error_line(), json.get_error_message()])
		return false
	var data: Variant = json.data
	if typeof(data) != TYPE_DICTIONARY:
		errors.append("racine generator_parts inattendue")
		return false
	var dictionary: Dictionary = data
	base_textures = dictionary.get("baseTextures", {})
	parts = dictionary.get("parts", {})
	loaded = not base_textures.is_empty() and not parts.is_empty()
	if not loaded:
		errors.append("generator_parts.json ne contient aucune pièce")
	return loaded


func base_meta(texture_id: int) -> Dictionary:
	return base_textures.get(str(texture_id), {})


func part_meta(name: String) -> Dictionary:
	return parts.get(name, {})


func base_frame(texture_id: int, frame: int = 1) -> Image:
	return _frame_image("base:%d" % texture_id, base_meta(texture_id), frame)


func has_hd_enemy(texture_id: int) -> bool:
	return HD_ENEMY_PATHS.has(texture_id)


func enemy_logical_size(texture_id: int) -> Vector2:
	## Taille de la frame recadrée (29x25, 59x40, 63x57) : source commune du
	## dessin logique, sans table de tailles dupliquée ailleurs.
	var frames: Array = base_meta(texture_id).get("frames", [])
	if frames.is_empty():
		return Vector2.ZERO
	var size: Array = (frames[0] as Dictionary).get("size", [])
	if size.size() < 2:
		return Vector2.ZERO
	return Vector2(float(size[0]), float(size[1]))


func hd_enemy_image(texture_id: int) -> Image:
	## Corps HD en cache ; les appelants ne le modifient pas (le générateur le
	## lit seulement). Les trois tailles sont les seules concernées.
	if not HD_ENEMY_PATHS.has(texture_id):
		return null
	_cache_mutex.lock()
	if _hd_enemy_cache.has(texture_id):
		var cached := _hd_enemy_cache[texture_id] as Image
		_cache_mutex.unlock()
		return cached
	_cache_mutex.unlock()
	var image := App.load_image(str(HD_ENEMY_PATHS[texture_id]))
	if image == null or image.is_empty():
		push_warning("[GeneratorAssets] PNG HD manquant : %s" % HD_ENEMY_PATHS[texture_id])
		image = null
	elif image.is_compressed():
		image.decompress()
	_cache_mutex.lock()
	if _hd_enemy_cache.has(texture_id):
		image = _hd_enemy_cache[texture_id] as Image
	else:
		_hd_enemy_cache[texture_id] = image
	_cache_mutex.unlock()
	return image


func hd_part_image(name: String, frame: int = 1) -> Image:
	## Frame de pièce à 8x, en cache. Null si le PNG HD n'a pas été construit :
	## la composition retombe alors sur la frame 1x.
	var directory := str(HD_ALIEN_PART_DIRS.get(name,
		HD_GUN_PART_DIRS.get(name, "")))
	if directory.is_empty():
		return null
	var index := maxi(1, frame)
	var key := "%s:%d" % [name, index]
	_cache_mutex.lock()
	if _hd_part_cache.has(key):
		var cached := _hd_part_cache[key] as Image
		_cache_mutex.unlock()
		return cached
	_cache_mutex.unlock()
	var path := "%s/%s/%d.png" % [HD_SPRITE_ROOT, directory, index]
	var image := App.load_image(path)
	if image == null or image.is_empty():
		push_warning("[GeneratorAssets] pièce HD manquante : %s" % path)
		image = null
	elif image.is_compressed():
		image.decompress()
	_cache_mutex.lock()
	if _hd_part_cache.has(key):
		image = _hd_part_cache[key] as Image
	else:
		_hd_part_cache[key] = image
	_cache_mutex.unlock()
	return image


func part_frame(name: String, frame: int = 1) -> Image:
	return _frame_image("part:%s" % name, part_meta(name), frame)


func hd_gun_base_image(texture_id: int, frame: int = 1) -> Image:
	## Corps de tourelle 8x de la passe complète. Null si la texture n'est pas
	## couverte : le générateur agrandit alors la frame 1x.
	if not HD_GUN_BASE_DIRS.has(texture_id):
		return null
	var index := maxi(1, frame)
	var key := "%d:%d" % [texture_id, index]
	_cache_mutex.lock()
	if _hd_gun_base_cache.has(key):
		var cached := _hd_gun_base_cache[key] as Image
		_cache_mutex.unlock()
		return cached
	_cache_mutex.unlock()
	var path := "%s/%s/%d.png" % [HD_SPRITE_ROOT, HD_GUN_BASE_DIRS[texture_id], index]
	var image := App.load_image(path)
	if image == null or image.is_empty():
		push_warning("[GeneratorAssets] corps de tourelle HD manquant : %s" % path)
		image = null
	elif image.is_compressed():
		image.decompress()
	_cache_mutex.lock()
	if _hd_gun_base_cache.has(key):
		image = _hd_gun_base_cache[key] as Image
	else:
		_hd_gun_base_cache[key] = image
	_cache_mutex.unlock()
	return image


func _frame_image(cache_key: String, metadata: Dictionary, frame: int) -> Image:
	if metadata.is_empty():
		return null
	var frames: Array = metadata.get("frames", [])
	if frames.is_empty():
		return null
	var index := clampi(frame - 1, 0, frames.size() - 1)
	var key := "%s:%d" % [cache_key, index]
	_cache_mutex.lock()
	if _image_cache.has(key):
		var cached := _image_cache[key] as Image
		_cache_mutex.unlock()
		return cached
	_cache_mutex.unlock()
	var entry: Dictionary = frames[index]
	var path := "%s/%s/%s" % [App.SPRITE_DIR, str(metadata.get("dir", "")),
		str(entry.get("file", "1.png"))]
	var image := App.load_image(path)
	if image == null or image.is_empty():
		push_warning("[GeneratorAssets] PNG manquant : %s" % path)
		image = null
	_cache_mutex.lock()
	if _image_cache.has(key):
		image = _image_cache[key] as Image
	else:
		_image_cache[key] = image
	_cache_mutex.unlock()
	return image


func prewarm_alien_images(base_ids: Array, include_jaws: bool) -> void:
	## Charge sur le thread principal toutes les images que le worker de
	## composition des apparences lira ensuite depuis ses caches : le worker
	## ne touche jamais à `ResourceLoader` (un `load()` hors thread principal
	## peut attendre la boucle principale). Pièces et corps HD compris.
	for value in base_ids:
		var base_id := int(value)
		base_frame(base_id, 1)
		hd_enemy_image(base_id)
	var names: Array = ["enemy_spike", "enemy_eye"]
	if include_jaws:
		names.append("enemy_jaws")
	for name_value in names:
		var part_name := str(name_value)
		var count := frame_count(part_meta(part_name))
		for frame in range(1, count + 1):
			part_frame(part_name, frame)
			hd_part_image(part_name, frame)


func frame_origin(metadata: Dictionary, frame: int = 1) -> Vector2:
	## `origin` du JSON = position du coin haut-gauche du PNG recadré dans le
	## repère du symbole Flash. Pour tourner/échelle autour du point
	## d'enregistrement (0,0), l'ancre dans le PNG vaut donc -origin.
	var frames: Array = metadata.get("frames", [])
	if frames.is_empty():
		return Vector2.ZERO
	var entry: Dictionary = frames[clampi(frame - 1, 0, frames.size() - 1)]
	var origin: Array = entry.get("origin", [0.0, 0.0])
	return Vector2(-float(origin[0]), -float(origin[1]))


func frame_count(metadata: Dictionary) -> int:
	return (metadata.get("frames", []) as Array).size()


func report() -> Dictionary:
	return {
		"loaded": loaded,
		"baseTextures": base_textures.size(),
		"parts": parts.size(),
		"errors": Array(errors),
	}
