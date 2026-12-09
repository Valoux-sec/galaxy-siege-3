extends Node
## Sélection de langue persistante : anglais, français et russe.
##
## `DataStore` reste le propriétaire des textes ; cet autoload centralise le
## choix de langue, le valide contre les données embarquées et notifie les
## overlays afin qu'ils se redessinent immédiatement.

signal language_changed(language: String)

const SETTINGS_PATH := "user://galaxy_siege_locale.json"
const DEFAULT_LANGUAGE := "default"
const SUPPORTED: Array[String] = ["default", "fr", "ru"]

var language := DEFAULT_LANGUAGE


func _ready() -> void:
	if App.test_mode:
		_apply(DEFAULT_LANGUAGE, false)
		return
	var stored := DEFAULT_LANGUAGE
	if FileAccess.file_exists(SETTINGS_PATH):
		var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				stored = str((parsed as Dictionary).get("language", DEFAULT_LANGUAGE))
	_apply(stored, false)


func set_language(value: String) -> bool:
	return _apply(value, true)


func cycle_language() -> String:
	## Passe à la langue suivante, l'applique, la persiste et émet `language_changed`.
	## Retourne la langue désormais active ("" si le changement a échoué).
	var index := SUPPORTED.find(language)
	if index < 0:
		index = 0
	var next := SUPPORTED[(index + 1) % SUPPORTED.size()]
	if next == language:
		# Une seule langue supportée : rien à changer.
		return language
	return next if _apply(next, true) else ""


func label() -> String:
	match language:
		"fr":
			return "FR"
		"ru":
			return "RU"
		_:
			return "EN"


func text(key: String) -> String:
	return DataStore.get_text(key, language)


func _apply(value: String, persist: bool) -> bool:
	var next := value if SUPPORTED.has(value) else DEFAULT_LANGUAGE
	if not DataStore.set_active_language(next):
		return false
	var changed := language != next
	language = next
	if persist and not App.test_mode:
		var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify({"language": language}) + "\n")
			file.close()
	if changed:
		language_changed.emit(language)
	return true
