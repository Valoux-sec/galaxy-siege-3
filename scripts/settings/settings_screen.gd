extends "res://scripts/ui/safe_area_screen.gd"
## Écran de réglages (route `settings`), reconstruit depuis SettingsScene.as.
##
## Le décor, la musique 40 et les boutons music/fx proviennent de la scène
## extraite. Les volumes sont appliqués immédiatement par l'autoload Audio et
## sauvegardés avec les clés MUSVOL/FXVOL/MUSENABLED/FXENABLED de l'APK.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH

var state: ShipState = null
var overlay: SettingsOverlay = null
var _frame: ColorRect = null
var _stage: Control = null
var _base_view: Control = null
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH
var _return_route := "hangar"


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
	_base_view.call("set_scene", "settings")
	_base_view.call("set_hidden_names", PackedStringArray([
		"fxButton", "musicButton", "title", "homeBtn", "contBtn", "resetBtn",
	]))
	_stage.add_child(_base_view)

	overlay = SettingsOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.custom_minimum_size = Vector2(App.STAGE_SIZE)
	overlay.position = Vector2.ZERO
	overlay.back_requested.connect(_on_back_requested)
	overlay.reset_requested.connect(_on_reset_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds `SettingsLayout` : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_settings_layout(self.get_node_or_null("SettingsLayout"))


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_return_route = str(params.get("returnRoute", "hangar"))
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	if params.has("state") and params["state"] is ShipState:
		state = params["state"]
	else:
		var catalog := ModuleCatalog.new()
		state = ShipState.new(catalog)
		if not state.load_from_file(_save_path) or state.modules.is_empty():
			state = ShipState.create_default(catalog)
	Audio.enter_scene("settings")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond couvre
	## toute la largeur, les réglages restent centrés, Continuer à droite.
	var logical := _layout_extended_stage(_stage, overlay, _frame)
	_layout_base_view(_base_view, logical, 0.0)


func _on_back_requested() -> void:
	if _render_mode:
		return
	if state != null:
		state.save_to_file(_save_path)
	Router.goto(_return_route, {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	if _render_mode:
		return false
	# Le bouton retour ferme d'abord la confirmation de réinitialisation,
	# au lieu de quitter les réglages en laissant la question à l'écran.
	if overlay != null and overlay.cancel_confirm():
		return true
	_on_back_requested()
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func _on_reset_requested() -> void:
	if _render_mode:
		return
	Audio.reset_settings()
	UxState.reset_all()
	var catalog := ModuleCatalog.new()
	var fresh := ShipState.create_default(catalog)
	# Réinitialisation explicitement demandée : les fichiers illisibles sont
	# d'abord archivés en `.corrupt` plutôt que perdus définitivement.
	if not fresh.save_to_file(_save_path, true):
		push_warning("[Settings] réinitialisation non sauvegardée : %s" % fresh.error)
	state = fresh
	Router.goto(_return_route, {"state": fresh, "savePath": _save_path})


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true


func get_state() -> ShipState:
	return state
