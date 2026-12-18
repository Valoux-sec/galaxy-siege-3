## Géométrie de l'écran `winroom` (écran de victoire).
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   winroom_geometry.gd : nombres + accès au JSON Data/ui/winroom.json
##   winroom_skin.gd     : tout le dessin
##   winroom_overlay.gd  : état et entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Les trois lignes de texte de la victoire, dans l'ordre d'affichage.
## `key` est la clé dans `Data/texts.json`.
const TEXTS := [
	{"key": "CONGRATULATIONS", "y": 84.0, "size": 26, "color": Color(0.95, 0.9, 1.0, 0.98)},
	{"key": "GALAXYFREE", "y": 112.0, "size": 14, "color": Color(0.55, 1.0, 0.78, 0.96)},
	{"key": "THANKSFP", "y": 444.0, "size": 11, "color": Color(0.72, 0.84, 0.92, 0.82)},
]

## Toutes les lignes sont centrées sur la largeur du scène d'origine (820 px),
## puis décalées avec le décor sur une largeur logique étendue.
const TEXT_WIDTH := 820.0

## Halo de survol du bouton fermer.
const CLOSE_HALO_RADIUS := 30.0
const CLOSE_HALO_COLOR := Color(0.4, 0.92, 0.72, 0.28)


static func close_rect() -> Rect2:
	return UIGeometry.rect("winroom", "CLOSE_RECT")