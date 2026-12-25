@tool
class_name HangarOverlay
extends "res://scripts/ui/hud_skin.gd"

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")
## Couche interactive du hangar : grille, modules, glisser-déposer, sélection
## et informations. Le décor statique (planètes, vaisseau vide) reste rendu en
## dessous par le SceneView ; le HUD du SWF (panneaux, compteurs, boutons) est
## masqué et redessiné ici en vectoriel : panneaux à coins vifs, icônes dessinées
## et textes TTF, sans agrandir les bitmaps d'origine.

signal state_changed
signal launch_requested
signal map_requested
signal shop_requested
signal settings_requested
signal craft_requested
signal farm_requested
signal containers_requested

## Découpage étape 4 : les rectangles par défaut et la grille vivent dans
## `hangar_geometry.gd`, leur adaptation responsive dans
## `hangar_responsive_geometry.gd`, la palette et les helpers du HUD dans
## `scripts/ui/hud_skin.gd` (partagé avec la Faille), et cet overlay ne garde
## que l'état, les entrées et les actions (docs/UI-SCREEN-PATTERN.md).
## Les constantes et les accesseurs ci-dessous réexposent la géométrie lue par
## `hangar_interaction_tests.gd`, pour que ses appels ne changent pas.

const GEOMETRY := preload("res://scripts/hangar/hangar_geometry.gd")
const RESPONSIVE_GEOMETRY := preload("res://scripts/hangar/hangar_responsive_geometry.gd")
const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const TOOLTIPS := preload("res://scripts/ux/tooltip_catalog.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const SHIP_CONFIGS := preload("res://scripts/ship/ship_configs.gd")
const HAPTICS := preload("res://scripts/game/game_haptics.gd")
const FX := preload("res://scripts/ui/screen_fx.gd")
## Rythme des animations d'ambiance (vaisseau, portée) et plafond de
## rafraîchissement : 30 images par seconde suffisent pour les flammes et
## les halos, et divisent par deux le travail de dessin sur mobile.
const ANIMATION_INTERVAL := 1.0 / 30.0
const SHIP_ANIM_SPEED := 2.4
const UPGRADE_FX_DURATION := 0.9

## `go` (757, 422) : le bouton HD est un carré de 90 px centré sur `go` ; la
## zone cliquable couvre tout le carré (l'ancien MButton faisait 78 px de
## haut, laissant deux bandes mortes sous l'icône).
const LAUNCH_RECT := GEOMETRY.LAUNCH_RECT
const MAP_RECT := GEOMETRY.MAP_RECT
const SHOP_RECT := GEOMETRY.SHOP_RECT
const SETTINGS_RECT := GEOMETRY.SETTINGS_RECT
## `labBtn` de la scène : bouton `Btn_craft` (654, 388, rect 60 x 52). Il
## n'apparaît que si `engineers > 3` (Hangar.labIsVisible) ; la zone s'arrête
## au-dessus du bouton boutique (415).
const LAB_RECT := GEOMETRY.LAB_RECT
## Cible de revente : au-dessus des commandes et à droite de la fiche, sans
## recouvrir les boutons ni la fiche.
const SELL_RECT := GEOMETRY.SELL_RECT
## Button conteneurs : à l'intérieur du panneau de stock, sous les rangées.
const CONTAINER_RECT := GEOMETRY.CONTAINER_RECT
## Fiche de description HD, sans portrait : toute la largeur sous le panneau
## de stock jusqu'aux commandes.
const DESCRIPTION_RECT := GEOMETRY.DESCRIPTION_RECT
## Panneau de stock HD, à l'intérieur de la zone découpée `STORE_HUD_RECT`.
const STOCK_PANEL_RECT := GEOMETRY.STOCK_PANEL_RECT
## Compteurs et cristaux HD, en haut au-dessus de la grille.
const TOP_FUEL_RECT := GEOMETRY.TOP_FUEL_RECT
const TOP_CAPACITY_RECT := GEOMETRY.TOP_CAPACITY_RECT
const TOP_MODULES_RECT := GEOMETRY.TOP_MODULES_RECT
## Niveau global, entre les modules et les cristaux : le joueur voit que le
## vaisseau possède sa propre progression, indépendante des modules.
const SHIP_LEVEL_RECT := GEOMETRY.SHIP_LEVEL_RECT
# Zone de clic du panneau, réduite au bouton d'amelioration : deux zones
# cliquables ne doivent jamais se recouvrir (voir --verify-ui-geometry).
const SHIP_LEVEL_CLICK_RECT := GEOMETRY.SHIP_LEVEL_CLICK_RECT
## Bouton « + » de la pastille : montée payante du vaisseau, sans dépendre du
## niveau des modules installés.
const SHIP_UPGRADE_RECT := GEOMETRY.SHIP_UPGRADE_RECT
## Taille du libellé « AMÉLIORER » : 6 px pour tenir dans les 44 px du bouton.
static var SHIP_UPGRADE_CAPTION_SIZE := GEOMETRY.SHIP_UPGRADE_CAPTION_SIZE
## Largeur et taille de la ligne basse de la fiche (statut/aide).
static var DESCRIPTION_HINT_WIDTH := GEOMETRY.DESCRIPTION_HINT_WIDTH
static var DESCRIPTION_HINT_SIZE := GEOMETRY.DESCRIPTION_HINT_SIZE
const TOP_PLANET_RECT := GEOMETRY.TOP_PLANET_RECT
const CRYSTAL_RECT := GEOMETRY.CRYSTAL_RECT
## Durée du rappel visuel sur l'atelier quand il vient d'être débloqué.
static var LAB_FLASH_DURATION := GEOMETRY.LAB_FLASH_DURATION

const GRID_ORIGIN := GEOMETRY.GRID_ORIGIN
const CELL := GEOMETRY.CELL
const GRID_RECT := GEOMETRY.GRID_RECT
static var DRAG_THRESHOLD := GEOMETRY.DRAG_THRESHOLD
## L'Acceptor d'origine accepte 4 colonnes dans un rectangle de 200 px, mais
## le panneau visible du hangar s'arrête vers x=180 : la 4e colonne dessinait
## son module hors de l'HUD. On garde le pas de 50 px, on centre 3 colonnes à
## partir de x=40 et on réduit l'art du stock (voir STORE_ART_SCALE).
static var STORE_COLUMNS := GEOMETRY.STORE_COLUMNS
## Zone visible du panneau d'inventaire (bordures comprises), pour les tests
## de débordement.
const STORE_HUD_RECT := GEOMETRY.STORE_HUD_RECT
## Le plus grand sprite de module est un carré de 64 x 64 : on garde 32 px
## de marge autour de chaque centre du stock, même pour les canons générés.
## Les canons de haut niveau sont décalés par leur `midPoint` ; la couche de
## découpe ci-dessous arrête donc aussi tout art qui dépasserait encore.
static var STORE_ART_HALF := GEOMETRY.STORE_ART_HALF
## Le stock dessine ses modules à 72 % au maximum : à taille pleine, un sprite
## de 64 px déborde de sa case de 50 px et vient toucher la bordure métallique
## du panneau. La réduction laisse 16 px de marge de chaque côté du panneau et
## un petit espace entre les rangées. Quand les rangées se resserrent, l'art
## rétrécit encore, jusqu'au plancher de lisibilité : au-delà d'une quarantaine
## de modules, l'inventaire peut rester serré. Le fantôme de glisser reste, lui,
## à taille pleine.
static var STORE_ART_SCALE := GEOMETRY.STORE_ART_SCALE
static var STORE_ART_MAX_HALF := GEOMETRY.STORE_ART_HALF * GEOMETRY.STORE_ART_SCALE
static var STORE_MIN_ART_SCALE := GEOMETRY.STORE_MIN_ART_SCALE
## Espace minimal entre deux rangées une fois l'art réduit.
static var STORE_ROW_GAP := GEOMETRY.STORE_ROW_GAP
## Le stock est centré : 3 colonnes de 50 px à partir de x=40 laissent 16 px
## de chaque côté pour l'art réduit (16 à 164 sur un panneau de 180).
static var STORE_GRID_LEFT := GEOMETRY.STORE_GRID_LEFT
## Première rangée et limite basse sans conteneur. Avec des conteneurs, la
## dernière rangée s'arrête au-dessus de leur bouton pour ne pas le couvrir.
## L'en-tête HD « STOCK » occupe le haut du panneau : la première rangée
## commence sous la ligne de séparation (48), art compris.
const STORE_TOP_Y := GEOMETRY.STORE_TOP_Y
const STORE_BOTTOM_Y := GEOMETRY.STORE_BOTTOM_Y
static var STORE_CONTAINER_GAP := GEOMETRY.STORE_CONTAINER_GAP
## Pastille de niveau des modules du stock : voile translucide et numéro.
static var STORE_LEVEL_BADGE_SIZE := GEOMETRY.STORE_LEVEL_BADGE_SIZE
static var STORE_LEVEL_BADGE_FONT_SIZE := GEOMETRY.STORE_LEVEL_BADGE_FONT_SIZE
static var STORE_LEVEL_BADGE_MIN_FONT_SIZE := GEOMETRY.STORE_LEVEL_BADGE_MIN_FONT_SIZE
static var STORE_LEVEL_BADGE_MIN_SCALE := GEOMETRY.STORE_LEVEL_BADGE_MIN_SCALE

## Carte FAILLE du hangar : elle ouvre le portail, elle n'existe pas sur la
## Faille. Plus haute que les chips de ressources, en or sur fond brun sombre,
## avec un halo qui pulse : c'est un mode de jeu à part, pas un compteur.
const FARM_RECT := GEOMETRY.FARM_RECT
## Bouton d'ouverture et panneau des trois configurations sauvegardées.
const CONFIG_BUTTON_RECT := GEOMETRY.CONFIG_BUTTON_RECT
const CONFIG_PANEL_RECT := GEOMETRY.CONFIG_PANEL_RECT
const FARM_TITLE_SIZE := 13
const FARM_SUBTITLE_SIZE := 7
const FARM_FILL := Color(0.17, 0.115, 0.045, 0.96)
const FARM_FILL_HOVER := Color(0.27, 0.18, 0.065, 0.98)
const FARM_BORDER := Color(0.96, 0.72, 0.32, 0.85)
const FARM_BORDER_HOVER := Color(1.0, 0.9, 0.6, 1.0)
const FARM_GLOW_COLOR := Color(1.0, 0.74, 0.34, 1.0)
## Trois paliers de halo (jamais d'opacité continue : le cache de StyleBoxFlat
## reste borné). L'horloge du hangar est figée en mode rendu.
const FARM_GLOW_ALPHAS := [0.08, 0.13, 0.19]
const FARM_GLOW_INNER_ALPHAS := [0.05, 0.1, 0.15]
const FARM_TITLE_COLOR := Color(1.0, 0.88, 0.6)
const FARM_TITLE_COLOR_HOVER := Color(1.0, 0.96, 0.84)
const FARM_SUBTITLE_COLOR := Color(1.0, 0.78, 0.45, 0.85)
const FARM_SUBTITLE_COLOR_HOVER := Color(1.0, 0.88, 0.62, 0.95)
const FARM_ICON_COLOR := Color(1.0, 0.84, 0.48)

## Portée de l'arme sélectionnée : disque translucide, halo large et anneau
## épais. Une cellule de la grille vaut 50 px du monde : le rayon dessiné est
## la portée réelle des tirs, lisible d'un coup d'œil sur le décor assombri.
const RANGE_FILL_COLOR := Color(0.22, 0.92, 0.74, 0.11)
const RANGE_FILL_INNER_COLOR := Color(0.24, 0.95, 0.78, 0.06)
const RANGE_GLOW_COLOR := Color(0.3, 0.98, 0.8, 0.24)
const RANGE_LINE_COLOR := Color(0.46, 1.0, 0.84, 0.96)
const RANGE_INNER_LINE_COLOR := Color(0.46, 1.0, 0.84, 0.4)
const RANGE_GLOW_WIDTH := 10.0
const RANGE_LINE_WIDTH := 2.5
const RANGE_INNER_LINE_WIDTH := 1.0
const RANGE_INNER_INSET := 5.0
const RANGE_ARC_POINTS := 128

## Pastille de niveau du stock : voile sombre translucide, liseré discret et
## chiffre en accent. Le voile laisse deviner le sprite dessous tout en gardant
## le numéro lisible sur n'importe quel module.
const STORE_LEVEL_BADGE_FILL := Color(0.02, 0.05, 0.075, 0.78)
const STORE_LEVEL_BADGE_BORDER_ALPHA := 0.6

## Cadrage responsive : le calcul vit dans `hangar_responsive_geometry.gd`.

## État responsive propre à cette instance : rectangles du HUD, grille du
## vaisseau et layout de base avant adaptation au format de l'écran.
var _responsive := RESPONSIVE_GEOMETRY.new()

## Lecture seule pour les tests : le dessin et les entrées lisent directement
## `_responsive.current` ; ces accesseurs gardent les anciens noms privés.
var _launch_rect: Rect2:
	get: return _responsive.current.launch_rect
var _shop_rect: Rect2:
	get: return _responsive.current.shop_rect
var _farm_rect: Rect2:
	get: return _responsive.current.farm_rect
var _top_planet_rect: Rect2:
	get: return _responsive.current.top_planet_rect
var _store_hud_rect: Rect2:
	get: return _responsive.current.store_hud_rect
var _store_top_y: float:
	get: return _responsive.current.store_top_y
var _store_bottom_y: float:
	get: return _responsive.current.store_bottom_y
var _grid_origin: Vector2:
	get: return _responsive.current.grid_origin
var _cell: float:
	get: return _responsive.current.grid_cell
var _grid_rect: Rect2:
	get: return _responsive.current.grid_rect



class StoreLayer extends Control:
	## Peintre séparé : le parent `clip_contents` découpe ce nœud à l'HUD, ce
	## qu'un `_draw` direct sur HangarOverlay ne permettrait pas.
	var painter: Callable = Callable()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var state: ShipState = null
var selected_id := ""
var drag_id := ""
var press_id := ""
var press_position := Vector2.ZERO
var drag_position := Vector2.ZERO
var mouse_position := Vector2.ZERO
var mouse_inside := false
var _touch_active := false
var _launch_down := false
var _map_down := false
var _shop_down := false
var _settings_down := false
var _lab_down := false
var _ship_upgrade_down := false
var _sell_down := false
var _farm_down := false
var _container_down := false
var _configs_open := false
var _configs_down := false
var _configs_press := ""
var _configs_status := ""
var _configs_status_error := false
var _configs_compare_a := 0
var _configs_compare_b := 1
var _hover_key := ""
## Infobulle épinglée par un clic sur un compteur du haut : elle reste
## affichée jusqu'au prochain clic ailleurs, ou sur le même compteur.
var _pinned_tip_key := ""
## Rectangle réellement dessiné pour l'infobulle courante (dernier `_draw`),
## exposé aux tests pour comparer le dessin au hit-test.
var _last_tooltip_rect := Rect2()
var _chip_down := ""
var _flash_cells: Array = []
var _flash_timer := 0.0
var _lab_flash_timer := 0.0
var _status_message := ""
var _status_timer := 0.0
## Le temps du hangar (flamme des réacteurs, éclats, messages) s'écoule en jeu :
## l'objet `engine` de l'original garde son clip dans le hangar, donc la timeline
## `engine.f.tl` y tourne. En mode rendu il est figé pour que les captures
## restent reproductibles au pixel près.
var time_frozen := false
var flame_clock := 0.0
var _status_error := false
## Animation courte d'installation / retrait / vente sur une case du port.
var _action_fx_timer := 0.0
var _action_fx_kind := ""
var _action_fx_cell := Vector2i(-1, -1)
const ACTION_FX_DURATION := 0.42
## Retour visuel court : montée du vaisseau.
var _upgrade_fx_timer := 0.0
var _redraw_accum := 0.0
## Mémo de l'aperçu d'installation : le redessin tourne à 30 i/s, inutile de
## recalculer le delta complet tant que le module et l'état du vaisseau n'ont
## pas changé.
var _preview_delta_key := ""
var _preview_delta_text := ""
var _store_clip: Control = null
var _store_layer: StoreLayer = null
## Focus clavier/manette : action ou module ciblé, anneau visible, déplacement
## d'un module case par case au clavier/manette.
var _focus_key := ""
var _focus_visible := false
var _key_move_id := ""
var _key_cell := Vector2i.ZERO
var _joy_axis_latch := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_mouse_entered)
	mouse_exited.connect(_mouse_exited)
	_build_store_layer()
	if not Engine.is_editor_hint():
		focus_entered.connect(_on_focus_entered)
		if not Localizer.language_changed.is_connected(_on_language_changed):
			Localizer.language_changed.connect(_on_language_changed)
	set_process(true)
	queue_redraw()


