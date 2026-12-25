extends "res://scripts/ship/ship_state_progress.gd"
## Sauvegarde de ShipState : dictionnaire, migration, lecture/écriture atomique,
## export texte et import AS3.


func to_dict() -> Dictionary:
	var entries: Array = []
	for module in modules.values():
		entries.append(module.to_dict())
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _id_number(str(a["id"])) < _id_number(str(b["id"])))
	return {
		"schema": SCHEMA,
		"saveVersion": SAVE_VERSION,
		"portSize": port_size,
		"shipLevel": ship_level,
		"crystals": crystals,
		"crystalsR": crystals_r,
		"crystalsG": crystals_g,
		"crystalsB": crystals_b,
		"engineers": engineers,
		"level": {"x": current_level.x, "y": current_level.y},
		"completed": {"x": completed_level.x, "y": completed_level.y},
		"maxCompleted": max_completed_level,
		"levels": completed_levels.duplicate(true),
		"levelResources": _level_resources.duplicate(true),
		"unlockedModules": unlocked_modules.duplicate(true),
		"containers": containers.duplicate(),
		"achievements": achievements.duplicate(true),
		"achievementCounts": achievement_counts.duplicate(true),
		"tries": tries,
		"score": score,
		"farmBestWave": farm_best_wave,
		"farmRuns": farm_runs,
		"farmBestCombo": farm_best_combo,
		"farmTotalCrystals": farm_total_crystals,
		"dailyChallenge": {
			"date": daily_date,
			"attempted": daily_attempted,
			"wave": daily_wave,
			"combo": daily_combo,
			"reward": daily_reward,
			"extracted": daily_extracted,
			"runs": daily_runs,
			"bestWave": daily_best_wave,
		},
		"shipConfigs": ship_configs.duplicate(true),
		"economyHistory": economy_history.duplicate(true),
		"economySeq": economy_seq,
		"battleRecords": battle_records.duplicate(true),
		"battleCareer": battle_career_dict(),
		"pendingReward": pending_reward.duplicate(true),
		"accessibility": touch_settings(),
		"nextId": next_id,
		"modules": entries,
	}


func to_json(indent: String = "  ") -> String:
	return JSON.stringify(to_dict(), indent, false)


static func migrate_save(data: Dictionary) -> Dictionary:
	## Migration explicite des sauvegardes antérieures vers `SAVE_VERSION`.
	## Version 1 → 2 : ajout des retours haptiques (actifs par défaut) et des
	## trois modes de joystick. Version 3 : profils graphiques et limite FPS.
	## Version 4 : défi quotidien et trois configurations de vaisseau. Les champs
	## absents gardent leur valeur par défaut, aucune progression n'est modifiée.
	var out := data.duplicate(true)
	var version := int(out.get("saveVersion", 1))
	if version < 1:
		version = 1
	var raw_accessibility: Variant = out.get("accessibility", {})
	var accessibility: Dictionary = raw_accessibility \
		if typeof(raw_accessibility) == TYPE_DICTIONARY else {}
	if version <= 1:
		if not accessibility.has("haptics"):
			accessibility["haptics"] = true
	if version <= 2:
		# Version 3 : trois profils graphiques et limite 30/60 FPS.
		if not accessibility.has("effectsQuality"):
			accessibility["effectsQuality"] = "low" \
				if App.saved_flag(accessibility.get("reducedEffects"), false) else "high"
		if not accessibility.has("fpsCap"):
			accessibility["fpsCap"] = 60
	if version <= 2:
		out["accessibility"] = accessibility
	if version <= 3:
		if typeof(out.get("shipConfigs", null)) != TYPE_ARRAY:
			out["shipConfigs"] = [{}, {}, {}]
		if typeof(out.get("dailyChallenge", null)) != TYPE_DICTIONARY:
			out["dailyChallenge"] = {
				"date": "",
				"attempted": false,
				"wave": 0,
				"combo": 0,
				"reward": 0,
				"extracted": false,
				"runs": 0,
				"bestWave": 0,
			}
	if version <= 4:
		if typeof(out.get("battleRecords", null)) != TYPE_DICTIONARY:
			out["battleRecords"] = {}
		if typeof(out.get("battleCareer", null)) != TYPE_DICTIONARY:
			out["battleCareer"] = {}
	if version <= 5:
		if typeof(out.get("economyHistory", null)) != TYPE_ARRAY:
			out["economyHistory"] = []
		if typeof(out.get("economySeq", null)) not in [TYPE_INT, TYPE_FLOAT]:
			out["economySeq"] = 0
	out["saveVersion"] = SAVE_VERSION
	return out


