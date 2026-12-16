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
	_check("arme alien possédée mais jamais débloquée",
		not ProgressRules.is_unlocked(alien, ProgressRules.ALIENGUN_TYPE, 1) \
		and ProgressRules.max_owned(alien, ProgressRules.ALIENGUN_TYPE) == 0)
	var alien_choices: Array = ProgressRules.award_choices(alien, 0, seed_value, 2)
	var alien_types: Array = []
	for choice in alien_choices:
		alien_types.append(int(choice["type"]))
	_check("arme alien jamais proposée en fin de niveau",
		not alien_types.has(ProgressRules.ALIENGUN_TYPE), str(alien_types))
	var deep := _state()
	ProgressRules.unlock_module(deep, 25, 9)
	deep.completed_levels["8:0"] = true
	var auto_ten := ProgressRules.auto_unlock_grabber(deep)
	_check("grappin niveau 10 débloqué",
		auto_ten == 10 and ProgressRules.is_unlocked(deep, 25, 10), str(auto_ten))
	_check("grappin maxé sans nouveau déblocage",
		ProgressRules.auto_unlock_grabber(deep) == 0)
	deep.pending_reward = {
		"levelX": 9, "levelY": 0, "crystals": 12,
		"options": [{"type": 25, "level": 10}],
		"returnRoute": "map", "stored": 0, "grabber": 10,
	}
	var reloaded := ShipState.new(catalog)
	var restored := reloaded.from_dict(deep.to_dict())
	var saved_options: Array = reloaded.pending_reward.get("options", [])
	_check("récompense grappin 10 relue", restored and saved_options.size() == 1 \
		and int((saved_options[0] as Dictionary).get("level", 0)) == 10 \
		and int(reloaded.pending_reward.get("grabber", 0)) == 10)
	var level_twenty := _state()
	ProgressRules.unlock_module(level_twenty, 10, 19)
	var level_twenty_offered := false
	for candidate in ProgressRules.award_candidates(level_twenty, 60):
		if int(candidate.get("type", -1)) == 10:
			level_twenty_offered = int(candidate.get("level", 0)) == 20
	_check("arme 10 niveau 20 proposée après le niveau 19", level_twenty_offered)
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
	_check("catalogue : grappin toujours plafonné à 10",
		catalog.make_module(25, 10) != null and catalog.make_module(25, 11) == null)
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
	state.crystals = price
	var bought := state.buy_module(10, 2)
	_check("achat accepté", bool(bought.get("ok", false)), str(bought))
	_check("prix exact débité", state.crystals == 0)
	_check("module ajouté au stock", state.get_store_modules().size() == before + 1)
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
	state.crystals_r = 5
	var crafted := state.craft_module(2, 2, 2)
	_check("fabrication acceptée", bool(crafted.get("ok", false)), str(crafted))
	_check("niveau 4", int(crafted.get("level", 0)) == 4)
	_check("prix 24", int(crafted.get("price", 0)) == 24)
	_check("cristaux débités", state.crystals_r == 3 and state.crystals_g == 3
		and state.crystals_b == 3)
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
	_check("cible de dépôt couvre le titre de l'inventaire",
		ShopOverlay.INVENTORY_RECT.has_point(Vector2(12, 22)))
	_check("inventaire aligné sur les modules possédés",
		owned_before == state.modules.size())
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
	_check("inventaire plafonné aux modules récents",
		visible.size() == ShopOverlay.INVENTORY_COLUMNS * ShopOverlay.INVENTORY_VISIBLE_ROWS
		and visible[visible.size() - 1].id == all_store[all_store.size() - 1].id)
	var inventory_scroll := shop._inventory_max_scroll_row()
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
	_check("vente d'un ancien module après défilement",
		state.modules.size() == oldest_before - 1 and state.crystals > oldest_crystals)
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
	_check("module vital : aperçu de vente refusé",
		not bool(shop.trash_preview().get("ok", true)))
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
		for index in range(equipped_visible.size()):
			if equipped_visible[index].id == equipped_module.id:
				equipped_slot = index
				break
		var equipped_before := equipped_state.modules.size()
		var equipped_crystals := equipped_state.crystals
		if equipped_slot >= 0:
			equipped_shop._begin_press(equipped_shop._inventory_slot_center(equipped_slot))
			equipped_shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
			equipped_shop._end_press(ShopOverlay.TRASH_RECT.get_center())
		_check("vente d'un module équipé valide",
			equipped_state.modules.size() == equipped_before - 1
			and equipped_state.is_valid()
			and equipped_state.crystals > equipped_crystals)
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
	_check("vente tactile dans l'encart", touch_state.modules.size() == touch_before - 1)
	touch_shop.free()
	_end()


func _test_shop_scene_input() -> void:
	_start("shop scene input")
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
	_check("glissement réel dans ShopScreen achète",
		state.get_store_modules().size() == before + 1)
	var bought: ShipModule = state.get_store_modules()[state.get_store_modules().size() - 1]
	var inventory := overlay._inventory_modules()
	var bought_slot := inventory.find(bought)
	_check("module acheté visible dans l'inventaire de la scène", bought_slot >= 0)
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
		_check("glissement réel dans ShopScreen vend",
			state.get_store_modules().size() == before
			and state.crystals > crystals_after_buy)
	parent.remove_child(host)
	host.free()
	tree.root.size = old_window_size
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
	_remove_test_save()
	_end()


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
