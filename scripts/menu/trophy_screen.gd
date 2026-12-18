extends "res://scripts/ui/safe_area_screen.gd"
## Écran `trophyRoom` original, route `trophies`.
##
## Le fond, le cadre, les flèches et la DescriptionPane sont ceux de la scène
## extraite. La rangée de trophées est redessinée à partir de l'état de
## sauvegarde pour distinguer les trophées obtenus des compteurs en cours.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const OVERLAY := preload("res://scripts/menu/trophy_overlay.gd")
const GEOMETRY := preload("res://scripts/menu/trophy_geometry.gd")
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
	_enable_safe_area_poll()


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("#040713")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.clip_contents = true
	add_child(_stage)

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "trophyRoom")
	_base_view.call("set_hidden_names", PackedStringArray(["selection"]))
	_base_view.call("set_hidden_paths", PackedStringArray(["trophyRoom/container"]))
	_stage.add_child(_base_view)

	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.close_requested.connect(_on_close_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_trophy_layout(self.get_node_or_null("TrophyLayout"))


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
	overlay.set_render_mode(_render_mode)
	overlay.set_state(state)
	if state != null and not _render_mode:
		state.achievement_earned.connect(_on_achievement_earned)
	Audio.enter_scene("trophyRoom")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond et la
	## rangée suivent la gouttière, la croix et la flèche droite le bord.
	var logical := _layout_extended_stage(_stage, overlay)
	var extra := maxf(0.0, _overlay_logical_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	## Quand les cinq cartes tiennent (20:9), le défilement est inutile : les
	## flèches du décor sont masquées avec la sélection d'origine.
	var hidden := PackedStringArray(["selection"])
	if GEOMETRY.max_scroll(_overlay_logical_size.x) <= 0.0:
		hidden.append("scrollLeft")
		hidden.append("scrollRight")
	_base_view.call("set_hidden_names", hidden)
	_layout_base_view(_base_view, logical, 0.0, {
		"p": gutter,
		"titleBG": gutter,
		"pane": gutter,
		"container": gutter,
		"close": extra,
		"scrollRight": extra,
	})


func _on_close_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	Router.goto("main_menu", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode:
		return false
	_on_close_requested()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func set_preview_state(value: ShipState, scroll: float = 0.0) -> void:
	state = value
	_render_mode = true
	_configured = true
	if overlay != null:
		overlay.set_render_mode(true)
		overlay.set_state(value)
		overlay.set_scroll(scroll)


func set_scroll(value: float) -> void:
	if overlay != null:
		overlay.set_scroll(value)


func get_state() -> ShipState:
	return state


func _on_achievement_earned(name: String) -> void:
	if overlay != null:
		overlay.show_trophy_achieved(name)