func _build_store_layer() -> void:
	## Le stock est dessiné sous l'overlay, dans un contrôle qui coupe ses
	## débordements au panneau : même un canon décalé ne peut pas sortir de
	## l'inventaire. `show_behind_parent` laisse le fantôme de glisser au-dessus.
	_store_clip = Control.new()
	_store_clip.name = "StoreClip"
	_store_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_store_clip.clip_contents = true
	_store_clip.show_behind_parent = true
	_store_clip.position = _responsive.current.store_hud_rect.position
	_store_clip.size = _responsive.current.store_hud_rect.size
	add_child(_store_clip)
	_store_layer = StoreLayer.new()
	_store_layer.name = "StoreLayer"
	_store_layer.painter = _draw_store_layer
	# Le peintre utilise les coordonnées absolues du hangar ; le clip, lui,
	# commence sous le bord supérieur du panneau.
	_store_layer.position = -_responsive.current.store_hud_rect.position
	_store_layer.size = _responsive.current.store_hud_rect.size
	_store_clip.add_child(_store_layer)


func sync_hud_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles du HUD viennent des nœuds `HudLayout` de
	## `scenes/hangar.tscn` : l'éditeur les montre et les déplace, le jeu lit
	## leurs positions avant de dessiner. Sans nœuds (tests), les valeurs par
	## défaut restent. `hide_layout` est faux pour l'aperçu @tool, qui doit
	## garder le layout visible pendant l'édition.
	if layout == null:
		return
	_responsive.read_layout(layout)
	_sync_store_clip()
	queue_redraw()
	if hide_layout:
		layout.visible = false


func apply_stage_layout(stage_size: Vector2) -> void:
	## Cadrage responsive : un stage 820 x 480 garde le layout d'origine. Un
	## stage plus large (téléphone 20:9) ancre les commandes au bord droit,
	## centre le bandeau du haut, place la planète hors du vaisseau et calcule
	## la plus grande grille qui reste entre le HUD et les bordures.
	_responsive.apply_stage_layout(stage_size)
	_sync_store_clip()
	queue_redraw()


func _sync_store_clip() -> void:
	var store_rect := _responsive.current.store_hud_rect
	if _store_clip != null:
		_store_clip.position = store_rect.position
		_store_clip.size = store_rect.size
	if _store_layer != null:
		_store_layer.position = -store_rect.position
		_store_layer.size = store_rect.size


func ship_visual_rect() -> Rect2:
	## Boîte englobante du vaisseau dessiné (modules et flammes compris).
	return _responsive.ship_visual_rect()


func set_state(value: ShipState, select_id: String = "") -> void:
	state = value
	selected_id = select_id if value != null and value.get_module(select_id) != null else ""
	drag_id = ""
	press_id = ""
	_flash_cells.clear()
	_flash_timer = 0.0
	_status_message = ""
	_status_timer = 0.0
	_pinned_tip_key = ""
	_chip_down = ""
	_key_move_id = ""
	drag_id = ""
	_configs_open = false
	_configs_down = false
	_configs_press = ""
	_configs_status = ""
	_configs_status_error = false
	if not _focus_key.is_empty() and not _focus_keys().has(_focus_key):
		_focus_key = ""
	queue_redraw()




func selected_module() -> ShipModule:
	if state == null or selected_id.is_empty():
		return null
	return state.get_module(selected_id)


func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func _localized_reason(result: Dictionary, fallback_key: String) -> String:
	## Traduit les refus de `ShipState`/`ShipGrid` par leur code stable ; les
	## anciens libellés français restent un repli si aucun code n'est fourni.
	var code := str(result.get("code", ""))
	var reason := str(result.get("reason", ""))
	match code:
		"missing", "not_found":
			return _t("UI_HANGAR_ERR_NOT_FOUND")
		"premium":
			return DataStore.get_text("UI_SHOP_ERR_PREMIUM")
		"not_in_store":
			return _t("UI_HANGAR_ERR_ALREADY_ON_SHIP")
		"not_on_ship":
			return _t("UI_HANGAR_ALREADY_IN_STOCK")
		"same":
			return _t("UI_HANGAR_ERR_SAME")
		"both_in_store":
			return _t("UI_HANGAR_ERR_BOTH_IN_STORE")
		"locked":
			return _t("UI_HANGAR_ERR_LOCKED") % (state.port_size if state != null else 0)
		"no_cabin":
			return DataStore.get_text("UI_SHOP_ERR_NO_CABIN")
		"no_fuel":
			return DataStore.get_text("UI_SHOP_ERR_NO_FUEL")
		"no_capacity":
			return DataStore.get_text("UI_SHOP_ERR_NO_CAPACITY")
		"rotation":
			return _t("UI_HANGAR_ERR_ROTATION")
		"orientation":
			return _t("UI_HANGAR_ERR_ORIENTATION")
		"footprint":
			return _t("UI_HANGAR_ERR_FOOTPRINT")
		"bounds":
			return _t("UI_HANGAR_ERR_OUTSIDE")
		"collision":
			return _t("UI_HANGAR_ERR_OCCUPIED")
		"id":
			return _t("UI_HANGAR_ERR_EMPTY_ID")
		"max_level":
			return _t("UI_HANGAR_ERR_UPGRADE_MAX")
		"no_crystals":
			var cost := int(result.get("cost", 0))
			if cost <= 0 and state != null:
				cost = state.ship_upgrade_cost()
			return _t("UI_HANGAR_ERR_UPGRADE_CRYSTALS") % cost
		"invalid":
			if not reason.is_empty() and reason != "module introuvable":
				return _localized_reason_text(reason)
			return _t("UI_HANGAR_ERR_INVALID_SHIP")
	match reason:
		"Module introuvable.", "module introuvable":
			return _t("UI_HANGAR_ERR_NOT_FOUND")
		"Ce module est déjà sur le vaisseau.":
			return _t("UI_HANGAR_ERR_ALREADY_ON_SHIP")
		"Ce module est déjà au stock.":
			return _t("UI_HANGAR_ALREADY_IN_STOCK")
		"Modules identiques.":
			return _t("UI_HANGAR_ERR_SAME")
		"Les deux modules sont déjà dans le stock.":
			return _t("UI_HANGAR_ERR_BOTH_IN_STORE")
		"Emplacement de module inconnu.":
			return _t("UI_HANGAR_ERR_INVALID_SLOT")
		"Vaisseau invalide.", "vaisseau invalide":
			return _t("UI_HANGAR_ERR_INVALID_SHIP")
		"Placement impossible.", "placement impossible":
			return _t("UI_HANGAR_PLACEMENT_IMPOSSIBLE")
		"Premium non revendable":
			return DataStore.get_text("UI_SHOP_ERR_PREMIUM")
		"Module absent de la grille.":
			return _t("UI_HANGAR_ERR_NOT_ON_GRID")
		"module impossible":
			return _t("UI_HANGAR_ERR_MODULE_IMPOSSIBLE")
		"aucun conteneur":
			return _t("UI_HANGAR_CONTAINER_EMPTY")
		"port déjà complet":
			return _t("UI_HANGAR_PORT_FULL")
		"aucune amélioration disponible":
			return _t("UI_HANGAR_NO_UPGRADE")
		"Niveau maximal atteint.":
			return _t("UI_HANGAR_ERR_UPGRADE_MAX")
		"Amélioration impossible.":
			return _t("UI_HANGAR_UPGRADE_IMPOSSIBLE")
	if not reason.is_empty() and DataStore.get_text(reason, "default") != "":
		return DataStore.get_text(reason, "default")
	if not reason.is_empty() and code.is_empty() \
			and not reason.contains(" ") and not reason.contains("."):
		return _localized_reason_text(reason)
	if not reason.is_empty() and DataStore.get_text(reason, "default").is_empty() \
			and not DataStore.get_text(fallback_key, "default").is_empty():
		## Un code inconnu sans texte traduit ne doit jamais laisser fuiter le
	## message interne français d'origine.
		if reason != "" and DataStore.get_text(_reason_key_for_text(reason), "default") == "":
			return _t(fallback_key)
	return reason if not reason.is_empty() else _t(fallback_key)


func _reason_key_for_text(reason: String) -> String:
	match reason:
		"Module introuvable.", "module introuvable":
			return "UI_HANGAR_ERR_NOT_FOUND"
		"Ce module est déjà sur le vaisseau.":
			return "UI_HANGAR_ERR_ALREADY_ON_SHIP"
		"Ce module est déjà au stock.":
			return "UI_HANGAR_ALREADY_IN_STOCK"
		"Modules identiques.":
			return "UI_HANGAR_ERR_SAME"
		"Les deux modules sont déjà dans le stock.":
			return "UI_HANGAR_ERR_BOTH_IN_STORE"
		"Emplacement de module inconnu.":
			return "UI_HANGAR_ERR_INVALID_SLOT"
		"Vaisseau invalide.", "vaisseau invalide":
			return "UI_HANGAR_ERR_INVALID_SHIP"
		"Placement impossible.", "placement impossible":
			return "UI_HANGAR_PLACEMENT_IMPOSSIBLE"
		"Premium non revendable":
			return "UI_SHOP_ERR_PREMIUM"
		"Module absent de la grille.":
			return "UI_HANGAR_ERR_NOT_ON_GRID"
		"module impossible":
			return "UI_HANGAR_ERR_MODULE_IMPOSSIBLE"
		"aucun conteneur":
			return "UI_HANGAR_CONTAINER_EMPTY"
		"port déjà complet":
			return "UI_HANGAR_PORT_FULL"
		"aucune amélioration disponible":
			return "UI_HANGAR_NO_UPGRADE"
		"Niveau maximal atteint.":
			return "UI_HANGAR_ERR_UPGRADE_MAX"
		"Amélioration impossible.":
			return "UI_HANGAR_UPGRADE_IMPOSSIBLE"
	return ""


func _localized_reason_text(reason: String) -> String:
	var key := _reason_key_for_text(reason)
	return _t(key) if not key.is_empty() else reason


func _localized_message(message: String) -> String:
	match message:
		"Modules échangés.":
			return _t("UI_HANGAR_SWAPPED")
		"Module déplacé vers le stock.":
			return _t("UI_HANGAR_MOVED_TO_STORE")
		"Module installé.":
			return _t("UI_HANGAR_INSTALLED")
		"Module déplacé.":
			return _t("UI_HANGAR_MOVED")
	return message


func sell_hint(module: ShipModule) -> String:
	## Le panneau de description annonce la revente comme le cadre `trash` de
	## l'original : le montant exact avant de glisser, ou la raison du refus.
	if module == null:
		return _t("UI_HANGAR_HINT_REMOVE")
	if state == null:
		return _t("UI_HANGAR_SELL_IMPOSSIBLE")
	var quote := state.sell_preview(module.id)
	if not bool(quote.get("ok", false)):
		return _localized_reason(quote, "UI_HANGAR_SELL_IMPOSSIBLE")
	return _t("UI_HANGAR_HINT_DRAG_SELL") % int(quote.get("refund", 0))


func status_hint(module: ShipModule) -> Dictionary:
	## Ligne basse de la fiche : un statut temporaire (vente confirmée,
	## conteneur, atelier) prime sur l'aide de vente, même sans sélection.
	## Une vente réussie vide la sélection : le message doit rester lisible.
	if not _status_message.is_empty():
		return {"text": _status_message, "error": _status_error, "status": true}
	if _hover_key == "ship_upgrade" and state != null:
		var preview := state.ship_upgrade_preview()
		if bool(preview.get("ok", false)):
			var cost := int(preview.get("cost", 0))
			return {"text": _t("UI_HANGAR_UPGRADE_HINT") % [
				int(preview["level"]), cost], "error": false, "status": true}
		if str(preview.get("code", "")) == "no_crystals":
			return {"text": _t("UI_HANGAR_UPGRADE_NO_CRYSTALS") % int(preview.get("cost", 0)),
				"error": true, "status": true}
		return {"text": _localized_reason(preview, "UI_HANGAR_UPGRADE_IMPOSSIBLE"),
			"error": true, "status": true}
	if _hover_key == "ship_level" and state != null:
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			return {"text": _t("UI_HANGAR_UPGRADE_MAX_HINT") % state.ship_level,
				"error": false, "status": true}
		var next_cost := state.ship_upgrade_cost()
		return {"text": _t("UI_HANGAR_LEVEL_RULE_HINT") % [
			state.ship_level, next_cost], "error": false, "status": true}
	if module == null and state != null:
		## Une synergie active est plus utile à lire que le rappel d'amélioration.
		var synergy := _synergy_hint(null)
		if not synergy.is_empty():
			return synergy
		## Conseil de construction fondé sur les statistiques réelles : signale
		## le premier manque important (arme, bouclier, carburant, synergie).
		var advice := _recommendation_hint()
		if not advice.is_empty():
			return advice
		## Sans sélection, la fiche explique l'action principale du hangar :
		## améliorer le vaisseau, qui change le châssis de base des modules.
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			return {"text": _t("UI_HANGAR_LEVEL_MAX_HINT") % state.ship_level,
				"error": false, "status": true}
		var cta_cost := state.ship_upgrade_cost()
		return {"text": _t("UI_HANGAR_UPGRADE_CTA_HINT") % cta_cost,
			"error": false, "status": true}
	if module != null and module.location == "ship":
		var synergy := _synergy_hint(module)
		if not synergy.is_empty():
			return synergy
	return {"text": sell_hint(module), "error": false, "status": false}


func lab_visible() -> bool:
	## Hangar.labIsVisible : l'atelier s'ouvre à partir de quatre ingénieurs.
	return state != null and state.engineers > 3


func announce_lab_unlock() -> void:
	## Le bouton atelier vient d'apparaître dans le HUD : message explicite et
	## cadre animé sur `_responsive.current.lab_rect` (`_draw_lab_flash`), pour qu'il ne passe pas
	## inaperçu au milieu de l'écran du hangar.
	_lab_flash_timer = LAB_FLASH_DURATION
	_status_error = false
	_status_message = _t("UI_HANGAR_LAB_UNLOCKED") % (
		state.engineers if state != null else 0)
	_status_timer = 4.0
	queue_redraw()


func _process(delta: float) -> void:
	if time_frozen:
		return
	flame_clock += delta
	_redraw_accum += delta
	if _redraw_accum >= ANIMATION_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		queue_redraw()
	if _lab_flash_timer > 0.0:
		_lab_flash_timer = maxf(0.0, _lab_flash_timer - delta)
		queue_redraw()
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			_status_message = ""
			queue_redraw()
	if _action_fx_timer > 0.0:
		_action_fx_timer = maxf(0.0, _action_fx_timer - delta)
		if _action_fx_timer == 0.0:
			_action_fx_kind = ""
		queue_redraw()
	if _upgrade_fx_timer > 0.0:
		_upgrade_fx_timer = maxf(0.0, _upgrade_fx_timer - delta)
		queue_redraw()


func _start_action_fx(kind: String, cell: Vector2i) -> void:
	_action_fx_kind = kind
	_action_fx_cell = cell
	_action_fx_timer = ACTION_FX_DURATION
	queue_redraw()


func _draw_action_fx() -> void:
	## Onde colorée sur la case touchée : verte pour une installation ou un
	## déplacement, ambre pour un retrait ou une vente. Repère visuel court
	## qui ne bloque ni les entrées ni les tests de géométrie.
	if _action_fx_timer <= 0.0 or _action_fx_kind.is_empty() or state == null:
		return
	if not state.cell_is_unlocked(_action_fx_cell):
		return
	var progress := clampf(1.0 - _action_fx_timer / ACTION_FX_DURATION, 0.0, 1.0)
	var center := cell_center(_action_fx_cell)
	var scale_value := _cell_scale()
	var base_color := Color(0.35, 0.96, 0.62) if _action_fx_kind in ["install", "move"] \
		else Color(1.0, 0.72, 0.32)
	var alpha := (1.0 - progress) * 0.9
	var radius := (20.0 + progress * 16.0) * scale_value
	draw_circle(center, radius, Color(base_color.r, base_color.g, base_color.b, 0.08 * (1.0 - progress)), true, -1.0, true)
	draw_arc(center, radius, 0.0, TAU, 32, Color(base_color.r, base_color.g, base_color.b, alpha),
		2.0, true)
	for index in range(4):
		var angle := PI * 0.25 + float(index) * PI * 0.5
		var inner := center + Vector2(cos(angle), sin(angle)) * radius * 0.72
		var outer := center + Vector2(cos(angle), sin(angle)) * radius * (1.08 + progress * 0.25)
		draw_line(inner, outer, Color(base_color.r, base_color.g, base_color.b, alpha), 2.0, true)
	# Éclats courts autour de l'onde : même famille visuelle que la boutique
	# et l'atelier, sans texture ni particule système.
	FX.draw_burst(self, center, progress, base_color, radius * 1.25, 6, 1.5)


