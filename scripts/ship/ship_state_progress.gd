extends "res://scripts/ship/ship_state_base.gd"
## Progression de ShipState : niveaux, ressources, conteneurs, défi quotidien,
## rapports de combat, économie et trophées.


func clear() -> void:
	grid.clear()
	modules.clear()
	port_size = 13
	crystals = 0
	next_id = 1
	error = ""
	_reset_progress()


func _reset_progress() -> void:
	apply_touch_settings({})
	ship_level = 1
	crystals_r = 1
	crystals_g = 1
	crystals_b = 1
	engineers = 3
	current_level = Vector2i.ZERO
	completed_level = Vector2i(-1, 0)
	max_completed_level = 0
	completed_levels.clear()
	_level_resources.clear()
	unlocked_modules.clear()
	for pair in ProgressRules.starting_unlocked():
		unlocked_modules.append(pair.duplicate())
	containers.clear()
	achievements.clear()
	achievement_counts.clear()
	tries = 0
	score = 0
	farm_best_wave = 0
	farm_runs = 0
	farm_best_combo = 0
	farm_total_crystals = 0
	daily_date = ""
	daily_attempted = false
	daily_wave = 0
	daily_combo = 0
	daily_reward = 0
	daily_extracted = false
	daily_runs = 0
	daily_best_wave = 0
	battle_records.clear()
	career_battles = 0
	career_wins = 0
	career_losses = 0
	career_damage_dealt = 0
	career_damage_taken = 0
	career_kills = 0
	career_shots = 0
	career_hits = 0
	career_bonus_crystals = 0
	ship_configs = [{}, {}, {}]
	economy_history.clear()
	economy_seq = 0
	pending_reward.clear()
	award_rng = AS3Random.new(0)


func _load_progress(data: Dictionary) -> bool:
	## Valide et borne la progression : une sauvegarde ne doit jamais injecter
	## de valeurs négatives, hors carte ou de conteneurs inconnus. Les profils
	## existants valides restent relus à l'identique (aller-retour conservé).
	var raw_accessibility: Variant = data.get("accessibility", {})
	apply_touch_settings((raw_accessibility as Dictionary) \
		if typeof(raw_accessibility) == TYPE_DICTIONARY else {})
	crystals_r = maxi(0, int(data.get("crystalsR", data.get("crystals_r", 1))))
	crystals_g = maxi(0, int(data.get("crystalsG", data.get("crystals_g", 1))))
	crystals_b = maxi(0, int(data.get("crystalsB", data.get("crystals_b", 1))))
	engineers = maxi(0, int(data.get("engineers", data.get("ingenersCount", 3))))
	var level_data: Variant = data.get("level")
	var raw_level_x := 0
	var raw_level_y := 0
	if typeof(level_data) == TYPE_DICTIONARY:
		raw_level_x = int(level_data.get("x", 0))
		raw_level_y = int(level_data.get("y", 0))
	else:
		raw_level_x = int(data.get("currentLevelX", 0))
		raw_level_y = int(data.get("currentLevelY", 0))
	current_level = Vector2i(clampi(raw_level_x, 0, 127), clampi(raw_level_y, -2, 2))
	var completed_data: Variant = data.get("completed")
	var raw_completed_x := -1
	var raw_completed_y := 0
	if typeof(completed_data) == TYPE_DICTIONARY:
		raw_completed_x = int(completed_data.get("x", -1))
		raw_completed_y = int(completed_data.get("y", 0))
	else:
		raw_completed_x = int(data.get("completedLevelX", -1))
		raw_completed_y = int(data.get("completedLevelY", 0))
	completed_level = Vector2i(clampi(raw_completed_x, -1, 127),
		clampi(raw_completed_y, -2, 2))
	if completed_level.x < 0:
		completed_level.y = 0
	# `maxCompleted` sauvegardé n'est jamais adopté tel quel : il est recalculé
	# uniquement depuis les niveaux réellement terminés ci-dessous.
	max_completed_level = 0
	completed_levels.clear()
	var raw_levels: Variant = data.get("levels", {})
	if typeof(raw_levels) == TYPE_DICTIONARY:
		for key in raw_levels.keys():
			if App.saved_flag(raw_levels[key]):
				_add_completed_level_key(str(key))
	elif typeof(raw_levels) == TYPE_ARRAY:
		for value in raw_levels:
			_add_completed_level_key(str(value))
	if completed_level.x >= 0:
		completed_levels[_level_key(completed_level.x, completed_level.y)] = true
		max_completed_level = maxi(max_completed_level, completed_level.x)
	for key in completed_levels.keys():
		max_completed_level = maxi(max_completed_level, int(str(key).split(":")[0]))
	unlocked_modules.clear()
	var seen_modules: Dictionary = {}
	var raw_unlocked: Variant = data.get("unlockedModules", data.get("unlocked", []))
	if typeof(raw_unlocked) == TYPE_ARRAY:
		for value in raw_unlocked:
			if typeof(value) == TYPE_ARRAY and value.size() >= 2:
				_append_unlocked_module(value[0], value[1], seen_modules)
			elif typeof(value) == TYPE_DICTIONARY:
				_append_unlocked_module(value.get("type", -1),
					value.get("level", 1), seen_modules)
	elif typeof(raw_unlocked) == TYPE_DICTIONARY:
		for key in raw_unlocked.keys():
			# Les clés JSON de l'ancien format sont toujours des chaînes.
			if str(key).is_valid_int():
				_append_unlocked_module(int(str(key)), raw_unlocked[key], seen_modules)
	if unlocked_modules.is_empty():
		for pair in ProgressRules.starting_unlocked():
			unlocked_modules.append(pair.duplicate())
	var raw_containers: Variant = data.get("containers", [])
	if typeof(raw_containers) != TYPE_ARRAY:
		error = "liste de conteneurs invalide"
		return false
	containers.clear()
	for value in raw_containers:
		if not ModuleCatalog.is_finite_integer(value):
			error = "valeur de conteneur invalide"
			return false
		var container_value := int(value)
		if not (container_value in [-30, -20] or (container_value >= 0 and container_value <= 43)):
			error = "valeur de conteneur hors bornes"
			return false
		containers.append(container_value)
	var raw_achievements: Variant = data.get("achievements", {})
	if typeof(raw_achievements) == TYPE_DICTIONARY:
		for key in (raw_achievements as Dictionary).keys():
			achievements[str(key)] = App.saved_flag(raw_achievements[key])
	achievement_counts.clear()
	var raw_counts: Variant = data.get("achievementCounts", {})
	if typeof(raw_counts) == TYPE_DICTIONARY:
		for key in (raw_counts as Dictionary).keys():
			achievement_counts[str(key)] = maxi(0, int(App.saved_number((raw_counts as Dictionary)[key])))
	for key in achievements.keys():
		if bool(achievements[key]):
			achievement_counts[str(key)] = maxi(int(achievement_counts.get(str(key), 0)),
				achievement_target(str(key)))
	tries = maxi(0, int(data.get("tries", 0)))
	score = maxi(0, int(data.get("score", 0)))
	farm_best_wave = maxi(0, int(data.get("farmBestWave", 0)))
	farm_runs = maxi(0, int(data.get("farmRuns", 0)))
	farm_best_combo = maxi(0, int(data.get("farmBestCombo", 0)))
	farm_total_crystals = maxi(0, int(data.get("farmTotalCrystals", 0)))
	return true


