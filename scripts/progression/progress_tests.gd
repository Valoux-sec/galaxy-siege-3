class_name ProgressTests
extends RefCounted
## Tests déterministes de l'étape 6.
##
## Lancer :
##   godot --headless --path . -- --verify-progress
##
## Les tests couvrent les 128 niveaux, les règles de déblocage, la carte
## déterministe, les récompenses, les prix, la revente, les ressources, les
## conteneurs et la sauvegarde/relecture du profil.

const TEST_SAVE := "user://step6_profile_test.json"
const LAYOUT_AUDIT := preload("res://scripts/menu/screen_layout_audit.gd")
const SHOP_SKIN := preload("res://scripts/shop/shop_skin.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")

var checks: Array = []
var failures: Array = []
var cases: Array = []
var catalog: ModuleCatalog
var _case := ""
var _case_checks := 0
var _case_failed := 0


func run() -> Dictionary:
	## La suite ne vérifie pas l'audio : couper les lectures évite de laisser
	## des MP3 de fixtures actifs à la sortie du processus.
	var fx_before := Audio.fx_enabled
	var music_before := Audio.music_enabled
	Audio.fx_enabled = false
	Audio.music_enabled = false
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
		Audio.fx_enabled = fx_before
		Audio.music_enabled = music_before
		return _report()
	_test_initial_state()
	_test_availability_and_128_levels()
	_test_completed_and_idempotence()
	_test_map_model()
	_test_map_names()
	_test_level_rewards()

	_test_balance_overrides()
	_test_awards()
	_test_economy()
	_test_craft()
	_test_shop_layout()
	_test_shop_input()
	_test_shop_sell()
	_test_shop_scene_input()
	_test_resources_and_containers()
	_test_achievements()
	_test_unlock_rules()
	_test_save_roundtrip()
	_test_save_validation()
	_test_unreadable_saves()
	Audio.fx_enabled = fx_before
	Audio.music_enabled = music_before
	return _report()


func _start(name: String) -> void:
	_case = name
	_case_checks = 0
	_case_failed = 0


func _end() -> void:
	cases.append({"case": _case, "checks": _case_checks, "ok": _case_failed == 0})


func _check(label: String, condition: bool, detail: String = "") -> void:
	_case_checks += 1
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		_case_failed += 1
		failures.append(entry)


const UNREADABLE_SAVE := "user://step6_unreadable_test.json"


func _state() -> ShipState:
	return ShipState.create_default(catalog)


func _accept_shop(shop) -> void:
	## Valide le dialogue de confirmation de la boutique (bouton YES).
	var yes: Rect2 = shop.confirm_yes_rect()
	shop._begin_press(yes.get_center())
	shop._end_press(yes.get_center())


func _cancel_shop(shop) -> void:
	## Annule le dialogue de confirmation (bouton NO).
	var no: Rect2 = shop.confirm_no_rect()
	shop._begin_press(no.get_center())
	shop._end_press(no.get_center())


func _shop_key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _remove_unreadable_save() -> void:
	for suffix in ["", ".bak", ".tmp", ".corrupt", ".bak.corrupt"]:
		var absolute := ProjectSettings.globalize_path(UNREADABLE_SAVE + str(suffix))
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _file_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


func _test_unreadable_saves() -> void:
	## Sauvegarde principale ET secours illisibles : rien ne doit être écrasé.
	_start("unreadable-saves")
	_remove_unreadable_save()
	for suffix in ["", ".bak"]:
		var file := FileAccess.open(UNREADABLE_SAVE + str(suffix), FileAccess.WRITE)
		if file != null:
			file.store_string("{copie illisible %s" % str(suffix))
			file.close()
	var main_before := _file_text(UNREADABLE_SAVE)
	var backup_before := _file_text(UNREADABLE_SAVE + ".bak")
	var state := _state()
	_check("les deux copies illisibles sont refusées", not state.load_from_file(UNREADABLE_SAVE))
	_check("chemin protégé après échec de lecture", ShipState.is_save_protected(UNREADABLE_SAVE))
	_check("écriture refusée sur sauvegarde illisible", not state.save_to_file(UNREADABLE_SAVE))
	_check("fichier principal intact", _file_text(UNREADABLE_SAVE) == main_before)
	_check("secours intact", _file_text(UNREADABLE_SAVE + ".bak") == backup_before)
	var other := _state()
	_check("autre profil refusé aussi", not other.save_to_file(UNREADABLE_SAVE))
	_check("aucune écriture temporaire", not FileAccess.file_exists(UNREADABLE_SAVE + ".tmp"))
	_check("réinitialisation explicite acceptée", state.save_to_file(UNREADABLE_SAVE, true))
	_check("fichiers illisibles archivés", FileAccess.file_exists(UNREADABLE_SAVE + ".corrupt") \
		and FileAccess.file_exists(UNREADABLE_SAVE + ".bak.corrupt"))
	var archived := _file_text(UNREADABLE_SAVE + ".corrupt")
	_check("archive du fichier principal intacte", archived == main_before)
	_check("protection levée après archivage", not ShipState.is_save_protected(UNREADABLE_SAVE))
	# Un secours lisible seul doit toujours restaurer le profil sans le perdre.
	_remove_unreadable_save()
	var valid := _state()
	valid.crystals = 4321
	_check("préparation du secours", valid.save_to_file(UNREADABLE_SAVE), valid.error)
	_check("secours créé par la seconde écriture",
		valid.save_to_file(UNREADABLE_SAVE) and FileAccess.file_exists(UNREADABLE_SAVE + ".bak"))
	var broken := FileAccess.open(UNREADABLE_SAVE, FileAccess.WRITE)
	if broken != null:
		broken.store_string("{principal tronqué")
		broken.close()
	var recovered := _state()
	_check("secours lisible restauré", recovered.load_from_file(UNREADABLE_SAVE), recovered.error)
	_check("cristaux du secours relus", recovered.crystals == 4321)
	_check("protection levée après restauration", not ShipState.is_save_protected(UNREADABLE_SAVE))
	_check("réparation acceptée après restauration", recovered.save_to_file(UNREADABLE_SAVE), recovered.error)
	## Le profil réel n'est jamais écrit par une suite de vérification.
	var profile_before := _file_text(ShipState.PROFILE_PATH)
	var guard := _state()
	_check("mode test actif pour la vérification", App.test_mode)
	_check("écriture du profil réel refusée", not guard.save_to_file(ShipState.PROFILE_PATH))
	_check("profil réel inchangé", _file_text(ShipState.PROFILE_PATH) == profile_before)
	_remove_unreadable_save()
	_end()


func _test_initial_state() -> void:
	_start("initial")
	var state := _state()
	_check("port 13", state.port_size == 13)
	_check("cristaux 0", state.crystals == 0)
	_check("cristaux R/G/B 1", state.crystals_r == 1 and state.crystals_g == 1 and state.crystals_b == 1)
	_check("ingénieurs 3", state.engineers == 3)
	_check("niveau courant 0:0", state.current_level == Vector2i(0, 0))
	_check("aucun niveau terminé", state.completed_levels.is_empty())
	_check("maxCompleted 0", state.max_completed_level == 0)
	_check("pas de conteneur", state.containers.is_empty())
	_check("déblocages initiaux", ProgressRules.is_unlocked(state, 5, 1) \
		and ProgressRules.is_unlocked(state, 10, 1) \
		and ProgressRules.is_unlocked(state, 15, 1) \
		and ProgressRules.is_unlocked(state, 25, 1))
	_check("premium PLASMA débloqué", ProgressRules.is_unlocked(state, 36, 10))
	_check("5 modules au départ", state.modules.size() == 5)
	_check("vaisseau valide", state.is_valid())
	_end()


func _test_availability_and_128_levels() -> void:
	_start("availability")
	var state := _state()
	_check("niveau 0 disponible", state.level_available(0, 0))
	# La règle originale `maxCompleted >= niveau - 1` avec maxCompleted = 0
	# rend aussi le niveau 1 disponible avant la première victoire.
	_check("niveau 1 disponible avec maxCompleted 0", state.level_available(1, 0))
	_check("niveau 2 verrouillé", not state.level_available(2, 0))
	var missing := 0
	for level_x in range(128):
		var node := _mid_node(state, level_x)
		if node.is_empty():
			missing += 1
			continue
		var available := bool(node["available"])
		var expected := not state.is_level_completed(level_x, int(node["yLevel"])) \
			and state.max_completed_level >= level_x - 1
		if available != expected:
			missing += 1
		state.complete_level(level_x, int(node["yLevel"]))
	_check("128 niveaux accessibles dans l'ordre", missing == 0, "écarts : %d" % missing)
	_check("maxCompleted final 127", state.max_completed_level == 127)
	_check("128 niveaux terminés", state.completed_levels.size() == 128)
	var final_node := _mid_node(state, 127)
	var final_y := int(final_node.get("yLevel", 0))
	_check("niveau 127 terminé", state.is_level_completed(127, final_y))
	_check("étoile centrale 127 non disponible", not state.level_available(127, final_y))
	_end()




func _test_balance_overrides() -> void:
	_start("balance-overrides")
	var manager := LevelManager.new()
	if not manager.load_data():
		_check("données de niveaux", false, manager.error)
		_end()
		return
	var raw_text := _file_text("res://Data/levels.json")
	var raw_json: Variant = JSON.parse_string(raw_text)
	_check("Data/levels.json lisible", typeof(raw_json) == TYPE_DICTIONARY)
	if typeof(raw_json) != TYPE_DICTIONARY:
		_end()
		return
	var document := raw_json as Dictionary
	var balance_variant: Variant = document.get("balance", {})
	var balance: Dictionary = balance_variant if typeof(balance_variant) == TYPE_DICTIONARY else {}
	var overrides_variant: Variant = balance.get("overrides", {})
	var overrides: Dictionary = overrides_variant if typeof(overrides_variant) == TYPE_DICTIONARY else {}
	_check("section balance version 1", int(balance.get("version", 0)) == 1)
	_check("62 corrections ciblées", overrides.size() == 62, str(overrides.size()))
	var hard_count := 0
	var easy_count := 0
	var variation_count := 0
	var invalid := 0
	var allowed_keys := ["enemyHpScale", "enemyDamageScale", "bossHpScale", "tags"]
	var valid_tags := ["difficile", "facile", "variation"]
	for key in overrides:
		var index := int(str(key))
		var entry_variant: Variant = overrides[key]
		var entry: Dictionary = entry_variant if typeof(entry_variant) == TYPE_DICTIONARY else {}
		if index < 0 or index >= 128 or entry.is_empty():
			invalid += 1
			continue
		for entry_key in entry:
			if str(entry_key) not in allowed_keys:
				invalid += 1
		var hp := float(entry.get("enemyHpScale", 0.0))
		var damage := float(entry.get("enemyDamageScale", 0.0))
		var boss := float(entry.get("bossHpScale", 0.0))
		if hp < 0.25 or hp > 4.0 or damage < 0.25 or damage > 4.0 \
				or boss < 0.25 or boss > 4.0:
			invalid += 1
		var tags: Array = entry.get("tags", [])
		if tags.is_empty():
			invalid += 1
		for tag in tags:
			if str(tag) not in valid_tags:
				invalid += 1
		var is_hard := "difficile" in tags
		var is_easy := "facile" in tags
		var is_variation := "variation" in tags
		if is_hard:
			hard_count += 1
			if hp >= 1.0 or damage >= 1.0 or boss >= 1.0:
				invalid += 1
		if is_easy:
			easy_count += 1
			if hp <= 1.0 or damage <= 1.0 or boss <= 1.0:
				invalid += 1
		if is_variation:
			variation_count += 1
			if not is_hard and not is_easy and (
					absf(hp - 0.94) > 0.001 or absf(damage - 1.08) > 0.001 \
					or absf(boss - 0.94) > 0.001):
				invalid += 1
		if not is_hard and not is_easy and not is_variation:
			invalid += 1
	_check("overrides valides et bornés", invalid == 0, "invalides : %d" % invalid)
	_check("45 niveaux difficiles corrigés", hard_count == 45, str(hard_count))
	_check("3 niveaux tardifs faciles corrigés", easy_count == 3, str(easy_count))
	_check("18 variations de répétitions", variation_count == 18, str(variation_count))
	var n17 := manager.load_level(16, 0)
	var o17: Dictionary = n17.get("balanceOverride", {})
	_check("niveau 17 : override exposé",
		absf(float(o17.get("enemyHpScale", 0.0)) - 0.30) < 0.001
		and absf(float(o17.get("enemyDamageScale", 0.0)) - 0.30) < 0.001
		and absf(float(o17.get("bossHpScale", 0.0)) - 0.30) < 0.001
		and "difficile" in (o17.get("tags", []) as Array), str(o17))
	var n127 := manager.load_level(126, 0)
	var o127: Dictionary = n127.get("balanceOverride", {})
	_check("niveau 127 : override facile",
		absf(float(o127.get("enemyHpScale", 0.0)) - 1.15) < 0.001
		and absf(float(o127.get("enemyDamageScale", 0.0)) - 3.047) < 0.001
		and absf(float(o127.get("bossHpScale", 0.0)) - 1.15) < 0.001
		and "facile" in (o127.get("tags", []) as Array), str(o127))
	var n120 := manager.load_level(119, 0)
	var o120: Dictionary = n120.get("balanceOverride", {})
	_check("niveau 120 : variation de répétition",
		"variation" in (o120.get("tags", []) as Array)
		and not "facile" in (o120.get("tags", []) as Array)
		and absf(float(o120.get("enemyHpScale", 0.0)) - 0.94) < 0.001
		and absf(float(o120.get("enemyDamageScale", 0.0)) - 1.08) < 0.001
		and absf(float(o120.get("bossHpScale", 0.0)) - 0.94) < 0.001, str(o120))
	var n0 := manager.load_level(0, 0)
	_check("niveau 1 sans override",
		(n0.get("balanceOverride", {}) as Dictionary).is_empty())
	var n29 := manager.load_level(28, 0)
	_check("niveau 29 : override difficile",
		absf(float((n29.get("balanceOverride", {}) as Dictionary).get("enemyHpScale", 0.0)) - 0.30) < 0.001)
	var n16 := manager.load_level(1, 0)
	_check("niveau 2 : aucun override", (n16.get("balanceOverride", {}) as Dictionary).is_empty())
	(n29["balanceOverride"] as Dictionary)["enemyHpScale"] = 9.0
	var n29_bis := manager.load_level(28, 0)
	_check("override non mutable entre chargements",
		absf(float((n29_bis.get("balanceOverride", {}) as Dictionary).get("enemyHpScale", 0.0)) - 0.30) < 0.001)
	_end()

