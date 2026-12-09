extends Control
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
## Écran de hangar Godot : décor statique de l'étape 1 + couche interactive.
##
## L'écran reçoit un ShipState, le rend et sauvegarde cet état. Seul le
## lancement délègue au Router, après validation du vaisseau ; le reste du
## hangar ne dépend ni du Router ni du DataStore.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
const HANGAR_BACKGROUND_PATH := "res://assets/sprites/backgroundhangar.png"
## Les mains d'aide du SWF (glisser, lancer, boutique) ne sont pas des éléments
## du décor. `highlight` : Hangar.as masque cette copie statique (UI_module_hl,
## 56 x 56, alpha 0.51, à 218, 329) et la déplace sur le module survolé ; laisser
## le décor la dessiner fige un carré vert en bas à gauche du hangar.
##
## Le HUD statique du SWF est masqué et redessiné en HD par HangarOverlay :
## panneau de stock, cadre de description (et son portrait de pilote), compteurs,
## boutons, cible de cristaux et bouton de lancement. Les noms couvrent les
## nœuds nommés ; `HIDDEN_BASE_ANIMATIONS` retire les boutons et icônes sans nom.
## Le groupe `bg` du SWF est ajouté en plus quand `backgroundhangar.png` est
## chargé : l'image plein stage remplace ses nébuleuses, planètes et ombre.
## `shopAlert` (alerte de boutique) et `Pic_add` (203, « + » de cristaux lié à
## l'IAP) restent sans équivalent HD : le bouton BOUTIQUE est dessiné sans
## badge, et les cristaux s'affichent sans bouton d'achat.
const HIDDEN_BASE_NAMES := [
	"dragHelp", "launchHelp", "shopAlert", "highlight",
	"defaultAcceptor", "descFrame", "fuelCounter", "capacityCounter",
	"controlCounter", "crystallsCounter", "planetName", "mapBtn", "labBtn",
]
## 101 lancement, 102/103/104 carte/réglages/boutique, 131 fond des cristaux,
## 148/149/150/185 icônes capacité/carburant/pilotes/planète, 203 bouton `+`.
const HIDDEN_BASE_ANIMATIONS := [101, 102, 103, 104, 131, 148, 149, 150, 185, 203]

var state: ShipState
var overlay: HangarOverlay
var _stage: Control
var _background: TextureRect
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

	## Le fond du SWF est remplacé par l'image fournie. Elle reste dans le
	## stage (et sous le vaisseau/HUD), pour suivre le même cadrage que le
	## décor d'origine ; `bg` est masqué plus bas.
	var background_texture := App.load_texture(HANGAR_BACKGROUND_PATH)
	if background_texture != null:
		_background = TextureRect.new()
		_background.texture = background_texture
		_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(_background)

	_base_view = BASE_SCENE.new()
	_base_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_view.call("set_scene", "hangar")
	if _background != null:
		# Sans cela, la couleur de fond de la scène couvrirait l'image.
		_base_view.set("draw_background_color", false)
	# Les tutoriels originaux retirent les mains d'aide après la première
	# action, ce que la reconstruction ne rejoue pas. Le HUD statique est
	# remplacé par le dessin HD de l'overlay.
	_stage.add_child(_base_view)
	_apply_base_hud_mask()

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
	overlay.farm_requested.connect(_on_farm_requested)
	overlay.sync_hud_layout(get_node_or_null("HudLayout"))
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
	_apply_base_hud_mask()
	Audio.enter_scene("hangar")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	STAGE_LAYOUT.apply(_stage, size)


func _on_state_changed() -> void:
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[Hangar] sauvegarde impossible : %s" % state.error)


func _apply_base_hud_mask() -> void:
	## Masque une fois le HUD statique du SWF : le HUD HD dessine ses propres
	## panneaux, compteurs, boutons et son bouton atelier (visible seulement à
	## partir de quatre ingénieurs). Idempotent, pour les reconfigurations et
	## les tests qui remettent les noms cachés à zéro.
	if _base_view == null:
		return
	var hidden := PackedStringArray(HIDDEN_BASE_NAMES)
	if _background != null:
		hidden.append("bg")
	var animations := PackedInt32Array(HIDDEN_BASE_ANIMATIONS)
	if _base_view.get("hidden_names") == hidden \
			and _base_view.get("hidden_animations") == animations:
		return
	_base_view.call("set_hidden_names", hidden)
	_base_view.call("set_hidden_animations", animations)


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


func _on_farm_requested() -> void:
	## La Faille est un sas séparé : le hangar sauvegarde d'abord l'état
	## courant, puis le portail décide si le vaisseau peut entrer. Aucun niveau
	## de campagne n'est sélectionné par ce chemin.
	if _render_mode or state == null:
		return
	state.save_to_file(_save_path)
	Router.goto("farm", {"state": state, "savePath": _save_path})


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
		_apply_base_hud_mask()


func get_state() -> ShipState:
	return state






