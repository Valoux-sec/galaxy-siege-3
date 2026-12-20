## Géométrie de l'atelier (`craft`).
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   craft_geometry.gd : nombres + accès au JSON Data/ui/craft.json
##   craft_skin.gd     : tout le dessin
##   craft_overlay.gd  : état, règles de l'original, entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Zones cliquables de la scène `CraftRoom.as`, intactes (les tests de structure
## les relisent) : `addG/R/B` dans la colonne droite, `removeG/R/B` sur la
## plateforme, `showCrystalsShop` (achat intégré, non porté) et les deux
## commandes en bas.
const ADD_RECTS := {
	"G": Rect2(652, 113, 66, 52),
	"R": Rect2(652, 206, 66, 52),
	"B": Rect2(652, 299, 66, 52),
}
const REMOVE_RECTS := {
	"G": Rect2(266, 284, 66, 64),
	"R": Rect2(342, 284, 66, 64),
	"B": Rect2(417, 284, 66, 64),
}
const SHOP_RECTS := {
	"G": Rect2(603, 122, 38, 44),
	"R": Rect2(603, 208, 38, 44),
	"B": Rect2(603, 308, 38, 44),
}

const ROW_ORDER := ["G", "R", "B"]
## `crystallsG/R/B` : cristaux restants, à gauche de chaque cristal d'ajout.
const REMAINING_Y := {"G": 161.0, "R": 254.0, "B": 347.0}
const REMAINING_X := 669.0
const REMAINING_DY := 4.0
const REMAINING_WIDTH := 48.0
## `crystallsGa/Ra/Ba` : cristaux alloués, sur la plateforme.
const SLOT_X := {"G": 300.0, "R": 375.0, "B": 450.0}
const SLOT_Y := 336.0
const SLOT_DX := 24.0
const SLOT_WIDTH := 48.0

## La portée réelle peut monter à 420 px avec 40 ingénieurs : l'anneau dessiné
## est borné pour ne jamais sortir du stage. La valeur exacte reste dans la
## ligne « Portée » de la description.
const MAX_PREVIEW_RANGE := 150.0

## Compteurs (`crystalls*`, ingénieurs) : texte clair et ombre.
const COUNTER_SIZE := 9
const COUNTER_SHADOW := Color(0, 0, 0, 0.75)
const COUNTER_TEXT := Color(1, 1, 1, 0.95)
const COUNTER_ALPHA_IDLE := 0.56
const COUNTER_ALPHA_ALERT := 0.98
## Compteur d'ingénieurs : grandeurs dérivées de `ENGINEERS_POSITION`.
const ENGINEERS_DX := 70.0
const ENGINEERS_DY := 4.0
const ENGINEERS_WIDTH := 140.0
const ENGINEERS_ALERT_DY := 8.0
const ENGINEERS_ALERT_HEIGHT := 16.0
const ENGINEERS_ALERT_FILL := Color(1.0, 0.42, 0.32, 0.22)
const ENGINEERS_FALLBACK_LABEL := "Engineers involved:"

## Messages NEED_* sous la plateforme.
const MESSAGE_DX := 80.0
const MESSAGE_WIDTH := 160.0
const MESSAGE_SIZE := 9
const MESSAGE_COLOR := Color(1.0, 0.74, 0.46, 0.95)
const MESSAGE_LINE_STEP := 12.0
const MESSAGE_LINE_DY := 6.0

## Anneau de portée de l'aperçu.
const RANGE_ARC_POINTS := 96
const RANGE_COLOR := Color(0.24, 0.86, 0.68, 0.16)
const RANGE_WIDTH := 1.0
## Module.getNew place le module à alpha 0.5 dans CraftRoom.updateModule.
const PREVIEW_ALPHA := 0.5
const PREVIEW_LAYER_SCALE := 1.0
## Éclats de réussite autour de l'aperçu après une fabrication.
const CRAFT_FX_DURATION := 0.55

