@tool
extends Node
## Chargement et validation centralisés des 12 fichiers JSON générés de Data/,
## plus la traduction française maintenue dans Data/texts_fr.json et les
## libellés d'interface maintenus dans Data/ui_texts.json.
##
## Aucune donnée n'est modifiée : le store est en lecture seule. Les erreurs
## structurelles sont remontées dans `errors`, les écarts connus (HISTORY,
## textures sans sprite, RNG non validé) dans `warnings`.


## Traduction française maintenue hors du fichier généré depuis l'APK.
const FRENCH_OVERLAY := "res://Data/texts_fr.json"
## Libellés d'interface ajoutés par la reconstruction (EN/FR/RU), chargés
## après la validation pour ne pas modifier les compteurs du manifeste.
const UI_OVERLAY := "res://Data/ui_texts.json"
const UI_LANGUAGES: Array[String] = ["default", "fr", "ru"]

const FILES := {
	"manifest": "res://Data/manifest.json",
	"class_registry": "res://Data/class_registry.json",
	"scenes": "res://Data/scenes.json",
	"objects": "res://Data/objects.json",
	"textures": "res://Data/textures.json",
	"symbols": "res://Data/symbols.json",
	"sounds": "res://Data/sounds.json",
	"fonts": "res://Data/fonts.json",
	"texts": "res://Data/texts.json",
	"modules": "res://Data/modules.json",
	"enemies": "res://Data/enemies.json",
	"levels": "res://Data/levels.json",
}

var data: Dictionary = {}
var errors: PackedStringArray = PackedStringArray()
var warnings: PackedStringArray = PackedStringArray()
var counts: Dictionary = {}
var loaded := false
## Langue runtime appliquée aux appels existants à `get_text(..., "default")`.
## Les données restent intactes : seule la clé de langue lue varie.
var active_language := "default"
var _ui_text_keys: PackedStringArray = PackedStringArray()
## Cache des libellés traduits par langue : `get_text` est appelé des dizaines
## de fois par frame par le HUD. Vidé à chaque `load_all`.
var _text_cache: Dictionary = {}


func _ready() -> void:
	load_all()


func load_all() -> bool:
	data.clear()
	errors.clear()
	warnings.clear()
	counts.clear()
	_ui_text_keys.clear()
	_text_cache.clear()

	for key in FILES.keys():
		_load_file(str(key), str(FILES[key]))
	_load_french_overlay()

	loaded = errors.is_empty()
	if loaded:
		_validate()
		if errors.is_empty():
			_merge_ui_texts()
		loaded = errors.is_empty()

	if loaded:
		print("[DataStore] %d fichiers JSON chargés." % data.size())
		for warning in warnings:
			print("[DataStore] avertissement : %s" % warning)
	else:
		for error in errors:
			push_error("[DataStore] " + error)
	return loaded


func _load_french_overlay() -> void:
	## `texts.json` est régénéré depuis l'APK (EN/RU). Le français vit dans
	## un fichier dédié pour survivre à cette régénération.
	if not FileAccess.file_exists(FRENCH_OVERLAY):
		errors.append("Traduction française absente : Data/texts_fr.json")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(FRENCH_OVERLAY))
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("Traduction française invalide : Data/texts_fr.json")
		return
	var texts := _dict("texts")
	var languages := _dict_from(texts.get("languages", {}))
	languages["fr"] = parsed
	texts["languages"] = languages
	data["texts"] = texts


