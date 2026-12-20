@tool
extends "res://scripts/ui/hud_skin.gd"
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SAFE_AREA := preload("res://scripts/ui/android_safe_area.gd")
const SAFE_AREA_POLL_INTERVAL := 0.5
## Portail de la Faille, route `farm`.
##
## C'est un écran à part : il ne figure pas sur la carte des planètes et ne
## modifie ni `current_level`, ni les étoiles terminées. Il sert de sas entre le
## hangar et le niveau ouvert infini, avec un résumé minimal avant de lancer.
##
## L'interface reprend celle du hangar : même fond, mêmes chips de ressources,
## mêmes panneaux et mêmes commandes. Seul le résumé central est propre à la
## Faille.

const SAVE_PATH := ShipState.PROFILE_PATH
const DAILY_CHALLENGE := preload("res://scripts/progression/daily_challenge.gd")
const HANGAR_BACKGROUND_PATH := "res://assets/sprites/backgroundhangar.png"
## Fond 3x (4032 x 2268) : le portail Faille couvre tout le stage en 1080p,
## 1440p et 4K, donc la version d'origine serait toujours agrandie.
const HANGAR_BACKGROUND_HD_PATH := "res://assets/sprites/hd/backgroundhangar_hd.webp"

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

## Résumé compact et commandes du bas.
const SUMMARY_RECT := Rect2(20, 84, 780, 96)
## Carte du défi quotidien facultatif sous le résumé, bouton ancré à droite.
const DAILY_RECT := Rect2(20, 190, 780, 118)
const DAILY_LAUNCH_RECT := Rect2(644, 224, 140, 52)
const BACK_RECT := Rect2(560, 404, 64, 64)
const LAUNCH_RECT := Rect2(712, 377, 90, 90)

var state: ShipState = null
var mouse_position := Vector2.ZERO
var notice := ""
var _stage: Control = null
## Couche HUD (repère logique replié dans la zone sûre Android) : le fond et
## le voile restent plein stage, le HUD et les boutons suivent cette couche.
var _hud_layer: Control = null
## Taille logique du stage (fond plein écran) : 820 x 480 au cadrage commun,
## plus large sur mobile 20:9 (largeur logique étendue, échelle uniforme).
var _decor_size: Vector2 = Vector2(App.STAGE_SIZE)
## Taille logique du HUD : celle du stage sans zone sûre, largeur du stage sûr
## sur Android (encoche, coins arrondis).
var _stage_size: Vector2 = Vector2(App.STAGE_SIZE)
var _safe_area_poll := 0.0
var _last_safe_area := Rect2i()
## Rectangles du HUD pour la taille logique courante : layout d'origine à
## 820 x 480, bandeau centré et commandes ancrées à droite sur stage étendu.
var _title_rect := TITLE_RECT
var _mode_rect := MODE_RECT
var _top_fuel_rect := TOP_FUEL_RECT
var _top_capacity_rect := TOP_CAPACITY_RECT
var _top_modules_rect := TOP_MODULES_RECT
var _ship_level_rect := SHIP_LEVEL_RECT
var _crystal_rect := CRYSTAL_RECT
var _planet_rect := PLANET_RECT
var _best_rect := BEST_RECT
var _summary_rect := SUMMARY_RECT
var _daily_rect := DAILY_RECT
var _daily_launch_rect := DAILY_LAUNCH_RECT
var _back_rect := BACK_RECT
var _launch_rect := LAUNCH_RECT
## Date locale surchargée par les tests ; vide = date locale du système.
var _daily_date := ""
var _render_mode := false
var _configured := false
var _save_path := SAVE_PATH
var _hover := ""
var _press := ""
var _touch_active := false
var _background_texture: Texture2D = null
## Focus clavier/manette : bouton ciblé et anneau visible.
var _focus := "launch"
var _focus_visible := false
var _joy_axis_latch := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if Engine.is_editor_hint():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
	else:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(_on_focus_entered)
		if not Localizer.language_changed.is_connected(_on_language_changed):
			Localizer.language_changed.connect(_on_language_changed)
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	set_process(SAFE_AREA.is_supported())
	if Engine.is_editor_hint():
		# Aperçu statique dans l'éditeur : le portail se voit sans lancer le jeu.
		state = ShipState.create_default(ModuleCatalog.new())
		queue_redraw()
		return
	call_deferred("_grab_initial_focus")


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
	var backdrop := App.backdrop_source(HANGAR_BACKGROUND_PATH,
		HANGAR_BACKGROUND_HD_PATH, 2.0)
	_background_texture = backdrop.get("texture") as Texture2D
	if bool(backdrop.get("hd", false)):
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage = Control.new()
	_stage.name = "FarmStage"
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	add_child(_stage)
	_hud_layer = Control.new()
	_hud_layer.name = "FarmHud"
	_hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.size = Vector2(App.STAGE_SIZE)
	_stage.add_child(_hud_layer)


