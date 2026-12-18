## Géométrie de l'écran `recordsRoom`.
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   records_geometry.gd : nombres + accès au JSON Data/ui/recordsRoom.json
##   records_skin.gd     : tout le dessin
##   records_overlay.gd  : état et entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Titre.
const TITLE_POSITION := Vector2(310, 101)
const TITLE_WIDTH := 200.0
const TITLE_SIZE := 24
const TITLE_COLOR := Color(0.86, 0.9, 1.0, 0.98)

## Les deux boutons verts de la scène d'origine (classement Google Play) :
## animation 3 = `Pic_button`, la texture verte des deux boutons. Le test
## Records mesure leur bord haut dans la scène au lieu de recopier une
## constante, donc un bouton déplacé change la mesure.
const GPLAY_ANIMATION := 3

## Bouton lecture : texture 2 (`Pic_arrow_btn`), ré-exportée en carré jaune à
## coins vifs par `tools/square_ui_corners.py`. Le nœud `waiter` du SWF est
## masqué : il empile huit copies tournées à 45°, ce qui ferait une étoile.
const PLAY_TEXTURE := 2
const PLAY_CENTER := Vector2(525, 240)
const PLAY_ALPHA := 0.99

## Les trois lignes de records, lues en boucle par le skin. Elles restent
## au-dessus des deux boutons verts : « Niveau max » chevauchait ce bord.
const ROWS := [
	{"labelKey": "UI_RECORDS_SCORE", "value": "score", "offset": 0.0},
	{"labelKey": "UI_RECORDS_LEVEL", "value": "level_plus_one", "offset": 24.0},
	{"labelKey": "UI_RECORDS_TRIES", "value": "tries", "offset": 48.0},
]
const ROW_FIRST_Y := 126.0
const ROW_X := 120.0
const ROW_WIDTH := 580.0
const ROW_SIZE := 18
const ROW_COLOR := Color(0.86, 0.94, 1.0, 0.94)

## Note sur le classement Google Play (absent de l'APK reconstruit).
const NOTE_POSITION := Vector2(120, 380)
const NOTE_KEY := "UI_RECORDS_NOTE"
const NOTE_WIDTH := 580.0
const NOTE_SIZE := 11
const NOTE_COLOR := Color(1.0, 0.72, 0.52, 0.9)

## Bouton retour : libellé centré sur une boîte plus large que la zone cliquable.
const LABEL_MARGIN_X := -24.0
const LABEL_MARGIN_Y := -12.0
const LABEL_WIDTH_PAD := 48.0
const LABEL_SIZE := 9
const HALO_SCALE := 0.62
const HALO_COLOR := Color(0.32, 0.92, 0.72, 0.24)
const LABEL_COLOR_HOVERED := Color(0.86, 0.94, 1.0, 0.94)
const LABEL_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.72)


static func back_rect() -> Rect2:
	return UIGeometry.rect("recordsRoom", "BACK_RECT")


static func back_label() -> String:
	return DataStore.get_text("UI_BACK", "default")