func _add_completed_level_key(raw_key: String) -> void:
	## N'accepte que les clés `x:y` de la carte (x 0..127, y -2..2).
	var parts := raw_key.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return
	var level_x := int(parts[0])
	var level_y := int(parts[1])
	if level_x < 0 or level_x > 127 or level_y < -2 or level_y > 2:
		return
	completed_levels[_level_key(level_x, level_y)] = true


func _append_unlocked_module(raw_type: Variant, raw_level: Variant,
		seen: Dictionary) -> void:
	if not ModuleCatalog.is_finite_integer(raw_type) or not ModuleCatalog.is_finite_integer(raw_level):
		return
	var type_id := int(raw_type)
	var level := int(raw_level)
	if catalog == null or not catalog.has_type(type_id):
		return
	if level < 1 or level > catalog.max_level_for(type_id):
		return
	var key := "%d:%d" % [type_id, level]
	if seen.has(key):
		return
	seen[key] = true
	unlocked_modules.append([type_id, level])


func _load_daily_challenge(raw: Variant) -> void:
	daily_date = ""
	daily_attempted = false
	daily_wave = 0
	daily_combo = 0
	daily_reward = 0
	daily_extracted = false
	daily_runs = 0
	daily_best_wave = 0
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var saved := raw as Dictionary
	daily_runs = maxi(0, int(App.saved_number(saved.get("runs"))))
	daily_best_wave = maxi(0, int(App.saved_number(saved.get("bestWave"))))
	var date_value := str(saved.get("date", ""))
	if not DAILY_CHALLENGE.is_valid_date_key(date_value):
		return
	daily_date = date_value
	daily_attempted = App.saved_flag(saved.get("attempted"), false)
	if daily_attempted:
		daily_wave = maxi(0, int(App.saved_number(saved.get("wave"))))
		daily_combo = maxi(0, int(App.saved_number(saved.get("combo"))))
		daily_reward = clampi(int(App.saved_number(saved.get("reward"))), 0, DAILY_CHALLENGE.REWARD_CAP)
		daily_extracted = App.saved_flag(saved.get("extracted"), false)


