class_name GameUI
extends Control
## Interface de partie et écrans de fin.
##
## Le HUD reprend les éléments réellement présents dans l'objet `UIpanel` de la
## scène `level1` : compteur de cristaux (750/18), bouton retour (780/447),
## jauge de carburant (801/386, 801/400, 804/383) et joystick (70/412).
## La vie n'est PAS une barre globale dans l'original : chaque module porte sa
## barre de PV, dessinée par GameView. Les boucliers sont des modules et sont
## donc représentés par leurs propres PV.
##
## Le panneau de victoire reproduit `LevelCongrats` / `win_panel` (objet 133)
## extrait de l'APK : fond MSlice9, bilan, une ou deux cartes de récompense
## (module tourné -90°) et bouton de validation.

const BACK_RECT := Rect2(748, 421, 64, 52)
const POINTER_TEXTURE := 98
const CRYSTAL_TEXTURE := 131
const BACK_TEXTURE := 100
const JOYSTICK_TEXTURE := 32
const FUEL_TOP := 114
const FUEL_BAR := 112
const FUEL_CAP := 113
## Bouton d'extraction de la Faille, entre le HUD de gauche et les cristaux.
## Le panneau de cristaux commence vers x=666 : le bouton s'arrête à 648 pour
## garder une marge visible, même à l'échelle 1x du stage.
const FARM_EXTRACT_RECT := Rect2(536, 12, 112, 34)

# LevelCongrats / win_panel : rectangle de contenu unique, centré sur la
# scène (410, 240). Le dessin et les zones cliquables (game_screen) dérivent
# tous de ces constantes, donc ils ne peuvent pas se désaligner.
const WIN_PANEL_RECT := Rect2(158, 70, 504, 340)
const WIN_OK_RECT := Rect2(380, 316, 60, 52)
const WIN_REWARD_BTN_RECT_SIZE := Vector2(60, 52)
# Les cartes restent dans la zone sombre du panneau (bord intérieur bas à
# ~383) : leur bas à 380 ne recouvre jamais le cadre clair.
const WIN_CARD_SIZE := Vector2(210, 160)
const WIN_CARD_TOP_LEFT := Vector2(182, 220)
const WIN_CARD_TOP_RIGHT := Vector2(428, 220)
## Contenu d'une carte, mesuré depuis son haut : tout suit la carte.
const WIN_CARD_ICON_Y := 36.0
const WIN_CARD_NAME_Y := 78.0
const WIN_CARD_LEVEL_Y := 91.0
const WIN_CARD_BUTTON_Y := 122.0
const WIN_MODULE_SCALE := 0.7
const WIN_MODULE_ROTATION := -PI / 2.0  # -90°
const WIN_SLICE9_ANIM := 10
const WIN_BTN_ANIM := 144

var controller: GameController = null
var mouse_position := Vector2.ZERO
var reward_options: Array = []
var farm_confirm := false
var reward_error := ""
var _flash := 0.0
var _fuel_alert_timer := 0.0

# Animation du panneau de fin (halo des cartes, bouton au survol).
var _win_time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)
	set_process(true)


func set_controller(value: GameController) -> void:
	controller = value
	queue_redraw()


func set_reward_options(options: Array) -> void:
	# Référence partagée avec GameScreen : dessin, survol et clic lisent la
	# même liste, ils ne peuvent pas diverger.
	reward_options = options
	queue_redraw()


func set_reward_error(message: String) -> void:
	reward_error = message
	queue_redraw()


func reset_win_time() -> void:
	_win_time = 0.0
	# Une erreur de la partie précédente ne doit pas réapparaître ici.
	reward_error = ""


func show_fuel_alert() -> void:
	_fuel_alert_timer = 4.0
	queue_redraw()


func _process(delta: float) -> void:
	_flash += delta
	if _fuel_alert_timer > 0.0:
		_fuel_alert_timer = maxf(0.0, _fuel_alert_timer - delta)
	if controller != null:
		queue_redraw()


