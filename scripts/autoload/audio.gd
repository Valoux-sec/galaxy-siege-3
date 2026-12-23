extends Node
## Gestionnaire audio centralisé de Galaxy Siege: Reborn.
##
## Reprend les responsabilités de Sounder.as et Music.as :
## - polyphonie bornée pour les effets : jusqu'à 3 voix simultanées par
##   identifiant (tirs rapides, impacts) et 16 voix au total ; quand un effet
##   dépasse sa limite, sa voix la plus ancienne est réutilisée sans couper
##   les autres effets ;
## - musiques intro → boucle, fondu de sortie et reprise de la position lors
##   d'une désactivation ;
## - volumes musique/effets indépendants et sauvegardés avec les clés AS3
##   MUSVOL, FXVOL, MUSENABLED et FXENABLED ;
## - baisse à 33 % de la musique lorsqu'une modale est ouverte ;
## - arrêt de la musique quand l'application perd le focus, reprise au retour.
##
## Les MP3 sont les copies importables de `assets/audio/`. Aucun nœud audio
## n'est créé par frame : le pool d'effets est plafonné à SFX_VOICE_LIMIT
## AudioStreamPlayer, plus deux lecteurs de musique (fondu croisé).

const Catalog := preload("res://scripts/audio/audio_catalog.gd")
const SETTINGS_PATH := "user://galaxy_siege_audio.json"
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const FADE_TIME := 0.35
const DUCK_FACTOR := 0.33
## Plafond global de voix d'effets : protège le téléphone des saturations
## quand plusieurs armes et explosions se superposent.
const SFX_VOICE_LIMIT := 16
## Voix simultanées maximales pour un même identifiant d'effet.
const SFX_VOICES_PER_ID := 3

var music_volume := 1.0
var fx_volume := 1.0
var music_enabled := true
var fx_enabled := true

var last_sfx_id := 0
var sfx_play_count := 0

var _stream_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_voice_ids: Array[int] = []
var _sfx_voice_serials: Array[int] = []
var _sfx_serial := 0
var _music_players: Array[AudioStreamPlayer] = []
var _music_tweens: Dictionary = {}
var _music_player_index := 0
var _music_ids: Array[int] = []
var _music_scene_volume := 1.0
var _music_phase := ""
var _music_modal := false
var _music_settings_paused := false
var _focus_paused := false
var _app_paused := false
var _scene_generation := 0
## Génération par identifiant : `stop_sfx(index)` invalide les effets différés
## de cet identifiant sans toucher à ceux des autres.
var _sfx_id_generations: Dictionary = {}
var _settings_path := SETTINGS_PATH
var _remove_test_settings := false
var _music_bus_index := -1
var _sfx_bus_index := -1
var _ready_done := false


func _exit_tree() -> void:
	if _remove_test_settings:
		for suffix in ["", ".tmp", ".bak"]:
			var test_settings: String = _settings_path + str(suffix)
			if FileAccess.file_exists(test_settings):
				DirAccess.remove_absolute(test_settings)
	for value in _music_tweens.values():
		var tween := value as Tween
		if tween != null:
			tween.kill()
	_music_tweens.clear()
	for player in _sfx_pool:
		_release_sfx_player(player)
	_sfx_pool.clear()
	_sfx_voice_ids.clear()
	_sfx_voice_serials.clear()
	for player in _music_players:
		_release_music_player(player)
	_stream_cache.clear()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if App.test_mode:
		# Les suites de vérification ne doivent pas modifier les réglages audio
		# réels du joueur, ni en dépendre : chemin isolé, supprimé en sortie.
		_settings_path = OS.get_temp_dir().path_join(
			"galaxy_siege_audio_test_%d.json" % OS.get_process_id())
		_remove_test_settings = true
	_music_bus_index = _ensure_bus(MUSIC_BUS)
	_sfx_bus_index = _ensure_bus(SFX_BUS)
	_load_settings()
	_music_players.clear()
	for _index in range(2):
		var player := AudioStreamPlayer.new()
		player.bus = MUSIC_BUS
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		player.finished.connect(_on_music_finished.bind(player))
		add_child(player)
		_music_players.append(player)
	_apply_volume_buses()
	_ready_done = true


