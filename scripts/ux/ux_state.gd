extends Node
## État persistant de l'expérience joueur : tutoriel guidé (étape, passé,
## terminé) et modules déjà vus dans la boutique. Stocké dans un fichier dédié
## `user://galaxy_siege_ux.json` pour ne pas modifier le schéma du profil
## `ShipState`. En mode test, le fichier réel n'est jamais lu ni écrit.

signal changed

const SAVE_PATH := "user://galaxy_siege_ux.json"
const SCHEMA := "gs3.ux/2"
const STAGE_HANGAR := "hangar"
const STAGE_DONE := "done"

var tutorial_done := false
var tutorial_skipped := false
var tutorial_stage := STAGE_HANGAR
var tutorial_step := 0
## Clés « type-niveau » des modules débloqués déjà vus dans la boutique.
var shop_seen: Array = []
var _loaded := false


func _ready() -> void:
	load_state()


func reset_memory() -> void:
	tutorial_done = false
	tutorial_skipped = false
	tutorial_stage = STAGE_HANGAR
	tutorial_step = 0
	shop_seen.clear()


func load_state() -> bool:
	_loaded = true
	if App.test_mode:
		reset_memory()
		return false
	return load_from(SAVE_PATH)


func load_from(path: String) -> bool:
	## Lecture tolérante : un fichier absent ou illisible laisse l'état par
	## défaut (tutoriel du hangar à voir), sans jamais bloquer le jeu. Un
	## ancien état `dashboard` repart au début du tutoriel du hangar.
	reset_memory()
	_loaded = true
	var parsed: Variant = App.read_preferences(path)
	if typeof(parsed) != TYPE_DICTIONARY:
		changed.emit()
		return false
	var data := parsed as Dictionary
	var done := App.saved_flag(data.get("tutorialDone"))
	var skipped := App.saved_flag(data.get("tutorialSkipped"))
	var stage := str(data.get("tutorialStage", STAGE_HANGAR))
	var step := maxi(0, int(App.saved_number(data.get("tutorialStep"))))
	if stage == "dashboard" or (stage != STAGE_HANGAR and stage != STAGE_DONE):
		stage = STAGE_HANGAR
		step = 0
	if stage == STAGE_DONE or done:
		stage = STAGE_DONE
		done = true
		skipped = false
		step = 0
	tutorial_done = done
	tutorial_skipped = skipped
	tutorial_stage = stage
	tutorial_step = step
	var raw_seen: Variant = data.get("shopSeen", [])
	if typeof(raw_seen) == TYPE_ARRAY:
		for value in raw_seen:
			var key := ""
			if typeof(value) == TYPE_STRING:
				key = str(value)
			elif typeof(value) == TYPE_ARRAY and (value as Array).size() >= 2:
				var module_type := int(App.saved_number(value[0], -1))
				var level := int(App.saved_number(value[1], -1))
				if module_type >= 0 and level > 0:
					key = "%d-%d" % [module_type, level]
			if not key.is_empty() and not shop_seen.has(key):
				shop_seen.append(key)
	shop_seen.sort()
	changed.emit()
	return true


func save_state() -> bool:
	return save_to(SAVE_PATH)


func save_to(path: String) -> bool:
	if path.is_empty():
		return false
	if App.test_mode and path == SAVE_PATH:
		return false
	## Écriture atomique partagée : `.tmp` complet puis renommage, l'ancien
	## état restant en `.bak` si le remplacement échoue ou pour un secours.
	return App.write_text_atomic(path, to_json() + "\n")


func to_json() -> String:
	return JSON.stringify({
		"schema": SCHEMA,
		"tutorialDone": tutorial_done,
		"tutorialSkipped": tutorial_skipped,
		"tutorialStage": tutorial_stage,
		"tutorialStep": tutorial_step,
		"shopSeen": shop_seen.duplicate(),
	})


func tutorial_active() -> bool:
	return not tutorial_done and not tutorial_skipped


func is_shop_seen(type_id: int, level: int) -> bool:
	return shop_seen.has("%d-%d" % [type_id, level])


func mark_shop_seen(pairs: Array) -> bool:
	## Chaque paire [type, niveau] marque les niveaux 1..niveau comme vus,
	## comme ShopItem.hideNewHelp et hideNewHelpAll dans l'original.
	var keys: Array = []
	for pair_value in pairs:
		if typeof(pair_value) != TYPE_ARRAY or (pair_value as Array).size() < 2:
			continue
		var pair := pair_value as Array
		var type_id := int(pair[0])
		var level := int(pair[1])
		for current in range(1, level + 1):
			keys.append("%d-%d" % [type_id, current])
	return _mark_shop_seen_keys(keys)


func mark_shop_seen_up_to(type_id: int, level: int) -> bool:
	return mark_shop_seen([[type_id, level]])


func _mark_shop_seen_keys(keys: Array) -> bool:
	var changed_any := false
	for key in keys:
		if not shop_seen.has(key):
			shop_seen.append(key)
			changed_any = true
	if changed_any:
		shop_seen.sort()
		save_state()
		changed.emit()
	return changed_any


func set_tutorial_step(step: int) -> void:
	tutorial_step = maxi(0, step)
	save_state()
	changed.emit()


func advance_tutorial(step_count: int) -> String:
	## Passe à l'étape suivante ; à la fin du hangar, le tutoriel est terminé.
	if tutorial_step + 1 < step_count:
		tutorial_step += 1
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


func reset_all() -> void:
	reset_memory()
	save_state()
	changed.emit()

