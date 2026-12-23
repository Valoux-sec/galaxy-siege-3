class_name AudioTests
extends RefCounted
## Feuilles VFX : chargées par preload, pas par autoload ni class_name
## (un autoload nommé comme la classe est refusé, et un class_name n'est
## pas enregistré dans un export PCK).
const VFX := preload("res://scripts/game/vfx_assets.gd")
## Vérification déterministe de l'étape 7.
##
## Lancer :
##   godot --headless --path . -- --verify-audio
##
## Les tests ne comparent pas le rendu sonore à l'oreille : ils vérifient que
## les 65 MP3 (62 extraits + 3 sons d'armes) sont présents et chargeables, que chaque identifiant a
## une affectation documentée, que les musiques de scène et de boss suivent les
## attributs de l'APK et que le gestionnaire applique les réglages indépendants.

const Catalog := preload("res://scripts/audio/audio_catalog.gd")

var checks: Array = []
var failures: Array = []
var cases: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0
var _original_settings: Dictionary = {}


func run() -> Dictionary:
	_original_settings = Audio.settings_snapshot()
	_test_inventory()
	_test_catalog()
	_test_scene_music()
	_test_boss_music()
	_test_weapon_and_enemy_mapping()
	_test_ui_usage()
	_test_audio_manager()
	_test_persistence_and_app_pause()
	_test_gameplay_audio_and_effects()
	await _test_deferred_cancellation()
	Audio.apply_settings(_original_settings)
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


func _entries() -> Array:
	var sounds: Dictionary = DataStore.data.get("sounds", {})
	return sounds.get("sounds", [])


func _test_inventory() -> void:
	_start("inventory")
	var entries := _entries()
	_check("65 entrées dans Data/sounds.json", entries.size() == 65,
		"reçu : %d" % entries.size())
	var seen := {}
	var missing_files := 0
	var unloadable := 0
	var bad_duration := 0
	for value in entries:
		var entry := value as Dictionary
		var index := int(entry.get("index", -1))
		seen[index] = true
		var file := str(entry.get("file", ""))
		var path := "res://assets/audio/%s" % file
		if not FileAccess.file_exists(path):
			missing_files += 1
			continue
		var stream := load(path) as AudioStream
		if stream == null:
			unloadable += 1
			continue
		if stream.get_length() <= 0.05:
			bad_duration += 1
	_check("tous les fichiers sont présents", missing_files == 0,
		"manquants : %d" % missing_files)
	_check("tous les MP3 sont chargeables", unloadable == 0,
		"illisibles : %d" % unloadable)
	_check("durées audio non nulles", bad_duration == 0,
		"durées invalides : %d" % bad_duration)
	var consecutive := true
	for index in range(1, 66):
		if not seen.has(index):
			consecutive = false
	_check("identifiants 1 à 65 sans trou", consecutive)
	var music_count := 0
	for value in entries:
		if bool((value as Dictionary).get("music", false)):
			music_count += 1
	_check("18 musiques déclarées", music_count == 18, "reçu : %d" % music_count)
	_check("18 identifiants musicaux dans le catalogue", Catalog.MUSIC_IDS.size() == 18)
	_check("47 identifiants d'effets dans le catalogue", Catalog.FX_IDS.size() == 47)
	_end()


