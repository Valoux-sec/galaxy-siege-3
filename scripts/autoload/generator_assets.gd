extends Node
## Charge les métadonnées d'ancrage produites par tools/build_generator_assets.py
## et fournit les images de base/pièces aux générateurs.
##
## Les images renvoyées sont en cache : les appelants doivent les dupliquer
## avant de les modifier. Aucun PNG d'origine n'est copié ni altéré.

const METADATA_PATH := "res://Data/generator_parts.json"

var base_textures: Dictionary = {}
var parts: Dictionary = {}
var errors: PackedStringArray = PackedStringArray()
var loaded := false

var _image_cache: Dictionary = {}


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


func part_frame(name: String, frame: int = 1) -> Image:
	return _frame_image("part:%s" % name, part_meta(name), frame)


func _frame_image(cache_key: String, metadata: Dictionary, frame: int) -> Image:
	if metadata.is_empty():
		return null
	var frames: Array = metadata.get("frames", [])
	if frames.is_empty():
		return null
	var index := clampi(frame - 1, 0, frames.size() - 1)
	var key := "%s:%d" % [cache_key, index]
	if _image_cache.has(key):
		return _image_cache[key] as Image
	var entry: Dictionary = frames[index]
	var path := "%s/%s/%s" % [App.SPRITE_DIR, str(metadata.get("dir", "")),
		str(entry.get("file", "1.png"))]
	var image := Image.load_from_file(App.absolute_path(path))
	if image == null or image.is_empty():
		push_warning("[GeneratorAssets] PNG manquant : %s" % path)
		_image_cache[key] = null
		return null
	_image_cache[key] = image
	return image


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