func _from_dict_in_place(data: Dictionary) -> bool:
	clear()
	port_size = clampi(int(data.get("portSize", 13)), 1, 45)
	crystals = maxi(0, int(data.get("crystals", 0)))
	if not _load_progress(data):
		return false
	_load_daily_challenge(data.get("dailyChallenge", {}))
	_load_economy_history(data)
	_load_battle_records(data)
	_load_ship_configs(data.get("shipConfigs", []))
	if not _load_pending_reward(data.get("pendingReward", {})):
		return false
	if not _load_level_resources(data.get("levelResources", {})):
		return false
	var raw_entries: Variant = data.get("modules", [])
	if typeof(raw_entries) != TYPE_ARRAY:
		error = "liste de modules invalide"
		return false
	var entries: Array = raw_entries
	var max_paid_price := catalog.max_price() if catalog != null else 0
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			error = "entrée de module invalide"
			return false
		var entry: Dictionary = value
		var raw_type: Variant = entry.get("type", -1)
		var raw_level: Variant = entry.get("level", 1)
		if not ModuleCatalog.is_finite_integer(raw_type) or not ModuleCatalog.is_finite_integer(raw_level):
			error = "type ou niveau de module invalide"
			return false
		var type_id := int(raw_type)
		var level := int(raw_level)
		var raw_crafted: Variant = entry.get("crafted", {})
		if typeof(raw_crafted) != TYPE_DICTIONARY:
			error = "statistiques de module invalides"
			return false
		var crafted: Dictionary = raw_crafted
		var location := str(entry.get("location", "store"))
		if location != "ship" and location != "store":
			error = "emplacement de module inconnu : %s" % location
			return false
		var raw_cell: Variant = entry.get("cell", [-1, -1])
		if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2 \
				or not ModuleCatalog.is_finite_integer((raw_cell as Array)[0]) \
				or not ModuleCatalog.is_finite_integer((raw_cell as Array)[1]):
			error = "coordonnées de module invalides"
			return false
		var cell_array: Array = raw_cell
		var raw_rotation: Variant = entry.get("rotation", 0)
		if not ModuleCatalog.is_finite_integer(raw_rotation):
			error = "orientation de module invalide"
			return false
		var rotation := int(raw_rotation)
		if rotation < 0 or rotation > 270 or rotation % 90 != 0:
			error = "orientation de module invalide"
			return false
		var module := catalog.make_module(type_id, level, location,
			Vector2i(-1, -1), rotation, crafted)
		if module == null:
			error = "module impossible à reconstruire : type %d niveau %d" % [type_id, level]
			return false
		var raw_paid: Variant = entry.get("paidPrice", module.price)
		if not ModuleCatalog.is_finite_integer(raw_paid) or int(raw_paid) < 0 \
				or int(raw_paid) > max_paid_price:
			error = "prix payé invalide"
			return false
		module.paid_price = int(raw_paid)
		module.id = str(entry.get("id", "m%d" % next_id))
		if module.id.is_empty() or modules.has(module.id):
			error = "identifiant de module dupliqué : %s" % module.id
			return false
		module.cell = Vector2i(int(cell_array[0]), int(cell_array[1]))
		module.location = location
		module.rotation = rotation
		if module.location == "ship":
			var placed := grid.place(module.id, module.cell, module.footprint,
				module.rotation, module.allowed_rotations)
			if not bool(placed.get("ok", false)):
				error = "sauvegarde incohérente : " + str(placed.get("reason", "collision"))
				return false
		modules[module.id] = module
		next_id = maxi(next_id, _id_number(module.id) + 1)
	next_id = maxi(next_id, int(data.get("nextId", 1)))
	# Les sauvegardes antérieures n'ont pas `shipLevel` : le vaisseau repart au
	# niveau 1. Le niveau du vaisseau ne touche jamais aux modules chargés :
	# chacun garde son propre niveau et ses statistiques de catalogue.
	ship_level = clampi(int(data.get("shipLevel", 1)), 1, MAX_SHIP_LEVEL)
	if not is_valid():
		var valid := validate_ship()
		error = str(valid.get("reason", "vaisseau invalide"))
		return false
	return true