func _process(delta: float) -> void:
	if not SAFE_AREA.is_supported():
		return
	_safe_area_poll += delta
	if _safe_area_poll < SAFE_AREA_POLL_INTERVAL:
		return
	_safe_area_poll = 0.0
	if _read_safe_area() != _last_safe_area:
		_layout_stage()


func _read_safe_area() -> Rect2i:
	return SAFE_AREA.read_safe_area()


func _safe_area_local(raw_safe: Rect2i, protect_corners: bool) -> Rect2:
	return SAFE_AREA.control_rect_for(self, raw_safe, protect_corners)


func _layout_stage() -> void:
	if _stage == null:
		return
	## Le fond couvre tout le stage ; le HUD et les boutons sont repliés dans
	## la zone sûre Android (encoche, coins arrondis).
	_decor_size = STAGE_LAYOUT.fit_extended(_stage, Rect2(Vector2.ZERO, size))
	var raw_safe := _read_safe_area()
	_last_safe_area = raw_safe
	var full_height := SAFE_AREA.stage_full_height(self, _stage, _decor_size)
	_layout_hud_in_safe_area(_decor_size,
		SAFE_AREA.stage_safe_pixels(self, _stage, _decor_size, raw_safe, full_height))


func _layout_hud_in_safe_area(stage_logical: Vector2, safe_local: Rect2) -> void:
	## Replie la couche HUD dans le stage sûr (cadrage étendu, comme le
	## hangar) et recalcule les rectangles du HUD pour la taille logique.
	if _hud_layer == null or _stage == null:
		return
	_stage_size = SAFE_AREA.layout_overlay(_hud_layer, _stage, stage_logical,
		safe_local, true)
	_layout_rects()
	queue_redraw()


func _layout_rects() -> void:
	## Stage 820 x 480 : rectangles d'origine. Stage étendu (mobile 20:9) :
	## titre et localisation à gauche, chips centrées, résumé sur toute la
	## largeur, RETOUR et LANCER ancrés au bord droit.
	var extra := maxf(0.0, _stage_size.x - App.STAGE_SIZE.x)
	var top_shift := extra * 0.5
	_title_rect = TITLE_RECT
	_mode_rect = MODE_RECT
	_planet_rect = PLANET_RECT
	_top_fuel_rect = _shifted_x(TOP_FUEL_RECT, top_shift)
	_top_capacity_rect = _shifted_x(TOP_CAPACITY_RECT, top_shift)
	_top_modules_rect = _shifted_x(TOP_MODULES_RECT, top_shift)
	_ship_level_rect = _shifted_x(SHIP_LEVEL_RECT, top_shift)
	_crystal_rect = _shifted_x(CRYSTAL_RECT, top_shift)
	_best_rect = _shifted_x(BEST_RECT, top_shift)
	_summary_rect = Rect2(SUMMARY_RECT.position,
		Vector2(SUMMARY_RECT.size.x + extra, SUMMARY_RECT.size.y))
	_daily_rect = Rect2(DAILY_RECT.position,
		Vector2(DAILY_RECT.size.x + extra, DAILY_RECT.size.y))
	_daily_launch_rect = _shifted_x(DAILY_LAUNCH_RECT, extra)
	_back_rect = _shifted_x(BACK_RECT, extra)
	_launch_rect = _shifted_x(LAUNCH_RECT, extra)


