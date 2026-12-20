extends "res://scripts/ui/safe_area_screen.gd"
## Écran `records` (RecordsRoom), route `records`.
##
## Affiche les records locaux (score, niveau, etc.). Pas de Google Play.
## Bouton retour pour revenir au menu/trophées.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const GEOMETRY := preload("res://scripts/menu/records_geometry.gd")
const OVERLAY := preload("res://scripts/menu/records_overlay.gd")
## Halos très légers du fond statique : centre en fractions de la scène
## 820×480 (rayon en fraction de la hauteur), opacité maximale basse, vitesse
## de respiration en rad/s. La couche recopie la transformation du décor
## (`_layout_base_view` : scène calée à gauche ou décalée de la gouttière).
const GLOW_SPECS := [
	{"center": Vector2(0.50, 0.30), "radius": 0.55, "color": Color(0.30, 0.45, 0.95), "alpha": 0.07, "speed": 0.26},
	{"center": Vector2(0.68, 0.70), "radius": 0.38, "color": Color(0.25, 0.70, 0.80), "alpha": 0.05, "speed": 0.34},
]
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay = null
var _stage: Control = null
var _base_view: Control = null
## Lueur d'ambiance très légère entre le décor et les records.
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH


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

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "recordsRoom")
	## Le bouton lecture du SWF (`waiter`) et les deux boutons verts du
	## classement Google Play (anim 3) sont inertes dans la reconstruction :
	## on les masque au lieu de laisser des boutons cliquables sans effet.
	_base_view.call("set_hidden_names", PackedStringArray(["waiter"]))
	_base_view.call("set_hidden_animations", PackedInt32Array([GEOMETRY.GPLAY_ANIMATION]))
	_stage.add_child(_base_view)
	_install_backdrop_glow(GLOW_SPECS, _base_view)

	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.back_requested.connect(_on_back_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_records_layout(self.get_node_or_null("RecordsLayout"))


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
	# L'overlay doit recevoir l'état, sinon il n'affiche aucun record.
	if overlay != null:
		overlay.set_state(state)
	Audio.enter_scene("recordsRoom")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond couvre
	## toute la largeur, les lignes s'étendent et le titre reste centré.
	var logical := _layout_extended_stage(_stage, overlay)
	var extra := maxf(0.0, _overlay_logical_size.x - App.STAGE_SIZE.x)
	_layout_base_view(_base_view, logical, 0.0, {
		"close": extra,
	})


func _on_back_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	# Records est ouvert depuis le menu principal ; le retour y revient plutôt
	# que d'atterrir sur l'écran des trophées.
	Router.goto("main_menu", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode:
		return false
	if overlay != null and bool(overlay.call("dismiss_history")):
		return true
	_on_back_requested()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true
	_freeze_backdrop_glow(true)
	if overlay != null:
		overlay.set_state(value)


func get_state() -> ShipState:
	return state