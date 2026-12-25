extends "res://scripts/menu/menu_localization_audit_tests.gd"


func _audit_records(result: Dictionary) -> void:
	var state := _audit_history_state()
	var screen := _instantiate("records", state)
	if screen == null:
		_audit_fail(result, "records", "scène records absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "records", "overlay records absent")
		_release(screen)
		return
	var canvas = _audit_new("records")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "records", canvas)
	# Panneau d'historique ouvert : page 1 puis page 2, pour couvrir tous les
	# libellés d'opération et les trois devises colorées dans chaque langue.
	overlay.call("_open_history")
	var page_one = _audit_new("records/historique")
	overlay.set("draw_target", page_one)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "records", page_one)
	if bool(overlay.call("_turn_history_page", 1)):
		var page_two = _audit_new("records/historique-page-2")
		overlay.set("draw_target", page_two)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "records", page_two)
	_release(screen)


func _audit_menu(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_audit_fail(result, "menu", "scène menu absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "menu", "overlay menu absent")
		_release(screen)
		return
	# Le menu est dessiné par le vrai skin et contrôlé comme les autres textes.
	# L'ombre du logo (copie décalée du même texte) est ignorée par sa couleur.
	var canvas = _audit_new("menu")
	canvas.ignore_color(MAIN_MENU_GEOMETRY.LOGO_SHADOW_COLOR)
	MAIN_MENU_SKIN.draw(canvas, state, "", "",
		overlay.call("_all_rects"), overlay.get("stage_size"))
	_audit_record(result, "menu", canvas)
	var notice = _audit_new("menu/notice")
	notice.ignore_color(MAIN_MENU_GEOMETRY.LOGO_SHADOW_COLOR)
	MAIN_MENU_SKIN.draw(notice, state, "",
		DataStore.get_text("UI_MENU_SAVE_CORRUPT", "default"),
		overlay.call("_all_rects"), overlay.get("stage_size"))
	_audit_record(result, "menu", notice)
	_release(screen)


func _audit_trophies(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("trophies", state)
	if screen == null:
		_audit_fail(result, "trophees", "scène trophées absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "trophees", "overlay trophées absent")
		_release(screen)
		return
	# Sans trophée obtenu : le texte d'invite est dessiné. Défilement au
	# maximum pour que les cinq cartes restent dans le cadre 820 x 480.
	overlay.call("set_scroll", 218.0)
	var canvas = _audit_new("trophees")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "trophees", canvas)
	# Avec un trophée sélectionné : titre et description du panneau.
	state.give_achievement("WINNER")
	overlay.call("set_state", state)
	overlay.call("set_scroll", 218.0)
	canvas = _audit_new("trophees/description")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "trophees", canvas)
	_release(screen)


func _audit_hud(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup(_audit_state(), 0, 0, true):
		_audit_fail(result, "hud", "setup campagne échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	controller.state.time_frames = 300
	controller.enemies.wave_banner = DataStore.get_text("UI_HUD_WAVE", "default") % 12
	controller.enemies.wave_banner_frames = 120
	ui.set("_fuel_alert_timer", 1.5)
	var canvas = _audit_new("hud")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "hud", canvas)
	var wave_centered := false
	for record_value in canvas.records:
		var record: Dictionary = record_value
		if str(record.get("text", "")) == str(controller.enemies.wave_banner):
			var raw: Rect2 = record.get("raw", Rect2())
			wave_centered = absf(raw.get_center().x - App.STAGE_SIZE.x * 0.5) <= 2.0
	if not wave_centered:
		_audit_fail(result, "hud", "bandeau de vague non centré (centre attendu 410)")
	ui.free()
	controller.cleanup()
	# Variantes d'environnement : bandeau, annonce et états des trois
	# environnements, dessinés par le vrai `GameUI._draw()` dans les trois
	# langues. Chaque variante a son canevas strict ; les textes sont
	# regroupés sous « hud » pour la couverture des clés.
	_audit_hud_environment(result, 3, "hud/asteroides", 30,
		func(env: LevelEnvironment, camera: Vector2) -> void:
			env.asteroid_phase = "telegraph"
			env.asteroid_telegraph = {"lane_y": camera.y + 240.0,
				"direction": 1.0, "count": 2})
	_audit_hud_environment(result, 3, "hud/asteroides_actifs", 300,
		func(env: LevelEnvironment, camera: Vector2) -> void:
			env.asteroid_phase = "wait"
			env.asteroids = [{"position": Vector2(410.0, camera.y + 240.0)}])
	_audit_hud_environment(result, 4, "hud/turbulence_annonce", 30,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "warning"
			env.turbulence_direction = Vector2.RIGHT)
	_audit_hud_environment(result, 4, "hud/turbulence_rafale", 60,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "gust"
			env.turbulence_direction = Vector2.RIGHT)
	_audit_hud_environment(result, 4, "hud/turbulence_calme", 300,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "calm")
	_audit_hud_environment(result, 5, "hud/gravite", 30,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.gravity_in_field = true
			env.gravity_field_index = 0)


func _audit_hud_environment(result: Dictionary, level_x: int, label: String,
		frames: int, configure: Callable) -> void:
	var controller := GameController.new()
	if not controller.setup(_audit_state(), level_x, 0, true):
		_audit_fail(result, "hud",
			"%s : setup campagne échoué : %s" % [label, controller.level.error])
		controller.cleanup()
		return
	var env := controller.level_environment
	env.frames = frames
	configure.call(env, controller.camera)
	controller.state.time_frames = frames
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	var canvas = _audit_new(label)
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "hud", canvas)
	ui.free()
	controller.cleanup()


func _audit_draw_victory(result: Dictionary, ui: GameUI, label: String) -> void:
	var canvas = _audit_new(label)
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "victoire", canvas)


func _audit_victory(result: Dictionary) -> void:
	var state := _audit_state()
	state.crystals = 1204
	var options := [{"type": 10, "level": 2}, {"type": 30, "level": 1}]
	state.pending_reward = _audit_base_pending(options)
	var controller := GameController.new()
	if not controller.setup(state, 0, 0, true):
		_audit_fail(result, "victoire", "setup campagne échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	controller.state.level_number = 3
	controller.state.reward_crystals = 25
	controller.state.boss_reward_bonus = 2
	controller.environment.resources_stored = 12
	_audit_restore_report_telemetry(controller.state)
	if not controller.state.win():
		controller.state.phase = GameState.Phase.WON
	## Le panneau de victoire passe par le vrai `GameUI._draw()` : HUD, animation
	## et panneau de fin sont ainsi mesurés ensemble sur le canevas strict.
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	ui.set_render_mode(true)
	ui.set_win_preview_time(1.5)
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire")
	## Cartes : deux options disponibles, l'une sélectionnée, l'autre normale.
	ui.set_reward_selection(1)
	_audit_draw_victory(result, ui, "victoire/selection-seconde")
	var error_text := DataStore.get_text("UI_WIN_REWARD_FAILED", "default") % DataStore.get_text("UI_WIN_ERR_MISSING_CATALOG", "default")
	ui.set_reward_selection(0)
	ui.set_reward_error(error_text)
	_audit_draw_victory(result, ui, "victoire/erreur")
	## Une seule option : une seule carte sélectionnable, en haut.
	ui.set_reward_options([options[0]])
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/unique")
	ui.set_reward_error(DataStore.get_text("UI_WIN_SAVE_FAILED", "default"))
	_audit_draw_victory(result, ui, "victoire/sauvegarde")
	## Statistiques avant/après avec projectiles (Riffle niveau 1 -> 4).
	ui.set_reward_options([{"type": 10, "level": 4}])
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/projectiles")
	ui.set_reward_error(DataStore.get_text("UI_WIN_REWARD_FAILED", "default") % DataStore.get_text("UI_WIN_ERR_INVALID_AWARD", "default"))
	_audit_draw_victory(result, ui, "victoire/erreur-invalide")
	ui.set_reward_error(DataStore.get_text("UI_WIN_REWARD_REQUIRED", "default"))
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/recompense-requise")
	## Mission gagnée sans dégâts et sans tir : précision « N/A ».
	state.crystals = 1204
	state.pending_reward = _audit_base_pending(options, false)
	controller.state.reward_crystals = 25
	controller.state.boss_reward_bonus = 0
	controller.state.time_frames = 1800
	controller.state.damage_dealt = 0
	controller.state.damage_received = 0
	controller.state.shots_fired = 0
	controller.state.shots_hit = 0
	controller.state.enemies_destroyed = 0
	controller.state.damage_by_weapon = {}
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/sans-tir")
	## Grosse récompense et nombreuses éliminations : les grands nombres
	## restent dans leurs tuiles et leurs lignes.
	state.crystals = 4999
	state.pending_reward = {
		"levelX": 0, "levelY": 0, "returnRoute": "hangar",
		"crystals": 2500, "baseCrystals": 2400, "performanceBonus": 60,
		"bossBonus": 40, "bossStages": 3, "crystalsBefore": 4999,
		"lootCrystals": 1, "modulesAlive": 5, "modulesTotal": 5,
		"stored": 1234, "grabber": 0, "options": options.duplicate(true),
	}
	controller.state.reward_crystals = 2500
	controller.state.boss_reward_bonus = 40
	controller.state.time_frames = 360000
	controller.state.damage_dealt = 987654
	controller.state.damage_received = 12345
	controller.state.shots_fired = 9999
	controller.state.shots_hit = 9999
	controller.state.enemies_destroyed = 9999
	controller.state.damage_by_weapon = {"10": {"damage": 987654, "hits": 9999}}
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/grosse-recompense")
	## Amélioration trop chère : sélectionnable (déblocage gratuit), solde
	## insuffisant pour l'achat ensuite.
	state.crystals = 0
	state.pending_reward = {}
	controller.state.reward_crystals = 0
	controller.state.boss_reward_bonus = 0
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/trop-chere")
	## Déjà possédée (Riffle niveau 1) : carte non sélectionnable, bouton
	## CONTINUER, récompense conservée.
	ui.set_reward_options([{"type": 10, "level": 1}])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/proprietaire")
	## Absente du catalogue : état indisponible distinct.
	ui.set_reward_options([{"type": 9999, "level": 1}])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/indisponible")
	## Aucune amélioration proposée : encart dédié et continuation.
	ui.set_reward_options([])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/aucune")
	## Défaite : rapport, message et bouton de retour au hangar.
	controller.state.phase = GameState.Phase.LOST
	controller.state.battle_report = {}
	ui.set_reward_options([])
	ui.set_reward_selection(-1)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/défaite")
	ui.free()
	controller.cleanup()


func _audit_faille_hud(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 4242):
		_audit_fail(result, "faille_hud", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var farm: FarmRun = controller.enemies.farm
	if farm == null:
		_audit_fail(result, "faille_hud", "directeur de Faille absent")
		controller.cleanup()
		return
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	farm.phase = "prep"
	farm.wave = 0
	farm.timer = 300.0
	farm.combo = 0
	farm.pending_crystals = 0
	farm.risk_bonus = 0
	controller.enemies.wave_banner = ""
	controller.enemies.wave_banner_frames = 0
	var canvas = _audit_new("faille_hud/prep")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	farm.phase = "intermission"
	farm.wave = 5
	farm.combo = 3
	farm.pending_crystals = 8
	farm.risk_bonus = 0
	ui.set_farm_confirm(false)
	canvas = _audit_new("faille_hud/intermission")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	farm.phase = "active"
	farm.wave = 12
	farm.combo = 13
	farm.pending_crystals = 345
	farm.risk_bonus = 12
	controller.environment.crystals_collected = 67
	ui.set_farm_confirm(false)
	controller.projectiles.clear()
	controller.enemies.enemies.clear()
	controller.enemies.spies.clear()
	var camera := controller.camera
	var profile := {"id": "audit_alert", "bounds": 12.0, "hpBase": 1,
		"role": "alien", "size": 1}
	var above := EnemyAlien.new()
	above.setup_from_profile(profile, camera + Vector2(410, -30), 1)
	controller.enemies.enemies.append(above)
	var above_two := EnemyAlien.new()
	above_two.setup_from_profile(profile, camera + Vector2(500, -40), 1)
	controller.enemies.enemies.append(above_two)
	var right := EnemyAlien.new()
	right.setup_from_profile(profile, camera + Vector2(870, 120), 1)
	controller.enemies.enemies.append(right)
	var clipped := EnemyAlien.new()
	clipped.setup_from_profile(profile, camera + Vector2(-5, 250), 1)
	controller.enemies.enemies.append(clipped)
	var visible := EnemyAlien.new()
	visible.setup_from_profile(profile, camera + Vector2(410, 240), 1)
	controller.enemies.enemies.append(visible)
	var spy := EnemySpy.new()
	spy.setup_spy(profile, camera + Vector2(410, 520), 1, AS3Random.new(7))
	controller.enemies.spies.append(spy)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 270), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(860, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_test_bullet(
		camera + Vector2(-40, 200), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(410, 530), -PI / 2.0, 1, 0, null)
	controller.enemies.wave_banner = DataStore.get_text(
		"UI_FARM_BANNER_BOSS_CLEARED", "default") % [120, 12, 45]
	controller.enemies.wave_banner_frames = 120
	canvas = _audit_new("faille_hud/active")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	ui.set_farm_confirm(true)
	canvas = _audit_new("faille_hud/confirmation")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	var banners: Array = [
		DataStore.get_text("UI_FARM_BANNER_READY", "default"),
		DataStore.get_text("UI_FARM_BANNER_WAVE", "default") % 12,
		DataStore.get_text("UI_FARM_BANNER_BOSS_WAVE", "default") % 15,
		DataStore.get_text("UI_FARM_BANNER_BOSS_CLEARED", "default") % [120, 15, 45],
		DataStore.get_text("UI_FARM_BANNER_WAVE_CLEARED", "default") % [12, 45],
		DataStore.get_text("UI_FARM_BANNER_RISK_LOST", "default"),
		DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") \
			% DataStore.get_text("UI_FARM_ATTACK_NOVA", "default"),
		DataStore.get_text("UI_FARM_BANNER_BOSS_DEFEATED", "default") % 30,
		DataStore.get_text("UI_FARM_BOSS_BAR", "default") % 15,
		DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") 			% DataStore.get_text("UI_FARM_ATTACK_BARRAGE", "default"),
	]
	for banner_text in banners:
		controller.enemies.wave_banner = str(banner_text)
		controller.enemies.wave_banner_frames = 120
		canvas = _audit_new("faille_hud/bannière")
		ui.set("draw_target", canvas)
		ui.call("_draw")
		_audit_record(result, "faille_hud", canvas)
	ui.set("draw_target", null)
	ui.free()
	controller.cleanup()


func _audit_faille_boss(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 8181):
		_audit_fail(result, "faille_boss", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var farm: FarmRun = controller.enemies.farm
	if farm == null:
		_audit_fail(result, "faille_boss", "directeur de Faille absent")
		controller.cleanup()
		return
	var boss := farm.debug_start_boss(10, 10)
	if boss == null:
		_audit_fail(result, "faille_boss", "boss de palier absent")
		controller.cleanup()
		return
	boss.max_hp = 5000
	boss.hp = 3200
	farm.wave = 10
	var specs := [["nova", Vector2(300, 200), 70.0],
		["barrage", Vector2(560, 330), 48.0]]
	for spec in specs:
		var attack = FARM_BOSS_ATTACK.new()
		var center: Vector2 = controller.camera + (spec[1] as Vector2)
		attack.setup(str(spec[0]), center, float(spec[2]), 120, 10,
			center - Vector2(0, 40), 0)
		farm.boss_attacks.append(attack)
	var view := GameView.new()
	view.controller = controller
	var canvas = _audit_new("faille_boss")
	view.call("_draw_farm_boss_hazards", canvas)
	view.call("_draw_farm_boss_bar", canvas)
	_audit_record(result, "faille_boss", canvas)
	view.free()
	controller.cleanup()


func _audit_faille_end(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 2024):
		_audit_fail(result, "faille_fin", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	controller.state.extract()
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	var variants: Array = [
		{"extracted": true, "abandoned": false, "wave": 12, "crystals": 345,
			"salvage": 100, "maxCombo": 14, "riskBonus": 12,
			"riskBonusSecured": 12, "riskBonusLost": 0, "saveFailed": true,
			"dailyReward": 20},
		{"extracted": false, "abandoned": false, "wave": 12, "crystals": 345,
			"salvage": 50, "maxCombo": 14, "riskBonus": 12,
			"riskBonusSecured": 0, "riskBonusLost": 12, "saveFailed": false},
		{"extracted": false, "abandoned": true, "wave": 9, "crystals": 100,
			"salvage": 50, "maxCombo": 3, "riskBonus": 0,
			"riskBonusSecured": 0, "riskBonusLost": 0, "saveFailed": false},
	]
	for variant in variants:
		controller.farm_result = (variant as Dictionary).duplicate(true)
		var canvas = _audit_new("faille_fin")
		ui.set("draw_target", canvas)
		ui.call("_draw")
		_audit_record(result, "faille_fin", canvas)
	ui.set("draw_target", null)
	ui.free()
	controller.cleanup()


func _audit_farm_portal(result: Dictionary) -> void:
	var packed := load("res://scenes/farm.tscn") as PackedScene
	if packed == null:
		_audit_fail(result, "portail", "scène farm.tscn absente")
		return
	var screen := packed.instantiate()
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(App.STAGE_SIZE)
	screen.call("_ready")
	screen.call("setup", {"renderMode": true, "state": _audit_state(), "dailyDate": "2026-12-19"})
	var state: ShipState = screen.get("state")
	if state == null:
		_audit_fail(result, "portail", "état du portail absent")
		screen.free()
		return
	var canvas = _audit_new("portail")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	state.pending_reward = {"grabber": 1}
	canvas = _audit_new("portail/attente")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	state.pending_reward = {}
	screen.set("state", null)
	canvas = _audit_new("portail/sans-profil")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	screen.set("state", state)
	var invalid := _audit_state()
	invalid.modules.clear()
	screen.set("state", invalid)
	canvas = _audit_new("portail/vaisseau-invalide")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	screen.set("state", state)
	state.record_daily_attempt("2026-12-19", 3, 5, true)
	canvas = _audit_new("portail/defi-termine")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	for key in ["UI_FARM_PORTAL_SAVE_FAILED", "UI_FARM_LAUNCH_PENDING", "UI_DAILY_ALREADY"]:
		screen.set("notice", DataStore.get_text(key, "default"))
		canvas = _audit_new("portail/notice")
		screen.set("draw_target", canvas)
		screen.call("_draw")
		_audit_record(result, "portail", canvas)
	screen.set("notice", "")
	screen.free()


func _audit_pause(result: Dictionary) -> void:
	var entry: Dictionary = result.get("pause", {"errors": [], "texts": []})
	for farm_mode in [false, true]:
		var screen := GameScreen.new()
		var stage := Control.new()
		stage.size = Vector2(App.STAGE_SIZE)
		screen.add_child(stage)
		screen.set("_stage", stage)
		screen.set("_farm_mode", farm_mode)
		screen.call("_build_pause_layer")
		var title: Label = screen.get("_pause_title")
		var resume: Button = screen.get("_pause_resume")
		var quit: Button = screen.get("_pause_quit")
		if title == null or resume == null or quit == null:
			entry["errors"].append("pause : contrôles absents (mode %s)" % str(farm_mode))
			screen.free()
			continue
		entry["texts"].append(title.text)
		entry["texts"].append(resume.text)
		entry["texts"].append(quit.text)
		var section: Label = screen.get("_pause_touch_section")
		var touch_buttons: Dictionary = screen.get("_pause_touch_buttons")
		if section == null or touch_buttons.size() != 9:
			entry["errors"].append("pause : réglages tactiles incomplets (mode %s)" % str(farm_mode))
			screen.free()
			continue
		entry["texts"].append(section.text)
		var extra_controls: Array = [section]
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var touch_button := touch_buttons.get(setting) as Button
			if touch_button == null:
				entry["errors"].append("pause : bouton tactile « %s » absent (mode %s)" % [
					str(setting), str(farm_mode)])
				continue
			entry["texts"].append(touch_button.text)
			extra_controls.append(touch_button)
		# Variante opposée : couvre les libellés FIXE, GAUCHER, MILIEU,
		# EFFETS RÉDUITS et les valeurs formatées dans les trois langues.
		var controller := GameController.new()
		screen.set("controller", controller)
		controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": true,
			"anchorSlot": 1, "scale": 1.2, "opacity": 0.4, "sensitivity": 0.7,
			"effectsQuality": "low", "fpsCap": 30, "haptics": false})
		screen.call("_refresh_pause_text")
		entry["texts"].append(section.text)
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var variant_button := touch_buttons.get(setting) as Button
			if variant_button != null:
				entry["texts"].append(variant_button.text)
		# Variante graphismes moyens : couvre le libellé intermédiaire.
		controller.apply_touch_settings({"effectsQuality": "medium", "fpsCap": 60})
		screen.call("_refresh_pause_text")
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var medium_button := touch_buttons.get(setting) as Button
			if medium_button != null:
				entry["texts"].append(medium_button.text)
		# Variante dynamique : couvre le troisième libellé de mode.
		controller.apply_touch_settings({"touchMode": "dynamic"})
		screen.call("_refresh_pause_text")
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var dynamic_button := touch_buttons.get(setting) as Button
			if dynamic_button != null:
				entry["texts"].append(dynamic_button.text)
		screen.set("controller", null)
		controller.cleanup()
		var box := title.get_parent() as VBoxContainer
		var panel := box.get_parent() as PanelContainer if box != null else null
		if panel == null or box == null:
			entry["errors"].append("pause : panneau ou boîte absents (mode %s)" % str(farm_mode))
			screen.free()
			continue
		## Godot calcule lui-même la taille minimale réelle du panneau et de
		## chaque contrôle (police, StyleBox, marges, séparation du VBox) :
		## aucune largeur ni hauteur n'est recopiée ici.
		var panel_min := panel.get_combined_minimum_size()
		if panel_min.x > panel.size.x + 0.01 or panel_min.y > panel.size.y + 0.01:
			entry["errors"].append(
				"pause : panneau requis %.2f × %.2f > %.2f × %.2f (mode %s)" % [
					panel_min.x, panel_min.y, panel.size.x, panel.size.y, str(farm_mode)])
		var box_min := box.get_combined_minimum_size()
		if box_min.x > panel_min.x + 0.01 and box_min.x > panel.size.x + 0.01:
			entry["errors"].append("pause : boîte %.2f > panneau %.2f (mode %s)" % [
				box_min.x, panel.size.x, str(farm_mode)])
		for control_value in [title, resume, quit] + extra_controls:
			var control := control_value as Control
			var control_min := control.get_combined_minimum_size()
			if control_min.x > panel.size.x + 0.01:
				entry["errors"].append("pause : contrôle « %s » requis %.2f > %.2f (mode %s)" % [
					str(control_value.get("text")), control_min.x, panel.size.x, str(farm_mode)])
		screen.free()
	result["pause"] = entry
