@tool
extends Control
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
## Portail de la Faille, route `farm`.
##
## C'est un écran à part : il ne figure pas sur la carte des planètes et ne
## modifie ni `current_level`, ni les étoiles terminées. Il sert de sas entre le
## hangar et le niveau ouvert infini, avec les règles économiques visibles
## avant de risquer le butin.
##
## FarmRun est chargé par `preload`, pas par `class_name` : une classe globale
## Godot n'est enregistrée que dans `.godot/global_script_class_cache.cfg`,
## absent d'un export PCK, donc introuvable au chargement (même piège que
## `docs/UI-SCREEN-PATTERN.md`).

const FARM_RUN := preload("res://scripts/game/farm_run.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
const BACK_RECT := Rect2(28, 428, 112, 30)
const LAUNCH_RECT := Rect2(518, 404, 266, 48)
const TITLE_RECT := Rect2(44, 30, 474, 58)
const LEFT_CARD := Rect2(44, 102, 330, 278)
const RIGHT_CARD := Rect2(398, 102, 378, 278)
const BEST_RECT := Rect2(626, 26, 150, 54)
const BADGE_RECT := Rect2(44, 84, 148, 16)

var state: ShipState = null
var mouse_position := Vector2.ZERO
var notice := ""
var _stage: Control = null
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH
var _hover := ""
var _press := ""
var _touch_active := false
var _clock := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if Engine.is_editor_hint():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
	else:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	if Engine.is_editor_hint():
		# Aperçu statique dans l'éditeur : le portail se voit sans lancer le jeu.
		state = ShipState.create_default(ModuleCatalog.new())
		set_process(false)
		queue_redraw()
		return
	set_process(true)


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color("050912")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Le portail dessine son contenu dans `_draw()` sur la racine. Sans cela,
	# l'aplat de lettrage, enfant de la racine, passerait au-dessus et masquerait
	# tout le portail (bug visible uniquement au rendu, pas dans les tests).
	background.show_behind_parent = true
	add_child(background)
	_stage = Control.new()
	_stage.name = "FarmStage"
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	add_child(_stage)


func _layout_stage() -> void:
	if _stage != null:
		STAGE_LAYOUT.apply(_stage, size)
		queue_redraw()


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	# Les frames qui precedent `setup()` ont deja fait courir l'horloge avec
	# des deltas reels. On la remet a zero : l'anneau garde la meme pose dans
	# chaque capture, sinon farm.png change d'un rendu a l'autre.
	if _render_mode:
		_clock = 0.0
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	if params.has("state") and params["state"] is ShipState:
		state = params["state"]
	else:
		var catalog := ModuleCatalog.new()
		state = ShipState.new(catalog)
		if not state.load_from_file(_save_path) or state.modules.is_empty():
			state = ShipState.create_default(catalog)
	if not _render_mode:
		Audio.enter_scene("mainMenu")
	set_process(not _render_mode)
	queue_redraw()


func get_state() -> ShipState:
	return state


func handle_back() -> bool:
	if _render_mode or state == null:
		return false
	if not state.save_to_file(_save_path):
		push_warning("[Farm] sauvegarde impossible : %s" % state.error)
	Audio.stop_music()
	Router.goto("hangar", {"state": state, "savePath": _save_path})
	return true


func handle_app_pause() -> void:
	if not _render_mode and state != null:
		state.save_to_file(_save_path)


func button_rects() -> Array:
	return [BACK_RECT, LAUNCH_RECT]


func launch_params() -> Dictionary:
	## Paramètres exacts transmis à `GameScreen`. Exposés pour que la suite
	## vérifie le contrat de lancement sans faire naviguer le routeur.
	return {
		"state": state,
		"savePath": _save_path,
		"farm": true,
		"farmSeed": 1337 + state.farm_runs * 7919 if state != null else 1337,
		"returnRoute": "farm",
	}


func _process(delta: float) -> void:
	if _render_mode:
		return
	_clock += delta
	queue_redraw()


func _draw() -> void:
	if _stage == null:
		return
	# Le dessin est fait dans le stage : le HUD et les cartes suivent le même
	# cadrage 820 x 480 que le reste du jeu.
	draw_set_transform(_stage.position, 0.0, _stage.scale)
	_draw_background()
	_draw_header()
	_draw_cards()
	_draw_footer()
	_draw_notice()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE)), Color("#050912"))
	# Nébuleuse : trois disques larges, sans texture externe, dans une palette
	# violet/cyan qui distingue la Faille des planètes.
	draw_circle(Vector2(650, 90), 190.0, Color(0.18, 0.08, 0.26, 0.38))
	draw_circle(Vector2(742, 205), 150.0, Color(0.08, 0.22, 0.24, 0.24))
	draw_circle(Vector2(115, 430), 180.0, Color(0.08, 0.06, 0.18, 0.42))
	# Champ d'étoiles déterministe : pas de scintillement entre deux frames.
	for index in range(92):
		var x := float((index * 137 + 31) % 820)
		var y := float((index * 83 + 17) % 480)
		var size := 0.7 + float((index * 29) % 13) / 10.0
		var alpha := 0.18 + float((index * 11) % 9) / 18.0
		draw_circle(Vector2(x, y), size, Color(0.72, 0.86, 1.0, alpha))
	# Anneau de la Faille, en haut à droite : une ellipse dessinée en arcs
	# concentriques, animée très lentement pour rester vivante sans distraire.
	var center := Vector2(710, 82)
	var pulse := 1.0 + sin(_clock * 0.9) * 0.035
	for ring in range(5):
		var radius := (42.0 + float(ring) * 13.0) * pulse
		draw_arc(center, radius, -2.7, 0.3, 48,
			Color(0.42, 0.9, 0.92, 0.22 - float(ring) * 0.025), 1.0, true)
	draw_arc(center, 34.0 * pulse, 0.0, TAU, 64,
		Color(0.9, 0.58, 1.0, 0.55), 1.0, true)
	draw_circle(center, 12.0 * pulse, Color(0.92, 0.78, 1.0, 0.3))
	# Halo bas et lignes de sol, pour asseoir les cartes.
	draw_rect(Rect2(0, 392, 820, 88), Color(0.02, 0.05, 0.09, 0.6), true)
	draw_line(Vector2(28, 392), Vector2(792, 392), Color(0.3, 0.68, 0.68, 0.22), 1.0)


