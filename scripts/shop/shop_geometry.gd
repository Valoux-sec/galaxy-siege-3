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
## Six rangées (24 cases) remplissent la hauteur du panneau au-dessus des
## flèches et de l'aide ; cinq rangées laissaient le bas de l'inventaire vide.
const INVENTORY_VISIBLE_ROWS := 6
## Le panneau visible du décor s'arrête vers x = 180 : quatre colonnes de
## 40 px à partir de x = 8 tiennent dans la coque, contrairement à des cases
## de 48 px qui débordaient sur la bordure métallique.
const INVENTORY_SLOT := 40.0
const INVENTORY_CELL_STEP := 44.0
const INVENTORY_GRID_LEFT := 8.0
const INVENTORY_GRID_TOP := 54.0

## HUD d'inventaire responsive des écrans larges (mobile 20:9) : un panneau
## rectangulaire cadré à `SAFE_MARGIN` des bords de la zone sûre (l'overlay
## Android est déjà replié hors encoche et coins), avec des cases agrandies
## jusqu'à 54 px selon la place disponible. En 820, le panneau du décor reste.
const SAFE_MARGIN := 12.0
## Largeur logique minimale pour le panneau cadré : en dessous, la rangée
## information + VENDRE ne tiendrait plus à côté sans se recouvrir.
const WIDE_LAYOUT_MIN_WIDTH := 968.0
const INVENTORY_PANEL_PADDING := 14.0
const INVENTORY_WIDE_GAP := 4.0
const INVENTORY_WIDE_SLOT_MAX := 54.0
const INVENTORY_ROW_GAP := 8.0
const INVENTORY_WIDE_GRID_TOP := 62.0
const INVENTORY_WIDE_TITLE_POS := Vector2(26, 30)
const INVENTORY_WIDE_HEADER_POS := Vector2(26, 48)
const INVENTORY_WIDE_LINE_Y := 54.0
const INVENTORY_WIDE_COUNT_WIDTH := 58.0

## HUD d'inventaire cadré compact pour mobile 16:9 ou grande encoche : même
## grille 4 × 6 de cases de 40 px, panneau au-dessus de la rangée basse avec
## 8 px de marge sur les quatre côtés (le panneau du décor est masqué).
const INVENTORY_COMPACT_RECT := Rect2(8, 8, 196, 360)
const INVENTORY_COMPACT_SLOT := 40.0
const INVENTORY_COMPACT_GRID_LEFT := 20.0
const INVENTORY_COMPACT_GRID_TOP := 54.0
const INVENTORY_COMPACT_PREV_RECT := Rect2(20, 318, 24, 22)
const INVENTORY_COMPACT_NEXT_RECT := Rect2(168, 318, 24, 22)
const INVENTORY_COMPACT_TITLE_POS := Vector2(20, 24)
const INVENTORY_COMPACT_HEADER_POS := Vector2(20, 40)
const INVENTORY_COMPACT_COUNT_POS := Vector2(142, 40)
const INVENTORY_COMPACT_COUNT_WIDTH := 50.0
const INVENTORY_COMPACT_LINE_Y := 46.0
const INVENTORY_COMPACT_HINT_POS := Vector2(20, 352)
const INVENTORY_COMPACT_HINT_WIDTH := 172.0

## Grille boutique élargie des écrans larges (mobile 20:9) : la vue et les
## cartes prennent la largeur de la rangée information + VENDRE. Les cartes
## passent de 62 à 74 px et la grille de 5 à 6 colonnes : le pas se resserre
## à 113,28 px (écart 39,28 px) pour montrer 18 cartes au lieu de 15 sans
## réduire les cartes ; la bande de 17 px à droite de la vue garde la piste
## de défilement (5 px d'écart, 4 px de piste, 8 px de marge).
const SHOP_WIDE_CARD_WIDTH := 74.0
const SHOP_WIDE_COLUMNS := 6
const SHOP_WIDE_TRACK_STRIP := 17.0
const SHOP_WIDE_TRACK_OFFSET := 12.0


static func is_wide_layout(stage_width: float) -> bool:
	return stage_width >= WIDE_LAYOUT_MIN_WIDTH


static func wide_inventory_slot(stage_width: float) -> float:
	## Case d'inventaire la plus grande qui laisse la rangée information +
	## VENDRE tenir à droite du panneau, entre ses 12 px de marge et la croix.
	if not is_wide_layout(stage_width):
		return INVENTORY_SLOT
	var extra := maxf(0.0, stage_width - App.STAGE_SIZE.x)
	var close_left := close_rect().position.x + extra
	var row_width := SELL_FRAME_LEFT + SELL_SHIFT + SELL_FRAME_WIDTH \
		- MODULE_PANEL_RECT.position.x
	var available := close_left - 2.0 * INVENTORY_ROW_GAP - row_width - SAFE_MARGIN
	var gaps := float(INVENTORY_COLUMNS - 1)
	var slot := floorf((available - 2.0 * INVENTORY_PANEL_PADDING
		- gaps * INVENTORY_WIDE_GAP) / float(INVENTORY_COLUMNS))
	return clampf(slot, INVENTORY_SLOT, INVENTORY_WIDE_SLOT_MAX)


