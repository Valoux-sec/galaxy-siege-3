extends "res://scripts/ui/safe_area_screen.gd"
## Écran boutique (route `shop`) : décor shop extrait, cartes ShopItem et
## transactions en cristaux. Les achats premium restent hors périmètre car ils
## dépendent du service IAP de l'APK, non reproductible localement.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")
## Halos très légers du fond statique : centre en fractions de la scène
## 820×480 (rayon en fraction de la hauteur), opacité maximale basse, vitesse
## de respiration en rad/s. La couche recopie la transformation du décor
## (`_layout_base_view` : scène calée à gauche ou décalée de la gouttière).
const GLOW_SPECS := [
	{"center": Vector2(0.53, 0.36), "radius": 0.20, "color": Color(0.72, 0.52, 1.00), "alpha": 0.06, "speed": 0.36},
	{"center": Vector2(0.76, 0.36), "radius": 0.27, "color": Color(1.00, 0.70, 0.36), "alpha": 0.08, "speed": 0.30},
	{"center": Vector2(0.42, 0.62), "radius": 0.60, "color": Color(0.22, 0.40, 0.95), "alpha": 0.06, "speed": 0.24},
]
const SAVE_PATH := ShipState.PROFILE_PATH
## Nœuds anonymes du décor décalés au bord droit en largeur étendue :
## croix de fermeture, panneau du compteur de cristaux, bouton « + ».
const CLOSE_ANIMATION := 4
const CRYSTAL_COUNTER_ANIMATION := 131
const CRYSTAL_PLUS_ANIMATION := 203

var state: ShipState = null
var overlay: ShopOverlay = null
var _frame: ColorRect = null
var _stage: Control = null
var _base_view: Control = null
## Lueur d'ambiance très légère entre le décor et la boutique.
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

	_frame = ColorRect.new()
	_frame.color = Color("#263042")
	_frame.position = Vector2(-2, -2)
	_frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	_stage.add_child(_frame)

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "shop")
	_base_view.call("set_hidden_names",
		PackedStringArray(SHOP_GEOMETRY.HIDDEN_BASE_NAMES))
	_base_view.call("set_hidden_self_animations",
		PackedInt32Array([SHOP_GEOMETRY.TRASH_ICON_ANIMATION]))
	_stage.add_child(_base_view)
	_install_backdrop_glow(GLOW_SPECS, _base_view)

	overlay = ShopOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.custom_minimum_size = Vector2(App.STAGE_SIZE)
	overlay.position = Vector2.ZERO
	overlay.state_changed.connect(_on_state_changed)
	overlay.back_requested.connect(_on_back_requested)
	overlay.module_bought.connect(_on_module_bought)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_shop_layout(self.get_node_or_null("shopLayout"))


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_freeze_backdrop_glow(_render_mode)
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
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond couvre
	## toute la largeur. Sur mobile (ou dans les tests de zone sûre), le panneau
	## d'inventaire du décor est remplacé par le HUD cadré de l'overlay : compact
	## en 16:9 ou avec une grande encoche, large et responsive au-delà de
	## 968 px logiques. La grille boutique et la rangée information + VENDRE sont
	## recentrées, la croix et le compteur s'ancrent au bord droit. Le nœud
	## `trash` du décor reçoit le décalage du cadre VENDRE (SELL_SHIFT) et celui
	## de la rangée basse calculé par l'overlay.
	overlay.framed_inventory = _uses_framed_inventory()
	var logical := _layout_extended_stage(_stage, overlay, _frame)
	var extra := maxf(0.0, _overlay_logical_size.x - App.STAGE_SIZE.x)
	var bottom := overlay.bottom_offset.x
	var hidden := PackedStringArray(SHOP_GEOMETRY.HIDDEN_BASE_NAMES)
	if overlay.inventory_panel_rect.size.x > 0.0:
		hidden.append("defaultAcceptor")
	if _base_view != null and _base_view.has_method("set_hidden_names"):
		_base_view.call("set_hidden_names", hidden)
	var shifts := {
		"trash": SHOP_GEOMETRY.SELL_SHIFT + bottom,
	}
	shifts["anim:%d" % CLOSE_ANIMATION] = extra
	shifts["anim:%d" % CRYSTAL_COUNTER_ANIMATION] = extra
	shifts["anim:%d" % CRYSTAL_PLUS_ANIMATION] = extra
	_layout_base_view(_base_view, logical, 0.0, shifts)


func _uses_framed_inventory() -> bool:
	## HUD cadré actif sur mobile/Android (y compris 16:9 et grande encoche),
	## dans les tests de zone sûre et en capture mobile. En 820 bureau/éditeur,
	## le panneau du décor reste pour la comparaison visuelle de référence.
	return SAFE_AREA.is_supported() or _forced_safe_local.size.x > 0.0 \
		or STAGE_LAYOUT.fill_width_enabled()


func _on_state_changed() -> void:
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[Shop] sauvegarde impossible : %s" % state.error)


func _on_module_bought(type_id: int, level: int) -> void:
	if _render_mode:
		return
	UxState.mark_shop_seen_up_to(type_id, level)


func _on_back_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
		UxState.mark_shop_seen(state.unlocked_modules)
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
	_freeze_backdrop_glow(true)
	if overlay != null:
		overlay.set_state(value)


func get_state() -> ShipState:
	return state
