extends Control
## Écran de chargement : affiche le nom du jeu en fondu pendant 2 secondes,
## puis ouvre le menu principal automatiquement, sans action utilisateur.
## (La vidéo `loading.ogv` a été retirée : licence non documentée.) Un clic, une touche ou le bouton
## Retour d'Android peut seulement passer plus tôt après un court délai.
## Le nom du jeu apparaît en fondu au milieu de l'écran.

const VIDEO_PATH := "res://assets/video/loading.ogv"
const NEXT_ROUTE := "main_menu"
## Le nom affiché vient de la même constante que le logo du menu principal.
const MAIN_MENU_GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
## Durée totale de l'écran de chargement, chargement du jeu compris. Dans
## cette reconstruction, les scènes et les données sont chargées de façon
## synchrone : dès que ce temps est écoulé, le jeu est prêt et le routeur
## ouvre le menu principal sans aucune action du joueur.
const LOADING_DURATION_SECONDS := 2.0
## Laisse le temps au premier clic de focus de la fenêtre de ne pas sauter la
## vidéo par accident.
const SKIP_GUARD_SECONDS := 0.35
## Format source de la vidéo (1920 x 1080). La couverture garde ce rapport.
const VIDEO_SIZE := Vector2(1920.0, 1080.0)
const BACKGROUND_COLOR := Color("#0b0618")
## Fondu du nom du jeu : apparition progressive, puis maintien jusqu'à la fin.
const TITLE_COLOR := Color(0.99, 0.74, 0.26, 1.0)
const TITLE_SHADOW_COLOR := Color(0.05, 0.02, 0.08, 0.92)
const TITLE_OUTLINE_COLOR := Color(0.04, 0.02, 0.07, 0.70)
const TITLE_FADE_DELAY_SECONDS := 0.15
const TITLE_FADE_SECONDS := 0.75
const TITLE_FONT_RATIO := 0.085
const TITLE_MAX_WIDTH_RATIO := 0.078
const TITLE_MIN_FONT_SIZE := 24
const TITLE_MAX_FONT_SIZE := 180
## Fondu de sortie du son de la vidéo sur la fin des 2 secondes.
const AUDIO_FADE_SECONDS := 0.25
var _player: VideoStreamPlayer = null
var _title: Label = null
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
	resized.connect(_layout_loading)
	_layout_loading()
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
	_player.finished.connect(_on_video_finished)

	_title = Label.new()
	_title.name = "LoadingTitle"
	_title.text = str(MAIN_MENU_GEOMETRY.LOGO_TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_override("font", HangarAssets.font())
	_title.add_theme_color_override("font_color", TITLE_COLOR)
	_title.add_theme_color_override("font_shadow_color", TITLE_SHADOW_COLOR)
	_title.add_theme_color_override("font_outline_color", TITLE_OUTLINE_COLOR)
	_title.modulate.a = 0.0
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title)


func setup(params: Dictionary = {}) -> void:
	_render_mode = bool(params.get("renderMode", false))
	## En capture CLI isolée, on rejoue la vidéo/titre pour obtenir une image
	## représentative ; le mode test continue de bloquer sauvegarde et audio.
	_auto_play = not _render_mode and (not App.test_mode \
		or not App.capture_ui.is_empty())
	if not _auto_play:
		set_process(false)
		_started = false
		_played_seconds = 0.0
		_set_title_alpha(0.0)
		if _player != null and is_inside_tree() and _player.is_playing():
			_player.stop()
		return
	_begin_playback()


func _begin_playback() -> void:
	if _started or _finished or not _auto_play or _player == null:
		return
	if not is_inside_tree():
		return
	_started = true
	_started_msec = Time.get_ticks_msec()
	_played_seconds = 0.0
	_player.volume_db = 0.0
	set_process(true)
	_layout_loading()
	_start_next_preload()
	if _player.stream == null:
		## Sans vidéo, le nom et le délai de 2 s suffisent : le passage au menu
		## reste automatique.
		return
	_player.play()