static func _newer_candidate(a: String, b: String) -> bool:
	var a_time := FileAccess.get_modified_time(App.absolute_path(a))
	var b_time := FileAccess.get_modified_time(App.absolute_path(b))
	if a_time == b_time:
		# Ordre strict, y compris si les deux fichiers portent le même suffixe.
		var priority := {".reset": 0, ".prev": 1, ".bak": 2}
		return int(priority.get("." + a.get_extension(), 3)) < int(priority.get("." + b.get_extension(), 3))
	return a_time > b_time


static func _save_key(path: String) -> String:
	## Comparaison de chemins indépendante du séparateur et de la casse Windows.
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path).simplify_path().to_lower()
	if path.is_absolute_path():
		return path.simplify_path().to_lower()
	return ProjectSettings.globalize_path("res://" + path).simplify_path().to_lower()


static func is_save_protected(path: String) -> bool:
	## Une protection devient caduque si l'utilisateur ou un test supprime les
	## deux fichiers : un nouveau profil peut alors être enregistré.
	var key := _save_key(path)
	if not _protected_saves.has(key):
		return false
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		_protected_saves.erase(key)
		return false
	return true


func _persist_recovered_profile(path: String) -> bool:
	## Le secours est valide mais le principal manque ou est corrompu. On
	## reconstruit les deux copies pour qu'un repli ultérieur ne revienne pas
	## à l'état incomplet. Le secours n'est remplacé qu'après le principal.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		push_warning("[ShipState] profil réel non réparé en mode test")
		return false
	var json_text := to_json() + "\n"
	if not _rewrite_recovered_save(path, json_text):
		return false
	# Le temporaire d'origine reste intact durant toute la réparation.
	# Une fois la cible restaurée, ne jamais relire ce temporaire obsolète.
	if FileAccess.file_exists(path + ".tmp"):
		DirAccess.remove_absolute(App.absolute_path(path + ".tmp"))
	if not _rewrite_recovered_save(path + ".bak", json_text):
		push_warning("[ShipState] secours non réécrit")
		return false
	return true


func _finish_write(file: FileAccess, contents: String, temporary: String) -> bool:
	# Un disque plein ne doit jamais provoquer la rotation des copies.
	var written := file.store_string(contents)
	file.flush()
	var complete := written and file.get_error() == OK \
		and file.get_position() == contents.to_utf8_buffer().size()
	file.close()
	if not complete:
		DirAccess.remove_absolute(temporary)
		error = "écriture incomplète : %s" % temporary.get_file()
	return complete


func _rewrite_recovered_save(path: String, json_text: String) -> bool:
	## Remplace une copie sans supprimer l'ancienne avant le renommage : une
	## coupure laisse soit l'ancienne copie, soit la nouvelle, jamais un trou.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		push_warning("[ShipState] profil réel non réparé en mode test")
		return false
	var temporary := path + ".repair"
	## `.prev` est l'archive interne du writer et ne doit jamais être
	## supprimée avant le succès final.
	var previous := path + ".prev"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("[ShipState] réparation impossible : écriture temporaire")
		return false
	if not _finish_write(file, json_text, temporary):
		return false
	# Si le fichier .prev est le dernier profil valide, ne pas l'écraser
	# avant publication. Le fichier utilisé lors du renommage est distinct.
	if FileAccess.file_exists(previous):
		previous = path + ".repair.prev"
	if FileAccess.file_exists(path):
		var archive_error := DirAccess.rename_absolute(path, previous)
		if archive_error != OK:
			push_warning("[ShipState] réparation impossible : %s" % error_string(archive_error))
			DirAccess.remove_absolute(temporary)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, path)
	if rename_error != OK:
		if FileAccess.file_exists(previous):
			DirAccess.rename_absolute(previous, path)
		push_warning("[ShipState] réparation impossible : %s" % error_string(rename_error))
		DirAccess.remove_absolute(temporary)
		return false
	if FileAccess.file_exists(previous):
		DirAccess.remove_absolute(previous)
	return true


func save_reset_to_file(path: String, force := false) -> bool:
	## Variante utilisée après une victoire finale. Un marqueur `.reset` est
	## écrit avant le `.tmp` : même si le processus est tué pendant l'écriture
	## du profil principal, le prochain démarrage sait que le profil neuf doit
	## gagner. L'écriture normale déplace l'ancien profil dans `.bak` ; le
	## secours est ensuite remplacé par le profil reset pour éviter qu'une
	## corruption ultérieure ne ressuscite l'ancienne progression.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		error = "réinitialisation du profil réel interdite pendant les tests"
		return false
	if is_save_protected(path) and not force:
		error = "sauvegarde illisible conservée : réinitialisation refusée"
		return false
	if not _write_reset_marker(path):
		return false
	if not save_to_file(path, force, true):
		return false
	if not _mirror_reset_backup(path):
		return false
	if not _clear_reset_marker(path):
		return false
	return true