func _draw_header() -> void:
	var font := HangarAssets.font()
	draw_string(font, TITLE_RECT.position + Vector2(0, 29), "FAILLE DE CRISTAUX",
		HORIZONTAL_ALIGNMENT_LEFT, TITLE_RECT.size.x, 29, Color(0.86, 0.96, 1.0))
	draw_string(font, TITLE_RECT.position + Vector2(2, 51),
		"FARM INFINI  ·  HORS CAMPAGNE", HORIZONTAL_ALIGNMENT_LEFT,
		TITLE_RECT.size.x, 10, Color(0.54, 0.88, 0.82, 0.9))
	# Badge de mode séparé, lisible avant même de lire les règles.
	_draw_panel(BADGE_RECT, Color(0.08, 0.17, 0.18, 0.92), Color(0.38, 0.88, 0.76, 0.55), 8)
	draw_string(font, BADGE_RECT.position + Vector2(0, 12),
		"MODE SÉPARÉ", HORIZONTAL_ALIGNMENT_CENTER, BADGE_RECT.size.x, 8,
		Color(0.5, 0.94, 0.82, 0.95))
	# Record de la Faille : visible dès le portail, mais sans lien avec les
	# étoiles de campagne.
	_draw_panel(BEST_RECT, Color(0.06, 0.12, 0.16, 0.95), Color(0.3, 0.68, 0.68, 0.45), 10)
	draw_string(font, BEST_RECT.position + Vector2(10, 16), "MEILLEURE VAGUE",
		HORIZONTAL_ALIGNMENT_LEFT, 130, 8, Color(0.56, 0.7, 0.76, 0.9))
	draw_string(font, BEST_RECT.position + Vector2(10, 41),
		"%d" % (state.farm_best_wave if state != null else 0),
		HORIZONTAL_ALIGNMENT_LEFT, 70, 22, Color(0.65, 1.0, 0.88))
	draw_string(font, BEST_RECT.position + Vector2(74, 40),
		"x%d" % (state.farm_best_combo if state != null else 0),
		HORIZONTAL_ALIGNMENT_LEFT, 60, 10, Color(1.0, 0.78, 0.46, 0.9))


