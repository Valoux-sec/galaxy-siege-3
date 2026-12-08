## Géométrie de la carte (`mapScene`).
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   map_geometry.gd : nombres + accès au JSON Data/ui/mapScene.json
##   map_skin.gd     : tout le dessin
##   map_overlay.gd  : état, défilement, panoramique, entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Couche interactive de mapScene : étoiles, liens, sélection, description et
## confirmation. Le décor statique (fond, grille, cadre de description) reste
## rendu par SceneView ; cette couche reprend les comportements de MapScene.as.
##
## DÉFILEMENT CONTINU : plus de navigation par colonnes discrètes.
## La carte est une surface continue de 128 * 210 = 26880 px.

## Seuil de déplacement pour transformer un clic en glissement.
const CLICK_THRESHOLD := 8.0
## Rayon nominal d'une planète, aussi utilisé par le cadre de focus.
const NODE_RADIUS := 30.0

## Glissement : la carte suit le doigt 1:1, poursuit sur son élan et reste
## là où le joueur la laisse. Le prochain passage par le menu repart de la
## planète courante (`set_state`), sans conserver le déplacement précédent.
const PAN_FRICTION := 4.5
const PAN_MIN_SPEED := 45.0
## Plafond de vitesse : un geste d'une frame ne doit pas envoyer la carte à
## plusieurs centaines de pixels par seconde.
const PAN_MAX_SPEED := 2200.0
## Course verticale : assez large pour cadrer la planète courante, y compris
## sur les rangées extrêmes. Le relâchement ne ramène pas la carte au centre.
const PAN_VERTICAL := 400.0

## MapScene.as : `grid.x_shift += layer.xSpeed / -128`. Le décalage visuel
## va dans le même sens que la carte ; à 64 px par tuile, cela fait un
## demi-pixel de grille par pixel de carte.
const GRID_PARALLAX_DIVISOR := 128.0
const GRID_NODE := "grid"

## Défilement continu : pas de colonnes discrètes.
const MAP_MODEL := preload("res://scripts/progression/map_model.gd")
const MAP_WIDTH := MAP_MODEL.MAP_WIDTH  # 26880.0
const SCREEN_CENTER_X := 410.0
const KEY_SCROLL_SPEED := 60.0   # px par appui flèche gauche/droite
const WHEEL_SCROLL_SPEED := 120.0  # px par cran de molette

## Décor et liens.
const DECOR_TEXTURE := 178
const DECOR_ALPHA := 0.62
const LINK_TEXTURE := 95
const LINK_COLOR := Color(0.5, 0.72, 0.9, 0.5)

## Planètes.
const PLANET_TEXTURE := 96
const LOCK_TEXTURE := 179
const HIGHLIGHT_TEXTURE := 99
const SHIP_TEXTURE := 97
const PLANET_MODULE_LOCKED := Color(0.52, 0.6, 0.68, 0.78)
const PLANET_MODULE_COMPLETED := Color(0.7, 1.0, 0.78, 0.96)
const PLANET_MODULE_DEFAULT := Color(1, 1, 1, 1)
const HIGHLIGHT_SCALE := 0.9
const HIGHLIGHT_ALPHA := 0.7
const HIGHLIGHT_FRAME_RATE := 8.0
const LOCK_OFFSET := Vector2(0, 8)
const LOCK_SCALE := 0.7
const LOCK_TINT := Color(1, 0.8, 0.55, 0.9)
const SHIP_FRAME_RATE := 8.0
const SHIP_OFFSET := Vector2(-50, 0)
const SHIP_SCALE := 0.8
const SHIP_TINT := Color(1, 1, 1, 0.95)
const SHIP_ROTATION := PI / 2.0
const LABEL_OFFSET := Vector2(28, -52)
const LABEL_SHADOW := Vector2(-52, 0)
const LABEL_WIDTH := 104.0
const LABEL_BASE_SIZE := 10
const LABEL_MIN_SIZE := 8
const LABEL_COLOR := Color(0.78, 0.9, 1.0, 0.92)

## Cadre de sélection (coins en L).
const FOCUS_TEXTURE := 12
const FOCUS_FALLBACK_RADIUS := 30.0
const FOCUS_FALLBACK_POINTS := 32
const FOCUS_FALLBACK_COLOR := Color(0.55, 1, 0.8, 0.6)
const FOCUS_TINT := Color(0.55, 1, 0.8, 0.85)
## Décalage des coins et rotation de chacun, dans l'ordre d'origine.
const FOCUS_CORNERS := [
	[Vector2(-18, -18), 0.0],
	[Vector2(18, -18), PI / 2.0],
	[Vector2(18, 18), PI],
	[Vector2(-18, 18), -PI / 2.0],
]

