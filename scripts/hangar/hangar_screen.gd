extends Control
## Écran de hangar Godot : décor statique de l'étape 1 + couche interactive.
##
## L'écran reçoit un ShipState, le rend et sauvegarde cet état. Seul le
## lancement délègue au Router, après validation du vaisseau ; le reste du
## hangar ne dépend ni du Router ni du DataStore.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
## Les mains d'aide du SWF (glisser, lancer, boutique) ne sont pas des éléments
## du décor. `labBtn` est ajouté dynamiquement selon Hangar.labIsVisible.
## `highlight` : Hangar.as masque cette copie statique (UI_module_hl, 56 x 56,
## alpha 0.51, à 218, 329) et la déplace sur le module survolé ; laisser le
## décor la dessiner fige un carré vert en bas à gauche du hangar.
const HIDDEN_BASE_NAMES := ["dragHelp", "launchHelp", "shopAlert", "highlight"]

var state: ShipState
var overlay: HangarOverlay
var _stage: Control
var _base_view: Control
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
	background.color = Color("#0b0e14")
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
	_base_view.call("set_scene", "hangar")
	# Les tutoriels originaux retirent les mains d'aide après la première
	# action, ce que la reconstruction ne rejoue pas.
	_base_view.call("set_hidden_names", PackedStringArray(HIDDEN_BASE_NAMES))
	_stage.add_child(_base_view)

	overlay = HangarOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.custom_minimum_size = Vector2(App.STAGE_SIZE)
	overlay.position = Vector2.ZERO
	overlay.state_changed.connect(_on_state_changed)
	overlay.launch_requested.connect(_on_launch_requested)
	overlay.map_requested.connect(_on_map_requested)
	overlay.shop_requested.connect(_on_shop_requested)
	overlay.settings_requested.connect(_on_settings_requested)
	overlay.craft_requested.connect(_on_craft_requested)
	overlay.modules_requested.connect(_on_modules_requested)
	_stage.add_child(overlay)


func setup(params: Dictionary) -> void:
	if not _configured:
		_configure(params)


func _configure(params: Dictionary) -> void:
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	var catalog := ModuleCatalog.new()
	if not catalog.loaded:
		push_error("[Hangar] catalogue indisponible : %s" % catalog.error)
		state = ShipState.new(catalog)
	elif params.has("state") and params["state"] is ShipState:
		state = params["state"]
	elif bool(params.get("demo", false)):
		state = ShipState.create_demo(catalog)
	else:
		state = ShipState.new(catalog)
		if not _render_mode:
			state.load_from_file(_save_path)
		if state.modules.is_empty():
			state = ShipState.create_default(catalog)
	overlay.set_state(state, str(params.get("selected", "")))
	overlay.set_render_mode(_render_mode)
	_refresh_lab_button()
	Audio.enter_scene("hangar")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	# Le même cadrage que GameScreen : le stage 820 × 480 est agrandi
	# uniformément, sans déformer les proportions, sur Windows comme Android.
	var scale_factor := minf(size.x / float(App.STAGE_SIZE.x),
		size.y / float(App.STAGE_SIZE.y))
	scale_factor = maxf(0.1, scale_factor)
	_stage.scale = Vector2(scale_factor, scale_factor)
	_stage.position = Vector2(
		floorf((size.x - App.STAGE_SIZE.x * scale_factor) / 2.0),
		floorf((size.y - App.STAGE_SIZE.y * scale_factor) / 2.0))


func _on_state_changed() -> void:
	if state != null:
		_refresh_lab_button()
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[Hangar] sauvegarde impossible : %s" % state.error)


func _refresh_lab_button() -> void:
	## Hangar.refresh : `labBtn.visible = labIsVisible()`. Un conteneur
	## d'ingénieur peut faire apparaître l'atelier en cours de partie.
	if _base_view == null:
		return
	var hidden := PackedStringArray(HIDDEN_BASE_NAMES)
	if not overlay.lab_visible():
		hidden.append("labBtn")
	if _base_view.get("hidden_names") == hidden:
		return
	_base_view.call("set_hidden_names", hidden)


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func _on_launch_requested() -> void:
	if _render_mode or state == null:
		return
	if not state.pending_reward.is_empty():
		Router.goto("game", {"state": state, "savePath": _save_path})
		return
	if state.is_level_completed(state.current_level.x, state.current_level.y):
		Router.goto("map", {"state": state, "savePath": _save_path})
		return
	var validation := state.validate_ship()
	if not bool(validation.get("ok", false)):
		push_warning("[Hangar] lancement refusé : %s" % str(validation.get("reason", "")))
		return
	state.save_to_file(_save_path)
	Router.goto("game", {
		"state": state,
		"level": state.current_level.x,
		"levelY": state.current_level.y,
		"savePath": _save_path,
		"returnRoute": "hangar",
	})


func _on_map_requested() -> void:
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("map", {"state": state})


func _on_shop_requested() -> void:
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("shop", {"state": state})


func _on_settings_requested() -> void:
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("settings", {"state": state, "returnRoute": "hangar"})


func _on_craft_requested() -> void:
	if _render_mode or state == null or not overlay.lab_visible():
		return
	state.save_to_file(_save_path)
	Router.goto("craft", {"state": state, "savePath": _save_path})


func _on_modules_requested() -> void:
	## Inspection des modules (`--module-lab`) : outil hors partie, on sauvegarde
	## la progression avant de quitter le hangar.
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("modules")


func handle_back() -> bool:
	## Depuis l'ajout de mainMenu, le retour quitte le hangar vers le menu au
	## lieu de fermer directement l'application.
	if _render_mode or state == null:
		return false
	state.save_to_file(_save_path)
	Router.goto("main_menu")
	return true


func set_preview_state(value: ShipState, selected: String = "") -> void:
	state = value
	_render_mode = true
	_configured = true
	if overlay != null:
		overlay.set_state(value, selected)
		# Aperçu des rendus : flammes figées sur la pose de la frame 0.
		overlay.set_render_mode(true)
		_refresh_lab_button()


func get_state() -> ShipState:
	return state


func reset_preview_default() -> void:
	set_preview_state(ShipState.create_default(), "")


func reset_preview_demo() -> void:
	set_preview_state(ShipState.create_demo(), "")


func reset_preview_catalog() -> void:
	set_preview_state(ShipState.create_catalog_demo(), "")