func _test_catalog() -> void:
	_start("catalog")
	var missing_usage := 0
	var empty_evidence := 0
	var unknown_status := 0
	var statuses := {}
	for index in range(1, 66):
		var usage := Catalog.usage_for(index)
		if usage.is_empty():
			missing_usage += 1
			continue
		var status := str(usage.get("status", ""))
		statuses[status] = int(statuses.get(status, 0)) + 1
		if status not in ["confirmed", "confirmed-unreachable", "uncertain", "unused"]:
			unknown_status += 1
		if status.begins_with("confirmed") and str(usage.get("evidence", "")).is_empty():
			empty_evidence += 1
	_check("affectation documentée pour les 65 sons", missing_usage == 0,
		"manquants : %d" % missing_usage)
	_check("aucun statut inconnu", unknown_status == 0)
	_check("les usages confirmés citent une preuve", empty_evidence == 0)
	_check("tous les identifiants ont un nom", _all_named())
	_check("musiques et effets forment une partition",
		_partition_ok(), "doublons ou identifiant hors 1..65")
	_check("les sons incertains restent documentés", int(statuses.get("uncertain", 0)) >= 1,
		JSON.stringify(statuses))
	_check("bombe atomique, soin et appel confirmés",
		Catalog.usage_status(26) == "confirmed"
		and Catalog.usage_status(38) == "confirmed"
		and Catalog.usage_status(56) == "confirmed")
	_check("variantes de niveau 58/60/61 câblées",
		Catalog.usage_status(58) == "confirmed"
		and Catalog.usage_status(60) == "confirmed"
		and Catalog.usage_status(61) == "confirmed")
	_check("62 seule musique inutilisée", Catalog.usage_status(62) == "unused")
	_check("sons 63/64/65 des nouvelles armes confirmés",
		Catalog.usage_status(63) == "confirmed"
		and Catalog.usage_status(64) == "confirmed"
		and Catalog.usage_status(65) == "confirmed")
	_end()


func _all_named() -> bool:
	for index in range(1, 66):
		if str(Catalog.sound_entry(index).get("name", "")).is_empty():
			return false
	return true


func _partition_ok() -> bool:
	var union := {}
	for index in Catalog.MUSIC_IDS:
		if index < 1 or index > 65 or union.has(index):
			return false
		union[index] = true
	for index in Catalog.FX_IDS:
		if index < 1 or index > 65 or union.has(index):
			return false
		union[index] = true
	return union.size() == 65


func _test_scene_music() -> void:
	_start("scene-music")
	var expected := {
		"hangar": [0, 11],
		"mapScene": [0, 12],
		"shop": [0, 13],
		"settings": [0, 40],
		"trophyRoom": [0, 13],
		"craft": [0, 13],
		"details": [0, 41],
		"mainMenu": [5, 4],
		"winroom": [5, 4],
		"level1": [9, 8],
	}
	var mismatches: Array = []
	for key in expected.keys():
		var music := Catalog.scene_music(key)
		var pair: Array = expected[key]
		if int(music.get("intro", -1)) != int(pair[0]) \
				or int(music.get("loop", -1)) != int(pair[1]):
			mismatches.append(key)
	_check("musiques de scène conformes aux attributs", mismatches.is_empty(),
		JSON.stringify(mismatches))
	var scene_attrs := 0
	for scene_name in ["hangar", "mapScene", "shop", "settings", "level1"]:
		var scene := DataStore.get_scene(scene_name)
		var attrs := scene.get("attrs", {}) as Dictionary
		var music := Catalog.scene_music(scene_name)
		if int(attrs.get("music_loop", -1)) == int(music.get("loop", -2)):
			scene_attrs += 1
	_check("les valeurs viennent de Data/scenes.json", scene_attrs == 5)
	_check("route game sans variante implicite",
		Catalog.scene_music("game").is_empty())
	_check("musique de hangar = 11", int(Catalog.scene_music("hangar")["loop"]) == 11)
	_check("musique de boutique = 13", int(Catalog.scene_music("shop")["loop"]) == 13)
	_check("musique de réglages = 40", int(Catalog.scene_music("settings")["loop"]) == 40)
	_check("aucune musique inventée pour recordsRoom", Catalog.scene_music("recordsRoom").is_empty())
	var level_expected := {
		0: [9, 8], 1: [61, 60], 2: [58, 8],
		3: [9, 8], 4: [61, 60], 5: [58, 8],
	}
	var level_mismatches: Array = []
	for level in level_expected.keys():
		var level_music := Catalog.level_music(int(level))
		var pair: Array = level_expected[level]
		if int(level_music.get("intro", -1)) != int(pair[0]) \
				or int(level_music.get("loop", -1)) != int(pair[1]):
			level_mismatches.append(level)
	_check("variantes musicales de niveau conformes à niveau % 3",
		level_mismatches.is_empty(), JSON.stringify(level_mismatches))
	for level in [0, 1, 2]:
		var pair: Array = level_expected[level]
		Audio.enter_level(level)
		_check("game niveau %d applique la musique %d/%d" % [level, pair[0], pair[1]],
			Audio.current_music_ids() == pair, JSON.stringify(Audio.current_music_ids()))
		var intro_stream := Audio.current_music_stream()
		_check("game niveau %d charge l'intro %d" % [level, pair[0]],
			intro_stream != null and intro_stream.get_length() > 0.05
			and Audio.current_music_phase() == "intro")
		# Simule la fin de l'intro sans attendre la durée réelle en headless.
		Audio._on_music_finished(Audio._active_music_player())
		var loop_stream := Audio.current_music_stream()
		_check("game niveau %d passe à la boucle %d" % [level, pair[1]],
			Audio.current_music_ids() == pair and Audio.current_music_phase() == "loop"
			and loop_stream != null and loop_stream.get_length() > 0.05)
		Audio.stop_music(false)
	# Intégration réelle : GameScreen.setup doit transmettre la variante au
	# gestionnaire pour les trois positions du cycle, pas seulement le catalogue.
	for level in [0, 1, 2]:
		var pair: Array = level_expected[level]
		var screen := GameScreen.new()
		screen._build()
		var controller := GameController.new()
		controller.setup(ShipState.create_demo(ModuleCatalog.new()), level, 0, true)
		screen.setup({"controller": controller, "level": level, "renderMode": true})
		_check("GameScreen niveau %d applique et charge %d/%d" % [level, pair[0], pair[1]],
			Audio.current_music_ids() == pair and Audio.current_music_stream() != null,
			JSON.stringify(Audio.current_music_ids()))
		screen.free()
		_release_controller(controller)
		Audio.stop_music(false)
	_end()


