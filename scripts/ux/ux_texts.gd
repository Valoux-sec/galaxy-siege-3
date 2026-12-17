extends RefCounted
## Textes de l'expérience joueur (bienvenue, tableau de bord, progression,
## objectifs, tutoriel, infobulles). Fichier séparé de Data/ui_texts.json pour
## ne pas modifier les compteurs des écrans existants. Trois langues alignées :
## default (EN), fr, ru.

const PATH := "res://Data/ux_texts.json"
const LANGUAGES := ["default", "fr", "ru"]

static var _entries: Dictionary = {}
static var _loaded := false
static var _failed := false


static func _ensure() -> void:
	if _loaded or _failed:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		_failed = true
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_entries = parsed as Dictionary
	else:
		_failed = true


static func current_language() -> String:
	## Localizer est un autoload : on le lit par l'arbre pour rester utilisable
	## hors arbre (tests, éditeur) sans dépendance de compilation.
	var language := "default"
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var tree := loop as SceneTree
		if tree.root != null:
			var node := tree.root.get_node_or_null("Localizer")
			if node != null:
				var value: Variant = node.get("language")
				if typeof(value) == TYPE_STRING and not str(value).is_empty():
					language = str(value)
	return language


static func t(key: String, language: String = "") -> String:
	_ensure()
	var code := language if not language.is_empty() else current_language()
	var table: Variant = _entries.get(code, null)
	if typeof(table) == TYPE_DICTIONARY:
		var value: Variant = (table as Dictionary).get(key, null)
		if typeof(value) == TYPE_STRING and not str(value).is_empty():
			return str(value)
	var fallback: Variant = _entries.get("default", null)
	if typeof(fallback) == TYPE_DICTIONARY:
		var default_value: Variant = (fallback as Dictionary).get(key, null)
		if typeof(default_value) == TYPE_STRING:
			return str(default_value)
	return key


static func format(key: String, args: Array, language: String = "") -> String:
	var pattern := t(key, language)
	if args.is_empty():
		return pattern
	return pattern % args


static func keys() -> Array:
	_ensure()
	var fallback: Variant = _entries.get("default", null)
	if typeof(fallback) != TYPE_DICTIONARY:
		return []
	var result: Array = (fallback as Dictionary).keys()
	result.sort()
	return result


static func entries_for(language: String) -> Dictionary:
	_ensure()
	var table: Variant = _entries.get(language, null)
	if typeof(table) == TYPE_DICTIONARY:
		return table as Dictionary
	return {}