func _draw_upgrade_fx() -> void:
	## Montée du vaisseau : éclats dorés autour du vaisseau et liseré sur le
	## bouton AMÉLIORER. Nul hors animation et en mode rendu.
	if _upgrade_fx_timer <= 0.0 or state == null or time_frozen:
		return
	var progress := FX.burst_progress(_upgrade_fx_timer, UPGRADE_FX_DURATION)
	FX.draw_burst(self, ship_visual_rect().get_center(), progress, HUD_GOLD,
		96.0 * _cell_scale(), 10, 2.0)
	var rect := _responsive.current.ship_upgrade_rect
	_draw_panel(rect.grow(2.0), _hud_tint(HUD_GOLD, 0.22 * (1.0 - progress)),
		Color(0, 0, 0, 0))


func _draw() -> void:
	# Le HUD est dessiné après le vaisseau : la fiche et les commandes restent
	# lisibles même quand une flamme de réacteur descend sous la grille.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_cells()
	_draw_links()
	_draw_ship_modules()
	_draw_drag()
	_draw_range_circle()
	_draw_highlights()
	_draw_top_bar()
	_draw_controls()
	_draw_description()
	_draw_containers()
	_draw_lab_flash()
	_draw_action_fx()
	_draw_upgrade_fx()
	_draw_flash()
	_draw_focus_ring()
	if not time_frozen:
		_draw_ux_overlays()
	if _configs_open:
		_draw_configs_panel()


func tutorial_rects() -> Dictionary:
	## Rectangles locaux des éléments ciblés par le tutoriel guidé.
	if state == null:
		return {}
	var current = _responsive.current
	return {
		"grid": current.grid_rect,
		"store": current.store_hud_rect,
		"ship_upgrade": current.ship_upgrade_rect,
		"map": current.map_rect,
		"shop": current.shop_rect,
		"farm": current.farm_rect,
		"launch": current.launch_rect,
		"craft": current.lab_rect,
	}


func _tutorial_select_module() -> void:
	## Clic sur la cible du tutoriel : sélectionne réellement un module du stock
	## (ou du vaisseau à défaut), comme un clic du joueur, pour montrer les
	## cases de placement disponibles.
	if state == null:
		return
	var store := _visible_store_modules()
	if not store.is_empty():
		var position := _store_position(0, store.size())
		_begin_press(position)
		_end_press(position)
		return
	var modules := state.get_ship_modules()
	if modules.is_empty():
		return
	var center := cell_center(modules[0].cell)
	_begin_press(center)
	_end_press(center)


func _hover_rect(key: String) -> Rect2:
	var current = _responsive.current
	if key == "launch":
		return current.launch_rect
	if key == "ship_upgrade":
		return current.ship_upgrade_rect
	if key == "ship_level":
		return current.ship_level_click_rect
	if key == "fuel":
		return current.top_fuel_rect
	if key == "capacity":
		return current.top_capacity_rect
	if key == "modules":
		return current.top_modules_rect
	if key == "crystals":
		return current.crystal_rect
	if key == "map":
		return current.map_rect
	if key == "shop":
		return current.shop_rect
	if key == "settings":
		return current.settings_rect
	if key == "craft":
		return current.lab_rect
	if key == "farm":
		return current.farm_rect
	if key == "containers":
		return current.container_rect
	if key == "sell":
		return current.sell_rect
	return Rect2()


func hangar_badges() -> Dictionary:
	## Badges du hangar, dont la pastille boutique qui tient compte des modules
	## déjà vus (`UxState.shop_seen`).
	return GUIDE_MODEL.hangar_badges(state, UxState.shop_seen)


func _draw_ux_overlays() -> void:
	## Badges d'action disponible et infobulle au survol. Jamais dessinés en
	## mode rendu (`time_frozen`) : les captures de référence restent intactes.
	_last_tooltip_rect = Rect2()
	if state == null:
		return
	var badges := hangar_badges()
	var current = _responsive.current
	if badges.has("ship_upgrade"):
		UX_KIT.draw_badge(self, current.ship_upgrade_rect.position
			+ Vector2(current.ship_upgrade_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	if badges.has("shop"):
		UX_KIT.draw_badge(self, current.shop_rect.position
			+ Vector2(current.shop_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	if badges.has("craft") and lab_visible():
		UX_KIT.draw_badge(self, current.lab_rect.position
			+ Vector2(current.lab_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	if badges.has("farm"):
		UX_KIT.draw_badge(self, current.farm_rect.position
			+ Vector2(current.farm_rect.size.x - 5.0, 5.0), "!", UX_KIT.AMBER)
	var tip_key := _pinned_tip_key if not _pinned_tip_key.is_empty() else _hover_key
	if not tip_key.is_empty():
		var tip := TOOLTIPS.get_tip(tip_key)
		var anchor := _hover_rect(tip_key)
		if not tip.is_empty() and anchor.size.x > 0.0:
			_last_tooltip_rect = UX_KIT.draw_tooltip(self, anchor, tip,
				_responsive.stage_size)


# --- Géométrie et dessin ----------------------------------------------------

func cell_center(cell: Vector2i) -> Vector2:
	return _responsive.current.grid_origin + Vector2(cell.x * _responsive.current.grid_cell, cell.y * _responsive.current.grid_cell)


func cell_at(point: Vector2) -> Vector2i:
	var local := point - _responsive.current.grid_origin
	return Vector2i(floori(local.x / _responsive.current.grid_cell), floori(local.y / _responsive.current.grid_cell))


func point_in_grid(point: Vector2) -> bool:
	return _responsive.current.grid_rect.has_point(point)


func _cell_scale() -> float:
	## Taille d'une cellule par rapport à la grille d'origine (50 px).
	return _responsive.current.grid_cell / CELL


func _draw_cells() -> void:
	if state == null:
		return
	var cell_scale := _cell_scale()
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			var center := cell_center(cell)
			var unlocked := state.cell_is_unlocked(cell)
			var side := 46.0 * cell_scale
			var rect := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
			if not unlocked:
				# Les cellules futures restent en arrière-plan, sans croix sur le décor.
				draw_rect(rect, Color("08162960"))
				draw_rect(rect, Color("6486a637"), false, 0.8)
				draw_rect(Rect2(center - Vector2.ONE * 1.15, Vector2.ONE * 2.3), Color("aac9e14d"))
				continue
			draw_rect(rect, Color("0c2b43d9"))
			draw_rect(rect, Color("417b96cc"), false, 1)
			var mark := 5.0 * cell_scale
			draw_line(center - Vector2.RIGHT * mark, center + Vector2.RIGHT * mark,
				Color("76dcfa85"), 1.2)
			draw_line(center - Vector2.DOWN * mark, center + Vector2.DOWN * mark,
				Color("76dcfa85"), 1.2)
			for corner in [rect.position, rect.end]:
				var direction := 1.0 if corner == rect.position else -1.0
				draw_line(corner, corner + Vector2.RIGHT * mark * direction, HUD_ACCENT, 1.4)
				draw_line(corner, corner + Vector2.DOWN * mark * direction, HUD_ACCENT, 1.4)
	if point_in_grid(mouse_position):
		var hover := cell_at(mouse_position)
		# L'art d'un module déborde de sa case : quand la souris est sur ce
		# débordement, cell_at() renvoie la case voisine et le carré de survol
		# se décalait du cadre vert. On suit la case du module survolé.
		if drag_id.is_empty():
			var hover_id := _module_at(mouse_position)
			var hover_module: ShipModule = state.get_module(hover_id) \
				if not hover_id.is_empty() else null
			if hover_module != null:
				hover = hover_module.cell
		if state.cell_is_unlocked(hover):
			draw_rect(Rect2(cell_center(hover) - Vector2(24, 24) * cell_scale,
				Vector2(48, 48) * cell_scale),
				Color(0.34, 0.9, 0.65, 0.45), false, 1.0)


func _draw_links() -> void:
	if state == null:
		return
	var occupied := state.grid.occupied_cells()
	var cell_scale := _cell_scale()
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			if occupied.has(cell):
				continue
			var code := 0
			if occupied.has(cell + Vector2i.RIGHT):
				code += 1
			if occupied.has(cell + Vector2i.UP):
				code += 2
			if occupied.has(cell + Vector2i.LEFT):
				code += 4
			if occupied.has(cell + Vector2i.DOWN):
				code += 8
			if code <= 2 or code == 4 or code == 8:
				continue
			var frame := code - 3
			if code == 9 and occupied.has(cell + Vector2i.RIGHT) and occupied.has(cell + Vector2i.DOWN):
				frame = 5
			elif code == 12 and occupied.has(cell + Vector2i.LEFT) and occupied.has(cell + Vector2i.DOWN):
				frame = 1
			var texture := HangarAssets.texture(53, frame)
			if texture == null:
				continue
			var center := cell_center(cell)
			var size := HangarAssets.display_size(texture)
			draw_set_transform(center, 0.0, Vector2.ONE * cell_scale)
			draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
				Color(1, 1, 1, 0.70))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_store_layer(canvas: CanvasItem) -> void:
	## Le panneau est peint dans la même couche découpée que le stock : il ne
	## peut pas déborder sur la grille, et les modules restent au-dessus de lui.
	_draw_stock_panel(canvas)
	_draw_store_modules(canvas)
	_draw_store_highlights(canvas)
	_draw_store_levels(canvas)


func _draw_stock_panel(canvas) -> void:
	## Panneau de stock HD : en-tête, compteur et séparation, peint sous les
	## modules dans la couche découpée. Le cadre pixelisé `defaultAcceptor` du
	## SWF est masqué par HangarScreen.
	canvas.draw_style_box(_panel_style(HUD_FILL, HUD_BORDER), _responsive.current.stock_panel_rect)
	canvas.draw_line(Vector2(_responsive.current.stock_panel_rect.position.x + 10, 47),
		Vector2(_responsive.current.stock_panel_rect.end.x - 10, 47),
		_hud_tint(HUD_BORDER, 0.28), 1.0, true)
	var box := _responsive.current.stock_panel_rect
	canvas.draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), HUD_ACCENT)
	var font_asset := HangarAssets.font()
	canvas.draw_string(font_asset, Vector2(_responsive.current.stock_panel_rect.position.x + 10, 41),
		_t("UI_HANGAR_STOCK"), HORIZONTAL_ALIGNMENT_LEFT,
		_responsive.current.stock_panel_rect.size.x - 48.0, 11, HUD_ACCENT)
	var count := state.get_store_modules().size() if state != null else 0
	var badge := Rect2(_responsive.current.stock_panel_rect.end.x - 40, 26, 30, 16)
	canvas.draw_style_box(_panel_style(_hud_tint(HUD_ACCENT, 0.12),
		_hud_tint(HUD_ACCENT, 0.35)), badge)
	canvas.draw_string(font_asset, Vector2(badge.position.x, badge.position.y + 12),
		str(count), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 9, HUD_ACCENT)
	if count == 0:
		canvas.draw_string(font_asset, Vector2(_responsive.current.stock_panel_rect.position.x, 210),
			_t("UI_HANGAR_NO_MODULE"), HORIZONTAL_ALIGNMENT_CENTER, _responsive.current.stock_panel_rect.size.x,
			9, _hud_tint(HUD_MUTED, 0.8))


func _draw_store_modules(canvas: CanvasItem) -> void:
	if state == null:
		return
	var store := _visible_store_modules()
	var art_scale := store_art_scale(store.size())
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		var side := minf(44.0, _store_spacing(store.size()) - 3)
		var slot := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		canvas.draw_rect(slot, HUD_FILL_SOFT)
		canvas.draw_rect(slot, HUD_BORDER, false, 1)
		_draw_store_module(module, center, canvas, art_scale, side - 3.0)


func _draw_store_module(module: ShipModule, center: Vector2, canvas: CanvasItem,
		art_scale: float, side: float) -> void:
	HangarAssets.draw_thumbnail(canvas, center, module_layers_for(module), art_scale, side)


func _draw_store_levels(canvas: CanvasItem) -> void:
	## Pastille de niveau sur chaque module du stock : le joueur lit le niveau
	## sans sélectionner le module. Peinte au-dessus du cadre de sélection pour
	## que le numéro reste lisible sur le module choisi.
	if state == null:
		return
	var store := _visible_store_modules()
	var count := store.size()
	if count == 0:
		return
	var font_size := store_level_badge_font_size(count)
	for index in range(count):
		var module: ShipModule = store[index]
		var center := _store_position(index, count)
		var text := str(module.level)
		var rect := store_level_badge_rect(center, count, text)
		_paint_store_level_badge(canvas, rect, text, font_size)


func _paint_store_level_badge(canvas: CanvasItem, rect: Rect2, text: String,
		font_size: int) -> void:
	## Point unique du dessin de la pastille : voile translucide, liseré et
	## numéro centré verticalement sur la hauteur de la police.
	var font_asset := HangarAssets.font()
	canvas.draw_style_box(_panel_style(STORE_LEVEL_BADGE_FILL,
		_hud_tint(HUD_ACCENT, STORE_LEVEL_BADGE_BORDER_ALPHA)), rect)
	var ascent := font_asset.get_ascent(font_size)
	var descent := font_asset.get_descent(font_size)
	var baseline := rect.position.y + (rect.size.y - (ascent + descent)) * 0.5 + ascent
	canvas.draw_string(font_asset, Vector2(rect.position.x, baseline), text,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, HUD_ACCENT)


func _draw_ship_modules() -> void:
	if state == null:
		return
	_draw_ship_aura()
	var engines := _engine_module_ids()
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		_draw_module(module, cell_center(module.cell), false, self,
			engines.has(module.id), _cell_scale())


func _draw_ship_aura() -> void:
	## Animation légère du vaisseau : les réacteurs respirent (halo et anneau
	## cyan dont l'opacité suit une onde lente). Nulle à l'instant 0 et en
	## mode rendu : les captures de référence restent identiques.
	if state == null or time_frozen:
		return
	var pulse := FX.pulse(flame_clock * SHIP_ANIM_SPEED)
	if pulse <= 0.001:
		return
	var scale_value := _cell_scale()
	for module_id in _engine_module_ids():
		var module := state.get_module(str(module_id))
		if module == null:
			continue
		var center := cell_center(module.cell)
		draw_circle(center, 24.0 * scale_value,
			Color(0.32, 0.86, 1.0, 0.07 * pulse), true, -1.0, true)
		draw_arc(center, (27.0 + 2.0 * pulse) * scale_value, 0.0, TAU, 20,
			Color(0.42, 0.92, 1.0, 0.26 * pulse), 1.5, true)


func _engine_module_ids() -> Array:
	## L'original ne pose que deux réacteurs aux extrémités de la rangée
	## inférieure. Ici, chaque module sans voisin directement en dessous en
	## reçoit un, pour que la rangée du bas soit équipée sur toute sa largeur.
	var candidates: Array = []
	for module in state.get_ship_modules():
		if state.grid.module_at(module.cell + Vector2i.DOWN).is_empty():
			candidates.append(module)
	var result: Array = []
	for module in candidates:
		result.append((module as ShipModule).id)
	return result


func set_render_mode(value: bool) -> void:
	## Captures reproductibles : le temps du hangar se fige, flamme comprise.
	time_frozen = value
	if time_frozen:
		flame_clock = 0.0
		_upgrade_fx_timer = 0.0
		_redraw_accum = 0.0
	queue_redraw()


func freeze_flame(frames: float) -> void:
	## Mode rendu : horloge arrêtée sur une frame précise de `engine.f.tl`.
	## Une capture peut ainsi viser une pose de pulsation sans temps qui court.
	time_frozen = true
	flame_clock = fposmod(frames, HangarAssets.FLAME_CYCLE) / 60.0
	queue_redraw()


func flame_frames() -> float:
	## Frame courante de la timeline, à 60 images par seconde (`MEngine.fps`).
	return fposmod(flame_clock * 60.0, HangarAssets.FLAME_CYCLE)


func flame_pose() -> Vector2:
	## Pose de la flamme : `x` = scaleX de la timeline `engine.f.tl` ; `y` =
	## centre de la flamme sur l'axe de poussée, par rapport au centre du
	## module. Toujours calculée depuis `flame_clock`, même figé, pour qu'une
	## capture puisse viser une frame précise.
	var scale_x := HangarAssets.flame_scale_x(flame_frames())
	return Vector2(scale_x, HangarAssets.flame_center_x(scale_x))


func is_frozen_at(frames: float) -> bool:
	## Vrai si le temps est arrêté sur cette frame de la flamme : le renderer
	## contrôle l'état réellement dessiné sans relire deux champs séparés.
	return time_frozen and is_equal_approx(flame_frames(),
		fposmod(frames, HangarAssets.FLAME_CYCLE))


func _draw_engine(center: Vector2, canvas: CanvasItem,
		art_scale: float = 1.0) -> void:
	var root := HangarAssets.MODULE_ART_ROTATION
	var plate := HangarAssets.texture(79, 0)
	if plate != null:
		var size := HangarAssets.display_size(plate)
		canvas.draw_set_transform(center
			+ HangarAssets.ENGINE_PLATE_OFFSET.rotated(root) * art_scale,
			root, Vector2.ONE * art_scale)
		canvas.draw_texture_rect(plate, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, 0.85))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Flamme : la timeline `engine.f.tl` tourne dans le hangar, avec le même
	# calage que la vue en vol (bord visible collé à la plaque).
	var flame := HangarAssets.texture(119, 0)
	if flame == null:
		return
	var flame_size := HangarAssets.display_size(flame)
	var pose := flame_pose()
	canvas.draw_set_transform(center + Vector2(pose.y, 0).rotated(root) * art_scale,
		root, Vector2(pose.x * art_scale, art_scale))
	canvas.draw_texture_rect(flame, Rect2(-flame_size / 2.0, flame_size), false,
		Color(1, 1, 1, 1))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func module_layers_for(module: ShipModule) -> Array:
	## Point unique du dessin : le châssis de base suit le niveau du vaisseau,
	## jamais le niveau propre du module.
	if state == null:
		return HangarAssets.mounted_layers(module, 1)
	return HangarAssets.mounted_layers(module, state.ship_level)


func _draw_module(module: ShipModule, center: Vector2, ghost: bool,
		canvas: CanvasItem, with_engine: bool = false, art_scale: float = 1.0) -> void:
	var layers := module_layers_for(module)
	# Module.getNew tourne le module de -90° : l'art et les offsets des couches
	# suivent la même rotation qu'en vol (HangarAssets.layer_pose).
	if with_engine:
		_draw_engine(center, canvas, art_scale)
	var stowed := not ghost and state != null and module.location=="ship" \
		and not state.grid.module_at(module.cell+Vector2i.UP).is_empty()
	HangarAssets.draw_layers(canvas, center, layers, art_scale,
		0.72 if ghost else 1.0, stowed)


func _draw_drag() -> void:
	if state == null or drag_id.is_empty():
		return
	var module := state.get_module(drag_id)
	if module == null:
		return
	var center := drag_position
	var cell_scale := _cell_scale()
	if point_in_grid(drag_position):
		center = cell_center(cell_at(drag_position))
	_draw_module(module, center, true, self, false, cell_scale)
	if point_in_grid(drag_position):
		var cell := cell_at(drag_position)
		var ok := _can_preview(module, cell)
		var color := Color(0.32, 0.95, 0.56, 0.72) if ok else Color(1.0, 0.32, 0.28, 0.78)
		draw_rect(Rect2(cell_center(cell) - Vector2(24, 24) * cell_scale,
			Vector2(48, 48) * cell_scale), color, false, 2.0)
		if not ok:
			var cross := Vector2(15, 15) * cell_scale
			draw_line(cell_center(cell) - cross, cell_center(cell) + cross, color, 2.0)
			draw_line(cell_center(cell) + Vector2(-cross.x, cross.y),
				cell_center(cell) + Vector2(cross.x, -cross.y), color, 2.0)


func _can_preview(module: ShipModule, cell: Vector2i) -> bool:
	if state == null or module == null:
		return false
	var occupant := state.find_ship_module_at(cell)
	if occupant != null and occupant.id != module.id:
		return bool(state.can_swap_modules(module.id, occupant.id).get("ok", false))
	var check := state.grid.can_place(cell, module.footprint, module.rotation,
		module.id, module.allowed_rotations)
	if not bool(check.get("ok", false)):
		return false
	for value in check.get("cells", []):
		if not state.cell_is_unlocked(value):
			return false
	return true


func range_radius(module: ShipModule) -> float:
	## Rayon affiché : la portée réelle du module à l'échelle de la grille
	## (une cellule = 50 px). Zéro pour un module sans portée.
	if module == null:
		return 0.0
	var range_value := float(module.stat("range", 0))
	if range_value <= 0.0:
		return 0.0
	return range_value * _cell_scale()


func _draw_range_circle() -> void:
	var module := selected_module()
	if module == null or module.location != "ship":
		return
	var radius := range_radius(module)
	if radius <= 0.0:
		return
	var center := cell_center(module.cell)
	# Disque translucide : la zone couverte se lit d'un coup d'œil.
	draw_circle(center, radius, RANGE_FILL_COLOR, true, -1.0, true)
	draw_circle(center, radius * 0.55, RANGE_FILL_INNER_COLOR, true, -1.0, true)
	# Halo large puis anneau net : la portée reste visible sur le décor sombre.
	draw_arc(center, radius, 0.0, TAU, RANGE_ARC_POINTS, RANGE_GLOW_COLOR,
		RANGE_GLOW_WIDTH, true)
	if radius > RANGE_INNER_INSET + 2.0:
		draw_arc(center, radius - RANGE_INNER_INSET, 0.0, TAU, RANGE_ARC_POINTS,
			RANGE_INNER_LINE_COLOR, RANGE_INNER_LINE_WIDTH, true)
	draw_arc(center, radius, 0.0, TAU, RANGE_ARC_POINTS, RANGE_LINE_COLOR,
		RANGE_LINE_WIDTH, true)
	if not time_frozen:
		var pulse := FX.pulse(flame_clock * SHIP_ANIM_SPEED)
		if pulse > 0.001 and radius > 8.0:
			draw_arc(center, radius + 3.0 * pulse, 0.0, TAU, RANGE_ARC_POINTS,
				Color(RANGE_LINE_COLOR.r, RANGE_LINE_COLOR.g, RANGE_LINE_COLOR.b,
					0.32 * pulse), 1.5, true)


func _draw_highlights() -> void:
	if state == null:
		return
	var hover_id := _module_at(mouse_position) if mouse_inside and drag_id.is_empty() else ""
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		var center := cell_center(module.cell)
		if module.id == selected_id:
			_draw_highlight(center, 0.92, self, _cell_scale())
			if module.location == "ship" and not time_frozen:
				var pulse := FX.pulse(flame_clock * SHIP_ANIM_SPEED)
				if pulse > 0.001:
					var half := Vector2(29.0, 29.0) * _cell_scale()
					draw_rect(Rect2(center - half, half * 2.0).grow(2.0 + 4.0 * pulse),
						Color(0.36, 0.95, 0.68, 0.30 * pulse), false, 1.5, true)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, self, _cell_scale())


func _draw_store_highlights(canvas: CanvasItem) -> void:
	if state == null:
		return
	var hover_id := _module_at(mouse_position) if mouse_inside and drag_id.is_empty() else ""
	var store := _visible_store_modules()
	var frame_scale := store_frame_scale(store.size())
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		if module.id == selected_id:
			_draw_highlight(center, 0.92, canvas, frame_scale)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, canvas, frame_scale)