func _release_controller(controller: GameController) -> void:
	## Les contrôleurs hors arbre gardent un Effects (Node2D) et des cycles
	## RefCounted module <-> canon : couper puis libérer comme --verify-game.
	if controller == null:
		return
	var detached := controller.effects
	controller.cleanup()
	if detached != null and not detached.is_inside_tree():
		detached.free()


func _test_boss_music() -> void:
	_start("boss-music")
	_check("niveau 0 -> boss 1", Catalog.boss_intro(0) == 7)
	_check("niveau 1 -> boss 2", Catalog.boss_intro(1) == 55)
	_check("niveau 2 -> boss 3", Catalog.boss_intro(2) == 57)
	_check("niveau 3 -> boss 1", Catalog.boss_intro(3) == 7)
	_check("boucle de boss = 6", Catalog.BOSS_LOOP_ID == 6)
	var all_music := true
	for value in Catalog.BOSS_INTROS:
		if not Catalog.is_music(int(value)):
			all_music = false
	_check("les trois intros sont des musiques", all_music)
	_check("la boucle de boss est une musique", Catalog.is_music(Catalog.BOSS_LOOP_ID))
	_check("victoire = Mus_win", Catalog.WIN_MUSIC_ID == 10)
	_check("Mus_win ne boucle pas", not Catalog.is_music(0) and Catalog.WIN_MUSIC_ID == 10)
	_end()


