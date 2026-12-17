extends Control
## Écran `objectives` : missions guidées et prochaines actions recommandées.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const OVERLAY := preload("res://scripts/ux/objectives_overlay.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay: Control = null
var _stage: Control = null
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
	background.color = Color("#05070d")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.clip_contents = true
	add_child(_stage)
	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.route_requested.connect(_on_route_requested)
	overlay.back_requested.connect(_on_back_requested)
	overlay.tutorial_requested.connect(_on_tutorial_requested)
	overlay.progress_requested.connect(_on_progress_requested)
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
		if not _render_mode:
			if not state.load_from_file(_save_path) or state.modules.is_empty():
				state = ShipState.create_default(catalog)
		elif state.modules.is_empty():
			state = ShipState.create_default(catalog)
	overlay.call("setup", state, _render_mode)


func _layout_stage() -> void:
	if _stage == null:
		return
	STAGE_LAYOUT.apply(_stage, size)


func get_state() -> ShipState:
	return state


func get_overlay() -> Control:
	return overlay


func _save() -> void:
	if state != null:
		state.save_to_file(_save_path)


func _on_route_requested(route: String) -> void:
	if _render_mode or state == null:
		return
	_save()
	if route == "game" and state.pending_reward.is_empty():
		Router.goto("hangar", {"state": state, "savePath": _save_path})
		return
	Router.goto(route, {"state": state, "savePath": _save_path})


func _on_back_requested() -> void:
	if _render_mode or state == null:
		return
	_save()
	Router.goto("dashboard", {"state": state, "savePath": _save_path})


func _on_tutorial_requested() -> void:
	if _render_mode or state == null:
		return
	UxState.replay_tutorial()
	_save()
	Router.goto("dashboard", {"state": state, "savePath": _save_path})


func _on_progress_requested() -> void:
	if _render_mode or state == null:
		return
	_save()
	Router.goto("progress", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode or state == null:
		return false
	_on_back_requested()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)
