## Géométrie de l'écran `details`.
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   details_geometry.gd : nombres + accès au JSON Data/ui/details.json
##   details_skin.gd     : tout le dessin
##   details_overlay.gd  : état et entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Le libellé est centré sur une boîte plus large que la zone cliquable, pour
## respirer autour du texte.
const LABEL_MARGIN_X := -24.0
const LABEL_MARGIN_Y := -12.0
const LABEL_WIDTH_PAD := 48.0
const LABEL_SIZE := 9
## Hauteur de la zone cliquable du libellé, dessiné au-dessus de la flèche.
const LABEL_HIT_HEIGHT := 16.0

## Flèche de retour HD (même texture que le bouton retour de la carte).
const BACK_TEXTURE := 100
const ICON_ALPHA_IDLE := 0.86
const ICON_ALPHA_HOVER := 1.0
const ICON_HOVER_SCALE := 1.08

## Halo de survol (proportionnel à la hauteur du bouton).
const HALO_SCALE := 0.62
const HALO_COLOR := Color(0.32, 0.92, 0.72, 0.24)
const LABEL_COLOR_HOVERED := Color(0.86, 0.94, 1.0, 0.94)
const LABEL_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.72)

## Panneau de la fiche (PlanetDetails.as) : la moitié gauche de la scène.
## Le décor et la planète générée restent visibles à droite.
const PANEL_RECT := Rect2(44, 32, 360, 340)
const PANEL_FILL := Color(0.035, 0.055, 0.09, 0.9)
const PANEL_BORDER := Color(0.35, 0.75, 0.75, 0.45)
const PANEL_ACCENT := Color(0.35, 0.75, 0.75, 0.3)

const TITLE_POSITION := Vector2(66, 68)
const TITLE_WIDTH := 316.0
const TITLE_SIZE := 20
const TITLE_COLOR := Color(0.9, 0.82, 1.0, 0.98)

const DANGER_POSITION := Vector2(66, 92)
const DANGER_SIZE := 11
const DANGER_COLOR := Color(1.0, 0.36, 0.32, 0.96)

const VIDEO_POSITION := Vector2(66, 110)
const VIDEO_SIZE := 9
const VIDEO_COLOR := Color(0.58, 0.72, 0.82, 0.9)

const OCCUPANTS_POSITION := Vector2(66, 140)
const OCCUPANTS_SIZE := 10
const OCCUPANTS_COLOR := Color(0.49, 0.94, 0.72, 0.92)

## Ligne de séparation sous le bloc d'en-tête.
const SEPARATOR_Y := 148.0
const SEPARATOR_LEFT := 66.0
const SEPARATOR_RIGHT := 402.0

## Trois lignes d'ennemis, comme desc1/desc2/desc3 dans la scène d'origine.
const ROW_FIRST_Y := 172.0
const ROW_STEP := 62.0
const ROW_WIDTH := 316.0
const ROW_NAME_SIZE := 14
const ROW_NAME_COLOR := Color(0.88, 0.94, 1.0, 0.96)
const ROW_STAT_SIZE := 10
const ROW_STAT_COLOR := Color(0.72, 0.85, 0.94, 0.92)
const ROW_ROLE_SIZE := 9
const ROW_ROLE_COLOR := Color(0.98, 0.76, 0.42, 0.9)
const ROW_MARKER_OFFSET := Vector2(58, -5)
const ROW_MARKER_SIZE := 6.0
const ROW_STAT_OFFSET_Y := 18.0
const ROW_ROLE_OFFSET_Y := 32.0
const ROW_MARKER_COLORS := {
	"small": Color(0.52, 0.94, 0.62, 0.95),
	"middle": Color(0.98, 0.82, 0.38, 0.95),
	"big": Color(0.98, 0.42, 0.38, 0.95),
}

## Corps d'aliens générés par niveau (`EnemyLevelConfig.appearances`), dessinés
## à droite de chaque ligne comme les clips littles / mids / bc d'origine.
## Les tailles logiques sont 64 px (petit) et 128 px (moyen, grand) : les
## échelles maximales, indexées par la taille d'apparence (2/3/4), sont
## bornées par l'emprise opaque pour que chaque corps tienne dans sa ligne
## sans chevaucher la suivante.
const ALIEN_BIG_SIZE := 4
const ROW_BODY_SCALES := {2: 1.0, 3: 0.7, 4: 0.9}
const ROW_BODY_MAX_HEIGHT := ROW_STEP - 6.0
const ROW_BODY_RIGHT_MARGIN := 10.0
const ROW_BODY_CENTER_Y_OFFSET := 16.0
const ROW_BODY_ALPHA := 0.96
## Main du grand alien : texture 40 à deux frames, celle tirée par
## Galaxy.recreateTextures remplace la frame 0. Le cou 42, les transforms,
## échelles et positions viennent des gabarits Data/objects.json
## (`enemyHand_*`), pas de constantes d'approximation.
const ROW_ARM_HAND_TEXTURE := 40

## Équipage : les icônes de ressource de PlanetDetails.as (aust / enginer),
## avec leur nombre. Aucun libellé en dur : les icônes restent lisibles dans
## les trois langues.
const CREW_ICON_X := 66.0
const CREW_ICON_Y := 334.0
const CREW_ICON_SIZE := 22.0
const CREW_ICON_GAP := 96.0
const CREW_ICON_ALPHA := 0.92
## Animations de la scène d'origine : `aust*` = GA_cell (69), `enginer*` =
## Friend_body (47). Elles restent lisibles dans les trois langues.
const CREW_PILOT_TEXTURE := 69
const CREW_ENGINEER_TEXTURE := 47
const CREW_COUNT_OFFSET := Vector2(28, 16)
const CREW_COUNT_SIZE := 10
const CREW_COUNT_COLOR := Color(0.76, 0.9, 0.96, 0.92)

## Message quand la fiche n'a pas pu être construite (données absentes).
const EMPTY_POSITION := Vector2(66, 176)
const EMPTY_WIDTH := 316.0
const EMPTY_SIZE := 11
const EMPTY_COLOR := Color(1.0, 0.62, 0.52, 0.95)


static func back_rect() -> Rect2:
	return UIGeometry.rect("details", "BACK_RECT")


static func back_label_rect(back_rect_value: Rect2 = Rect2()) -> Rect2:
	## Le libellé est dessiné hors du rectangle de la flèche : il lui faut sa
	## propre zone cliquable, sinon seul le pictogramme répond. Le rectangle
	## effectif vient du layout quand il existe, pour que les deux zones
	## suivent la flèche déplacée dans l'éditeur.
	var rect := back_rect_value
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		rect = back_rect()
	return Rect2(rect.position.x + LABEL_MARGIN_X,
		rect.position.y + LABEL_MARGIN_Y,
		rect.size.x + LABEL_WIDTH_PAD, LABEL_HIT_HEIGHT)


static func icon_rect() -> Rect2:
	return UIGeometry.rect("details", "ICON_RECT")


static func back_label() -> String:
	return DataStore.get_text("BACK", "default")