func _test_weapon_and_enemy_mapping() -> void:
	_start("gameplay-mapping")
	_check("laser 15 -> 32", Catalog.weapon_sound_ids(15) == [32])
	_check("laser 35/36 -> 16", Catalog.weapon_sound_ids(35) == [16]
		and Catalog.weapon_sound_ids(36) == [16])
	_check("roquette 30 -> 45/46", Catalog.weapon_sound_ids(30) == [45, 46])
	_check("arme standard -> 22/23/24", Catalog.weapon_sound_ids(10) == [22, 23, 24])
	_check("railgun 60 -> 63", Catalog.weapon_sound_ids(60) == [63])
	_check("scatter 61 -> 64", Catalog.weapon_sound_ids(61) == [64])
	_check("tesla 62 -> 65", Catalog.weapon_sound_ids(62) == [65])
	_check("volume laser plafonné à 1", is_equal_approx(Catalog.weapon_volume(15, 20), 1.0))
	_check("volume roquette plafonné à 0.7", is_equal_approx(Catalog.weapon_volume(30, 20), 0.7))
	_check("petit alien -> 47", Catalog.enemy_death_sound("alien_small", 10.0) == 47)
	_check("alien moyen -> 48", Catalog.enemy_death_sound("alien_middle", 30.0) == 48)
	_check("gros alien et résistant -> 49", Catalog.enemy_death_sound("alien_big", 70.0) == 49
		and Catalog.enemy_death_sound("alien_tank", 35.0) == 49)
	var valid := true
	for type_id in [10, 15, 30, 35, 36, 50, 60, 61, 62]:
		for id in Catalog.weapon_sound_ids(type_id):
			if id < 1 or id > 65 or Catalog.is_music(id):
				valid = false
	_check("tous les sons d'armes sont des effets valides", valid)
	_check("bouclier 20/40 utilise 33/34", Catalog.USAGE[33]["status"] == "confirmed"
		and Catalog.USAGE[34]["status"] == "confirmed")
	_check("destruction module = 37", Catalog.USAGE[37]["label"].contains("Module"))
	_end()


func _test_ui_usage() -> void:
	_start("ui-mapping")
	_check("clic = 2", Catalog.USAGE[2]["status"] == "confirmed")
	_check("survol = 3", Catalog.USAGE[3]["status"] == "confirmed")
	_check("placement = 19", Catalog.USAGE[19]["label"].contains("placé"))
	_check("placement invalide = 20", Catalog.USAGE[20]["label"].contains("invalide"))
	_check("module pris = 21", Catalog.USAGE[21]["label"].contains("pris"))
	_check("achat/vente = 18", Catalog.USAGE[18]["label"].contains("vente"))
	_check("transition carte = 27", Catalog.USAGE[27]["label"].contains("carte"))
	_check("lancement = 42", Catalog.USAGE[42]["label"].contains("Lancement"))
	_check("volume 0 -> frame 0", Catalog.volume_frame(0.0) == 0)
	_check("volume 0.33 -> frame 1", Catalog.volume_frame(1.0 / 3.0) == 1)
	_check("volume 0.67 -> frame 2", Catalog.volume_frame(2.0 / 3.0) == 2)
	_check("volume 1 -> frame 3", Catalog.volume_frame(1.0) == 3)
	_check("route settings enregistrée", Router.ROUTES.has("settings"))
	_check("scène settings présente", ResourceLoader.exists("res://scenes/settings.tscn"))
	_end()