func _draw() -> void:
	if controller == null:
		return
	_draw_hud()
	_draw_wave_banner()
	if _fuel_alert_timer > 0.0:
		_draw_fuel_alert()
	if controller.state.is_finished():
		_draw_end_panel()


func _draw_hud() -> void:
	_draw_crystals()
	_draw_fuel()
	_draw_back_button()
	if OS.has_feature("mobile"):
		_draw_joystick()
	if controller.farm_mode:
		_draw_farm_hud()
	else:
		_draw_objective_pointer()


func _draw_farm_hud() -> void:
	var farm := controller.enemies.farm if controller.enemies != null else null
	if farm == null:
		return
	var panel := Rect2(12, 12, 286, 54)
	draw_rect(panel, Color(0.035, 0.07, 0.11, 0.9), true)
	draw_rect(panel, Color(0.38, 0.9, 0.78, 0.55), false, 1.0)
	var font := HangarAssets.font()
	var headline := "FAILLE  ·  PRÉPARATION"
	if farm.wave > 0:
		headline = "FAILLE  ·  VAGUE %02d" % farm.wave
	draw_string(font, Vector2(22, 30), headline,
		HORIZONTAL_ALIGNMENT_LEFT, 266, 12, Color(0.78, 0.98, 0.9, 0.98))
	draw_string(font, Vector2(22, 47), "SÉRIE x%d  ·  BUTIN %d" % [farm.combo,
		int(farm.pending_crystals) + controller.environment.crystals_collected],
		HORIZONTAL_ALIGNMENT_LEFT, 266, 10, Color(0.72, 0.86, 0.92, 0.9))
	if farm.phase == "prep":
		draw_string(font, Vector2(22, 59), "DÉPART DANS %d" % ceili(farm.timer / 60.0),
			HORIZONTAL_ALIGNMENT_LEFT, 266, 8, Color(1.0, 0.78, 0.46, 0.86))
	elif farm.phase == "intermission":
		draw_string(font, Vector2(22, 59), "PRÊT POUR LA VAGUE SUIVANTE",
			HORIZONTAL_ALIGNMENT_LEFT, 266, 8, Color(0.48, 0.92, 0.72, 0.86))
	_draw_farm_extract_button()


func _draw_farm_extract_button() -> void:
	## Le bouton n'apparaît que pendant une vague : on ne peut pas extraire
	## depuis l'écran de fin, et un clic ne doit pas doubler la sortie.
	if not controller.farm_can_extract():
		return
	var hovered := FARM_EXTRACT_RECT.has_point(mouse_position)
	draw_rect(FARM_EXTRACT_RECT, Color(0.16, 0.11, 0.05, 0.95) if not hovered
		else Color(0.32, 0.22, 0.08, 0.98), true)
	draw_rect(FARM_EXTRACT_RECT, Color(1.0, 0.72, 0.34, 0.95 if hovered else 0.65),
		false, 1.0)
	draw_string(HangarAssets.font(), FARM_EXTRACT_RECT.position + Vector2(0, 22),
		"CONFIRMER" if farm_confirm else "EXTRAIRE",
		HORIZONTAL_ALIGNMENT_CENTER, FARM_EXTRACT_RECT.size.x, 11,
		Color(1.0, 0.9, 0.66, 0.98))
	draw_string(HangarAssets.font(), FARM_EXTRACT_RECT.position + Vector2(0, 32),
		"CLIQUER À NOUVEAU" if farm_confirm else "100 % DU BUTIN",
		HORIZONTAL_ALIGNMENT_CENTER, FARM_EXTRACT_RECT.size.x, 6,
		Color(1.0, 0.78, 0.46, 0.78))


func set_farm_confirm(value: bool) -> void:
	if farm_confirm == value:
		return
	farm_confirm = value
	queue_redraw()


