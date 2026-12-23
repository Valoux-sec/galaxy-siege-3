## Géométrie du HUD de partie et du panneau de victoire (`gameHud`).
##
## Trois fichiers par écran (docs/UI-SCREEN-PATTERN.md) :
##   game_hud_geometry.gd : les nombres (textures, positions, animations)
##   game_hud_skin.gd     : tout le dessin
##   game_ui.gd           : état et affichage (nom conservé : `class_name GameUI`
##                          est référencé par game_screen.gd et les tests)
##
## Pas de `class_name` : une classe globale est enregistrée par le cache de
## l'éditeur, absent d'un export.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Le HUD reprend les éléments de l'objet `UIpanel` de la scène `level1` :
## compteur de cristaux (750/18), bouton retour (780/447), jauge de carburant
## et joystick (70/412). Le compteur, la jauge, le bouton rouge d'extraction et
## le panneau de fin sont dessinés en vectoriel à coins vifs (rectangles et
## polygones), sans texture arrondie ; les informations affichées restent les
## mêmes. La vie n'est PAS une barre globale dans l'original : chaque module
## porte sa barre de PV, dessinée par GameView.

const POINTER_TEXTURE := 98
const JOYSTICK_TEXTURE := 32

## Compteur de cristaux : panneau rectangulaire, icône gemme vectorielle et
## valeur à droite, aux mêmes coordonnées de texte qu'avant.
const CRYSTAL_PANEL_RECT := Rect2(687, 5, 126, 26)
const CRYSTAL_PANEL_FILL := Color(0.035, 0.07, 0.105, 0.94)
const CRYSTAL_PANEL_BORDER := Color(0.32, 0.72, 0.72, 0.75)
const CRYSTAL_PANEL_DIVIDER := Color(0.32, 0.72, 0.72, 0.5)
const CRYSTAL_PANEL_ACCENT := Color(1.0, 0.8, 0.0, 0.95)
const CRYSTAL_ICON_POSITION := Vector2(701, 18)
const CRYSTAL_ICON_OUTLINE := Color(0.06, 0.14, 0.24, 0.95)
const CRYSTAL_ICON_FILL := Color(0.4, 0.7, 0.98, 1.0)
const CRYSTAL_ICON_LIGHT := Color(0.78, 0.94, 1.0, 0.98)
const CRYSTAL_ICON_DARK := Color(0.22, 0.44, 0.72, 0.98)
const CRYSTAL_TEXT_POSITION := Vector2(735, 23)
const CRYSTAL_TEXT_WIDTH := 62.0
const CRYSTAL_TEXT_SIZE := 13
const CRYSTAL_TEXT_COLOR := Color(0.6, 0.74, 1.0, 1.0)