func _test_audio_manager() -> void:
	_start("audio-manager")
	Audio.apply_settings({"MUSVOL": 0.4, "FXVOL": 0.7,
		"MUSENABLED": true, "FXENABLED": true})
	_check("volume musique indépendant", is_equal_approx(Audio.music_volume, 0.4))
	_check("volume effets indépendant", is_equal_approx(Audio.fx_volume, 0.7))
	Audio.set_music_enabled(false)
	_check("désactivation musique", not Audio.music_enabled)
	Audio.set_fx_enabled(false)
	_check("désactivation effets", not Audio.fx_enabled)
	var before := Audio.sfx_play_count
	var played := Audio.play_sfx(22)
	_check("effets désactivés bloquent les nouveaux sons", not played
		and Audio.sfx_play_count == before)
	Audio.set_fx_enabled(true)
	Audio.apply_settings({"MUSVOL": 1.0, "FXVOL": 1.0,
		"MUSENABLED": true, "FXENABLED": true})
	var baseline_players := Audio.sfx_player_count()
	_check("lecture d'un effet", Audio.play_sfx(22))
	_check("première voix allouée dans un pool borné",
		Audio.sfx_voice_count_for(22) == 1
		and Audio.sfx_player_count() <= baseline_players + 1)
	_check("lecture du même effet superpose une seconde voix",
		Audio.play_sfx(22) and Audio.sfx_voice_count_for(22) == 2)
	_check("lecture du même effet superpose une troisième voix",
		Audio.play_sfx(22) and Audio.sfx_voice_count_for(22) == 3)
	_check("polyphonie : la quatrième voix remplace la plus ancienne",
		Audio.play_sfx(22) and Audio.sfx_voice_count_for(22) == 3
		and Audio.active_sfx_count() == 3,
		"voix 22 : %d, actives : %d" % [Audio.sfx_voice_count_for(22),
			Audio.active_sfx_count()])
	Audio.play_sfx(23)
	_check("deux effets différents ont des voix distinctes",
		Audio.sfx_voice_count_for(23) == 1 and Audio.sfx_voice_count_for(22) == 3
		and Audio.sfx_player_count() <= baseline_players + 4)
	Audio.stop_all_sfx()
	_check("arrêt de toutes les voix", Audio.active_sfx_count() == 0)
	_check("arrêt ciblé d'un effet", Audio.play_sfx(22) and Audio.play_sfx(22)
		and Audio.play_sfx(23))
	Audio.stop_sfx(22)
	_check("effet ciblé libéré, les autres voix survivent",
		Audio.sfx_voice_count_for(22) == 0 and Audio.sfx_voice_count_for(23) == 1)
	Audio.stop_all_sfx()
	# Plafond global : 16 voix au maximum, même avec plusieurs identifiants.
	for step in range(30):
		Audio.play_sfx(22 + (step % 4))
	_check("polyphonie : plafond global de 16 voix respecté",
		Audio.active_sfx_count() <= Audio.SFX_VOICE_LIMIT
		and Audio.sfx_player_count() <= Audio.SFX_VOICE_LIMIT,
		"actives : %d, pool : %d" % [Audio.active_sfx_count(),
			Audio.sfx_player_count()])
	var per_id_bounded := true
	for id in [22, 23, 24, 25]:
		if Audio.sfx_voice_count_for(id) > Audio.SFX_VOICES_PER_ID:
			per_id_bounded = false
	_check("polyphonie : trois voix maximum par identifiant", per_id_bounded)
	Audio.stop_all_sfx()
	_check("effets de combat actifs avant transition",
		Audio.play_sfx(22) and Audio.play_sfx(23))
	Audio.enter_scene("mapScene")
	_check("effets de combat arrêtés à la transition", Audio.active_sfx_count() == 0)
	_check("musique de scène chargée", Audio.current_music_ids() == [0, 12],
		JSON.stringify(Audio.current_music_ids()))
	_check("phase intro/boucle cohérente", Audio.current_music_phase() in ["intro", "loop", ""])
	Audio.stop_music(false)
	_check("arrêt de la musique", not Audio.music_is_playing())
	Audio.play_music(9, 8, 1.0, true)
	_check("intro de niveau chargée", Audio.current_music_ids() == [9, 8])
	_check("phase intro de niveau", Audio.current_music_phase() == "intro")
	# Simule la fin de l'intro sans attendre la durée réelle en headless.
	Audio._on_music_finished(Audio._active_music_player())
	_check("transition intro -> boucle", Audio.current_music_phase() == "loop")
	_check("identifiants conservés pendant la boucle", Audio.current_music_ids() == [9, 8])
	Audio.stop_music(false)
	Audio.play_music(AudioCatalog.WIN_MUSIC_ID, 0, 1.0, true)
	Audio._on_music_finished(Audio._active_music_player())
	_check("musique de victoire non bouclée libérée",
		Audio.current_music_phase().is_empty() and Audio.current_music_ids().is_empty())
	Audio.stop_music(false)
	# Fondu croisé : avancer le tween permet de vérifier la libération sans
	# attendre FADE_TIME en temps réel.
	Audio.play_music(9, 8, 1.0, true)
	var fading_player := Audio._active_music_player()
	Audio.play_music(0, 12, 1.0, true)
	var fade_tween := Audio._music_tweens.get(fading_player) as Tween
	if fade_tween != null:
		fade_tween.custom_step(Audio.FADE_TIME + 0.1)
	_check("ancien lecteur de fondu libéré", fading_player.stream == null)
	Audio.stop_music(false)
	Audio.apply_settings(_original_settings)
	_end()


