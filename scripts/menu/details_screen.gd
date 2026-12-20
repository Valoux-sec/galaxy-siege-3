extends "res://scripts/ui/safe_area_screen.gd"
## Écran `details` (PlanetDetails), route `details`.
##
## Affiche la fiche de planète de l'AS3 sur un décor HD reconstruit : nom,
## danger, vidéo archivée, types d'ennemis présents (PV, dégâts, rôle),
## pilotes et ingénieurs. La carte ouvre cet écran par son bouton info, avec
## la planète sélectionnée ; le bouton retour ramène à la carte.

const BACKDROP := preload("res://scripts/menu/details_backdrop.gd")
const GLOW := preload("res://scripts/menu/background_glow.gd")
const OVERLAY := preload("res://scripts/menu/details_overlay.gd")
const MODEL := preload("res://scripts/menu/planet_details.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay = null
## Fiche construite par `MODEL.build` : état lisible par les tests.
var details: Dictionary = {}
var _stage: Control = null
var _backdrop: Control = null
## Lueur d'ambiance très légère entre le décor statique et la fiche.
var _glow: Control = null
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH
## Contexte de la carte pour le retour : planète et défilement consultés.
var _return_key := ""
var _return_offset := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	_enable_safe_area_poll()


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

	_backdrop = BACKDROP.new()
	_backdrop.size = Vector2(App.STAGE_SIZE)
	_stage.add_child(_backdrop)

	_glow = GLOW.new()
	_glow.name = "BackdropGlow"
	_stage.add_child(_glow)
	_glow.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_glow.size = Vector2(App.STAGE_SIZE)
	_glow.call("set_glows", _glow_specs(Vector2(App.STAGE_SIZE)))

	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.back_requested.connect(_on_back_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_details_layout(self.get_node_or_null("detailsLayout"))

	Audio.enter_scene("details")


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	if _glow != null:
		_glow.call("set_render_mode", _render_mode)
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	if params.has("state") and params["state"] is ShipState:
		state = params["state"]
	else:
		var catalog := ModuleCatalog.new()
		state = ShipState.new(catalog)
		if not state.load_from_file(_save_path) or state.modules.is_empty():
			state = ShipState.create_default(catalog)
	_return_key = str(params.get("returnKey", ""))
	var offset_value: Variant = params.get("returnOffset", null)
	if offset_value is Array and (offset_value as Array).size() >= 2:
		_return_offset = Vector2(float(offset_value[0]), float(offset_value[1]))
	var level_x := int(params.get("levelX", state.current_level.x))
	var level_y := int(params.get("levelY", state.current_level.y))
	details = MODEL.build(state, level_x, level_y)
	_apply_details()


func _apply_details() -> void:
	## Un seul point applique la fiche aux deux couches : le texte et le décor.
	if overlay != null:
		overlay.set_details(details)
	if _backdrop != null:
		_backdrop.call("set_seed", int(details.get("seed", 0)))
		_backdrop.call("set_planet", int(details.get("planetFrame", 0)))
	queue_redraw()


func _glow_specs(stage: Vector2) -> Array:
	## Halos très légers autour de la planète et de la lune, alignés sur le
	## décor (`DetailsBackdrop.MAIN_CENTER`, `MOON_CENTER`) pour toute largeur
	## logique (gouttière 20:9). Rayon en fraction de la hauteur (480 px).
	var width := maxf(stage.x, 1.0)
	var height := maxf(stage.y, 1.0)
	var gutter := maxf(0.0, stage.x - App.STAGE_SIZE.x) * 0.5
	return [
		{"center": Vector2((BACKDROP.MAIN_CENTER.x + gutter) / width,
			BACKDROP.MAIN_CENTER.y / height),
			"radius": 0.36, "color": Color(0.72, 0.88, 1.0), "alpha": 0.12,
			"speed": 0.60},
		{"center": Vector2((BACKDROP.MOON_CENTER.x + gutter) / width,
			BACKDROP.MOON_CENTER.y / height),
			"radius": 0.14, "color": Color(0.70, 0.82, 0.98), "alpha": 0.07,
			"speed": 0.42},
	]


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le décor
	## couvre toute la largeur, la fiche reste à gauche et l'icône à droite.
	var logical := _layout_extended_stage(_stage, overlay)
	if _backdrop != null and _backdrop.has_method("set_stage_size"):
		_backdrop.call("set_stage_size", logical)
	if _glow != null:
		_glow.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_glow.size = logical
		_glow.call("set_glows", _glow_specs(logical))


func _on_back_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	var params := {"state": state, "savePath": _save_path}
	if not _return_key.is_empty():
		params["restoreKey"] = _return_key
		params["restoreOffset"] = [_return_offset.x, _return_offset.y]
	Router.goto("map", params)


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
	if _glow != null:
		_glow.call("set_render_mode", true)
	if details.is_empty():
		details = MODEL.build(state, state.current_level.x, state.current_level.y)
	_apply_details()


func get_state() -> ShipState:
	return state