## Jauge globale de carburant. Le cadre carré de 124 x 216 px reste posé à
## droite : la fenêtre et ses graduations sont projetées depuis les anciennes
## coordonnées source pour garder la même place et le même remplissage montant.
## Sous 18 %, le remplissage et les accents rouges pulsent.
const FUEL_RESERVE_IMAGE_SIZE := Vector2(180, 240)
const FUEL_RESERVE_CENTER := Vector2(728, 250)
const FUEL_RESERVE_SOURCE_SIZE := Vector2(864, 1152)
const FUEL_RESERVE_DRAW_SCALE := FUEL_RESERVE_IMAGE_SIZE / FUEL_RESERVE_SOURCE_SIZE
## Boîte du cadre dans l'ancienne image source (bordures comprises).
const FUEL_RESERVE_VISIBLE_SOURCE_RECT := Rect2(135, 57, 594, 1038)
const FUEL_RESERVE_WINDOW_PIXELS := Rect2(249, 237, 365, 770)
const FUEL_RESERVE_WINDOW_INSET := 2.0
const FUEL_RESERVE_FRAME_FILL := Color(0.035, 0.07, 0.105, 0.95)
const FUEL_RESERVE_FRAME_RAISED := Color(0.06, 0.11, 0.16, 0.97)
const FUEL_RESERVE_FRAME_BORDER := Color(0.32, 0.72, 0.72, 0.75)
const FUEL_RESERVE_FRAME_ACCENT := Color(1.0, 0.8, 0.0, 0.95)
const FUEL_RESERVE_FRAME_LOW_BORDER := Color(1.0, 0.34, 0.2, 0.85)
const FUEL_RESERVE_TICK_COLOR := Color(0.7, 0.86, 0.88, 0.8)
const FUEL_RESERVE_GRID_COLOR := Color(0.025, 0.04, 0.055, 0.55)
const FUEL_RESERVE_BACK_COLOR := Color(0.025, 0.04, 0.055, 0.94)
const FUEL_RESERVE_FILL_COLOR := Color(0.93, 0.5, 0.13, 0.95)
const FUEL_RESERVE_FILL_TOP_COLOR := Color(1.0, 0.79, 0.3, 0.98)
const FUEL_RESERVE_LOW_RATIO := 0.18
const FUEL_RESERVE_LOW_COLOR := Color(1.0, 0.25, 0.12, 0.96)
const FUEL_RESERVE_LOW_SPEED := 7.0
const FUEL_RESERVE_SURFACE_HEIGHT := 2.0
## Repères F (plein) et E (vide) de la jauge, en texte vectoriel.
const FUEL_RESERVE_LETTER_SIZE := 8
const FUEL_RESERVE_LETTER_WIDTH := 10.0

## Bandeau de vague. `draw_string` centré dessine dans [x, x + WAVE_WIDTH] :
## x = 410 - 220 / 2 = 300 pour centrer le texte sur le stage de 820 px.
const WAVE_POSITION := Vector2(300, 94)
## En campagne, la distance du pointeur d'objectif occupe y 70..83 au centre :
## le bandeau descend pour ne pas recouvrir ce texte. En Faille, l'alerte
## d'ennemis du haut commence à y 105 : la position de base y 94 reste libre.
const WAVE_CAMPAIGN_Y := 108.0
const WAVE_WIDTH := 220.0
const WAVE_SIZE := 15
## Taille minimale du bandeau de vague : les libellés longs (FR/RU) réduisent
## d'abord la police au lieu de déborder la colonne de 220 px.
const WAVE_MIN_SIZE := 10
const WAVE_FADE_FRAMES := 30.0
const WAVE_COLOR := Color(1, 0.62, 0.5, 1.0)

## Alerte carburant (panneau + texte).
const ALERT_RECT := Rect2(190, 158, 440, 84)
const ALERT_FILL := Color(0.04, 0.07, 0.1, 0.94)
const ALERT_BORDER := Color(1.0, 0.48, 0.3, 0.65)
const ALERT_TITLE_POSITION := Vector2(206, 180)
const ALERT_TITLE_WIDTH := 408.0
const ALERT_TITLE_SIZE := 14
const ALERT_TITLE_COLOR := Color(1.0, 0.78, 0.48, 1.0)
const ALERT_TEXT_POSITION := Vector2(206, 202)
const ALERT_TEXT_WIDTH := 408.0
const ALERT_TEXT_SIZE := 11
const ALERT_TEXT_LINES := 2
const ALERT_TEXT_COLOR := Color(0.9, 0.9, 0.86, 1.0)
const ALERT_FADE_TIME := 0.4
const ALERT_DURATION := 4.0