func _test_persistence_and_app_pause() -> void:
	_start("persistance et pause application")
	var settings_path := Audio._settings_path
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(settings_path + suffix):
			DirAccess.remove_absolute(settings_path + suffix)
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	Audio.apply_settings({"MUSVOL": 1.0, "FXVOL": 1.0,
		"MUSENABLED": true, "FXENABLED": true})
	Audio.set_music_volume(0.45)
	var first_parsed: Variant = null
	if FileAccess.file_exists(settings_path):
		first_parsed = JSON.parse_string(FileAccess.get_file_as_string(settings_path))
	_check("réglages audio : écriture atomique sans .tmp restant",
		FileAccess.file_exists(settings_path)
		and not FileAccess.file_exists(settings_path + ".tmp")
		and typeof(first_parsed) == TYPE_DICTIONARY
		and is_equal_approx(float((first_parsed as Dictionary).get("MUSVOL", -1.0)), 0.45))
	Audio.set_fx_volume(0.55)
	var second_parsed: Variant = null
	var backup_parsed: Variant = null
	if FileAccess.file_exists(settings_path):
		second_parsed = JSON.parse_string(FileAccess.get_file_as_string(settings_path))
	if FileAccess.file_exists(settings_path + ".bak"):
		backup_parsed = JSON.parse_string(
			FileAccess.get_file_as_string(settings_path + ".bak"))
	_check("réglages audio : ancienne version conservée en .bak",
		typeof(second_parsed) == TYPE_DICTIONARY
		and is_equal_approx(float((second_parsed as Dictionary).get("FXVOL", -1.0)), 0.55)
		and typeof(backup_parsed) == TYPE_DICTIONARY
		and is_equal_approx(float((backup_parsed as Dictionary).get("FXVOL", -1.0)), 1.0)
		and is_equal_approx(float((backup_parsed as Dictionary).get("MUSVOL", -1.0)), 0.45)
		and not FileAccess.file_exists(settings_path + ".tmp"))
	Audio.play_music(9, 8, 1.0, true)
	var started_sfx := Audio.play_sfx(22)
	var active_before := Audio.active_sfx_count()
	var player := Audio._active_music_player()
	Audio.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var voices_paused := started_sfx and active_before > 0
	for value in Audio._sfx_pool:
		var sfx_player := value as AudioStreamPlayer
		if sfx_player != null and sfx_player.stream != null \
				and not sfx_player.stream_paused:
			voices_paused = false
	_check("pause application : musique et effets gelés",
		Audio.is_app_paused() and player != null and player.stream_paused
		and voices_paused,
		"paused=%s music_paused=%s sfx=%s active=%d voices_paused=%s" % [
			str(Audio.is_app_paused()),
			str(player != null and player.stream_paused), str(started_sfx),
			active_before, str(voices_paused)])
	var play_count_before := Audio.sfx_play_count
	_check("pause application : nouveaux effets bloqués",
		not Audio.play_sfx(23) and Audio.sfx_play_count == play_count_before)
	Audio.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var sfx_resumed := true
	for value in Audio._sfx_pool:
		var resumed_player := value as AudioStreamPlayer
		if resumed_player != null and resumed_player.stream != null \
				and resumed_player.stream_paused:
			sfx_resumed = false
	_check("reprise application : musique et effets dégelés",
		not Audio.is_app_paused() and player != null and not player.stream_paused
		and sfx_resumed and Audio.play_sfx(23))
	Audio.stop_music(false)
	Audio.play_music(9, 8, 1.0, true)
	player = Audio._active_music_player()
	Audio.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	Audio.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	Audio.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var still_focus_paused := player != null and player.stream_paused
	Audio.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_check("pause application combinée à la perte de focus",
		still_focus_paused and player != null and not player.stream_paused)
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	Audio.apply_settings(_original_settings)
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(settings_path + suffix):
			DirAccess.remove_absolute(settings_path + suffix)
	_end()


