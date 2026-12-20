extends "res://scripts/ui/safe_area_screen.gd"
## Écran `mainMenu` original, route `main_menu`.
##
## Le décor, le logo et les quatre boutons viennent de la scène extraite. La
## couche interactive reproduit les actions de MainMenu.as : continuer vers le
## hangar, ouvrir les réglages, les trophées et les records. Le bouton « Plus
## de jeux » (moreGames) est retiré, icône comprise. Le classement Google Play
## n'existe pas dans la reconstruction : Records ouvre l'écran local (score,
## niveau, essais) au lieu d'un faux classement.

const BASE_SCENE := preload("res://scripts/viewer/scene_view.gd")
const OVERLAY := preload("res://scripts/menu/main_menu_overlay.gd")
const GLOW := preload("res://scripts/menu/background_glow.gd")
const GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
## Fond d'accueil fourni : obligatoire, affiché en couverture plein écran.
## Le décor BG_mainMenu d'origine est toujours masqué derrière lui.
const BACKDROP_PATH := "res://assets/sprites/fonddujeu.png"
## Version 3x (4128 x 2304, Lanczos + netteté) utilisée dès que le stage
## dépasse 1,5x : en 1080p/1440p/4K le fond est réduit au lieu d'être agrandi.
## Le rendu 820 x 480 garde la source d'origine, pour les références visuelles.
const BACKDROP_HD_PATH := "res://assets/sprites/hd/fonddujeu_hd.webp"
const BACKDROP_HD_MIN_SCALE := 1.5
## Les animations 168 (fond), 169 (logo bitmap), 170 (vaisseau d'origine,
## déjà dans le fond), 18/171/172 (anciens boutons rouges d'origine) et 173
## (bouton « Plus de jeux ») de la scène d'origine sont masquées : voir
## `main_menu_geometry.gd`. Le logo est remplacé par un titre TTF et les
## boutons par les panneaux vectoriels de `main_menu_skin.gd`.

var state: ShipState = null
var overlay = null
var _stage: Control = null
var _base_view: Control = null
var _background: ColorRect = null
var _frame: ColorRect = null
var _backdrop: TextureRect = null
## Lueur d'ambiance très légère entre le fond et le menu.
var _glow: Control = null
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
	_background = ColorRect.new()
	_background.color = Color("#080c14")
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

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
	_base_view.call("set_scene", "mainMenu")
	## Le fond spatial, le logo bitmap, le vaisseau, les anciens boutons rouges
	## et le bouton « Plus de jeux » d'origine sont masqués (voir
	## `main_menu_geometry.gd`).
	_base_view.call("set_hidden_animations", GEOMETRY.hidden_animations())
	_stage.add_child(_base_view)

	overlay = OVERLAY.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.continue_requested.connect(_on_continue_requested)
	overlay.settings_requested.connect(_on_settings_requested)
	overlay.trophies_requested.connect(_on_trophies_requested)
	overlay.records_requested.connect(_on_records_requested)
	_stage.add_child(overlay)
	# Les rectangles éditables vivent dans les nœuds du layout : le jeu
	# les lit puis cache le layout, donc un seul overlay dessine.
	overlay.sync_main_menu_layout(self.get_node_or_null("MainMenuLayout"))
	_apply_backdrop(_read_backdrop_texture())
	_add_backdrop_glow()


## Repli si l'asset n'est pas importé (exécution depuis les sources) : garder
## la texture évite de relire le PNG à chaque retour au menu.
static var _backdrop_fallback: Texture2D = null


func _read_backdrop_texture() -> Texture2D:
	## L'asset importé est la voie normale, servie par le cache de `App` : sans
	## lui, chaque retour au menu relisait et recréait la texture (15 ms de
	## décodage mesurés, davantage sur Android). Le décodage direct couvre une
	## exécution depuis les sources avant la première importation Godot.
	if ResourceLoader.exists(BACKDROP_PATH):
		var cached := App.load_texture(BACKDROP_PATH)
		if cached != null:
			return cached
	if _backdrop_fallback != null:
		return _backdrop_fallback
	if FileAccess.file_exists(BACKDROP_PATH):
		var image := Image.load_from_file(BACKDROP_PATH)
		if image != null and not image.is_empty():
			_backdrop_fallback = ImageTexture.create_from_image(image)
			return _backdrop_fallback
	return null


func _update_backdrop_resolution() -> void:
	## Choisit la source HD quand l'écran affiche le fond au-delà de 1,5x, avec
	## les mipmaps pour éviter le scintillement en réduction. En 820 x 480
	## (référence visuelle), la source d'origine reste utilisée à l'identique.
	if _backdrop == null or _stage == null:
		return
	var source := App.backdrop_source(BACKDROP_PATH, BACKDROP_HD_PATH,
		_stage.scale.x, BACKDROP_HD_MIN_SCALE)
	var texture: Texture2D = source.get("texture") as Texture2D
	var use_hd := bool(source.get("hd", false))
	if texture == null:
		use_hd = false
		texture = _read_backdrop_texture()
	if _backdrop.texture != texture:
		_backdrop.texture = texture
	_backdrop.texture_filter = (CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if use_hd else CanvasItem.TEXTURE_FILTER_LINEAR)