func _draw_cards() -> void:
	var font := HangarAssets.font()
	_draw_panel(LEFT_CARD, Color(0.035, 0.08, 0.11, 0.93), Color(0.3, 0.68, 0.68, 0.42), 14)
	_draw_panel(RIGHT_CARD, Color(0.035, 0.08, 0.11, 0.93), Color(0.3, 0.68, 0.68, 0.42), 14)
	# Carte gauche : récit et état du vaisseau.
	draw_string(font, LEFT_CARD.position + Vector2(20, 30), "LA FAILLE",
		HORIZONTAL_ALIGNMENT_LEFT, 290, 15, Color(0.62, 1.0, 0.88))
	draw_multiline_string(font, LEFT_CARD.position + Vector2(20, 56),
		"Une brèche isolée, loin des planètes. Les aliens y arrivent sans fin.\n"
		+ "Reste tant que la série monte, puis extrais-toi avant que la coque cède.",
		HORIZONTAL_ALIGNMENT_LEFT, 290, 11, 4, Color(0.78, 0.88, 0.92, 0.93))
	draw_line(LEFT_CARD.position + Vector2(20, 120),
		LEFT_CARD.position + Vector2(310, 120), Color(0.3, 0.7, 0.7, 0.22), 1.0)
	draw_string(font, LEFT_CARD.position + Vector2(20, 144), "TON VAISSEAU",
		HORIZONTAL_ALIGNMENT_LEFT, 290, 9, Color(0.5, 0.76, 0.8, 0.9))
	var level_text := "NIVEAU %d" % (state.ship_level if state != null else 1)
	draw_string(font, LEFT_CARD.position + Vector2(20, 172), level_text,
		HORIZONTAL_ALIGNMENT_LEFT, 290, 21, Color(0.86, 0.96, 1.0))
	var crystals_text := "%d cristaux" % (state.crystals if state != null else 0)
	draw_string(font, LEFT_CARD.position + Vector2(20, 193), crystals_text,
		HORIZONTAL_ALIGNMENT_LEFT, 290, 11, Color(0.62, 0.8, 0.94, 0.9))
	var runs_text := "Runs : %d  ·  Butin total : %d" % [
		state.farm_runs if state != null else 0,
		state.farm_total_crystals if state != null else 0]
	draw_string(font, LEFT_CARD.position + Vector2(20, 211), runs_text,
		HORIZONTAL_ALIGNMENT_LEFT, 290, 9, Color(0.52, 0.66, 0.72, 0.9))
	_draw_validation_line(LEFT_CARD.position + Vector2(20, 252))
	# Carte droite : les règles économiques, sans ambiguïté.
	draw_string(font, RIGHT_CARD.position + Vector2(20, 30), "RÈGLES DE LA FAILLE",
		HORIZONTAL_ALIGNMENT_LEFT, 338, 15, Color(0.62, 1.0, 0.88))
	var lines := [
		["VAGUES", "Infinies. Difficulté croissante puis plafonnée."],
		["EXTRAIRE", "%d %% du butin + bonus de vagues." % FARM_RUN.EXTRACTION_SALVAGE],
		["DÉTRUIT", "%d %% du butin seulement." % FARM_RUN.LOSS_SALVAGE],
		["SÉRIE", "+%d %% par vague sans dégât, maximum x%d." % [
			int(round(FARM_RUN.COMBO_STEP * 100.0)), FARM_RUN.COMBO_MAX]],
		["RISQUE", "Une touche remet la série à zéro."],
		["CAMPAGNE", "Aucune planète, étoile ou récompense débloquée."],
	]
	for index in range(lines.size()):
		var y := RIGHT_CARD.position.y + 58.0 + float(index) * 31.0
		var entry: Array = lines[index]
		draw_string(font, Vector2(RIGHT_CARD.position.x + 20, y), str(entry[0]),
			HORIZONTAL_ALIGNMENT_LEFT, 84, 9, Color(1.0, 0.78, 0.48, 0.95))
		draw_string(font, Vector2(RIGHT_CARD.position.x + 106, y), str(entry[1]),
			HORIZONTAL_ALIGNMENT_LEFT, 250, 9, Color(0.76, 0.86, 0.9, 0.93))
	draw_line(RIGHT_CARD.position + Vector2(20, 242),
		RIGHT_CARD.position + Vector2(358, 242), Color(0.3, 0.7, 0.7, 0.22), 1.0)
	draw_string(font, RIGHT_CARD.position + Vector2(20, 264),
		"Le butin n'est encaissé qu'à la fin du run.", HORIZONTAL_ALIGNMENT_LEFT,
		338, 9, Color(0.55, 0.9, 0.76, 0.95))


func _draw_validation_line(at: Vector2) -> void:
	var font := HangarAssets.font()
	if state == null:
		draw_string(font, at, "Profil indisponible", HORIZONTAL_ALIGNMENT_LEFT, 290, 9,
			Color(1.0, 0.55, 0.42, 0.95))
		return
	if not state.pending_reward.is_empty():
		draw_string(font, at, "Termine la récompense de campagne en attente.",
			HORIZONTAL_ALIGNMENT_LEFT, 290, 9, Color(1.0, 0.65, 0.45, 0.95))
		return
	var validation := state.validate_ship()
	if bool(validation.get("ok", false)):
		draw_string(font, at, "VAISSEAU PRÊT  ·  %d modules" % state.get_ship_modules().size(),
			HORIZONTAL_ALIGNMENT_LEFT, 290, 9, Color(0.55, 0.94, 0.76, 0.95))
		return
	draw_string(font, at, str(validation.get("reason", "Vaisseau invalide")),
		HORIZONTAL_ALIGNMENT_LEFT, 290, 9, Color(1.0, 0.55, 0.42, 0.95))