func battle_career_dict() -> Dictionary:
	return {
		"battles": career_battles,
		"wins": career_wins,
		"losses": career_losses,
		"damageDealt": career_damage_dealt,
		"damageTaken": career_damage_taken,
		"kills": career_kills,
		"shots": career_shots,
		"hits": career_hits,
		"bonusCrystals": career_bonus_crystals,
	}


func _load_battle_records(data: Dictionary) -> void:
	## Lecture tolérante (sauvegardes v4 sans ces champs) : seules les entrées
	## bien formées sont conservées, les compteurs sont bornés à zéro.
	battle_records.clear()
	var raw_records: Variant = data.get("battleRecords", {})
	if typeof(raw_records) == TYPE_DICTIONARY:
		for raw_key in (raw_records as Dictionary).keys():
			var key := str(raw_key)
			if not key.contains(":"):
				continue
			var raw_entry: Variant = (raw_records as Dictionary)[raw_key]
			if typeof(raw_entry) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = raw_entry
			battle_records[key] = {
				"clears": maxi(0, int(App.saved_number(entry.get("clears")))),
				"levelNumber": maxi(0, int(App.saved_number(entry.get("levelNumber")))),
				"bestRating": maxi(0, int(App.saved_number(entry.get("bestRating")))),
				"bestDamage": maxi(0, int(App.saved_number(entry.get("bestDamage")))),
				"bestTime": maxi(0, int(App.saved_number(entry.get("bestTime")))),
				"bestAccuracy": clampi(int(App.saved_number(entry.get("bestAccuracy"))), 0, 100),
				"bestBonus": maxi(0, int(App.saved_number(entry.get("bestBonus")))),
				"bestWeaponType": maxi(0, int(App.saved_number(entry.get("bestWeaponType")))),
				"bestWeaponDamage": maxi(0, int(App.saved_number(entry.get("bestWeaponDamage")))),
				"bestWeaponName": str(entry.get("bestWeaponName", "")),
			}
	var raw_career: Variant = data.get("battleCareer", {})
	var career: Dictionary = raw_career if typeof(raw_career) == TYPE_DICTIONARY else {}
	career_battles = maxi(0, int(App.saved_number(career.get("battles"))))
	career_wins = maxi(0, int(App.saved_number(career.get("wins"))))
	career_losses = maxi(0, int(App.saved_number(career.get("losses"))))
	career_damage_dealt = maxi(0, int(App.saved_number(career.get("damageDealt"))))
	career_damage_taken = maxi(0, int(App.saved_number(career.get("damageTaken"))))
	career_kills = maxi(0, int(App.saved_number(career.get("kills"))))
	career_shots = maxi(0, int(App.saved_number(career.get("shots"))))
	career_hits = maxi(0, int(App.saved_number(career.get("hits"))))
	career_bonus_crystals = maxi(0, int(App.saved_number(career.get("bonusCrystals"))))


func level_record(level_x: int, level_y: int) -> Dictionary:
	var key := _level_key(level_x, level_y)
	var raw_entry: Variant = battle_records.get(key, {})
	return (raw_entry as Dictionary) if typeof(raw_entry) == TYPE_DICTIONARY else {}


