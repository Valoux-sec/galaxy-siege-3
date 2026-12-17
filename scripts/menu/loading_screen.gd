extends Control
## Écran de chargement : lit `loading.ogv` (converti de `S:/loading.mp4`) en
## plein écran, puis ouvre le menu principal automatiquement à la fin de la
## vidéo, sans action utilisateur. Un clic, une touche ou le bouton Retour
## d'Android peut seulement passer la vidéo plus tôt après un court délai.

const VIDEO_PATH := "res://assets/video/loading.ogv"
const NEXT_ROUTE := "main_menu"
## Laisse le temps au premier clic de focus de la fenêtre de ne pas sauter la
## vidéo par accident.
const SKIP_GUARD_SECONDS := 0.35
## Délai de secours si le signal `finished` n'arrive pas (fin de vidéo ou
## plateforme qui ne l'émet pas).
const AUTO_ADVANCE_MARGIN_SECONDS := 1.0
const FALLBACK_DURATION_SECONDS := 11.0
## Format source de la vidéo (1280 x 720). La couverture garde ce rapport.
const VIDEO_SIZE := Vector2(1280.0, 720.0)
const BACKGROUND_COLOR := Color("#0b0618")

var _player: VideoStreamPlayer = null
var _render_mode := false
var _auto_play := true
var _started := false
var _finished := false
var _started_msec := 0
var _played_seconds := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	_build()
	resized.connect(_layout_video)
	_layout_video()
	if not App.test_mode:
		call_deferred("_begin_playback")


func _build() -> void:
	var background := ColorRect.new()
	background.name = "Background"
	background.color = BACKGROUND_COLOR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_player = VideoStreamPlayer.new()
	_player.name = "LoadingVideo"
	_player.expand = true
	_player.loop = false
	_player.autoplay = false
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.bus = Audio.MUSIC_BUS
	if ResourceLoader.exists(VIDEO_PATH):
		_player.stream = load(VIDEO_PATH) as VideoStream
	add_child(_player)
	_player.finished.connect(_finish)


func setup(params: Dictionary = {}) -> void:
	_render_mode = bool(params.get("renderMode", false))
	_auto_play = not _render_mode and not App.test_mode
	if not _auto_play:
		set_process(false)
		_started = false
		_played_seconds = 0.0
		if _player != null and is_inside_tree() and _player.is_playing():
			_player.stop()
		return
	_begin_playback()


func _begin_playback() -> void:
	if _started or _finished or not _auto_play or _player == null:
		return
	if not is_inside_tree():
		return
	if _player.stream == null:
		_finish()
		return
	_started = true
	_started_msec = Time.get_ticks_msec()
	_played_seconds = 0.0
	set_process(true)
	_layout_video()
	_player.play()


func _process(delta: float) -> void:
	## Passage automatique de secours : même si le signal `finished` est perdu,
	## la durée écoulée depuis `play()` dépasse la fin de la vidéo.
	if _finished or not _started or _player == null:
		return
	_played_seconds += delta
	var limit := _player.get_stream_length()
	if limit <= 0.0:
		limit = FALLBACK_DURATION_SECONDS
	if _played_seconds >= limit + AUTO_ADVANCE_MARGIN_SECONDS:
		_finish()


func _layout_video() -> void:
	if _player == null:
		return
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	## Couverture centrée comme le fond du menu : la vidéo remplit l'écran sans
	## déformation, quitte à rogner les bords sur les formats plus larges.
	var factor := maxf(view.x / VIDEO_SIZE.x, view.y / VIDEO_SIZE.y)
	var target := VIDEO_SIZE * factor
	_player.position = (view - target) * 0.5
	_player.size = target


func _skip_allowed() -> bool:
	return _started and Time.get_ticks_msec() - _started_msec >= int(
		SKIP_GUARD_SECONDS * 1000.0)


func _input(event: InputEvent) -> void:
	## `_input` et non `_unhandled_input` : Main et ScreenHost gardent leur
	## filtre STOP et avalent sinon souris et tactile avant l'écran.
	if _finished or not _skip_allowed():
		return
	var skip := false
	if event is InputEventKey:
		var key := event as InputEventKey
		skip = key.pressed and not key.echo
	elif event is InputEventMouseButton:
		skip = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		skip = (event as InputEventScreenTouch).pressed
	elif event is InputEventJoypadButton:
		skip = (event as InputEventJoypadButton).pressed
	if not skip:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	_finish()


func handle_back() -> bool:
	## Le bouton Retour d'Android passe la vidéo au lieu de quitter le jeu.
	_finish()
	return true


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_started = false
	set_process(false)
	if _player != null and _player.is_playing():
		_player.stop()
	if _render_mode or not is_inside_tree():
		return
	Router.goto(NEXT_ROUTE)
