extends Node
## État persistant de l'expérience joueur : bienvenue vue, tutoriel guidé
## (étape, passé, terminé). Stocké dans un fichier dédié
## `user://galaxy_siege_ux.json` pour ne pas modifier le schéma du profil
## `ShipState`. En mode test, le fichier réel n'est jamais lu ni écrit.

signal changed

const SAVE_PATH := "user://galaxy_siege_ux.json"
const SCHEMA := "gs3.ux/1"
const STAGE_DASHBOARD := "dashboard"
const STAGE_HANGAR := "hangar"
const STAGE_DONE := "done"

var welcome_seen := false
var tutorial_done := false
var tutorial_skipped := false
var tutorial_stage := STAGE_DASHBOARD
var tutorial_step := 0
var _loaded := false


func _ready() -> void:
	load_state()


func reset_memory() -> void:
	welcome_seen = false
	tutorial_done = false
	tutorial_skipped = false
	tutorial_stage = STAGE_DASHBOARD
	tutorial_step = 0


func load_state() -> bool:
	_loaded = true
	if App.test_mode:
		reset_memory()
		return false
	return load_from(SAVE_PATH)


func load_from(path: String) -> bool:
	## Lecture tolérante : un fichier absent ou illisible laisse l'état par
	## défaut (bienvenue et tutoriel à voir), sans jamais bloquer le jeu.
	reset_memory()
	_loaded = true
	if path.is_empty() or not FileAccess.file_exists(path):
		changed.emit()
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		changed.emit()
		return false
	var data := parsed as Dictionary
	welcome_seen = bool(data.get("welcomeSeen", false))
	tutorial_done = bool(data.get("tutorialDone", false))
	tutorial_skipped = bool(data.get("tutorialSkipped", false))
	var stage := str(data.get("tutorialStage", STAGE_DASHBOARD))
	if stage != STAGE_DASHBOARD and stage != STAGE_HANGAR and stage != STAGE_DONE:
		stage = STAGE_DASHBOARD
	tutorial_stage = stage
	tutorial_step = maxi(0, int(data.get("tutorialStep", 0)))
	changed.emit()
	return true


func save_state() -> bool:
	return save_to(SAVE_PATH)


func save_to(path: String) -> bool:
	if path.is_empty():
		return false
	if App.test_mode and path == SAVE_PATH:
		return false
	var absolute := App.absolute_path(path)
	var directory := absolute.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var temporary := absolute + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(to_json() + "\n")
	file.flush()
	file.close()
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(absolute)
	return DirAccess.rename_absolute(temporary, absolute) == OK


func to_json() -> String:
	return JSON.stringify({
		"schema": SCHEMA,
		"welcomeSeen": welcome_seen,
		"tutorialDone": tutorial_done,
		"tutorialSkipped": tutorial_skipped,
		"tutorialStage": tutorial_stage,
		"tutorialStep": tutorial_step,
	})


func needs_welcome() -> bool:
	return not welcome_seen


func mark_welcome_seen() -> void:
	if welcome_seen:
		return
	welcome_seen = true
	save_state()
	changed.emit()


func tutorial_active() -> bool:
	return not tutorial_done and not tutorial_skipped


func start_tutorial(force: bool = false) -> void:
	if not force and not tutorial_active():
		return
	tutorial_done = false
	tutorial_skipped = false
	tutorial_stage = STAGE_DASHBOARD
	tutorial_step = 0
	save_state()
	changed.emit()


func replay_tutorial() -> void:
	start_tutorial(true)


func set_tutorial_step(step: int) -> void:
	tutorial_step = maxi(0, step)
	save_state()
	changed.emit()


func advance_tutorial(step_count: int) -> String:
	## Passe à l'étape suivante. À la fin du tableau de bord, le tutoriel
	## continue dans le hangar ; à la fin du hangar, il est terminé.
	if tutorial_step + 1 < step_count:
		tutorial_step += 1
	else:
		if tutorial_stage == STAGE_DASHBOARD:
			tutorial_stage = STAGE_HANGAR
			tutorial_step = 0
		else:
			tutorial_done = true
			tutorial_skipped = false
			tutorial_stage = STAGE_DONE
			tutorial_step = 0
	save_state()
	changed.emit()
	return tutorial_stage


func skip_tutorial() -> void:
	tutorial_skipped = true
	tutorial_done = false
	save_state()
	changed.emit()


func finish_tutorial() -> void:
	tutorial_done = true
	tutorial_skipped = false
	tutorial_stage = STAGE_DONE
	tutorial_step = 0
	save_state()
	changed.emit()


func reset_all() -> void:
	reset_memory()
	save_state()
	changed.emit()