## Bouton retour / extraction et joystick. Le bouton rouge est un rectangle à
## coins vifs ; l'appui réduit le corps de 6 px de chaque côté, dans le cadre
## d'origine, avec une icône de sortie vectorielle centrée.
const BACK_BUTTON_FILL := Color(0.38, 0.04, 0.06, 0.94)
const BACK_BUTTON_FILL_HOVER := Color(0.56, 0.06, 0.08, 0.98)
const BACK_BUTTON_FILL_PRESSED := Color(0.28, 0.025, 0.045, 0.98)
const BACK_BUTTON_BORDER := Color(1.0, 0.34, 0.28, 0.92)
const BACK_BUTTON_BORDER_HOVER := Color(1.0, 0.62, 0.45, 1.0)
const BACK_BUTTON_BORDER_PRESSED := Color(0.86, 0.24, 0.2, 0.95)
const BACK_BUTTON_GLOW := Color(1.0, 0.34, 0.25, 0.22)
const BACK_BUTTON_ACCENT := Color(1.0, 0.8, 0.0, 0.95)
const BACK_BUTTON_ICON := Color(0.98, 0.97, 0.94, 1.0)
const BACK_ICON_SIZE := Vector2(28, 22)
const BACK_PRESS_INSET := 6.0
const JOYSTICK_CENTER := Vector2(70, 412)
const JOYSTICK_LIMIT := 46.0
## Zone morte du joystick tactile, en pixels du stage : en dessous, le doigt
## peut bouger sans changer la direction.
const JOYSTICK_DEADZONE := 12.0
const JOYSTICK_KNOB_RADIUS := 14
const JOYSTICK_KNOB_FILL := Color(0.4, 0.92, 0.7, 0.42)
const JOYSTICK_KNOB_EDGE := Color(0.7, 1, 0.85, 0.9)
const JOYSTICK_KNOB_WIDTH := 1.5
const JOYSTICK_ARC_POINTS := 24
## Zone du joystick fixe de l'original : utilisée par la souris et les tests
## qui appellent directement `set_pointer`. Le doigt, lui, pilote avec un
## joystick libre centré sur son point de contact.
## Bouton pause du HUD (mêmes coins vifs que le bouton retour).
const PAUSE_BUTTON_FILL := Color(0.06, 0.1, 0.16, 0.94)
const PAUSE_BUTTON_FILL_HOVER := Color(0.1, 0.2, 0.28, 0.98)
const PAUSE_BUTTON_FILL_PRESSED := Color(0.05, 0.12, 0.17, 0.98)
const PAUSE_BUTTON_BORDER := Color(0.36, 0.86, 0.74, 0.7)
const PAUSE_BUTTON_BORDER_HOVER := Color(0.55, 1.0, 0.86, 0.95)
const PAUSE_BUTTON_GLOW := Color(0.32, 0.92, 0.76, 0.18)
const PAUSE_BUTTON_ACCENT := Color(0.46, 0.96, 0.8, 0.92)
const PAUSE_BUTTON_ICON := Color(0.84, 1.0, 0.94, 0.96)

const JOYSTICK_TOUCH_X := 210.0
const JOYSTICK_TOUCH_Y := 330.0

## Pointeur d'objectif.
const POINTER_CENTER := Vector2(410, 240)
const POINTER_EDGE_LEFT := 30.0
const POINTER_EDGE_RIGHT := 790.0
const POINTER_EDGE_TOP := 40.0
const POINTER_EDGE_BOTTOM := 430.0
const POINTER_MARGIN_Y := Vector2(42.0, 426.0)
const POINTER_RANGE := 190.0
const POINTER_SCALE := Vector2(0.75, 0.75)
const POINTER_TINT := Color(1, 0.45, 0.38, 0.74)
const POINTER_DISTANCE_DIVISOR := 50.0
const POINTER_DISTANCE_OFFSET := Vector2(-18, 30)
const POINTER_DISTANCE_WIDTH := 36.0
const POINTER_DISTANCE_SIZE := 10
const POINTER_DISTANCE_COLOR := Color(1, 0.76, 0.62, 0.82)
const POINTER_MIN_DIRECTION_SQ := 0.001

