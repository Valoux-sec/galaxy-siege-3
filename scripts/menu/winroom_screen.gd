extends "res://scripts/ui/safe_area_screen.gd"
## Écran final `winroom`, atteint après la victoire du niveau 127.
##
## WinRoom.as valide le trophée WINNER à l'affichage puis exécute
## `GameplayScene.reset()`. La reconstruction applique ce reset immédiatement,
## en conservant les trophées permanents, puis revient au hangar ; aucun
## niveau supplémentaire n'est inventé.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const OVERLAY := preload("res://scripts/menu/winroom_overlay.gd")
## Halos très légers du fond statique : centre en fractions de la scène
## 820×480 (rayon en fraction de la hauteur), opacité maximale basse, vitesse
## de respiration en rad/s. La couche recopie la transformation du décor
## (`_layout_base_view` : scène calée à gauche ou décalée de la gouttière).
const GLOW_SPECS := [
	{"center": Vector2(0.55, 0.10), "radius": 0.28, "color": Color(0.95, 0.85, 0.75), "alpha": 0.07, "speed": 0.28},
	{"center": Vector2(0.24, 0.09), "radius": 0.15, "color": Color(0.80, 0.55, 0.95), "alpha": 0.06, "speed": 0.36},
	{"center": Vector2(0.53, 0.40), "radius": 0.45, "color": Color(1.00, 0.72, 0.45), "alpha": 0.05, "speed": 0.24},
]
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay = null
var _stage: Control = null
var _base_view: Control = null
## Lueur d'ambiance très légère entre le décor et la victoire.
var _render_mode := false
var _configured := false
var _reset_applied := false
var _save_path := SAVE_PATH


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	_enable_safe_area_poll()


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#05070c")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.clip_contents = true
	add_child(_stage)

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "winroom")
	# Le décor de la salle de victoire (animation 195) s'étire sur toute la
	# largeur logique en 20:9 ; à 820×480, il garde sa référence exacte. La
	# frame BG_theend (817×485) a 63 px transparents à droite : seule la largeur
	# utile (754 px) est étirée, sinon une bande noire resterait au bord droit.
	_base_view.call("set_stage_fill_animations", PackedInt32Array([195]), {195: 754.0})
	_stage.add_child(_base_view)
	_install_backdrop_glow(GLOW_SPECS, _base_view)

	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.close_requested.connect(_on_close_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_winroom_layout(self.get_node_or_null("winroomLayout"))


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_freeze_backdrop_glow(_render_mode)
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	if params.has("state") and params["state"] is ShipState:
		state = params["state"]
	else:
		var catalog := ModuleCatalog.new()
		state = ShipState.new(catalog)
		if not state.load_from_file(_save_path) or state.modules.is_empty():
			state = ShipState.create_default(catalog)
	Audio.enter_scene("winroom")
	if state != null:
		if state.give_achievement("WINNER"):
			Audio.play_sfx(1)
		if not _render_mode:
			# Ordre original : giveIt("WINNER") puis reset immédiat. Le reset
			# est écrit tout de suite pour survivre à un kill pendant l'écran.
			_reset_applied = state.reset_after_win()
			if _reset_applied:
				_persist_state()
			else:
				push_warning("[WinRoom] reset impossible : %s" % state.error)
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : la planète et
	## la croix suivent le bord droit, les textes restent centrés.
	var logical := _layout_extended_stage(_stage, overlay)
	## En 20:9, la croix dessinée par la scène suit le bord droit comme la
	## zone cliquable et le halo de l'overlay.
	var extra := maxf(0.0, logical.x - App.STAGE_SIZE.x)
	var shifts: Dictionary = {"close": extra} if extra > 0.0 else {}
	_layout_base_view(_base_view, logical, 0.0, shifts, true)


func _on_close_requested() -> void:
	if _render_mode or state == null:
		return
	# Le reset a déjà été appliqué et sauvegardé à l'affichage. On persiste à
	# nouveau les éventuelles modifications puis on retourne au hangar.
	if not _reset_applied:
		_reset_applied = state.reset_after_win()
	if _reset_applied:
		_persist_state()
	Router.goto("hangar", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode:
		return false
	_on_close_requested()
	return true


func handle_app_pause() -> void:
	## Si l'écriture immédiate du reset a échoué, la pause est une seconde
	## occasion de la persister avant un éventuel kill du processus.
	if not _render_mode and state != null:
		if not _reset_applied:
			_reset_applied = state.reset_after_win()
		if _reset_applied:
			_persist_state()


func _persist_state() -> bool:
	if _render_mode or state == null:
		return true
	if state.save_reset_to_file(_save_path):
		return true
	push_warning("[WinRoom] sauvegarde impossible : %s" % state.error)
	return false


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true
	_freeze_backdrop_glow(true)