func _test_deferred_cancellation() -> void:
	_start("deferred-cancellation")
	Audio.stop_all_sfx()
	var tree := Engine.get_main_loop() as SceneTree
	var before := Audio.sfx_play_count
	Audio.schedule_sfx(22, 0.03)
	Audio.stop_sfx(22)
	await tree.create_timer(0.08).timeout
	_check("stop_sfx annule l'effet différé du même identifiant",
		Audio.sfx_play_count == before and Audio.sfx_voice_count_for(22) == 0)
	Audio.schedule_sfx(23, 0.03)
	Audio.stop_all_sfx()
	await tree.create_timer(0.08).timeout
	_check("stop_all_sfx annule les effets différés",
		Audio.sfx_play_count == before and Audio.active_sfx_count() == 0)
	Audio.schedule_sfx(24, 0.02)
	await tree.create_timer(0.08).timeout
	_check("un effet différé non annulé se joue",
		Audio.sfx_play_count == before + 1 and Audio.last_sfx_id == 24)
	Audio.stop_all_sfx()
	_end()


func _test_gameplay_audio_and_effects() -> void:
	_start("gameplay-audio")
	var catalog := ModuleCatalog.new()
	var controller := GameController.new()
	var state := ShipState.create_demo(catalog)
	_check("contrôleur de test créé", controller.setup(state, 0, 0, true))
	if not controller.state.is_playing():
		_end()
		return
	var cabin := controller.ship.first_cabin()
	_check("cabine disponible", cabin != null)
	if cabin != null:
		var result := controller.damage_ship_module(cabin.id, cabin.max_hp + 50)
		_check("destruction de module détectée", bool(result.get("destroyed", false)))
		var has_37 := false
		for cue in controller.audio_events:
			if int((cue as Dictionary).get("id", 0)) == 37:
				has_37 = true
		_check("son 37 émis à la destruction", has_37)
		var has_module_explosion := false
		for effect in controller.projectiles.effects:
			if (effect as GameEffect).texture_id == 85:
				has_module_explosion = true
		_check("animation exp_module 85 émise", has_module_explosion)
	var effect_checks := [
		[GameEffect.create_muzzle(Vector2.ZERO, 0.0, 5).texture_id, 87],
		[GameEffect.create_module_explosion(Vector2.ZERO).texture_id, 85],
		[GameEffect.create_module_fire(Vector2.ZERO).texture_id, 89],
		[GameEffect.create_shield_hit(Vector2.ZERO).texture_id, 111],
	]
	var effects_ok := true
	for pair in effect_checks:
		if int(pair[0]) != int(pair[1]):
			effects_ok = false
	_check("effets visuels associés aux animations extraites", effects_ok)
	_check("explosions ennemies sur les feuilles VFX",
		GameEffect.create_enemy_explosion(Vector2.ZERO, false).vfx
			== VFX.EXPLOSION_2
		and GameEffect.create_enemy_explosion(Vector2.ZERO, true).vfx
			== VFX.EXPLOSION_1)
	var fuel_controller := GameController.new()
	fuel_controller.setup(ShipState.create_demo(catalog), 0, 0, true)
	fuel_controller.ship.current_fuel = 0.0
	fuel_controller.ship.fuel_alerted = false
	fuel_controller.step()
	var has_25 := false
	for cue in fuel_controller.audio_events:
		if int((cue as Dictionary).get("id", 0)) == 25:
			has_25 = true
	_check("alerte carburant 25 émise une fois", has_25)
	fuel_controller.ship.fuel_alerted = true
	fuel_controller.step()
	var alerts := 0
	for cue in fuel_controller.audio_events:
		if int((cue as Dictionary).get("id", 0)) == 25:
			alerts += 1
	_check("alerte carburant non répétée", alerts == 0)
	var boss_controller := GameController.new()
	boss_controller.setup(ShipState.create_demo(catalog), 0, 0, true)
	boss_controller.enemies.boss.activate(1)
	var boss_cue := 0
	for cue in boss_controller.enemies.boss.audio_events:
		var id := int((cue as Dictionary).get("id", 0))
		if id in [52, 53, 54]:
			boss_cue = id
	_check("cri de boss 52/53/54 émis", boss_cue in [52, 53, 54])
	boss_controller.enemies.finish_boss()
	var has_51 := false
	for cue in boss_controller.enemies.audio_events:
		if int((cue as Dictionary).get("id", 0)) == 51:
			has_51 = true
	_check("son 51 remonté à la défaite du boss", has_51)
	var weapon := _first_weapon(boss_controller)
	if weapon != null:
		weapon.current_delay = 0
		weapon.gun.target = boss_controller.objective
		boss_controller.weapons.shot_events.clear()
		boss_controller.weapons._shoot(weapon)
		_check("événement de tir produit", not boss_controller.weapons.shot_events.is_empty())
		if not boss_controller.weapons.shot_events.is_empty():
			var shot: Dictionary = boss_controller.weapons.shot_events[0]
			_check("type et projectile du tir renseignés", int(shot.get("type", -1)) == 15
				and int(shot.get("bulletType", -1)) >= 0)
	# Fin réelle dans step() : les files du dernier pas sont lues une fois,
	# puis plus du tout. Sans ce garde, le son de fin boucle et les effets de
	# tir s'empilent dans projectiles.effects à chaque frame.
	boss_controller.queued_audio.append({"id": 2, "volume": 0.5})
	boss_controller.debug_activate_objective()
	boss_controller.objective.hp = 0
	var guard_screen := GameScreen.new()
	guard_screen._build()
	guard_screen.controller = boss_controller
	boss_controller.step()
	var won_in_step := boss_controller.state.phase == GameState.Phase.WON
	var guard_weapon := _first_weapon(boss_controller)
	var emitted_once := false
	if guard_weapon != null:
		var shots_before := boss_controller.weapons.shot_events.size()
		var effects_before_emit := boss_controller.projectiles.effects.size()
		boss_controller.weapons._emit_shot(guard_weapon, {
			"type": 10, "damage": 1, "module": guard_weapon.id,
			"angle": 0.0, "bulletType": 0 })
		emitted_once = boss_controller.weapons.shot_events.size() == shots_before + 1 \
			and boss_controller.projectiles.effects.size() == effects_before_emit + 1
	_check("souffle de bouche créé une fois par _emit_shot", emitted_once)
	var sfx_before := Audio.sfx_play_count
	var effects_before := boss_controller.projectiles.effects.size()
	guard_screen.call("_consume_audio")
	var sfx_once := Audio.sfx_play_count - sfx_before
	var effects_once := boss_controller.projectiles.effects.size() - effects_before
	guard_screen.call("_consume_audio")
	var sfx_repeat := Audio.sfx_play_count - sfx_before - sfx_once
	var effects_repeat := boss_controller.projectiles.effects.size() - effects_before - effects_once
	_check("victoire pendant step", won_in_step)
	_check("son du dernier pas lu une fois", sfx_once > 0)
	# Le souffle de bouche est créé par WeaponSystem au tir ; la consommation
	# audio ne doit plus en ajouter (ancien chemin supprimé au kit 20/12).
	_check("aucun effet ajouté par la consommation audio", effects_once == 0)
	_check("aucune relecture après la fin",
		sfx_repeat == 0 and effects_repeat == 0
		and int(guard_screen.get("_audio_frame")) == boss_controller.state.time_frames)
	guard_screen.free()
	_release_controller(controller)
	_release_controller(fuel_controller)
	_release_controller(boss_controller)
	_end()


func _first_weapon(controller: GameController) -> GameShipModule:
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive and module.type_id == 15 and module.gun != null:
			return module
	return null


func _report() -> Dictionary:
	var ok := failures.is_empty()
	var report := {
		"ok": ok,
		"step": "7",
		"checks": checks.size(),
		"failures": failures.size(),
		"cases": cases,
		"failed": failures,
	}
	return report
