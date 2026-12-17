extends "res://scripts/ui/safe_area_screen.gd"
## Écran boutique (route `shop`) : décor shop extrait, cartes ShopItem et
## transactions en cristaux. Les achats premium restent hors périmètre car ils
## dépendent du service IAP de l'APK, non reproductible localement.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
## `highlight` : copie statique du cadre de sélection de ShopItem.as
## (UI_module_hl, 56 x 56, à 212, 330). L'overlay dessine sa propre sélection ;
## laisser le décor la dessiner fige un carré vert à gauche des modules.
const HIDDEN_BASE_NAMES := ["highlight"]

var state: ShipState = null
var overlay: ShopOverlay = null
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
	_base_view.call("set_scene", "shop")
	_base_view.call("set_hidden_names", PackedStringArray(HIDDEN_BASE_NAMES))
	_stage.add_child(_base_view)

	overlay = ShopOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.custom_minimum_size = Vector2(App.STAGE_SIZE)
	overlay.position = Vector2.ZERO
	overlay.state_changed.connect(_on_state_changed)
	overlay.back_requested.connect(_on_back_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_shop_layout(self.get_node_or_null("shopLayout"))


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
	Audio.enter_scene("shop")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	STAGE_LAYOUT.apply(_stage, size)
	## Le décor reste plein écran ; la boutique et ses boutons (l'overlay)
	## sont repliés dans la zone sûre Android.
	var logical := Vector2(App.STAGE_SIZE)
	_layout_overlay_in_safe_area(overlay, _stage, logical,
		_safe_stage_local(_stage, logical))


func _on_state_changed() -> void:
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[Shop] sauvegarde impossible : %s" % state.error)


func _on_back_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	Router.goto("hangar", {"state": state})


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


func get_state() -> ShipState:
	return state
