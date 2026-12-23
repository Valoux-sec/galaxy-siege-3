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
## Chemin du fichier de langue : surchargeable par les tests sur un dossier isolé.
var settings_path := SETTINGS_PATH


func _ready() -> void:
	_apply(startup_language(OS.get_locale(), App.test_mode or App.fixed_language), false)


func startup_language(locale: String = "", fixed: bool = false) -> String:
	## Langue au démarrage : anglais en mode test/rendu, sinon préférence
	## enregistrée, sinon locale du système (FR/RU), sinon anglais.
	if fixed:
		return DEFAULT_LANGUAGE
	var code := locale if not locale.is_empty() else OS.get_locale()
	return initial_language(read_stored_language(), code)


func read_stored_language(path: String = "") -> String:
	var target := path if not path.is_empty() else settings_path
	if target.is_empty() or not FileAccess.file_exists(target):
		return ""
	var file := FileAccess.open(target, FileAccess.READ)
	if file == null:
		return ""
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		return str((parsed as Dictionary).get("language", ""))
	return ""


func has_stored_language(path: String = "") -> bool:
	## Vrai seulement si un choix valide a déjà été enregistré : un fichier
	## absent, illisible ou contenant une langue inconnue déclenche l'écran de
	## choix du premier lancement.
	return SUPPORTED.has(read_stored_language(path))


func needs_language_prompt(fixed: bool = false, path: String = "") -> bool:
	## Écran de choix obligatoire au tout premier lancement (hors tests et
	## rendus, où la langue reste fixée à l'anglais).
	if fixed:
		return false
	return not has_stored_language(path)


func select_language(value: String, persist: bool = true) -> bool:
	## Choix explicite d'une langue (écran du premier lancement ou test) :
	## l'applique immédiatement et la persiste hors mode test.
	if not SUPPORTED.has(value):
		return false
	return _apply(value, persist)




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


static func initial_language(stored: String, locale: String = "") -> String:
	## Choix enregistré prioritaire ; sinon langue du système (FR/RU), sinon EN.
	if SUPPORTED.has(stored):
		return stored
	return language_for_locale(locale)


static func language_for_locale(locale: String) -> String:
	var code := locale.to_lower().substr(0, 2)
	match code:
		"fr":
			return "fr"
		"ru":
			return "ru"
		_:
			return DEFAULT_LANGUAGE


func _apply(value: String, persist: bool) -> bool:
	var next := value if SUPPORTED.has(value) else DEFAULT_LANGUAGE
	if not DataStore.set_active_language(next):
		return false
	var changed := language != next
	language = next
	if persist and not App.test_mode and not settings_path.is_empty():
		## Même écriture atomique que les autres préférences : l'ancien fichier
		## reste en `.bak` et la cible n'est jamais tronquée.
		App.write_text_atomic(settings_path,
			JSON.stringify({"language": language}) + "\n")
	if changed:
		language_changed.emit(language)
	return true