func _ensure_bus(bus_name: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		return index
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")
	return index


# --- Effets sonores ---------------------------------------------------------

func play_sfx(index: int, volume: float = 1.0, pitch: float = 1.0) -> bool:
	if not _ready_done or index < 1 or index > Catalog.SOUND_COUNT:
		return false
	if _app_paused:
		## Application en arrière-plan : aucun nouvel effet ne démarre.
		return false
	if not fx_enabled or fx_volume <= 0.01 or volume <= 0.001:
		return false
	var stream := _stream_for(index, false)
	if stream == null:
		return false
	var voice := _acquire_sfx_voice(index)
	if voice < 0:
		return false
	var player := _sfx_pool[voice] as AudioStreamPlayer
	if player == null:
		return false
	if player.playing:
		player.stop()
	player.stream = stream
	player.volume_db = linear_to_db(clampf(volume, 0.001, 2.0))
	player.pitch_scale = clampf(pitch, 0.25, 4.0)
	player.play()
	_sfx_serial += 1
	_sfx_voice_ids[voice] = index
	_sfx_voice_serials[voice] = _sfx_serial
	last_sfx_id = index
	sfx_play_count += 1
	return true


func play_sfx_variant(indices: Array, volume: float = 1.0, pitch: float = 1.0) -> int:
	if indices.is_empty():
		return 0
	var chosen := int(indices[randi() % indices.size()])
	play_sfx(chosen, volume, pitch)
	return chosen


func schedule_sfx(index: int, delay: float, volume: float = 1.0) -> void:
	if not _ready_done:
		return
	var generation := _scene_generation
	var id_generation := int(_sfx_id_generations.get(index, 0))
	var timer := get_tree().create_timer(maxf(delay, 0.01), true, false, true)
	timer.timeout.connect(func() -> void:
		if generation == _scene_generation \
				and id_generation == int(_sfx_id_generations.get(index, 0)):
			play_sfx(index, volume))


func stop_sfx(index: int) -> void:
	_sfx_id_generations[index] = int(_sfx_id_generations.get(index, 0)) + 1
	for voice in range(_sfx_pool.size()):
		if _sfx_voice_ids[voice] != index:
			continue
		_release_sfx_player(_sfx_pool[voice])
		_sfx_voice_ids[voice] = 0
		_sfx_voice_serials[voice] = 0


func stop_all_sfx() -> void:
	# Annule aussi les effets différés (`schedule_sfx`) : un son programmé
	# avant une transition ou une fermeture ne doit pas rejouer après l'arrêt.
	_scene_generation += 1
	for voice in range(_sfx_pool.size()):
		_release_sfx_player(_sfx_pool[voice])
		_sfx_voice_ids[voice] = 0
		_sfx_voice_serials[voice] = 0


func _release_sfx_player(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	player.stop()
	## Relâche le flux MP3 : un simple `stop` laisse la lecture référencée
	## jusqu'à la frame suivante, voire jusqu'à la fin du processus.
	player.stream = null


func _release_music_player(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	player.stop()
	player.stream = null


func _stop_combat_sfx() -> void:
	# Les clics et survols d'interface (2/3/15) peuvent finir naturellement
	# pendant la transition ; les effets de combat ne doivent pas survivre
	# au changement d'écran.
	for voice in range(_sfx_pool.size()):
		if _sfx_voice_ids[voice] in [2, 3, 15]:
			continue
		if not _sfx_pool[voice].playing and _sfx_pool[voice].stream == null:
			continue
		_release_sfx_player(_sfx_pool[voice])
		_sfx_voice_ids[voice] = 0
		_sfx_voice_serials[voice] = 0


func active_sfx_count() -> int:
	var count := 0
	for player in _sfx_pool:
		if player != null and player.playing:
			count += 1
	return count


func sfx_player_count() -> int:
	## Taille du pool alloué (plafonné à SFX_VOICE_LIMIT), pas les voix actives.
	return _sfx_pool.size()


func sfx_voice_count_for(index: int) -> int:
	## Nombre de voix en cours de lecture pour un identifiant donné.
	var count := 0
	for voice in range(_sfx_pool.size()):
		var player := _sfx_pool[voice] as AudioStreamPlayer
		if _sfx_voice_ids[voice] == index and player != null and player.playing:
			count += 1
	return count


func _acquire_sfx_voice(index: int) -> int:
	## Choisit une voix libre, sinon la voix la plus ancienne du même effet
	## quand sa limite est atteinte, sinon la plus ancienne du pool.
	var active_same_id := 0
	var oldest_same := -1
	var oldest_same_serial := 0
	var oldest_any := -1
	var oldest_any_serial := 0
	var free_reuse := -1
	var free_any := -1
	for voice in range(_sfx_pool.size()):
		var player := _sfx_pool[voice] as AudioStreamPlayer
		if player == null:
			continue
		if not player.playing:
			if _sfx_voice_ids[voice] == index and free_reuse < 0:
				free_reuse = voice
			elif free_any < 0:
				free_any = voice
			continue
		if _sfx_voice_ids[voice] == index:
			active_same_id += 1
			var serial := _sfx_voice_serials[voice]
			if oldest_same < 0 or serial < oldest_same_serial:
				oldest_same = voice
				oldest_same_serial = serial
		var any_serial := _sfx_voice_serials[voice]
		if oldest_any < 0 or any_serial < oldest_any_serial:
			oldest_any = voice
			oldest_any_serial = any_serial
	if active_same_id >= SFX_VOICES_PER_ID and oldest_same >= 0:
		return oldest_same
	if free_reuse >= 0:
		return free_reuse
	if free_any >= 0:
		return free_any
	if _sfx_pool.size() < SFX_VOICE_LIMIT:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_sfx_pool.append(player)
		_sfx_voice_ids.append(0)
		_sfx_voice_serials.append(0)
		return _sfx_pool.size() - 1
	return oldest_any


# --- Musiques ---------------------------------------------------------------

func enter_scene(scene_key: String) -> void:
	_enter_scene(scene_key, Catalog.scene_music(scene_key))


## Entrée explicite en partie : la variante de niveau est toujours fournie
## par le catalogue, jamais par un appelant qui pourrait oublier le niveau.
func enter_level(level_number: int) -> void:
	_enter_scene("game", Catalog.level_music(level_number))


func _enter_scene(scene_key: String, music: Dictionary) -> void:
	_scene_generation += 1
	# Un effet de combat ou d'interface ne doit pas survivre au changement
	# d'écran. Le lancement de mission (42) et la transition carte -> partie
	# restent audibles : la scène `game` ne coupe pas les effets en cours.
	if scene_key != "game":
		_stop_combat_sfx()
	set_modal(false)
	if music.is_empty():
		stop_music()
		return
	play_music(int(music.get("intro", 0)), int(music.get("loop", 0)),
		float(music.get("volume", 1.0)))


func play_music(intro_id: int, loop_id: int, scene_volume: float = 1.0,
		restart: bool = false) -> void:
	if intro_id < 0 or loop_id < 0:
		return
	var same_track := _music_phase != "" and _music_ids_match(intro_id, loop_id)
	_music_ids.clear()
	_music_ids.append(intro_id)
	_music_ids.append(loop_id)
	_music_scene_volume = clampf(scene_volume, 0.0, 1.0)
	if not restart and same_track:
		var current := _active_music_player()
		if current != null and (current.playing or current.stream_paused):
			_apply_music_volume(current)
			_update_music_pause_state(current)
			return
	var old_player := _active_music_player()
	if old_player != null and old_player.stream != null:
		if old_player.playing:
			_fade_out_music(old_player)
		else:
			_release_music_player(old_player)
	var player := _next_music_player()
	_kill_music_tween(player)
	if player.playing or player.stream != null:
		player.stop()
	player.stream_paused = false
	player.stream = null
	var stream: AudioStream = null
	if intro_id > 0:
		stream = _stream_for(intro_id, false)
		_music_phase = "intro"
	elif loop_id > 0:
		stream = _stream_for(loop_id, true)
		_music_phase = "loop"
	else:
		_music_phase = ""
		return
	if stream == null:
		_music_phase = ""
		return
	player.stream = stream
	_apply_music_volume(player, 0.0)
	player.play()
	_music_settings_paused = _music_should_pause()
	player.stream_paused = _music_settings_paused


func stop_music(fade: bool = true) -> void:
	_music_ids.clear()
	_music_phase = ""
	_music_settings_paused = false
	for value in _music_players:
		var player := value as AudioStreamPlayer
		if player == null or player.stream == null:
			continue
		_kill_music_tween(player)
		if fade:
			var tween := create_tween()
			_music_tweens[player] = tween
			tween.tween_property(player, "volume_db", -60.0, FADE_TIME)
			tween.tween_callback(func() -> void:
				_music_tweens.erase(player)
				_release_music_player(player))
		else:
			_release_music_player(player)


func current_music_ids() -> Array[int]:
	return _music_ids.duplicate()


func current_music_phase() -> String:
	return _music_phase


func current_music_stream() -> AudioStream:
	var player := _active_music_player()
	return player.stream if player != null else null


func music_is_playing() -> bool:
	for value in _music_players:
		var player := value as AudioStreamPlayer
		if player != null and player.playing:
			return true
	return false


func set_modal(value: bool) -> void:
	if _music_modal == value:
		return
	_music_modal = value
	var player := _active_music_player()
	if player != null and player.playing:
		_apply_music_volume(player)


func _next_music_player() -> AudioStreamPlayer:
	var player := _music_players[_music_player_index] as AudioStreamPlayer
	_music_player_index = 1 - _music_player_index
	return player


func _active_music_player() -> AudioStreamPlayer:
	if _music_players.is_empty():
		return null
	return _music_players[1 - _music_player_index] as AudioStreamPlayer


func _music_ids_match(intro_id: int, loop_id: int) -> bool:
	if _music_ids.size() != 2:
		return false
	return int(_music_ids[0]) == intro_id and int(_music_ids[1]) == loop_id


func _music_should_pause() -> bool:
	return not music_enabled or music_volume <= 0.01 or _focus_paused or _app_paused


func _update_music_pause_state(player: AudioStreamPlayer) -> void:
	if player == null or player.stream == null:
		return
	var should_pause := _music_should_pause()
	player.stream_paused = should_pause
	_music_settings_paused = should_pause


func set_app_paused(value: bool) -> void:
	## Passage en arrière-plan (Android) : la musique et les effets en cours
	## sont gelés et aucun nouvel effet n'est lancé ; tout reprend au retour.
	if _app_paused == value:
		return
	_app_paused = value
	_update_music_settings_pause()
	_update_sfx_pause_state()


func is_app_paused() -> bool:
	return _app_paused


func _update_sfx_pause_state() -> void:
	for value in _sfx_pool:
		var player := value as AudioStreamPlayer
		if player != null and player.stream != null:
			player.stream_paused = _app_paused


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player == null or player != _active_music_player():
		return
	if _music_phase == "intro" and _music_ids.size() == 2 and int(_music_ids[1]) > 0:
		var loop_stream := _stream_for(int(_music_ids[1]), true)
		if loop_stream == null:
			_music_phase = ""
			return
		_music_phase = "loop"
		player.stream = loop_stream
		player.play()
	elif _music_phase == "loop":
		_music_phase = ""
		_music_ids.clear()
	elif _music_phase == "intro" and _music_ids.size() == 2 and int(_music_ids[1]) == 0:
		# Musique sans boucle (Mus_win) : elle s'arrête d'elle-même.
		_music_phase = ""
		_music_ids.clear()


func _apply_music_volume(player: AudioStreamPlayer, fade: float = 0.25) -> void:
	if player == null:
		return
	_kill_music_tween(player)
	var target := _music_target_db()
	if fade <= 0.0:
		player.volume_db = target
	else:
		var tween := create_tween()
		_music_tweens[player] = tween
		tween.tween_property(player, "volume_db", target, fade)
		tween.tween_callback(func() -> void:
			_music_tweens.erase(player))


func _fade_out_music(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	_kill_music_tween(player)
	var tween := create_tween()
	_music_tweens[player] = tween
	tween.tween_property(player, "volume_db", -60.0, FADE_TIME)
	tween.tween_callback(func() -> void:
		_music_tweens.erase(player)
		if player != _active_music_player():
			_release_music_player(player))


func _kill_music_tween(player: AudioStreamPlayer) -> void:
	if player == null or not _music_tweens.has(player):
		return
	var tween := _music_tweens[player] as Tween
	if tween != null:
		tween.kill()
	_music_tweens.erase(player)


func _music_target_db() -> float:
	if not music_enabled or music_volume <= 0.01:
		return -60.0
	# Le bus `Music` applique déjà music_volume. Le lecteur ne porte que le
	# volume propre à la scène et le ducking, pour éviter de multiplier deux
	# fois le réglage utilisateur.
	var factor := _music_scene_volume
	if _music_modal:
		factor *= DUCK_FACTOR
	return linear_to_db(clampf(factor, 0.0001, 1.0))


# --- Réglages ---------------------------------------------------------------

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply_volume_buses()
	_update_music_settings_pause()
	var player := _active_music_player()
	if player != null and player.stream != null:
		_apply_music_volume(player, 0.0)
	_save_settings()


func set_fx_volume(value: float) -> void:
	fx_volume = clampf(value, 0.0, 1.0)
	_apply_volume_buses()
	_save_settings()


func set_music_enabled(value: bool) -> void:
	music_enabled = value
	_apply_volume_buses()
	_update_music_settings_pause()
	var player := _active_music_player()
	if player != null and player.stream != null:
		_apply_music_volume(player, 0.0)
	if music_enabled and _music_phase == "" and _music_ids.size() == 2:
		play_music(int(_music_ids[0]), int(_music_ids[1]), _music_scene_volume)
	_save_settings()


func set_fx_enabled(value: bool) -> void:
	fx_enabled = value
	_save_settings()


func settings_snapshot() -> Dictionary:
	return {
		"MUSVOL": music_volume,
		"FXVOL": fx_volume,
		"MUSENABLED": music_enabled,
		"FXENABLED": fx_enabled,
	}


func reset_settings() -> void:
	apply_settings({"MUSVOL": 1.0, "FXVOL": 1.0,
		"MUSENABLED": true, "FXENABLED": true})
	_save_settings()


func apply_settings(data: Dictionary) -> void:
	music_volume = clampf(float(data.get("MUSVOL", 1.0)), 0.0, 1.0)
	fx_volume = clampf(float(data.get("FXVOL", 1.0)), 0.0, 1.0)
	music_enabled = bool(data.get("MUSENABLED", true))
	fx_enabled = bool(data.get("FXENABLED", true))
	_apply_volume_buses()
	_update_music_settings_pause()


func _load_settings() -> void:
	var loaded: Dictionary = {}
	if FileAccess.file_exists(_settings_path):
		var file := FileAccess.open(_settings_path, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			file.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				loaded = parsed as Dictionary
	apply_settings(loaded)


func _save_settings() -> void:
	if not _ready_done:
		return
	if App.test_mode and _settings_path == SETTINGS_PATH:
		# Aucune suite de vérification n'écrit dans les réglages réels ; en
		# mode test, `_ready` a déjà redirigé `_settings_path` vers un fichier
		# temporaire isolé, supprimé à la sortie.
		return
	## Écriture atomique : `.tmp` complet, puis remplacement ; l'ancien
	## fichier reste en `.bak`.
	App.write_text_atomic(_settings_path,
		JSON.stringify(settings_snapshot(), "  ", false) + "\n")


func _apply_volume_buses() -> void:
	if _music_bus_index >= 0:
		AudioServer.set_bus_volume_db(_music_bus_index,
			linear_to_db(clampf(music_volume, 0.0001, 1.0)))
		AudioServer.set_bus_mute(_music_bus_index, not music_enabled or music_volume <= 0.01)
	if _sfx_bus_index >= 0:
		AudioServer.set_bus_volume_db(_sfx_bus_index,
			linear_to_db(clampf(fx_volume, 0.0001, 1.0)))
		# Les effets déjà lancés ne sont pas coupés par enableFX dans l'APK :
		# seuls les nouveaux appels sont bloqués dans play_sfx().
		AudioServer.set_bus_mute(_sfx_bus_index, false)


func _update_music_settings_pause() -> void:
	var should_pause := _music_should_pause()
	for value in _music_players:
		var player := value as AudioStreamPlayer
		if player == null or player.stream == null:
			continue
		player.stream_paused = should_pause
	_music_settings_paused = should_pause


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focus_paused = true
		_update_music_settings_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focus_paused = false
		_update_music_settings_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		set_app_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		set_app_paused(false)


# --- Chargement des ressources ---------------------------------------------

func _stream_for(index: int, looping: bool) -> AudioStream:
	var key := "%d:%s" % [index, "loop" if looping else "once"]
	if _stream_cache.has(key):
		return _stream_cache[key] as AudioStream
	var path := Catalog.audio_path(index)
	if path.is_empty() or not ResourceLoader.exists(path):
		_stream_cache[key] = null
		return null
	var resource := load(path)
	if resource == null or not (resource is AudioStream):
		_stream_cache[key] = null
		return null
	var stream := resource as AudioStream
	if looping:
		stream = stream.duplicate() as AudioStream
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
	_stream_cache[key] = stream
	return stream




