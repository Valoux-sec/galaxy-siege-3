extends RefCounted
## Géométrie du hangar : les nombres, rien que les nombres.
##
## Le hangar est le dernier écran à être découpé (étape 4) et le plus gros :
## 1 549 lignes qui mélangeaient les rectangles, la palette, la grille, le
## glisser-déposer, la sélection, la vente et le dessin vectoriel du HUD.
## Tout ce qui n'est ni de l'état ni une entrée part ici ; le dessin part dans
## `hangar_skin.gd`.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK, donc
## introuvable au chargement. Les utilisateurs font `const GEOMETRY := preload(...)`.

# --- Zones cliquables du HUD ------------------------------------------------

## `go` (757, 422) : le bouton HD est un cercle de 90 px centré sur `go` ; la
## zone cliquable couvre tout le cercle (l'ancien MButton faisait 78 px de
## haut, laissant deux bandes mortes sous l'icône).
const LAUNCH_RECT := Rect2(712, 377, 90, 90)
const MAP_RECT := Rect2(554, 415, 60, 52)
const SHOP_RECT := Rect2(623, 415, 60, 52)
const SETTINGS_RECT := Rect2(485, 415, 60, 52)
## `labBtn` de la scène : bouton `Btn_craft` (654, 388, rect 60 x 52). Il
## n'apparaît que si `engineers > 3` (Hangar.labIsVisible) ; la zone s'arrête
## au-dessus du bouton boutique (415).
const LAB_RECT := Rect2(623, 362, 60, 52)
## Bouton d'inspection des modules (route `modules`), dessiné par l'overlay
## au-dessus du bouton carte : il ne touche pas `LAB_RECT` (atelier craft).
const MODULES_RECT := Rect2(554, 362, 60, 52)
## Cible de revente : au-dessus des commandes et à droite de la fiche, sans
## recouvrir les boutons (l'ancienne zone mordait sur MODULES et RÉGLAGES).
const SELL_RECT := Rect2(456, 392, 94, 22)
## Button conteneurs : à l'intérieur du panneau de stock, sous les rangées.
const CONTAINER_RECT := Rect2(16, 318, 152, 24)
## Fiche de description HD, sans portrait : toute la largeur sous le panneau
## de stock jusqu'aux commandes.
const DESCRIPTION_RECT := Rect2(8, 386, 438, 92)
## Panneau de stock HD, à l'intérieur de la zone découpée `STORE_HUD_RECT`.
const STOCK_PANEL_RECT := Rect2(8, 20, 168, 343)
## Compteurs et cristaux HD, en haut au-dessus de la grille.
const TOP_FUEL_RECT := Rect2(288, 10, 66, 28)
const TOP_CAPACITY_RECT := Rect2(362, 10, 66, 28)
const TOP_MODULES_RECT := Rect2(436, 10, 84, 28)
## Niveau global, entre les modules et les cristaux : le joueur voit que le
## vaisseau possède sa propre progression, indépendante des modules.
const SHIP_LEVEL_RECT := Rect2(528, 10, 148, 28)
# Zone de clic du panneau, réduite au bouton d'amelioration : deux zones
# cliquables ne doivent jamais se recouvrir (voir --verify-ui-geometry).
const SHIP_LEVEL_CLICK_RECT := Rect2(528, 10, 104, 28)
## Bouton « + » de la pastille : montée payante du vaisseau, sans dépendre du
## niveau des modules installés.
const SHIP_UPGRADE_RECT := Rect2(632, 10, 44, 28)
## Taille du libellé « AMÉLIORER » : 6 px pour tenir dans les 44 px du bouton.
const SHIP_UPGRADE_CAPTION_SIZE := 6
## Largeur et taille de la ligne basse de la fiche (statut/aide).
const DESCRIPTION_HINT_WIDTH := 410.0
const DESCRIPTION_HINT_SIZE := 9
const TOP_PLANET_RECT := Rect2(288, 44, 190, 20)
const CRYSTAL_RECT := Rect2(684, 10, 126, 28)
## Durée du rappel visuel sur l'atelier quand il vient d'être débloqué.
const LAB_FLASH_DURATION := 3.0

