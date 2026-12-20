extends Control
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SAFE_AREA := preload("res://scripts/ui/android_safe_area.gd")
## Chargés à la première utilisation : le tutoriel seulement s'il est actif,
## le popup seulement si le joueur a des conteneurs. Cela retire leur
## compilation du premier affichage du hangar quand ils ne servent pas.
const TUTORIAL_PATH := "res://scripts/ux/tutorial_overlay.gd"
const CONTAINER_POPUP_PATH := "res://scripts/hangar/container_popup.gd"
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
## Écran de hangar Godot : décor statique de l'étape 1 + couche interactive.
##
## L'écran reçoit un ShipState, le rend et sauvegarde cet état. Seul le
## lancement délègue au Router, après validation du vaisseau ; le reste du
## hangar ne dépend ni du Router ni du DataStore.
##
## Sur Android en paysage, le décor reste plein écran mais l'overlay (HUD,
## grille et vaisseau) est placé dans la zone sûre : encoche, découpes et
## coins arrondis. Bureau et tablette 4:3 gardent leur cadrage.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
const GLOW := preload("res://scripts/menu/background_glow.gd")
## Halos très légers du fond statique (image étirée à la largeur logique) :
## centre et rayon en fractions de la couche, opacité maximale basse, vitesse
## de respiration en rad/s.
const GLOW_SPECS := [
	{"center": Vector2(0.27, 0.62), "radius": 0.55, "color": Color(0.78, 0.52, 0.95), "alpha": 0.08, "speed": 0.36},
	{"center": Vector2(0.78, 0.34), "radius": 0.42, "color": Color(0.95, 0.60, 0.72), "alpha": 0.06, "speed": 0.27},
]
const HANGAR_BACKGROUND_PATH := "res://assets/sprites/backgroundhangar.png"
## Version 3x (4032 x 2268, Lanczos + netteté) utilisée dès que le stage
## dépasse 1,5x : en 1080p/1440p/4K le décor est réduit au lieu d'être agrandi.
## Le rendu 820 x 480 garde la source d'origine, pour les références visuelles.
const HANGAR_BACKGROUND_HD_PATH := "res://assets/sprites/hd/backgroundhangar_hd.webp"
const HANGAR_BACKGROUND_HD_MIN_SCALE := 1.5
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
## Voile posé entre le décor et l'overlay : la nébuleuse fournie est claire et
## concurrençait la grille, les modules et le HUD. L'assombrir garde le même
## décor, mais rend le vaisseau et les textes beaucoup plus lisibles.
const BACKGROUND_SHADE := Color(0.012, 0.02, 0.045, 0.56)

var state: ShipState
var overlay: HangarOverlay
var _stage: Control
var _frame: ColorRect
var _background: TextureRect
var _base_view: Control
var _background_shade: ColorRect
## Lueur d'ambiance très légère entre le voile sombre et le HUD.
var _glow: Control = null
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH
## Délai de vérification de la zone sûre Android : un demi-tour à 180° peut
## changer le côté de l'encoche sans changer la taille de la fenêtre.
const SAFE_AREA_POLL_INTERVAL := 0.5
var _safe_area_poll := 0.0
var _last_safe_area := Rect2i()
var _tutorial_overlay: Control = null
var _container_popup: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	set_process(SAFE_AREA.is_supported())


func _process(delta: float) -> void:
	if not SAFE_AREA.is_supported():
		return
	_safe_area_poll += delta
	if _safe_area_poll < SAFE_AREA_POLL_INTERVAL:
		return
	_safe_area_poll = 0.0
	if _read_safe_area() != _last_safe_area:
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

	_frame = ColorRect.new()
	_frame.color = Color("#263042")
	_frame.position = Vector2(-2, -2)
	_frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	_stage.add_child(_frame)

	## Le fond du SWF est remplacé par l'image fournie. Elle reste dans le
	## stage (et sous le vaisseau/HUD), pour suivre le même cadrage que le
	## décor d'origine ; `bg` est masqué plus bas.
	# Le fond est choisi par `_update_background_resolution`, après le calcul
	# de l'échelle du stage : sur un écran large, charger d'abord l'image 1x
	# puis la remplacer par la version HD coûtait un décodage PNG inutile.
	_background = TextureRect.new()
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

	## Voile sombre entre le décor et le HUD : le fond reste visible, mais
	## n'écrase plus la grille, les modules et les textes.
	_background_shade = ColorRect.new()
	_background_shade.name = "BackgroundShade"
	_background_shade.color = BACKGROUND_SHADE
	_background_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_background_shade)

	_glow = GLOW.new()
	_glow.name = "BackdropGlow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_glow)
	_glow.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_glow.size = Vector2(App.STAGE_SIZE)
	_glow.call("set_glows", GLOW_SPECS)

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
	overlay.farm_requested.connect(_on_farm_requested)
	overlay.containers_requested.connect(_on_containers_requested)
	overlay.sync_hud_layout(get_node_or_null("HudLayout"))
	_stage.add_child(overlay)


