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

## Les deux boutons verts de la scène d'origine (classement Google Play) sont
## inertes dans la reconstruction : ils sont masqués par `records_screen.gd`
## au lieu d'être laissés cliquables sans effet. Le test vérifie que cette
## animation est bien masquée.
const GPLAY_ANIMATION := 3

## Les trois lignes de records, lues en boucle par le skin.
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

## Objectifs de carrière : lecture des statistiques déjà sauvegardées, sans
## nouvelle donnée ni récompense artificielle. Cinq lignes compactes
## remplissent la zone vide entre les records et la note.
const CAREER_TITLE_Y := 206.0
const CAREER_FIRST_Y := 226.0
const CAREER_ROW_STEP := 18.0
const CAREER_TITLE_SIZE := 12
const CAREER_SIZE := 11
const CAREER_TITLE_COLOR := Color(0.46, 0.96, 0.8, 0.96)
const CAREER_COLOR := Color(0.82, 0.92, 1.0, 0.9)
const CAREER_TITLE_KEY := "UI_RECORDS_CAREER_TITLE"

## Note sur le classement Google Play (absent de l'APK reconstruit).
const NOTE_POSITION := Vector2(120, 380)
const NOTE_KEY := "UI_RECORDS_NOTE"
const NOTE_SIZE := 11
const NOTE_COLOR := Color(1.0, 0.72, 0.52, 0.9)

## Croix de fermeture (nœud `close`, anim 4 frame 3) : la scène la dessine,
## l'overlay gère le clic et le survol au même emplacement.
const CLOSE_HALO_RADIUS := 30.0
const CLOSE_HALO_COLOR := Color(0.4, 0.92, 0.72, 0.24)

## Bouton retour encadré et lisible (au lieu d'un libellé de 9 px sans cadre).
const HALO_SCALE := 0.62
const HALO_COLOR := Color(0.32, 0.92, 0.72, 0.24)
const LABEL_SIZE := 12
const LABEL_COLOR_HOVERED := Color(0.86, 0.94, 1.0, 0.98)
const LABEL_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.86)
const BUTTON_FILL_COLOR := Color(0.05, 0.08, 0.12, 0.82)
const BUTTON_BORDER_COLOR := Color(0.4, 0.82, 0.7, 0.55)
const BUTTON_BORDER_COLOR_HOVERED := Color(0.4, 0.92, 0.78, 0.95)
const BUTTON_BORDER_WIDTH := 1.0


static func back_rect() -> Rect2:
	return UIGeometry.rect("recordsRoom", "BACK_RECT")


static func close_rect() -> Rect2:
	return UIGeometry.rect("recordsRoom", "CLOSE_RECT")


static func back_label() -> String:
	return DataStore.get_text("UI_BACK", "default")
