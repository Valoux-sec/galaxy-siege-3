extends Control
## Écran `dashboard` : centre de contrôle du joueur. Continuer depuis le menu
## principal ouvre cet écran ; le tutoriel guidé s'y superpose au premier
## lancement et se poursuit dans le hangar.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const OVERLAY := preload("res://scripts/ux/dashboard_overlay.gd")
const TUTORIAL := preload("res://scripts/ux/tutorial_overlay.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay: Control = null
var _stage: Control = null
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH
var _tutorial_overlay: Control = null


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
	overlay.tutorial_requested.connect(_on_tutorial_requested)
	overlay.settings_requested.connect(_on_settings_requested)
	overlay.menu_requested.connect(_on_menu_requested)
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
	_sync_tutorial()


func _layout_stage() -> void:
	if _stage == null:
		return
	STAGE_LAYOUT.apply(_stage, size)
	_update_tutorial_rects()


func get_state() -> ShipState:
	return state


func get_overlay() -> Control:
	return overlay


func get_tutorial_overlay() -> Control:
	return _tutorial_overlay


func _save_and_goto(route: String) -> void:
	if state != null:
		state.save_to_file(_save_path)
	Router.goto(route, {"state": state, "savePath": _save_path})


func _on_route_requested(route: String) -> void:
	if _render_mode or state == null:
		return
	if route == "craft" and state.engineers < GUIDE_MODEL.LAB_ENGINEERS:
		_save_and_goto("hangar")
		return
	if route == "game" and state.pending_reward.is_empty():
		_save_and_goto("hangar")
		return
	_save_and_goto(route)


func _on_settings_requested() -> void:
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("settings", {"state": state, "returnRoute": "dashboard"})


func _on_menu_requested() -> void:
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("main_menu")


func _on_tutorial_requested() -> void:
	if _render_mode:
		return
	UxState.replay_tutorial()
	_sync_tutorial()


func _tutorial_rects() -> Dictionary:
	var result := {}
	if overlay == null:
		return result
	for key in ["hangar", "objectives", "progress"]:
		var button := overlay.call("get_button", key) as Button
		if button != null:
			result[key] = Rect2(button.position, button.size)
	return result


func _sync_tutorial() -> void:
	var had_tutorial := _tutorial_overlay != null
	if _tutorial_overlay != null:
		_tutorial_overlay.queue_free()
		_tutorial_overlay = null
	if _render_mode:
		return
	if not UxState.tutorial_active() or UxState.tutorial_stage != UxState.STAGE_DASHBOARD:
		if had_tutorial and overlay != null:
			overlay.call("set_focus_enabled", true)
			if is_inside_tree():
				overlay.call_deferred("_grab_initial_focus")
		return
	overlay.call("set_focus_enabled", false)
	overlay.call("hide_tooltip")
	var steps := GUIDE_MODEL.tutorial_steps("dashboard", false)
	_tutorial_overlay = TUTORIAL.new()
	_tutorial_overlay.name = "TutorialOverlay"
	_tutorial_overlay.position = Vector2.ZERO
	_tutorial_overlay.size = Vector2(App.STAGE_SIZE)
	_stage.add_child(_tutorial_overlay)
	_tutorial_overlay.step_changed.connect(_on_tutorial_step_changed)
	_tutorial_overlay.finished.connect(_on_tutorial_finished)
	_tutorial_overlay.skipped.connect(_on_tutorial_skipped)
	_tutorial_overlay.target_clicked.connect(_on_tutorial_target_clicked)
	_tutorial_overlay.call("setup", steps, _tutorial_rects(), UxState.tutorial_step, false)


func _update_tutorial_rects() -> void:
	if _tutorial_overlay != null:
		_tutorial_overlay.call("set_rects", _tutorial_rects())


func _on_tutorial_step_changed(index: int) -> void:
	UxState.set_tutorial_step(index)


func _on_tutorial_finished() -> void:
	if _tutorial_overlay == null:
		return
	var count := int(_tutorial_overlay.call("step_count"))
	var stage_after := UxState.advance_tutorial(count)
	if stage_after == UxState.STAGE_HANGAR:
		_save_and_goto("hangar")
	else:
		_sync_tutorial()


func _on_tutorial_target_clicked(step_id: String) -> void:
	## Le clic sur la cible surlignée déclenche la vraie action du bouton visé.
	## L'étape avance d'abord, la navigation part au tour suivant.
	if _render_mode or state == null:
		return
	var route := ""
	match step_id:
		"dash_goal":
			route = "hangar"
		"dash_objectives":
			route = "objectives"
		"dash_progress":
			route = "progress"
	if not route.is_empty():
		call_deferred("_on_route_requested", route)


func _on_tutorial_skipped() -> void:
	UxState.skip_tutorial()
	_sync_tutorial()


func handle_back() -> bool:
	if _render_mode or state == null:
		return false
	state.save_to_file(_save_path)
	Router.goto("main_menu")
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)
