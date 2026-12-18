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
## `Data/texts.json` (préfixée par `text:`). Le bouton « Plus de jeux »
## (`moreGames`) a été retiré du menu.
const BUTTONS := [
	{"key": "continue", "label": "text:CONTINUE"},
	{"key": "trophies", "label": "text:TROPHYROOM"},
	{"key": "settings", "label": "text:SETTINGS"},
	{"key": "records", "label": "text:RECORDS"},
]

## Nœuds du layout éditable `MainMenuLayout` → clé de bouton.
const LAYOUT_NODES := {
	"CONTINUE_RECT": "continue",
	"TROPHY_RECT": "trophies",
	"SETTINGS_RECT": "settings",
	"RECORDS_RECT": "records",
}


## Libellé : centré sur une boîte plus large que la zone cliquable.
const LABEL_MARGIN_X := -24.0
const LABEL_MARGIN_Y := -15.0
const LABEL_WIDTH_PAD := 48.0
const LABEL_SIZE := 10
const LABEL_COLOR_HOVERED := Color(0.86, 0.94, 1.0, 0.98)
const LABEL_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.78)
## Libellé du bouton principal, dans l'or du titre.
const CONTINUE_LABEL_COLOR_IDLE := Color(1.0, 0.86, 0.55, 0.92)
const CONTINUE_LABEL_COLOR_HOVERED := Color(1.0, 0.94, 0.78, 1.0)

## Panneaux des boutons redessinés (les anciens boutons rouges de la scène
## sont masqués) : coins vifs, fond sombre translucide, liseré d'accent en
## haut, bordure et icône vectorielle.
const BUTTON_SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.35)
const BUTTON_SHADOW_OFFSET := Vector2(0.0, 2.0)
const BUTTON_FILL_COLOR := Color(0.04, 0.07, 0.11, 0.88)
const BUTTON_FILL_HOVERED := Color(0.07, 0.11, 0.16, 0.94)
const BUTTON_BORDER_COLOR := Color(0.4, 0.82, 0.7, 0.58)
const BUTTON_BORDER_COLOR_HOVERED := Color(0.4, 0.92, 0.78, 0.98)
const BUTTON_BORDER_WIDTH := 1.5
const BUTTON_ACCENT_HEIGHT := 2.0
const BUTTON_ACCENT_INSET := 2.0
const ICON_COLOR_IDLE := Color(0.86, 0.94, 1.0, 0.86)
const ICON_COLOR_HOVERED := Color(0.95, 0.99, 1.0, 1.0)
## Bouton principal Continuer : accent or, comme le titre.
const CONTINUE_ACCENT_COLOR := Color(0.99, 0.77, 0.3, 0.92)
const CONTINUE_BORDER_COLOR_HOVERED := Color(1.0, 0.88, 0.55, 1.0)
## Tailles des icônes vectorielles des trois boutons redessinés.
const PLAY_ICON_SIZE := 24.0
const TROPHY_ICON_SIZE := 12.0
const SETTINGS_ICON_RADIUS := 13.0
## Bouton Records : même panneau, petite icône de liste à gauche et libellé
## centré (11 px).
const RECORDS_LABEL_SIZE := 11
const RECORDS_ICON_OFFSET_X := 20.0
const RECORDS_LABEL_OFFSET_X := 24.0
const RECORDS_LABEL_RIGHT_PAD := 28.0

## Cadre carré à coins vifs autour du bouton sélectionné (survol, clavier
## ou joypad), dessiné à FOCUS_MARGIN du rectangle du bouton, dans la teinte
## d'accent du bouton.
const FOCUS_MARGIN := 4.0
const FOCUS_WIDTH := 2.0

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

## Animations de `mainMenu` masquées par l'écran et l'aperçu éditeur.
## 168 : fond spatial d'origine (`BG_mainMenu`) ; 169 : logo bitmap
## « GALAXY SIEGE 3 » ; 170 : vaisseau d'origine (`UI_titlePic`), déjà
## présent dans l'image de fond `fonddujeu.png` ; 18, 171 et 172 : anciens
## boutons rouges d'origine (trophées, continuer, réglages), remplacés par
## les boutons dessinés par l'overlay ; 173 : bouton « Plus de jeux »
## (`moreGames`).
const BACKDROP_ANIMATION := 168
const TITLE_ANIMATION := 169
const SHIP_ANIMATION := 170
const TROPHY_ANIMATION := 18
const PLAY_ANIMATION := 171
const SETTINGS_ANIMATION := 172
const MOREGAMES_ANIMATION := 173
const HIDDEN_ANIMATIONS := [BACKDROP_ANIMATION, TITLE_ANIMATION,
	SHIP_ANIMATION, TROPHY_ANIMATION, PLAY_ANIMATION, SETTINGS_ANIMATION,
	MOREGAMES_ANIMATION]

## Notice temporaire (sauvegarde illisible).
const NOTICE_POSITION := Vector2(36, 467)
const NOTICE_WIDTH := 520.0
const NOTICE_SIZE := 9
const NOTICE_COLOR := Color(1.0, 0.58, 0.44, 0.95)


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func continue_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "CONTINUE_RECT")


static func trophy_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "TROPHY_RECT")


static func settings_rect() -> Rect2:
	return UIGeometry.rect("mainMenu", "SETTINGS_RECT")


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
		"records":
			return records_rect()
	return Rect2()


## Résout un libellé : `text:CLÉ` vient de `Data/texts.json`, sinon c'est un
## texte littéral dessiné tel quel.
static func label_of(spec: String) -> String:
	if spec.begins_with("text:"):
		return DataStore.get_text(spec.trim_prefix("text:"), "default")
	return spec


## Animations d'origine que le menu ne dessine jamais, prêtes pour
## `SceneView.set_hidden_animations`.
static func hidden_animations() -> PackedInt32Array:
	return PackedInt32Array(HIDDEN_ANIMATIONS)