func _add_backdrop_glow() -> void:
	## Lueur très légère au-dessus du fond, derrière le titre et les boutons :
	## deux halos doux qui respirent lentement, sans capter d'entrée et
	## éteints en mode rendu.
	if _glow != null or _backdrop == null:
		return
	_glow = GLOW.new()
	_glow.name = "BackdropGlow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	move_child(_glow, _backdrop.get_index() + 1)
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.call("set_glows", GLOW.MAIN_MENU_GLOWS)


func _apply_backdrop(texture: Texture2D) -> void:
	## Active le fond plein écran derrière le logo et les boutons. Le décor
	## d'origine est masqué sans condition : le fond fourni est la référence.
	if _backdrop == null:
		_backdrop = TextureRect.new()
		_backdrop.name = "Backdrop"
		_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		## Toute la fenêtre, même hors du stage 16:9 : le cadre et la couleur de
		## fond de SceneView sont retirés pour laisser voir l'image.
		_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		## Couverture centrée : l'image remplit l'écran sans être déformée ;
		## les bords excédentaires sont rognés si le rapport diffère.
		_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(_backdrop)
		## Juste derrière le stage (donc derrière le logo et les boutons), mais
		## devant le ColorRect de lettrage : sinon ce rectangle opaque masque
		## l'image sur les bandes latérales.
		move_child(_backdrop, _stage.get_index())
	_backdrop.texture = texture
	## Anchors pleine fenêtre : le TextureRect prend la taille du menu et suit
	## ses redimensionnements. Ne pas forcer `size` ici, sinon Godot écrase
	## la taille après `_ready` et signale des ancres opposées inégales.
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _frame != null:
		_frame.visible = false
	if _base_view != null:
		_base_view.draw_background_color = false
		## Réappliquer les masques : `set_hidden_animations` remplace la liste
		## entière, et ni le logo ni le bouton ne doivent réapparaître avec le fond.
		_base_view.set_hidden_animations(GEOMETRY.hidden_animations())
	queue_redraw()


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
			var load_error := state.error
			var preserved := FileAccess.file_exists(_save_path) \
				or FileAccess.file_exists(_save_path + ".bak")
			state = ShipState.create_default(catalog)
			if preserved and not _render_mode:
				push_warning("[MainMenu] sauvegarde conservée : %s" % load_error)
				overlay.set_notice(DataStore.get_text("UI_MENU_SAVE_CORRUPT", "default"))
	overlay.set_state(state)
	if overlay.has_method("set_render_mode"):
		overlay.call("set_render_mode", _render_mode)
	Audio.enter_scene("mainMenu")
	queue_redraw()


func _layout_stage() -> void:
	if _stage == null:
		return
	## Largeur logique étendue sans étirement (mobile 20:9) : le fond reste
	## plein écran, les icônes et boutons s'ancrent au bord droit.
	var logical := _layout_extended_stage(_stage, overlay, _frame)
	var extra := maxf(0.0, _overlay_logical_size.x - App.STAGE_SIZE.x)
	_layout_base_view(_base_view, logical, extra)
	_update_backdrop_resolution()


func _on_continue_requested() -> void:
	if _render_mode or state == null:
		return
	if not state.save_to_file(_save_path):
		push_warning("[MainMenu] sauvegarde impossible : %s" % state.error)
	Router.goto(continue_route(), {"state": state, "savePath": _save_path})


func _on_settings_requested() -> void:
	if _render_mode or state == null:
		return
	Router.goto("settings", {"state": state, "returnRoute": "main_menu", "savePath": _save_path})


func _on_trophies_requested() -> void:
	if _render_mode or state == null:
		return
	Router.goto("trophies", {"state": state, "savePath": _save_path})


func _on_records_requested() -> void:
	if _render_mode or state == null:
		return
	Router.goto("records", {"state": state, "savePath": _save_path})


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func set_preview_state(value: ShipState) -> void:
	state = value
	_render_mode = true
	_configured = true
	if overlay != null:
		overlay.set_state(value)
	if _glow != null:
		_glow.call("set_render_mode", true)


func get_state() -> ShipState:
	return state


func continue_route() -> String:
	## Une victoire interrompue doit rouvrir les choix avant toute autre partie.
	## Sinon Continuer ouvre le hangar, centre de commandement du joueur.
	if state != null and not state.pending_reward.is_empty():
		return "game"
	return "hangar"
