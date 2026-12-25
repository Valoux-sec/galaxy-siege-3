extends RefCounted

## Base partagée de la suite de progression : helpers, état et cas hors boutique.

const TEST_SAVE := "user://step6_profile_test.json"
const LAYOUT_AUDIT := preload("res://scripts/menu/screen_layout_audit.gd")
const SHOP_SKIN := preload("res://scripts/shop/shop_skin.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")

const UNREADABLE_SAVE := "user://step6_unreadable_test.json"

var checks: Array = []
var failures: Array = []
var cases: Array = []
var catalog: ModuleCatalog
var _case := ""
var _case_checks := 0
var _case_failed := 0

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

func _mid_node(state: ShipState, level_x: int) -> Dictionary:
	var map := MapModel.build(state)
	for node in map.get("nodes", []):
		if int(node["level"]) == level_x and bool(node["isMid"]):
			return node
	return {}

func _awards_have_no_premium(awards: Array) -> bool:
	for award in awards:
		if ProgressRules.is_premium_type(int(award["type"])):
			return false
	return true

func _port_limit() -> bool:
	var state := _state()
	state.port_size = 45
	state.containers = [-20]
	var result := state.open_container()
	return not bool(result.get("ok", false)) and state.port_size == 45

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
