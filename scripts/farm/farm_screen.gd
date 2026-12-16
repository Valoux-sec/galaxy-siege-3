@tool
extends "res://scripts/ui/hud_skin.gd"
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
## Portail de la Faille, route `farm`.
##
## C'est un écran à part : il ne figure pas sur la carte des planètes et ne
## modifie ni `current_level`, ni les étoiles terminées. Il sert de sas entre le
## hangar et le niveau ouvert infini, avec les règles économiques visibles
## avant de risquer le butin.
##
## L'interface reprend celle du hangar : même fond, mêmes chips de ressources,
## mêmes panneaux et mêmes commandes. Seul le contenu central est propre à la
## Faille.
##
## FarmRun est chargé par `preload`, pas par `class_name` : une classe globale
## Godot n'est enregistrée que dans `.godot/global_script_class_cache.cfg`,
## absent d'un export PCK, donc introuvable au chargement (même piège que
## `docs/UI-SCREEN-PATTERN.md`).

const FARM_RUN := preload("res://scripts/game/farm_run.gd")
const SAVE_PATH := ShipState.PROFILE_PATH
const HANGAR_BACKGROUND_PATH := "res://assets/sprites/backgroundhangar.png"

## Barre haute : mêmes zones que le hangar, titre à la place du stock.
const TITLE_RECT := Rect2(20, 10, 160, 28)
const MODE_RECT := Rect2(188, 10, 92, 28)
const TOP_FUEL_RECT := Rect2(288, 10, 66, 28)
const TOP_CAPACITY_RECT := Rect2(362, 10, 66, 28)
const TOP_MODULES_RECT := Rect2(436, 10, 84, 28)
const SHIP_LEVEL_RECT := Rect2(528, 10, 104, 28)
const CRYSTAL_RECT := Rect2(640, 10, 170, 28)
const PLANET_RECT := Rect2(20, 44, 260, 20)
const BEST_RECT := Rect2(288, 44, 190, 20)

## Cartes centrales, panneau de préparation et commandes du bas.
const LEFT_CARD := Rect2(20, 72, 380, 298)
const RIGHT_CARD := Rect2(412, 72, 388, 298)
const DESCRIPTION_RECT := Rect2(8, 386, 438, 92)
const BACK_RECT := Rect2(560, 404, 64, 64)
const LAUNCH_RECT := Rect2(712, 377, 90, 90)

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
var _background_texture: Texture2D = null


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
		queue_redraw()
		return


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
	_background_texture = App.load_texture(HANGAR_BACKGROUND_PATH)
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