func _mid_node(state: ShipState, level_x: int) -> Dictionary:
	var map := MapModel.build(state)
	for node in map.get("nodes", []):
		if int(node["level"]) == level_x and bool(node["isMid"]):
			return node
	return {}


func _test_completed_and_idempotence() -> void:
	_start("completed")
	var state := _state()
	var first := state.complete_level(0, 0)
	var second := state.complete_level(0, 0)
	_check("première complétion", first)
	_check("seconde complétion sans doublon", not second)
	_check("un seul niveau", state.completed_levels.size() == 1)
	_check("maxCompleted 0", state.max_completed_level == 0)
	_check("completedLevel 0:0", state.completed_level == Vector2i(0, 0))
	state.complete_level(7, -1)
	_check("maxCompleted 7", state.max_completed_level == 7)
	_check("completedLevel 7:-1", state.completed_level == Vector2i(7, -1))
	state.complete_level(2, 0)
	_check("maxCompleted ne recule pas", state.max_completed_level == 7)
	_end()


func _test_map_model() -> void:
	_start("map-model")
	var state := _state()
	state.complete_level(0, 0)
	for level_x in [0, 1, 2, 30, 63, 126, 127]:
		var map := MapModel.build(state)
		# `MapModel.build()` génère la carte entière d'un coup : l'ancien test
		# lisait une fenêtre de 9 colonnes (`visibleXs`) que le modèle ne renvoie
		# plus. L'invariant utile reste le même : autour de n'importe quel niveau,
		# les colonnes que le joueur voit doivent exister (pas de trou).
		var columns := {}
		for node in map["nodes"]:
			columns[int(node["level"])] = true
		var missing := 0
		for level in range(maxi(0, level_x - 4), mini(127, level_x + 4) + 1):
			if not columns.has(level):
				missing += 1
		_check("fenêtre 9x5 sans trou (%d)" % level_x, missing == 0,
			"colonnes manquantes : %d" % missing)
		# Idem : la carte est entière, donc on ne compte les étoiles centrales que
		# dans la fenêtre visible (une par colonne au maximum, pas une par carte).
		var mids := 0
		for node in map["nodes"]:
			if bool(node["isMid"]) and int(node["level"]) >= maxi(0, level_x - 4) \
					and int(node["level"]) <= mini(127, level_x + 4):
				mids += 1
		_check("étoiles centrales (%d)" % level_x, mids >= 1 and mids <= 9,
			"centrales : %d" % mids)
		var link_count := 0
		for link in map["links"]:
			link_count += 1
			var rotation := float(link["rotation"])
			var scale_x := float(link["scaleX"])
			if not is_finite(rotation) or scale_x <= 0.0:
				link_count = -1000
		_check("liens valides (%d)" % level_x, link_count >= 0)
	var map := MapModel.build(state)
	var current := {}
	for node in map["nodes"]:
		if bool(node["current"]):
			current = node
	_check("niveau courant présent", not current.is_empty())
	if not current.is_empty():
		_check("niveau 0 central", bool(current["isMid"]))
		_check("niveau 0 terminé", bool(current["completed"]))
	_check("liens montent/descendent", map["links"].size() > 0)
	# La même entrée doit produire exactement la même carte.
	var again := MapModel.build(state)
	_check("carte déterministe", JSON.stringify(map) == JSON.stringify(again))
	_end()


func _test_map_names() -> void:
	_start("map-names")
	var first := MapModel.generate_name(12345)
	var second := MapModel.generate_name(12345)
	_check("nom stable", first == second)
	_check("nom non vide", not first.is_empty())
	var bad := 0
	for index in range(128):
		var value := MapModel.generate_name(index * 17 + 266226)
		if value.is_empty() or value.contains("  "):
			bad += 1
	_check("128 noms générés", bad == 0, "invalides : %d" % bad)
	var map := MapModel.build(_state())
	var labeled := true
	for node in map["nodes"]:
		if str(node["name"]).is_empty():
			labeled = false
	_check("libellés de carte", labeled)
	# Les noms suivent la langue active, y compris quand elle change après la
	# première génération, et la carte met son cache en accord avec la langue.
	var previous_language := Localizer.language
	var default_names: Array = []
	for index in range(128):
		default_names.append(MapModel.generate_name(index * 17 + 266226))
	Localizer._apply("ru", false)
	var russian_changed := false
	var russian_valid := true
	for index in range(128):
		var value := MapModel.generate_name(index * 17 + 266226)
		if value.is_empty() or value.contains("  "):
			russian_valid = false
		if value != str(default_names[index]):
			russian_changed = true
	var russian_map_labeled := true
	for node in MapModel.build(_state())["nodes"]:
		if str(node["name"]).is_empty():
			russian_map_labeled = false
	Localizer._apply(previous_language, false)
	var restored := true
	for index in range(128):
		if MapModel.generate_name(index * 17 + 266226) != str(default_names[index]):
			restored = false
	_check("noms de planètes localisés (RU) et retour à la langue d'origine",
		russian_changed and russian_valid and russian_map_labeled and restored)
	_end()


func _test_level_rewards() -> void:
	_start("rewards")
	var manager := LevelManager.new()
	if not manager.load_data():
		_check("données de niveaux", false, manager.error)
		_end()
		return
	var info := manager.load_level(0, 0)
	var explicit := ProgressRules.level_reward(266226, 0)
	_check("récompense du niveau 0 câblée",
		int(info.get("rewardCrystals", -1)) == explicit,
		str(info.get("rewardCrystals", -1)))
	_check("récompense niveau 0 = 16 + g%8 + 0 + 0", explicit == 21, str(explicit))
	_check("récompense niveau 50 = 76",
		ProgressRules.level_reward(266226, 50) == 76,
		str(ProgressRules.level_reward(266226, 50)))
	var spread_value := explicit - ProgressRules.REWARD_BASE
	var at_63 := ProgressRules.level_reward(266226, 63)
	var at_64 := ProgressRules.level_reward(266226, 64)
	var at_67 := ProgressRules.level_reward(266226, 67)
	_check("supplément tardif nul avant 63",
		ProgressRules.level_reward(266226, 62)
			== ProgressRules.REWARD_BASE + spread_value + 62 + 6
		and at_63 == ProgressRules.REWARD_BASE + spread_value + 63 + 6
		and at_64 == ProgressRules.REWARD_BASE + spread_value + 64 + 6,
		"%d / %d / %d" % [at_63, at_64, at_67])
	_check("supplément tardif +1 par tranche de 4 niveaux",
		at_67 == ProgressRules.REWARD_BASE + spread_value + 67 + 6 + 1
		and ProgressRules.level_reward(266226, 127)
			== ProgressRules.REWARD_BASE + spread_value + 127 + 12 + 16,
		str(ProgressRules.level_reward(266226, 127)))
	_check("récompense croît avec le niveau", ProgressRules.level_reward(266226, 100) \
		> ProgressRules.level_reward(266226, 1))
	# Minimum garanti par la nouvelle courbe : 16 + 17 + 18 = 51 cristaux,
	# soit deux fois le prix du grappin niveau 4 (26).
	var earned := 0
	for level_x in range(3):
		earned += ProgressRules.level_reward(266226 + level_x * 17, level_x)
	_check("trois victoires financent le grappin niveau 4", earned >= 51, str(earned))
	_end()


