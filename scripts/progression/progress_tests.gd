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

var checks: Array = []
var failures: Array = []
var cases: Array = []
var catalog: ModuleCatalog
var _case := ""
var _case_checks := 0
var _case_failed := 0


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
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
	_test_resources_and_containers()
	_test_achievements()
	_test_unlock_rules()
	_test_container_migration()
	_test_save_roundtrip()
	_test_save_validation()
	_test_unreadable_saves()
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
	var map := MapModel.build(state, level_x)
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
		var map := MapModel.build(state, level_x)
		_check("fenêtre 9x5 (%d)" % level_x, map["visibleXs"].size() == 9)
		var mids := 0
		for node in map["nodes"]:
			if bool(node["isMid"]) and int(node["level"]) >= 0 and int(node["level"]) <= 127:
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
	var map := MapModel.build(state, 0)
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
	var again := MapModel.build(state, 0)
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
	var map := MapModel.build(_state(), 10)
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
	var mismatches := 0
	for level_x in range(128):
		var info := manager.load_level(level_x, 0)
		var expected := int(info.get("rewardCrystals", -1))
		var actual := ProgressRules.level_reward(int(info.get("seed", 0)), level_x)
		if expected != actual:
			mismatches += 1
	_check("128 récompenses identiques au niveau", mismatches == 0, "écarts : %d" % mismatches)
	var explicit := ProgressRules.level_reward(266226, 0)
	_check("récompense niveau 0 = 10 + g%7", explicit >= 10 and explicit <= 16, str(explicit))
	_check("récompense croît avec le niveau", ProgressRules.level_reward(266226, 100) \
		> ProgressRules.level_reward(266226, 1))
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
	var state_low := _state()
	var low := ProgressRules.award_choices(state_low, 0, 42, 2)
	for award in low:
		_check("limite minLevel respectée", int(award["type"]) != 25 and int(award["type"]) != 40)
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
	# 39 cristaux : niveau 37, le plafond de CraftRoom.as (R+G+B-2).
	var huge := _state()
	huge.engineers = 40
	huge.crystals_r = 15
	huge.crystals_g = 15
	huge.crystals_b = 15
	var peak := huge.craft_module(13, 13, 13)
	_check("niveau 37 accepté", bool(peak.get("ok", false))
		and int(peak.get("level", 0)) == 37, str(peak))
	_check("cristaux restants du niveau 37", huge.crystals_r == 2
		and huge.crystals_g == 2 and huge.crystals_b == 2)
	_check("sauvegarde du niveau 37", huge.save_to_file(TEST_SAVE), huge.error)
	var peak_state := ShipState.new(catalog)
	_check("relecture du niveau 37", peak_state.load_from_file(TEST_SAVE),
		peak_state.error)
	var peak_module: ShipModule = peak_state.get_module(str(peak.get("moduleId", "")))
	_check("niveau 37 relu", peak_module != null and peak_module.level == 37
		and int(peak_module.stat("range", 0)) == 420
		and int(peak_module.stat("HP", 0)) == 83
		and int(peak_module.stat("engineersUsed", 0)) == 39)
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
	_check("boutique défilable si nombreuses rangées", shop._max_scroll_row() > 0)
	var first: Dictionary = shop.items[0]
	var first_position := shop._item_rect(0).get_center()
	shop._click_shop(first_position)
	_check("première carte sélectionnée", shop.selected_index == 0)
	var price := int(first["price"])
	var count := state.modules.size()
	shop._click_shop(first_position)
	_check("achat débite le prix et ajoute le module",
		state.crystals == 10000 - price and state.modules.size() == count + 1)
	shop._scroll_by(999)
	_check("défilement borné", shop._scroll_row == shop._max_scroll_row())
	_check("première carte masquée", not shop._item_visible(first))
	var last_index := shop.items.size() - 1
	var last: Dictionary = shop.items[last_index]
	var last_rect := shop._item_rect(last_index)
	_check("dernière carte visible au-dessus des messages", shop._item_visible(last) \
		and last_rect.end.y <= ShopOverlay.PREVIOUS_RECT.position.y)
	shop._click_shop(last_rect.get_center())
	_check("dernière carte sélectionnable", shop.selected_index == last_index)
	shop._click_shop(ShopOverlay.PREVIOUS_RECT.get_center())
	_check("retour vers la rangée précédente", shop._scroll_row == shop._max_scroll_row() - 1)
	shop.free()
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
	var port_before := state.port_size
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