# --- Grille du vaisseau ----------------------------------------------------

const GRID_ORIGIN := Vector2(278, 110)
const CELL := 50.0
const GRID_RECT := Rect2(253, 85, 450, 250)
const DRAG_THRESHOLD := 7.0

## L'Acceptor d'origine accepte 4 colonnes dans un rectangle de 200 px, mais
## le panneau visible du hangar s'arrête vers x=180 : la 4e colonne dessinait
## son module hors de l'HUD. On garde le pas de 50 px, on centre 3 colonnes à
## partir de x=40 et on réduit l'art du stock (voir STORE_ART_SCALE).
const STORE_COLUMNS := 3
## Zone visible du panneau d'inventaire (bordures comprises), pour les tests
## de débordement.
const STORE_HUD_RECT := Rect2(0, 18, 180, 347)
## Le plus grand sprite de module est un carré de 64 x 64 : on garde 32 px
## de marge autour de chaque centre du stock, même pour les canons générés.
## Les canons de haut niveau sont décalés par leur `midPoint` ; la couche de
## découpe ci-dessous arrête donc aussi tout art qui dépasserait encore.
const STORE_ART_HALF := 32.0
## Le stock dessine ses modules à 72 % au maximum : à taille pleine, un sprite
## de 64 px déborde de sa case de 50 px et vient toucher la bordure métallique
## du panneau. La réduction laisse 16 px de marge de chaque côté du panneau et
## un petit espace entre les rangées. Quand les rangées se resserrent, l'art
## rétrécit encore, jusqu'au plancher de lisibilité : au-delà d'une quarantaine
## de modules, l'inventaire peut rester serré. Le fantôme de glisser reste, lui,
## à taille pleine.
const STORE_ART_SCALE := 0.72
const STORE_ART_MAX_HALF := STORE_ART_HALF * STORE_ART_SCALE
const STORE_MIN_ART_SCALE := 0.25
## Espace minimal entre deux rangées une fois l'art réduit.
const STORE_ROW_GAP := 3.0
## Le stock est centré : 3 colonnes de 50 px à partir de x=40 laissent 16 px
## de chaque côté pour l'art réduit (16 à 164 sur un panneau de 180).
const STORE_GRID_LEFT := 40.0
## Première rangée et limite basse sans conteneur. Avec des conteneurs, la
## dernière rangée s'arrête au-dessus de leur bouton pour ne pas le couvrir.
## L'en-tête HD « STOCK » occupe le haut du panneau : la première rangée
## commence sous la ligne de séparation (48), art compris.
const STORE_TOP_Y := 72.0
const STORE_BOTTOM_Y := 328.0
const STORE_CONTAINER_GAP := 3.0

# --- Palette du HUD HD ------------------------------------------------------

const HUD_FILL := Color(0.035, 0.07, 0.105, 0.93)
const HUD_FILL_SOFT := Color(0.06, 0.11, 0.16, 0.9)
const HUD_FILL_RAISED := Color(0.09, 0.16, 0.22, 0.95)
const HUD_BORDER := Color(0.3, 0.68, 0.68, 0.38)
const HUD_BORDER_BRIGHT := Color(0.42, 0.92, 0.78, 0.85)
const HUD_TEXT := Color(0.905, 0.96, 1.0)
const HUD_MUTED := Color(0.55, 0.67, 0.74)
const HUD_ACCENT := Color(0.44, 0.94, 0.78)
const HUD_FUEL := Color(1.0, 0.77, 0.42)
const HUD_CAPACITY := Color(0.46, 0.78, 1.0)
const HUD_CREW := Color(0.49, 0.94, 0.72)
const HUD_GOLD := Color(1.0, 0.84, 0.48)
const HUD_DANGER := Color(1.0, 0.5, 0.4)