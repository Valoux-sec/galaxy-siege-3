@tool
extends "res://scripts/ui/safe_area_screen.gd"

const MapGeometry := preload("res://scripts/progression/map_geometry.gd")
## Écran de carte (route `map`), d'après MapScene.as.
##
## Le décor statique et ses boutons viennent de la scène extraite ; MapOverlay
## reconstruit les 128 étoiles, leurs branches, les liens, la sélection et les
## transitions. La carte ne valide un niveau que si LevelSelector le rend
## disponible (niveau non terminé et maxCompleted >= niveau - 1).

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay: MapOverlay = null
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
	_enable_safe_area_poll()
	if Engine.is_editor_hint():
		# Aperçu statique dans l'éditeur : la carte complète avec ses étoiles
		# et son cadre de sélection, sans lancer le jeu ni toucher à Audio.
		var catalog := ModuleCatalog.new()
		state = ShipState.create_default(catalog)
		if overlay != null:
			overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
			overlay.focus_mode = Control.FOCUS_NONE
			overlay.set_process(false)
			overlay.set_state(state)
		return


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
	_base_view.call("set_scene", "mapScene")
	_base_view.call("set_hidden_names", PackedStringArray([
		"okBtn", "cancelBtn", "infoBtn", "selection", "ship",
	]))
	_stage.add_child(_base_view)

	overlay = MapOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.custom_minimum_size = Vector2(App.STAGE_SIZE)
	overlay.position = Vector2.ZERO
	overlay.state_changed.connect(_on_state_changed)
	overlay.launch_requested.connect(_on_launch_requested)
	overlay.details_requested.connect(_on_details_requested)
	overlay.back_requested.connect(_on_back_requested)
	overlay.grid_shift_changed.connect(_on_grid_shift_changed)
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
		if not state.load_from_file(_save_path):
			state = ShipState.create_default(catalog)
		elif state.modules.is_empty():
			state = ShipState.create_default(catalog)
	overlay.set_state(state)
	# Retour de `details` : reprendre la planète et le défilement consultés.
	if params.has("restoreKey") and params.has("restoreOffset"):
		var offset_value: Variant = params["restoreOffset"]
		if offset_value is Array and (offset_value as Array).size() >= 2:
			var offset := Vector2(float(offset_value[0]), float(offset_value[1]))
			overlay.restore_context(str(params["restoreKey"]), offset)
	Audio.enter_scene("mapScene")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond et la
	## grille couvrent toute la largeur, la carte reste centrée.
	var logical := _layout_extended_stage(_stage, overlay)
	_layout_base_view(_base_view, logical, 0.0)


func _on_state_changed() -> void:
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[Map] sauvegarde impossible : %s" % state.error)


func _on_grid_shift_changed(value: Vector2) -> void:
	if _base_view != null:
		_base_view.call("set_fill_shift", MapGeometry.GRID_NODE, value)
	_set_background_fill_shift(MapGeometry.GRID_NODE, value)


func _on_details_requested(level_x: int, level_y: int) -> void:
	## MapScene.details : ouvre la fiche de la planète décrite, sans changer le
	## niveau courant. Le bouton info n'est visible que sur une planète non
	## terminée, comme dans l'original.
	if _render_mode or state == null:
		return
	var params := {"state": state, "savePath": _save_path,
		"levelX": level_x, "levelY": level_y}
	if overlay != null:
		params["returnKey"] = overlay.selected_key
		params["returnOffset"] = [overlay.view_offset.x, overlay.view_offset.y]
	Router.goto("details", params)


func _on_launch_requested(level_x: int, level_y: int) -> void:
	if _render_mode or state == null:
		return
	if not state.pending_reward.is_empty():
		Router.goto("game", {"state": state, "savePath": _save_path})
		return
	if not state.level_available(level_x, level_y):
		return
	state.current_level = Vector2i(level_x, level_y)
	if not state.save_to_file(_save_path):
		push_warning("[Map] sauvegarde impossible : %s" % state.error)
	# La sélection d'une planète ne lance pas la partie directement : le joueur
	# passe toujours par le hangar, qui démarre le niveau courant avec LAUNCH.
	# La fin de partie revient elle aussi au hangar, jamais à la carte.
	Router.goto("hangar", {"state": state, "savePath": _save_path})


func _on_back_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	Router.goto("hangar", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode:
		return false
	_on_back_requested()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true
	if overlay != null:
		overlay.set_state(value)


func set_preview_shift(value: float) -> void:
	## Centre la carte sur une colonne de niveau pour un rendu reproductible.
	if overlay == null:
		return
	overlay.view_offset.x = -value * MapModel.X_STEP
	overlay.call("_clamp_view")
	overlay.set_preview_home()
	overlay.queue_redraw()


func set_preview_grid_shift(value: Vector2) -> void:
	## Décalage fixe pour un rendu reproductible du parallaxe.
	if overlay != null:
		overlay.set_grid_shift(value)


func get_state() -> ShipState:
	return state