func _start_next_preload() -> void:
	## Prépare le menu principal pendant que la vidéo défile : la compilation
	## de sa scène n'est plus payée au moment de quitter l'écran de chargement.
	## Le routeur possède la requête et la solde au `goto()`.
	if Router != null:
		Router.start_route_preload(NEXT_ROUTE)


func _poll_next_preload() -> void:
	## Sondage non bloquant : si la requête n'est pas prête, on n'attend pas.
	if Router != null:
		Router.poll_route_preload()


func _process(delta: float) -> void:
	## Le délai de 2 s est la seule condition de sortie automatique : le signal
	## `finished` de la vidéo ou son absence ne bloquent jamais le joueur.
	if _finished or not _started or _player == null:
		return
	_played_seconds += delta
	_poll_next_preload()
	_set_title_alpha(_title_fade_at(_played_seconds))
	if _player.is_playing():
		var gain := _audio_gain_at(_played_seconds)
		if gain > 0.0:
			_player.volume_db = linear_to_db(gain)
	if _played_seconds >= LOADING_DURATION_SECONDS:
		_finish()


func _title_fade_at(seconds: float) -> float:
	var phase := clampf(
		(seconds - TITLE_FADE_DELAY_SECONDS) / TITLE_FADE_SECONDS, 0.0, 1.0)
	return smoothstep(0.0, 1.0, phase)


func _audio_gain_at(seconds: float) -> float:
	return clampf((LOADING_DURATION_SECONDS - seconds) / AUDIO_FADE_SECONDS,
		0.0, 1.0)


func _set_title_alpha(value: float) -> void:
	if _title != null:
		_title.modulate.a = clampf(value, 0.0, 1.0)


func _layout_loading() -> void:
	_layout_video()
	_layout_title()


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


func _layout_title() -> void:
	if _title == null:
		return
	var view := size
	var font_size := TITLE_MIN_FONT_SIZE
	if view.x > 0.0 and view.y > 0.0:
		font_size = clampi(roundi(minf(view.y * TITLE_FONT_RATIO,
			view.x * TITLE_MAX_WIDTH_RATIO)), TITLE_MIN_FONT_SIZE,
			TITLE_MAX_FONT_SIZE)
	_title.add_theme_font_size_override("font_size", font_size)
	var shadow := maxi(2, roundi(float(font_size) * 0.045))
	_title.add_theme_constant_override("shadow_offset_x", shadow)
	_title.add_theme_constant_override("shadow_offset_y", shadow)
	_title.add_theme_constant_override("outline_size", maxi(2, roundi(font_size * 0.05)))
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _skip_allowed() -> bool:
	return _started and Time.get_ticks_msec() - _started_msec >= int(
		SKIP_GUARD_SECONDS * 1000.0)


func _can_skip() -> bool:
	return not _finished and _skip_allowed()


func _on_video_finished() -> void:
	## La vidéo peut se terminer avant les 2 s (ou le signal arriver trop tôt) :
	## on attend le délai complet avant de quitter l'écran.
	if _finished or _played_seconds >= LOADING_DURATION_SECONDS:
		_finish()


func _input(event: InputEvent) -> void:
	## `_input` et non `_unhandled_input` : Main et ScreenHost gardent leur
	## filtre STOP et avalent sinon souris et tactile avant l'écran.
	if not _can_skip():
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
	## Comme les autres entrées, il respecte le délai de garde.
	if _can_skip():
		_finish()
	return true


func _finish() -> void:
	if _finished:
		return
	## En capture CLI isolée, l'écran reste un aperçu fixe : ni minuterie,
	## ni fin de vidéo, ni entrée ne doivent changer de route.
	if not App.capture_ui.is_empty():
		return
	_finished = true
	_started = false
	set_process(false)
	if _player != null and _player.is_playing():
		_player.stop()
	_poll_next_preload()
	if _render_mode or not is_inside_tree():
		return
	Router.goto(NEXT_ROUTE)