func _draw_crystals() -> void:
	var icon := HangarAssets.texture(CRYSTAL_TEXTURE)
	if icon != null:
		_draw_centered(icon, Vector2(750, 18), 0.0, Vector2.ONE, Color(1, 1, 1, 0.95))
	draw_string(HangarAssets.font(), Vector2(735, 23),
		str(controller.crystals_display()), HORIZONTAL_ALIGNMENT_RIGHT, 62, 13,
		Color(0.6, 0.74, 1.0, 1.0))


func _draw_wave_banner() -> void:
	if controller.enemies == null:
		return
	if controller.enemies.wave_banner_frames <= 0:
		return
	var alpha := minf(1.0, float(controller.enemies.wave_banner_frames) / 30.0)
	draw_string(HangarAssets.font(), Vector2(410, 94),
		controller.enemies.wave_banner, HORIZONTAL_ALIGNMENT_CENTER, 220, 15,
		Color(1, 0.62, 0.5, alpha))


func _draw_fuel() -> void:
	var ship := controller.ship
	var total := float(maxi(1, ship.total_fuel))
	var ratio := clampf(ship.current_fuel / total, 0.0, 1.0)
	var top := HangarAssets.texture(FUEL_TOP, controller.state.time_frames / 5 % 8)
	var bar := HangarAssets.texture(FUEL_BAR)
	var cap := HangarAssets.texture(FUEL_CAP)
	if ratio > 0.0:
		if top != null:
			_draw_centered(top, Vector2(801, 412.0 - 58.0 * ratio), 0.0,
				Vector2(1, minf(1.0, ratio * 10.0)), Color(1, 1, 1, 1))
		if bar != null:
			_draw_centered(bar, Vector2(801, 412.0 - 27.0 * ratio), 0.0,
				Vector2(1, 13.5 * ratio), Color(1, 1, 1, 0.9))
	if cap != null:
		_draw_centered(cap, Vector2(804, 383), 0.0, Vector2.ONE, Color(1, 1, 1, 1))
	if ratio < 0.18:
		var alpha := 0.35 + 0.35 * sin(_flash * 7.0)
		draw_string(HangarAssets.font(), Vector2(782, 430), DataStore.get_text("FUEL", "default"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.55, 0.3, alpha))


func _draw_fuel_alert() -> void:
	var alpha := minf(1.0, _fuel_alert_timer / 0.4)
	draw_rect(Rect2(190, 158, 440, 84), Color(0.04, 0.07, 0.1, 0.94 * alpha), true)
	draw_rect(Rect2(190, 158, 440, 84), Color(1.0, 0.48, 0.3, 0.65 * alpha), false, 1.0)
	draw_string(HangarAssets.font(), Vector2(206, 180),
		DataStore.get_text("MECHANIC", "default"), HORIZONTAL_ALIGNMENT_LEFT, 408, 14,
		Color(1.0, 0.78, 0.48, alpha))
	draw_multiline_string(HangarAssets.font(), Vector2(206, 202),
		DataStore.get_text("MECHANIC_F", "default"), HORIZONTAL_ALIGNMENT_LEFT, 408, 11, 2,
		Color(0.9, 0.9, 0.86, alpha))


func _draw_back_button() -> void:
	var texture := HangarAssets.texture(BACK_TEXTURE)
	if texture == null:
		return
	var hovered := BACK_RECT.has_point(mouse_position)
	if hovered:
		draw_circle(BACK_RECT.get_center(), 29.0, Color(0.32, 0.9, 0.7, 0.25))
	_draw_centered(texture, BACK_RECT.get_center(), 0.0,
		Vector2.ONE * (1.06 if hovered else 1.0),
		Color(1, 1, 1, 1.0 if hovered else 0.82))


func _draw_joystick() -> void:
	var texture := HangarAssets.texture(JOYSTICK_TEXTURE)
	if texture == null:
		return
	var tint := Color(1, 1, 1, 1.0)
	var center := Vector2(70, 412)
	_draw_centered(texture, center, 0.0, Vector2.ONE, tint)
	if controller.pointer_down and controller.pointer.x < 210.0 and controller.pointer.y > 330.0:
		var offset := (controller.pointer - center).limit_length(46.0)
		draw_circle(center + offset, 14, Color(0.4, 0.92, 0.7, 0.42))
		draw_arc(center + offset, 14, 0.0, TAU, 24, Color(0.7, 1, 0.85, 0.9), 1.5)