func _merge_ui_texts() -> void:
	## Les libellés de la reconstruction vivent hors des JSON générés : on les
	## fusionne après `_validate()` pour que `textsDefault/Fr/Ru` gardent leur
	## nombre d'origine et que le manifeste reste valable.
	if not FileAccess.file_exists(UI_OVERLAY):
		errors.append("Libellés d'interface absents : Data/ui_texts.json")
		return
	var file := FileAccess.open(UI_OVERLAY, FileAccess.READ)
	if file == null:
		errors.append("Libellés d'interface illisibles : Data/ui_texts.json")
		return
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		errors.append("ui_texts.json : JSON invalide ligne %d (%s)" % [
			json.get_error_line(), json.get_error_message()])
		return
	if typeof(json.data) != TYPE_DICTIONARY:
		errors.append("ui_texts.json : racine JSON inattendue")
		return
	var parsed := json.data as Dictionary
	var reference := _dict_from(parsed.get("default", {}))
	if reference.is_empty():
		errors.append("ui_texts.json : langue default absente ou vide")
		return
	var texts := _dict("texts")
	var languages := _dict_from(texts.get("languages", {}))
	var merged_by_language := {}
	for language in UI_LANGUAGES:
		var entries := _dict_from(parsed.get(language, {}))
		if entries.is_empty():
			errors.append("ui_texts.json : langue %s absente ou vide" % language)
			continue
		var merged := _dict_from(languages.get(language, {})).duplicate()
		for key_value in reference.keys():
			var key := str(key_value)
			if not entries.has(key) or typeof(entries[key]) != TYPE_STRING \
					or str(entries[key]).is_empty():
				errors.append("ui_texts.json : traduction %s absente pour %s" % [
					language, key])
				continue
			if merged.has(key):
				errors.append("ui_texts.json : clé déjà générée %s" % key)
				continue
			merged[key] = str(entries[key])
		for key_value in entries.keys():
			var key := str(key_value)
			if not reference.has(key):
				errors.append("ui_texts.json : clé %s absente en default" % key)
		merged_by_language[language] = merged
	if not errors.is_empty():
		return
	for language in UI_LANGUAGES:
		languages[language] = merged_by_language[language]
	texts["languages"] = languages
	data["texts"] = texts
	_ui_text_keys.clear()
	for key_value in reference.keys():
		_ui_text_keys.append(str(key_value))
	_ui_text_keys.sort()


func _load_file(key: String, path: String) -> void:
	if not FileAccess.file_exists(path):
		errors.append("%s introuvable (%s)" % [key, path])
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		errors.append("%s illisible (%s, erreur %d)" % [key, path, FileAccess.get_open_error()])
		return
	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_error := json.parse(text)
	if parse_error != OK:
		errors.append("%s : JSON invalide ligne %d (%s)" % [
			key, json.get_error_line(), json.get_error_message()])
		return
	if typeof(json.data) != TYPE_DICTIONARY:
		errors.append("%s : racine JSON inattendue (type %d)" % [key, typeof(json.data)])
		return
	data[key] = json.data


