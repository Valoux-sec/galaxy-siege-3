@tool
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