func setup(params: Dictionary) -> void:
	if not _configured:
		_configure(params)


func _configure(params: Dictionary) -> void:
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
		if not catalog.loaded:
			push_error("[Hangar] catalogue indisponible : %s" % catalog.error)
			state = ShipState.new(catalog)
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
	_sync_tutorial()
	_sync_container_popup()
	if not _render_mode and not _container_popup_active() and overlay is Control:
		call_deferred("_focus_overlay")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var stage_size := STAGE_LAYOUT.fit_hangar(_stage, Rect2(Vector2.ZERO, size))
	if _glow != null:
		_glow.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_glow.size = stage_size
	_update_background_resolution()
	if _frame != null:
		_frame.position = Vector2(-2, -2)
		_frame.size = stage_size + Vector2(4, 4)
	## Le décor et le fond restent plein écran ; seuls le HUD, la grille et
	## le vaisseau (l'overlay) sont repliés dans la zone sûre Android.
	var raw_safe := _read_safe_area()
	_last_safe_area = raw_safe
	var full_height := _stage.position.y <= 0.5 \
		and _stage.position.y + stage_size.y * _stage.scale.y >= size.y - 0.5
	_layout_overlay_in_safe_area(stage_size, _safe_area_local(raw_safe, full_height))
	_update_tutorial_rects()


func _update_background_resolution() -> void:
	## Source HD au-delà de 1,5x, avec mipmaps pour la réduction ; la référence
	## visuelle 820 x 480 garde la texture d'origine à l'identique.
	if _background == null or _stage == null:
		return
	var source := App.backdrop_source(HANGAR_BACKGROUND_PATH,
		HANGAR_BACKGROUND_HD_PATH, _stage.scale.x, HANGAR_BACKGROUND_HD_MIN_SCALE)
	var texture: Texture2D = source.get("texture") as Texture2D
	var use_hd := bool(source.get("hd", false))
	if texture != null and _background.texture != texture:
		_background.texture = texture
	_background.texture_filter = (CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if use_hd else CanvasItem.TEXTURE_FILTER_LINEAR)


func _read_safe_area() -> Rect2i:
	if not SAFE_AREA.is_supported():
		return Rect2i()
	return DisplayServer.get_display_safe_area()


func _safe_area_local(raw_safe: Rect2i, protect_corners: bool) -> Rect2:
	var full := Rect2(Vector2.ZERO, size)
	if not SAFE_AREA.is_supported():
		return full
	var window_size := Vector2(DisplayServer.window_get_size())
	return SAFE_AREA.control_rect(size, window_size, raw_safe, protect_corners)


func _layout_overlay_in_safe_area(stage_size: Vector2, safe_local: Rect2) -> void:
	if overlay == null:
		return
	var safe_stage := SAFE_AREA.stage_rect(safe_local, _stage.position,
		_stage.scale, stage_size)
	var logical_size := STAGE_LAYOUT.fit_hangar(overlay, safe_stage)
	overlay.apply_stage_layout(logical_size)
	if _tutorial_overlay != null:
		_tutorial_overlay.call("apply_stage_layout", logical_size)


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
	if _render_mode or state == null or _container_popup_active():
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
	if _render_mode or state == null or _container_popup_active():
		return
	state.save_to_file(_save_path)
	Router.goto("map", {"state": state, "savePath": _save_path})


func _on_shop_requested() -> void:
	if _render_mode or state == null or _container_popup_active():
		return
	state.save_to_file(_save_path)
	Router.goto("shop", {"state": state, "savePath": _save_path})