func _test_awards() -> void:
	_start("awards")
	var state := _state()
	var seed_value := state.current_level.x * 17 + state.current_level.y * 1825 + 266226
	var first := ProgressRules.award_choices(state, 0, seed_value, 2)
	var second := ProgressRules.award_choices(state, 0, seed_value, 2)
	_check("deux tirages déterministes", JSON.stringify(first) == JSON.stringify(second))
	_check("deux récompenses proposées", first.size() == 2, str(first.size()))
	if first.size() == 2:
		_check("types distincts", int(first[0]["type"]) != int(first[1]["type"]))
		_check("niveau >= 1", int(first[0]["level"]) >= 1 and int(first[1]["level"]) >= 1)
	_check("premium jamais proposé", _awards_have_no_premium(first))
	var state_high := _state()
	state_high.unlocked_modules = [[5, 10], [10, 10], [15, 10], [20, 10], [25, 3], [30, 10]]
	state_high.completed_levels["127:0"] = true
	var late := ProgressRules.award_choices(state_high, 60, 42, 2)
	_check("tirages tardifs disponibles", late.size() >= 1)
	var auto_four := ProgressRules.auto_unlock_grabber(state_high)
	_check("grappin niveau 4 débloqué une victoire sur deux",
		auto_four == 4 and ProgressRules.is_unlocked(state_high, 25, 4),
		str(auto_four))
	var state_even := _state()
	state_even.completed_levels["0:0"] = true
	state_even.completed_levels["1:0"] = true
	_check("pas de déblocage à la victoire suivante",
		ProgressRules.auto_unlock_grabber(state_even) == 0)
	var replay := _state()
	replay.completed_levels["0:0"] = true
	_check("rejeu : aucun déblocage de grappin",
		ProgressRules.auto_unlock_grabber(replay, false) == 0)
	var state_low := _state()
	state_low.completed_levels["0:0"] = true
	var low := ProgressRules.award_choices(state_low, 0, 42, 2)
	var low_types: Array = []
	for award in low:
		low_types.append(int(award["type"]))
	_check("type 40 toujours réservé", not low_types.has(40), str(low_types))
	var auto_low := ProgressRules.auto_unlock_grabber(state_low)
	_check("grappin niveau 2 débloqué à la première victoire",
		auto_low == 2 and ProgressRules.is_unlocked(state_low, 25, 2),
		str(auto_low))
	var first_award: Dictionary = first[0]
	var award_type := int(first_award["type"])
	var award_level := int(first_award["level"])
	var stock_before := state.get_store_modules().size()
	var granted := state.grant_award(award_type, award_level)
	_check("récompense acceptée", bool(granted.get("ok", false)), str(granted))
	_check("amélioration débloquée",
		ProgressRules.is_unlocked(state, award_type, award_level))
	_check("aucun module offert (unlockModule de l'APK)",
		state.get_store_modules().size() == stock_before,
		"%d modules" % state.get_store_modules().size())
	var again := state.grant_award(award_type, award_level)
	_check("amélioration déjà débloquée sans effet", bool(again.get("ok", false)) \
		and not bool(again.get("unlocked", true)) \
		and state.get_store_modules().size() == stock_before)
	var bad_type := state.grant_award(-1, 1)
	var bad_catalog := state.grant_award(10, 999)
	_check("codes d'échec de récompense",
		str(bad_type.get("code", "")) == "invalid"
		and str(bad_catalog.get("code", "")) == "missing_catalog"
		and not bool(bad_type.get("ok", true))
		and not bool(bad_catalog.get("ok", true)),
		"%s / %s" % [str(bad_type), str(bad_catalog)])
	# --- Caisse : le niveau donné compte comme débloqué (sauf arme alien) ---
	var crate := _state()
	crate.add_container(1)  # caisse de niveau 1
	_check("caisse présente dans le profil", crate.containers.size() == 1)
	var crate_result := crate.open_container()
	var crate_choices := ProgressRules.award_choices(crate, 0, seed_value, 2)
	_check("caisse : module obtenu", bool(crate_result.get("ok", false)) \
		and str(crate_result.get("kind", "")) == "module", str(crate_result))
	if bool(crate_result.get("ok", false)):
		var crate_type := int(crate_result.get("type", -1))
		var crate_level := int(crate_result.get("level", 1))
		_check("caisse : niveau enregistré comme débloqué",
			ProgressRules.is_unlocked(crate, crate_type, crate_level),
			"%s/%d" % [crate_type, crate_level])
		# Après la caisse, la proposition de fin de niveau ne redemande pas le
		# niveau déjà possédé : elle propose le SUIVANT.
		var rejected := 0
		for choice in crate_choices:
			if int(choice["type"]) == crate_type and int(choice["level"]) <= crate_level:
				rejected += 1
		_check("fin de niveau : pas de niveau déjà possédé", rejected == 0,
			"type %d niveau %d reproposé" % [crate_type, crate_level])
	var alien := _state()
	alien.add_module(ProgressRules.ALIENGUN_TYPE, 1, "ship", Vector2i(3, 3))
	_check("arme alien possédée comptée sans être débloquée",
		not ProgressRules.is_unlocked(alien, ProgressRules.ALIENGUN_TYPE, 1) \
		and ProgressRules.max_owned(alien, ProgressRules.ALIENGUN_TYPE) == 1)
	var alien_early: Array = []
	for candidate in ProgressRules.award_candidates(alien, 5):
		alien_early.append(int(candidate["type"]))
	_check("arme alien absente des récompenses avant le niveau 20",
		not alien_early.has(ProgressRules.ALIENGUN_TYPE), str(alien_early))
	var alien_late: Array = []
	for candidate in ProgressRules.award_candidates(alien, 20):
		alien_late.append(int(candidate["type"]))
	_check("arme alien proposée à partir du niveau 20",
		alien_late.has(ProgressRules.ALIENGUN_TYPE), str(alien_late))
	var alien_granted: Dictionary = alien.grant_award(ProgressRules.ALIENGUN_TYPE, 1)
	_check("arme alien débloquée par récompense",
		bool(alien_granted.get("ok", false)) \
		and ProgressRules.is_unlocked(alien, ProgressRules.ALIENGUN_TYPE, 1),
		str(alien_granted))
	alien.crystals = 999
	var alien_bought: Dictionary = alien.buy_module(ProgressRules.ALIENGUN_TYPE, 1)
	_check("arme alien achetable une fois débloquée",
		bool(alien_bought.get("ok", false)), str(alien_bought))
	var deep := _state()
	ProgressRules.unlock_module(deep, 25, 19)
	deep.completed_levels["8:0"] = true
	var auto_twenty := ProgressRules.auto_unlock_grabber(deep)
	_check("grappin niveau 20 débloqué",
		auto_twenty == 20 and ProgressRules.is_unlocked(deep, 25, 20), str(auto_twenty))
	_check("grappin maxé sans nouveau déblocage",
		ProgressRules.auto_unlock_grabber(deep) == 0)
	deep.pending_reward = {
		"levelX": 9, "levelY": 0, "crystals": 12,
		"options": [{"type": 25, "level": 20}],
		"returnRoute": "map", "stored": 0, "grabber": 20,
	}
	var reloaded := ShipState.new(catalog)
	var restored := reloaded.from_dict(deep.to_dict())
	var saved_options: Array = reloaded.pending_reward.get("options", [])
	_check("récompense grappin 20 relue", restored and saved_options.size() == 1 \
		and int((saved_options[0] as Dictionary).get("level", 0)) == 20 \
		and int(reloaded.pending_reward.get("grabber", 0)) == 20)
	var level_twenty := _state()
	ProgressRules.unlock_module(level_twenty, 10, 19)
	var level_twenty_offered := false
	for candidate in ProgressRules.award_candidates(level_twenty, 60):
		if int(candidate.get("type", -1)) == 10:
			level_twenty_offered = int(candidate.get("level", 0)) == 20
	_check("arme 10 niveau 20 proposée après le niveau 19", level_twenty_offered)
	var level_ten := _state()
	ProgressRules.unlock_module(level_ten, 10, 9)
	var tenth := level_ten.grant_award(10, 10)
	_check("UPGRADE20 non validé au niveau 10",
		bool(tenth.get("ok", false))
		and not bool(level_ten.achievements.get("UPGRADE20", false)))
	var twentieth := level_twenty.grant_award(10, 20)
	_check("arme 10 niveau 20 acceptée", bool(twentieth.get("ok", false)),
		str(twentieth))
	_check("UPGRADE20 validé au niveau 20",
		bool(level_twenty.achievements.get("UPGRADE20", false)))
	var rifle_twenty := catalog.make_module(10, 20)
	_check("catalogue : arme 10 niveau 20", rifle_twenty != null \
		and rifle_twenty.level == 20 and rifle_twenty.stat("damage", 0) > 0)
	level_twenty.crystals = 9999
	var bought_twenty := level_twenty.buy_module(10, 20)
	_check("achat arme 10 niveau 20", bool(bought_twenty.get("ok", false)),
		str(bought_twenty))
	_check("catalogue : arme 10 niveau 21 refusée", catalog.make_module(10, 21) == null)
	_check("catalogue : grappin étendu à 20",
		catalog.make_module(25, 20) != null and catalog.make_module(25, 21) == null)
	_check("catalogue : modules standards étendus à 20",
		catalog.make_module(5, 20) != null and catalog.make_module(20, 20) != null
		and catalog.make_module(40, 20) != null and catalog.make_module(5, 21) == null)
	_check("catalogue : nouvelles armes 60/61/62 jusqu'à 20",
		catalog.make_module(60, 20) != null and catalog.make_module(61, 20) != null
		and catalog.make_module(62, 20) != null and catalog.make_module(60, 21) == null)
	var late_state := _state()
	var late_types: Array = []
	for candidate in ProgressRules.award_candidates(late_state, 100):
		late_types.append(int(candidate.get("type", -1)))
	_check("nouvelles armes proposées tard", late_types.has(60) and late_types.has(61)
		and late_types.has(62), str(late_types))
	# Blocage corrigé : avec les autres types épuisés, il reste 55, 57 puis 56
	# (HEAL, dernier candidat trié par fortune). L'ancien tirage quadratique
	# n'atteignait jamais l'index maximal : HEAL n'était jamais proposé.
	var tail_state := _state()
	tail_state.unlocked_modules = [[5, 20], [10, 20], [15, 20], [20, 20],
		[25, 20], [30, 20], [40, 20], [35, 20], [60, 20], [61, 20], [62, 20]]
	var tail_candidates: Array = []
	for candidate in ProgressRules.award_candidates(tail_state, 11):
		tail_candidates.append(int(candidate.get("type", -1)))
	_check("candidats de fin de liste : 57, 55, 56",
		tail_candidates == [57, 55, 56], str(tail_candidates))
	var seen_tail := {}
	for seed_index in range(1, 501):
		var drawn := ProgressRules.award_choices(tail_state, 11, seed_index, 1)
		if not drawn.is_empty():
			seen_tail[int(drawn[0].get("type", -1))] = true
	_check("chaque candidat de fin de liste est tirable (dont HEAL 56)",
		seen_tail.has(55) and seen_tail.has(57) and seen_tail.has(56),
		str(seen_tail.keys()))
	var heal_choices := 0
	for seed_index in range(1, 501):
		for award in ProgressRules.award_choices(tail_state, 11, seed_index, 2):
			if int(award.get("type", -1)) == 56:
				heal_choices += 1
	_check("HEAL proposable dans les deux choix de victoire", heal_choices > 0,
		str(heal_choices))
	# Blocage corrigé : le NUKE (55) plafonnait au niveau 2 dans AWARDS alors
	# que le catalogue et le prix 600 prévoient le niveau 3.
	var nuke_state := _state()
	ProgressRules.unlock_module(nuke_state, 55, 2)
	var nuke_offered := false
	for candidate in ProgressRules.award_candidates(nuke_state, 11):
		if int(candidate.get("type", -1)) == 55:
			nuke_offered = int(candidate.get("level", 0)) == 3
	_check("NUKE niveau 3 proposé après le niveau 2", nuke_offered)
	var nuke_grant := nuke_state.grant_award(55, 3)
	nuke_state.crystals = 600
	var nuke_buy := nuke_state.buy_module(55, 3)
	_check("NUKE niveau 3 déblocable puis achetable à 600 cristaux",
		bool(nuke_grant.get("ok", false)) and bool(nuke_buy.get("ok", false))
		and int(nuke_buy.get("price", 0)) == 600
		and nuke_state.crystals == 0, "%s / %s" % [str(nuke_grant), str(nuke_buy)])
	_end()


func _awards_have_no_premium(awards: Array) -> bool:
	for award in awards:
		if ProgressRules.is_premium_type(int(award["type"])):
			return false
	return true


func _test_economy() -> void:
	_start("economy")
	var state := _state()
	ProgressRules.unlock_module(state, 10, 2)
	var stats := catalog.stats_for(10, 2)
	var price := int(stats.get("price", 0))
	state.crystals = price - 1
	var before := state.get_store_modules().size()
	var refused := state.buy_module(10, 2)
	_check("achat refusé sans cristaux", not bool(refused.get("ok", false)))
	_check("aucun débit si refus", state.crystals == price - 1)
	_check("aucun module ajouté si refus", state.get_store_modules().size() == before)
	_check("aucune dépense tracée si refus", state.economy_history.is_empty())
	state.crystals = price
	var bought := state.buy_module(10, 2)
	_check("achat accepté", bool(bought.get("ok", false)), str(bought))
	_check("prix exact débité", state.crystals == 0)
	_check("module ajouté au stock", state.get_store_modules().size() == before + 1)
	_check("achat tracé au débit exact", state.economy_history.size() == 1
		and str(state.economy_history[0].get("kind", "")) == "buy"
		and int(state.economy_history[0].get("amount", 0)) == -price
		and int(state.economy_history[0].get("balance", -1)) == 0)
	var module_id := str(bought.get("moduleId", ""))
	var module := state.get_module(module_id)
	_check("prix du module", module != null and module.price == price)
	var refund := ProgressRules.sell_price(price)
	state.crystals = 3
	var sold := state.sell_module(module_id)
	_check("revente acceptée", bool(sold.get("ok", false)), str(sold))
	_check("revente floor(prix/2 + 0,6)", state.crystals == 3 + refund,
		"%d != %d" % [state.crystals, 3 + refund])
	_check("module retiré", state.get_module(module_id) == null)
	_check("revente tracée au crédit exact", state.economy_history.size() == 2
		and str(state.economy_history[1].get("kind", "")) == "sell"
		and int(state.economy_history[1].get("amount", -1)) == refund
		and int(state.economy_history[1].get("balance", -1)) == state.crystals)
	_check("revente 1 = 1", ProgressRules.sell_price(1) == 1)
	_check("revente 10 = 5", ProgressRules.sell_price(10) == 5)
	_check("revente 5 = 3", ProgressRules.sell_price(5) == 3)
	state.crystals = 1000
	var premium := state.buy_module(36, 1)
	_check("achat premium refusé sans IAP", not bool(premium.get("ok", false)))
	_check("cristaux premium inchangés", state.crystals == 1000)
	_check("module non débloqué refusé", not bool(state.buy_module(30, 1).get("ok", false)))
	_end()


func _test_craft() -> void:
	_start("craft")
	var state := _state()
	state.engineers = 6
	state.crystals_r = 5
	state.crystals_g = 5
	state.crystals_b = 5
	var preview := state.craft_preview(2, 3, 1)
	_check("aperçu type 50", preview != null and preview.type_id == 50)
	if preview != null:
		_check("niveau R+G+B-2", preview.level == 4, str(preview.level))
		_check("dégâts R+1", int(preview.stat("damage", 0)) == 3)
		_check("portée 95+25G", int(preview.stat("range", 0)) == 170)
		_check("balles B", int(preview.stat("bulletsCount", 0)) == 1)
		_check("recharge 90 frames", int(preview.stat("delay", 0)) == 90)
		_check("PV 5+2(R+G+B)", int(preview.stat("HP", 0)) == 17)
		_check("prix 4(R+G+B)", preview.price == 24 and int(preview.stat("price", 0)) == 24)
		_check("ingénieurs utilisés", int(preview.stat("engineersUsed", 0)) == 6)
		_check("répartition conservée", int(preview.crafted.get("R", 0)) == 2
			and int(preview.crafted.get("G", 0)) == 3
			and int(preview.crafted.get("B", 0)) == 1)
	_check("aperçu sans les trois couleurs", state.craft_preview(0, 3, 1) == null
		and state.craft_preview(2, 0, 1) == null and state.craft_preview(2, 3, 0) == null)
	_check("couleur R manquante", str(state.craft_module(0, 1, 1).get("reason", "")) == "NEED_RC")
	_check("couleur G manquante", str(state.craft_module(1, 0, 1).get("reason", "")) == "NEED_GC")
	_check("couleur B manquante", str(state.craft_module(1, 1, 0).get("reason", "")) == "NEED_BC")
	# Limite d'ingénieurs : max(1,R)+max(1,G)+max(1,B) < engineers avant l'ajout.
	_check("limite d'ingénieurs", str(state.craft_module(3, 2, 2).get("reason", "")) == "INGENERS")
	state.crystals_r = 3
	var module_count := state.modules.size()
	var refined := state.craft_module(4, 1, 1)
	_check("cristaux insuffisants", not bool(refined.get("ok", false))
		and str(refined.get("reason", "")) == "NOCRYSTALS", str(refined))
	_check("aucun module créé sans cristaux", state.modules.size() == module_count)
	_check("aucun cristal débité sans craft", state.crystals_r == 3
		and state.crystals_g == 5 and state.crystals_b == 5)
	_check("aucune fabrication tracée si refus", state.economy_history.is_empty())
	state.crystals_r = 5
	var crafted := state.craft_module(2, 2, 2)
	_check("fabrication acceptée", bool(crafted.get("ok", false)), str(crafted))
	_check("niveau 4", int(crafted.get("level", 0)) == 4)
	_check("prix 24", int(crafted.get("price", 0)) == 24)
	_check("cristaux débités", state.crystals_r == 3 and state.crystals_g == 3
		and state.crystals_b == 3)
	var craft_history_ok := state.economy_history.size() == 3
	var craft_currencies := ["R", "G", "B"]
	for index in range(3):
		var entry: Dictionary = state.economy_history[index] if craft_history_ok else {}
		if str(entry.get("kind", "")) != "craft" \
				or str(entry.get("currency", "")) != str(craft_currencies[index]) \
				or int(entry.get("amount", 0)) != -2 \
				or int(entry.get("balance", -1)) != 3 \
				or int((entry.get("detail", {}) as Dictionary).get("level", 0)) != 4:
			craft_history_ok = false
	_check("fabrication tracée en R/G/B au niveau 4", craft_history_ok,
		str(state.economy_history))
	var module := state.get_module(str(crafted.get("moduleId", "")))
	_check("module dans le stock", module != null and module.location == "store"
		and module.type_id == 50 and module.level == 4)
	if module != null:
		_check("statistiques fabriquées", int(module.stat("damage", 0)) == 3
			and int(module.stat("range", 0)) == 145
			and int(module.stat("bulletsCount", 0)) == 2
			and int(module.stat("delay", 0)) == 90
			and int(module.stat("HP", 0)) == 17)
	_check("module hors du vaisseau", state.get_ship_modules().size() == 3)
	_check("deuxième fabrication", bool(state.craft_module(2, 2, 2).get("ok", false)))
	_check("cristaux épuisés après trois fabrications",
		bool(state.craft_module(1, 1, 1).get("ok", false))
		and state.crystals_r == 0 and state.crystals_g == 0 and state.crystals_b == 0)
	_check("trois modules fabriqués au stock", state.get_store_modules().size() == 5,
		str(state.get_store_modules().size()))
	# Type 50 hors catalogue 1..10 : CraftRoom.as n'a pas de plafond de niveau.
	var big := _state()
	big.engineers = 16
	big.crystals_r = 6
	big.crystals_g = 6
	big.crystals_b = 6
	var deep := big.craft_module(5, 5, 5)
	_check("niveau 13 accepté", bool(deep.get("ok", false))
		and int(deep.get("level", 0)) == 13, str(deep))
	var deep_module := big.get_module(str(deep.get("moduleId", "")))
	_check("module niveau 13 au stock", deep_module != null and deep_module.level == 13
		and int(deep_module.stat("range", 0)) == 220
		and int(deep_module.stat("HP", 0)) == 35)
	_remove_test_save()
	_check("sauvegarde du module fabriqué", big.save_to_file(TEST_SAVE), big.error)
	var loaded_state := ShipState.new(catalog)
	_check("relecture du module fabriqué", loaded_state.load_from_file(TEST_SAVE),
		loaded_state.error)
	var reloaded: ShipModule = loaded_state.get_module(str(deep.get("moduleId", "")))
	_check("niveau 13 relu", reloaded != null and reloaded.level == 13
		and int(reloaded.stat("range", 0)) == 220 and int(reloaded.stat("HP", 0)) == 35)
	_remove_test_save()
	# 40 cristaux : niveau 38, plafond réel de CraftRoom.as avec 40 ingénieurs.
	var huge := _state()
	huge.engineers = 40
	huge.crystals_r = 15
	huge.crystals_g = 15
	huge.crystals_b = 15
	var peak := huge.craft_module(14, 13, 13)
	_check("niveau 38 accepté", bool(peak.get("ok", false))
		and int(peak.get("level", 0)) == 38, str(peak))
	_check("cristaux restants du niveau 38", huge.crystals_r == 1
		and huge.crystals_g == 2 and huge.crystals_b == 2)
	_check("niveau 39 refusé par le catalogue", catalog.make_module(50, 39) == null)
	_check("sauvegarde du niveau 38", huge.save_to_file(TEST_SAVE), huge.error)
	var peak_state := ShipState.new(catalog)
	_check("relecture du niveau 38", peak_state.load_from_file(TEST_SAVE),
		peak_state.error)
	var peak_module: ShipModule = peak_state.get_module(str(peak.get("moduleId", "")))
	_check("niveau 38 relu", peak_module != null and peak_module.level == 38
		and int(peak_module.stat("range", 0)) == 420
		and int(peak_module.stat("HP", 0)) == 85
		and int(peak_module.stat("engineersUsed", 0)) == 40)
	_remove_test_save()
	_end()