static func _shifted_x(rect: Rect2, dx: float) -> Rect2:
	var shifted := rect
	shifted.position.x += dx
	return shifted


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	if params.has("dailyDate"):
		var requested_date := str(params["dailyDate"])
		if DAILY_CHALLENGE.is_valid_date_key(requested_date):
			_daily_date = requested_date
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


func _daily_date_key() -> String:
	if not _daily_date.is_empty() and DAILY_CHALLENGE.is_valid_date_key(_daily_date):
		return _daily_date
	return DAILY_CHALLENGE.today_key()


func daily_launch_eligibility() -> Dictionary:
	## Vérifie la tentative unique et le vaisseau avant de lancer le défi.
	## Exposé pour les tests : le portail n'a pas besoin de naviguer pour valider.
	var date_key := _daily_date_key()
	if state == null:
		return {"ok": false, "code": "no_state", "date": date_key,
			"notice": _t("UI_FARM_PROFILE_UNAVAILABLE")}
	if state.daily_attempted_for(date_key):
		return {"ok": false, "code": "already_attempted", "date": date_key,
			"notice": _t("UI_DAILY_ALREADY")}
	if not state.pending_reward.is_empty():
		return {"ok": false, "code": "pending_reward", "date": date_key,
			"notice": _t("UI_FARM_LAUNCH_PENDING")}
	var validation := state.validate_ship()
	if not bool(validation.get("ok", false)):
		return {"ok": false, "code": str(validation.get("code", "invalid")),
			"date": date_key, "notice": DataStore.validation_reason(validation)}
	return {"ok": true, "code": "", "date": date_key, "notice": ""}


func daily_status() -> Dictionary:
	var date_key := _daily_date_key()
	var daily: Dictionary = state.daily_status(date_key) if state != null \
		else {"date": date_key, "attempted": false, "wave": 0, "combo": 0,
			"reward": 0, "extracted": false, "runs": 0, "bestWave": 0}
	daily["seed"] = DAILY_CHALLENGE.seed_for_date(date_key)
	daily["rewardCap"] = DAILY_CHALLENGE.REWARD_CAP
	daily["available"] = state != null and not state.daily_attempted_for(date_key)
	return daily


