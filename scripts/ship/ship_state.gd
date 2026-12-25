class_name ShipState
extends "res://scripts/ship/ship_state_save.gd"
## État sérialisable du vaisseau et de son stock.
##
## Règles reprises de Hangar.shipIsWrong() : le vaisseau doit conserver au moins
## une cabine, du carburant et de la capacité. La connexité est calculée pour
## l'affichage, mais n'est PAS une condition de validation dans le code AS3.


func _init(catalog_ref: ModuleCatalog = null) -> void:
	catalog = catalog_ref if catalog_ref != null else ModuleCatalog.new()
	_reset_progress()


static func create_default(catalog_ref: ModuleCatalog = null) -> ShipState:
	## État de départ `Hangar.initModules()` : deux modules au stock, puis une
	## cabine, un grappin et un réservoir empilés au centre du port.
	var state := ShipState.new(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.add_module(10, 1, "store")
	state.add_module(25, 1, "store")
	state.add_module(0, 1, "ship", Vector2i(4, 2))
	state.add_module(25, 1, "ship", Vector2i(4, 3))
	state.add_module(5, 1, "ship", Vector2i(4, 4))
	return state


static func create_demo(catalog_ref: ModuleCatalog = null) -> ShipState:
	## Configuration de démonstration, explicitement hors sauvegarde de jeu.
	var state := create_default(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.add_module(15, 1, "ship", Vector2i(3, 2))
	state.add_module(20, 1, "ship", Vector2i(5, 2))
	state.add_module(30, 1, "ship", Vector2i(2, 3))
	state.add_module(35, 1, "ship", Vector2i(3, 3))
	state.add_module(36, 1, "ship", Vector2i(5, 3))
	state.add_module(40, 1, "ship", Vector2i(6, 3))
	state.add_module(10, 1, "ship", Vector2i(2, 4))
	state.add_module(55, 1, "store")
	state.add_module(56, 1, "store")
	return state


static func create_catalog_demo(catalog_ref: ModuleCatalog = null) -> ShipState:
	## Les 20 types sur un port entièrement débloqué. Sert aux tests et à la
	## planche de comparaison, jamais de configuration initiale.
	var state := ShipState.new(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.port_size = 45
	var cells := [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
		Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0),
		Vector2i(8, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1),
		Vector2i(7, 1), Vector2i(8, 1), Vector2i(0, 2), Vector2i(1, 2),
	]
	var crafted := {"R": 2, "G": 3, "B": 4}
	for index in range(state.catalog.type_order.size()):
		var type_id := int(state.catalog.type_order[index])
		var module = state.add_module(type_id, 1, "ship", cells[index], 0, crafted)
		if module == null:
			state.error = "démonstration : type %d non instanciable" % type_id
			return state
	if not state.is_valid():
		state.error = "démonstration invalide : " + str(state.validate_ship())
	return state


func from_dict(data: Dictionary) -> bool:
	if str(data.get("schema", SCHEMA)) != SCHEMA:
		error = "schéma de sauvegarde inconnu"
		return false
	var raw_version: Variant = data.get("saveVersion", 1)
	if typeof(raw_version) != TYPE_INT and typeof(raw_version) != TYPE_FLOAT:
		error = "version de sauvegarde invalide"
		return false
	if typeof(raw_version) == TYPE_FLOAT and not is_equal_approx(raw_version, floor(raw_version)):
		error = "version de sauvegarde invalide"
		return false
	var version := int(raw_version)
	if version < 1:
		error = "version de sauvegarde invalide"
		return false
	if version > SAVE_VERSION:
		error = "sauvegarde trop récente (version %d)" % version
		return false
	# Refuser les champs de progression mal typés avant toute conversion.
	# Le lecteur peut alors se rabattre sur la copie précédente.
	for key in ["portSize", "crystals", "nextId", "shipLevel", "crystalsR", "crystalsG",
			"crystalsB", "crystals_r", "crystals_g", "crystals_b", "engineers", "ingenersCount",
			"currentLevelX", "currentLevelY", "completedLevelX", "completedLevelY", "tries",
			"score", "farmBestWave", "farmRuns", "farmBestCombo", "farmTotalCrystals"]:
		if data.has(key) and not ModuleCatalog.is_finite_integer(data[key]):
			error = "compteur de sauvegarde invalide : %s" % key
			return false
	for key in ["level", "completed"]:
		var coords: Variant = data.get(key)
		if coords is Dictionary and (not ModuleCatalog.is_finite_integer(coords.get("x", 0)) \
				or not ModuleCatalog.is_finite_integer(coords.get("y", 0))):
			error = "coordonnées de progression invalides : %s" % key
			return false
	var migrated := migrate_save(data)
	# La lecture est transactionnelle : une sauvegarde corrompue ne doit pas
	# laisser un profil partiellement chargé (modules déjà ajoutés, progression
	# déjà remplacée). Le candidat n'est adopté qu'après validation complète.
	var candidate := ShipState.new(catalog)
	if not candidate._from_dict_in_place(migrated):
		error = candidate.error
		return false
	_adopt(candidate)
	error = ""
	return true


func _adopt(candidate: ShipState) -> void:
	catalog = candidate.catalog
	grid = candidate.grid
	modules = candidate.modules
	port_size = candidate.port_size
	ship_level = candidate.ship_level
	crystals = candidate.crystals
	crystals_r = candidate.crystals_r
	crystals_g = candidate.crystals_g
	crystals_b = candidate.crystals_b
	engineers = candidate.engineers
	current_level = candidate.current_level
	completed_level = candidate.completed_level
	max_completed_level = candidate.max_completed_level
	completed_levels = candidate.completed_levels
	_level_resources = candidate._level_resources.duplicate(true)
	unlocked_modules = candidate.unlocked_modules
	containers = candidate.containers
	achievements = candidate.achievements
	achievement_counts = candidate.achievement_counts
	tries = candidate.tries
	score = candidate.score
	farm_best_wave = candidate.farm_best_wave
	farm_runs = candidate.farm_runs
	farm_best_combo = candidate.farm_best_combo
	farm_total_crystals = candidate.farm_total_crystals
	daily_date = candidate.daily_date
	daily_attempted = candidate.daily_attempted
	daily_wave = candidate.daily_wave
	daily_combo = candidate.daily_combo
	daily_reward = candidate.daily_reward
	daily_extracted = candidate.daily_extracted
	daily_runs = candidate.daily_runs
	daily_best_wave = candidate.daily_best_wave
	battle_records = candidate.battle_records.duplicate(true)
	career_battles = candidate.career_battles
	career_wins = candidate.career_wins
	career_losses = candidate.career_losses
	career_damage_dealt = candidate.career_damage_dealt
	career_damage_taken = candidate.career_damage_taken
	career_kills = candidate.career_kills
	career_shots = candidate.career_shots
	career_hits = candidate.career_hits
	career_bonus_crystals = candidate.career_bonus_crystals
	ship_configs = candidate.ship_configs.duplicate(true)
	economy_history = candidate.economy_history.duplicate(true)
	economy_seq = candidate.economy_seq
	pending_reward = candidate.pending_reward.duplicate(true)
	award_rng = candidate.award_rng
	touch_mode = candidate.touch_mode
	touch_left_handed = candidate.touch_left_handed
	touch_anchor_slot = candidate.touch_anchor_slot
	touch_scale = candidate.touch_scale
	touch_opacity = candidate.touch_opacity
	touch_sensitivity = candidate.touch_sensitivity
	reduced_effects = candidate.reduced_effects
	effects_quality = candidate.effects_quality
	fps_cap = candidate.fps_cap
	touch_haptics_enabled = candidate.touch_haptics_enabled
	next_id = candidate.next_id


func load_from_file(path: String) -> bool:
	# Les tests et captures utilisent un profil isolé, sans lecture du profil réel.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		return false
	## Après une coupure entre le renommage de l'ancienne sauvegarde et celui
	## du fichier temporaire, le fichier principal peut manquer ou être
	## incomplet. `.bak` est alors le dernier profil complet connu.
	## Un temporaire récent et complet peut contenir le dernier tour.
	## Plus ancien que le profil publié, il ne sert que de dernier recours.
	var candidates: Array = []
	var reset_marker := path + ".reset"
	var stale_reset_marker := ""
	if FileAccess.file_exists(reset_marker):
		# Un marqueur plus ancien que le profil principal ne doit pas écraser
		# une progression plus récente, mais reste un secours si ce profil
		# devient illisible.
		if _candidate_is_fresh(path, reset_marker):
			candidates.append(reset_marker)
		else:
			stale_reset_marker = reset_marker
	var temporary := path + ".tmp"
	var old_temporary := false
	if FileAccess.file_exists(temporary):
		old_temporary = not _candidate_is_fresh(path, temporary)
		if not old_temporary:
			candidates.append(temporary)
	candidates.append(path)
	# Les secours les plus récents d'abord : un `.bak` postérieur au marqueur
	# doit gagner, sinon une vieille photo de reset écraserait une progression
	# plus récente. Égalité : marqueur, puis `.prev`, puis `.bak`.
	var fallbacks: Array[String] = []
	if not stale_reset_marker.is_empty():
		fallbacks.append(stale_reset_marker)
	for suffix in [".prev", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			fallbacks.append(path + suffix)
	fallbacks.sort_custom(_newer_candidate)
	candidates.append_array(fallbacks)
	if old_temporary:
		candidates.append(temporary)
	var had_candidate := false
	for candidate_value in candidates:
		var candidate := str(candidate_value)
		if not FileAccess.file_exists(candidate):
			continue
		had_candidate = true
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var json_text := file.get_as_text()
		var parsed: Variant = App.parse_saved_json(json_text)
		file.close()
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		if from_dict(parsed):
			var repaired := true
			if candidate != path:
				push_warning("[ShipState] sauvegarde principale restaurée depuis %s"
					% candidate.get_file())
				repaired = _persist_recovered_profile(path)
			if repaired and candidate != path:
				# Le marqueur a servi, ou un secours plus récent l'a rendu
				# obsolète : dans les deux cas il ne doit pas resservir.
				if FileAccess.file_exists(reset_marker):
					if not _clear_reset_marker(path):
						push_warning("[ShipState] marqueur de reset non supprimé")
			_protected_saves.erase(_save_key(path))
			error = ""
			return true
	if not had_candidate:
		error = "sauvegarde absente"
		return false
	# Les deux copies existent mais aucune n'est exploitable : les protéger
	# plutôt que laisser un profil neuf les remplacer au prochain passage.
	_protected_saves[_save_key(path)] = true
	if error.is_empty():
		error = "sauvegarde illisible : fichiers conservés"
	else:
		error = "sauvegarde illisible (%s) : fichiers conservés" % error
	return false


func import_code(code: String, save_path: String = "") -> Dictionary:
	## Valide un code exporté (format, somme d'intégrité, migration et profil),
	## puis l'adopte. Si `save_path` est fourni, le profil importé est d'abord
	## écrit de façon atomique : la sauvegarde précédente reste en `.bak` et un
	## échec d'écriture ne modifie pas l'état courant.
	var text := code.strip_edges()
	if text.is_empty():
		return {"ok": false, "code": "empty"}
	if not text.begins_with(EXPORT_PREFIX) or text.length() > EXPORT_MAX_CHARS:
		return {"ok": false, "code": "format"}
	var body := text.substr(EXPORT_PREFIX.length())
	var separator := body.find(":")
	if separator != 16:
		return {"ok": false, "code": "format"}
	var checksum := body.substr(0, separator)
	var encoded := body.substr(separator + 1).strip_edges()
	if encoded.is_empty() or encoded.sha256_text().substr(0, 16) != checksum:
		return {"ok": false, "code": "checksum"}
	var compressed := Marshalls.base64_to_raw(encoded)
	if compressed.is_empty():
		return {"ok": false, "code": "format"}
	var json_bytes := compressed.decompress_dynamic(EXPORT_MAX_JSON_BYTES,
		FileAccess.COMPRESSION_DEFLATE)
	if json_bytes.is_empty():
		return {"ok": false, "code": "format"}
	var parsed: Variant = App.parse_saved_json(json_bytes.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "code": "format"}
	var payload := parsed as Dictionary
	if str(payload.get("format", "")) != EXPORT_FORMAT \
			or int(payload.get("version", 0)) != EXPORT_VERSION:
		return {"ok": false, "code": "format"}
	var raw_data: Variant = payload.get("data")
	if typeof(raw_data) != TYPE_DICTIONARY:
		return {"ok": false, "code": "format"}
	var candidate := ShipState.new(catalog if catalog != null else ModuleCatalog.new())
	if not candidate.from_dict(raw_data as Dictionary):
		error = candidate.error
		return {"ok": false, "code": "invalid", "detail": candidate.error}
	if candidate.get_ship_modules().is_empty():
		return {"ok": false, "code": "invalid", "detail": "vaisseau vide"}
	if not save_path.is_empty() and not candidate.save_to_file(save_path):
		var save_error := candidate.error
		error = save_error
		return {"ok": false, "code": "save_failed", "detail": save_error}
	_adopt(candidate)
	error = ""
	return {"ok": true, "code": "ok", "saveVersion": SAVE_VERSION,
		"modules": candidate.modules.size(), "crystals": candidate.crystals}


func import_as3_ship(text: String) -> bool:
	## Import transactionnel : le profil courant n'est remplacé qu'après
	## validation complète de la liste AS3 dans un état candidat.
	var candidate := ShipState.new(catalog)
	if not candidate._import_as3_in_place(text):
		error = candidate.error
		return false
	_adopt(candidate)
	error = ""
	return true


func reset_after_win() -> bool:
	## WinRoom.as : `giveIt("WINNER")` puis `GameplayScene.reset()`. Dans
	## l'APK, les trophées vivent dans un SharedObject permanent : ils
	## survivent donc au reset. Ici ils sont dans le profil ; on repart du
	## profil de départ canonique puis on restaure uniquement les trophées et
	## leurs compteurs. Aucun autre champ (cristaux, port, modules, niveaux,
	## ressources, essais, score, récompense en attente) n'est conservé.
	## Retourne faux sans modifier le profil si le catalogue ne permet pas de
	## construire un vaisseau de départ valide : mieux vaut conserver l'ancien
	## profil que d'en sauvegarder un vide.
	var saved_achievements: Dictionary = achievements.duplicate(true)
	var saved_counts: Dictionary = achievement_counts.duplicate(true)
	var saved_accessibility := touch_settings()
	var fresh := ShipState.create_default(catalog)
	if fresh == null:
		error = "reset impossible : profil de départ indisponible"
		return false
	var fresh_valid := fresh.validate_ship()
	if not fresh.error.is_empty() or not bool(fresh_valid.get("ok", false)):
		error = "reset impossible : %s" % (fresh.error if not fresh.error.is_empty()
			else str(fresh_valid.get("reason", "vaisseau de départ invalide")))
		return false
	_adopt(fresh)
	achievements = saved_achievements
	achievement_counts = saved_counts
	apply_touch_settings(saved_accessibility)
	error = ""
	return true