func _draw_footer() -> void:
	_draw_button(BACK_RECT, "back", "RETOUR", false)
	_draw_button(LAUNCH_RECT, "launch", "ENTRER DANS LA FAILLE", true)
	var font := HangarAssets.font()
	draw_string(font, Vector2(400, 468),
		"Le hangar et les planètes restent inchangés.", HORIZONTAL_ALIGNMENT_CENTER,
		320, 8, Color(0.4, 0.58, 0.66, 0.9))


func _draw_button(rect: Rect2, key: String, label: String, primary: bool) -> void:
	var hovered := _hover == key
	var fill := Color(0.03, 0.09, 0.12, 0.96)
	var border := Color(0.32, 0.68, 0.68, 0.55)
	var text := Color(0.78, 0.9, 0.95, 0.95)
	if primary:
		fill = Color(0.1, 0.26, 0.23, 0.96) if not hovered else Color(0.14, 0.4, 0.33, 0.98)
		border = Color(0.44, 0.98, 0.78, 0.9) if hovered else Color(0.38, 0.82, 0.7, 0.75)
		text = Color(0.78, 1.0, 0.9, 1.0)
	elif hovered:
		fill = Color(0.07, 0.15, 0.19, 0.98)
		border = Color(0.44, 0.9, 0.82, 0.8)
	_draw_panel(rect, fill, border, 10)
	if primary:
		draw_arc(rect.get_center(), rect.size.y * 0.4, -2.9, -0.2, 24,
			Color(0.44, 1.0, 0.78, 0.25), 1.0, true)
	draw_string(HangarAssets.font(), rect.position + Vector2(0, rect.size.y * 0.5 + 4),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x,
		10 if not primary else 11, text)


func _draw_notice() -> void:
	if notice.is_empty():
		return
	draw_string(HangarAssets.font(), Vector2(300, 390), notice,
		HORIZONTAL_ALIGNMENT_CENTER, 500, 9, Color(1.0, 0.62, 0.44, 0.95))


func _draw_panel(rect: Rect2, fill: Color, border: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.corner_detail = 8
	style.anti_aliasing = true
	draw_style_box(style, rect)


# --- Entrée ---------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _render_mode:
		return
	if event is InputEventMouseMotion:
		_touch_active = false
		mouse_position = _to_stage((event as InputEventMouseMotion).position)
		_update_hover()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin(_to_stage(mouse.position))
		else:
			_end(_to_stage(mouse.position))
		queue_redraw()
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin(_to_stage(touch.position))
		else:
			_end(_to_stage(touch.position))
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		mouse_position = _to_stage((event as InputEventScreenDrag).position)
		_update_hover()
		queue_redraw()
		accept_event()


func _to_stage(position: Vector2) -> Vector2:
	if _stage == null or _stage.scale.x <= 0.0 or _stage.scale.y <= 0.0:
		return position
	return (position - _stage.position) / _stage.scale


func _key_at(position: Vector2) -> String:
	if LAUNCH_RECT.has_point(position):
		return "launch"
	if BACK_RECT.has_point(position):
		return "back"
	return ""


func _begin(position: Vector2) -> void:
	if not is_inside_tree():
		return
	grab_focus()
	mouse_position = position
	_press = _key_at(position)
	_update_hover()
	if not _press.is_empty():
		Audio.play_sfx(2)


func _end(position: Vector2) -> void:
	mouse_position = position
	var pressed := _press
	_press = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	match pressed:
		"launch":
			_launch()
		"back":
			handle_back()
	queue_redraw()


func _update_hover() -> void:
	var key := _key_at(mouse_position)
	if key != _hover:
		_hover = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _launch() -> void:
	if _render_mode or state == null:
		return
	if not state.pending_reward.is_empty():
		notice = "Termine d'abord la récompense de campagne en attente."
		return
	var validation := state.validate_ship()
	if not bool(validation.get("ok", false)):
		notice = str(validation.get("reason", "Vaisseau invalide"))
		return
	if not state.save_to_file(_save_path):
		notice = "Sauvegarde impossible : %s" % state.error
		return
	notice = ""
	Audio.stop_music()
	Router.goto("game", launch_params())
