## Géométrie et constantes de l'écran `trophyRoom`.
##
## Trois fichiers par écran (voir docs/UI-SCREEN-PATTERN.md) :
##   trophy_geometry.gd : les nombres + les accesseurs vers Data/ui/trophyRoom.json
##   trophy_skin.gd     : tout le dessin
##   trophy_overlay.gd  : état et entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Les cinq trophées, dans l'ordre de la rangée : nom de sauvegarde, animation
## de la scène d'origine, position X de départ. Le défilement s'applique par
## dessus : `card_center()` est la seule façon correcte de positionner une carte.
const TROPHIES := [
	{"name": "KILL3BOSS", "animation": 189, "x": 117.0},
	{"name": "SAVE20", "animation": 191, "x": 317.0},
	{"name": "BUILD45", "animation": 192, "x": 517.0},
	{"name": "UPGRADE20", "animation": 193, "x": 717.0},
	{"name": "WINNER", "animation": 190, "x": 917.0},
]

## Textures du SWF : cadenas des trophées non obtenus, coins de sélection.
const LOCKED_TEXTURE := 21
const CORNER_TEXTURE := 12

## Rangée de cartes.
const CARD_SIZE := 128.0
const CARD_Y := 189.0
const SCROLL_MIN := 0.0
const SCROLL_MAX := 218.0
const CARD_CULL_LEFT := -100.0
const CARD_CULL_RIGHT := 920.0

## Défilement automatique : 3 s d'attente, 20 px/s, 2 s de pause à chaque
## extrémité, puis 8 s de répit après une interaction du joueur.
const AUTO_SCROLL_SPEED := 20.0
const AUTO_SCROLL_DELAY := 3.0
const AUTO_SCROLL_PAUSE := 2.0
const AUTO_SCROLL_USER_COOLDOWN := 8.0

## Poussière de fond : 12 particules lentes, enveloppe d'alpha, enroulement aux
## bords. Le tirage est semé (`STAR_SEED`) pour que le rendu soit reproductible.
const STAR_COUNT := 12
const STAR_FADE_IN := 0.35
const STAR_LIFE := 6.0
const STAR_DRIFT_SPEED := [14.0, 26.0]
const STAR_SIZE := [1.1, 2.0]
const STAR_MAX_ALPHA := [0.16, 0.36]
const STAR_SEED := 20261207
## Bornes d'enroulement (avec une marge pour ne pas voir la reapparition).
const STAR_BOUND_X := [-12.0, 832.0]
const STAR_BOUND_Y := [-12.0, 492.0]

## Couleurs de la poussière : tons chauds très désaturés (blanc doré, ambre
## doux, orange de braise), jamais de jaune de plumage qui se lirait comme du
## confetti.
const STAR_COLORS := [
	Color(1.0, 0.98, 0.86, 1.0),
	Color(1.0, 0.90, 0.62, 1.0),
	Color(1.0, 0.82, 0.45, 1.0),
]
## Les trois couches d'une particule : halo (2.6x, très faible), noyau, pupille.
const STAR_HALO_SCALE := 2.6
const STAR_HALO_ALPHA := 0.18
const STAR_PUPIL_SCALE := 0.45
const STAR_PUPIL_ALPHA := 0.55
const STAR_MIN_ALPHA := 0.002

## Titre.
const TITLE_POSITION := Vector2(0, 84)
const TITLE_WIDTH := 820.0
const TITLE_SIZE := 26
const TITLE_COLOR := Color(0.9, 0.94, 1.0, 0.98)

## Cadre et libellé des cartes.
const FRAME_HALF := Vector2(64, 64)
const FRAME_SIZE := Vector2(128, 128)
const FRAME_COLOR_ACHIEVED := Color(0.32, 0.92, 0.7, 0.9)
const FRAME_COLOR_ACHIEVED_IDLE := Color(0.32, 0.92, 0.7, 0.55)
const FRAME_COLOR_LOCKED := Color(0.55, 0.64, 0.7, 0.55)
const FRAME_HOVER_WIDTH := 1.5
const FRAME_IDLE_WIDTH := 1.0
const CARD_ALPHA_ACHIEVED := 1.0
const CARD_ALPHA_LOCKED := 0.72
const LABEL_OFFSET := Vector2(90, 83)
const LABEL_WIDTH := 180.0
const LABEL_SIZE := 11
const LABEL_COLOR_ACHIEVED := Color(0.94, 0.96, 1.0, 0.96)
const LABEL_COLOR_LOCKED := Color(0.6, 0.68, 0.74, 0.85)
const PROGRESS_OFFSET := Vector2(90, 99)
const PROGRESS_SIZE := 9
const PROGRESS_COLOR := Color(1.0, 0.72, 0.5, 0.9)