## Panneau de fin (victoire comme défaite).
const END_SCRIM_COLOR := Color(0.015, 0.025, 0.045, 0.82)
## Titre : MTextField `title` de `win_panel` (375/101), pas la texture 5
## (`Pic_fill_black`), qui est un aplat noir et cachait tout le panneau.
const END_TITLE_WIDTH := 460.0
const END_TITLE_SIZE := 28
const END_TITLE_COLOR := Color(0.61, 0.81, 1.0, 1.0)
## Contour proche du `borderAlpha` 0.41 du champ d'origine.
const END_TITLE_OUTLINE_SIZE := 2
const END_TITLE_OUTLINE_COLOR := Color(0.02, 0.05, 0.09, 0.55)
## Rapport de combat compact au-dessus des slots : six lignes de 9 px
## (dégâts, tirs, arme, objectifs, modules, cristaux) espacées de 12 px
## pour s'arrêter avant la zone cliquable des cartes (haut y = 220). Le
## bandeau de secteur porte le temps et le record personnel ; le statut
## (grappin débloqué ou cœur détruit) partage la ligne de consigne.
const END_SECTOR_POSITION := Vector2(260, 138)
const END_SECTOR_WIDTH := 300.0
const END_SECTOR_SIZE := 11
const END_SECTOR_COLOR := Color(0.65, 0.78, 0.88, 0.9)
const END_LINES_POSITION := Vector2(260, 152)
const END_LINES_STEP := 12
const END_LINES_WIDTH := 300.0
const END_LINES_SIZE := 9
const END_LINES_COLOR := Color(0.82, 0.9, 0.95, 0.92)
const END_PICK_POSITION := Vector2(252, 306)
const END_PICK_WIDTH := 316.0
const END_PICK_SIZE := 10
const END_PICK_COLOR := Color(0.7, 0.96, 0.82, 0.9)
const END_ERROR_POSITION := Vector2(252, 406)
const END_ERROR_WIDTH := 316.0
const END_ERROR_SIZE := 9
const END_ERROR_COLOR := Color(1.0, 0.62, 0.45, 0.9)

## Panneau de fin de campagne refondu (820 x 480) : grande fenêtre lisible,
## colonne statistiques à gauche, récompenses et cartes d'amélioration à
## droite, bouton de confirmation en pied. La Faille garde son propre cadre
## (`GameUI.WIN_PANEL_RECT` et `GEOMETRY.win_ok_rect`).
const WIN_END_PANEL_RECT := Rect2(24.0, 12.0, 772.0, 456.0)
const WIN_END_CONFIRM_RECT := Rect2(230.0, 412.0, 360.0, 50.0)
const WIN_END_HEADER_HEIGHT := 56.0
const WIN_END_FOOTER_HEIGHT := 60.0
const WIN_END_COLUMN_GAP := 12.0
const WIN_END_LEFT_RATIO := 0.576
const WIN_END_SECTION_SIZE := 8
const WIN_END_TILE_HEIGHT := 46.0
const WIN_END_OBJECTIVE_HEIGHT := 44.0
const WIN_END_CARD_HEIGHT := 80.0
## Panneau de fin à coins vifs : fond, bandeau de titre, bande basse et cadre
## partagés par la campagne, la Faille et l'aperçu de l'éditeur.
const END_PANEL_FILL := Color(0.04, 0.075, 0.095, 0.97)
const END_PANEL_HEADER_FILL := Color(0.06, 0.115, 0.135, 0.98)
const END_PANEL_FOOTER_FILL := Color(0.028, 0.055, 0.07, 0.98)
const END_PANEL_BORDER := Color(0.32, 0.72, 0.72, 0.8)
const END_PANEL_INNER_BORDER := Color(0.32, 0.72, 0.72, 0.28)
const END_PANEL_SEPARATOR := Color(0.32, 0.72, 0.72, 0.38)
const END_PANEL_ACCENT := Color(1.0, 0.8, 0.0, 0.95)
const END_PANEL_HEADER_HEIGHT := 52.0
const END_PANEL_FOOTER_HEIGHT := 84.0
const END_PANEL_CORNER_SIZE := 6.0
## Le cadre s'arrête au-dessus des noms de modules (sous le panneau, comme
## avant) : la bordure ne coupe pas les deux lignes de noms.
const END_PANEL_BOTTOM_TRIM := 10.0