func _validate() -> void:
	var manifest := _dict("manifest")
	var expected := _dict_from(manifest.get("counts", {}))
	var expected_fr := _dict_from(_dict_from(manifest.get("outputs", {})).get("textsFr", {}))
	var expected_fr_sha := str(expected_fr.get("sha256", ""))
	if expected_fr_sha != "" and FileAccess.get_sha256(FRENCH_OVERLAY) != expected_fr_sha:
		errors.append("texts_fr.json : empreinte SHA-256 différente du manifeste")

	var scenes := _dict_from(_dict("scenes").get("scenes", {}))
	var objects := _dict_from(_dict("objects").get("objects", {}))
	var textures := _dict_from(_dict("textures").get("textures", {}))
	var symbols := _array_from(_dict("symbols").get("symbols", []))
	var sounds := _array_from(_dict("sounds").get("sounds", []))
	var fonts := _array_from(_dict("fonts").get("fonts", []))
	var modules := _dict_from(_dict("modules").get("types", {}))
	var languages := _dict_from(_dict("texts").get("languages", {}))
	var levels := _dict("levels")
	var enemies := _dict("enemies")

	var with_sprite := 0
	for texture_value in textures.values():
		var texture := _dict_from(texture_value)
		if typeof(texture.get("sprite", null)) == TYPE_DICTIONARY:
			with_sprite += 1

	counts = {
		"files": data.size(),
		"scenes": scenes.size(),
		"objects": objects.size(),
		"textures": textures.size(),
		"texturesWithSprite": with_sprite,
		"symbols": symbols.size(),
		"sounds": sounds.size(),
		"fonts": fonts.size(),
		"modules": modules.size(),
		"textsDefault": _dict_from(languages.get("default", {})).size(),
		"textsFr": _dict_from(languages.get("fr", {})).size(),
		"textsRu": _dict_from(languages.get("ru", {})).size(),
	}

	_check_equal("fichiers JSON", counts["files"], 12)
	_check_equal("scènes", counts["scenes"], int(expected.get("scenes", -1)))
	_check_equal("objets", counts["objects"], int(expected.get("objects", -1)))
	_check_equal("textures", counts["textures"], int(expected.get("textures", -1)))
	_check_equal("textures liées", counts["texturesWithSprite"],
		int(expected.get("texturesWithSprite", -1)))
	_check_equal("symboles", counts["symbols"], int(expected.get("symbols", -1)))
	_check_equal("sons", counts["sounds"], int(expected.get("sounds", -1)))
	_check_equal("polices", counts["fonts"], int(expected.get("fonts", -1)))
	_check_equal("modules", counts["modules"], int(expected.get("modules", -1)))

	var expected_texts := _dict_from(expected.get("textKeys", {}))
	_check_equal("textes EN", counts["textsDefault"], int(expected_texts.get("default", -1)))
	_check_equal("textes FR", counts["textsFr"], int(expected_texts.get("fr", -1)))
	_check_equal("textes RU", counts["textsRu"], int(expected_texts.get("ru", -1)))

	if int(levels.get("count", -1)) != 128:
		errors.append("levels.count : %s (attendu 128)" % str(levels.get("count")))
	if _dict_from(enemies.get("sizes", {})).size() != 3:
		errors.append("enemies.sizes : 3 tailles attendues")
	if scenes.is_empty():
		errors.append("scenes.scenes est vide")
	if objects.is_empty():
		errors.append("objects.objects est vide")

	# Références d'objets et animations utilisées.
	var object_refs := {}
	var animations := {}
	for scene_value in scenes.values():
		_scan(_dict_from(scene_value), object_refs, animations)
	for object_value in objects.values():
		_scan(_dict_from(object_value), object_refs, animations)

	var missing_refs := 0
	for ref in object_refs.keys():
		if not objects.has(ref):
			missing_refs += 1
	if missing_refs > 0:
		errors.append("%d libReference non résolues" % missing_refs)
	counts["unresolvedReferences"] = missing_refs

	var animations_without_sprite := 0
	for animation_id in animations.keys():
		var texture := _dict_from(textures.get(str(animation_id), {}))
		if typeof(texture.get("sprite", null)) != TYPE_DICTIONARY:
			animations_without_sprite += 1
	counts["animationsWithoutSprite"] = animations_without_sprite
	counts["usedAnimations"] = animations.size()

	warnings.append("402 entrées HISTORY:* exclues (états d'undo de l'éditeur).")
	warnings.append("%d textures sans sprite (NoImagePic x2, InG_resur_ fuel)." %
		(textures.size() - with_sprite))
	warnings.append("RNG AS3 non validé : variantes A/B dans docs/module_stats.json.")
	warnings.append("Viewer statique : textes, tuiles et assemblages runtime non rendus.")


func _scan(node: Dictionary, refs: Dictionary, animations: Dictionary) -> void:
	var attrs := _dict_from(node.get("attrs", {}))
	if attrs.has("libReference"):
		refs[str(attrs["libReference"])] = true
	if attrs.has("animation"):
		animations[int(attrs["animation"])] = true
	for child in _array_from(node.get("children", [])):
		_scan(_dict_from(child), refs, animations)


func _check_equal(label: String, actual: int, expected: int) -> void:
	if expected >= 0 and actual != expected:
		errors.append("%s : %d (attendu %d)" % [label, actual, expected])