func _on_settings_requested() -> void:
	if _render_mode or state == null or _container_popup_active():
		return
	state.save_to_file(_save_path)
	Router.goto("settings", {"state": state, "returnRoute": "hangar", "savePath": _save_path})


func _on_craft_requested() -> void:
	if _render_mode or state == null or _container_popup_active() or not overlay.lab_visible():
		return
	state.save_to_file(_save_path)
	Router.goto("craft", {"state": state, "savePath": _save_path})


func _on_farm_requested() -> void:
	## La Faille est un sas séparé : le hangar sauvegarde d'abord l'état
	## courant, puis le portail décide si le vaisseau peut entrer. Aucun niveau
	## de campagne n'est sélectionné par ce chemin.
	if _render_mode or state == null or _container_popup_active():
		return
	state.save_to_file(_save_path)
	Router.goto("farm", {"state": state, "savePath": _save_path})


func handle_back() -> bool:
	## Depuis l'ajout de mainMenu, le retour quitte le hangar vers le menu au
	## lieu de fermer directement l'application.
	if _container_popup_active():
		return true
	if _render_mode or state == null:
		return false
	state.save_to_file(_save_path)
	Router.goto("main_menu", {"state": state, "savePath": _save_path})
	return true


func set_preview_state(value: ShipState, selected: String = "") -> void:
	state = value
	_render_mode = true
	_configured = true
	if _glow != null:
		_glow.call("set_render_mode", true)
	if _container_popup != null:
		if is_instance_valid(_container_popup):
			_container_popup.queue_free()
		_container_popup = null
	if overlay != null:
		overlay.set_state(value, selected)
		# Aperçu des rendus : flammes figées sur la pose de la frame 0.
		overlay.set_render_mode(true)
		_apply_base_hud_mask()


func get_state() -> ShipState:
	return state


func get_tutorial_overlay() -> Control:
	return _tutorial_overlay


func get_container_popup() -> Control:
	return _container_popup


func _tutorial_rects() -> Dictionary:
	if overlay == null:
		return {}
	return overlay.tutorial_rects()


func _sync_tutorial() -> void:
	## Tutoriel guidé du hangar : ajouté comme enfant de l'overlay pour suivre
	## exactement sa zone sûre et ses coordonnées. Jamais en mode rendu.
	var had_tutorial := _tutorial_overlay != null
	if _tutorial_overlay != null:
		_tutorial_overlay.queue_free()
		_tutorial_overlay = null
	if _render_mode or state == null or overlay == null:
		return
	if not UxState.tutorial_active() or UxState.tutorial_stage != UxState.STAGE_HANGAR:
		if had_tutorial and overlay is Control and not _container_popup_active():
			(overlay as Control).focus_mode = Control.FOCUS_ALL
			if is_inside_tree():
				call_deferred("_focus_overlay")
		return
	if overlay is Control:
		(overlay as Control).focus_mode = Control.FOCUS_NONE
	var steps := GUIDE_MODEL.tutorial_steps("hangar", overlay.lab_visible())
	var tutorial_script := load(TUTORIAL_PATH) as Script
	if tutorial_script == null:
		return
	_tutorial_overlay = tutorial_script.new()
	_tutorial_overlay.name = "TutorialOverlay"
	_tutorial_overlay.position = Vector2.ZERO
	_tutorial_overlay.size = Vector2(App.STAGE_SIZE)
	overlay.add_child(_tutorial_overlay)
	_tutorial_overlay.step_changed.connect(_on_tutorial_step_changed)
	_tutorial_overlay.finished.connect(_on_tutorial_finished)
	_tutorial_overlay.skipped.connect(_on_tutorial_skipped)
	_tutorial_overlay.target_clicked.connect(_on_tutorial_target_clicked)
	_tutorial_overlay.call("setup", steps, _tutorial_rects(), UxState.tutorial_step, false)
	if overlay is Control:
		var overlay_size := (overlay as Control).size
		if overlay_size.x > 0.0 and overlay_size.y > 0.0:
			_tutorial_overlay.call("apply_stage_layout", overlay_size)