## Animation de la ligne « choisissez une amélioration » : seul le pouls
## d'opacité de la seconde flèche dépend du temps ; aucun frame de texture.
const WIN_TIME_STEP := 1.0 / 60.0

## LevelCongrats / win_panel (objet 133 de l'APK).
const WIN_MODULE_SCALE := 0.8
const WIN_MODULE_ROTATION := -PI / 2.0  # -90°


## Cartes de récompense (mode remplacement, hors panneau LevelCongrats).
## La barre de PV statique du module est sautée (comme la boutique et le vol).
const HEALTH_BAR_OFFSET := Vector2(-18, 0)
const HEALTH_BAR_SCALE := Vector2(1, 1.5)

## Slot de récompense du panneau de victoire.
const WIN_SLOT_TINT := Color(1, 1, 1, 0.95)
const WIN_ARROW_TINT := Color(1, 1, 1, 0.7)
const WIN_HIGHLIGHT_PULSE_BASE := 0.57
const WIN_HIGHLIGHT_PULSE_AMPLITUDE := 0.2
const WIN_HIGHLIGHT_PULSE_SPEED := 4.0
const WIN_ARROW_OUTLINE := Color(0.03, 0.06, 0.08, 0.9)
const WIN_ARROW_FILL := Color(0.82, 0.9, 0.92, 1.0)
const WIN_BUTTON_FILL := Color(0.05, 0.36, 0.16, 0.96)
const WIN_BUTTON_FILL_HOVER := Color(0.08, 0.52, 0.23, 0.98)
const WIN_BUTTON_BORDER := Color(0.55, 0.95, 0.65, 0.95)
const WIN_BUTTON_BORDER_HOVER := Color(0.82, 1.0, 0.84, 1.0)
const WIN_BUTTON_INNER_BORDER := Color(0.3, 0.75, 0.42, 0.45)
const WIN_BUTTON_GLOW := Color(0.35, 1.0, 0.65, 0.22)
const WIN_BUTTON_ACCENT := Color(1.0, 0.8, 0.0, 0.95)
const WIN_BUTTON_CHECK := Color(0.94, 1.0, 0.95, 0.98)
## Le nom du module contient déjà son niveau (« FUSIL RIFFLE (niveau 2) ») :
## une seule ligne suffit, la seconde « Niveau 2 » faisait doublon.
const WIN_NAME_OFFSET := Vector2(-90, 55)
const WIN_NAME_WIDTH := 180.0
const WIN_NAME_SIZE := 9
const WIN_NAME_COLOR := Color(0.94, 0.96, 1.0, 0.96)


## Rectangle de l'image complète (marges transparentes du PNG comprises).
static func fuel_reserve_rect() -> Rect2:
	return Rect2(FUEL_RESERVE_CENTER - FUEL_RESERVE_IMAGE_SIZE / 2.0,
		FUEL_RESERVE_IMAGE_SIZE)


## Rectangle réellement visible du cadre, en coordonnées écran.
static func fuel_reserve_visible_rect() -> Rect2:
	return Rect2(fuel_reserve_rect().position
		+ FUEL_RESERVE_VISIBLE_SOURCE_RECT.position * FUEL_RESERVE_DRAW_SCALE,
		FUEL_RESERVE_VISIBLE_SOURCE_RECT.size * FUEL_RESERVE_DRAW_SCALE)