func _candidate_is_fresh(path: String, marker: String) -> bool:
	## Le marqueur n'est prioritaire que s'il a été écrit après le profil
	## principal. Sans profil principal (kill pendant le reset), il gagne.
	var absolute_profile := App.absolute_path(path)
	var absolute_marker := App.absolute_path(marker)
	if not FileAccess.file_exists(absolute_profile):
		return true
	var profile_time := FileAccess.get_modified_time(absolute_profile)
	var marker_time := FileAccess.get_modified_time(absolute_marker)
	return marker_time >= profile_time


func _write_reset_marker(path: String) -> bool:
	var absolute := App.absolute_path(path)
	var marker := absolute + ".reset"
	var temporary := marker + ".tmp"
	if FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		error = "marqueur de reset impossible : %s" % path
		return false
	if not _finish_write(file, to_json() + "\n", temporary):
		return false
	if FileAccess.file_exists(marker):
		var remove_error := DirAccess.remove_absolute(marker)
		if remove_error != OK:
			DirAccess.remove_absolute(temporary)
			error = "ancien marqueur de reset non remplaçable : %s" % error_string(remove_error)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, marker)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary)
		error = "marqueur de reset non finalisé : %s" % error_string(rename_error)
		return false
	return true


func _clear_reset_marker(path: String) -> bool:
	var absolute: String = App.absolute_path(path)
	for suffix in [".reset", ".reset.tmp"]:
		var marker: String = absolute + str(suffix)
		if FileAccess.file_exists(marker):
			var remove_error := DirAccess.remove_absolute(marker)
			if remove_error != OK:
				error = "marqueur de reset non supprimable : %s" % error_string(remove_error)
				return false
	return true


func _mirror_reset_backup(path: String) -> bool:
	var absolute := App.absolute_path(path)
	var backup := absolute + ".bak"
	var temporary := absolute + ".bak.tmp"
	if FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		error = "copie de secours impossible : %s" % path
		return false
	if not _finish_write(file, to_json() + "\n", temporary):
		return false
	if FileAccess.file_exists(backup):
		var remove_error := DirAccess.remove_absolute(backup)
		if remove_error != OK:
			DirAccess.remove_absolute(temporary)
			error = "ancienne copie de secours non remplaçable : %s" % error_string(remove_error)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, backup)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary)
		error = "copie de secours non finalisée : %s" % error_string(rename_error)
		return false
	error = ""
	return true


func export_code() -> Dictionary:
	## Produit un code texte autonome (base64 compressé) contenant le profil
	## complet, sa version de schéma et une somme d'intégrité. Le code peut être
	## copié dans le presse-papiers, un message ou un fichier sans dépendre du
	## chemin de sauvegarde local.
	var payload := {
		"format": EXPORT_FORMAT,
		"version": EXPORT_VERSION,
		"saveVersion": SAVE_VERSION,
		"createdAt": Time.get_datetime_string_from_system(true),
		"data": to_dict(),
	}
	var json_bytes := JSON.stringify(payload, "", false).to_utf8_buffer()
	var encoded := Marshalls.raw_to_base64(json_bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	var checksum := encoded.sha256_text().substr(0, 16)
	return {
		"ok": true,
		"code": EXPORT_PREFIX + checksum + ":" + encoded,
		"checksum": checksum,
		"payloadBytes": json_bytes.size(),
		"saveVersion": SAVE_VERSION,
	}


func save_to_file(path: String, force := false, keep_reset_marker := false) -> bool:
	## Écriture atomique : le JSON complet est d'abord écrit dans `.tmp`, puis
	## remplacé. Une fermeture pendant l'écriture ne peut pas tronquer le profil.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		error = "écriture du profil réel interdite pendant les tests"
		return false
	if is_save_protected(path):
		if not force:
			error = "sauvegarde illisible conservée : écriture refusée"
			return false
		_archive_unreadable(path)
		_protected_saves.erase(_save_key(path))
	var absolute := App.absolute_path(path)
	var directory := absolute.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var temporary := absolute + ".tmp"
	var backup := absolute + ".bak"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		error = "écriture impossible : %s" % path
		return false
	if not _finish_write(file, to_json() + "\n", temporary):
		return false
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(backup)
		var backup_error := DirAccess.rename_absolute(absolute, backup)
		if backup_error != OK:
			error = "sauvegarde précédente non déplaçable : %s" % error_string(backup_error)
			DirAccess.remove_absolute(temporary)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, absolute)
	if rename_error != OK:
		error = "remplacement atomique impossible : %s" % error_string(rename_error)
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, absolute)
		DirAccess.remove_absolute(temporary)
		return false
	# Le .bak reste en place : il sert de secours si le fichier principal
	# devient illisible après une fermeture brutale. Le profil est déjà écrit ;
	# un simple échec de suppression du marqueur ne doit pas faire croire à
	# l'appelant que la sauvegarde a échoué. On réécrit alors le marqueur avec
	# le profil courant pour qu'il ne puisse pas ressusciter un état antérieur.
	if not keep_reset_marker and not _clear_reset_marker(path):
		push_warning("[ShipState] marqueur de reset non supprimé ; marqueur aligné sur le profil")
		_write_reset_marker(path)
	error = ""
	return true


