extends RefCounted
## Géométrie du hangar : les nombres, rien que les nombres.
##
## Le hangar est le dernier écran à être découpé (étape 4) et le plus gros :
## 1 549 lignes qui mélangeaient les rectangles, la palette, la grille, le
## glisser-déposer, la sélection, la vente et le dessin vectoriel du HUD.
## Tout ce qui n'est ni de l'état ni une entrée part ici. La palette et les
## helpers du HUD sont dans `scripts/ui/hud_skin.gd`, partagés avec la Faille ;
## le dessin propre au hangar reste dans `hangar_overlay.gd`.
##
## Les rectangles par instance (`Frame` typée) et le calcul responsive de la
## grille (lecture du layout de scène, cadrage large, recherche de cellule)
## vivent dans `hangar_responsive_geometry.gd`, qui lit ces valeurs par défaut.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK, donc
## introuvable au chargement. Les utilisateurs font `const GEOMETRY := preload(...)`.

# --- Zones cliquables du HUD ------------------------------------------------

## `go` (757, 422) : le bouton HD est un carré de 90 px centré sur `go` ; la
## zone cliquable couvre tout le carré (l'ancien MButton faisait 78 px de
## haut, laissant deux bandes mortes sous l'icône).
const LAUNCH_RECT := Rect2(712, 377, 90, 90)
const MAP_RECT := Rect2(554, 415, 60, 52)
const SHOP_RECT := Rect2(623, 415, 60, 52)
const SETTINGS_RECT := Rect2(485, 415, 60, 52)
## `labBtn` de la scène : bouton `Btn_craft` (654, 388, rect 60 x 52). Il
## n'apparaît que si `engineers > 3` (Hangar.labIsVisible) ; la zone s'arrête
## au-dessus du bouton boutique (415).
const LAB_RECT := Rect2(623, 362, 60, 52)
## Cible de revente : au-dessus des commandes et à droite de la fiche, sans
## recouvrir les boutons ni la fiche.
const SELL_RECT := Rect2(456, 392, 94, 22)
## Button conteneurs : à l'intérieur du panneau de stock, sous les rangées.
const CONTAINER_RECT := Rect2(16, 318, 152, 24)
## Fiche de description HD, sans portrait : toute la largeur sous le panneau
## de stock jusqu'aux commandes.
const DESCRIPTION_RECT := Rect2(8, 386, 438, 92)
## Panneau de stock HD, à l'intérieur de la zone découpée `STORE_HUD_RECT`.
const STOCK_PANEL_RECT := Rect2(8, 20, 168, 343)
## Compteurs et cristaux HD, agrandis en haut au-dessus de la grille : 40 px
## de haut, libellé et valeur sur deux lignes. Chaque compteur est cliquable
## pour ouvrir son infobulle explicative, comme le bouton + du vaisseau.
const TOP_FUEL_RECT := Rect2(288, 10, 88, 40)
const TOP_CAPACITY_RECT := Rect2(381, 10, 80, 40)
const TOP_MODULES_RECT := Rect2(466, 10, 94, 40)
## Niveau global, entre les modules et les cristaux : le joueur voit que le
## vaisseau possède sa propre progression, indépendante des modules. La zone
## de clic de l'info occupe la pastille hors bouton + ; les deux zones
## cliquables ne se recouvrent jamais (voir --verify-ui-geometry).
const SHIP_LEVEL_RECT := Rect2(565, 10, 136, 40)
const SHIP_LEVEL_CLICK_RECT := Rect2(565, 10, 92, 40)
## Bouton « + » de la pastille : montée payante du vaisseau, sans dépendre du
## niveau des modules installés.
const SHIP_UPGRADE_RECT := Rect2(657, 10, 44, 40)
## Taille du libellé « AMÉLIORER » : 6 px pour tenir dans les 44 px du bouton.
const SHIP_UPGRADE_CAPTION_SIZE := 6
## Largeur et taille de la ligne basse de la fiche (statut/aide).
const DESCRIPTION_HINT_WIDTH := 410.0
const DESCRIPTION_HINT_SIZE := 9
const TOP_PLANET_RECT := Rect2(288, 54, 190, 20)
const CRYSTAL_RECT := Rect2(706, 10, 104, 40)
## Carte FAILLE du hangar : l'entrée de la Faille est un mode de jeu à part
## (hors campagne), pas un compteur. Carte or plus haute que les chips de
## ressources, posée à gauche du bandeau dans l'espace libre au-dessus de la
## grille ; elle ne touche ni le stock ni la planète.
const FARM_RECT := Rect2(188, 10, 96, 56)
## Entrée compacte des configurations : dans l'espace libre entre le panneau de
## stock et la grille, sous la carte FAILLE. Le panneau modal couvre la grille
## et la fiche sans déplacer les commandes du bas.
const CONFIG_BUTTON_RECT := Rect2(184, 80, 62, 32)
const CONFIG_PANEL_RECT := Rect2(182, 78, 520, 316)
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
## Pastille de niveau des modules du stock : voile sombre translucide et
## numéro, posée au coin bas droit de l'art. 18 x 14 px tient dans la case de
## 50 px sans mordre le module voisin ; quand les rangées se resserrent, la
## pastille réduit avec l'art, avec un plancher de lisibilité.
const STORE_LEVEL_BADGE_SIZE := Vector2(18.0, 14.0)
const STORE_LEVEL_BADGE_FONT_SIZE := 9
const STORE_LEVEL_BADGE_MIN_FONT_SIZE := 7
const STORE_LEVEL_BADGE_MIN_SCALE := 0.6

# La palette du HUD HD vit dans `scripts/ui/hud_skin.gd` (source unique).