func _test_shop_layout() -> void:
	_start("shop layout")
	var state := _state()
	state.crystals = 10000
	for type_id in [5, 10, 15, 20, 30]:
		for level in range(1, 11):
			if not ProgressRules.is_unlocked(state, type_id, level):
				state.unlocked_modules.append([type_id, level])
	var shop := ShopOverlay.new()
	shop.set_state(state)
	var header_canvas = LAYOUT_AUDIT.new("boutique")
	shop.draw_target = header_canvas
	shop._draw()
	shop.draw_target = null
	var counter_matches := 0
	for record in header_canvas.records:
		if str(record["text"]) != "10000":
			continue
		var rect: Rect2 = record["rect"]
		if rect.position.x >= 700.0 and rect.end.x <= 810.0 \
				and rect.position.y >= 10.0 and rect.end.y <= 36.0:
			counter_matches += 1
	_check("solde de cristaux dans le compteur en haut à droite",
		counter_matches == 1)
	_check("boutique défilable si nombreuses rangées", shop._max_scroll_row() > 0)
	_check("le dégradé signale la suite en haut de liste", shop._has_more_below())
	var first: Dictionary = shop.items[0]
	var first_position := shop._item_rect(0).get_center()
	var first_price := int(first["price"])
	var crystals_before := state.crystals
	var modules_before := state.modules.size()
	var store_before := state.get_store_modules().size()
	var owned_before := shop._inventory_modules().size()
	var inventory_is_store_only := owned_before == store_before and store_before < modules_before
	for value in shop._inventory_modules():
		var entry := value as ShipModule
		inventory_is_store_only = inventory_is_store_only \
			and entry != null and entry.location == "store"
	_check("cible de dépôt couvre le titre de l'inventaire",
		ShopOverlay.INVENTORY_RECT.has_point(Vector2(12, 22)))
	_check("inventaire aligné sur les modules du stock seulement",
		inventory_is_store_only)
	shop._begin_press(first_position)
	shop._end_press(first_position)
	_check("première carte sélectionnée", shop.selected_index == 0)
	_check("un clic sélectionne sans acheter",
		state.crystals == crystals_before and state.modules.size() == modules_before)
	shop._begin_press(first_position)
	shop._move_pointer(Vector2(650, 200), true)
	shop._end_press(Vector2(650, 200))
	_check("dépôt hors de l'inventaire sans achat",
		state.crystals == crystals_before and state.modules.size() == modules_before
		and shop.status.contains(DataStore.get_text("UI_SHOP_INVENTORY", "default").to_lower()))
	var inventory_target := ShopOverlay.INVENTORY_RECT.get_center()
	shop._begin_press(first_position)
	shop._move_pointer(inventory_target, true)
	_check("glissement de la carte actif", shop.drag_index == 0)
	shop._end_press(inventory_target)
	_check("achat par glissement : confirmation demandée",
		shop.confirm_open() and state.crystals == crystals_before
		and state.modules.size() == modules_before)
	_accept_shop(shop)
	_check("achat par glissement dans l'inventaire",
		state.crystals == crystals_before - first_price
		and state.modules.size() == modules_before + 1)
	_check("module ajouté à l'inventaire",
		state.get_store_modules().size() == store_before + 1)
	_check("inventaire du shop mis à jour",
		shop._inventory_modules().size() == owned_before + 1)
	var second_position := shop._item_rect(1).get_center()
	var crystals_after_drag := state.crystals
	var modules_after_drag := state.modules.size()
	shop._begin_press(second_position)
	shop._end_press(second_position)
	_check("un clic sélectionne la deuxième carte sans acheter",
		shop.selected_index == 1 and state.crystals == crystals_after_drag
		and state.modules.size() == modules_after_drag)
	shop._begin_press(second_position)
	shop._end_press(second_position)
	_check("un second clic ne remplace pas le glissement",
		shop.selected_index == 1 and state.crystals == crystals_after_drag
		and state.modules.size() == modules_after_drag)
	shop._scroll_by(999)
	_check("défilement borné", shop._scroll_row == shop._max_scroll_row())
	_check("le dégradé s'efface en bas de liste", not shop._has_more_below())
	var track_x := ShopOverlay.SCROLL_TRACK_RECT.position.x + 2.0
	var track_press := InputEventMouseButton.new()
	track_press.button_index = MOUSE_BUTTON_LEFT
	track_press.pressed = true
	track_press.position = Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.get_center().y)
	shop._gui_input(track_press)
	track_press.pressed = false
	shop._gui_input(track_press)
	_check("la piste de défilement ramène au milieu",
		shop._scroll_row > 0 and shop._scroll_row < shop._max_scroll_row())
	shop._begin_press(Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.position.y + 2.0))
	shop._move_pointer(Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.end.y - 2.0), true)
	shop._end_press(Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.end.y - 2.0))
	_check("le pouce de défilement atteint le bas",
		shop._scroll_row == shop._max_scroll_row())
	_check("première carte masquée", not shop._item_visible(first))
	var last_index := shop.items.size() - 1
	var last: Dictionary = shop.items[last_index]
	var last_rect := shop._item_rect(last_index)
	_check("dernière carte visible dans la fenêtre", shop._item_visible(last) \
		and last_rect.end.y <= ShopOverlay.SHOP_VIEW_RECT.end.y)
	shop._begin_press(last_rect.get_center())
	shop._end_press(last_rect.get_center())
	_check("dernière carte sélectionnable", shop.selected_index == last_index)
	shop._begin_press(ShopOverlay.PREVIOUS_RECT.get_center())
	shop._end_press(ShopOverlay.PREVIOUS_RECT.get_center())
	_check("retour vers la rangée précédente", shop._scroll_row == shop._max_scroll_row() - 1)
	var premium_index := -1
	for index in range(shop.items.size()):
		if bool(shop.items[index]["premium"]):
			premium_index = index
			break
	if premium_index >= 0:
		var premium_store := state.get_store_modules().size()
		_check("dépôt premium signalé",
			shop._drop_hint(premium_index) == DataStore.get_text("UI_SHOP_PREMIUM_UNAVAILABLE_SHORT", "default"))
		shop._purchase_item(premium_index)
		_check("module premium refusé dans la boutique",
			state.get_store_modules().size() == premium_store)
		shop._scroll_by(999)
		var premium_button := shop._buy_rect(premium_index).get_center()
		shop._begin_press(premium_button)
		shop._end_press(premium_button)
		_check("bouton PREMIUM refusé",
			state.get_store_modules().size() == premium_store
			and shop.status == DataStore.get_text("UI_SHOP_PREMIUM_NO_IAP", "default"))
	for _index in range(30):
		state.add_module(10, 1, "store")
	var all_store := state.get_store_modules()
	shop.set_state(state)
	var visible := shop._inventory_visible_modules()
	var inventory_scroll := shop._inventory_max_scroll_row()
	var expected_start := inventory_scroll * ShopOverlay.INVENTORY_COLUMNS
	var expected_visible := mini(
		ShopOverlay.INVENTORY_COLUMNS * ShopOverlay.INVENTORY_VISIBLE_ROWS,
		all_store.size() - expected_start)
	_check("inventaire plafonné aux modules récents",
		expected_visible > 0 and visible.size() == expected_visible
		and visible[0].id == all_store[expected_start].id
		and visible[visible.size() - 1].id == all_store[all_store.size() - 1].id)
	_check("inventaire défilable au-delà de 24 modules", inventory_scroll > 0)
	var arrow_down := InputEventMouseButton.new()
	arrow_down.button_index = MOUSE_BUTTON_LEFT
	arrow_down.pressed = true
	arrow_down.position = ShopOverlay.INVENTORY_PREV_RECT.get_center()
	shop._gui_input(arrow_down)
	arrow_down.pressed = false
	shop._gui_input(arrow_down)
	_check("la flèche précédente défile l'inventaire",
		shop._inventory_scroll_row == inventory_scroll - 1)
	arrow_down.pressed = true
	arrow_down.position = ShopOverlay.INVENTORY_NEXT_RECT.get_center()
	shop._gui_input(arrow_down)
	arrow_down.pressed = false
	shop._gui_input(arrow_down)
	_check("la flèche suivante défile l'inventaire",
		shop._inventory_scroll_row == inventory_scroll)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = ShopOverlay.INVENTORY_RECT.get_center()
	shop._gui_input(wheel)
	_check("la molette défile l'inventaire", shop._inventory_scroll_row == inventory_scroll - 1)
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	shop._gui_input(wheel)
	_check("la molette revient à la page récente", shop._inventory_scroll_row == inventory_scroll)
	var all_inventory := shop._inventory_modules()
	shop._scroll_inventory_by(-inventory_scroll)
	var first_page := shop._inventory_visible_modules()
	_check("les anciens modules restent accessibles par défilement",
		first_page.size() == ShopOverlay.INVENTORY_COLUMNS * ShopOverlay.INVENTORY_VISIBLE_ROWS
		and first_page[0].id == all_inventory[0].id)
	var oldest_hit := shop._inventory_module_at(shop._inventory_slot_center(0))
	_check("le hit-test suit la page d'inventaire",
		oldest_hit != null and oldest_hit.id == all_inventory[0].id)
	var oldest_before := state.modules.size()
	var oldest_crystals := state.crystals
	shop._begin_press(shop._inventory_slot_center(0))
	shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
	shop._end_press(ShopOverlay.TRASH_RECT.get_center())
	_check("vente : confirmation demandée avant revente",
		shop.confirm_open() and state.modules.size() == oldest_before)
	_accept_shop(shop)
	_check("vente d'un ancien module après défilement",
		state.modules.size() == oldest_before - 1 and state.crystals > oldest_crystals)
	# Défilement aligné sur les rangées même quand le total n'est pas un
	# multiple de 4 : la dernière page montre le module le plus récent.
	var odd := _state()
	while odd.get_store_modules().size() < 35 \
			or odd.get_store_modules().size() % ShopOverlay.INVENTORY_COLUMNS == 0:
		odd.add_module(10, 1, "store")
	var odd_shop := ShopOverlay.new()
	odd_shop.set_state(odd)
	var odd_all := odd_shop._inventory_modules()
	var odd_max := odd_shop._inventory_max_scroll_row()
	odd_shop._scroll_inventory_by(-odd_max)
	var odd_first := odd_shop._inventory_visible_modules()
	odd_shop._scroll_inventory_by(1)
	var odd_next := odd_shop._inventory_visible_modules()
	odd_shop._scroll_inventory_by(odd_max)
	var odd_last := odd_shop._inventory_visible_modules()
	_check("défilement d'inventaire aligné sur les rangées",
		odd_all.size() % ShopOverlay.INVENTORY_COLUMNS != 0
		and odd_first[0].id == odd_all[0].id
		and odd_next[0].id == odd_all[ShopOverlay.INVENTORY_COLUMNS].id
		and odd_last[0].id == odd_all[odd_max * ShopOverlay.INVENTORY_COLUMNS].id
		and odd_last[odd_last.size() - 1].id == odd_all[odd_all.size() - 1].id)
	# Les flèches de défilement de l'inventaire sont réellement dessinées
	# quand la grille dépasse les 24 cases visibles.
	var probe := InventoryDrawProbe.new()
	SHOP_SKIN.draw_inventory(probe, ShopOverlay.INVENTORY_RECT, odd_all,
		odd_shop._inventory_visible_modules(), false, -1, Vector2.ZERO, "", "", 0.0,
		null, "", odd_shop._inventory_scroll_row, odd_shop._inventory_max_scroll_row(),
		odd_shop._inventory_slot_rect, func(_canvas, _module, _center, _scale): pass,
		Vector2.ZERO, ShopOverlay.INVENTORY_PREV_RECT, ShopOverlay.INVENTORY_NEXT_RECT)
	var arrow_prev := false
	var arrow_next := false
	for rect in probe.rects:
		if rect == ShopOverlay.INVENTORY_PREV_RECT:
			arrow_prev = true
		elif rect == ShopOverlay.INVENTORY_NEXT_RECT:
			arrow_next = true
	_check("flèches d'inventaire dessinées quand il défile", arrow_prev and arrow_next)
	odd_shop.free()
	# L'aide d'inventaire reste dans la largeur du panneau pour tous les
	# modules du stock, niveaux et langues, même avec un nom long.
	var hint_probe := InventoryDrawProbe.new()
	var previous_language := Localizer.language
	var hint_overflow := ""
	var hint_count := 0
	for language in ["default", "fr", "ru"]:
		Localizer._apply(language, false)
		for type_id in catalog.type_order:
			for level in [1, 10]:
				var hint_module := catalog.make_module(int(type_id), level, "store")
				if hint_module == null:
					continue
				hint_probe.strings.clear()
				SHOP_SKIN.draw_inventory_hint(hint_probe, hint_module, "", "", null)
				for entry in hint_probe.strings:
					hint_count += 1
					var hint_text := str(entry["text"])
					var hint_width := float(entry["width"])
					var hint_size := int(entry["size"])
					var measured := HangarAssets.font().get_string_size(hint_text,
						HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size).x
					if measured > hint_width + 0.01:
						hint_overflow = "%s/%d/%s : %.1f > %.1f" % [
							language, int(type_id), hint_text, measured, hint_width]
	Localizer._apply(previous_language, false)
	_check("aide d'inventaire bornée pour tous les modules et langues",
		hint_count > 0 and hint_overflow.is_empty(), hint_overflow)
	# Dernier groupe à trois rangées : le bas de liste doit montrer la dernière
	# carte entière, prix et bouton compris.
	var deep := _state()
	for pair in [[36, 2], [36, 4], [36, 6], [36, 7], [36, 8], [36, 9]]:
		if not ProgressRules.is_unlocked(deep, int(pair[0]), int(pair[1])):
			deep.unlocked_modules.append(pair)
	var deep_shop := ShopOverlay.new()
	deep_shop.set_state(deep)
	deep_shop._scroll_by(999)
	var deep_last: Dictionary = deep_shop.items[deep_shop.items.size() - 1]
	var deep_index := int(deep_last["index"])
	var deep_button := deep_shop._buy_rect(deep_index)
	_check("dernière rangée atteignable en bas de liste",
		deep_shop._item_visible(deep_last)
		and deep_button.end.y <= ShopOverlay.SHOP_VIEW_RECT.end.y)
	deep_shop.free()
	var advanced := _state()
	ProgressRules.unlock_module(advanced, 25, 4)
	var advanced_shop := ShopOverlay.new()
	advanced_shop.set_state(advanced)
	var advanced_found := false
	for item in advanced_shop.items:
		if int(item["type"]) == 25 and int(item["level"]) == 4:
			advanced_found = true
	_check("grappin niveau 4 en vente", advanced_found)
	advanced_shop.free()
	shop.free()
	var poor := _state()
	poor.crystals = 0
	var poor_shop := ShopOverlay.new()
	poor_shop.set_state(poor)
	var poor_store := poor.get_store_modules().size()
	var poor_position := poor_shop._item_rect(0).get_center()
	_check("dépôt sans cristaux signalé",
		poor_shop._drop_hint(0) == DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS_SHORT", "default"))
	poor_shop._begin_press(poor_position)
	poor_shop._move_pointer(ShopOverlay.INVENTORY_RECT.get_center(), true)
	poor_shop._end_press(ShopOverlay.INVENTORY_RECT.get_center())
	_check("glissement refusé sans cristaux",
		poor.get_store_modules().size() == poor_store)
	var poor_button := poor_shop._buy_rect(0).get_center()
	poor_shop._begin_press(poor_button)
	poor_shop._end_press(poor_button)
	_check("bouton ACHETER sans cristaux refusé",
		poor.get_store_modules().size() == poor_store
		and poor_shop.status == DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS", "default") \
			% int(poor_shop.items[0]["price"]))
	poor_shop.free()
	# Mobile 20:9 : l'inventaire devient un panneau cadré à 12 px des bords de
	# la zone sûre, avec des cases agrandies ; la grille boutique et la rangée
	# information + VENDRE sont centrées entre ce panneau et la croix.
	var mobile_width := 1066.6667
	var mobile_bottom := SHOP_GEOMETRY.bottom_offset(mobile_width)
	var mobile_shop := ShopOverlay.new()
	mobile_shop.apply_stage_layout(Vector2(mobile_width, 480.0))
	var mobile_inventory := ShopOverlay.INVENTORY_RECT
	var mobile_slot := mobile_shop._inventory_slot_rect(0)
	var mobile_step := mobile_shop._inventory_slot_rect(1).position.x - mobile_slot.position.x
	# Mobile 16:9 ou grande encoche (< 968 px logiques) : panneau cadré compact
	# au-dessus de la rangée basse, même grille 4 × 6 de cases de 40 px.
	var compact_shop := ShopOverlay.new()
	compact_shop.framed_inventory = true
	compact_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var compact_inventory := ShopOverlay.INVENTORY_RECT
	var compact_slot := compact_shop._inventory_slot_rect(0)
	var compact_ok: bool = compact_inventory.is_equal_approx(SHOP_GEOMETRY.INVENTORY_COMPACT_RECT) \
		and compact_inventory.position.x >= 8.0 \
		and compact_inventory.position.y >= 8.0 \
		and compact_inventory.end.x <= App.STAGE_SIZE.x - 8.0 + 0.01 \
		and compact_inventory.end.y <= SHOP_GEOMETRY.MODULE_PANEL_RECT.position.y - 8.0 \
		and is_equal_approx(compact_slot.size.x, 40.0) \
		and is_equal_approx(compact_slot.position.x, 20.0) \
		and is_equal_approx(compact_slot.position.y, 54.0) \
		and compact_shop.inventory_panel_rect.size.x > 0.0 \
		and is_zero_approx(compact_shop.bottom_offset.x) \
		and is_zero_approx(compact_shop.shop_offset.x) \
		and is_equal_approx(compact_shop.card_size.x, 62.0) \
		and is_equal_approx(compact_shop.column_step, 95.0) \
		and compact_shop.columns == SHOP_GEOMETRY.COLUMNS \
		and is_equal_approx(compact_shop.grid_left, 269.0) \
		and is_equal_approx(ShopOverlay.SHOP_VIEW_RECT.size.x, 512.0) \
		and compact_shop.inventory_hint_pos.x > compact_inventory.position.x
	compact_shop.apply_stage_layout(Vector2(900.0, 480.0))
	var compact_extra_ok: bool = compact_shop.bottom_offset.x > 0.0 \
		and is_equal_approx(compact_shop.shop_offset.x, 40.0) \
		and compact_shop.columns == SHOP_GEOMETRY.COLUMNS \
		and is_equal_approx(compact_shop.grid_left, 309.0) \
		and is_equal_approx(ShopOverlay.SHOP_VIEW_RECT.position.x, 256.0) \
		and ShopOverlay.SHOP_VIEW_RECT.end.x < ShopOverlay.CLOSE_RECT.position.x \
		and ShopOverlay.TRASH_RECT.end.x < ShopOverlay.CLOSE_RECT.position.x \
		and compact_inventory.end.y < SHOP_GEOMETRY.MODULE_PANEL_RECT.position.y
	compact_shop.framed_inventory = false
	compact_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	compact_shop.free()
	# Rétablit l'état statique mobile pour les contrôles ci-dessous.
	mobile_shop.apply_stage_layout(Vector2(mobile_width, 480.0))
	_check("inventaire mobile cadré et détaché des bords",
		is_equal_approx(mobile_inventory.position.x, SHOP_GEOMETRY.SAFE_MARGIN)
		and is_equal_approx(mobile_inventory.position.y, SHOP_GEOMETRY.SAFE_MARGIN)
		and mobile_inventory.end.x > SHOP_GEOMETRY.inventory_rect().end.x
		and mobile_inventory.end.y <= 480.0 - SHOP_GEOMETRY.SAFE_MARGIN + 0.01
		and is_equal_approx(mobile_slot.size.x, 54.0)
		and is_equal_approx(mobile_step, 58.0)
		and is_equal_approx(mobile_slot.position.x, 26.0)
		and is_equal_approx(mobile_slot.position.y, 62.0)
		and compact_ok and compact_extra_ok,
		"inventaire %s, case %s, pas %.1f, compact %s" % [mobile_inventory,
			mobile_slot, mobile_step, compact_inventory])
	var mobile_view := ShopOverlay.SHOP_VIEW_RECT
	var mobile_row_left := SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + mobile_bottom
	var mobile_row_right := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
		+ SHOP_GEOMETRY.SELL_FRAME_WIDTH + mobile_bottom
	var mobile_row_width := mobile_row_right - mobile_row_left
	var mobile_card := mobile_shop.card_size
	var mobile_track := ShopOverlay.SCROLL_TRACK_RECT
	var mobile_cards_right := mobile_shop.grid_left \
		+ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1) * mobile_shop.column_step \
		+ mobile_card.x
	# Interactions en 20:9 large : achat au bouton, glissement vers
	# l'inventaire, vente par glissement et piste de défilement.
	var mobile_state := _state()
	mobile_state.crystals = 10000
	mobile_shop.set_state(mobile_state)
	# Six colonnes en large : les 7 articles premium tiennent sur 6 + 1 ;
	# un retour en 820 regroupe à 5 colonnes, puis le large revient à 6.
	var mobile_first_premium := mobile_shop._item_rect(4)
	var mobile_sixth_premium := mobile_shop._item_rect(9)
	var mobile_seventh_premium := mobile_shop._item_rect(10)
	var mobile_columns_ok: bool = mobile_shop.items.size() >= 11 \
		and is_equal_approx(mobile_sixth_premium.position.y,
			mobile_first_premium.position.y) \
		and is_equal_approx(mobile_sixth_premium.position.x,
			mobile_shop.grid_left + 5.0 * mobile_shop.column_step) \
		and mobile_sixth_premium.end.x \
			<= mobile_view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01 \
		and mobile_seventh_premium.position.y > mobile_first_premium.position.y
	mobile_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var mobile_switch_ok: bool = mobile_shop.columns == SHOP_GEOMETRY.COLUMNS \
		and mobile_shop._item_rect(9).position.y > mobile_shop._item_rect(4).position.y
	mobile_shop.apply_stage_layout(Vector2(mobile_width, 480.0))
	mobile_switch_ok = mobile_switch_ok \
		and mobile_shop.columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS \
		and is_equal_approx(mobile_shop._item_rect(9).position.y,
			mobile_shop._item_rect(4).position.y)
	var mobile_buy_point := mobile_shop._buy_rect(0).get_center()
	var mobile_modules_before := mobile_state.modules.size()
	var mobile_crystals_before := mobile_state.crystals
	var mobile_price := int(mobile_shop.items[0]["price"])
	mobile_shop._begin_press(mobile_buy_point)
	mobile_shop._end_press(mobile_buy_point)
	_accept_shop(mobile_shop)
	var mobile_buy_ok: bool = mobile_state.modules.size() == mobile_modules_before + 1 \
		and mobile_state.crystals == mobile_crystals_before - mobile_price \
		and is_equal_approx(mobile_shop._buy_rect(0).size.x, mobile_card.x)
	var mobile_drag_before := mobile_state.get_store_modules().size()
	var mobile_drag_start := mobile_shop._item_rect(0).get_center()
	var mobile_drag_target := ShopOverlay.INVENTORY_RECT.get_center()
	mobile_shop._begin_press(mobile_drag_start)
	mobile_shop._move_pointer(mobile_drag_target, true)
	mobile_shop._end_press(mobile_drag_target)
	_accept_shop(mobile_shop)
	var mobile_drag_ok: bool = mobile_state.get_store_modules().size() == mobile_drag_before + 1
	var mobile_sell_ok := false
	if not mobile_shop._inventory_visible_modules().is_empty():
		var mobile_total := mobile_state.modules.size()
		var mobile_slot_center := mobile_shop._inventory_slot_center(0)
		var mobile_trash_center := ShopOverlay.TRASH_RECT.get_center()
		mobile_shop._begin_press(mobile_slot_center)
		mobile_shop._move_pointer(mobile_trash_center, true)
		mobile_shop._end_press(mobile_trash_center)
		_accept_shop(mobile_shop)
		mobile_sell_ok = mobile_state.modules.size() == mobile_total - 1
	var mobile_track_point := Vector2(mobile_track.position.x + 2.0,
		mobile_track.get_center().y)
	var mobile_scroll_ok: bool = mobile_shop._scroll_track_hit_rect().has_point(mobile_track_point) \
		and mobile_shop._max_scroll_row() > 0 \
		and mobile_shop._scrollbar_press(mobile_track_point)
	mobile_shop._scroll_drag_active = false
	_check("boutique mobile centrée entre le panneau et la croix",
		is_equal_approx(mobile_view.position.x, mobile_row_left)
		and is_equal_approx(mobile_view.end.x, mobile_row_right)
		and is_equal_approx(mobile_view.size.x, mobile_row_width)
		and is_equal_approx(mobile_view.position.x - mobile_inventory.end.x,
			ShopOverlay.CLOSE_RECT.position.x - mobile_view.end.x)
		and is_equal_approx(mobile_shop.shop_offset.x,
			mobile_view.position.x - SHOP_GEOMETRY.shop_view_rect().position.x)
		and is_equal_approx(mobile_card.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
		and is_equal_approx(mobile_card.y, SHOP_GEOMETRY.card_size().y)
		and is_equal_approx(mobile_shop.grid_left, mobile_view.position.x)
		and mobile_shop.columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
		and is_equal_approx(mobile_shop.column_step,
			(mobile_row_width - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP
				- SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
				/ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1))
		and is_equal_approx(mobile_cards_right,
			mobile_view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP)
		and is_equal_approx(mobile_track.position.x,
			mobile_view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_OFFSET)
		and is_equal_approx(ShopOverlay.TRASH_RECT.position.x,
			SHOP_GEOMETRY.trash_rect().position.x + mobile_bottom)
		and is_equal_approx(mobile_shop.bottom_offset.x, mobile_bottom)
		and mobile_columns_ok and mobile_switch_ok
		and mobile_buy_ok and mobile_drag_ok and mobile_sell_ok and mobile_scroll_ok,
		"vue %s, cartes %s / pas %.2f / %d colonnes, 6e %s, VENDRE %s, bas %.2f, colonnes %s/%s, interactions %s/%s/%s/%s" % [
			mobile_view, mobile_card, mobile_shop.column_step, mobile_shop.columns,
			mobile_sixth_premium, ShopOverlay.TRASH_RECT, mobile_bottom,
			str(mobile_columns_ok), str(mobile_switch_ok), str(mobile_buy_ok),
			str(mobile_drag_ok), str(mobile_sell_ok), str(mobile_scroll_ok)])
	var notch_width := 986.6667
	var notch_panel := SHOP_GEOMETRY.wide_inventory_rect(notch_width)
	var notch_bottom := SHOP_GEOMETRY.bottom_offset(notch_width)
	_check("panneau d'information séparé du cadre VENDRE et de l'inventaire",
		SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
			<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + mobile_bottom
			> mobile_inventory.end.x
		and ShopOverlay.TRASH_RECT.position.x - mobile_bottom
			>= SHOP_GEOMETRY.trash_rect().position.x
		and SHOP_GEOMETRY.wide_inventory_slot(notch_width) < 54.0
		and SHOP_GEOMETRY.wide_inventory_slot(notch_width) >= SHOP_GEOMETRY.INVENTORY_SLOT
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + notch_bottom > notch_panel.end.x,
		"panneau %s, cadre %.1f, VENDRE %s, encoche %s / %.2f" % [
			SHOP_GEOMETRY.MODULE_PANEL_RECT,
			SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT,
			ShopOverlay.TRASH_RECT, notch_panel, notch_bottom])
	mobile_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	mobile_shop.free()
	_end()


func _test_shop_input() -> void:
	_start("shop input")
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_check("arbre de scène disponible", false)
		_end()
		return
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	host.visible = false
	tree.root.add_child(host)
	var state := _state()
	state.crystals = 10000
	var shop := ShopOverlay.new()
	shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(shop)
	shop.set_state(state)
	var start := shop._item_rect(0).get_center()
	var target := ShopOverlay.INVENTORY_RECT.get_center()
	var before := state.get_store_modules().size()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	shop._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = target
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	shop._gui_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = target
	shop._gui_input(release)
	_accept_shop(shop)
	_check("glissement souris via gui_input achète",
		state.get_store_modules().size() == before + 1)
	var after_mouse := state.get_store_modules().size()
	shop._begin_press(start)
	shop._move_pointer(target, true)
	_check("glissement actif avant sortie", shop.drag_index == 0)
	shop._notification(Control.NOTIFICATION_MOUSE_EXIT)
	_check("sortie de souris annule le glissement", shop.drag_index == -1
		and state.get_store_modules().size() == after_mouse)
	shop._begin_press(start)
	shop._move_pointer(target, true)
	shop._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("perte de focus annule le glissement", shop.drag_index == -1
		and state.get_store_modules().size() == after_mouse)
	var touch_state := _state()
	touch_state.crystals = 10000
	var touch_shop := ShopOverlay.new()
	touch_shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(touch_shop)
	touch_shop.set_state(touch_state)
	var touch_start := touch_shop._item_rect(0).get_center()
	var touch_before := touch_state.get_store_modules().size()
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = touch_start
	touch_shop._gui_input(down)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = target
	drag.relative = target - touch_start
	touch_shop._gui_input(drag)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = target
	touch_shop._gui_input(up)
	_accept_shop(touch_shop)
	_check("glissement tactile via gui_input achète",
		touch_state.get_store_modules().size() == touch_before + 1)
	var swipe_state := _state()
	swipe_state.crystals = 10000
	var swipe_shop := ShopOverlay.new()
	swipe_shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(swipe_shop)
	swipe_shop.set_state(swipe_state)
	var swipe_start := swipe_shop._item_rect(0).get_center()
	var swipe_before := swipe_state.get_store_modules().size()
	var swipe_down := InputEventScreenTouch.new()
	swipe_down.index = 0
	swipe_down.pressed = true
	swipe_down.position = swipe_start
	swipe_shop._gui_input(swipe_down)
	var swipe_drag := InputEventScreenDrag.new()
	swipe_drag.index = 0
	swipe_drag.position = swipe_start + Vector2(0, -70)
	swipe_drag.relative = Vector2(0, -70)
	swipe_shop._gui_input(swipe_drag)
	_check("glissement tactile vertical défile la boutique",
		swipe_shop._scroll_row > 0
		and swipe_state.get_store_modules().size() == swipe_before)
	var swipe_up := InputEventScreenTouch.new()
	swipe_up.index = 0
	swipe_up.pressed = false
	swipe_up.position = swipe_start + Vector2(0, -70)
	swipe_shop._gui_input(swipe_up)
	_check("le glissement tactile vertical n'achète pas",
		swipe_state.get_store_modules().size() == swipe_before)
	swipe_shop.free()
	_check("souris réactivée après le tactile", not touch_shop._touch_active)
	var touch_before_cancel := touch_state.get_store_modules().size()
	touch_shop._gui_input(down)
	touch_shop._gui_input(drag)
	touch_shop._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("perte de focus annule aussi le tactile",
		not touch_shop._touch_active and touch_shop.drag_index == -1
		and touch_state.get_store_modules().size() == touch_before_cancel)
	var mouse_after_touch := InputEventMouseButton.new()
	mouse_after_touch.button_index = MOUSE_BUTTON_LEFT
	mouse_after_touch.pressed = true
	mouse_after_touch.position = touch_shop._item_rect(1).get_center()
	touch_shop._gui_input(mouse_after_touch)
	_check("souris utilisable après annulation tactile",
		touch_shop.selected_index == 1)
	mouse_after_touch.pressed = false
	touch_shop._gui_input(mouse_after_touch)
	# Confirmation : annulation, clavier, écart de statistiques et éclats.
	var confirm_state := _state()
	confirm_state.crystals = 10000
	var confirm_shop := ShopOverlay.new()
	confirm_shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(confirm_shop)
	confirm_shop.set_state(confirm_state)
	var confirm_modules := confirm_state.modules.size()
	var confirm_crystals := confirm_state.crystals
	var confirm_point := confirm_shop._buy_rect(0).get_center()
	var confirm_price := int(confirm_shop.items[0]["price"])
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	_check("achat : confirmation ouverte avant débit",
		confirm_shop.confirm_open() and confirm_state.crystals == confirm_crystals
		and confirm_state.modules.size() == confirm_modules)
	_cancel_shop(confirm_shop)
	_check("achat : annulation sans débit",
		not confirm_shop.confirm_open() and confirm_state.crystals == confirm_crystals
		and confirm_state.modules.size() == confirm_modules)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_key(_shop_key(KEY_LEFT))
	_check("confirmation : la flèche bascule sur NON avec anneau visible",
		str(confirm_shop.get("_confirm_focus")) == "no"
		and bool(confirm_shop.get("_focus_visible")))
	confirm_shop._handle_key(_shop_key(KEY_ESCAPE))
	_check("confirmation : Échap annule", not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_key(_shop_key(KEY_ENTER))
	_check("confirmation : Entrée valide l'achat",
		not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules + 1
		and confirm_state.crystals == confirm_crystals - confirm_price)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_joypad_button(JOY_BUTTON_B)
	_check("confirmation : B annule à la manette",
		not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules + 1)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_joypad_button(JOY_BUTTON_A)
	_check("confirmation : A valide à la manette",
		not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules + 2
		and confirm_state.crystals == confirm_crystals - confirm_price * 2)
	_check("achat : éclat de réussite actif",
		float(confirm_shop.get("_success_timer")) > 0.0)
	confirm_shop.call("_process", 0.1)
	_check("achat : éclat décroît avec le temps",
		float(confirm_shop.get("_success_timer")) < ShopOverlay.SUCCESS_FX_DURATION)
	# Fiche boutique : écart coloré face au meilleur module du même type possédé.
	var compare_state := _state()
	var compare_high: ShipModule = compare_state.add_module(10, 2, "store")
	var compare_shop := ShopOverlay.new()
	compare_shop.set_state(compare_state)
	var compare_index := -1
	for index in range(compare_shop.items.size()):
		var candidate: Dictionary = compare_shop.items[index]
		if int(candidate["type"]) == 10 and int(candidate["level"]) == 1 \
				and not bool(candidate.get("premium", false)):
			compare_index = index
			break
	var reload_delta := ""
	if compare_high != null and compare_index >= 0:
		for pair in compare_shop._shop_values(compare_shop.items[compare_index]):
			if str(pair[0]) == DataStore.get_text("UI_SHOP_STAT_RELOAD", "default") \
					and pair.size() > 2:
				reload_delta = str(pair[2])
	_check("fiche boutique : écart de recharge face au niveau possédé",
		compare_high != null and reload_delta.begins_with("("), reload_delta)
	var same_state := _state()
	compare_shop.set_state(same_state)
	var same_index := -1
	for index in range(compare_shop.items.size()):
		var same_candidate: Dictionary = compare_shop.items[index]
		if int(same_candidate["type"]) == 10 and int(same_candidate["level"]) == 1 \
				and not bool(same_candidate.get("premium", false)):
			same_index = index
			break
	var same_has_delta := false
	if same_index >= 0:
		for pair in compare_shop._shop_values(compare_shop.items[same_index]):
			if pair.size() > 2:
				same_has_delta = true
	_check("fiche boutique : aucun écart quand le niveau possédé est identique",
		same_index >= 0 and not same_has_delta)
	compare_shop.free()
	confirm_shop.free()
	tree.root.remove_child(host)
	host.free()
	_end()


func _test_shop_sell() -> void:
	_start("shop sell")
	var state := _state()
	state.crystals = 100
	var shop := ShopOverlay.new()
	shop.set_state(state)
	var visible := shop._inventory_visible_modules()
	if visible.is_empty():
		_check("module à vendre disponible", false)
		shop.free()
		_end()
		return
	var module: ShipModule = visible[0]
	var refund := ProgressRules.sell_price(module.price)
	var total_before := state.modules.size()
	var crystals_before := state.crystals
	var start := shop._inventory_slot_center(0)
	var target := ShopOverlay.TRASH_RECT.get_center()
	shop._begin_press(start)
	shop._end_press(start)
	_check("un clic dans l'inventaire ne vend pas",
		state.modules.size() == total_before and state.crystals == crystals_before)
	shop._begin_press(start)
	_check("module d'inventaire décrit pour la vente",
		shop._focus_inventory_module() == module)
	_check("revente annoncée dès la sélection",
		int(shop.trash_preview().get("refund", -1)) == refund)
	shop._end_press(start)
	shop._begin_press(start)
	shop._move_pointer(Vector2(300, 120), true)
	shop._end_press(Vector2(300, 120))
	_check("un dépôt hors de l'encart ne vend pas",
		state.modules.size() == total_before and state.crystals == crystals_before
		and shop.status == DataStore.get_text("UI_SHOP_DROP_IN_SELL", "default"))
	shop._begin_press(start)
	shop._move_pointer(target, true)
	_check("glissement d'un module possédé actif",
		shop._inventory_drag_id == module.id)
	shop._end_press(target)
	_check("vente : confirmation demandée avant débit",
		shop.confirm_open() and state.modules.size() == total_before)
	_cancel_shop(shop)
	_check("vente : annulation sans débit ni gain",
		not shop.confirm_open() and state.modules.size() == total_before
		and state.crystals == crystals_before)
	shop._begin_press(start)
	shop._move_pointer(target, true)
	shop._end_press(target)
	_accept_shop(shop)
	_check("vente par glissement dans l'encart",
		state.modules.size() == total_before - 1
		and state.crystals == crystals_before + refund)
	_check("statut de revente affiché",
		shop.status == DataStore.get_text("UI_SHOP_SOLD", "default") % refund)
	var vital: ShipModule = state.get_ship_modules()[0]
	var vital_preview := shop._sell_preview(vital.id)
	_check("module vital non vendable",
		not bool(vital_preview.get("ok", true))
		and str(vital_preview.get("code", "")) in ["no_cabin", "no_fuel", "no_capacity"])
	var localized_validation := DataStore.validation_reason({"code": "no_cabin"}) \
		== DataStore.get_text("UI_SHOP_ERR_NO_CABIN", "default") \
		and DataStore.validation_reason({"code": "no_fuel"}) \
		== DataStore.get_text("UI_SHOP_ERR_NO_FUEL", "default") \
		and DataStore.validation_reason({"code": "no_capacity"}) \
		== DataStore.get_text("UI_SHOP_ERR_NO_CAPACITY", "default") \
		and DataStore.validation_reason({"code": "inconnu"}) \
		== DataStore.get_text("UI_SHOP_ERR_INVALID_SHIP", "default")
	_check("validation vaisseau : raisons localisées par code", localized_validation)
	shop._inventory_selected_id = vital.id
	shop.selected_index = -1
	var vital_hint := shop._inventory_hint(vital)
	_check("module vital : pas d'invitation à vendre",
		vital_hint == str(vital_preview.get("reason", "")), vital_hint)
	_check("module équipé : aperçu de vente absent de la boutique",
		shop.trash_preview().is_empty())
	shop._inventory_selected_id = ""
	shop.free()
	var target_state := _state()
	target_state.crystals = 10000
	var target_shop := ShopOverlay.new()
	target_shop.set_state(target_state)
	var target_before := target_state.get_store_modules().size()
	var target_start := target_shop._item_rect(0).get_center()
	target_shop._begin_press(target_start)
	target_shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
	target_shop._end_press(ShopOverlay.TRASH_RECT.get_center())
	_check("une carte de boutique déposée sur VENDRE n'achète pas",
		target_state.get_store_modules().size() == target_before
		and target_shop.status == DataStore.get_text("UI_SHOP_DROP_IN_INVENTORY", "default"))
	target_shop.free()
	var click_state := _state()
	click_state.crystals = 10000
	var click_shop := ShopOverlay.new()
	click_shop.set_state(click_state)
	var click_modules := click_state.modules.size()
	var click_crystals := click_state.crystals
	var click_price := int(click_shop.items[0]["price"])
	var click_point := click_shop._buy_rect(0).get_center()
	click_shop._begin_press(click_point)
	click_shop._end_press(click_point)
	_check("bouton ACHETER : confirmation avant achat",
		click_shop.confirm_open() and click_state.modules.size() == click_modules)
	_accept_shop(click_shop)
	_check("bouton ACHETER : achat au relâchement",
		click_state.modules.size() == click_modules + 1
		and click_state.crystals == click_crystals - click_price)
	var click_modules_after := click_state.modules.size()
	click_shop._begin_press(click_shop._buy_rect(0).get_center())
	click_shop._move_pointer(Vector2(600, 200), true)
	click_shop._end_press(Vector2(600, 200))
	_check("un glissement depuis ACHETER n'achète pas",
		click_state.modules.size() == click_modules_after)
	click_shop.free()
	var premium_state := _state()
	var premium_shop := ShopOverlay.new()
	premium_shop.set_state(premium_state)
	var premium_item: Dictionary = {}
	for item in premium_shop.items:
		if bool(item["premium"]):
			premium_item = item
			break
	var premium_module: ShipModule = premium_state.add_module(
		int(premium_item.get("type", -1)), int(premium_item.get("level", 1)), "store")
	_check("module premium de test ajouté", premium_module != null)
	if premium_module != null:
		premium_shop.set_state(premium_state)
		var premium_visible := premium_shop._inventory_visible_modules()
		var premium_slot := -1
		for index in range(premium_visible.size()):
			if premium_visible[index].id == premium_module.id:
				premium_slot = index
				break
		var premium_before := premium_state.modules.size()
		if premium_slot >= 0:
			premium_shop._begin_press(premium_shop._inventory_slot_center(premium_slot))
			premium_shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
			premium_shop._end_press(ShopOverlay.TRASH_RECT.get_center())
		_check("module premium non vendable",
			premium_state.modules.size() == premium_before
			and premium_shop.status == DataStore.get_text("UI_SHOP_ERR_PREMIUM", "default"))
	premium_shop.free()
	var equipped_state := _state()
	var equipped_shop := ShopOverlay.new()
	var equipped_module: ShipModule = null
	for cell in [Vector2i(3, 3), Vector2i(4, 1), Vector2i(3, 2), Vector2i(5, 2)]:
		equipped_module = equipped_state.add_module(10, 1, "ship", cell)
		if equipped_module != null:
			break
	_check("module équipé de test ajouté", equipped_module != null)
	if equipped_module != null:
		equipped_shop.set_state(equipped_state)
		var equipped_visible := equipped_shop._inventory_visible_modules()
		var equipped_slot := -1
		var equipped_store_only: bool = equipped_visible.size() \
			== equipped_state.get_store_modules().size()
		for index in range(equipped_visible.size()):
			var visible_module := equipped_visible[index] as ShipModule
			equipped_store_only = equipped_store_only \
				and visible_module != null and visible_module.location == "store"
			if visible_module != null and visible_module.id == equipped_module.id:
				equipped_slot = index
		var equipped_before := equipped_state.modules.size()
		_check("module équipé absent de l'inventaire de la boutique",
			equipped_slot == -1 and equipped_store_only
			and equipped_state.modules.size() == equipped_before
			and equipped_state.get_module(equipped_module.id) == equipped_module
			and equipped_state.sell_preview(equipped_module.id).get("ok", false))
	equipped_shop.free()
	var touch_state := _state()
	var touch_shop := ShopOverlay.new()
	touch_shop.set_state(touch_state)
	var touch_module: ShipModule = touch_shop._inventory_visible_modules()[0]
	var touch_before := touch_state.modules.size()
	var touch_start := touch_shop._inventory_slot_center(0)
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = touch_start
	touch_shop._gui_input(touch_down)
	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 0
	touch_drag.position = ShopOverlay.TRASH_RECT.get_center()
	touch_drag.relative = touch_drag.position - touch_start
	touch_shop._gui_input(touch_drag)
	_check("glissement tactile vers VENDRE actif",
		touch_shop._inventory_drag_id == touch_module.id)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = ShopOverlay.TRASH_RECT.get_center()
	touch_shop._gui_input(touch_up)
	_accept_shop(touch_shop)
	_check("vente tactile dans l'encart", touch_state.modules.size() == touch_before - 1)
	touch_shop.free()
	# Inventaire vide : seuls les modules du vaisseau existent, aucun n'est
	# affiché, l'aide invite à acheter et le dépôt d'une carte fonctionne.
	var empty_state := _state()
	for stored_value in empty_state.get_store_modules():
		empty_state.sell_module((stored_value as ShipModule).id)
	empty_state.crystals = 10000
	var empty_shop := ShopOverlay.new()
	empty_shop.set_state(empty_state)
	var empty_hint_probe := InventoryDrawProbe.new()
	SHOP_SKIN.draw_inventory_hint(empty_hint_probe, null, "", "", empty_state)
	var empty_hint_found := false
	for entry in empty_hint_probe.strings:
		if str((entry as Dictionary).get("text", "")) \
				== DataStore.get_text("UI_SHOP_BUY_OR_DRAG", "default"):
			empty_hint_found = true
	var ship_module: ShipModule = empty_state.get_ship_modules()[0]
	empty_shop._inventory_selected_id = ship_module.id
	_check("inventaire vide : aucun module du vaisseau affiché ni sélectionnable",
		empty_state.get_store_modules().is_empty()
		and empty_state.get_ship_modules().size() == 3
		and empty_shop._inventory_modules().is_empty()
		and empty_shop._inventory_visible_modules().is_empty()
		and empty_shop._inventory_max_scroll_row() == 0
		and empty_hint_found
		and empty_shop._focus_inventory_module() == null
		and empty_shop.trash_preview().is_empty())
	var empty_item_index := -1
	for index in range(empty_shop.items.size()):
		var candidate: Dictionary = empty_shop.items[index]
		if empty_shop._item_visible(candidate) \
				and not bool(candidate.get("premium", false)) \
				and empty_state.crystals >= int(candidate.get("price", 0)):
			empty_item_index = index
			break
	var empty_crystals := empty_state.crystals
	var empty_bought := false
	if empty_item_index >= 0:
		var empty_start := empty_shop._item_rect(empty_item_index).get_center()
		var empty_target := ShopOverlay.INVENTORY_RECT.get_center()
		empty_shop._begin_press(empty_start)
		empty_shop._move_pointer(empty_target, true)
		empty_shop._end_press(empty_target)
		_accept_shop(empty_shop)
		var empty_store := empty_state.get_store_modules()
		var empty_visible := empty_shop._inventory_visible_modules()
		empty_bought = empty_store.size() == 1 and empty_visible.size() == 1 \
			and empty_visible[0].id == (empty_store[0] as ShipModule).id \
			and empty_visible[0].location == "store" \
			and empty_state.crystals < empty_crystals
	_check("achat par glissement dans un inventaire vide", empty_bought)
	empty_shop.free()
	_end()


func _test_shop_scene_input() -> void:
	_start("shop scene input")
	UxState.reset_memory()
	var tree := Engine.get_main_loop() as SceneTree
	var packed := load("res://scenes/shop.tscn") as PackedScene
	if tree == null or packed == null:
		_check("scène boutique disponible", false)
		_end()
		return
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	var old_window_size := tree.root.size
	tree.root.size = Vector2i(App.STAGE_SIZE)
	var parent: Node = tree.current_scene if tree.current_scene != null \
		else (tree.root.get_child(0) if tree.root.get_child_count() > 0 else tree.root)
	parent.add_child(host)
	var screen := packed.instantiate() as Control
	host.add_child(screen)
	if screen.get("overlay") == null:
		## `_ready` peut être différé d'une frame hors d'une scène principale :
		## construire explicitement le décor et la couche interactive.
		screen.call("_build")
		screen.call("_layout_stage")
	parent.move_child(host, parent.get_child_count() - 1)
	var state := _state()
	state.crystals = 10000
	screen.call("setup", {"renderMode": true, "state": state})
	# Le glissement réel doit aussi mémoriser le module acheté comme vu.
	screen.set("_render_mode", false)
	screen.set("_save_path", "user://step10_shop_test.json")
	var overlay := screen.get("overlay") as ShopOverlay
	var stage := screen.get("_stage") as Control
	if overlay == null or stage == null:
		_check("overlay boutique disponible", false)
		parent.remove_child(host)
		host.free()
		tree.root.size = old_window_size
		_end()
		return
	_check("scène boutique à l'échelle 1", stage.scale.is_equal_approx(Vector2.ONE)
		and stage.position.is_equal_approx(Vector2.ZERO))
	# La scène écrase `Data/ui/shop.json` via `sync_shop_layout` : un nœud
	# déplacé à la main ne doit pas pouvoir désaligner les zones cliquables.
	var layout := screen.get_node_or_null("shopLayout")
	var expected_rects := {
		"CLOSE_RECT": SHOP_GEOMETRY.close_rect(),
		"SHOP_VIEW_RECT": SHOP_GEOMETRY.shop_view_rect(),
		"PREVIOUS_RECT": SHOP_GEOMETRY.previous_rect(),
		"NEXT_RECT": SHOP_GEOMETRY.next_rect(),
		"SCROLL_TRACK_RECT": SHOP_GEOMETRY.scroll_track_rect(),
		"INVENTORY_RECT": SHOP_GEOMETRY.inventory_rect(),
		"INVENTORY_PREV_RECT": SHOP_GEOMETRY.inventory_prev_rect(),
		"INVENTORY_NEXT_RECT": SHOP_GEOMETRY.inventory_next_rect(),
		"TRASH_RECT": SHOP_GEOMETRY.trash_rect(),
		"CARD_SIZE": Rect2(SHOP_GEOMETRY.card_size(), SHOP_GEOMETRY.card_size()),
	}
	var scene_mismatches: Array = []
	var matched_rects := 0
	if layout != null:
		for child in layout.get_children():
			var control := child as Control
			if control == null:
				continue
			var key := String(control.name)
			if not expected_rects.has(key):
				continue
			matched_rects += 1
			var actual := Rect2(control.position, control.size)
			if not actual.is_equal_approx(expected_rects[key]):
				scene_mismatches.append("%s=%s" % [key, actual])
	_check("rectangles de shopLayout alignés sur Data/ui/shop.json",
		layout != null and matched_rects == expected_rects.size()
		and scene_mismatches.is_empty(), ", ".join(scene_mismatches))
	var last_slot_rect := overlay._inventory_slot_rect(
		SHOP_GEOMETRY.INVENTORY_COLUMNS * SHOP_GEOMETRY.INVENTORY_VISIBLE_ROWS - 1)
	_check("flèches d'inventaire sous la dernière rangée dans la scène",
		overlay.INVENTORY_PREV_RECT.position.y >= last_slot_rect.end.y
		and overlay.INVENTORY_NEXT_RECT.position.y >= last_slot_rect.end.y
		and overlay.INVENTORY_PREV_RECT.end.y < SHOP_GEOMETRY.inventory_rect().end.y,
		"flèches %s / %s, dernière case %s" % [overlay.INVENTORY_PREV_RECT,
			overlay.INVENTORY_NEXT_RECT, last_slot_rect])
	var start := overlay._item_rect(0).get_center()
	var target := ShopOverlay.INVENTORY_RECT.get_center()
	var before := state.get_store_modules().size()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	tree.root.push_input(press, true)
	_check("pression transmise à la boutique", overlay.selected_index == 0)
	var motion := InputEventMouseMotion.new()
	motion.position = target
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	tree.root.push_input(motion, true)
	_check("glissement transmis à la boutique", overlay.drag_index == 0)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = target
	tree.root.push_input(release, true)
	_check("glissement réel : confirmation demandée",
		overlay.confirm_open() and state.get_store_modules().size() == before)
	var confirm_yes: Vector2 = overlay.confirm_yes_rect().get_center()
	var confirm_press := InputEventMouseButton.new()
	confirm_press.button_index = MOUSE_BUTTON_LEFT
	confirm_press.pressed = true
	confirm_press.position = confirm_yes
	tree.root.push_input(confirm_press, true)
	var confirm_release := InputEventMouseButton.new()
	confirm_release.button_index = MOUSE_BUTTON_LEFT
	confirm_release.pressed = false
	confirm_release.position = confirm_yes
	tree.root.push_input(confirm_release, true)
	_check("glissement réel dans ShopScreen achète",
		state.get_store_modules().size() == before + 1)
	var bought: ShipModule = state.get_store_modules()[state.get_store_modules().size() - 1]
	var inventory := overlay._inventory_modules()
	var bought_slot := inventory.find(bought)
	_check("module acheté visible dans l'inventaire de la scène",
		bought_slot >= 0 and UxState.is_shop_seen(bought.type_id, bought.level))
	if bought_slot >= 0:
		var crystals_after_buy := state.crystals
		var sell_start := overlay._inventory_slot_center(bought_slot)
		var sell_target := ShopOverlay.TRASH_RECT.get_center()
		var sell_press := InputEventMouseButton.new()
		sell_press.button_index = MOUSE_BUTTON_LEFT
		sell_press.pressed = true
		sell_press.position = sell_start
		tree.root.push_input(sell_press, true)
		var sell_motion := InputEventMouseMotion.new()
		sell_motion.position = sell_target
		sell_motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		tree.root.push_input(sell_motion, true)
		var sell_release := InputEventMouseButton.new()
		sell_release.button_index = MOUSE_BUTTON_LEFT
		sell_release.pressed = false
		sell_release.position = sell_target
		tree.root.push_input(sell_release, true)
		_check("vente réelle : confirmation demandée",
			overlay.confirm_open() and state.get_store_modules().size() == before + 1)
		var sell_confirm_yes: Vector2 = overlay.confirm_yes_rect().get_center()
		sell_press.position = sell_confirm_yes
		tree.root.push_input(sell_press, true)
		sell_release.position = sell_confirm_yes
		tree.root.push_input(sell_release, true)
		_check("glissement réel dans ShopScreen vend",
			state.get_store_modules().size() == before
			and state.crystals > crystals_after_buy)
	parent.remove_child(host)
	host.free()
	tree.root.size = old_window_size
	if FileAccess.file_exists("user://step10_shop_test.json"):
		DirAccess.remove_absolute(App.absolute_path("user://step10_shop_test.json"))
	_end()


func _test_resources_and_containers() -> void:
	_start("resources")
	var state := _state()
	state.current_level = Vector2i(9, 0)
	state.complete_level(9, 0)
	state.apply_collected_resources(["res_R", "res_G", "res_B", "res_cont", "res_aust", "res_enginer", "res_C"])
	_check("cristal R", state.crystals_r == 2)
	_check("cristal G", state.crystals_g == 2)
	_check("cristal B", state.crystals_b == 2)
	_check("conteneur module", state.containers.has(4))
	_check("conteneur pilote", state.containers.has(-20))
	_check("conteneur ingénieur", state.containers.has(-30))
	_check("res_C ignoré comme dans Resource.as", state.containers.size() == 3)
	_check("SAVE20 n'est pas validé au premier sauvetage",
		not bool(state.achievements.get("SAVE20", false)) \
		and state.achievement_progress("SAVE20") == 2)
	var build_state := _state()
	build_state.port_size = 44
	build_state.containers = [-20]
	var build_open := build_state.open_container()
	_check("achievement BUILD45", bool(build_open.get("ok", false)) \
		and build_state.port_size == 45 \
		and bool(build_state.achievements.get("BUILD45", false)))
	var pilot := state.open_container()
	# Le premier conteneur est le module de niveau 4, pas le pilote.
	_check("premier conteneur ouvert", bool(pilot.get("ok", false)), str(pilot))
	_check("conteneur consommé", state.containers.size() == 2)
	var state2 := _state()
	state2.containers = [-20, -30]
	state2.open_container()
	_check("pilote étend le port", state2.port_size == 14)
	state2.open_container()
	_check("ingénieur ajouté", state2.engineers == 4)
	_check("port borné à 45", _port_limit())
	_end()


func _port_limit() -> bool:
	var state := _state()
	state.port_size = 45
	state.containers = [-20]
	var result := state.open_container()
	return not bool(result.get("ok", false)) and state.port_size == 45


func _test_achievements() -> void:
	_start("achievements")
	var state := _state()
	_check("trophées vides au départ", state.achievements.is_empty()
		and state.achievement_counts.is_empty())
	var saved := 0
	for _index in range(9):
		state.apply_collected_resources(["res_aust"])
		if bool(state.achievements.get("SAVE20", false)):
			saved += 1
	_check("SAVE20 verrouillé à 9", saved == 0 and state.achievement_progress("SAVE20") == 9)
	state.apply_collected_resources(["res_enginer"])
	_check("SAVE20 validé au dixième sauvetage", bool(state.achievements.get("SAVE20", false))
		and state.achievement_progress("SAVE20") == 10)
	_check("compteur figé après validation", not state.give_achievement("SAVE20")
		and state.achievement_progress("SAVE20") == 10)
	var boss_state := _state()
	_check("KILL3BOSS 1/3", not boss_state.give_achievement("KILL3BOSS")
		and boss_state.achievement_progress("KILL3BOSS") == 1)
	_check("KILL3BOSS 2/3", not boss_state.give_achievement("KILL3BOSS"))
	_check("KILL3BOSS validé à 3", boss_state.give_achievement("KILL3BOSS")
		and bool(boss_state.achievements.get("KILL3BOSS", false)))
	_check("WINNER immédiat", _state().give_achievement("WINNER"))
	_check("cible inconnue à 1", _state().achievement_target("TEST") == 1)
	_end()


func _test_unlock_rules() -> void:
	_start("unlocks")
	var state := _state()
	_check("déblocage exact", not ProgressRules.unlock_module(state, 10, 1))
	_check("nouveau niveau ajouté", ProgressRules.unlock_module(state, 10, 2))
	_check("niveau 2 présent", ProgressRules.is_unlocked(state, 10, 2))
	_check("ancien niveau conservé", ProgressRules.is_unlocked(state, 10, 1))
	_check("trou remplacé", ProgressRules.unlock_module(state, 10, 4))
	_check("niveau 2 remplacé par 4", not ProgressRules.is_unlocked(state, 10, 2) \
		and ProgressRules.is_unlocked(state, 10, 4))
	_check("PLASMA indépendant", ProgressRules.unlock_module(state, 36, 7))
	_check("PLASMA 7 et 10", ProgressRules.is_unlocked(state, 36, 7) \
		and ProgressRules.is_unlocked(state, 36, 10))
	_check("max débloqué", ProgressRules.max_unlocked(state, 10) == 4)
	_end()


func _test_save_roundtrip() -> void:
	_start("save")
	_remove_test_save()
	var state := _state()
	ProgressRules.unlock_module(state, 10, 2)
	state.crystals = 1234
	state.crystals_r = 7
	state.crystals_g = 8
	state.crystals_b = 9
	state.engineers = 6
	state.port_size = 21
	state.complete_level(0, 0)
	state.complete_level(1, -1)
	state.max_completed_level = 1
	state.current_level = Vector2i(1, -1)
	state.tries = 5
	state.score = 9001
	state.containers = [4, -20, -30]
	state.achievements["TEST"] = true
	state.give_achievement("KILL3BOSS", 2)
	var bought := state.buy_module(10, 2)
	_check("achat de sauvegarde", bool(bought.get("ok", false)))
	state.crystals = 1234
	_check("écriture atomique", state.save_to_file(TEST_SAVE), state.error)
	_check("fichier créé", FileAccess.file_exists(TEST_SAVE))
	var loaded := ShipState.new(catalog)
	_check("relecture", loaded.load_from_file(TEST_SAVE), loaded.error)
	_check("cristaux conservés", loaded.crystals == 1234)
	_check("historique économique conservé",
		loaded.economy_seq == state.economy_seq
		and JSON.stringify(loaded.economy_history) == JSON.stringify(state.economy_history)
		and loaded.economy_history.size() == 1
		and str(loaded.economy_history[0].get("kind", "")) == "buy")
	_check("R/G/B conservés", loaded.crystals_r == 7 and loaded.crystals_g == 8 and loaded.crystals_b == 9)
	_check("ingénieurs conservés", loaded.engineers == 6)
	_check("port conservé", loaded.port_size == 21)
	_check("niveaux conservés", loaded.is_level_completed(0, 0) and loaded.is_level_completed(1, -1))
	_check("niveau courant conservé", loaded.current_level == Vector2i(1, -1))
	_check("maxCompleted conservé", loaded.max_completed_level == 1)
	_check("compteurs conservés", loaded.tries == 5 and loaded.score == 9001)
	_check("conteneurs conservés", loaded.containers == [4, -20, -30])
	_check("compteur de trophée conservé", loaded.achievement_progress("KILL3BOSS") == 2)
	_check("trophée booléen conservé", bool(loaded.achievements.get("TEST", false)))
	_check("déblocages conservés", ProgressRules.is_unlocked(loaded, 10, 2))
	_check("modules conservés", loaded.modules.size() == state.modules.size())
	_check("aucun doublon", loaded.get_store_modules().size() == state.get_store_modules().size())
	_check("pas de fichier temporaire", not FileAccess.file_exists(TEST_SAVE + ".tmp"))
	# Deuxième écriture : le profil 1234 devient le secours .bak.
	state.crystals = 555
	_check("deuxième sauvegarde", state.save_to_file(TEST_SAVE), state.error)
	_check("secours .bak créé", FileAccess.file_exists(TEST_SAVE + ".bak"))
	var corrupted := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	if corrupted != null:
		corrupted.store_string("{tronqué")
		corrupted.close()
	var recovered := ShipState.new(catalog)
	_check("secours .bak relu", recovered.load_from_file(TEST_SAVE), recovered.error)
	_check("cristaux du secours", recovered.crystals == 1234)
	var repaired_text := ""
	var repaired_file := FileAccess.open(TEST_SAVE, FileAccess.READ)
	if repaired_file != null:
		repaired_text = repaired_file.get_as_text()
		repaired_file.close()
	var repaired_json: Variant = JSON.parse_string(repaired_text)
	_check("principal réparé après .bak", typeof(repaired_json) == TYPE_DICTIONARY)
	_check("secours conservé après réparation", FileAccess.file_exists(TEST_SAVE + ".bak"))
	_remove_test_save()
	_end()


func _test_save_validation() -> void:
	_start("save-validation")
	_remove_test_save()
	var invalid := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	if invalid != null:
		invalid.store_string("{ceci n'est pas du JSON")
		invalid.close()
	var state := _state()
	_check("JSON invalide refusé", not state.load_from_file(TEST_SAVE))
	_check("état non écrasé", state.is_valid() and state.modules.size() == 5)
	var before := JSON.stringify(state.to_dict())
	var partial := state.to_dict()
	(partial["modules"] as Array).append({
		"id": "m999", "type": 999, "level": 1, "location": "store",
		"cell": [-1, -1], "rotation": 0, "crafted": {},
	})
	_check("module invalide refusé", not state.from_dict(partial))
	_check("échec transactionnel sans profil partiel",
		JSON.stringify(state.to_dict()) == before and state.is_valid()
		and state.modules.size() == 5)
	var bad_cell := state.to_dict()
	var first_module: Dictionary = (bad_cell["modules"] as Array)[0]
	first_module["cell"] = "invalide"
	_check("coordonnées invalides refusées", not state.from_dict(bad_cell))
	_check("profil toujours intact après coordonnées invalides",
		state.is_valid() and state.modules.size() == 5)
	var completed := _state()
	completed.complete_level(2, 0)
	completed.complete_level(5, -1)
	var forged: Dictionary = completed.to_dict()
	forged["maxCompleted"] = 127
	forged["maxCompletedLevelNum"] = 127
	var forged_state := ShipState.new(catalog)
	_check("maxCompleted forgé ignoré au chargement",
		forged_state.from_dict(forged) and forged_state.max_completed_level == 5
		and forged_state.is_level_completed(5, -1)
		and not forged_state.is_level_completed(6, -1),
		"max=%d" % forged_state.max_completed_level)
	var fake_only: Dictionary = _state().to_dict()
	fake_only["maxCompleted"] = 127
	fake_only["maxCompletedLevelNum"] = 127
	fake_only["completed"] = {"x": -1, "y": 0}
	fake_only["levels"] = {}
	var fake_state := ShipState.new(catalog)
	_check("maxCompleted seul ne débloque aucun niveau",
		fake_state.from_dict(fake_only) and fake_state.max_completed_level == 0
		and not fake_state.is_level_completed(0, 0),
		"max=%d" % fake_state.max_completed_level)
	_remove_test_save()
	_end()


class InventoryDrawProbe:
	var rects: Array = []
	var strings: Array = []

	func draw_rect(rect: Rect2, _color: Color, _filled: bool = true,
			_width: float = -1.0) -> void:
		rects.append(rect)

	func draw_line(_from: Vector2, _to: Vector2, _color: Color,
			_width: float = -1.0) -> void:
		pass

	func draw_circle(_position: Vector2, _radius: float, _color: Color) -> void:
		pass

	func draw_string(_font: Font, _pos: Vector2, text: String,
			_alignment: int = 0, width: float = -1.0, size: int = 16,
			_color: Color = Color.WHITE) -> void:
		strings.append({"text": text, "width": width, "size": size})


func _remove_test_save() -> void:
	var absolute := App.absolute_path(TEST_SAVE)
	for suffix in ["", ".tmp", ".prev", ".bak"]:
		if FileAccess.file_exists(absolute + suffix):
			DirAccess.remove_absolute(absolute + suffix)


func _report() -> Dictionary:
	return {
		"ok": failures.is_empty(),
		"version": App.VERSION,
		"checks": checks.size(),
		"failures": failures,
		"cases": cases,
	}