## Description sous la carte.
const DESC_NAME_POSITION := Vector2(190, 407)
const DESC_STATE_POSITION := Vector2(190, 426)
const DESC_PLACE_POSITION := Vector2(190, 444)
const DESC_WIDTH := 500.0
const DESC_NAME_SIZE := 14
const DESC_NAME_COLOR := Color(0.9, 0.78, 1.0, 0.98)
const DESC_STATE_SIZE := 11
const DESC_STATE_COMPLETED := Color(0.48, 1.0, 0.58, 0.96)
const DESC_STATE_OPEN := Color(1.0, 0.3, 0.3, 0.96)
const DESC_PLACE_SIZE := 10
const DESC_PLACE_COLOR := Color(0.72, 0.85, 0.94, 0.9)

## Boutons de la carte.
const OK_TEXTURE := 144
const INFO_TEXTURE := 105
const CANCEL_TEXTURE := 100
const BUTTON_ALPHA_HOVER := 0.96
const BUTTON_ALPHA_IDLE := 0.82

## Panneau d'information.
const INFO_SCRIM := Rect2(0, 0, 820, 480)
const INFO_SCRIM_COLOR := Color(0.01, 0.02, 0.04, 0.8)
const INFO_PANEL := Rect2(170, 90, 480, 300)
const INFO_PANEL_FILL := Color(0.05, 0.08, 0.12, 0.98)
const INFO_PANEL_BORDER := Color(0.35, 0.75, 0.75, 0.55)
const INFO_TITLE_POSITION := Vector2(192, 128)
const INFO_DANGER_POSITION := Vector2(192, 160)
const INFO_VIDEO_POSITION := Vector2(192, 188)
const INFO_SEED_POSITION := Vector2(192, 206)
const INFO_PLACE_POSITION := Vector2(192, 242)
const INFO_LEVEL_POSITION := Vector2(192, 274)
const INFO_HINT_POSITION := Vector2(192, 342)
const INFO_WIDTH := 430.0
const INFO_TITLE_SIZE := 22
const INFO_TITLE_COLOR := Color(0.9, 0.82, 1.0, 0.98)
const INFO_DANGER_SIZE := 13
const INFO_DANGER_COLOR := Color(1.0, 0.36, 0.32, 0.96)
const INFO_VIDEO_SIZE := 11
const INFO_VIDEO_COLOR := Color(0.72, 0.86, 0.94, 0.92)
const INFO_SEED_SIZE := 10
const INFO_SEED_COLOR := Color(0.58, 0.72, 0.82, 0.86)
const INFO_PLACE_SIZE := 11
const INFO_PLACE_COLOR := Color(0.76, 0.9, 0.96, 0.92)
const INFO_LEVEL_SIZE := 11
const INFO_HINT_TEXT := "Échap / clic pour fermer"
const INFO_HINT_SIZE := 9
const INFO_HINT_COLOR := Color(0.55, 0.7, 0.78, 0.8)
const INFO_CLOSE_TEXTURE := 4
const INFO_CLOSE_TINT := Color(1, 1, 1, 0.9)
## 127 niveaux + le niveau courant = 127 degrés de lecture.
const INFO_LEVEL_TOTAL := 127


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func ok_rect() -> Rect2:
	return UIGeometry.rect("mapScene", "OK_RECT")


static func cancel_rect() -> Rect2:
	return UIGeometry.rect("mapScene", "CANCEL_RECT")


static func info_rect() -> Rect2:
	return UIGeometry.rect("mapScene", "INFO_RECT")


static func info_close_rect() -> Rect2:
	return UIGeometry.rect("mapScene", "INFO_CLOSE_RECT")


## Relie une lettre de bouton à son rectangle.
static func rect_for(button: String) -> Rect2:
	if button == "ok":
		return ok_rect()
	if button == "info":
		return info_rect()
	if button == "cancel":
		return cancel_rect()
	return Rect2()


## Nombre d'images d'une animation, jamais nul.
static func frame_count(animation_id: int) -> int:
	var data := DataStore.get_texture(animation_id)
	var sprite := data.get("sprite", {}) as Dictionary
	return maxi(1, int(sprite.get("frames", 1)))


static func hex_seed(value: int) -> String:
	return "%X" % (value & 0xFFFFFFFF)