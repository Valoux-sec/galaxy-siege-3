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


## Le panneau de commandes et le titre partagent le même axe.
const ORBIT_PATH := "res://assets/sprites/reborn_orbit.png"
const LOGO_TEXT := "Galaxy Siege: Reborn"
const LOGO_SHADOW_COLOR := Color("071229")
const RECORDS_LABEL_SIZE := 10
const FOCUS_MARGIN := 3.0
const FOCUS_WIDTH := 1.6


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