## Sélection (coins vectoriels si la texture manque).
const SELECTION_FRAME := Vector2(140, 140)
const SELECTION_CORNER_HALF := Vector2(70, 70)
const SELECTION_FALLBACK_COLOR := Color(0.5, 1, 0.8, 0.7)
const SELECTION_TINT := Color(0.55, 1, 0.8, 0.9)

## Description. Le titre est centré dans le bandeau haut du panneau
## (au-dessus de la bordure à y ≈ 332-338), pas sur cette bordure.
const DESC_TITLE_POSITION := Vector2(180, 326)
const DESC_TITLE_WIDTH := 460.0
const DESC_TITLE_SIZE := 17
const DESC_TITLE_COLOR_ACHIEVED := Color(0.55, 1.0, 0.78, 0.98)
const DESC_TITLE_COLOR_LOCKED := Color(0.82, 0.86, 0.94, 0.96)
const DESC_TEXT_POSITION := Vector2(190, 383)
const DESC_TEXT_WIDTH := 440.0
const DESC_TEXT_SIZE := 11
const DESC_TEXT_LINES := 3
const DESC_TEXT_COLOR := Color(0.76, 0.86, 0.92, 0.92)
const DESC_EMPTY_POSITION := Vector2(180, 402)
const DESC_EMPTY_KEY := "UI_TROPHY_EMPTY"

## Halos de survol (boutons fermer et flèches).
const HOVER_CLOSE_RADIUS := 30.0
const HOVER_ARROW_RADIUS := 28.0
const HOVER_CLOSE_COLOR := Color(0.4, 0.92, 0.72, 0.28)
const HOVER_ARROW_COLOR := Color(0.4, 0.92, 0.72, 0.24)

## Position de la bulle de notification d'un trophée obtenu.
const NOTIFY_CENTER := Vector2(410, 300)

## Pas du défilement clavier / molette.
const SCROLL_STEP := 80.0


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func close_rect() -> Rect2:
	return UIGeometry.rect("trophyRoom", "CLOSE_RECT")


static func left_rect() -> Rect2:
	return UIGeometry.rect("trophyRoom", "LEFT_RECT")


static func right_rect() -> Rect2:
	return UIGeometry.rect("trophyRoom", "RIGHT_RECT")


## Centre horizontal d'une carte, défilement appliqué.
static func card_center(entry: Dictionary, scroll_x: float) -> Vector2:
	return Vector2(float(entry["x"]) - scroll_x, CARD_Y)


## Largeur totale de la rangée des cinq cartes, dérivée des positions d'origine.
static func row_span() -> float:
	return float(TROPHIES[TROPHIES.size() - 1]["x"]) - float(TROPHIES[0]["x"]) + CARD_SIZE


## Décalage horizontal de la rangée pour la centrer quand elle tient dans le
## stage étendu (20:9). En 820 px, elle garde son origine et défile.
static func row_offset(stage_width: float) -> float:
	var span := row_span()
	if stage_width < span:
		return 0.0
	var first_left := float(TROPHIES[0]["x"]) - CARD_SIZE * 0.5
	return (stage_width - span) * 0.5 - first_left


## Défilement maximal : nul dès que les cinq cartes tiennent dans la largeur,
## ce qui neutralise aussi l'auto-scroll et les flèches.
static func max_scroll(stage_width: float) -> float:
	if stage_width >= row_span():
		return 0.0
	return SCROLL_MAX


## Rectangle de survol / de collision d'une carte.
static func card_rect(center: Vector2) -> Rect2:
	return Rect2(center - FRAME_HALF, FRAME_SIZE)


static func desc_empty_text() -> String:
	return DataStore.get_text(DESC_EMPTY_KEY, "default")