func _test_container_migration() -> void:
	_start("container-migration")
	var state := _state()
	state.completed_levels.clear()
	for level_x in range(4):
		state.completed_levels["%d:0" % level_x] = true
	state.containers = [3]
	var legacy := state.to_dict()
	legacy.erase("containerTaken")
	var loaded := ShipState.new(catalog)
	_check("ancien profil relu", loaded.from_dict(legacy), loaded.error)
	_check("quatre caisses rattrapées", loaded.containers.size() == 5,
		str(loaded.containers.size()))
	var all_marked := true
	for level_x in range(4):
		all_marked = all_marked and loaded.is_container_taken(level_x, 0)
	_check("planètes terminées marquées", all_marked)
	_check("seconde lecture sans doublon", loaded.from_dict(loaded.to_dict())
		and loaded.containers.size() == 5, str(loaded.containers.size()))
	var marked := _state()
	marked.completed_levels.clear()
	marked.completed_levels["0:0"] = true
	marked.completed_levels["1:0"] = true
	marked.containers = [3]
	marked.mark_container_taken(0, 0)
	var marked_loaded := ShipState.new(catalog)
	_check("profil à jour sans rattrapage",
		marked_loaded.from_dict(marked.to_dict()) and marked_loaded.containers == [3],
		str(marked_loaded.containers))
	_remove_test_save()
	var bak_state := _state()
	bak_state.completed_levels.clear()
	bak_state.completed_levels["0:0"] = true
	bak_state.containers = [3]
	var bak_json := bak_state.to_dict()
	bak_json.erase("containerTaken")
	var bak_file := FileAccess.open(TEST_SAVE + ".bak", FileAccess.WRITE)
	if bak_file != null:
		bak_file.store_string(JSON.stringify(bak_json) + "\n")
		bak_file.close()
	var repaired := ShipState.new(catalog)
	_check("ancien .bak relu", repaired.load_from_file(TEST_SAVE), repaired.error)
	_check("caisse du .bak rattrapée", repaired.containers.size() == 2,
		str(repaired.containers.size()))
	var repaired_text := ""
	var repaired_file := FileAccess.open(TEST_SAVE, FileAccess.READ)
	if repaired_file != null:
		repaired_text = repaired_file.get_as_text()
		repaired_file.close()
	var repaired_json: Variant = JSON.parse_string(repaired_text)
	_check("migration .bak écrite", typeof(repaired_json) == TYPE_DICTIONARY
		and (repaired_json as Dictionary).has("containerTaken"))
	var reloaded := ShipState.new(catalog)
	_check("migration .bak non rejouée", reloaded.load_from_file(TEST_SAVE)
		and reloaded.containers.size() == 2, str(reloaded.containers.size()))
	# Sauvegarde principale et secours tous deux antérieurs au correctif :
	# la migration doit mettre à jour les deux copies pour qu'un repli
	# ultérieur ne crédite pas une seconde fois les mêmes planètes.
	_remove_test_save()
	var stale := _state()
	stale.completed_levels.clear()
	stale.completed_levels["0:0"] = true
	stale.containers = [3]
	var stale_json := stale.to_dict()
	stale_json.erase("containerTaken")
	for target in [TEST_SAVE, TEST_SAVE + ".bak"]:
		var output := FileAccess.open(target, FileAccess.WRITE)
		if output != null:
			output.store_string(JSON.stringify(stale_json) + "\n")
			output.close()
	var both := ShipState.new(catalog)
	_check("ancien profil principal relu", both.load_from_file(TEST_SAVE), both.error)
	_check("caisse du profil principal rattrapée", both.containers.size() == 2,
		str(both.containers.size()))
	var updated_backup: Variant = null
	var backup_file := FileAccess.open(TEST_SAVE + ".bak", FileAccess.READ)
	if backup_file != null:
		updated_backup = JSON.parse_string(backup_file.get_as_text())
		backup_file.close()
	_check("secours migré en même temps", typeof(updated_backup) == TYPE_DICTIONARY
		and (updated_backup as Dictionary).has("containerTaken")
		and (updated_backup as Dictionary).get("containers", []).size() == 2)
	DirAccess.remove_absolute(App.absolute_path(TEST_SAVE))
	var fallback := ShipState.new(catalog)
	_check("repli sur le secours migré sans doublon",
		fallback.load_from_file(TEST_SAVE) and fallback.containers.size() == 2,
		str(fallback.containers.size()))
	# Une coupure entre les deux renommages peut laisser le profil dans .old.
	_remove_test_save()
	var old_state := _state()
	old_state.completed_levels.clear()
	old_state.completed_levels["0:0"] = true
	old_state.containers = [3]
	var old_json := old_state.to_dict()
	old_json.erase("containerTaken")
	var old_file := FileAccess.open(TEST_SAVE + ".old", FileAccess.WRITE)
	if old_file != null:
		old_file.store_string(JSON.stringify(old_json) + "\n")
		old_file.close()
	var recovered_old := ShipState.new(catalog)
	_check("profil récupéré depuis .old", recovered_old.load_from_file(TEST_SAVE)
		and recovered_old.containers.size() == 2, str(recovered_old.containers.size()))
	_remove_test_save()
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
	state.mark_container_taken(1, -1)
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
	_check("caisse prise conservée", loaded.is_container_taken(1, -1)
		and not loaded.is_container_taken(1, 0))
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
	var bad_container := state.to_dict()
	bad_container["containerTaken"] = {"1:0": "oui"}
	_check("caisse invalide refusée", not state.from_dict(bad_container))
	_check("profil toujours intact après caisse invalide",
		state.is_valid() and state.container_taken.is_empty())
	var bad_key := state.to_dict()
	bad_key["containerTaken"] = {"pas-une-cle": true}
	_check("clé de caisse malformée refusée", not state.from_dict(bad_key))
	bad_key["containerTaken"] = {"1:3": true}
	_check("coordonnée de caisse hors carte refusée", not state.from_dict(bad_key))
	_check("profil toujours intact après clé invalide",
		state.is_valid() and state.container_taken.is_empty())
	_remove_test_save()
	_end()


func _remove_test_save() -> void:
	var absolute := App.absolute_path(TEST_SAVE)
	for suffix in ["", ".tmp", ".prev", ".bak", ".old"]:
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