# --- Accès en lecture -------------------------------------------------------

func scene_names() -> Array:
	return _dict_from(_dict("scenes").get("scenes", {})).keys()


func get_scene(scene_name: String) -> Dictionary:
	return _dict_from(_dict_from(_dict("scenes").get("scenes", {})).get(scene_name, {}))


func get_object(ref: String) -> Dictionary:
	return _dict_from(_dict_from(_dict("objects").get("objects", {})).get(ref, {}))


func object_names(prefix: String = "") -> Array:
	## Clés des objets dans l'ordre de Data/objects.json, comme la boucle
	## `for (var name in objects)` de Lib.getObjectsList sur l'AS3.
	var names: Array = []
	for key in _dict_from(_dict("objects").get("objects", {})).keys():
		var object_name := str(key)
		if prefix.is_empty() or object_name.begins_with(prefix):
			names.append(object_name)
	return names


func get_texture(texture_id: int) -> Dictionary:
	return _dict_from(_dict_from(_dict("textures").get("textures", {})).get(str(texture_id), {}))


var _texture_name_index: Dictionary = {}


func find_texture_id(texture_name: String) -> int:
	## Retrouve l'ID d'une texture par son nom logique dans Data/textures.json.
	## Retourne -1 si aucune entrée ne porte ce nom.
	if _texture_name_index.is_empty():
		var textures := _dict_from(_dict("textures").get("textures", {}))
		for key in textures.keys():
			var entry := _dict_from(textures[key])
			var entry_name := str(entry.get("name", ""))
			if not entry_name.is_empty():
				_texture_name_index[entry_name] = int(key)
	return int(_texture_name_index.get(texture_name, -1))


func set_active_language(language: String) -> bool:
	var languages := _dict_from(_dict("texts").get("languages", {}))
	if not languages.has(language):
		return false
	active_language = language
	return true


func get_text(key: String, language: String = "default") -> String:
	var requested := active_language if language == "default" else language
	var cache_value: Variant = _text_cache.get(requested, null)
	if not (cache_value is Dictionary):
		cache_value = {}
		_text_cache[requested] = cache_value
	var cached := cache_value as Dictionary
	if cached.has(key):
		return str(cached[key])
	var languages := _dict_from(_dict("texts").get("languages", {}))
	var entries := _dict_from(languages.get(requested, {}))
	var value := ""
	if entries.has(key):
		value = str(entries[key])
	else:
		# Les données de l'APK garantissent l'anglais ; le repli conserve une UI
		# lisible si un futur pack de langue est incomplet.
		value = str(_dict_from(languages.get("default", {})).get(key, ""))
	cached[key] = value
	return value


func ui_text_keys() -> PackedStringArray:
	return _ui_text_keys.duplicate()


func validation_reason(validation: Dictionary) -> String:
	## Traduit un refus de validation du vaisseau à partir de son code.
	match str(validation.get("code", "")):
		"no_cabin":
			return get_text("UI_SHOP_ERR_NO_CABIN", "default")
		"no_fuel":
			return get_text("UI_SHOP_ERR_NO_FUEL", "default")
		"no_capacity":
			return get_text("UI_SHOP_ERR_NO_CAPACITY", "default")
	return get_text("UI_SHOP_ERR_INVALID_SHIP", "default")


func get_module(type_id: int) -> Dictionary:
	return _dict_from(_dict_from(_dict("modules").get("types", {})).get(str(type_id), {}))


func report() -> Dictionary:
	return {
		"ok": errors.is_empty(),
		"errors": _to_array(errors),
		"warnings": _to_array(warnings),
		"counts": counts,
		"scenes": scene_names(),
		"jsonFiles": data.keys(),
	}


func _to_array(values: PackedStringArray) -> Array:
	var result: Array = []
	for value in values:
		result.append(value)
	return result


func _dict(key: String) -> Dictionary:
	return _dict_from(data.get(key, {}))


func _dict_from(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _array_from(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