## Fenêtre utile du cadre, en coordonnées écran.
static func fuel_reserve_window() -> Rect2:
	return Rect2(fuel_reserve_rect().position
		+ FUEL_RESERVE_WINDOW_PIXELS.position * FUEL_RESERVE_DRAW_SCALE,
		FUEL_RESERVE_WINDOW_PIXELS.size * FUEL_RESERVE_DRAW_SCALE)


## Fenêtre après retrait de la bordure intérieure, utilisée pour le fond et le
## remplissage afin que les deux restent alignés.
static func fuel_reserve_inner_window() -> Rect2:
	return fuel_reserve_window().grow(-FUEL_RESERVE_WINDOW_INSET)


## Partie remplie de la fenêtre : le carburant monte depuis le bas.
static func fuel_reserve_fill_rect(ratio: float) -> Rect2:
	var window := fuel_reserve_inner_window()
	var fill_height := window.size.y * clampf(ratio, 0.0, 1.0)
	return Rect2(window.position.x, window.end.y - fill_height,
		window.size.x, fill_height)


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func back_rect() -> Rect2:
	return UIGeometry.rect("gameHud", "BACK_RECT")


static func pause_rect() -> Rect2:
	## Bouton pause du HUD, à gauche du bouton retour.
	return UIGeometry.rect("gameHud", "PAUSE_RECT")


static func win_title_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_TITLE_POS")


static func win_ok_rect() -> Rect2:
	return UIGeometry.rect("gameHud", "WIN_OK_RECT")


static func win_reward_btn_left() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_REWARD_BTN_LEFT")


static func win_reward_btn_right() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_REWARD_BTN_RIGHT")


static func win_reward_btn_rect_size() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_REWARD_BTN_RECT_SIZE")


static func win_module_left_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_MODULE_LEFT_POS")


static func win_module_right_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_MODULE_RIGHT_POS")


static func win_arrow_left_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_ARROW_LEFT_POS")


static func win_arrow_right_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_ARROW_RIGHT_POS")


static func win_highlight_left_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_HIGHLIGHT_LEFT_POS")


static func win_highlight_right_pos() -> Vector2:
	return UIGeometry.vector("gameHud", "WIN_HIGHLIGHT_RIGHT_POS")


## Rectangle de sélection d'un bouton de récompense (centré sur sa position).
static func reward_btn_rect(at: Vector2) -> Rect2:
	var size := win_reward_btn_rect_size()
	return Rect2(at - size / 2.0, size)


## Emplacements des deux slots, dans l'ordre (gauche, droite).
static func win_slot(index: int) -> Dictionary:
	var positions := [
		{"module": win_module_left_pos(), "arrow": win_arrow_left_pos(),
			"highlight": win_highlight_left_pos(), "button": win_reward_btn_left()},
		{"module": win_module_right_pos(), "arrow": win_arrow_right_pos(),
			"highlight": win_highlight_right_pos(), "button": win_reward_btn_right()},
	]
	return positions[index] if index >= 0 and index < positions.size() else {}


## Bandeau d'environnement : petit encart en haut à gauche, hors du bandeau
## de vague et du panneau d'alerte. Le pointeur d'objectif l'évite. Les
## libellés viennent de `LevelEnvironment` (EN/FR/RU) et sont mesurés par
## `--verify-game`. Aucune texture n'est ajoutée.
const ENV_BADGE_RECT := Rect2(8, 8, 168, 30)
const ENV_BADGE_ICON := Vector2(22, 23)
const ENV_BADGE_TEXT_X := 36.0
const ENV_BADGE_TEXT_WIDTH := 132.0
const ENV_BADGE_NAME_SIZE := 10
const ENV_BADGE_STATUS_SIZE := 8
const ENV_INTRO_PANEL := Rect2(205, 42, 410, 26)
const ENV_INTRO_POSITION := Vector2(212, 59)
const ENV_INTRO_WIDTH := 396.0
const ENV_INTRO_SIZE := 11
const ENV_INTRO_MIN_SIZE := 8
const ENV_INTRO_FADE_FRAMES := 36.0