func _archive_unreadable(path: String) -> void:
	## Réinitialisation explicitement demandée : on garde une copie des fichiers
	## illisibles avant que l'écriture atomique ne les remplace.
	for source_value in [path, path + ".bak"]:
		var source := str(source_value)
		if not FileAccess.file_exists(source):
			continue
		var target := source + ".corrupt"
		if FileAccess.file_exists(target):
			continue
		var input := FileAccess.open(source, FileAccess.READ)
		if input == null:
			continue
		var content := input.get_as_text()
		input.close()
		var output := FileAccess.open(target, FileAccess.WRITE)
		if output == null:
			continue
		output.store_string(content)
		output.flush()
		output.close()


func export_as3_ship() -> String:
	var entries: Array = []
	for module in get_ship_modules():
		var text := "%d,%d" % [module.type_id, module.level]
		if module.type_id == 50:
			## Les PV exportés sont ceux du catalogue du module fabriqué : le
			## niveau du vaisseau ne modifie jamais ses statistiques.
			var base_stats := catalog.stats_for(module.type_id, module.level, module.crafted)
			text += ",%d,%d,%d,%d,%d" % [
				int(base_stats.get("damage", 0)), int(base_stats.get("range", 0)),
				int(base_stats.get("bulletsCount", 0)), int(base_stats.get("HP", 0)),
				int(base_stats.get("price", module.price)),
			]
		text += ",%d,%d" % [module.cell.x, module.cell.y]
		entries.append({"text": text, "cell": module.cell})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: Vector2i = a["cell"]
		var cb: Vector2i = b["cell"]
		if ca.y == cb.y:
			return ca.x < cb.x
		return ca.y < cb.y)
	var result: Array = []
	for entry in entries:
		result.append(str(entry["text"]))
	return "#".join(result)


func _import_as3_in_place(text: String) -> bool:
	clear()
	if text.strip_edges().is_empty():
		error = "sauvegarde AS3 vide"
		return false
	for raw in text.split("#"):
		if raw.strip_edges().is_empty():
			continue
		var parts := raw.split(",")
		if parts.size() < 4:
			error = "entrée AS3 incomplète : %s" % raw
			return false
		for index in range(parts.size()):
			parts[index] = parts[index].strip_edges()
		var crafted: Dictionary = {}
		var cell_offset := 2
		if not parts[0].is_valid_int() or not parts[1].is_valid_int():
			error = "entrée AS3 invalide : %s" % raw
			return false
		var type_id := int(parts[0])
		var level := int(parts[1])
		if type_id == 50:
			if parts.size() < 9:
				error = "module fabriqué AS3 incomplet"
				return false
			for index in range(2, 9):
				if not parts[index].is_valid_int():
					error = "module fabriqué AS3 invalide : %s" % raw
					return false
			crafted = {
				"damage": int(parts[2]), "range": int(parts[3]),
				"bulletsCount": int(parts[4]), "HP": int(parts[5]),
				"price": int(parts[6]),
			}
			cell_offset = 7
		if not parts[cell_offset].is_valid_int() \
				or not parts[cell_offset + 1].is_valid_int():
			error = "cellule AS3 invalide : %s" % raw
			return false
		var cell := Vector2i(int(parts[cell_offset]), int(parts[cell_offset + 1]))
		var module := add_module(type_id, level, "ship", cell, 0, crafted)
		if module == null:
			error = "import AS3 impossible pour %s" % raw
			return false
	if not is_valid():
		var valid := validate_ship()
		error = str(valid.get("reason", "vaisseau AS3 invalide"))
		return false
	return true
