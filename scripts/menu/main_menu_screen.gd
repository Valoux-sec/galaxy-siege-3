extends Control
## Écran `mainMenu` original, route `main_menu`.
##
## Le décor, le logo et les quatre boutons viennent de la scène extraite. La
## couche interactive reproduit les actions de MainMenu.as : continuer vers le
## hangar, ouvrir les réglages, les trophées et le classement externe. Le
## classement Google Play n'existe pas dans la reconstruction : le bouton reste
## fidèle à l'original mais affiche une explication au lieu d'un faux écran.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const OVERLAY := preload("res://scripts/menu/main_menu_overlay.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay = null
var _stage: Control = null
var _base_view: Control = null
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_layout_stage)
	_layout_stage()


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#080c14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.clip_contents = true
	add_child(_stage)

	var frame := ColorRect.new()
	frame.color = Color("#263042")
	frame.position = Vector2(-2, -2)
	frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	_stage.add_child(frame)

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "mainMenu")
	_stage.add_child(_base_view)

	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.continue_requested.connect(_on_continue_requested)
	overlay.settings_requested.connect(_on_settings_requested)
	overlay.trophies_requested.connect(_on_trophies_requested)
	_stage.add_child(overlay)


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
			var load_error := state.error
			var preserved := FileAccess.file_exists(_save_path) \
				or FileAccess.file_exists(_save_path + ".bak")
			state = ShipState.create_default(catalog)
			if preserved and not _render_mode:
				push_warning("[MainMenu] sauvegarde conservée : %s" % load_error)
				overlay.set_notice("Sauvegarde illisible : conservée, non remplacée")
	overlay.set_state(state)
	Audio.enter_scene("mainMenu")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	var scale_factor := minf(size.x / float(App.STAGE_SIZE.x),
		size.y / float(App.STAGE_SIZE.y))
	scale_factor = maxf(0.1, scale_factor)
	_stage.scale = Vector2(scale_factor, scale_factor)
	_stage.position = Vector2(
		floorf((size.x - App.STAGE_SIZE.x * scale_factor) / 2.0),
		floorf((size.y - App.STAGE_SIZE.y * scale_factor) / 2.0))


func _on_continue_requested() -> void:
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[MainMenu] sauvegarde impossible : %s" % state.error)
	Router.goto(continue_route(), {"state": state, "savePath": _save_path})


func _on_settings_requested() -> void:
	if _render_mode or state == null:
		return
	Router.goto("settings", {"state": state, "returnRoute": "main_menu"})


func _on_trophies_requested() -> void:
	if _render_mode or state == null:
		return
	Router.goto("trophies", {"state": state})


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true
	if overlay != null:
		overlay.set_state(value)


func get_state() -> ShipState:
	return state


func continue_route() -> String:
	## Une victoire interrompue doit rouvrir les choix avant toute autre partie.
	if state != null and not state.pending_reward.is_empty():
		return "game"
	return "hangar"