func _draw_objective_pointer() -> void:
	var objective := controller.objective
	if objective.activated and objective.hp <= 0:
		return
	var screen := objective.position - controller.camera
	var direction := (screen - Vector2(410, 240))
	if direction.length_squared() < 0.001:
		direction = Vector2.UP
	var inside := screen.x > 30 and screen.x < 790 and screen.y > 40 and screen.y < 430
	var marker := screen if inside else Vector2(410, 240) + direction.normalized() * 190.0
	marker.x = clampf(marker.x, 30, 790)
	marker.y = clampf(marker.y, 42, 426)
	var texture := HangarAssets.texture(POINTER_TEXTURE)
	if texture != null:
		_draw_centered(texture, marker, direction.angle(),
			Vector2(0.75, 0.75), Color(1, 0.45, 0.38, 0.74))
	var distance := int(controller.ship.position.distance_to(objective.position) / 50.0)
	draw_string(HangarAssets.font(), marker + Vector2(-18, 30), str(distance),
		HORIZONTAL_ALIGNMENT_CENTER, 36, 10, Color(1, 0.76, 0.62, 0.82))


func _draw_end_panel() -> void:
	if controller.farm_mode:
		_draw_farm_end_panel()
		return
	var won := controller.state.phase == GameState.Phase.WON
	var font := HangarAssets.font()
	# Cadencé au dessin (1/60 s par image) et non à l'horloge : les rendus de
	# référence restent identiques d'une exécution à l'autre.
	_win_time += 1.0 / 60.0

	# Voile : le niveau reste lisible derrière, le panneau prend le dessus.
	draw_rect(Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE)),
		Color(0.01, 0.02, 0.04, 0.74))

	# Panneau : l'image d'origine `Pic_panel`, étirée sur le rectangle de
	# contenu. Tout le texte tient dans cette zone sombre ; aucune icône ne le
	# croise (l'ancien tracé utilisait `Pic_fill_black` comme titre et
	# recouvrait le panneau d'un rectangle noir).
	var panel := HangarAssets.texture(WIN_SLICE9_ANIM)
	if panel != null:
		draw_texture_rect(panel, WIN_PANEL_RECT, false, Color(1, 1, 1, 0.97))

	var title := "NIVEAU TERMINÉ" if won else "VAISSEAU DÉTRUIT"
	var title_color := Color(1.0, 0.58, 0.48)
	if won:
		title_color = Color(0.62, 1.0, 0.82)
	draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 112), title,
		HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 20, title_color)
	draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 132),
		"SECTEUR %02d  ·  %s" % [controller.state.level_number, _format_time()],
		HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 10,
		Color(0.62, 0.76, 0.86, 0.92))
	draw_line(Vector2(WIN_PANEL_RECT.position.x + 42.0, 144.0),
		Vector2(WIN_PANEL_RECT.end.x - 42.0, 144.0),
		Color(0.35, 0.72, 0.68, 0.4), 1.0)

	# Bilan : trois lignes courtes sur toute la largeur du panneau. La
	# dernière finit à y=194 et les cartes commencent à 220, donc les deux ne
	# se croisent jamais, quelle que soit la longueur des textes.
	var alive := controller.ship.alive_modules().size()
	var summary := [
		"Modules %d / %d   ·   Ressources %d" % [alive,
			controller.ship.modules.size(),
			controller.environment.resources_stored],
	]
	if won:
		summary.append("Cristaux %d   ·   Récompense +%d" % [
			controller.crystals_display(), controller.state.reward_crystals])
	else:
		# Une défaite ne verse aucune récompense : ne pas afficher un montant
		# qui ne sera jamais crédité.
		summary.append("Cristaux %d   ·   Aucune récompense" %
			controller.crystals_display())
	var grabber_level := 0
	if controller.ship.source_state != null:
		grabber_level = int(controller.ship.source_state.pending_reward.get(
			"grabber", 0))
	if grabber_level > 0:
		summary.append("%s %d débloqué  ·  à acheter au hangar" % [
			ProgressRules.module_name(25, 0), grabber_level])
	else:
		summary.append("Cœur alien détruit" if won else "Dernière cabine détruite")
	for index in range(summary.size()):
		draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 164 + index * 15),
			summary[index], HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x,
			11, Color(0.84, 0.92, 0.96, 0.94))

	if reward_options.is_empty():
		if not won:
			# Un filet sous le bilan : la zone vide de la défaite reste
			# structurée, sans inventer un contenu qui n'existe pas.
			draw_line(Vector2(WIN_PANEL_RECT.position.x + 42.0, 212.0),
				Vector2(WIN_PANEL_RECT.end.x - 42.0, 212.0),
				Color(0.35, 0.72, 0.68, 0.4), 1.0)
			draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 260),
				"Le vaisseau a été détruit : aucune amélioration à choisir.",
				HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 10,
				Color(0.9, 0.72, 0.6, 0.9))
		if not reward_error.is_empty():
			draw_string(font, Vector2(WIN_PANEL_RECT.position.x,
				282 if not won else 260), reward_error,
				HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 9,
				Color(1.0, 0.68, 0.48, 0.95))
		# Défaite : le bouton ramène au hangar, autant l'annoncer.
		_draw_end_button(font, "CONTINUER" if won else "RETOUR AU HANGAR")
		return

	# La consigne sert aussi de ligne d'erreur : elle reste au-dessus des
	# cartes, jamais sur le cadre du panneau.
	var caption := "CHOISISSEZ UNE AMÉLIORATION"
	var caption_color := Color(0.66, 0.95, 0.8, 0.95)
	if not reward_error.is_empty():
		caption = reward_error
		caption_color = Color(1.0, 0.68, 0.48, 0.95)
	draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 212), caption,
		HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 10, caption_color)
	# Une seule récompense : carte centrée ; deux : côte à côte. Le rectangle
	# vient de `reward_card_rect`, le même que celui testé par game_screen.
	var count := reward_options.size()
	for index in range(mini(2, count)):
		_draw_win_reward_slot(index, reward_card_rect(index, count))