func _sync_container_popup() -> void:
	## Popup modal des conteneurs : ajouté après le tutoriel pour rester
	## au-dessus, jamais en mode rendu. Tant qu'il est actif, il bloque les
	## clics, les raccourcis et le retour vers le menu.
	if _container_popup != null:
		if is_instance_valid(_container_popup):
			_container_popup.queue_free()
		_container_popup = null
	if _render_mode or state == null or overlay == null:
		return
	if state.containers.is_empty():
		return
	if overlay is Control:
		(overlay as Control).focus_mode = Control.FOCUS_NONE
	var popup_script := load(CONTAINER_POPUP_PATH) as Script
	if popup_script == null:
		return
	_container_popup = popup_script.new()
	_container_popup.name = "ContainerPopup"
	_container_popup.size = Vector2(App.STAGE_SIZE)
	overlay.add_child(_container_popup)
	_container_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container_popup.connect("container_opened", _on_container_opened)
	_container_popup.connect("closed", _on_container_popup_closed)
	# Le popup est déplacé au-dessus du tutoriel avant de prendre le focus :
	# réordonner un enfant ensuite ferait perdre le focus clavier.
	if overlay.get_child_count() > 0:
		overlay.move_child(_container_popup, overlay.get_child_count() - 1)
	_container_popup.call("setup", state)


func _container_popup_active() -> bool:
	if _container_popup == null or not is_instance_valid(_container_popup):
		return false
	return bool(_container_popup.call("is_active"))


func _on_containers_requested() -> void:
	## Le popup reste le seul chemin d'ouverture dans l'écran : même après
	## PLUS TARD, le bouton CONTENEURS rouvre le popup.
	if _render_mode or state == null or overlay == null:
		return
	if _container_popup_active():
		return
	_sync_container_popup()


func _on_container_opened(_result: Dictionary) -> void:
	if _render_mode or state == null:
		return
	_on_state_changed()
	if overlay != null:
		overlay.queue_redraw()


func _on_container_popup_closed() -> void:
	if _container_popup != null:
		if is_instance_valid(_container_popup):
			_container_popup.queue_free()
		_container_popup = null
	if _render_mode or state == null or overlay == null:
		return
	if _tutorial_overlay != null and overlay is Control:
		(overlay as Control).focus_mode = Control.FOCUS_NONE
		_tutorial_overlay.call("_focus_default")
	elif overlay is Control:
		(overlay as Control).focus_mode = Control.FOCUS_ALL
		if is_inside_tree():
			call_deferred("_focus_overlay")
	overlay.queue_redraw()


func _focus_overlay() -> void:
	## Appel différé : l'écran ou l'overlay peut avoir quitté l'arbre entre-temps.
	if not is_inside_tree() or overlay == null or not is_instance_valid(overlay):
		return
	if _container_popup_active():
		return
	if overlay is Control and (overlay as Control).is_inside_tree() \
			and (overlay as Control).focus_mode != Control.FOCUS_NONE:
		(overlay as Control).grab_focus()


func _update_tutorial_rects() -> void:
	if _tutorial_overlay != null:
		_tutorial_overlay.call("set_rects", _tutorial_rects())


func _on_tutorial_step_changed(index: int) -> void:
	UxState.set_tutorial_step(index)


func _on_tutorial_finished() -> void:
	if _tutorial_overlay == null:
		return
	var step: Dictionary = _tutorial_overlay.call("current_step")
	var count := int(_tutorial_overlay.call("step_count"))
	UxState.advance_tutorial(count)
	var ready := str(step.get("id", "")) == "hangar_ready"
	_sync_tutorial()
	if ready and not _render_mode and state != null and not _container_popup_active():
		state.save_to_file(_save_path)
		Router.goto("map", {"state": state, "savePath": _save_path})


func _on_tutorial_target_clicked(step_id: String) -> void:
	## Le clic sur la cible surlignée exécute la vraie action du hangar.
	## L'étape avance d'abord, l'action part au tour suivant.
	if _render_mode or state == null or overlay == null or _container_popup_active():
		return
	match step_id:
		"hangar_module":
			overlay.call_deferred("_tutorial_select_module")
		"hangar_upgrade":
			overlay.call_deferred("_upgrade_ship")
		"hangar_map":
			call_deferred("_on_map_requested")
		"hangar_shop":
			call_deferred("_on_shop_requested")
		"hangar_farm":
			call_deferred("_on_farm_requested")
		"hangar_launch":
			call_deferred("_on_launch_requested")
		"hangar_craft":
			call_deferred("_on_craft_requested")


func _on_tutorial_skipped() -> void:
	UxState.skip_tutorial()
	_sync_tutorial()