static func wide_inventory_rect(stage_width: float) -> Rect2:
	## Rectangle cadré de l'inventaire mobile : largeur selon la case, hauteur
	## selon les rangées visibles, flèches et aide, avec 12 px de marge en haut
	## et à gauche.
	if not is_wide_layout(stage_width):
		return inventory_rect()
	var slot := wide_inventory_slot(stage_width)
	var gaps := float(INVENTORY_COLUMNS - 1)
	var width := float(INVENTORY_COLUMNS) * slot + gaps * INVENTORY_WIDE_GAP \
		+ 2.0 * INVENTORY_PANEL_PADDING
	var height := 128.0 + float(INVENTORY_VISIBLE_ROWS) * slot
	return Rect2(SAFE_MARGIN, SAFE_MARGIN, width, height)


static func wide_inventory_grid_origin(stage_width: float) -> Vector2:
	if not is_wide_layout(stage_width):
		return Vector2(INVENTORY_GRID_LEFT, INVENTORY_GRID_TOP)
	return Vector2(SAFE_MARGIN + INVENTORY_PANEL_PADDING, INVENTORY_WIDE_GRID_TOP)


static func wide_inventory_cell_step(stage_width: float) -> float:
	return wide_inventory_slot(stage_width) + INVENTORY_WIDE_GAP


static func wide_inventory_arrows(stage_width: float) -> Array:
	## Flèches précédente et suivante sous la grille, dans le panneau.
	if not is_wide_layout(stage_width):
		return []
	var rect := wide_inventory_rect(stage_width)
	var slot := wide_inventory_slot(stage_width)
	var rows := float(INVENTORY_VISIBLE_ROWS)
	var gaps := float(INVENTORY_VISIBLE_ROWS - 1)
	var y := INVENTORY_WIDE_GRID_TOP + rows * slot + gaps * INVENTORY_WIDE_GAP + 4.0
	return [Rect2(SAFE_MARGIN + INVENTORY_PANEL_PADDING, y, 28.0, 22.0),
		Rect2(rect.end.x - INVENTORY_PANEL_PADDING - 28.0, y, 28.0, 22.0)]


static func wide_inventory_hint_pos(stage_width: float) -> Vector2:
	if not is_wide_layout(stage_width):
		return Vector2(8.0, 346.0)
	var slot := wide_inventory_slot(stage_width)
	var rows := float(INVENTORY_VISIBLE_ROWS)
	var gaps := float(INVENTORY_VISIBLE_ROWS - 1)
	return Vector2(SAFE_MARGIN + INVENTORY_PANEL_PADDING,
		INVENTORY_WIDE_GRID_TOP + rows * slot + gaps * INVENTORY_WIDE_GAP + 40.0)


static func wide_inventory_hint_width(stage_width: float) -> float:
	if not is_wide_layout(stage_width):
		return 172.0
	return wide_inventory_rect(stage_width).size.x - 2.0 * INVENTORY_PANEL_PADDING


static func wide_inventory_count_pos(stage_width: float) -> Vector2:
	if not is_wide_layout(stage_width):
		return Vector2(96.0, 36.0)
	return Vector2(wide_inventory_rect(stage_width).end.x - INVENTORY_PANEL_PADDING
		- INVENTORY_WIDE_COUNT_WIDTH, 48.0)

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
## scène de base). Il s'arrête à x = 412 ; le panneau VENDRE est décalé de
## `SELL_SHIFT` pour laisser un écart net avec son cadre rouge.
const MODULE_PANEL_RECT := Rect2(8, 380, 404, 98)
const MODULE_ART_RECT := Rect2(18, 389, 80, 80)
## Cadre rouge du panneau VENDRE dans la scène de base : le nœud `trash`
## (x = 407) et son enfant `MSlice9` (x = 98, scaleX = 4,3) donnent un cadre
## de 240,8 px de large qui commence à x = 384,6.
const SELL_FRAME_LEFT := 384.6
const SELL_FRAME_WIDTH := 240.8
## Décalage du nœud `trash` du décor vers la droite : le cadre rouge commence
## à x = 384,6 et recouvrait le panneau d'information qui finit à x = 412.
## `TRASH_RECT` (Data/ui/shop.json et scenes/shop.tscn) vaut déjà 461, soit
## 421 + 40 : l'overlay n'a plus à appliquer ce décalage.
const SELL_SHIFT := 40.0
## Icône blanche du `trash` d'origine (animation 128) : masquée sans masquer
## son enfant `MSlice9` (cadre rouge, animation 129), remplacée par le HUD.
const TRASH_ICON_ANIMATION := 128
## Nœuds du décor de base masqués dans la boutique (jeu et aperçu éditeur) :
## `highlight` (copie statique du cadre de sélection), `descFrame` (ancien
## HUD portrait + description) et `restoreBtn` (bouton vert « restaurer les
## achats » de l'APK, sans achat intégré dans la reconstruction).
const HIDDEN_BASE_NAMES := ["highlight", "descFrame", "restoreBtn"]


static func bottom_offset(stage_width: float) -> float:
	## Centre la rangée panneau d'information + VENDRE entre le panneau
	## d'inventaire cadré et la croix. Nul sous le seuil large (820, 16:9).
	if not is_wide_layout(stage_width):
		return 0.0
	var extra := maxf(0.0, stage_width - App.STAGE_SIZE.x)
	var row_left := MODULE_PANEL_RECT.position.x
	var row_right := SELL_FRAME_LEFT + SELL_SHIFT + SELL_FRAME_WIDTH
	var row_width := row_right - row_left
	var available_left := wide_inventory_rect(stage_width).end.x
	var available_right := close_rect().position.x + extra
	return available_left + (available_right - available_left - row_width) * 0.5 - row_left