func best_rating_record() -> Dictionary:
	## Record de niveau au meilleur score de performance (0 si aucun combat).
	var best := {}
	var best_rating := 0
	for raw_key in battle_records.keys():
		var entry: Variant = battle_records[raw_key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var rating := int((entry as Dictionary).get("bestRating", 0))
		if rating > best_rating:
			best_rating = rating
			best = {"key": str(raw_key), "rating": rating,
				"levelNumber": int((entry as Dictionary).get("levelNumber", 0))}
	return best


func fastest_clear_frames() -> int:
	## Meilleur temps de victoire, en frames (0 si aucun niveau terminé).
	var fastest := 0
	for raw_key in battle_records.keys():
		var entry: Variant = battle_records[raw_key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var frames := int((entry as Dictionary).get("bestTime", 0))
		if frames > 0 and (fastest <= 0 or frames < fastest):
			fastest = frames
	return fastest


func record_battle(level_x: int, level_y: int, report: Dictionary) -> void:
	## Enregistre un rapport de combat une fois : totaux de carrière pour les
	## victoires comme les défaites, records personnels pour les victoires.
	if report.is_empty():
		return
	var won := bool(report.get("won", false))
	career_battles += 1
	if won:
		career_wins += 1
	else:
		career_losses += 1
	career_damage_dealt += maxi(0, int(report.get("damageDealt", 0)))
	career_damage_taken += maxi(0, int(report.get("damageTaken", 0)))
	career_kills += maxi(0, int(report.get("kills", 0)))
	career_shots += maxi(0, int(report.get("shots", 0)))
	career_hits += maxi(0, int(report.get("hits", 0)))
	career_bonus_crystals += maxi(0, int(report.get("bonus", 0))) if won else 0
	if not won or level_x < 0:
		return
	var key := _level_key(level_x, level_y)
	var entry := level_record(level_x, level_y).duplicate(true)
	var previous_weapon_damage := int(entry.get("bestWeaponDamage", 0))
	entry["clears"] = int(entry.get("clears", 0)) + 1
	entry["levelNumber"] = int(report.get("levelNumber", level_x))
	entry["bestRating"] = maxi(int(entry.get("bestRating", 0)),
		int(report.get("bestRating", report.get("rating", 0))))
	entry["bestDamage"] = maxi(int(entry.get("bestDamage", 0)),
		int(report.get("damageDealt", 0)))
	var frames := int(report.get("frames", 0))
	var previous_time := int(entry.get("bestTime", 0))
	if frames > 0 and (previous_time <= 0 or frames < previous_time):
		entry["bestTime"] = frames
	entry["bestAccuracy"] = maxi(int(entry.get("bestAccuracy", 0)),
		clampi(int(report.get("accuracy", 0)), 0, 100))
	entry["bestBonus"] = maxi(int(entry.get("bestBonus", 0)),
		maxi(0, int(report.get("bonus", 0))))
	var weapon_damage := maxi(0, int(report.get("bestWeaponDamage", 0)))
	if weapon_damage >= previous_weapon_damage and weapon_damage > 0:
		entry["bestWeaponType"] = int(report.get("bestWeaponType", 0))
		entry["bestWeaponDamage"] = weapon_damage
		entry["bestWeaponName"] = str(report.get("bestWeaponName", ""))
	battle_records[key] = entry


func _load_ship_configs(raw: Variant) -> void:
	## Assainit les trois configurations sans bloquer le profil : chaque entrée
	## est validée par le helper unique du catalogue et ses statistiques sont
	## recalculées, jamais reprises telles quelles du fichier.
	ship_configs = [{}, {}, {}]
	if typeof(raw) != TYPE_ARRAY:
		return
	var saved := raw as Array
	for index in range(mini(3, saved.size())):
		var value: Variant = saved[index]
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var slot := value as Dictionary
		var raw_modules: Variant = slot.get("modules", [])
		if typeof(raw_modules) != TYPE_ARRAY:
			continue
		var modules: Array = []
		for raw_module in raw_modules:
			var cleaned := ModuleCatalog.clean_config_entry(raw_module, catalog)
			if not cleaned.is_empty():
				modules.append(cleaned)
		var slot_name := str(slot.get("name", "")).strip_edges()
		if slot_name.length() > 40:
			slot_name = slot_name.substr(0, 40)
		if modules.is_empty() and slot_name.is_empty():
			continue
		ship_configs[index] = {"name": slot_name, "modules": modules}


func daily_attempted_for(date_key: String) -> bool:
	return not date_key.is_empty() and daily_date == date_key and daily_attempted


func daily_status(date_key: String) -> Dictionary:
	var attempted := daily_attempted_for(date_key)
	return {
		"date": date_key,
		"attempted": attempted,
		"wave": daily_wave if attempted else 0,
		"combo": daily_combo if attempted else 0,
		"reward": daily_reward if attempted else 0,
		"extracted": daily_extracted if attempted else false,
		"runs": daily_runs,
		"bestWave": daily_best_wave,
	}


func record_daily_attempt(date_key: String, wave: int, combo: int,
		extracted: bool) -> Dictionary:
	## Enregistre l'unique tentative de la date locale et verse la récompense
	## plafonnée. Une seconde tentative le même jour est refusée sans mutation ;
	## une nouvelle date repart à zéro, sans série punitive.
	if not DAILY_CHALLENGE.is_valid_date_key(date_key):
		return {"ok": false, "code": "invalid_date", "reward": 0}
	if daily_attempted_for(date_key):
		return {"ok": false, "code": "already_attempted", "date": date_key,
			"reward": 0}
	if daily_date != date_key:
		daily_date = date_key
		daily_attempted = false
		daily_wave = 0
		daily_combo = 0
		daily_reward = 0
		daily_extracted = false
	var wave_value := maxi(0, wave)
	var combo_value := maxi(0, combo)
	var reward := DAILY_CHALLENGE.reward_for_wave(wave_value)
	daily_date = date_key
	daily_attempted = true
	daily_wave = wave_value
	daily_combo = combo_value
	daily_reward = reward
	daily_extracted = extracted
	daily_runs += 1
	daily_best_wave = maxi(daily_best_wave, wave_value)
	if reward > 0:
		crystals += reward
		_record_economy("daily", "crystal", reward, {"wave": wave_value})
	return {"ok": true, "date": date_key, "wave": wave_value,
		"combo": combo_value, "reward": reward,
		"cap": DAILY_CHALLENGE.REWARD_CAP, "extracted": extracted}


func _load_level_resources(raw: Variant) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		error = "ressources de niveau invalides"
		return false
	var saved := raw as Dictionary
	for key in saved:
		if typeof(saved[key]) != TYPE_ARRAY:
			error = "liste de ressources invalide"
			return false
		for value in saved[key]:
			if typeof(value) != TYPE_DICTIONARY:
				error = "ressource invalide"
				return false
			var entry := value as Dictionary
			if typeof(entry.get("kind")) != TYPE_STRING \
					or str(entry["kind"]) not in ["res_C", "res_R", "res_G", "res_B", "res_f", "res_cont", "res_aust", "res_enginer"]:
				error = "type de ressource invalide"
				return false
			for coordinate in ["x", "y"]:
				if typeof(entry.get(coordinate)) not in [TYPE_INT, TYPE_FLOAT] \
						or not is_finite(float(entry[coordinate])):
					error = "position de ressource invalide"
					return false
	_level_resources = saved.duplicate(true)
	return true


func _load_pending_reward(raw: Variant) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		error = "récompense en attente invalide"
		return false
	var pending := raw as Dictionary
	if pending.is_empty():
		return true
	for key in ["levelX", "levelY", "crystals"]:
		if not pending.has(key) or typeof(pending[key]) not in [TYPE_INT, TYPE_FLOAT]:
			error = "récompense en attente invalide : %s" % key
			return false
	if int(pending["levelX"]) < 0 or int(pending["levelX"]) > ProgressRules.FINAL_LEVEL \
			or int(pending["crystals"]) < 0:
		error = "récompense en attente hors limites"
		return false
	if pending.has("stored") and (
			typeof(pending["stored"]) not in [TYPE_INT, TYPE_FLOAT]
			or int(pending["stored"]) < 0):
		error = "compteur de butin en attente invalide"
		return false
	if pending.has("grabber") and (
			typeof(pending["grabber"]) not in [TYPE_INT, TYPE_FLOAT]
			or int(pending["grabber"]) < 0
			or int(pending["grabber"]) > ProgressRules.GRABBER_MAX_LEVEL):
		error = "déblocage de grappin en attente invalide"
		return false
	for key in ["baseCrystals", "performanceBonus", "bossBonus", "bossStages"]:
		if pending.has(key) and (typeof(pending[key]) not in [TYPE_INT, TYPE_FLOAT]
				or int(pending[key]) < 0):
			error = "bonus de performance en attente invalide"
			return false
	if pending.has("report") and typeof(pending["report"]) != TYPE_DICTIONARY:
		error = "rapport de combat en attente invalide"
		return false
	if typeof(pending.get("options")) != TYPE_ARRAY or (pending["options"] as Array).size() > 2:
		error = "choix de récompense invalides"
		return false
	if str(pending.get("returnRoute", "")) not in ["hangar", "map"]:
		error = "destination de récompense invalide"
		return false
	for value in pending["options"]:
		if typeof(value) != TYPE_DICTIONARY:
			error = "choix de récompense invalide"
			return false
		var choice := value as Dictionary
		if typeof(choice.get("type")) not in [TYPE_INT, TYPE_FLOAT] \
				or typeof(choice.get("level")) not in [TYPE_INT, TYPE_FLOAT] \
				or catalog.make_module(int(choice["type"]), int(choice["level"])) == null:
			error = "module de récompense invalide"
			return false
	pending_reward = pending.duplicate(true)
	return true


func is_level_completed(level_x: int, level_y: int) -> bool:
	return bool(completed_levels.get(_level_key(level_x, level_y), false))


func has_level_resources(level_x: int, level_y: int) -> bool:
	return _level_resources.has(_level_key(level_x, level_y))


func has_any_level_resources() -> bool:
	return not _level_resources.is_empty()


func saved_level_resources(level_x: int, level_y: int) -> Variant:
	## Instantané des ressources au sol de cette planète, ou null si elle
	## n'a jamais été quittée en cours de partie. La copie protège l'état
	## sauvegardé des mutations faites par l'appelant.
	var saved: Variant = _level_resources.get(_level_key(level_x, level_y), null)
	if saved is Array:
		return (saved as Array).duplicate(true)
	return null


func store_level_resources(level_x: int, level_y: int, entries: Array) -> void:
	## L'appelant garde la propriété de son tableau : le profil en conserve
	## une copie indépendante.
	_level_resources[_level_key(level_x, level_y)] = entries.duplicate(true)


func level_available(level_x: int, level_y: int = 0) -> bool:
	return ProgressRules.is_level_available(self, level_x, level_y)


func complete_level(level_x: int, level_y: int) -> bool:
	## GameplayScene.completeLevel + recalcMaxCompletedLeve. Idempotent :
	## rejouer un niveau déjà terminé n'ajoute aucun doublon ni récompense.
	if level_x < 0 or level_x > ProgressRules.FINAL_LEVEL:
		return false
	var key := _level_key(level_x, level_y)
	_level_resources.erase(key)
	var first_time := not completed_levels.has(key)
	completed_levels[key] = true
	completed_level = Vector2i(level_x, level_y)
	max_completed_level = maxi(max_completed_level, level_x)
	return first_time


func mark_try() -> void:
	tries += 1


func container_value_for_level(level_x: int) -> int:
	## Même valeur qu'un conteneur ramassé sur cette planète.
	return maxi(1, int(float(level_x) / 3.0) + 1)


func add_container(value: int = -1) -> void:
	containers.append(value if value != -1 else container_value_for_level(current_level.x))


func apply_collected_resources(items: Array) -> Dictionary:
	## Resource.applyCollectedResourcesToBase, appelé par GameplayScene.onHide
	## pour chaque module encore vivant. `res_C` n'a aucune branche dans
	## l'original : il n'est donc pas inventé ici.
	var applied := {"R": 0, "G": 0, "B": 0, "containers": 0, "port": 0, "engineers": 0}
	for value in items:
		var kind := str(value)
		match kind:
			"res_R":
				crystals_r += 1
				applied["R"] = int(applied["R"]) + 1
			"res_G":
				crystals_g += 1
				applied["G"] = int(applied["G"]) + 1
			"res_B":
				crystals_b += 1
				applied["B"] = int(applied["B"]) + 1
			"res_cont":
				add_container()
				applied["containers"] = int(applied["containers"]) + 1
			"res_aust":
				add_container(-20)
				give_achievement("SAVE20")
				applied["containers"] = int(applied["containers"]) + 1
			"res_enginer":
				add_container(-30)
				give_achievement("SAVE20")
				applied["containers"] = int(applied["containers"]) + 1
	for currency in ["R", "G", "B"]:
		var gained := int(applied[currency])
		if gained > 0:
			_record_economy("gather", currency, gained)
	return applied


func open_container() -> Dictionary:
	## Conteneur positif : module du niveau indiqué (le type vient du tirage
	## d'amélioration, faute de champ type dans CONTAINERS). -30 = ingénieur,
	## -20 = extension du port, d'après getBoxType/addEnginer/increasePort.
	if containers.is_empty():
		return {"ok": false, "reason": "aucun conteneur"}
	var value := int(containers.pop_front())
	if value == -30:
		engineers += 1
		return {"ok": true, "kind": "engineer", "engineers": engineers}
	if value == -20:
		if port_size >= ProgressRules.MAX_PORT_SIZE:
			containers.push_front(value)
			return {"ok": false, "reason": "port déjà complet"}
		port_size += 1
		if port_size >= ProgressRules.MAX_PORT_SIZE:
			give_achievement("BUILD45")
		return {"ok": true, "kind": "port", "portSize": port_size}
	var award := ProgressRules.roll_award(self, maxi(0, value))
	if award.is_empty():
		containers.push_front(value)
		return {"ok": false, "reason": "aucune amélioration disponible"}
	var module := add_module(int(award["type"]), int(award["level"]), "store")
	if module == null:
		containers.push_front(value)
		return {"ok": false, "reason": error}
	# Une caisse qui donne une arme de niveau supérieur rend ce niveau acquis :
	# il est enregistré comme débloqué, sinon la proposition de fin de niveau
	# redemanderait le niveau que le joueur a déjà en main. L'ALIENGUN suit
	# maintenant la règle commune (récompense à partir du niveau 20).
	ProgressRules.unlock_module(self, module.type_id, module.level)
	if module.level >= ProgressRules.CATALOG_MAX_LEVEL:
		give_achievement("UPGRADE20")
	return {"ok": true, "kind": "module", "type": module.type_id, "level": module.level}


func buy_module(type_id: int, level: int) -> Dictionary:
	## ShopItem.onClick : prix du module en cristaux, ajout au stock.
	if ProgressRules.is_premium_type(type_id):
		return {"ok": false, "reason": "module premium : achat IAP non disponible"}
	if not ProgressRules.is_unlocked(self, type_id, level):
		return {"ok": false, "reason": "module non débloqué"}
	var price := int(catalog.stats_for(type_id, level).get("price", -1))
	if price < 0:
		return {"ok": false, "reason": "module absent du catalogue"}
	if crystals < price:
		return {"ok": false, "reason": "NOCRYSTALS", "price": price, "crystals": crystals}
	var module := add_module(type_id, level, "store")
	if module == null:
		return {"ok": false, "reason": error}
	crystals -= price
	if price > 0:
		_record_economy("buy", "crystal", -price, {"type": type_id, "level": level})
	return {"ok": true, "price": price, "moduleId": module.id, "crystals": crystals}


func craft_preview(red: int, green: int, blue: int) -> ShipModule:
	## Aperçu de CraftRoom.updateModule :
	## `Module.getNew(50, R+G+B-2, 0, 0, R+1, 95+25G, B, 5+2(R+G+B), 4(R+G+B))`.
	## Aucun état n'est modifié ; il faut au moins un cristal de chaque couleur.
	if catalog == null or red <= 0 or green <= 0 or blue <= 0:
		return null
	return catalog.make_module(50, red + green + blue - 2, "store", Vector2i(-1, -1),
		0, {"R": red, "G": green, "B": blue})


func craft_module(red: int, green: int, blue: int) -> Dictionary:
	## CraftRoom.go() : fabrique le module type 50 puis le range dans le stock.
	##
	## La limite d'ingénieurs de CraftRoom.canIncrease est évaluée AVANT chaque
	## incrément : `max(1,R) + max(1,G) + max(1,B) < engineers`. Avec R/G/B >= 1
	## chaque cristal compte pour un ingénieur, donc une répartition atteignable
	## ne dépasse jamais `engineers` ; la fabrication refuse au-delà.
	if red <= 0:
		return {"ok": false, "reason": "NEED_RC"}
	if green <= 0:
		return {"ok": false, "reason": "NEED_GC"}
	if blue <= 0:
		return {"ok": false, "reason": "NEED_BC"}
	var total := red + green + blue
	if total > engineers:
		return {"ok": false, "reason": "INGENERS", "total": total, "engineers": engineers}
	if red > crystals_r or green > crystals_g or blue > crystals_b:
		return {"ok": false, "reason": "NOCRYSTALS", "total": total}
	var preview := craft_preview(red, green, blue)
	if preview == null:
		return {"ok": false, "reason": error if not error.is_empty() else "module impossible"}
	var module := add_module(50, preview.level, "store", Vector2i(-1, -1), 0,
		{"R": red, "G": green, "B": blue})
	if module == null:
		return {"ok": false, "reason": error}
	crystals_r -= red
	crystals_g -= green
	crystals_b -= blue
	_record_economy("craft", "R", -red, {"level": module.level})
	_record_economy("craft", "G", -green, {"level": module.level})
	_record_economy("craft", "B", -blue, {"level": module.level})
	return {
		"ok": true,
		"moduleId": module.id,
		"level": module.level,
		"price": module.price,
		"stats": module.stats.duplicate(true),
		"engineersUsed": total,
		"crystalsR": crystals_r,
		"crystalsG": crystals_g,
		"crystalsB": crystals_b,
	}


func sell_preview(id: String) -> Dictionary:
	## Même décision que `sell_module`, sans rien retirer : les deux écrans
	## peuvent annoncer le prix exact ou la raison du refus avant le geste.
	var module := get_module(id)
	if module == null:
		return {"ok": false, "code": "not_found", "reason": "module introuvable"}
	if module.premium or ProgressRules.is_premium_type(module.type_id):
		return {"ok": false, "code": "premium", "reason": "Premium non revendable"}
	if module.location == "ship":
		## Acceptor vérifie le vaisseau après retrait : une cabine, du carburant
		## et de la capacité doivent subsister. On projette les totaux sans
		## toucher au vaisseau, avec la même validation que `validate_ship`.
		var projected := totals()
		projected["cabins"] = int(projected["cabins"]) - int(module.stat("control", 0))
		projected["fuel"] = int(projected["fuel"]) - int(module.stat("fuel", 0))
		projected["capacity"] = int(projected["capacity"]) - int(module.stat("capacity", 0))
		var validation := _validate_vital_totals(projected)
		if not bool(validation.get("ok", false)):
			return {
				"ok": false,
				"reason": str(validation.get("reason", "vaisseau invalide")),
				"code": str(validation.get("code", "")),
			}
	var paid := module.paid_price if module.paid_price > 0 else module.price
	return {"ok": true, "refund": ProgressRules.sell_price(paid), "price": module.price}


func sell_module(id: String) -> Dictionary:
	## Acceptor : floor(prix / 2 + 0,6), jamais pour un module premium.
	var quote := sell_preview(id)
	if not bool(quote.get("ok", false)):
		return {"ok": false, "reason": str(quote.get("reason", "module introuvable"))}
	var module := get_module(id)
	if module == null:
		return {"ok": false, "reason": "module introuvable"}
	var sold_type := module.type_id
	var sold_level := module.level
	if module.location == "ship":
		grid.remove(module.id)
	modules.erase(module.id)
	var refund := int(quote.get("refund", 0))
	crystals += refund
	if refund > 0:
		_record_economy("sell", "crystal", refund,
			{"type": sold_type, "level": sold_level})
	return {"ok": true, "refund": refund, "crystals": crystals, "module": module.name_key}


func credit_crystals(amount: int, kind: String, detail: Dictionary = {}) -> void:
	## Crédite des cristaux en traçant l'opération dans l'historique économique.
	## Les montants nuls ou négatifs et les types inconnus sont ignorés (aucune
	## écriture) pour que le solde et l'historique ne divergent jamais.
	if amount <= 0 or kind not in ECONOMY_KINDS:
		return
	crystals += amount
	_record_economy(kind, "crystal", amount, detail)


func _load_economy_history(data: Dictionary) -> void:
	## Lecture tolérante : les entrées inconnues ou mal formées sont ignorées,
	## la séquence repart au maximum valide et le plafond est réappliqué.
	economy_history.clear()
	economy_seq = 0
	var saved_seq: Variant = data.get("economySeq", 0)
	if typeof(saved_seq) in [TYPE_INT, TYPE_FLOAT] \
			and (typeof(saved_seq) == TYPE_INT or is_finite(float(saved_seq))):
		economy_seq = maxi(0, int(saved_seq))
	var raw: Variant = data.get("economyHistory", [])
	var last_seq := 0
	if typeof(raw) == TYPE_ARRAY:
		for value in raw:
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var entry := value as Dictionary
			var kind := str(entry.get("kind", ""))
			var currency := str(entry.get("currency", ""))
			if kind not in ECONOMY_KINDS or currency not in ECONOMY_CURRENCIES:
				continue
			var raw_amount: Variant = entry.get("amount", null)
			var raw_balance: Variant = entry.get("balance", null)
			if typeof(raw_amount) not in [TYPE_INT, TYPE_FLOAT] \
					or typeof(raw_balance) not in [TYPE_INT, TYPE_FLOAT]:
				continue
			if (typeof(raw_amount) == TYPE_FLOAT and not is_finite(float(raw_amount))) \
					or (typeof(raw_balance) == TYPE_FLOAT and not is_finite(float(raw_balance))):
				continue
			var amount := int(raw_amount)
			if amount == 0:
				continue
			var raw_seq: Variant = entry.get("seq", 0)
			var seq := 0
			if typeof(raw_seq) in [TYPE_INT, TYPE_FLOAT] \
					and (typeof(raw_seq) == TYPE_INT or is_finite(float(raw_seq))):
				seq = maxi(0, int(raw_seq))
			# Séquences normalisées : strictement croissantes et uniques, même
			# pour une sauvegarde corrompue (doublons ou valeurs manquantes).
			if seq <= 0:
				seq = maxi(economy_seq, last_seq) + 1
			elif seq <= last_seq:
				seq = last_seq + 1
			last_seq = seq
			economy_seq = maxi(economy_seq, seq)
			var raw_detail: Variant = entry.get("detail", {})
			var detail: Dictionary = _sanitize_economy_detail(raw_detail) \
				if typeof(raw_detail) == TYPE_DICTIONARY else {}
			economy_history.append({
				"seq": seq,
				"kind": kind,
				"currency": currency,
				"amount": amount,
				"balance": maxi(0, int(raw_balance)),
				"detail": detail,
			})
	economy_seq = maxi(economy_seq, last_seq)
	if economy_history.size() > ECONOMY_HISTORY_LIMIT:
		economy_history = economy_history.slice(
			economy_history.size() - ECONOMY_HISTORY_LIMIT)


func grant_award(type_id: int, level: int) -> Dictionary:
	## LevelCongrats.selectAvard : Hangar.unlockModule(type, niveau) seulement,
	## puis UPGRADE20 au niveau 20. Aucun Module.getNew / attachModule :
	## la victoire débloque l'amélioration, le joueur doit encore l'acheter.
	if type_id < 0 or level < 1:
		return {"ok": false, "code": "invalid", "reason": "récompense invalide"}
	if catalog.make_module(type_id, level) == null:
		return {"ok": false, "code": "missing_catalog", "reason": "récompense absente du catalogue"}
	var unlocked := ProgressRules.unlock_module(self, type_id, level)
	# Le trophée UPGRADE20 tire son nom du « niveau 20 » de l'original AS3 :
	# il est délivré au niveau 20 d'un module, pas au niveau cosmétique 10 du
	# vaisseau.
	if level >= ProgressRules.CATALOG_MAX_LEVEL:
		give_achievement("UPGRADE20")
	return {"ok": true, "type": type_id, "level": level, "unlocked": unlocked}


func achievement_target(name: String) -> int:
	return maxi(1, int(ACHIEVEMENT_TARGETS.get(name, 1)))


func achievement_progress(name: String) -> int:
	if bool(achievements.get(name, false)):
		return achievement_target(name)
	return clampi(int(achievement_counts.get(name, 0)), 0, achievement_target(name))


func give_achievement(name: String, amount: int = 1) -> bool:
	## AchievementButton.giveIt : le compteur n'avance que tant que le trophée
	## n'est pas obtenu, puis le trophée est validé au seuil `countToGive`.
	if name.is_empty() or amount <= 0 or bool(achievements.get(name, false)):
		return false
	var target := achievement_target(name)
	var count := mini(target, achievement_progress(name) + amount)
	achievement_counts[name] = count
	if count < target:
		return false
	achievements[name] = true
	achievement_earned.emit(name)
	return true