func launch_daily_params() -> Dictionary:
	## Contrat de lancement du défi quotidien : même moteur que la Faille, mais
	## graine déterministe de la date locale et marqueur `daily`.
	var date_key := _daily_date_key()
	return {
		"state": state,
		"savePath": _save_path,
		"farm": true,
		"daily": true,
		"dailyDate": date_key,
		"farmSeed": DAILY_CHALLENGE.seed_for_date(date_key),
		"returnRoute": "farm",
	}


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
	return [_back_rect, _daily_launch_rect, _launch_rect]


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
	# Le fond remplit tout le stage ; le HUD et les cartes sont dessinés dans le
	# repère de la couche HUD, repliée dans la zone sûre Android.
	var canvas = _paint_canvas()
	canvas.draw_set_transform(_stage.position, 0.0, _stage.scale)
	_draw_background()
	var hud_position := _hud_layer.position if _hud_layer != null else Vector2.ZERO
	var hud_scale := _hud_layer.scale if _hud_layer != null else Vector2.ONE
	canvas.draw_set_transform(_stage.position + hud_position * _stage.scale,
		0.0, _stage.scale * hud_scale)
	_draw_header()
	_draw_summary()
	_draw_daily()
	_draw_footer()
	_draw_notice()
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_background() -> void:
	var canvas = _paint_canvas()
	var stage_size := _decor_size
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
	var title := _title_rect
	_draw_panel(title, HUD_FILL_SOFT, HUD_BORDER)
	_draw_hud_icon("crystal", Vector2(title.position.x + 14, title.get_center().y), 6.5, HUD_GOLD)
	_hud_text(Vector2(title.position.x + 26, title.position.y + 11),
		_t("UI_FARM_PORTAL_TITLE"), 11, HUD_GOLD, 132)
	_hud_text(Vector2(title.position.x + 26, title.position.y + 23),
		_t("UI_FARM_PORTAL_SUBTITLE"), 7, _hud_tint(HUD_GOLD, 0.6), 132)

	# Badge de statut, pas un bouton : le chip FAILLE doré du hangar ouvre la
	# Faille, ici on y est déjà.
	var mode := _mode_rect
	_draw_panel(mode, HUD_FILL_SOFT, HUD_BORDER)
	_draw_hud_icon("star", Vector2(mode.position.x + 14, mode.get_center().y), 6.0, HUD_ACCENT)
	_hud_text(Vector2(mode.position.x + 26, mode.position.y + 15),
		_t("UI_FARM_SEPARATE"), 8, HUD_ACCENT, 62)

	# Compteurs de ressources : mêmes icônes et mêmes valeurs que le hangar.
	_draw_resource_chip(_top_fuel_rect, "fuel", str(int(totals["fuel"])), HUD_FUEL)
	_draw_resource_chip(_top_capacity_rect, "capacity", str(int(totals["capacity"])),
		HUD_CAPACITY)
	_draw_resource_chip(_top_modules_rect, "crew",
		"%d/%d" % [int(totals["modules"]), port_size], HUD_CREW)

	# Niveau du vaisseau : la Faille ne propose pas l'amélioration, elle renvoie
	# au hangar pour cela.
	var ship := _ship_level_rect
	_draw_panel(ship, HUD_FILL_SOFT, _hud_tint(HUD_ACCENT, 0.3))
	_draw_hud_icon("rocket", Vector2(ship.position.x + 14, ship.get_center().y), 7.0, HUD_ACCENT)
	_hud_text(Vector2(ship.position.x + 28, ship.position.y + 9),
		_t("UI_FARM_SHIP"), 7, HUD_MUTED, 70)
	_hud_text(Vector2(ship.position.x + 28, ship.position.y + 24),
		_t("UI_FARM_SHIP_LEVEL") % maxi(1, level), 12, HUD_ACCENT, 70)

	# Cristaux : même chip que le hangar.
	var crystal := _crystal_rect
	_draw_panel(crystal, HUD_FILL_SOFT, _hud_tint(HUD_GOLD, 0.3))
	_draw_hud_icon("crystal", Vector2(crystal.position.x + 15, crystal.get_center().y), 7.5, HUD_GOLD)
	_hud_text(Vector2(crystal.position.x + 28, crystal.position.y + 11),
		_t("UI_FARM_PORTAL_CRYSTALS"), 8, _hud_tint(HUD_GOLD, 0.6), 62)
	_hud_text(Vector2(crystal.position.x + 28, crystal.position.y + 14),
		str(crystals), 13, HUD_GOLD, 134, HORIZONTAL_ALIGNMENT_RIGHT)

	# Deuxième rangée : localisation et record de la Faille.
	var planet := _planet_rect
	_draw_panel(planet, HUD_FILL_DIM,
		_hud_tint(HUD_BORDER, 0.22))
	_draw_hud_icon("crystal", Vector2(planet.position.x + 12, planet.get_center().y), 5.5, HUD_ACCENT)
	_hud_text(Vector2(planet.position.x + 26, planet.position.y + 14),
		_t("UI_FARM_SECTOR"), 10, HUD_MUTED, 226)

	var best := _best_rect
	_draw_panel(best, HUD_FILL_SOFT, _hud_tint(HUD_GOLD, 0.3))
	_draw_hud_icon("star", Vector2(best.position.x + 12, best.get_center().y), 5.5, HUD_GOLD)
	_hud_text(Vector2(best.position.x + 24, best.position.y + 14),
		_t("UI_FARM_RECORD"), 8, _hud_tint(HUD_GOLD, 0.6), 80)
	_hud_text(Vector2(best.position.x + 24, best.position.y + 14),
		_t("UI_FARM_RECORD_VALUE") % [best_wave, best_combo], 9,
		HUD_GOLD, 160, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_summary() -> void:
	var canvas = _paint_canvas()
	var summary := _summary_rect
	_draw_panel(summary, HUD_FILL, HUD_BORDER)
	canvas.draw_line(Vector2(summary.position.x + 10, summary.position.y + 2),
		Vector2(summary.end.x - 10, summary.position.y + 2),
		_hud_tint(HUD_ACCENT, 0.35), 1.0, true)
	var runs := state.farm_runs if state != null else 0
	var total_crystals := state.farm_total_crystals if state != null else 0
	var text_width := summary.size.x - 40.0
	_hud_text(Vector2(summary.position.x + 20, summary.position.y + 36),
		_t("UI_FARM_RUNS_TOTAL") % [runs, total_crystals],
		12, HUD_TEXT, text_width)
	_draw_validation_line(Vector2(summary.position.x + 20, summary.position.y + 68),
		text_width)


func _draw_validation_line(at: Vector2, width: float) -> void:
	if state == null:
		_hud_text(at, _t("UI_FARM_PROFILE_UNAVAILABLE"), 9, HUD_DANGER, width)
		return
	if not state.pending_reward.is_empty():
		_hud_text(at, _t("UI_FARM_PENDING_CAMPAIGN"), 9, HUD_DANGER, width)
		return
	var validation := state.validate_ship()
	if bool(validation.get("ok", false)):
		_hud_text(at, _t("UI_FARM_SHIP_READY") % state.get_ship_modules().size(),
			9, HUD_ACCENT, width)
		return
	_hud_text(at, DataStore.validation_reason(validation), 9, HUD_DANGER, width)


func _draw_daily() -> void:
	## Carte du défi quotidien : état local du jour, date, graine et bouton
	## unique. Aucune série ni connexion n'est affichée ou exigée.
	var card := _daily_rect
	var button := _daily_launch_rect
	_draw_panel(card, HUD_FILL, HUD_BORDER)
	var canvas = _paint_canvas()
	canvas.draw_line(Vector2(card.position.x + 10, card.position.y + 2),
		Vector2(card.end.x - 10, card.position.y + 2),
		_hud_tint(HUD_GOLD, 0.35), 1.0, true)
	var date_key := _daily_date_key()
	var seed_value := DAILY_CHALLENGE.seed_for_date(date_key)
	var daily := state.daily_status(date_key) if state != null \
		else {"attempted": false, "wave": 0, "reward": 0}
	var attempted := bool(daily.get("attempted", false))
	var text_width := maxf(220.0, button.position.x - card.position.x - 36.0)
	_hud_text(Vector2(card.position.x + 16, card.position.y + 24),
		_fit_text(_t("UI_DAILY_TITLE"), text_width, 11), 11, HUD_GOLD, text_width)
	var headline := _t("UI_DAILY_DONE") % [int(daily.get("wave", 0)),
		int(daily.get("reward", 0))] if attempted \
		else _t("UI_DAILY_READY") % DAILY_CHALLENGE.REWARD_CAP
	_hud_text(Vector2(card.position.x + 16, card.position.y + 48),
		_fit_text(headline, text_width, 9), 9, HUD_TEXT, text_width)
	_hud_text(Vector2(card.position.x + 16, card.position.y + 70),
		_fit_text(_t("UI_DAILY_SEED") % [date_key, seed_value], text_width, 8), 8,
		HUD_MUTED, text_width)
	var active := _hover == "daily" or (_focus_visible and _focus == "daily")
	var fill := HUD_FILL_SOFT
	if not attempted and active:
		fill = HUD_FILL_RAISED
	var border := _hud_tint(HUD_MUTED, 0.4) if attempted \
		else (HUD_BORDER_BRIGHT if active else _hud_tint(HUD_GOLD, 0.55))
	if active and not attempted:
		_draw_panel(button.grow(2.0), _hud_tint(HUD_GOLD, 0.1), Color(0, 0, 0, 0))
	_draw_panel(button, fill, border)
	var label := _t("UI_DAILY_DONE_BUTTON") if attempted else _t("UI_DAILY_LAUNCH")
	_hud_text(Vector2(button.position.x, button.position.y + 32),
		_fit_text(label, button.size.x - 12.0, 10), 10,
		HUD_MUTED if attempted else HUD_GOLD, button.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if _focus_visible and _focus == "daily" and not _render_mode:
		canvas.draw_rect(button.grow(4.0), Color(1.0, 0.92, 0.45, 0.95), false, 2.0, true)
		canvas.draw_rect(button.grow(1.0), Color(1.0, 0.92, 0.45, 0.38), false, 1.0, true)


func _draw_footer() -> void:
	var back_active := _hover == "back" or (_focus_visible and _focus == "back")
	var launch_active := _hover == "launch" or (_focus_visible and _focus == "launch")
	_draw_action_button(_back_rect, back_active, "back", _t("UI_BACK"))
	_draw_launch_button(_launch_rect, _t("UI_FARM_LAUNCH"), launch_active)
	if not _focus_visible or _render_mode or _focus == "daily":
		return
	var focus_rect := _launch_rect if _focus == "launch" else _back_rect
	var canvas = _paint_canvas()
	canvas.draw_rect(focus_rect.grow(4.0), Color(1.0, 0.92, 0.45, 0.95), false, 2.0, true)
	canvas.draw_rect(focus_rect.grow(1.0), Color(1.0, 0.92, 0.45, 0.38), false, 1.0, true)


func _draw_notice() -> void:
	if notice.is_empty():
		return
	_hud_text(Vector2(20, 460), notice, 9, HUD_DANGER, 410)


# --- Entrée ---------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _render_mode:
		return
	if event is InputEventKey:
		if _handle_key(event as InputEventKey):
			accept_event()
		return
	if event is InputEventJoypadButton:
		if _handle_joy_button(event as InputEventJoypadButton):
			accept_event()
		return
	if event is InputEventJoypadMotion:
		if _handle_joy_motion(event as InputEventJoypadMotion):
			accept_event()
		return
	if event is InputEventMouseMotion:
		_touch_active = false
		_focus_visible = false
		mouse_position = _to_hud((event as InputEventMouseMotion).position)
		_update_hover()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		_focus_visible = false
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin(_to_hud(mouse.position))
		else:
			_end(_to_hud(mouse.position))
		queue_redraw()
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin(_to_hud(touch.position))
		else:
			_end(_to_hud(touch.position))
		queue_redraw()
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		mouse_position = _to_hud((event as InputEventScreenDrag).position)
		_update_hover()
		queue_redraw()
		accept_event()


func _to_stage(position: Vector2) -> Vector2:
	if _stage == null or _stage.scale.x <= 0.0 or _stage.scale.y <= 0.0:
		return position
	return (position - _stage.position) / _stage.scale


func _to_hud(position: Vector2) -> Vector2:
	## Position fenêtre -> repère du HUD (identique au stage sans zone sûre).
	var stage_position := _to_stage(position)
	if _hud_layer == null or _hud_layer.scale.x <= 0.0 or _hud_layer.scale.y <= 0.0:
		return stage_position
	return (stage_position - _hud_layer.position) / _hud_layer.scale


func _key_at(position: Vector2) -> String:
	if _launch_rect.has_point(position):
		return "launch"
	if _daily_launch_rect.has_point(position):
		return "daily"
	if _back_rect.has_point(position):
		return "back"
	return ""


func _begin(position: Vector2) -> void:
	if not is_inside_tree():
		return
	if focus_mode != Control.FOCUS_NONE:
		grab_focus()
	_focus_visible = false
	mouse_position = position
	_press = _key_at(position)
	if not _press.is_empty():
		_focus = _press
	_update_hover()
	if not _press.is_empty():
		Audio.play_sfx(2)
	queue_redraw()


func _end(position: Vector2) -> void:
	mouse_position = position
	var pressed := _press
	_press = ""
	if pressed.is_empty() or _key_at(position) != pressed:
		return
	match pressed:
		"launch":
			_launch()
		"daily":
			_launch_daily()
		"back":
			handle_back()
	queue_redraw()


func _update_hover() -> void:
	var key := _key_at(mouse_position)
	if key != _hover:
		_hover = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _grab_initial_focus() -> void:
	if not is_inside_tree() or focus_mode == Control.FOCUS_NONE or _render_mode:
		return
	if is_visible_in_tree():
		grab_focus()


func _on_focus_entered() -> void:
	if _render_mode:
		_focus_visible = false
		return
	if _focus.is_empty():
		_focus = "launch"
	_focus_visible = true
	_hover = _focus
	queue_redraw()


func _on_language_changed(_language: String) -> void:
	queue_redraw()


func _set_focus(key: String) -> void:
	if key != "back" and key != "daily" and key != "launch":
		return
	if key == _focus and _focus_visible:
		return
	_focus = key
	_focus_visible = true
	_hover = key
	Audio.play_sfx(3)
	queue_redraw()


func _activate_focus() -> void:
	if _focus.is_empty():
		_focus = "launch"
	_focus_visible = true
	_hover = _focus
	match _focus:
		"back":
			handle_back()
		"daily":
			_launch_daily()
		"launch":
			_launch()
	queue_redraw()


func _handle_key(event: InputEventKey) -> bool:
	if not event.pressed or event.echo:
		return false
	match event.keycode:
		KEY_LEFT, KEY_UP:
			_set_focus("back")
		KEY_RIGHT, KEY_DOWN:
			_set_focus("launch")
		KEY_TAB:
			var order := ["back", "daily", "launch"]
			var index := order.find(_focus) if _focus_visible else -1
			if index < 0:
				index = order.size() - 1 if event.shift_pressed else 0
			else:
				index = posmod(index + (-1 if event.shift_pressed else 1), order.size())
			_set_focus(str(order[index]))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _focus_visible:
				_focus_visible = true
				_hover = _focus
			_activate_focus()
		KEY_ESCAPE:
			handle_back()
		_:
			return false
	return true


func _cycle_focus(step: int) -> void:
	var order := ["back", "daily", "launch"]
	var index := order.find(_focus) if _focus_visible else -1
	if index < 0:
		_set_focus("launch" if step < 0 else "back")
	else:
		_set_focus(str(order[posmod(index + step, order.size())]))


func _handle_joy_button(event: InputEventJoypadButton) -> bool:
	if not event.pressed:
		return false
	match event.button_index:
		JOY_BUTTON_DPAD_LEFT:
			_set_focus("back")
		JOY_BUTTON_DPAD_RIGHT:
			_set_focus("launch")
		JOY_BUTTON_DPAD_UP:
			_cycle_focus(-1)
		JOY_BUTTON_DPAD_DOWN:
			_cycle_focus(1)
		JOY_BUTTON_A:
			if not _focus_visible:
				_focus_visible = true
				_hover = _focus
			_activate_focus()
		JOY_BUTTON_B:
			handle_back()
		_:
			return false
	return true


func _handle_joy_motion(event: InputEventJoypadMotion) -> bool:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return false
	var value := event.axis_value
	if absf(value) < 0.35:
		_joy_axis_latch = false
		return false
	if absf(value) < 0.65 or _joy_axis_latch:
		return true
	_joy_axis_latch = true
	if event.axis == JOY_AXIS_LEFT_X:
		_set_focus("launch" if value > 0.0 else "back")
	else:
		_cycle_focus(-1 if value > 0.0 else 1)
	return true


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


func _launch_daily() -> void:
	if _render_mode or state == null:
		return
	var eligibility := daily_launch_eligibility()
	if not bool(eligibility.get("ok", false)):
		notice = str(eligibility.get("notice", ""))
		return
	if not state.save_to_file(_save_path):
		notice = _t("UI_FARM_PORTAL_SAVE_FAILED")
		return
	notice = ""
	Audio.stop_music()
	Router.goto("game", launch_daily_params())