## FlyText : le texte monte et s'efface au-dessus du bouton cliqué.
const FLY_WIDTH := 200.0
const FLY_SIZE := 9
const FLY_DX := 100.0
const FLY_BASE_DY := 30.0
const FLY_RISE := 24.0
const FLY_FADE := 1.6
const FLY_ERROR := Color(1.0, 0.55, 0.45, 1.0)
const FLY_OK := Color(0.55, 0.98, 0.72, 1.0)
const FLY_SHADOW := Color(0, 0, 0, 0.7)

## DescriptionFrame : panneau (179, 433) + (80, 1) et portrait (125, 431).
## Le panneau de 351 x 106 descendait sous le stage (bas à 487) : l'ensemble est
## remonté de 20 px pour rester entièrement visible, sans toucher aux boutons de
## retrait (bas 348).
const DESC_PANEL_TEXTURE := 77
const DESC_PORTRAIT_TEXTURE := 156
const DESC_PORTRAIT_SCALE := 1.0
const DESC_LINES := [Vector2(90, 402), Vector2(218, 402), Vector2(90, 417),
	Vector2(218, 417), Vector2(90, 432)]
const DESC_LINE_WIDTH := 120.0
const DESC_LINE_SIZE := 9
const DESC_TEXT_COLOR := Color(0.85, 0.93, 0.97, 0.94)
const DESC_TITLE_POSITION := Vector2(75, 388)
const DESC_TITLE_WIDTH := 256.0
const DESC_TITLE_SIZE := 11
const DESC_TITLE_COLOR := Color("#f2e6ff")
const DESC_TITLE_FALLBACK_LEVEL := "(level %)"

## Contour de survol des zones cliquables.
const HOVER_COLOR := Color(0.36, 0.95, 0.72, 0.4)
const HOVER_WIDTH := 1.5
const PREFIX_ADD := "add:"
const PREFIX_REMOVE := "remove:"
const PREFIX_SHOP := "shop:"

## Anneau de focus clavier/manette (sélection courante distincte du survol).
const FOCUS_COLOR := Color(1.0, 0.9, 0.48, 0.96)
const FOCUS_SHADOW := Color(0, 0, 0, 0.65)
const FOCUS_INNER := Color(1.0, 1.0, 1.0, 0.55)
const FOCUS_WIDTH := 2.0
const FOCUS_GROW := 2.0


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func ok_rect() -> Rect2:
	return UIGeometry.rect("craft", "OK_RECT")


static func back_rect() -> Rect2:
	return UIGeometry.rect("craft", "BACK_RECT")


static func preview_position() -> Vector2:
	return UIGeometry.vector("craft", "PREVIEW_POSITION")


static func message_position() -> Vector2:
	return UIGeometry.vector("craft", "MESSAGE_POSITION")


static func engineers_position() -> Vector2:
	return UIGeometry.vector("craft", "ENGINEERS_POSITION")


static func desc_panel_position() -> Vector2:
	return UIGeometry.vector("craft", "DESC_PANEL_POSITION")


static func desc_portrait_position() -> Vector2:
	return UIGeometry.vector("craft", "DESC_PORTRAIT_POSITION")


## Rectangle de survol d'une clé (`ok`, `back`, `add:G`, ...) ou un Rect2 vide.
static func hover_rect(key: String) -> Rect2:
	if key == "ok":
		return ok_rect()
	if key == "back":
		return back_rect()
	if key.begins_with(PREFIX_ADD):
		return ADD_RECTS.get(key.trim_prefix(PREFIX_ADD), Rect2())
	if key.begins_with(PREFIX_REMOVE):
		return REMOVE_RECTS.get(key.trim_prefix(PREFIX_REMOVE), Rect2())
	if key.begins_with(PREFIX_SHOP):
		return SHOP_RECTS.get(key.trim_prefix(PREFIX_SHOP), Rect2())
	return Rect2()