func _draw_end_button(font: Font, label := "CONTINUER") -> void:
	## Bouton unique quand il n'y a rien à choisir (défaite, niveau sans
	## récompense, sortie de Faille). Même géométrie que le clic (WIN_OK_RECT).
	var hovered := WIN_OK_RECT.has_point(mouse_position)
	var btn := HangarAssets.texture(WIN_BTN_ANIM, 1 if hovered else 0)
	if hovered:
		draw_rect(WIN_OK_RECT.grow(4.0), Color(0.35, 1.0, 0.7, 0.22), true)
	if btn != null:
		_draw_centered(btn, WIN_OK_RECT.get_center(), 0.0,
			Vector2.ONE * (1.05 if hovered else 1.0), Color.WHITE)
	draw_string(font, Vector2(WIN_PANEL_RECT.position.x, 376), label,
		HORIZONTAL_ALIGNMENT_CENTER, WIN_PANEL_RECT.size.x, 9,
		Color(0.72, 0.88, 0.94, 0.92))


func _draw_farm_end_panel() -> void:
	## Panneau de fin dédié : aucune planète, aucun choix de module, aucune
	## récompense de campagne. Le joueur voit exactement ce qui a été bancarisé.
	draw_rect(Rect2(0, 0, 820, 480), Color(0.015, 0.025, 0.045, 0.86))
	var slice9_tex := HangarAssets.texture(WIN_SLICE9_ANIM)
	if slice9_tex != null:
		draw_texture_rect(slice9_tex, WIN_PANEL_RECT, false,
			Color(1, 1, 1, 0.94))
	var font := HangarAssets.font()
	var result := controller.farm_result
	var extracted := bool(result.get("extracted", false))
	var abandoned := bool(result.get("abandoned", false))
	var title := "VAISSEAU DÉTRUIT"
	if extracted:
		title = "EXTRACTION RÉUSSIE"
	elif abandoned:
		title = "FAILLE QUITTÉE"
	var title_color := Color(0.55, 1.0, 0.78) if extracted else Color(1.0, 0.55, 0.42)
	draw_string(font, Vector2(210, 120), title, HORIZONTAL_ALIGNMENT_CENTER, 400, 23,
		title_color)
	draw_string(font, Vector2(210, 142), "FAILLE DE CRISTAUX  ·  HORS CAMPAGNE",
		HORIZONTAL_ALIGNMENT_CENTER, 400, 9, Color(0.56, 0.72, 0.8, 0.9))
	var wave_value := int(result.get("wave", 0))
	var banked := int(result.get("crystals", 0))
	var salvage := int(result.get("salvage", 100))
	var best_combo := int(result.get("maxCombo", 0))
	var lines := [
		"Vague atteinte : %d" % wave_value,
		"Meilleure série : x%d" % best_combo,
		"Cristaux encaissés : %d" % banked,
		"Butin conservé : %d %%" % salvage,
	]
	for index in range(lines.size()):
		draw_string(font, Vector2(240, 176 + index * 20), lines[index],
			HORIZONTAL_ALIGNMENT_CENTER, 340, 13, Color(0.86, 0.94, 0.96, 0.95))
	if abandoned:
		draw_string(font, Vector2(214, 268),
			"Abandon : la moitié du butin non extrait est perdue.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.65, 0.48, 0.9))
	elif not extracted:
		draw_string(font, Vector2(214, 268),
			"La moitié du butin non extrait est perdue.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(1.0, 0.65, 0.48, 0.9))
	else:
		draw_string(font, Vector2(214, 268),
			"Le butin est à l'abri. Reviens quand tu veux.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 10, Color(0.55, 0.92, 0.72, 0.9))
	if bool(result.get("saveFailed", false)):
		draw_string(font, Vector2(214, 286),
			"Sauvegarde impossible : le butin reste affiché mais n'est pas garanti.",
			HORIZONTAL_ALIGNMENT_CENTER, 392, 8, Color(1.0, 0.55, 0.42, 0.95))
	_draw_end_button(font, "RETOUR À LA FAILLE")


static func reward_card_rect(index: int, count: int) -> Rect2:
	## Rectangle d'une carte de récompense : centrée quand il n'y a qu'une
	## proposition, côte à côte sinon. C'est l'unique source de géométrie pour
	## le dessin, le survol et le clic (`game_screen`).
	var origin := WIN_CARD_TOP_LEFT
	if count <= 1:
		origin = Vector2(WIN_PANEL_RECT.get_center().x - WIN_CARD_SIZE.x / 2.0,
			WIN_CARD_TOP_LEFT.y)
	elif index > 0:
		origin = WIN_CARD_TOP_RIGHT
	return Rect2(origin, WIN_CARD_SIZE)


static func reward_button_rect(index: int, count: int) -> Rect2:
	var card := reward_card_rect(index, count)
	return Rect2(card.get_center().x - WIN_REWARD_BTN_RECT_SIZE.x / 2.0,
		card.position.y + WIN_CARD_BUTTON_Y - WIN_REWARD_BTN_RECT_SIZE.y / 2.0,
		WIN_REWARD_BTN_RECT_SIZE.x, WIN_REWARD_BTN_RECT_SIZE.y)


func _draw_win_reward_slot(index: int, card: Rect2) -> void:
	## Une carte de récompense : icône du module, nom, niveau proposé et bouton
	## de choix. Toute la carte est cliquable, comme elle réagit au survol.
	var option: Dictionary = reward_options[index]
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	var hovered := card.has_point(mouse_position)
	var btn_pos := reward_button_rect(index, reward_options.size()).get_center()
	var pulse := 0.5 + 0.5 * sin(_win_time * 3.0 + float(index) * 1.7)
	var accent := Color(0.36, 0.95, 0.72)
	var icon_center := Vector2(card.get_center().x,
		card.position.y + WIN_CARD_ICON_Y)

	draw_rect(card, Color(0.05, 0.1, 0.14, 0.92), true)
	draw_rect(card, Color(accent.r, accent.g, accent.b,
		0.9 if hovered else 0.28 + 0.12 * pulse), false,
		2.0 if hovered else 1.0)
	draw_circle(icon_center, 28.0,
		Color(0.3, 0.9, 0.7, 0.05 + 0.05 * pulse))

	# Aperçu du module, tourné comme en vol (canon vers le haut).
	if controller != null and controller.ship.source_state != null:
		var module := controller.ship.source_state.catalog.make_module(type_id, level)
		if module != null:
			for value in HangarAssets.module_layers(module,
					controller.ship.source_state.ship_level):
				var layer: Dictionary = value
				var texture: Texture2D = layer.get("texture", null)
				if texture == null:
					continue
				var texture_size := HangarAssets.display_size(texture)
				var layer_scale: Vector2 = layer.get("scale", Vector2.ONE)
				var icon_offset: Vector2 = layer.get("offset", Vector2.ZERO)
				# La barre de PV statique du module n'a rien à faire ici.
				if icon_offset == Vector2(-18, 0) and layer_scale == Vector2(1, 1.5):
					continue
				draw_set_transform(icon_center, WIN_MODULE_ROTATION,
					Vector2(WIN_MODULE_SCALE, WIN_MODULE_SCALE) * layer_scale)
				draw_texture_rect(texture, Rect2(-texture_size / 2.0, texture_size),
					false, Color(1, 1, 1, 0.96))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var font := HangarAssets.font()
	draw_string(font, Vector2(card.position.x,
		card.position.y + WIN_CARD_NAME_Y),
		ProgressRules.module_name(type_id, 0), HORIZONTAL_ALIGNMENT_CENTER,
		card.size.x, 11, Color(0.94, 0.97, 1.0, 0.97))
	draw_string(font, Vector2(card.position.x,
		card.position.y + WIN_CARD_LEVEL_Y),
		_reward_level_text(type_id, level), HORIZONTAL_ALIGNMENT_CENTER,
		card.size.x, 9, Color(0.62, 0.9, 0.78, 0.95))

	var btn_tex := HangarAssets.texture(WIN_BTN_ANIM, 1 if hovered else 0)
	if hovered:
		draw_rect(Rect2(btn_pos - WIN_REWARD_BTN_RECT_SIZE / 2.0,
			WIN_REWARD_BTN_RECT_SIZE).grow(4.0),
			Color(0.35, 1.0, 0.7, 0.22), true)
	if btn_tex != null:
		_draw_centered(btn_tex, btn_pos, 0.0,
			Vector2.ONE * (1.05 if hovered else 1.0), Color.WHITE)


func _reward_level_text(type_id: int, level: int) -> String:
	## LevelCongrats montrait le module actuel puis le module amélioré ; ici,
	## une seule ligne dit d'où l'on part et où l'on arrive.
	var current := 0
	if controller != null and controller.ship.source_state != null:
		current = ProgressRules.max_unlocked(controller.ship.source_state, type_id)
	if current <= 0:
		return "NOUVEAU MODULE  ·  NIVEAU %d" % level
	if current == level:
		return "NIVEAU %d" % level
	# Pas de flèche Unicode : la police bitmap du jeu n'a pas le glyphe.
	return "NIVEAU %d  (ACTUEL %d)" % [level, current]



func _format_time() -> String:
	var seconds := int(controller.state.time_frames / 60.0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func _draw_centered(texture: Texture2D, at: Vector2, rotation: float,
		scale_value: Vector2, tint: Color) -> void:
	if texture == null:
		return
	var natural := HangarAssets.display_size(texture)
	draw_set_transform(at, rotation, scale_value)
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
