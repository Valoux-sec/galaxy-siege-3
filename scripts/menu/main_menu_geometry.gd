## Géométrie de l'écran `mainMenu`.
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   main_menu_geometry.gd : nombres + accès au JSON Data/ui/mainMenu.json
##   main_menu_skin.gd     : tout le dessin
##   main_menu_overlay.gd  : état et entrées
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Les boutons du menu. `label` est soit un texte littéral, soit une clé de
## `Data/texts.json` (préfixée par `text:`).
const BUTTONS := [
	{"key": "continue", "label": "CONTINUE"},
	{"key": "trophies", "label": "text:TROPHYROOM"},
	{"key": "settings", "label": "text:SETTINGS"},
	{"key": "info", "label": "text:MOREGAMES"},
	{"key": "records", "label": "text:RECORDS"},
]

## Nœuds du layout éditable `MainMenuLayout` → clé de bouton.
const LAYOUT_NODES := {
	"CONTINUE_RECT": "continue",
	"TROPHY_RECT": "trophies",
	"SETTINGS_RECT": "settings",
	"INFO_RECT": "info",
	"RECORDS_RECT": "records",
}


## Libellé : centré sur une boîte plus large que la zone cliquable.
const LABEL_MARGIN_X := -24.0
const LABEL_MARGIN_Y := -12.0
const LABEL_WIDTH_PAD := 48.0
const LABEL_SIZE := 9
const HALO_SCALE := 0.62
const HALO_COLOR := Color(0.32, 0.92, 0.72, 0.24)
const LABEL_COLOR_HOVERED := Color(0.86, 0.94, 1.0, 0.94)
const LABEL_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.72)

## Bouton Records : panneau à coins vifs, libellé centré (11 au lieu de 9).
const RECORDS_FILL_COLOR := Color(0.05, 0.08, 0.12, 0.82)
const RECORDS_BORDER_COLOR := Color(0.4, 0.82, 0.7, 0.55)
const RECORDS_BORDER_COLOR_HOVERED := Color(0.4, 0.92, 0.78, 0.95)
const RECORDS_BORDER_WIDTH := 1.0
const RECORDS_LABEL_SIZE := 11

## Ligne de niveau : « Niveau <courant> / <final> ».
const LEVEL_POSITION := Vector2(36, 448)
const LEVEL_WIDTH := 300.0
const LEVEL_SIZE := 11
const LEVEL_COLOR := Color(0.72, 0.84, 0.94, 0.82)

## Titre de l'accueil, en haut de l'écran.
## Le logo bitmap « GALAXY SIEGE 3 » de l'APK (animation 169 de `mainMenu`)
## est masqué par `main_menu_screen.gd` : ce texte le remplace. Il est écrit en
## TTF, donc il suit la langue et la charte du projet, et changer le nom du jeu
## ne demande plus de redessiner un bitmap.
## `draw_string` prend x/y comme coin HAUT-GAUCHE de la boîte de texte : avec
## `HORIZONTAL_ALIGNMENT_CENTER`, centrer sur 470 px (milieu du stage) demande
## x = 470 - largeur / 2. Une largeur de 800 avec x = 70 centre donc le titre
## au milieu de l'écran en laissant 10 px de marge de chaque côté.
const LOGO_TEXT := "Galaxy Siege: Reborn"
const LOGO_POSITION := Vector2(70, 96)
## Le scène fait 820 px de large : la boîte doit couvrir tout le titre, sinon
## `draw_string` le tronque (c'est ce qui coupait « : Reborn »).
const LOGO_WIDTH := 800.0
const LOGO_SIZE := 44
const LOGO_COLOR := Color(0.99, 0.74, 0.26, 1.0)
## Ombre portée : elle donne de la densité sur le fond clair sans durcir le
## contour comme le ferait un liseré épais.
const LOGO_SHADOW_COLOR := Color(0.16, 0.08, 0.03, 0.85)
const LOGO_SHADOW_OFFSET := Vector2(3, 3)

## Notice temporaire et bannière « classement non disponible ».
const NOTICE_POSITION := Vector2(36, 467)
const NOTICE_Y_WITH_STATUS := 478
const NOTICE_WIDTH := 520.0
const NOTICE_SIZE := 9
const NOTICE_COLOR := Color(1.0, 0.58, 0.44, 0.95)
const STATUS_TEXT := "Classement Google Play non disponible dans cette reconstruction"
const STATUS_COLOR := Color(1.0, 0.72, 0.52, 0.9)
## Durée d'affichage du bandeau après un clic sur « plus de jeux ».
const STATUS_DURATION := 3.0


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func continue_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "CONTINUE_RECT")


static func trophy_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "TROPHY_RECT")


static func settings_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "SETTINGS_RECT")


static func info_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "INFO_RECT")


static func records_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "RECORDS_RECT")


## Zone cliquable d'un bouton, par clé.
static func rect_for(key: String) -> Rect2:
	match key:
		"continue":
			return continue_rect()
		"trophies":
			return trophy_rect()
		"settings":
			return settings_rect()
		"info":
			return info_rect()
		"records":
			return records_rect()
	return Rect2()


## Résout un libellé : `text:CLÉ` vient de `Data/texts.json`, sinon c'est un
## texte littéral dessiné tel quel.
static func label_of(spec: String) -> String:
	if spec.begins_with("text:"):
		return DataStore.get_text(spec.trim_prefix("text:"), "default")
	return spec