func _draw() -> void:
	if _stage == null:
		return
	# Le dessin est fait dans le stage : le HUD et les cartes suivent le même
	# cadrage 820 x 480 que le reste du jeu.
	var canvas = _paint_canvas()
	canvas.draw_set_transform(_stage.position, 0.0, _stage.scale)
	_draw_background()
	_draw_header()
	_draw_cards()
	_draw_footer()
	_draw_notice()
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_background() -> void:
	var canvas = _paint_canvas()
	var stage_size := Vector2(App.STAGE_SIZE)
	canvas.draw_rect(Rect2(Vector2.ZERO, stage_size), Color("#050912"))
	if _background_texture != null:
		var texture_size := _background_texture.get_size()
		if texture_size.x > 0.0 and texture_size.y > 0.0:
			# Même cadrage que le hangar : l'image couvre le stage sans
			# déformation, quitte à rogner légèrement les bords.
			var cover := maxf(stage_size.x / texture_size.x, stage_size.y / texture_size.y)
			var source_size := stage_size / cover
			var source_position := (texture_size - source_size) * 0.5
			canvas.draw_texture_rect_region(_background_texture, Rect2(Vector2.ZERO, stage_size),
				Rect2(source_position, source_size))
	# Voile sombre : le décor du hangar reste lisible sous les panneaux.
	canvas.draw_rect(Rect2(Vector2.ZERO, stage_size), Color(0.02, 0.04, 0.08, 0.38))


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func _draw_header() -> void:
	var totals := state.totals() if state != null else {"fuel": 0, "capacity": 0, "modules": 0}
	var level := state.ship_level if state != null else 1
	var crystals := state.crystals if state != null else 0
	var port_size := state.port_size if state != null else 0
	var best_wave := state.farm_best_wave if state != null else 0
	var best_combo := state.farm_best_combo if state != null else 0

	# Titre : même panneau que les chips du hangar, à la place du stock.
	_draw_panel(TITLE_RECT, HUD_FILL_SOFT, HUD_BORDER, 8)
	_draw_hud_icon("crystal", Vector2(34, 24), 6.5, HUD_GOLD)
	_hud_text(Vector2(46, 21), _t("UI_FARM_PORTAL_TITLE"), 11, HUD_GOLD, 132)
	_hud_text(Vector2(46, 33), _t("UI_FARM_PORTAL_SUBTITLE"), 7, _hud_tint(HUD_GOLD, 0.6), 132)

	# Badge de statut, pas un bouton : le chip FAILLE doré du hangar ouvre la
	# Faille, ici on y est déjà.
	_draw_panel(MODE_RECT, HUD_FILL_SOFT, HUD_BORDER, 8)
	_draw_hud_icon("star", Vector2(202, 24), 6.0, HUD_ACCENT)
	_hud_text(Vector2(214, 25), _t("UI_FARM_SEPARATE"), 8, HUD_ACCENT, 62)

	# Compteurs de ressources : mêmes icônes et mêmes valeurs que le hangar.
	_draw_resource_chip(TOP_FUEL_RECT, "fuel", str(int(totals["fuel"])), HUD_FUEL)
	_draw_resource_chip(TOP_CAPACITY_RECT, "capacity", str(int(totals["capacity"])),
		HUD_CAPACITY)
	_draw_resource_chip(TOP_MODULES_RECT, "crew",
		"%d/%d" % [int(totals["modules"]), port_size], HUD_CREW)

	# Niveau du vaisseau : la Faille ne propose pas l'amélioration, elle renvoie
	# au hangar pour cela.
	_draw_panel(SHIP_LEVEL_RECT, HUD_FILL_SOFT, _hud_tint(HUD_ACCENT, 0.3), 9)
	_draw_hud_icon("rocket", Vector2(542, 24), 7.0, HUD_ACCENT)
	_hud_text(Vector2(556, 19), _t("UI_FARM_SHIP"), 7, HUD_MUTED, 70)
	_hud_text(Vector2(556, 34), _t("UI_FARM_SHIP_LEVEL") % maxi(1, level), 12, HUD_ACCENT, 70)

	# Cristaux : même chip que le hangar.
	_draw_panel(CRYSTAL_RECT, HUD_FILL_SOFT, _hud_tint(HUD_GOLD, 0.3), 9)
	_draw_hud_icon("crystal", Vector2(655, 24), 7.5, HUD_GOLD)
	_hud_text(Vector2(668, 21), _t("UI_FARM_PORTAL_CRYSTALS"), 8, _hud_tint(HUD_GOLD, 0.6), 62)
	_hud_text(Vector2(668, 24), str(crystals), 13, HUD_GOLD, 134,
		HORIZONTAL_ALIGNMENT_RIGHT)

	# Deuxième rangée : localisation et record de la Faille.
	_draw_panel(PLANET_RECT, HUD_FILL_DIM,
		_hud_tint(HUD_BORDER, 0.22), 8)
	_draw_hud_icon("crystal", Vector2(32, 54), 5.5, HUD_ACCENT)
	_hud_text(Vector2(46, 58), _t("UI_FARM_SECTOR"), 10, HUD_MUTED, 226)

	_draw_panel(BEST_RECT, HUD_FILL_SOFT, _hud_tint(HUD_GOLD, 0.3), 8)
	_draw_hud_icon("star", Vector2(300, 54), 5.5, HUD_GOLD)
	_hud_text(Vector2(312, 58), _t("UI_FARM_RECORD"), 8, _hud_tint(HUD_GOLD, 0.6), 80)
	_hud_text(Vector2(312, 58), _t("UI_FARM_RECORD_VALUE") % [best_wave, best_combo], 9,
		HUD_GOLD, 160, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_cards() -> void:
	var canvas = _paint_canvas()
	var font := HangarAssets.font()
	_draw_panel(LEFT_CARD, HUD_FILL, HUD_BORDER, 10)
	_draw_panel(RIGHT_CARD, HUD_FILL, HUD_BORDER, 10)
	canvas.draw_line(Vector2(LEFT_CARD.position.x + 10, LEFT_CARD.position.y + 2),
		Vector2(LEFT_CARD.end.x - 10, LEFT_CARD.position.y + 2),
		_hud_tint(HUD_ACCENT, 0.35), 1.0, true)
	canvas.draw_line(Vector2(RIGHT_CARD.position.x + 10, RIGHT_CARD.position.y + 2),
		Vector2(RIGHT_CARD.end.x - 10, RIGHT_CARD.position.y + 2),
		_hud_tint(HUD_ACCENT, 0.35), 1.0, true)

	# Carte gauche : récit et état du vaisseau.
	_hud_text(Vector2(40, 102), _t("UI_FARM_HEADING"), 14, HUD_ACCENT, 340)
	canvas.draw_multiline_string(font, Vector2(40, 128), _t("UI_FARM_DESC"),
		HORIZONTAL_ALIGNMENT_LEFT, 340, 11, 4, Color(0.78, 0.88, 0.92, 0.93))
	canvas.draw_line(Vector2(40, 196), Vector2(360, 196), _hud_tint(HUD_BORDER, 0.22),
		1.0, true)
	_hud_text(Vector2(40, 218), _t("UI_FARM_YOUR_SHIP"), 9, HUD_MUTED, 340)
	_hud_text(Vector2(40, 246),
		_t("UI_FARM_SHIP_LEVEL_LONG") % (state.ship_level if state != null else 1),
		18, HUD_TEXT, 340)
	_hud_text(Vector2(40, 267),
		_t("UI_FARM_CRYSTALS_COUNT") % (state.crystals if state != null else 0),
		11, Color(0.62, 0.8, 0.94, 0.9), 340)
	_hud_text(Vector2(40, 285), _t("UI_FARM_RUNS_TOTAL") % [
		state.farm_runs if state != null else 0,
		state.farm_total_crystals if state != null else 0],
		9, HUD_MUTED, 340)
	canvas.draw_line(Vector2(40, 304), Vector2(360, 304), _hud_tint(HUD_BORDER, 0.22),
		1.0, true)
	_hud_text(Vector2(40, 324), _t("UI_FARM_TIP_TITLE"), 8, HUD_GOLD, 340)
	_hud_text(Vector2(40, 342), _t("UI_FARM_TIP_TEXT"),
		9, HUD_MUTED, 340)

	# Carte droite : les règles économiques, sans ambiguïté.
	_hud_text(Vector2(432, 102), _t("UI_FARM_RULES_TITLE"), 14, HUD_ACCENT, 348)
	var lines := [
		[_t("UI_FARM_RULE_WAVES_LABEL"), _t("UI_FARM_RULE_WAVES_TEXT")],
		[_t("UI_FARM_RULE_EXTRACT_LABEL"),
			_t("UI_FARM_RULE_EXTRACT_TEXT") % FARM_RUN.EXTRACTION_SALVAGE],
		[_t("UI_FARM_RULE_DESTROYED_LABEL"),
			_t("UI_FARM_RULE_DESTROYED_TEXT") % FARM_RUN.LOSS_SALVAGE],
		[_t("UI_FARM_RULE_STREAK_LABEL"), _t("UI_FARM_RULE_STREAK_TEXT") % [
			int(round(FARM_RUN.COMBO_STEP * 100.0)), FARM_RUN.COMBO_MAX]],
		[_t("UI_FARM_RULE_RISK_LABEL"), _t("UI_FARM_RULE_RISK_TEXT")],
		[_t("UI_FARM_RULE_CAMPAIGN_LABEL"), _t("UI_FARM_RULE_CAMPAIGN_TEXT")],
	]
	for index in range(lines.size()):
		var y := 132.0 + float(index) * 34.0
		var entry: Array = lines[index]
		_hud_text(Vector2(432, y), str(entry[0]), 9, Color(1.0, 0.78, 0.48, 0.95), 84)
		_hud_text(Vector2(518, y), str(entry[1]), 9, Color(0.76, 0.86, 0.9, 0.93), 262)
	canvas.draw_line(Vector2(432, 330), Vector2(780, 330), _hud_tint(HUD_BORDER, 0.22),
		1.0, true)
	_hud_text(Vector2(432, 352), _t("UI_FARM_BANK_NOTE"),
		9, HUD_ACCENT, 338)


func _draw_validation_line(at: Vector2) -> void:
	if state == null:
		_hud_text(at, _t("UI_FARM_PROFILE_UNAVAILABLE"), 9, HUD_DANGER, 410)
		return
	if not state.pending_reward.is_empty():
		_hud_text(at, _t("UI_FARM_PENDING_CAMPAIGN"), 9, HUD_DANGER, 410)
		return
	var validation := state.validate_ship()
	if bool(validation.get("ok", false)):
		_hud_text(at, _t("UI_FARM_SHIP_READY") % state.get_ship_modules().size(),
			9, HUD_ACCENT, 410)
		return
	_hud_text(at, DataStore.validation_reason(validation), 9, HUD_DANGER, 410)


func _draw_footer() -> void:
	_draw_preparation()
	_draw_action_button(BACK_RECT, _hover == "back", "back", _t("UI_BACK"))
	_draw_launch_button(LAUNCH_RECT, _t("UI_FARM_LAUNCH"), _hover == "launch")


func _draw_preparation() -> void:
	var canvas = _paint_canvas()
	_draw_panel(DESCRIPTION_RECT, HUD_FILL, HUD_BORDER, 10)
	canvas.draw_line(Vector2(DESCRIPTION_RECT.position.x + 10, DESCRIPTION_RECT.position.y + 2),
		Vector2(DESCRIPTION_RECT.end.x - 10, DESCRIPTION_RECT.position.y + 2),
		_hud_tint(HUD_ACCENT, 0.35), 1.0, true)
	_hud_text(Vector2(20, 406), _t("UI_FARM_PREP_TITLE"), 12, HUD_TEXT, 410)
	_draw_validation_line(Vector2(20, 424))
	_hud_text(Vector2(20, 442), _t("UI_FARM_PREP_NOTE"),
		9, HUD_MUTED, 410)


func _draw_notice() -> void:
	if notice.is_empty():
		return
	_hud_text(Vector2(20, 460), notice, 9, HUD_DANGER, 410)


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
		notice = _t("UI_FARM_LAUNCH_PENDING")
		return
	var validation := state.validate_ship()
	if not bool(validation.get("ok", false)):
		notice = DataStore.validation_reason(validation)
		return
	if not state.save_to_file(_save_path):
		notice = _t("UI_FARM_PORTAL_SAVE_FAILED")
		return
	notice = ""
	Audio.stop_music()
	Router.goto("game", launch_params())