func _draw_highlight(center: Vector2, alpha: float, canvas: CanvasItem,
		frame_scale: float = 1.0) -> void:
	var texture := HangarAssets.texture(75, 0)
	if texture == null:
		canvas.draw_rect(Rect2(center - Vector2(27, 27) * frame_scale,
			Vector2(54, 54) * frame_scale),
			Color(0.36, 0.95, 0.68, alpha * 0.45), false, 2.0)
		return
	var size := HangarAssets.display_size(texture)
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * frame_scale)
	canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
		Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_top_bar() -> void:
	## Compteurs HD agrandis : carburant, capacité, modules/port, vaisseau et
	## cristaux. Les icônes sont dessinées (pas les petits PNG du SWF), les
	## libellés et valeurs sont sur deux lignes, et les valeurs restent celles
	## de totals(), state.crystals et state.port_size. Chaque compteur ouvre
	## son infobulle au clic (voir `_chip_at`).
	if state == null:
		return
	var totals := state.totals()
	var current = _responsive.current
	_draw_hangar_resource_chip(current.top_fuel_rect, "fuel", _t("UI_HANGAR_FUEL"),
		str(int(totals["fuel"])), HUD_FUEL, "fuel", HUD_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_hangar_resource_chip(current.top_capacity_rect, "capacity", _t("UI_HANGAR_CAPACITY"),
		str(int(totals["capacity"])), HUD_CAPACITY, "capacity", HUD_TEXT,
		HORIZONTAL_ALIGNMENT_LEFT)
	_draw_hangar_resource_chip(current.top_modules_rect, "crew", _t("UI_HANGAR_MODULES"),
		"%d/%d" % [int(totals["modules"]), state.port_size], HUD_CREW, "modules",
		HUD_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_ship_level_chip()
	_draw_planet_chip()
	_draw_crystal_chip()
	_draw_farm_chip()


func _farm_pulse_level() -> int:
	## Palier de pulsation du halo de la carte FAILLE (0 à 2), calculé depuis
	## l'horloge du hangar : l'animation s'arrête avec le mode rendu.
	var wave := 0.5 + 0.5 * sin(flame_clock * 3.0)
	return clampi(int(floor(wave * float(FARM_GLOW_ALPHAS.size()))), 0,
		FARM_GLOW_ALPHAS.size() - 1)


func _draw_farm_chip() -> void:
	## Carte d'entrée de la Faille : un mode de jeu à part (hors campagne), pas
	## un compteur. Or sur fond sombre, plus haute que les chips, halo pulsé et
	## icône de faille dédiée ; le liseré et le titre s'éclaircissent au survol.
	var rect := _responsive.current.farm_rect
	var hovered := _hover_key == "farm"
	var pulse := _farm_pulse_level()
	_draw_panel(rect.grow(3.0), _hud_tint(FARM_GLOW_COLOR,
		0.16 if hovered else float(FARM_GLOW_ALPHAS[pulse])), Color(0, 0, 0, 0))
	_draw_panel(rect.grow(1.5), _hud_tint(FARM_GLOW_COLOR,
		0.12 if hovered else float(FARM_GLOW_INNER_ALPHAS[pulse])), Color(0, 0, 0, 0))
	_draw_panel(rect, FARM_FILL_HOVER if hovered else FARM_FILL,
		FARM_BORDER_HOVER if hovered else FARM_BORDER)
	var canvas = _paint_canvas()
	canvas.draw_line(Vector2(rect.position.x + 10.0, rect.position.y + 30.0),
		Vector2(rect.end.x - 10.0, rect.position.y + 30.0),
		Color(1.0, 0.82, 0.5, 0.5 if hovered else 0.3), 1.0, true)
	_draw_hud_icon("rift", rect.position + Vector2(19.0, 17.0), 10.0,
		FARM_TITLE_COLOR_HOVER if hovered else FARM_ICON_COLOR)
	var farm_title := _t("UI_HANGAR_FARM_TITLE")
	var farm_title_width := rect.size.x - 34.0
	var farm_title_size := FARM_TITLE_SIZE
	var farm_title_font := HangarAssets.font()
	while farm_title_size > 9 and farm_title_font != null \
			and farm_title_font.get_string_size(farm_title, HORIZONTAL_ALIGNMENT_LEFT,
				-1, farm_title_size).x > farm_title_width:
		farm_title_size -= 1
	_hud_text(Vector2(rect.position.x + 33.0, rect.position.y + 22.0), farm_title,
		farm_title_size, FARM_TITLE_COLOR_HOVER if hovered else FARM_TITLE_COLOR,
		farm_title_width)
	_hud_text(Vector2(rect.position.x, rect.position.y + 46.0), _t("UI_HANGAR_FARM_SUBTITLE"),
		FARM_SUBTITLE_SIZE,
		FARM_SUBTITLE_COLOR_HOVER if hovered else FARM_SUBTITLE_COLOR,
		rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _chip_active(key: String) -> bool:
	return _hover_key == key or _pinned_tip_key == key


func _draw_hangar_resource_chip(rect: Rect2, icon: String, label: String,
		value: String, accent: Color, key: String, value_color: Color,
		alignment: int) -> void:
	## Compteur du haut agrandi : icône plus grande, libellé et valeur sur deux
	## lignes. Survolé ou cliqué (infobulle épinglée), le panneau s'éclaire et
	## s'entoure d'un halo pour montrer qu'il est la source de l'information.
	var active := _chip_active(key)
	if active:
		_draw_panel(rect.grow(2.0), _hud_tint(accent, 0.12), Color(0, 0, 0, 0))
		_draw_panel(rect.grow(1.0), _hud_tint(accent, 0.2), Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_RAISED if active else HUD_FILL_SOFT,
		accent if active else _hud_tint(accent, 0.32))
	var painter = _paint_canvas()
	painter.draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(2, rect.size.y - 2)), accent)
	_draw_hud_icon(icon, rect.position + Vector2(17.0, rect.size.y * 0.5), 9.0, accent)
	var text_x := rect.position.x + 30.0
	var text_width := rect.size.x - 34.0
	_hud_text(Vector2(text_x, rect.position.y + 15.0),
		_fit_text(label, text_width, 7), 7, _hud_tint(accent, 0.85), text_width)
	## Les grands nombres (cristaux, carburant) réduisent leur taille avant
	## d'être tronqués : la valeur reste lisible en entier.
	var value_size := 17
	var value_font := HangarAssets.font()
	if value_font != null:
		while value_size > 12 and value_font.get_string_size(value,
				HORIZONTAL_ALIGNMENT_LEFT, -1, value_size).x > text_width:
			value_size -= 1
	_hud_text(Vector2(text_x, rect.position.y + 34.0),
		_fit_text(value, text_width, value_size), value_size, value_color, text_width,
		alignment)


func _draw_ship_level_chip() -> void:
	var rect: Rect2 = _responsive.current.ship_level_rect
	var click_rect: Rect2 = _responsive.current.ship_level_click_rect
	var active := _chip_active("ship_level")
	if active:
		_draw_panel(rect.grow(2.0), _hud_tint(HUD_ACCENT, 0.12), Color(0, 0, 0, 0))
		_draw_panel(rect.grow(1.0), _hud_tint(HUD_ACCENT, 0.2), Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_RAISED if active else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if active else _hud_tint(HUD_ACCENT, 0.3))
	_draw_hud_icon("rocket", rect.position + Vector2(17.0, rect.size.y * 0.5), 9.0,
		HUD_ACCENT)
	var text_x := click_rect.position.x + 30.0
	var text_width := click_rect.size.x - 34.0
	_hud_text(Vector2(text_x, rect.position.y + 15.0), _t("UI_HANGAR_SHIP"), 7,
		_hud_tint(HUD_ACCENT, 0.8), text_width)
	_hud_text(Vector2(text_x, rect.position.y + 34.0),
		_fit_text(ship_level_text(), text_width, 15), 15, HUD_ACCENT, text_width)
	var preview := state.ship_upgrade_preview() if state != null else {}
	var enabled := bool(preview.get("ok", false))
	var hovered := _hover_key == "ship_upgrade"
	var accent := HUD_ACCENT if enabled else HUD_MUTED
	var border := HUD_BORDER
	if hovered:
		border = HUD_BORDER_BRIGHT
	elif enabled:
		border = _hud_tint(HUD_ACCENT, 0.55)
	var upgrade_rect: Rect2 = _responsive.current.ship_upgrade_rect
	_draw_panel(upgrade_rect, HUD_FILL_RAISED if hovered else HUD_FILL_SOFT,
		border)
	if state != null and state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		_hud_text(Vector2(upgrade_rect.position.x, upgrade_rect.position.y + 25.0),
			_t("UI_HANGAR_MAX"), 10, HUD_MUTED, upgrade_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		## Deux lignes : le verbe rend l'action explicite, le coût reste lisible.
		_hud_text(Vector2(upgrade_rect.position.x, upgrade_rect.position.y + 14.0),
			ship_upgrade_caption(), SHIP_UPGRADE_CAPTION_SIZE,
			accent, upgrade_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_hud_text(Vector2(upgrade_rect.position.x, upgrade_rect.position.y + 32.0),
			ship_upgrade_label(), 10, accent, upgrade_rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)


func ship_upgrade_caption() -> String:
	## Libellé explicite du bouton : le coût seul ne disait pas l'action.
	if state == null or state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		return ""
	return _t("UI_HANGAR_UPGRADE")


func ship_upgrade_label() -> String:
	## Le bouton porte l'information économique : coût du palier suivant,
	## MAX au dernier niveau.
	if state == null:
		return "+"
	if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		return _t("UI_HANGAR_MAX")
	var cost := state.ship_upgrade_cost()
	return "+%d" % cost


func ship_level_text() -> String:
	return _t("UI_HANGAR_LEVEL_SHORT") % maxi(1, state.ship_level if state != null else 1)


func module_badge_text(module: ShipModule) -> String:
	## Les modules fabriqués et à bouton sont hors de l'échelle standard : leur
	## niveau propre ne doit pas être confondu avec celui du vaisseau.
	if module == null:
		return ""
	if module.type_id == 50:
		return _t("UI_HANGAR_BADGE_CRAFTED")
	if ShipState.SPECIAL_MODULE_TYPES.has(module.type_id):
		return _t("UI_HANGAR_BADGE_SPECIAL")
	return _t("UI_HANGAR_LEVEL_SHORT") % module.level


func _draw_planet_chip() -> void:
	var planet_name := MapModel.generate_name(
		state.current_level.x * 17 + state.current_level.y * 1825 + 266226)
	if state.current_level.x > 0:
		planet_name += " (%d)" % (state.current_level.x + 1)
	_draw_panel(_responsive.current.top_planet_rect, HUD_FILL_DIM,
		_hud_tint(HUD_BORDER, 0.22))
	_draw_hud_icon("planet", _responsive.current.top_planet_rect.position + Vector2(11, 10), 5.5,
		HUD_ACCENT)
	_hud_text(Vector2(_responsive.current.top_planet_rect.position.x + 25, _responsive.current.top_planet_rect.position.y + 14),
		_fit_text(planet_name, _responsive.current.top_planet_rect.size.x - 33, 10), 10, HUD_MUTED,
		_responsive.current.top_planet_rect.size.x - 33)


func _draw_crystal_chip() -> void:
	var rect := _responsive.current.crystal_rect
	_draw_hangar_resource_chip(rect, "crystal", _t("UI_HANGAR_CRYSTALS"),
		str(state.crystals), HUD_GOLD, "crystals", HUD_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_description() -> void:
	## Fiche HD sans portrait : titre, niveau, statistiques sur deux rangées et
	## rappel de revente. Le DescriptionFrame du SWF (et sa photo de pilote) est
	## masqué par HangarScreen.
	_draw_panel(_responsive.current.description_rect, HUD_FILL, HUD_BORDER)
	var canvas = _paint_canvas()
	canvas.draw_line(Vector2(_responsive.current.description_rect.position.x + 10, _responsive.current.description_rect.position.y + 2),
		Vector2(_responsive.current.description_rect.end.x - 10, _responsive.current.description_rect.position.y + 2),
		_hud_tint(HUD_ACCENT, 0.35), 1.0, true)
	var module := selected_module()
	var quote := state.sell_preview(module.id) \
		if state != null and module != null else {}
	if module == null:
		_hud_text(Vector2(20, 406), _t("UI_HANGAR_NO_SELECTION"), 12,
			Color(0.72, 0.83, 0.88, 0.9), 360.0)
		_draw_ship_summary(canvas)
	else:
		var title := DataStore.get_text(module.name_key, "default")
		if title.is_empty():
			title = module.name_key
		var title_x := 20.0
		if module.premium:
			_draw_hud_icon("star", Vector2(26, 402), 6.0, HUD_GOLD)
			title_x = 38.0
		_hud_text(Vector2(title_x, 406), _fit_text(title, 338.0 - title_x, 12), 12,
			HUD_GOLD if module.premium else HUD_TEXT, 338.0 - title_x)
		var badge := Rect2(370, 390, 64, 16)
		var special := ShipState.SPECIAL_MODULE_TYPES.has(module.type_id)
		_draw_panel(badge, _hud_tint(HUD_GOLD, 0.1) if special else _hud_tint(HUD_ACCENT, 0.1),
			_hud_tint(HUD_GOLD, 0.4) if special else _hud_tint(HUD_ACCENT, 0.35))
		_hud_text(Vector2(badge.position.x, badge.position.y + 12),
			module_badge_text(module), 8, HUD_GOLD if special else HUD_ACCENT, badge.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)
		canvas.draw_line(Vector2(20, 416), Vector2(434, 416),
			_hud_tint(HUD_BORDER, 0.22), 1.0, true)
		var values: Array = []
		values.append([_t("UI_HANGAR_STAT_PRICE"), str(module.price)])
		values.append([_t("UI_HANGAR_STAT_HP"), module_hp_text(module)])
		if int(module.stat("damage", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_DAMAGE"), str(int(module.stat("damage", 0)))])
		if int(module.stat("range", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_RANGE"), str(int(module.stat("range", 0))), true])
		if int(module.stat("capacity", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_CAPACITY"), str(int(module.stat("capacity", 0)))])
		if int(module.stat("fuel", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_FUEL"), str(int(module.stat("fuel", 0)))])
		if float(module.stat("delay", 0)) > 0:
			values.append([_t("UI_HANGAR_STAT_RELOAD"), "%.2f s" % (float(module.stat("delay")) / 60.0)])
		var font_asset := HangarAssets.font()
		for index in range(values.size()):
			var column := index % 4
			var row := index / 4
			var x := 20.0 + column * 106.0
			var baseline := 434.0 + row * 16.0
			var label_text := str(values[index][0])
			var column_right := x + 106.0
			if column == 3:
				column_right = _responsive.current.description_rect.end.x - 12.0
			_hud_text(Vector2(x, baseline), label_text, 8,
				_hud_tint(HUD_MUTED, 0.95), 96.0)
			var label_width := font_asset.get_string_size(label_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var value_color := HUD_ACCENT if values[index].size() > 2 else HUD_TEXT
			_hud_text(Vector2(x + label_width + 5.0, baseline), str(values[index][1]),
				11, value_color, maxf(20.0, column_right - (x + label_width + 5.0)))
	_draw_description_hint(module)
	_draw_sell_target(module, quote)


func ship_stats_snapshot() -> Dictionary:
	## Analyse courante du vaisseau (mêmes règles que le combat).
	if state == null:
		return {}
	return SHIP_STATS.evaluate(SHIP_STATS.entries_for_ship(state), state.catalog)


func _draw_ship_summary(canvas) -> void:
	## Bandeau de synthèse sous « Aucun module sélectionné » : DPS, puissance,
	## résistance, bouclier, vitesse et autonomie de carburant. Deux rangées de
	## trois colonnes pour rester lisible en EN/FR/RU sans toucher au reste.
	var stats := ship_stats_snapshot()
	if stats.is_empty():
		return
	var right_edge := _responsive.current.description_rect.end.x - 12.0
	var columns := [20.0, 160.0, 300.0]
	var rows := [
		[
			[_t("UI_HANGAR_STAT_DPS"), "%.1f" % float(stats.get("dps", 0.0)), HUD_ACCENT],
			[_t("UI_HANGAR_STAT_POWER"), str(int(stats.get("power", 0))), HUD_TEXT],
			[_t("UI_HANGAR_STAT_RESIST"), str(int(stats.get("resistance", 0))), HUD_TEXT],
		],
		[
			[_t("UI_HANGAR_STAT_SHIELD"), str(int(stats.get("shield", 0))), HUD_ACCENT],
			[_t("UI_HANGAR_STAT_SPEED"), "%d%%" % int(stats.get("speedPercent", 100)), HUD_TEXT],
			[_t("UI_HANGAR_STAT_ENDURANCE"), "%ds" % int(ceil(float(stats.get("fuelEndurance", 0.0)))), HUD_TEXT],
		],
	]
	var font_asset := HangarAssets.font()
	for row_index in range(rows.size()):
		var baseline := 432.0 + row_index * 16.0
		var row: Array = rows[row_index]
		for col_index in range(row.size()):
			var x := float(columns[col_index])
			var col_right := float(columns[col_index + 1]) - 6.0 if col_index < 2 else right_edge
			var label_text := str(row[col_index][0])
			var value_text := str(row[col_index][1])
			_hud_text(Vector2(x, baseline), label_text, 8, _hud_tint(HUD_MUTED, 0.95),
				maxf(16.0, col_right - x))
			var label_width := font_asset.get_string_size(label_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var value_x := x + label_width + 5.0
			_hud_text(Vector2(value_x, baseline), value_text, 10,
				row[col_index][2] as Color, maxf(16.0, col_right - value_x))


func _drag_preview_hint() -> Dictionary:
	## Aperçu avant/après pendant un glissement sur la grille. Retourne un
	## texte vide hors glissement ou si les statistiques ne changent pas.
	if state == null or drag_id.is_empty() or not point_in_grid(drag_position):
		return {"text": "", "error": false, "status": false}
	var module := state.get_module(drag_id)
	if module == null:
		return {"text": "", "error": false, "status": false}
	var target := cell_at(drag_position)
	if not _can_preview(module, target):
		return {"text": _t("UI_HANGAR_FORBIDDEN_CELL"), "error": true, "status": true}
	var before := ship_stats_snapshot()
	var entries := SHIP_STATS.preview_placement(state, drag_id, target)
	var after := SHIP_STATS.evaluate(entries, state.catalog)
	var text := SHIP_STATS.format_delta(before, after, 3)
	return {"text": text, "error": false, "status": not text.is_empty()}


func _synergy_hint(module: ShipModule) -> Dictionary:
	## Première synergie active qui concerne le module, pour la ligne basse.
	if state == null:
		return {}
	var stats := ship_stats_snapshot()
	var active: Array = []
	if module != null and module.location == "ship":
		active = SHIP_STATS.active_for_module(stats, module.id)
	elif module == null:
		active = stats.get("synergies", [])
	if active.is_empty():
		return {}
	var synergy: Dictionary = active[0]
	var name := _t(str(synergy.get("nameKey", "")))
	var desc := _t(str(synergy.get("descKey", "")))
	return {"text": _t("UI_HANGAR_SYNERGY_STATUS") % [name, desc],
		"error": false, "status": true}


func _recommendation_hint() -> Dictionary:
	if state == null:
		return {}
	var advice := SHIP_STATS.recommendation(ship_stats_snapshot())
	if advice.is_empty():
		return {}
	var text := _t(str(advice.get("key", "")))
	if text.is_empty():
		return {}
	return {"text": text, "error": false, "status": true}


func _install_preview_key(module: ShipModule, target: Vector2i) -> String:
	var parts := PackedStringArray([module.id, str(module.level), str(target.x),
		str(target.y), str(state.ship_level), str(state.modules.size())])
	for entry in state.get_ship_modules():
		var ship_module := entry as ShipModule
		if ship_module != null:
			parts.append("%s:%d:%d:%d:%d" % [ship_module.id, ship_module.level,
				ship_module.cell.x, ship_module.cell.y, ship_module.rotation])
	return "|".join(parts)


func install_preview_delta(module: ShipModule) -> String:
	## Écart de statistiques si ce module du stock était installé sur la
	## première case libre : le joueur voit l'apport réel avant de le poser.
	if state == null or module == null or module.location != "store":
		return ""
	var target := _first_valid_cell(module)
	if not _can_preview(module, target):
		return ""
	var key := _install_preview_key(module, target)
	if key == _preview_delta_key:
		return _preview_delta_text
	var before := ship_stats_snapshot()
	var entries := SHIP_STATS.preview_placement(state, module.id, target)
	var after := SHIP_STATS.evaluate(entries, state.catalog)
	_preview_delta_key = key
	_preview_delta_text = SHIP_STATS.format_delta(before, after, 2)
	return _preview_delta_text


func _draw_description_hint(module: ShipModule) -> void:
	var hint := _drag_preview_hint()
	if str(hint.get("text", "")).is_empty():
		var base := status_hint(module)
		hint = base
		if module != null and module.location == "store" \
				and _status_message.is_empty() and _hover_key != "ship_upgrade" \
				and _hover_key != "ship_level":
			var delta := install_preview_delta(module)
			if not delta.is_empty():
				hint = {"text": delta, "error": false, "status": true}
	var color := HUD_DANGER if bool(hint.get("error", false)) \
		else HUD_ACCENT if bool(hint.get("status", false)) \
		else _hud_tint(HUD_MUTED, 0.9)
	_hud_text(Vector2(20, 464), _fit_text(str(hint.get("text", "")), DESCRIPTION_HINT_WIDTH,
		DESCRIPTION_HINT_SIZE), DESCRIPTION_HINT_SIZE, color, DESCRIPTION_HINT_WIDTH)


func _draw_sell_target(module: ShipModule, quote: Dictionary) -> void:
	## Même cible qu'avant (glisser-déposer ou clic) : elle reste visible à
	## vide, annonce le montant exact et passe au vert pendant le survol du
	## glissement. Un module vital ou premium affiche BLOQUÉ.
	var can_sell := module != null and bool(quote.get("ok", false))
	var dropping := not drag_id.is_empty() and _responsive.current.sell_rect.has_point(drag_position)
	var hovered := _hover_key == "sell"
	var fill := Color(0.09, 0.16, 0.2, 0.92)
	var border := _hud_tint(HUD_MUTED, 0.35)
	var text_color := Color(0.62, 0.72, 0.76, 0.85)
	var label := _t("UI_HANGAR_SELL")
	if can_sell:
		var active := dropping or hovered
		fill = Color(0.06, 0.26, 0.19, 0.96) if active else Color(0.05, 0.18, 0.15, 0.9)
		border = HUD_ACCENT if active else _hud_tint(HUD_ACCENT, 0.55)
		text_color = HUD_ACCENT
		label = (_t("UI_HANGAR_RELEASE_REFUND") if dropping else _t("UI_HANGAR_SELL_REFUND")) \
			% int(quote.get("refund", 0))
	elif module != null:
		fill = Color(0.22, 0.08, 0.08, 0.9)
		border = _hud_tint(HUD_DANGER, 0.6)
		text_color = HUD_DANGER
		label = _t("UI_HANGAR_BLOCKED")
	if can_sell and hovered:
		_draw_panel(_responsive.current.sell_rect.grow(2.0), _hud_tint(HUD_ACCENT, 0.1),
			Color(0, 0, 0, 0))
	_draw_panel(_responsive.current.sell_rect, fill, border)
	_hud_text(Vector2(_responsive.current.sell_rect.position.x, _responsive.current.sell_rect.position.y + 15), label, 9,
		text_color, _responsive.current.sell_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_containers() -> void:
	if state == null or state.containers.is_empty():
		return
	var hovered := _hover_key == "containers"
	_draw_panel(_responsive.current.container_rect, HUD_FILL_RAISED if hovered else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if hovered else HUD_BORDER)
	_draw_hud_icon("capacity", _responsive.current.container_rect.position + Vector2(13, 12), 5.5,
		HUD_ACCENT)
	_hud_text(Vector2(_responsive.current.container_rect.position.x + 24, _responsive.current.container_rect.position.y + 16),
		_t("UI_HANGAR_CONTAINERS") % state.containers.size(), 8, HUD_TEXT,
		_responsive.current.container_rect.size.x - 30)


func _draw_controls() -> void:
	## Commandes HD aux zones des MButton du SWF (bouton LANCER carré élargi,
	## vente et conteneurs déplacés). Le bouton atelier n'apparaît qu'avec
	## quatre ingénieurs (Hangar.labIsVisible).
	_draw_action_button(_responsive.current.settings_rect, _hover_key == "settings", "settings", _t("UI_HANGAR_SETTINGS"))
	_draw_action_button(_responsive.current.shop_rect, _hover_key == "shop", "shop", _t("UI_HANGAR_SHOP"))
	_draw_action_button(_responsive.current.map_rect, _hover_key == "map", "map", _t("UI_HANGAR_MAP"))
	if lab_visible():
		_draw_action_button(_responsive.current.lab_rect, _hover_key == "craft", "craft", _t("UI_HANGAR_CRAFT"))
	_draw_config_button()
	_draw_launch_button(_responsive.current.launch_rect, _t("UI_HANGAR_LAUNCH"), _hover_key == "launch")


func _draw_config_button() -> void:
	## Bouton discret dans l'espace libre : contour et texte seuls au repos pour
	## ne pas alourdir le rendu de référence du hangar.
	if state == null:
		return
	var rect := CONFIG_BUTTON_RECT
	var active := _hover_key == "configs" or _configs_open
	if active:
		_draw_panel(rect.grow(1.0), _hud_tint(HUD_ACCENT, 0.14), Color(0, 0, 0, 0))
	_draw_panel(rect, HUD_FILL_SOFT if active else Color(0, 0, 0, 0),
		HUD_BORDER_BRIGHT if active else HUD_BORDER)
	_hud_text(Vector2(rect.position.x, rect.position.y + 15),
		_fit_text(_t("UI_CONFIG_BUTTON"), rect.size.x - 6.0, 7), 7,
		HUD_ACCENT if active else HUD_GOLD, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func configs_open() -> bool:
	return _configs_open


func config_button_rect() -> Rect2:
	return CONFIG_BUTTON_RECT


func config_close_rect() -> Rect2:
	return Rect2(CONFIG_PANEL_RECT.end.x - 58.0, CONFIG_PANEL_RECT.position.y + 8.0,
		46.0, 20.0)


func _config_slot_rect(index: int) -> Rect2:
	return Rect2(CONFIG_PANEL_RECT.position.x + 10.0,
		CONFIG_PANEL_RECT.position.y + 30.0 + float(index) * 62.0,
		CONFIG_PANEL_RECT.size.x - 20.0, 58.0)


func config_action_rect(slot: int, action: String) -> Rect2:
	## Rectangles cliquables d'un emplacement, exposés aux tests d'interaction.
	if slot < 0 or slot >= SHIP_CONFIGS.SLOT_COUNT:
		return Rect2()
	var row := _config_slot_rect(slot)
	if action == "save":
		return Rect2(row.end.x - 172.0, row.position.y + 18.0, 52.0, 22.0)
	if action == "load":
		return Rect2(row.end.x - 116.0, row.position.y + 18.0, 52.0, 22.0)
	if action == "a":
		return Rect2(row.end.x - 60.0, row.position.y + 18.0, 24.0, 22.0)
	if action == "b":
		return Rect2(row.end.x - 32.0, row.position.y + 18.0, 24.0, 22.0)
	return Rect2()


func _config_key_at(position: Vector2) -> String:
	if config_close_rect().has_point(position):
		return "close"
	for index in range(SHIP_CONFIGS.SLOT_COUNT):
		for action in ["save", "load", "a", "b"]:
			if config_action_rect(index, action).has_point(position):
				return "%s:%d" % [action, index]
	return ""


func _draw_config_action(slot: int, action: String, label: String,
		disabled: bool) -> void:
	var rect := config_action_rect(slot, action)
	var key := "%s:%d" % [action, slot]
	var active := _hover_key == "configs:" + key or _configs_press == key
	var fill := HUD_FILL_SOFT
	var border := HUD_BORDER
	var color := HUD_TEXT
	if disabled:
		color = _hud_tint(HUD_MUTED, 0.65)
		border = _hud_tint(HUD_BORDER, 0.2)
	elif active:
		fill = HUD_FILL_RAISED
		border = HUD_BORDER_BRIGHT
		color = HUD_ACCENT
	else:
		color = HUD_ACCENT
	_draw_panel(rect, fill, border)
	_hud_text(Vector2(rect.position.x, rect.position.y + 15),
		_fit_text(label, rect.size.x - 6.0, 7), 7, color, rect.size.x,
		HORIZONTAL_ALIGNMENT_CENTER)


func _draw_config_toggle(slot: int, action: String, label: String,
		selected: bool, accent: Color) -> void:
	var rect := config_action_rect(slot, action)
	var key := "%s:%d" % [action, slot]
	var active := _hover_key == "configs:" + key or _configs_press == key
	var fill := _hud_tint(accent, 0.24) if selected else HUD_FILL_SOFT
	var border := accent if selected or active else HUD_BORDER
	_draw_panel(rect, HUD_FILL_RAISED if active and not selected else fill, border)
	_hud_text(Vector2(rect.position.x, rect.position.y + 15), label, 8,
		accent if selected else HUD_MUTED, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_configs_panel() -> void:
	if state == null:
		return
	var panel := CONFIG_PANEL_RECT
	_draw_panel(panel.grow(2.0), Color(0.01, 0.02, 0.03, 0.55), Color(0, 0, 0, 0))
	_draw_panel(panel, HUD_FILL, HUD_BORDER_BRIGHT)
	_hud_text(Vector2(panel.position.x + 20, panel.position.y + 20),
		_t("UI_CONFIG_TITLE"), 11, HUD_GOLD, panel.size.x - 100.0)
	var close_rect := config_close_rect()
	var close_active := _hover_key == "configs:close" or _configs_press == "close"
	_draw_panel(close_rect, HUD_FILL_RAISED if close_active else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if close_active else HUD_BORDER)
	_hud_text(Vector2(close_rect.position.x, close_rect.position.y + 14),
		_t("UI_BACK"), 7, HUD_TEXT, close_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for index in range(SHIP_CONFIGS.SLOT_COUNT):
		_draw_config_slot(index)
	_draw_config_compare()
	if not _configs_status.is_empty():
		var status_width := panel.size.x - 40.0
		_hud_text(Vector2(panel.position.x + 20, panel.position.y + 302),
			_fit_text(_configs_status, status_width, 8), 8,
			HUD_DANGER if _configs_status_error else HUD_ACCENT, status_width)


func _draw_config_slot(index: int) -> void:
	var row := _config_slot_rect(index)
	var empty := SHIP_CONFIGS.is_empty_slot(state, index)
	_draw_panel(row, HUD_FILL_SOFT, _hud_tint(HUD_BORDER, 0.75))
	var name_text := _config_display_name(index)
	var left_x := row.position.x + 10.0
	var left_width := 310.0
	_hud_text(Vector2(left_x, row.position.y + 16),
		_fit_text(name_text, left_width, 9), 9,
		HUD_MUTED if empty else HUD_GOLD, left_width)
	var summary := _t("UI_CONFIG_EMPTY")
	if not empty:
		var stats := SHIP_CONFIGS.stats_for_slot(state, index)
		summary = _t("UI_CONFIG_SUMMARY") % [
			SHIP_CONFIGS.slot_module_count(state, index),
			_t("UI_HANGAR_STAT_DPS"), float(stats.get("dps", 0.0)),
			_t("UI_HANGAR_STAT_RESIST"), int(stats.get("resistance", 0)),
		]
	_hud_text(Vector2(left_x, row.position.y + 36),
		_fit_text(summary, left_width, 8), 8,
		HUD_MUTED if empty else HUD_TEXT, left_width)
	_draw_config_action(index, "save", _t("UI_CONFIG_SAVE"), false)
	_draw_config_action(index, "load", _t("UI_CONFIG_LOAD"), empty)
	_draw_config_toggle(index, "a", "A", index == _configs_compare_a, HUD_GOLD)
	_draw_config_toggle(index, "b", "B", index == _configs_compare_b, HUD_ACCENT)


func _draw_config_compare() -> void:
	var panel := CONFIG_PANEL_RECT
	var x := panel.position.x + 20.0
	var width := panel.size.x - 40.0
	_hud_text(Vector2(x, panel.position.y + 234), _t("UI_CONFIG_COMPARE_TITLE"),
		9, HUD_GOLD, width)
	var comparison := SHIP_CONFIGS.compare(state, _configs_compare_a, _configs_compare_b)
	if not bool(comparison.get("ok", false)):
		_hud_text(Vector2(x, panel.position.y + 250),
			_fit_text(_t("UI_CONFIG_COMPARE_EMPTY"), width, 8), 8, HUD_MUTED, width)
		return
	var a_data: Dictionary = comparison.get("a", {})
	var b_data: Dictionary = comparison.get("b", {})
	var pair_text := _t("UI_CONFIG_COMPARE_PAIR") % [
		_config_display_name(int(a_data.get("slot", _configs_compare_a))),
		_config_display_name(int(b_data.get("slot", _configs_compare_b)))]
	_hud_text(Vector2(x, panel.position.y + 250),
		_fit_text(pair_text, width, 8), 8, HUD_TEXT, width)
	var raw_deltas: Dictionary = comparison.get("deltas", {})
	var delta_texts := SHIP_CONFIGS.delta_texts(raw_deltas)
	var metric_rows := [
		[["dps", "UI_HANGAR_STAT_DPS"], ["resistance", "UI_HANGAR_STAT_RESIST"],
			["shield", "UI_HANGAR_STAT_SHIELD"]],
		[["speedPercent", "UI_HANGAR_STAT_SPEED"], ["power", "UI_HANGAR_STAT_POWER"],
			["range", "UI_HANGAR_STAT_RANGE"]],
	]
	for row_index in range(metric_rows.size()):
		var row_y := panel.position.y + (268.0 if row_index == 0 else 284.0)
		var metrics: Array = metric_rows[row_index]
		for column in range(metrics.size()):
			var metric: Array = metrics[column]
			var metric_key := str(metric[0])
			var column_x := x + float(column) * 160.0
			var label := _t(str(metric[1]))
			var value := str(delta_texts.get(metric_key, "0"))
			var raw_value := float(raw_deltas.get(metric_key, 0.0))
			var value_color := HUD_MUTED
			if raw_value > 0.01:
				value_color = HUD_ACCENT
			elif raw_value < -0.01:
				value_color = HUD_DANGER
			_hud_text(Vector2(column_x, row_y), _fit_text(label, 92.0, 8), 8,
				_hud_tint(HUD_MUTED, 0.95), 92.0)
			_hud_text(Vector2(column_x + 96.0, row_y),
				_fit_text(value, 60.0, 8), 8, value_color, 60.0,
				HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_lab_flash() -> void:
	## Bordure verte temporaire du bouton atelier après une fabrication.
	if _lab_flash_timer <= 0.0 or not lab_visible():
		return
	var alpha := clampf(_lab_flash_timer / LAB_FLASH_DURATION, 0.0, 1.0)
	draw_rect(_responsive.current.lab_rect, Color(0.36, 0.95, 0.72, 0.18 * alpha), true, -1.0, true)
	draw_rect(_responsive.current.lab_rect.grow(2.0), Color(0.36, 0.95, 0.72, 0.45 + 0.45 * alpha),
		false, 2.0, true)


func _draw_flash() -> void:
	## Garde l'effet de flash pour les cellules endommagées
	if _flash_timer <= 0.0:
		return
	var alpha := clampf(_flash_timer / 1.1, 0.0, 1.0) * 0.7
	var cell_scale := _cell_scale()
	for value in _flash_cells:
		var cell: Vector2i = value
		draw_rect(Rect2(cell_center(cell) - Vector2(24, 24) * cell_scale,
			Vector2(48, 48) * cell_scale),
			Color(1.0, 0.22, 0.18, alpha), false, 2.0)


# --- Entrée et mutations ---------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if _touch_active:
			_touch_active = false
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
				_cancel_drag()
			return
		if mouse_event.pressed:
			_begin_press(mouse_event.position)
		else:
			_end_press(mouse_event.position)
		accept_event()
	elif event is InputEventMouseMotion:
		_touch_active = false
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position)
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_touch_active = true
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		var touch_drag := event as InputEventScreenDrag
		_touch_active = true
		_move_pointer(touch_drag.position)
		accept_event()
	elif event is InputEventKey:
		if _handle_key(event as InputEventKey):
			accept_event()
	elif event is InputEventJoypadButton:
		if _handle_joy_button(event as InputEventJoypadButton):
			accept_event()
	elif event is InputEventJoypadMotion:
		if _handle_joy_motion(event as InputEventJoypadMotion):
			accept_event()


func _chip_at(position: Vector2) -> String:
	## Compteurs du haut dont le clic ouvre l'infobulle : le bouton + reste hors
	## de la zone du vaisseau pour garder l'amélioration séparée de l'info.
	var current = _responsive.current
	if current.top_fuel_rect.has_point(position):
		return "fuel"
	if current.top_capacity_rect.has_point(position):
		return "capacity"
	if current.top_modules_rect.has_point(position):
		return "modules"
	if current.ship_level_click_rect.has_point(position):
		return "ship_level"
	if current.crystal_rect.has_point(position):
		return "crystals"
	return ""


func _pinned_tooltip_rect() -> Rect2:
	if _pinned_tip_key.is_empty() or state == null:
		return Rect2()
	var tip := TOOLTIPS.get_tip(_pinned_tip_key)
	var anchor := _hover_rect(_pinned_tip_key)
	if tip.is_empty() or anchor.size.x <= 0.0:
		return Rect2()
	return UX_KIT.tooltip_rect(anchor, tip, _responsive.stage_size)


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	mouse_position = position
	mouse_inside = true
	_focus_visible = false
	if _configs_open:
		_update_hover(position)
		_configs_press = _config_key_at(position)
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	_update_hover(position)
	_focus_key = _hover_key if not _hover_key.is_empty() else ""
	if not _pinned_tip_key.is_empty() and _pinned_tooltip_rect().has_point(position):
		## L'infobulle épinglée est au-dessus de la grille : un clic dedans la
		## referme sans toucher au module situé dessous.
		_pinned_tip_key = ""
		press_id = ""
		drag_id = ""
		_chip_down = ""
		queue_redraw()
		return
	var chip_key := _chip_at(position) if state != null else ""
	if chip_key.is_empty():
		_pinned_tip_key = ""
	if CONFIG_BUTTON_RECT.has_point(position):
		_configs_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.launch_rect.has_point(position):
		_launch_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.ship_upgrade_rect.has_point(position) and state != null:
		_ship_upgrade_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if not chip_key.is_empty():
		_chip_down = chip_key
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.map_rect.has_point(position):
		_map_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.shop_rect.has_point(position):
		_shop_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.settings_rect.has_point(position):
		_settings_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if lab_visible() and _responsive.current.lab_rect.has_point(position):
		_lab_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.farm_rect.has_point(position):
		_farm_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.container_rect.has_point(position) and state != null and not state.containers.is_empty():
		_container_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if _responsive.current.sell_rect.has_point(position) and selected_module() != null:
		## Cible active seulement si la vente est réellement possible : un
		## module vital ou premium garde sa sélection et affiche déjà la raison.
		if _can_sell_selected():
			_sell_down = true
			press_id = ""
			drag_id = ""
			queue_redraw()
		return
	var module_id := _module_at(position)
	if module_id.is_empty():
		selected_id = ""
		_status_message = ""
		_status_timer = 0.0
		press_id = ""
		queue_redraw()
		return
	selected_id = module_id
	_focus_key = "module:" + module_id
	_focus_visible = false
	_status_message = ""
	_status_timer = 0.0
	press_id = module_id
	press_position = position
	drag_id = ""
	Audio.play_sfx(21)
	queue_redraw()


func _update_hover(position: Vector2) -> void:
	if _configs_open:
		var config_key := _config_key_at(position)
		var config_hover := ("configs:" + config_key) if not config_key.is_empty() else ""
		if config_hover != _hover_key:
			_hover_key = config_hover
			if not config_hover.is_empty():
				Audio.play_sfx(3)
		return
	var key := ""
	var chip_key := _chip_at(position)
	if CONFIG_BUTTON_RECT.has_point(position):
		key = "configs"
	elif _responsive.current.launch_rect.has_point(position):
		key = "launch"
	elif _responsive.current.ship_upgrade_rect.has_point(position):
		key = "ship_upgrade"
	elif not chip_key.is_empty():
		key = chip_key
	elif _responsive.current.map_rect.has_point(position):
		key = "map"
	elif _responsive.current.shop_rect.has_point(position):
		key = "shop"
	elif _responsive.current.settings_rect.has_point(position):
		key = "settings"
	elif lab_visible() and _responsive.current.lab_rect.has_point(position):
		key = "craft"
	elif _responsive.current.farm_rect.has_point(position):
		key = "farm"
	elif _responsive.current.container_rect.has_point(position) and state != null and not state.containers.is_empty():
		key = "containers"
	elif _responsive.current.sell_rect.has_point(position) and _can_sell_selected():
		key = "sell"
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


# --- Styles et textes (HUD HD) ---------------------------------------------

func module_hp_text(module: ShipModule) -> String:
	## Valeur affichée dans la fiche : PV propres du module, sans bonus du
	## vaisseau (le niveau du vaisseau ne change que le châssis de base).
	if module == null or state == null:
		return ""
	return str(int(module.stat("HP", 0)))


func _move_pointer(position: Vector2) -> void:
	mouse_position = position
	if _configs_open:
		mouse_inside = false
		_focus_visible = false
		_update_hover(position)
		queue_redraw()
		return
	mouse_inside = point_in_grid(position) or Rect2(0, 0, 260, 380).has_point(position)
	_focus_visible = false
	_update_hover(position)
	if press_id.is_empty():
		queue_redraw()
		return
	if drag_id.is_empty() and position.distance_to(press_position) >= DRAG_THRESHOLD:
		drag_id = press_id
		drag_position = position
	elif not drag_id.is_empty():
		drag_position = position
	queue_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	if _configs_open:
		var config_press := _configs_press
		_configs_press = ""
		if not config_press.is_empty() and _config_key_at(position) == config_press:
			_config_action(config_press)
		queue_redraw()
		return
	if _configs_down:
		var toggle_configs := CONFIG_BUTTON_RECT.has_point(position)
		_configs_down = false
		if toggle_configs:
			_toggle_configs()
		queue_redraw()
		return
	if _launch_down:
		var launch := _responsive.current.launch_rect.has_point(position)
		_launch_down = false
		if launch:
			Audio.play_sfx(42)
			launch_requested.emit()
		queue_redraw()
		return
	if not _chip_down.is_empty():
		var chip := _chip_down
		_chip_down = ""
		if chip == _chip_at(position):
			_pinned_tip_key = "" if _pinned_tip_key == chip else chip
			Audio.play_sfx(2)
		queue_redraw()
		return
	if _ship_upgrade_down:
		var upgrade := _responsive.current.ship_upgrade_rect.has_point(position)
		_ship_upgrade_down = false
		if upgrade:
			_upgrade_ship()
		queue_redraw()
		return
	if _map_down:
		var open_map := _responsive.current.map_rect.has_point(position)
		_map_down = false
		if open_map:
			Audio.play_sfx(2)
			map_requested.emit()
		queue_redraw()
		return
	if _shop_down:
		var open_shop := _responsive.current.shop_rect.has_point(position)
		_shop_down = false
		if open_shop:
			Audio.play_sfx(2)
			shop_requested.emit()
		queue_redraw()
		return
	if _settings_down:
		var open_settings := _responsive.current.settings_rect.has_point(position)
		_settings_down = false
		if open_settings:
			Audio.play_sfx(2)
			settings_requested.emit()
		queue_redraw()
		return
	if _lab_down:
		var open_craft := _responsive.current.lab_rect.has_point(position) and lab_visible()
		_lab_down = false
		if open_craft:
			Audio.play_sfx(2)
			craft_requested.emit()
		queue_redraw()
		return
	if _farm_down:
		var open_farm := _responsive.current.farm_rect.has_point(position)
		_farm_down = false
		if open_farm:
			Audio.play_sfx(2)
			farm_requested.emit()
		queue_redraw()
		return
	if _container_down:
		var open := _responsive.current.container_rect.has_point(position)
		_container_down = false
		if open:
			_request_container_open()
		queue_redraw()
		return
	if _sell_down:
		var sell := _responsive.current.sell_rect.has_point(position)
		_sell_down = false
		if sell:
			_sell_selected()
		queue_redraw()
		return
	if not drag_id.is_empty() and _responsive.current.sell_rect.has_point(position):
		## Revente par glisser vers le panneau VENDRE, comme le cadre `trash`
		## de l'original. La description et le montant sont visibles pendant
		## tout le geste ; un module vital ou premium est refusé ici aussi.
		var quote := state.sell_preview(drag_id) if state != null else {}
		if bool(quote.get("ok", false)):
			var sell_id := drag_id
			drag_id = ""
			press_id = ""
			_sell_module(sell_id)
		else:
			selected_id = drag_id
			drag_id = ""
			press_id = ""
			_sell_down = false
			_status_message = _localized_reason(quote, "UI_HANGAR_SELL_IMPOSSIBLE")
			_status_error = true
			_status_timer = 2.5
			Audio.play_sfx(15)
			queue_redraw()
		return
	if drag_id.is_empty():
		press_id = ""
		queue_redraw()
		return
	var module := state.get_module(drag_id) if state != null else null
	if module == null:
		_cancel_drag()
		return
	var result: Dictionary
	var target := Vector2i(-1, -1)
	var from_location := module.location
	var from_cell := module.cell
	if point_in_grid(position):
		target = cell_at(position)
		var occupant := state.find_ship_module_at(target)
		if occupant != null and occupant.id != module.id:
			result = state.swap_modules(module.id, occupant.id)
		elif module.location == "store":
			result = state.place_from_store(module.id, target, module.rotation)
		else:
			result = state.move_module(module.id, target, module.rotation)
	else:
		if module.location == "ship":
			result = state.remove_to_store(module.id)
		else:
			result = {"ok": true, "ignored": true}
	if bool(result.get("ok", false)):
		if not bool(result.get("ignored", false)):
			_status_message = _localized_message(str(result.get("message", "")))
			_status_error = false
			_status_timer = 2.5
			Audio.play_sfx(19)
			if from_location == "store":
				_start_action_fx("install", target)
				HAPTICS.pulse(state.touch_haptics_enabled, "light")
			elif not point_in_grid(position):
				_start_action_fx("remove", from_cell)
			else:
				_start_action_fx("move", target)
			state_changed.emit()
	else:
		Audio.play_sfx(20)
		_flash_result(module, _localized_reason(result, "UI_HANGAR_PLACEMENT_IMPOSSIBLE"), target)
	selected_id = module.id
	drag_id = ""
	press_id = ""
	queue_redraw()


func _request_container_open() -> void:
	## Le bouton CONTENEURS passe par le popup modal quand l'écran l'écoute ;
	## sans écoute (overlay seul, tests), il garde l'ouverture directe.
	if state == null or state.containers.is_empty():
		return
	if containers_requested.get_connections().is_empty():
		_open_container()
	else:
		containers_requested.emit()


func _open_container() -> void:
	if state == null:
		return
	var lab_before := lab_visible()
	var result := state.open_container()
	var opened := bool(result.get("ok", false))
	_status_error = not opened
	_status_timer = 2.5
	if not opened:
		_status_message = _localized_reason(result, "UI_HANGAR_OPEN_IMPOSSIBLE")
	elif lab_visible() and not lab_before:
		# Le bouton atelier vient d'apparaître : `announce_lab_unlock` est alors
		# le seul à écrire le message (et à armer le cadre animé).
		announce_lab_unlock()
	else:
		var kind := str(result.get("kind", ""))
		match kind:
			"module":
				_status_message = _t("UI_HANGAR_CONTAINER_MODULE") % [
					int(result.get("type", 0)), int(result.get("level", 1))]
			"port":
				_status_message = _t("UI_HANGAR_CONTAINER_PORT") % int(result.get("portSize", 0))
			"engineer":
				_status_message = _t("UI_HANGAR_CONTAINER_ENGINEER") % int(result.get("engineers", 0))
			_:
				_status_message = _t("UI_HANGAR_CONTAINER_OPENED") % kind
	if opened:
		state_changed.emit()
	queue_redraw()


func _cancel_drag() -> void:
	press_id = ""
	drag_id = ""
	_key_move_id = ""
	_configs_down = false
	_configs_press = ""
	_launch_down = false
	_map_down = false
	_shop_down = false
	_settings_down = false
	_lab_down = false
	_ship_upgrade_down = false
	_sell_down = false
	_farm_down = false
	_container_down = false
	_chip_down = ""
	_pinned_tip_key = ""
	queue_redraw()


func _can_sell_selected() -> bool:
	if state == null or selected_id.is_empty():
		return false
	return bool(state.sell_preview(selected_id).get("ok", false))


func _sell_selected() -> void:
	_sell_module(selected_id)


func _upgrade_ship() -> void:
	if state == null:
		return
	var result := state.upgrade_ship()
	var ok := bool(result.get("ok", false))
	_status_error = not ok
	_status_timer = 3.5
	if ok:
		var cost := int(result.get("cost", 0))
		_status_message = _t("UI_HANGAR_UPGRADE_DONE") % [
			int(result.get("level", state.ship_level)), cost]
		Audio.play_sfx(18)
		HAPTICS.pulse(state.touch_haptics_enabled, "light")
		_upgrade_fx_timer = UPGRADE_FX_DURATION
		state_changed.emit()
	else:
		_status_message = _localized_reason(result, "UI_HANGAR_UPGRADE_IMPOSSIBLE")
		Audio.play_sfx(15)
	queue_redraw()


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var module := state.get_module(module_id)
	if module == null:
		return
	var sold_cell := module.cell
	var sold_on_ship := module.location == "ship"
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		_status_message = _t("UI_HANGAR_SOLD") % int(result.get("refund", 0))
		_status_error = false
		if sold_on_ship:
			_start_action_fx("sell", sold_cell)
		_status_timer = 2.5
		Audio.play_sfx(18)
		selected_id = ""
		drag_id = ""
		press_id = ""
		_sell_down = false
		state_changed.emit()
	else:
		## Le module reste en place : on le garde sélectionné pour que sa
		## description et le motif du refus restent lisibles.
		selected_id = module_id
		drag_id = ""
		press_id = ""
		_sell_down = false
		_status_message = _localized_reason(result, "UI_HANGAR_SELL_IMPOSSIBLE")
		_status_error = true
		_status_timer = 2.5
		Audio.play_sfx(15)
	queue_redraw()


func _remove_selected() -> void:
	if state == null or selected_id.is_empty():
		return
	var module := state.get_module(selected_id)
	if module == null:
		return
	if module.location != "ship":
		_status_message = _t("UI_HANGAR_ALREADY_IN_STOCK")
		_status_error = true
		_status_timer = 2.5
		queue_redraw()
		return
	var removed_cell := module.cell
	var result := state.remove_to_store(selected_id)
	if bool(result.get("ok", false)):
		_status_message = _localized_message(str(result.get("message", _t("UI_HANGAR_REMOVED"))))
		if _status_message.is_empty():
			_status_message = _t("UI_HANGAR_REMOVED")
		_status_error = false
		_status_timer = 2.5
		_start_action_fx("remove", removed_cell)
		state_changed.emit()
	else:
		_flash_result(module, _localized_reason(result, "UI_HANGAR_REMOVE_IMPOSSIBLE"))
	queue_redraw()


func _flash_result(module: ShipModule, reason: String, target: Vector2i = Vector2i(-1, -1)) -> void:
	_status_message = reason
	_status_error = true
	_status_timer = 4.0
	_flash_cells.clear()
	var cell := target if state != null and state.grid.in_bounds(target) else module.cell
	_flash_cells.append(cell)
	_flash_timer = 1.1
	queue_redraw()


func _module_at(point: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_distance := 34.0 * _cell_scale()
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		var distance := point.distance_to(cell_center(module.cell))
		if distance < best_distance:
			best_distance = distance
			best_id = module.id
	## Le stock garde sa taille de base : son rayon de clic ne suit pas
	## l'agrandissement de la grille du vaisseau.
	var store := _visible_store_modules()
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var distance := point.distance_to(_store_position(index, store.size()))
		if distance < 34.0 and distance < best_distance:
			best_distance = distance
			best_id = module.id
	return best_id


func _visible_store_modules() -> Array:
	var result: Array = []
	if state == null:
		return result
	for module in state.get_store_modules():
		if module.id != drag_id:
			result.append(module)
	return result


func _store_bottom() -> float:
	if state != null and not state.containers.is_empty():
		return _responsive.current.container_rect.position.y - STORE_ART_MAX_HALF - STORE_CONTAINER_GAP
	return _responsive.current.store_bottom_y


func _store_spacing(count: int) -> float:
	var rows := maxi(1, int(ceil(float(count) / float(STORE_COLUMNS))))
	if rows <= 1:
		return 50.0
	return minf(50.0, (_store_bottom() - _responsive.current.store_top_y) / float(rows - 1))


func store_art_scale(count: int) -> float:
	## Échelle réelle du dessin : 72 % au plus, réduite pour garder un espace
	## entre les rangées quand le stock en contient beaucoup (24 modules et
	## plus). Utilisée par le dessin, les surlignages et les tests.
	var vertical := (_store_spacing(count) - STORE_ROW_GAP) / (STORE_ART_HALF * 2.0)
	return clampf(minf(STORE_ART_SCALE, vertical), STORE_MIN_ART_SCALE, STORE_ART_SCALE)


func store_frame_scale(count: int) -> float:
	## Cadre de sélection : un peu plus grand que l'art, mais jamais au point de
	## mordre la rangée voisine quand le stock est très dense.
	var by_gap := (_store_spacing(count) - 2.0) / 54.0
	return clampf(minf(1.0, minf(store_art_scale(count) + 0.2, by_gap)), 0.1, 1.0)


func _store_position(index: int, count: int) -> Vector2:
	# Acceptor.realignAll() pour `defaultAcceptor` : pas de 50 px, 3 colonnes
	# centrées dans le panneau. L'art réduit laisse 16 px de marge de chaque
	# côté ; les rangées se resserrent pour rester au-dessus du bouton des
	# conteneurs quand il est visible.
	var spacing_y := _store_spacing(count)
	var column := index % STORE_COLUMNS
	var row := index / STORE_COLUMNS
	return Vector2(_responsive.current.store_hud_rect.position.x + STORE_GRID_LEFT + column * 50,
		_responsive.current.store_top_y + row * spacing_y)


func store_level_badge_scale(count: int) -> float:
	## La pastille suit la réduction de l'art : pleine taille jusqu'à 18 modules
	## (art à 72 %), puis réduite avec les rangées, sans descendre sous le
	## plancher de lisibilité.
	return clampf(store_art_scale(count) / STORE_ART_SCALE, STORE_LEVEL_BADGE_MIN_SCALE, 1.0)


func store_level_badge_font_size(count: int) -> int:
	## Taille du chiffre : 9 px en stock normal, plancher en stock dense.
	return maxi(STORE_LEVEL_BADGE_MIN_FONT_SIZE,
		roundi(STORE_LEVEL_BADGE_FONT_SIZE * store_level_badge_scale(count)))


func store_level_badge_rect(center: Vector2, count: int, text: String) -> Rect2:
	## Coin bas droit de l'art réduit (`center + demi-taille`) : la pastille
	## reste dans la case du module. Le texte est mesuré pour élargir la
	## pastille vers la gauche quand deux chiffres ne tiennent pas (niveaux 10+).
	var half := STORE_ART_HALF * store_art_scale(count)
	var size := STORE_LEVEL_BADGE_SIZE * store_level_badge_scale(count)
	var text_width := HangarAssets.font().get_string_size(text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, store_level_badge_font_size(count)).x
	size.x = maxf(size.x, text_width + 5.0)
	var right := center + Vector2(half, half)
	return Rect2(right - size, size)


func _mouse_entered() -> void:
	mouse_inside = true


func _mouse_exited() -> void:
	mouse_inside = false
	if not _focus_visible:
		_hover_key = ""
	if drag_id.is_empty():
		queue_redraw()


func _on_language_changed(_language: String) -> void:
	queue_redraw()


# --- Focus clavier, manette et déplacement au clavier -----------------------

func _focus_keys() -> Array:
	if state == null:
		return []
	var keys: Array = [
		"ship_upgrade", "fuel", "capacity", "modules", "ship_level", "crystals",
		"farm", "launch", "map", "shop", "settings",
	]
	if lab_visible():
		keys.append("craft")
	if not state.containers.is_empty():
		keys.append("containers")
	if selected_module() != null:
		keys.append("sell")
	for module in state.get_ship_modules():
		keys.append("module:" + module.id)
	for module in _visible_store_modules():
		keys.append("module:" + module.id)
	return keys


func _default_focus_key() -> String:
	if state == null:
		return ""
	if selected_module() != null:
		return "module:" + selected_id
	return "ship_upgrade"


func _focus_module_rect(module_id: String) -> Rect2:
	if state == null:
		return Rect2()
	var module := state.get_module(module_id)
	if module == null:
		return Rect2()
	var center := Vector2.ZERO
	var half := 26.0
	if module.location == "ship":
		center = cell_center(module.cell)
		half = 26.0 * _cell_scale()
	else:
		var store := _visible_store_modules()
		var index := -1
		for i in range(store.size()):
			if (store[i] as ShipModule).id == module_id:
				index = i
				break
		if index < 0:
			return Rect2()
		center = _store_position(index, store.size())
		half = 26.0 * store_frame_scale(store.size())
	return Rect2(center - Vector2(half, half), Vector2(half * 2.0, half * 2.0))


func _focus_rect(key: String) -> Rect2:
	if key.begins_with("module:"):
		return _focus_module_rect(key.substr(7))
	return _hover_rect(key)


func _focus_center(key: String) -> Vector2:
	var rect := _focus_rect(key)
	if rect.size.x > 0.0 and rect.size.y > 0.0:
		return rect.get_center()
	if state != null and key.begins_with("module:"):
		var module := state.get_module(key.substr(7))
		if module != null and module.location == "ship":
			return cell_center(module.cell)
	return Vector2.ZERO


func _sync_focus_hover() -> void:
	## Le focus clavier/manette est montré par l'anneau, pas par l'infobulle du
	## survol : aucune infobulle ne s'ouvre toute seule à l'ouverture du hangar.
	_hover_key = ""


func _on_focus_entered() -> void:
	if time_frozen or state == null or _focus_visible:
		return
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if _focus_key.is_empty() or not keys.has(_focus_key):
		_focus_key = _default_focus_key()
	_focus_visible = true
	_sync_focus_hover()
	queue_redraw()


func _ensure_focus_visible() -> void:
	if state == null:
		return
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if _focus_key.is_empty() or not keys.has(_focus_key):
		_focus_key = _default_focus_key()
	_focus_visible = true
	_sync_focus_hover()


func _set_focus_key(key: String) -> void:
	if key.is_empty():
		return
	_focus_key = key
	_focus_visible = true
	if key.begins_with("module:"):
		var module_id := key.substr(7)
		if state != null and state.get_module(module_id) != null:
			selected_id = module_id
			_status_message = ""
			_status_timer = 0.0
			_hover_key = ""
			Audio.play_sfx(3)
			queue_redraw()
		return
	_hover_key = ""
	Audio.play_sfx(3)
	queue_redraw()


func _move_focus(direction: Vector2, cycle_step: int = 0) -> void:
	if state == null or not _key_move_id.is_empty():
		return
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if cycle_step != 0:
		var index := keys.find(_focus_key)
		if index < 0:
			index = 0 if cycle_step > 0 else keys.size() - 1
		else:
			index = posmod(index + cycle_step, keys.size())
		_set_focus_key(str(keys[index]))
		return
	if not _focus_visible or not keys.has(_focus_key):
		_ensure_focus_visible()
		return
	var origin := _focus_center(_focus_key)
	var best_key := ""
	var best_score := INF
	for value in keys:
		var key := str(value)
		if key == _focus_key:
			continue
		var delta := _focus_center(key) - origin
		var primary := delta.x * direction.x + delta.y * direction.y
		if primary <= 4.0:
			continue
		var perpendicular := absf(delta.x * direction.y - delta.y * direction.x)
		var score := primary + perpendicular * 2.2
		if score < best_score:
			best_score = score
			best_key = key
	if not best_key.is_empty():
		_set_focus_key(best_key)


func _activate_focus() -> void:
	if state == null and not (_focus_key in ["map", "shop", "settings", "farm"]):
		return
	if _focus_key.begins_with("module:"):
		var module_id := _focus_key.substr(7)
		if state != null and state.get_module(module_id) != null:
			selected_id = module_id
			_start_key_move(module_id)
		return
	match _focus_key:
		"ship_upgrade":
			_upgrade_ship()
		"launch":
			Audio.play_sfx(42)
			launch_requested.emit()
		"map":
			Audio.play_sfx(2)
			map_requested.emit()
		"shop":
			Audio.play_sfx(2)
			shop_requested.emit()
		"settings":
			Audio.play_sfx(2)
			settings_requested.emit()
		"craft":
			if lab_visible():
				Audio.play_sfx(2)
				craft_requested.emit()
		"farm":
			Audio.play_sfx(2)
			farm_requested.emit()
		"containers":
			_request_container_open()
		"sell":
			if selected_module() != null:
				_sell_selected()
		"fuel", "capacity", "modules", "ship_level", "crystals":
			_pinned_tip_key = "" if _pinned_tip_key == _focus_key else _focus_key
			Audio.play_sfx(2)
	queue_redraw()


func _first_valid_cell(module: ShipModule) -> Vector2i:
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			if _can_preview(module, cell):
				return cell
	if state != null and state.grid.in_bounds(module.cell):
		return module.cell
	return Vector2i.ZERO


func _start_key_move(module_id: String) -> void:
	if state == null:
		return
	var module := state.get_module(module_id)
	if module == null:
		return
	selected_id = module_id
	_key_move_id = module_id
	drag_id = module_id
	press_id = ""
	if module.location == "ship":
		_key_cell = module.cell
	else:
		_key_cell = _first_valid_cell(module)
	drag_position = cell_center(_key_cell)
	_focus_visible = false
	_hover_key = ""
	_status_message = ""
	_status_timer = 0.0
	Audio.play_sfx(21)
	queue_redraw()


func _move_key_cell(step: Vector2i) -> void:
	if _key_move_id.is_empty():
		return
	var target := _key_cell + step
	target.x = clampi(target.x, 0, ShipGrid.WIDTH - 1)
	target.y = clampi(target.y, 0, ShipGrid.HEIGHT - 1)
	_key_cell = target
	drag_position = cell_center(_key_cell)
	queue_redraw()


func _confirm_key_move() -> void:
	if state == null or _key_move_id.is_empty():
		return
	var module := state.get_module(_key_move_id)
	if module == null:
		_cancel_key_move()
		return
	var target := _key_cell
	var result: Dictionary
	var from_location := module.location
	var occupant := state.find_ship_module_at(target)
	if occupant != null and occupant.id != module.id:
		result = state.swap_modules(module.id, occupant.id)
	elif module.location == "store":
		result = state.place_from_store(module.id, target, module.rotation)
	else:
		result = state.move_module(module.id, target, module.rotation)
	if bool(result.get("ok", false)):
		_status_message = _localized_message(str(result.get("message", "")))
		if _status_message.is_empty() and module.location == "store":
			_status_message = _t("UI_HANGAR_INSTALLED")
		_status_error = false
		_status_timer = 2.5
		Audio.play_sfx(19)
		_start_action_fx("install" if from_location == "store" else "move", target)
		if from_location == "store":
			HAPTICS.pulse(state.touch_haptics_enabled, "light")
		selected_id = module.id
		drag_id = ""
		_key_move_id = ""
		_focus_key = "module:" + module.id
		_focus_visible = true
		_hover_key = ""
		state_changed.emit()
		queue_redraw()
	else:
		Audio.play_sfx(20)
		_flash_result(module, _localized_reason(result, "UI_HANGAR_PLACEMENT_IMPOSSIBLE"), target)
		queue_redraw()


func _cancel_key_move() -> void:
	if _key_move_id.is_empty():
		return
	var module_id := _key_move_id
	_key_move_id = ""
	drag_id = ""
	press_id = ""
	if state != null and state.get_module(module_id) != null:
		selected_id = module_id
		_focus_key = "module:" + module_id
	else:
		_focus_key = _default_focus_key()
	_focus_visible = true
	_sync_focus_hover()
	queue_redraw()


func _toggle_configs() -> void:
	if state == null:
		return
	if _configs_open:
		_close_configs()
		return
	_configs_open = true
	_configs_down = false
	_configs_press = ""
	_configs_status = ""
	_configs_status_error = false
	_pinned_tip_key = ""
	drag_id = ""
	press_id = ""
	Audio.play_sfx(2)
	queue_redraw()


func _close_configs() -> void:
	_configs_open = false
	_configs_down = false
	_configs_press = ""
	_configs_status = ""
	_configs_status_error = false
	if _hover_key.begins_with("configs"):
		_hover_key = ""
	queue_redraw()


func _config_action(key: String) -> void:
	if state == null:
		return
	if key == "close":
		_close_configs()
		return
	var parts := key.split(":")
	if parts.size() != 2:
		return
	var action := parts[0]
	var slot := int(parts[1])
	if action == "save":
		_config_save(slot)
	elif action == "load":
		_config_load(slot)
	elif action == "a":
		_config_select_compare(slot, 0)
	elif action == "b":
		_config_select_compare(slot, 1)


func _config_display_name(slot: int) -> String:
	var stored := SHIP_CONFIGS.stored_name(state, slot) if state != null else ""
	return stored if not stored.is_empty() else _t("UI_CONFIG_DEFAULT_NAME") % (slot + 1)


func _config_save(slot: int) -> void:
	if state == null:
		return
	# Un nom vide reste vide dans la sauvegarde : le nom par défaut est résolu
	# à l'affichage dans la langue active.
	var config_name := SHIP_CONFIGS.stored_name(state, slot)
	var result := SHIP_CONFIGS.save_slot(state, slot, config_name)
	if bool(result.get("ok", false)):
		_configs_status = _t("UI_CONFIG_SAVED") % (slot + 1)
		_configs_status_error = false
		state_changed.emit()
		Audio.play_sfx(19)
	else:
		_configs_status = _t("UI_CONFIG_ERR_INVALID")
		_configs_status_error = true
		Audio.play_sfx(20)
	queue_redraw()


func _config_load(slot: int) -> void:
	if state == null:
		return
	if SHIP_CONFIGS.is_empty_slot(state, slot):
		_configs_status = _t("UI_CONFIG_ERR_EMPTY")
		_configs_status_error = true
		Audio.play_sfx(20)
		queue_redraw()
		return
	var result := SHIP_CONFIGS.apply_slot(state, slot)
	if bool(result.get("ok", false)):
		_configs_status = _t("UI_CONFIG_LOADED") % (slot + 1)
		_configs_status_error = false
		selected_id = ""
		drag_id = ""
		press_id = ""
		_status_message = ""
		_status_timer = 0.0
		_pinned_tip_key = ""
		state_changed.emit()
		Audio.play_sfx(19)
	else:
		var code := str(result.get("code", ""))
		if code == "empty_slot":
			_configs_status = _t("UI_CONFIG_ERR_EMPTY")
		elif code == "missing_module":
			_configs_status = _t("UI_CONFIG_ERR_MISSING")
		else:
			_configs_status = _t("UI_CONFIG_ERR_INVALID")
		_configs_status_error = true
		Audio.play_sfx(20)
	queue_redraw()


func _config_select_compare(slot: int, side: int) -> void:
	if state == null or slot < 0 or slot >= SHIP_CONFIGS.SLOT_COUNT:
		return
	if side == 0:
		if _configs_compare_b == slot:
			_configs_compare_b = _configs_compare_a
		_configs_compare_a = slot
	else:
		if _configs_compare_a == slot:
			_configs_compare_a = _configs_compare_b
		_configs_compare_b = slot
	Audio.play_sfx(2)
	queue_redraw()


func _handle_back_input() -> void:
	if _configs_open:
		_close_configs()
		return
	if not _key_move_id.is_empty():
		_cancel_key_move()
		return
	var had_press := _launch_down or _map_down or _shop_down or _settings_down \
		or _lab_down or _ship_upgrade_down or _sell_down or _farm_down \
		or _container_down or not _chip_down.is_empty() or not _pinned_tip_key.is_empty() \
		or not drag_id.is_empty()
	if had_press:
		_cancel_drag()
		if _focus_key.is_empty() or not _focus_keys().has(_focus_key):
			_focus_key = _default_focus_key()
		_focus_visible = true
		_sync_focus_hover()
		queue_redraw()
		return
	if not selected_id.is_empty():
		selected_id = ""
		_status_message = ""
		_status_timer = 0.0
		_focus_key = ""
		_focus_visible = false
		_hover_key = ""
		queue_redraw()
		return
	_focus_visible = false
	_hover_key = ""
	queue_redraw()


func _handle_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	if _configs_open:
		if not event.echo and event.keycode == KEY_ESCAPE:
			_close_configs()
		return true
	if event.echo:
		if _key_move_id.is_empty():
			return false
		match event.keycode:
			KEY_LEFT:
				_move_key_cell(Vector2i(-1, 0))
				return true
			KEY_RIGHT:
				_move_key_cell(Vector2i(1, 0))
				return true
			KEY_UP:
				_move_key_cell(Vector2i(0, -1))
				return true
			KEY_DOWN:
				_move_key_cell(Vector2i(0, 1))
				return true
		return false
	if not _key_move_id.is_empty():
		match event.keycode:
			KEY_LEFT:
				_move_key_cell(Vector2i(-1, 0))
			KEY_RIGHT:
				_move_key_cell(Vector2i(1, 0))
			KEY_UP:
				_move_key_cell(Vector2i(0, -1))
			KEY_DOWN:
				_move_key_cell(Vector2i(0, 1))
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm_key_move()
			KEY_ESCAPE:
				_cancel_key_move()
			_:
				return false
		return true
	match event.keycode:
		KEY_LEFT:
			_move_focus(Vector2.LEFT)
			return true
		KEY_RIGHT:
			_move_focus(Vector2.RIGHT)
			return true
		KEY_UP:
			_move_focus(Vector2.UP)
			return true
		KEY_DOWN:
			_move_focus(Vector2.DOWN)
			return true
		KEY_TAB:
			_move_focus(Vector2.ZERO, -1 if event.shift_pressed else 1)
			return true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_ensure_focus_visible()
			_activate_focus()
			return true
		KEY_ESCAPE:
			_handle_back_input()
			return true
		KEY_DELETE, KEY_BACKSPACE:
			_remove_selected()
			return true
	return false


func _joy_direction(direction: Vector2) -> void:
	if not _key_move_id.is_empty():
		if direction == Vector2.LEFT:
			_move_key_cell(Vector2i(-1, 0))
		elif direction == Vector2.RIGHT:
			_move_key_cell(Vector2i(1, 0))
		elif direction == Vector2.UP:
			_move_key_cell(Vector2i(0, -1))
		elif direction == Vector2.DOWN:
			_move_key_cell(Vector2i(0, 1))
		return
	if not _focus_visible:
		_ensure_focus_visible()
	_move_focus(direction)


func _handle_joy_button(event: InputEventJoypadButton) -> bool:
	if _configs_open:
		if event.pressed and event.button_index == JOY_BUTTON_B:
			_close_configs()
		return true
	if not event.pressed:
		return false
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT:
			_joy_direction(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			_joy_direction(Vector2.RIGHT)
		JOY_BUTTON_DPAD_UP:
			_joy_direction(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN:
			_joy_direction(Vector2.DOWN)
		JOY_BUTTON_A:
			if not _key_move_id.is_empty():
				_confirm_key_move()
			else:
				_ensure_focus_visible()
				_activate_focus()
		JOY_BUTTON_B:
			_handle_back_input()
		JOY_BUTTON_X, JOY_BUTTON_Y:
			if _key_move_id.is_empty():
				_remove_selected()
		_:
			return false
	return true


func _handle_joy_motion(event: InputEventJoypadMotion) -> bool:
	if _configs_open:
		return true
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return false
	var value := event.axis_value
	if absf(value) < 0.35:
		_joy_axis_latch = false
		return false
	if absf(value) < 0.65 or _joy_axis_latch:
		return true
	_joy_axis_latch = true
	var direction := Vector2.ZERO
	if event.axis == JOY_AXIS_LEFT_X:
		direction = Vector2(signf(value), 0.0)
	else:
		direction = Vector2(0.0, signf(value))
	_joy_direction(direction)
	return true


func _draw_focus_ring() -> void:
	if not _focus_visible or time_frozen or state == null or not _key_move_id.is_empty():
		return
	if _focus_key.is_empty():
		return
	var rect := _focus_rect(_focus_key)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var canvas = _paint_canvas()
	canvas.draw_rect(rect.grow(4.0), Color(1.0, 0.92, 0.45, 0.95), false, 2.0, true)
	canvas.draw_rect(rect.grow(1.0), Color(1.0, 0.92, 0.45, 0.38), false, 1.0, true)
