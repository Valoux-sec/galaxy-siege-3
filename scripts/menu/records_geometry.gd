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

## Records de combat : meilleur score de performance et totaux de carrière.
const BATTLE_TITLE_Y := 316.0
const BATTLE_FIRST_Y := 332.0
const BATTLE_ROW_STEP := 16.0
const BATTLE_TITLE_SIZE := 11
const BATTLE_SIZE := 10
const BATTLE_TITLE_KEY := "UI_RECORDS_BATTLES_TITLE"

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


## Historique économique : bouton conditionnel (masqué tant que l'historique
## est vide, ce qui garde le rendu par défaut identique) et panneau superposé
## paginé. Toutes les clés UI sont déclarées ici pour le contrôle de
## localisation.
const HISTORY_BUTTON_KEY := "UI_HISTORY_BUTTON"
const HISTORY_TITLE_KEY := "UI_HISTORY_TITLE"
const HISTORY_TOTALS_KEY := "UI_HISTORY_TOTALS"
const HISTORY_BALANCE_KEY := "UI_HISTORY_BALANCE"
const HISTORY_COLOR_BALANCE_KEY := "UI_HISTORY_COLOR_BALANCE"
const HISTORY_PAGE_KEY := "UI_HISTORY_PAGE"
const HISTORY_PREV_KEY := "UI_HISTORY_PREV"
const HISTORY_NEXT_KEY := "UI_HISTORY_NEXT"
const HISTORY_CLOSE_KEY := "UI_HISTORY_CLOSE"
const HISTORY_KIND_KEYS := {
	"buy": "UI_HISTORY_KIND_BUY",
	"sell": "UI_HISTORY_KIND_SELL",
	"upgrade": "UI_HISTORY_KIND_UPGRADE",
	"craft": "UI_HISTORY_KIND_CRAFT",
	"reward": "UI_HISTORY_KIND_REWARD",
	"farm": "UI_HISTORY_KIND_FARM",
	"daily": "UI_HISTORY_KIND_DAILY",
	"gather": "UI_HISTORY_KIND_GATHER",
	"loot": "UI_HISTORY_KIND_LOOT",
}
## Bouton HISTORIQUE ancré à droite comme la croix (décalé de la largeur
## logique étendue en 20:9 / 21:9).
const HISTORY_BUTTON_BASE_X := 636.0
const HISTORY_BUTTON_Y := 404.0
const HISTORY_BUTTON_WIDTH := 144.0
const HISTORY_BUTTON_HEIGHT := 52.0
## Panneau centré : 600 x 344, sept opérations par page.
const HISTORY_PANEL_WIDTH := 600.0
const HISTORY_PANEL_Y := 112.0
const HISTORY_PANEL_HEIGHT := 344.0
const HISTORY_ROWS_PER_PAGE := 7
const HISTORY_ROW_SIZE := 10
const HISTORY_TITLE_SIZE := 15
const HISTORY_PANEL_BUTTON_SIZE := 10
const HISTORY_PADDING := 16.0
const HISTORY_TITLE_OFFSET := 26.0
const HISTORY_TITLE_WIDTH_MARGIN := 120.0
## Le solde d'en-tête commence sous le bouton CLOSE (bas à 42 px) : sa ligne
## de texte ne doit pas croiser le bouton.
const HISTORY_TOTALS_OFFSET := 64.0
const HISTORY_TOTALS_WIDTH := 280.0
const HISTORY_BALANCE_LINE_X := 300.0
const HISTORY_BALANCE_LINE_WIDTH_MARGIN := 316.0
const HISTORY_SEPARATOR_OFFSET_Y := 74.0
## Première ligne sous le séparateur ; la septième reste au-dessus des
## boutons du bas (y = 416 sur le panneau).
const HISTORY_FIRST_ROW_OFFSET := 94.0
const HISTORY_ROW_STEP := 30.0
const HISTORY_DESC_WIDTH := 300.0
const HISTORY_AMOUNT_X := 322.0
const HISTORY_AMOUNT_WIDTH := 86.0
const HISTORY_BALANCE_X := 420.0
const HISTORY_BALANCE_WIDTH := 164.0
const HISTORY_CONTROLS_BOTTOM := 40.0
const HISTORY_CONTROL_WIDTH := 92.0
const HISTORY_CONTROL_HEIGHT := 32.0
const HISTORY_PAGE_LABEL_INSET := 116.0
const HISTORY_CLOSE_WIDTH := 74.0
const HISTORY_CLOSE_HEIGHT := 32.0
const HISTORY_CLOSE_TOP := 10.0
const HISTORY_PANEL_FILL := Color(0.035, 0.06, 0.095, 0.97)
const HISTORY_PANEL_BORDER := Color(0.4, 0.82, 0.7, 0.7)
const HISTORY_BACKDROP := Color(0.01, 0.02, 0.04, 0.62)
const HISTORY_TOTALS_COLOR := Color(0.86, 0.94, 1.0, 0.92)
const HISTORY_AMOUNT_COLOR := Color(0.55, 0.96, 0.74, 0.98)
const HISTORY_DEBIT_COLOR := Color(1.0, 0.62, 0.55, 0.98)
const HISTORY_BALANCE_TEXT_COLOR := Color(0.72, 0.84, 0.96, 0.9)
const HISTORY_DISABLED_COLOR := Color(0.55, 0.62, 0.7, 0.45)


static func back_label() -> String:
	return DataStore.get_text("UI_BACK", "default")


static func history_button_rect(stage_size: Vector2 = Vector2(820.0, 480.0)) -> Rect2:
	var extra := maxf(0.0, stage_size.x - float(App.STAGE_SIZE.x))
	return Rect2(HISTORY_BUTTON_BASE_X + extra, HISTORY_BUTTON_Y,
		HISTORY_BUTTON_WIDTH, HISTORY_BUTTON_HEIGHT)


static func history_panel_rect(stage_size: Vector2 = Vector2(820.0, 480.0)) -> Rect2:
	return Rect2((stage_size.x - HISTORY_PANEL_WIDTH) * 0.5, HISTORY_PANEL_Y,
		HISTORY_PANEL_WIDTH, HISTORY_PANEL_HEIGHT)


static func history_close_rect(stage_size: Vector2 = Vector2(820.0, 480.0)) -> Rect2:
	var panel := history_panel_rect(stage_size)
	return Rect2(panel.end.x - HISTORY_PADDING - HISTORY_CLOSE_WIDTH,
		panel.position.y + HISTORY_CLOSE_TOP, HISTORY_CLOSE_WIDTH,
		HISTORY_CLOSE_HEIGHT)


static func history_prev_rect(stage_size: Vector2 = Vector2(820.0, 480.0)) -> Rect2:
	var panel := history_panel_rect(stage_size)
	return Rect2(panel.position.x + HISTORY_PADDING,
		panel.end.y - HISTORY_CONTROLS_BOTTOM, HISTORY_CONTROL_WIDTH,
		HISTORY_CONTROL_HEIGHT)


static func history_next_rect(stage_size: Vector2 = Vector2(820.0, 480.0)) -> Rect2:
	var panel := history_panel_rect(stage_size)
	return Rect2(panel.end.x - HISTORY_PADDING - HISTORY_CONTROL_WIDTH,
		panel.end.y - HISTORY_CONTROLS_BOTTOM, HISTORY_CONTROL_WIDTH,
		HISTORY_CONTROL_HEIGHT)
