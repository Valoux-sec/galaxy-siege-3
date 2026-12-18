@tool
extends "res://scripts/ui/safe_area_screen.gd"
## Écran atelier (route `craft`) : décor craft extrait, répartition des cristaux
## R/G/B dans la limite des ingénieurs, aperçu du module type 50 et fabrication
## vers le stock.
##
## La scène `craft` est `isScrollable` : ses données portent le décalage de
## défilement de la dernière session (x = -275, y = 101). L'écran force donc la
## racine du décor à l'origine, sinon la moitié de l'atelier sortirait du stage.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
## Éléments dynamiques repris par la couche interactive : le cadre de
## description n'apparaît qu'avec un aperçu, l'alerte d'ingénieurs et les
## éclairs de fabrication sont pilotés par CraftOverlay. Le panneau de stock
## `defaultAcceptor` commence à x=-127 dans la scène et serait coupé par le
## bord gauche : il n'est pas utilisé par l'atelier, qui range directement le
## module fabriqué dans le stock du hangar.
const HIDDEN_NODES := ["descFrame", "defaultAcceptor", "enginersAlert", "circle",
	"flash1", "flash2"]

var state: ShipState = null
var overlay: CraftOverlay = null
var _frame: ColorRect = null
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
		# Aperçu statique dans l'éditeur : le décor et la couche interactive
		# restent visibles sans lancer le jeu ni toucher à Audio/Router.
		var catalog := ModuleCatalog.new()
		state = ShipState.create_default(catalog)
		if overlay != null:
			overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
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

	_frame = ColorRect.new()
	_frame.color = Color("#263042")
	_frame.position = Vector2(-2, -2)
	_frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	_stage.add_child(_frame)

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "craft")
	_base_view.call("set_root_position_override", Vector2.ZERO)
	_base_view.call("set_hidden_names", PackedStringArray(HIDDEN_NODES))
	_stage.add_child(_base_view)

	overlay = CraftOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.custom_minimum_size = Vector2(App.STAGE_SIZE)
	overlay.position = Vector2.ZERO
	overlay.state_changed.connect(_on_state_changed)
	overlay.back_requested.connect(_on_back_requested)
	_stage.add_child(overlay)
	# Les zones éditables vivent dans les nœuds du layout : le jeu les lit
	# puis cache le layout, donc un seul overlay dessine.
	overlay.sync_craft_layout(self.get_node_or_null("CraftLayout"))


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	var catalog := ModuleCatalog.new()
	if params.has("state") and params["state"] is ShipState:
		state = params["state"]
	else:
		state = ShipState.new(catalog)
		if not state.load_from_file(_save_path):
			state = ShipState.create_default(catalog)
		elif state.modules.is_empty():
			state = ShipState.create_default(catalog)
	overlay.set_state(state)
	Audio.enter_scene("craft")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond couvre
	## toute la largeur, l'atelier reste centré, la colonne d'ajout et les
	## commandes s'ancrent au bord droit.
	var logical := _layout_extended_stage(_stage, overlay, _frame)
	var extra := maxf(0.0, _overlay_logical_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	_layout_base_view(_base_view, logical, 0.0, {
		"platform": gutter,
		"crystallsGa": gutter,
		"crystallsRa": gutter,
		"crystallsBa": gutter,
		"A": gutter,
		"ingeners": gutter,
		"t1": gutter,
		"t2": gutter,
		"anim:10": gutter,
		"crystallsR": extra,
		"crystallsG": extra,
		"crystallsB": extra,
		"anim:145": extra,
		"anim:146": extra,
		"anim:147": extra,
		"anim:203": extra,
		"anim:144": extra,
		"anim:100": extra,
	})


func _on_state_changed() -> void:
	## Hangar.save() après la fabrication : le module et les cristaux débités
	## sont persistés avant de revenir au hangar.
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[Craft] sauvegarde impossible : %s" % state.error)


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


func get_state() -> ShipState:
	return state
