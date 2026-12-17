extends Control
## Écran de bienvenue (route `welcome`). Affiché au premier lancement, puis
## accessible depuis le centre de commandement. Termine sur le tableau de bord
## et démarre le tutoriel guidé ; Passer marque le tutoriel comme passé.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const OVERLAY := preload("res://scripts/ux/welcome_overlay.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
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
	overlay.finished.connect(_on_finished)
	overlay.skipped.connect(_on_skipped)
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
	overlay.call("setup", {"renderMode": _render_mode})
	var summary := GUIDE_MODEL.progression_summary(state)
	overlay.call("set_progress_ratios", [
		float(summary.get("campaign_ratio", 0.0)),
		float(summary.get("ship_ratio", 0.0)),
		float(summary.get("trophies_ratio", 0.0)),
	])
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	STAGE_LAYOUT.apply(_stage, size)


func get_state() -> ShipState:
	return state


func get_overlay() -> Control:
	return overlay


func _on_finished() -> void:
	if _render_mode or state == null:
		return
	UxState.mark_welcome_seen()
	if not UxState.tutorial_done and not UxState.tutorial_skipped:
		UxState.start_tutorial(false)
	state.save_to_file(_save_path)
	Router.goto("dashboard", {"state": state, "savePath": _save_path})


func _on_skipped() -> void:
	if _render_mode or state == null:
		return
	UxState.mark_welcome_seen()
	UxState.skip_tutorial()
	state.save_to_file(_save_path)
	Router.goto("dashboard", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode:
		return false
	if overlay != null and int(overlay.call("current_slide")) > 0:
		overlay.call("_go", -1)
		return true
	_on_skipped()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)
