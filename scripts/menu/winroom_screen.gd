extends "res://scripts/ui/safe_area_screen.gd"
## Écran final `winroom`, atteint après la victoire du niveau 127.
##
## WinRoom.as valide le trophée WINNER à l'affichage puis exécute
## `GameplayScene.reset()`. La reconstruction applique ce reset immédiatement,
## en conservant les trophées permanents, puis revient au hangar ; aucun
## niveau supplémentaire n'est inventé.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const OVERLAY := preload("res://scripts/menu/winroom_overlay.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay = null
var _stage: Control = null
var _base_view: Control = null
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
	_stage.add_child(_base_view)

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
	var extra := maxf(0.0, _overlay_logical_size.x - App.STAGE_SIZE.x)
	_layout_base_view(_base_view, logical, extra)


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
