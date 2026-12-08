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

## Halo de survol (proportionnel à la hauteur du bouton).
const HALO_SCALE := 0.62
const HALO_COLOR := Color(0.32, 0.92, 0.72, 0.24)
const LABEL_COLOR_HOVERED := Color(0.86, 0.94, 1.0, 0.94)
const LABEL_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.72)


static func back_rect() -> Rect2:
	return UIGeometry.rect("details", "BACK_RECT")


static func back_label() -> String:
	return DataStore.get_text("BACK", "default")