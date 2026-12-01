extends Control
## Écran final `winroom`, atteint après la victoire du niveau 127.
##
## WinRoom.as valide le trophée WINNER à l'affichage puis ferme toutes les
## scènes. La reconstruction conserve la sauvegarde et revient au menu
## principal ; aucun niveau supplémentaire n'est inventé.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const OVERLAY := preload("res://scripts/menu/winroom_overlay.gd")
const SAVE_PATH := "user://galaxy_siege_ship.json"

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
	if state != null and state.give_achievement("WINNER"):
		Audio.play_sfx(1)
		if not _render_mode:
			state.save_to_file(_save_path)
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


func _on_close_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	Router.goto("main_menu")


func handle_back() -> bool:
	if _render_mode:
		return false
	_on_close_requested()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true
