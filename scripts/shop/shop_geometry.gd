extends RefCounted
## Géométrie de la boutique : les nombres, rien que les nombres.
##
## Deux provenances :
##   - `Data/ui/shop.json`, lu par `ui_geometry.gd` (les Rect2 et Vector2 de la
##     scène d'origine). Exposés en FONCTIONS statiques, pas en static var, parce
##     que `progress_tests.gd` lit cette géométrie et qu'un static var
##     initialisé par appel n'a pas de type résolvable statiquement
##     (voir docs/UI-SCREEN-PATTERN.md, piège n°1) ;
##   - les constantes de ShopItem.as qui ne sont pas une position : pas de
##     colonnes, hauteurs de cartes, couleurs de secours.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK, donc
## introuvable au chargement. Les utilisateurs font `const GEOMETRY := preload(...)`.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

# --- Rectangles et tailles lus dans Data/ui/shop.json ------------------------

static func close_rect() -> Rect2:
	return UIGeometry.rect("shop", "CLOSE_RECT")


static func shop_view_rect() -> Rect2:
	return UIGeometry.rect("shop", "SHOP_VIEW_RECT")


static func previous_rect() -> Rect2:
	return UIGeometry.rect("shop", "PREVIOUS_RECT")


static func next_rect() -> Rect2:
	return UIGeometry.rect("shop", "NEXT_RECT")


static func scroll_track_rect() -> Rect2:
	return UIGeometry.rect("shop", "SCROLL_TRACK_RECT")


static func inventory_rect() -> Rect2:
	return UIGeometry.rect("shop", "INVENTORY_RECT")


static func inventory_prev_rect() -> Rect2:
	return UIGeometry.rect("shop", "INVENTORY_PREV_RECT")


static func inventory_next_rect() -> Rect2:
	return UIGeometry.rect("shop", "INVENTORY_NEXT_RECT")


static func trash_rect() -> Rect2:
	return UIGeometry.rect("shop", "TRASH_RECT")


static func card_size() -> Vector2:
	return UIGeometry.vector("shop", "CARD_SIZE")


# --- Grille des cartes (ShopItem.as) ----------------------------------------

const GRID_LEFT := 269.0
const COLUMN_STEP := 95.0
const COLUMNS := 5
const TILE_HEIGHT := 56.0
## Aperçu du module dans la vignette : centré sous la pastille de niveau et
## au-dessus du nom, assez petit pour que canons et têtes de laser tiennent.
const CARD_ART_CENTER_Y := 31.0
const CARD_ART_SCALE := 0.62
const PRICE_TOP := 56.0
const PRICE_HEIGHT := 15.0
const BUY_TOP := 73.0
const BUY_HEIGHT := 24.0
const ROW_PITCH := 104.0
const GROUP_HEADER_HEIGHT := 22.0
const GROUP_GAP := 8.0

## Un pas de glissement tactile = un cran de rangée.
const TOUCH_SCROLL_STEP := 40.0


# --- Inventaire (`defaultAcceptor` du décor) --------------------------------

const INVENTORY_COLUMNS := 4
const INVENTORY_VISIBLE_ROWS := 5
## Le panneau visible du décor s'arrête vers x = 180 : quatre colonnes de
## 40 px à partir de x = 8 tiennent dans la coque, contrairement à des cases
## de 48 px qui débordaient sur la bordure métallique.
const INVENTORY_SLOT := 40.0
const INVENTORY_CELL_STEP := 44.0
const INVENTORY_GRID_LEFT := 8.0
const INVENTORY_GRID_TOP := 54.0

const DRAG_THRESHOLD := 7.0

## Compteur de cristaux du décor : panneau en haut à droite, à droite de
## l'icône cristal. Le fond vient de la scène ; le skin écrit le solde aligné
## à droite dans cette largeur.
const CRYSTAL_COUNTER_TEXT_POSITION := Vector2(735, 28)
const CRYSTAL_COUNTER_TEXT_WIDTH := 62.0

# --- Couleurs de dessin -----------------------------------------------------

const COLOR_TITLE := Color(0.86, 0.93, 0.97, 1.0)
const COLOR_MUTED := Color(0.5, 0.65, 0.72, 0.9)
const COLOR_ACCENT := Color(0.29, 0.89, 0.77, 1.0)
const COLOR_GOLD := Color(1.0, 0.85, 0.54, 1.0)
const COLOR_DANGER := Color(1.0, 0.45, 0.38, 1.0)
const COLOR_CARD := Color(0.043, 0.078, 0.114, 0.94)
const COLOR_TILE := Color(0.055, 0.1, 0.14, 0.97)
const COLOR_BORDER := Color(0.13, 0.25, 0.3, 0.9)

# --- Panneau d'information du module ---------------------------------------

## Remplace l'ancien HUD portrait + description (`descFrame` masqué dans la
## scène de base). Il s'arrête à x = 420 pour laisser intact le panneau
## VENDRE qui commence à x = 421.
const MODULE_PANEL_RECT := Rect2(8, 380, 412, 98)
const MODULE_ART_RECT := Rect2(18, 390, 80, 80)
## Nœuds du décor de base masqués dans la boutique (jeu et aperçu éditeur) :
## `highlight` (copie statique du cadre de sélection) et `descFrame` (ancien
## HUD portrait + description).
const HIDDEN_BASE_NAMES := ["highlight", "descFrame"]