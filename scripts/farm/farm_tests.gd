extends Node
## Tests du mode Faille.
##
## Lancer :
##   godot --headless --path . -- --verify-farm
##
## La suite construit un vrai GameScreen et avance la boucle fixe, afin de
## tester la banque et la sauvegarde réelles, pas seulement FarmRun isolé.

const FARM_SCREEN := preload("res://scripts/farm/farm_screen.gd")
const FARM_ALERTS := preload("res://scripts/game/farm_alerts.gd")
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const GAME_HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
## FarmRun est chargé par `preload`, pas par `class_name` : une classe globale
## Godot n'est enregistrée que dans `.godot/global_script_class_cache.cfg`,
## absent d'un export PCK, donc introuvable au chargement (même piège que
## `docs/UI-SCREEN-PATTERN.md`).
const FARM_RUN := preload("res://scripts/game/farm_run.gd")
const DAILY_CHALLENGE := preload("res://scripts/progression/daily_challenge.gd")
const FARM_SAVE := "user://farm_mode_extract_test.json"
const FARM_LOSS_SAVE := "user://farm_mode_loss_test.json"
const FARM_EMPTY_SAVE := "user://farm_mode_empty_test.json"
const FARM_ABANDON_SAVE := "user://farm_mode_abandon_test.json"
const FARM_CONFIRM_SAVE := "user://farm_mode_confirm_test.json"
const FARM_ALERT_SAVE := "user://farm_mode_alert_test.json"
const FARM_DAILY_SAVE := "user://farm_mode_daily_test.json"
## Anciennes zones du portail, avant la refonte HUD. Leurs centres doivent
## rester muets : seuls les boutons du hangar répondent. L'ancienne zone de
## LANCER chevauche les deux nouveaux boutons : seuls ses points hors des
## nouvelles zones sont testés.
const LEGACY_BACK_RECT := Rect2(28, 428, 112, 30)
const LEGACY_LAUNCH_RECT := Rect2(518, 404, 266, 48)

var _checks := 0
var _failures := 0
var _case := ""
var _details: Array = []


func _ready() -> void:
	_run()


func _check(label: String, condition: bool, detail: String = "") -> void:
	_checks += 1
	if not condition:
		_failures += 1
		_details.append({"case": _case, "label": label, "detail": detail})
		push_error("[Farm] %s : %s %s" % [_case, label, detail])


func _start(name: String) -> void:
	_case = name


func _run() -> void:
	_test_profile_roundtrip()
	_test_arena()
	_test_endless_climb()
	_test_endless_fuel()
	_test_natural_waves()
	_test_boss_waves()
	_test_live_combat()
	_test_reward_curve()
	await _test_farm_alerts()
	await _test_extraction()
	await _test_extract_confirmation()
	await _test_empty_extraction()
	await _test_loss()
	await _test_abandon()
	await _test_daily_game()
	_test_portal()
	await _test_wide_portal()
	_test_hit_zones()
	_test_entry_buttons()

	var report := {
		"ok": _failures == 0,
		"checks": _checks,
		"failures": _failures,
		"failureDetails": _details,
	}
	var output := App.report_path("farm/verify-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("FARM_REPORT " + JSON.stringify(report))
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if _failures == 0 else 1)


func _clean(path: String) -> void:
	for suffix in ["", ".tmp", ".bak", ".bak.tmp", ".prev", ".reset", ".reset.tmp"]:
		var absolute := App.absolute_path(path + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _test_profile_roundtrip() -> void:
	_start("profil")
	var state := ShipState.create_default()
	state.farm_best_wave = 17
	state.farm_runs = 4
	state.farm_best_combo = 9
	state.farm_total_crystals = 321
	var restored := ShipState.new(ModuleCatalog.new())
	_check("profil Faille relu", restored.from_dict(state.to_dict()), restored.error)
	_check("record de vague persisté", restored.farm_best_wave == 17)
	_check("compteurs de Faille persistés",
		restored.farm_runs == 4 and restored.farm_best_combo == 9
		and restored.farm_total_crystals == 321)
	_check("aucun déblocage de planète ajouté",
		restored.completed_levels.is_empty() and restored.max_completed_level == 0)


func _test_arena() -> void:
	_start("niveau ouvert")
	var state := ShipState.create_default()
	state.crystals = 0
	var controller := GameController.new()
	_check("niveau ouvert chargé", controller.setup_farm(state, 777), controller.level.error)
	_check("mode Faille actif", controller.farm_mode and controller.state.is_playing())
	_check("dimensions du niveau ouvert",
		int(controller.level.current.get("width", 0)) == LevelManager.FARM_WIDTH
		and int(controller.level.current.get("height", 0)) == LevelManager.FARM_HEIGHT)
	_check("aucun objectif activé", not controller.objective.activated)
	_check("aucune base alien", controller.enemies.boss.parts.is_empty())
	_check("les trois tailles sont disponibles",
		controller.enemies.config.settings.has("small")
		and controller.enemies.config.settings.has("middle")
		and controller.enemies.config.settings.has("big"))
	_check("aucune vague de campagne", controller.enemies.config.waves.is_empty())
	_check("directeur infini présent", controller.enemies.farm != null)
	_check("pas de ressources de planète persistées",
		state.saved_level_resources(-1, 0) == null)
	_check("extraction refusée avant le départ", not controller.farm_extract())
	controller.camera = Vector2(0, 12)
	controller.enemies.camera = Vector2(0, 12)
	var top_spawn := controller.enemies.farm._spawn_position()
	_check("spawn de secours près du bord haut", top_spawn != Vector2.ZERO
		and not controller.enemies.environment.terrain.is_ground_world(top_spawn),
		str(top_spawn))
	var terrain := controller.level.terrain
	_check("aucun mur latéral", not terrain.is_ground_cell(0, 30)
		and not terrain.is_ground_cell(LevelManager.FARM_WIDTH - 1, 30))
	_check("aucun plafond", not terrain.is_ground_cell(LevelManager.FARM_WIDTH / 2, 0))
	_check("sol d'entrée présent",
		terrain.is_ground_cell(0, LevelManager.FARM_HEIGHT - 1)
		and terrain.is_ground_cell(LevelManager.FARM_WIDTH - 1,
			LevelManager.FARM_HEIGHT - 1))
	var lane_clear := true
	for y in range(12, LevelManager.FARM_HEIGHT - 10, 3):
		for x in range(7, 12):
			if terrain.is_ground_cell(x, y):
				lane_clear = false
				break
		if not lane_clear:
			break
	_check("montée centrale toujours libre", lane_clear)
	_check("amas de roche présents", terrain.solid_cells > LevelManager.FARM_WIDTH)
	for _index in range(220):
		controller.step()
	_check("vague lancée", controller.enemies.farm.wave >= 1)
	_check("extraction ouverte pendant la vague", controller.farm_can_extract())
	_check("aliens créés", controller.enemies.enemies.size() > 0)
	_check("objectif toujours inactif", not controller.objective.activated)
	_check("pas de niveau terminé", state.completed_levels.is_empty())
	_check("pas de tentative de campagne consommée", state.tries == 0)
	controller.cleanup()


func _test_endless_climb() -> void:
	_start("montée sans fin")
	var state := ShipState.create_default()
	var controller := GameController.new()
	_check("niveau de montée chargé", controller.setup_farm(state, 5151),
		controller.level.error)
	if controller.ship == null:
		controller.cleanup()
		return
	var terrain := controller.level.terrain
	var initial_height := terrain.height
	# Milieu de la fenêtre : le vaisseau avance librement et la caméra suit.
	var mid_y := 2000.0
	controller.debug_place_ship(Vector2(450.0, mid_y))
	var camera_before_climb := controller.camera.y
	controller.set_input({"up": true})
	for _index in range(30):
		controller.step()
	controller.set_input({})
	_check("le vaisseau avance au milieu de la Faille",
		controller.ship.position.y < mid_y - 1.0,
		"%.1f → %.1f" % [mid_y, controller.ship.position.y])
	_check("la caméra suit la montée",
		controller.camera.y < camera_before_climb - 0.5,
		"%.1f → %.1f" % [camera_before_climb, controller.camera.y])
	# Repli de spawn quand la caméra est collée au sommet : la bande autour de
	# la caméra remplace les tirages au-dessus du monde.
	controller.camera = Vector2(58.0, 12.0)
	var fallback: Vector2 = controller.enemies.farm._spawn_position()
	_check("repli de spawn dans la fenêtre", fallback.y >= 80.0
		and fallback.y <= terrain.world_size().y - 80.0, str(fallback))
	# Montée réelle au seuil : le vaisseau, la caméra et le fond restent stables.
	var climb_start := LevelManager.FARM_REBASE_Y + 80.0
	controller.debug_place_ship(Vector2(450.0, climb_start))
	controller.set_input({"up": true})
	var height_before := terrain.height
	var screen_before := controller.ship.position.y - controller.camera.y
	var camera_climb_before := controller.camera.y
	var background_before := controller.background_camera().y
	var climb_frames := 0
	while terrain.height == height_before and climb_frames < 300:
		screen_before = controller.ship.position.y - controller.camera.y
		background_before = controller.background_camera().y
		camera_climb_before = controller.camera.y
		controller.step()
		climb_frames += 1
	controller.set_input({})
	_check("le monde s'étend pendant une vraie montée",
		terrain.height == height_before + LevelManager.FARM_REBASE_ROWS,
		"%d frames" % climb_frames)
	_check("la caméra monte au seuil",
		controller.camera.y > camera_climb_before + 1000.0,
		"%.1f → %.1f" % [camera_climb_before, controller.camera.y])
	_check("le vaisseau reste à l'écran au seuil",
		absf((controller.ship.position.y - controller.camera.y) - screen_before) < 40.0,
		"%.1f → %.1f" % [screen_before,
			controller.ship.position.y - controller.camera.y])
	_check("le fond parallaxe ne saute pas",
		absf(controller.background_camera().y - background_before) < 40.0,
		"%.1f → %.1f" % [background_before, controller.background_camera().y])
	# Deuxième extension près du sommet, puis contrôle de la voie centrale.
	var heights: Array = [terrain.height]
	var shield_effect := GameEffect.create_shield_hit(
		Vector2(300.0, 200.0), 40.0, Vector2.RIGHT)
	controller.projectiles.effects.append(shield_effect)
	var arc_projectile := GameProjectile.new()
	arc_projectile.kind = "arc"
	arc_projectile.position = Vector2(320.0, 240.0)
	arc_projectile.previous_position = arc_projectile.position
	arc_projectile.arc_points = [Vector2(320.0, 240.0), Vector2(380.0, 260.0)]
	arc_projectile.arc_frames = 8
	controller.projectiles.projectiles.append(arc_projectile)
	var anchor_before := shield_effect.anchor.y
	var arc_before := (arc_projectile.arc_points[0] as Vector2).y
	controller.debug_place_ship(Vector2(450.0, 100.0))
	var camera_before := controller.camera.y
	controller.step()
	heights.append(terrain.height)
	var rebase_delta := float(LevelManager.FARM_REBASE_ROWS * LevelManager.CELL)
	_check("extension : ancre du bouclier et éclair Tesla décalés",
		controller.camera.y > camera_before + 1000.0
		and is_equal_approx(shield_effect.anchor.y - anchor_before, rebase_delta)
		and is_equal_approx((arc_projectile.arc_points[0] as Vector2).y - arc_before,
			rebase_delta),
		"attendu %.1f, caméra %.1f, ancre %.1f, arc %.1f" % [rebase_delta,
			controller.camera.y - camera_before,
			shield_effect.anchor.y - anchor_before,
			(arc_projectile.arc_points[0] as Vector2).y - arc_before])
	_check("le monde s'étend au sommet",
		terrain.height == int(heights[heights.size() - 2])
			+ LevelManager.FARM_REBASE_ROWS,
		"→ %d" % terrain.height)
	_check("la caméra suit le décalage", controller.camera.y > camera_before,
		"%.1f → %.1f" % [camera_before, controller.camera.y])
	_check("la voie centrale reste libre après extension",
		not terrain.is_ground_cell(9, 10)
		and not terrain.is_ground_cell(7, 20)
		and not terrain.is_ground_cell(11, 25))
	_check("le monde a dépassé sa hauteur de départ",
		terrain.height >= initial_height + LevelManager.FARM_REBASE_ROWS * 2)
	controller.cleanup()


func _test_endless_fuel() -> void:
	_start("carburant sans fin")
	var state := ShipState.create_default()
	var controller := GameController.new()
	_check("niveau de carburant chargé", controller.setup_farm(state, 6060),
		controller.level.error)
	if controller.ship == null:
		controller.cleanup()
		return
	var ship := controller.ship
	_check("réacteur entretenu par la Faille, jauge de campagne masquée",
		ship.unlimited_fuel and not GAME_HUD_SKIN.shows_fuel_gauge(controller))
	# Pire cas : un réservoir vide, comme après une longue session actuelle.
	ship.current_fuel = 0.0
	controller.set_input({"up": true})
	var start := ship.position
	for _index in range(90):
		controller.step()
	controller.set_input({})
	_check("la Faille propulse un réservoir vide",
		ship.position.y < start.y - 1.0,
		"%.2f → %.2f" % [start.y, ship.position.y])
	_check("le carburant ne baisse pas",
		ship.current_fuel >= float(maxi(1, ship.total_fuel)),
		"%.2f / %d" % [ship.current_fuel, ship.total_fuel])
	controller.cleanup()


func _test_natural_waves() -> void:
	_start("vagues naturelles")
	var state := ShipState.create_default()
	var controller := GameController.new()
	_check("niveau naturel chargé", controller.setup_farm(state, 4242), controller.level.error)
	# Vaisseau de démonstration rendu volontairement increvable et très offensif :
	# ce test vérifie la boucle vague → nettoyage → intermission → vague suivante,
	# pas l'équilibrage des dégâts (couvert par la courbe et les tests de jeu).
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null:
			continue
		module.max_hp = 9999
		module.hp = 9999
		if module.is_shooter:
			module.damage = 999
			module.delay = 1
			module.current_delay = 0
	var best_wave := 0
	for _index in range(260):
		controller.step()
	var farm := controller.enemies.farm
	var first_wave := farm.wave if farm != null else 0
	# Les tourelles exigent normalement une visée ; pour ce test de directeur on
	# retire les aliens dès qu'ils apparaissent. Ce qui est vérifié ici est le
	# passage vague → intermission → vague suivante, pas la visée du joueur.
	for _index in range(500):
		for value in controller.enemies.enemies.duplicate():
			var enemy := value as EnemyAlien
			if enemy != null:
				enemy.take_damage(999999)
		controller.step()
		if farm != null:
			best_wave = maxi(best_wave, farm.wave)
		if best_wave > first_wave:
			break
	_check("les vagues s'enchaînent sans objectif", best_wave > first_wave,
		"vague %d → %d" % [first_wave, best_wave])
	_check("aucun niveau de campagne terminé", state.completed_levels.is_empty())
	controller.cleanup()


func _test_boss_waves() -> void:
	_start("boss de palier")
	var run := FARM_RUN.new()
	_check("boss toutes les 5 vagues", FARM_RUN.is_boss_wave(5)
		and FARM_RUN.is_boss_wave(10) and FARM_RUN.is_boss_wave(15))
	_check("aucun boss hors palier", not FARM_RUN.is_boss_wave(4)
		and not FARM_RUN.is_boss_wave(6) and not FARM_RUN.is_boss_wave(0))
	var plan := run._build_plan(5)
	_check("boss en tête du plan", not plan.is_empty() and str(plan[0]) == "boss",
		str(plan))
	var boss_count := 0
	for value in plan:
		if str(value) == "boss":
			boss_count += 1
	_check("un seul boss par vague", boss_count == 1, str(boss_count))
	var state := ShipState.create_default()
	var controller := GameController.new()
	_check("niveau de boss chargé", controller.setup_farm(state, 8181),
		controller.level.error)
	if controller.enemies == null or controller.enemies.farm == null:
		controller.cleanup()
		return
	var farm := controller.enemies.farm
	var boss := farm.debug_start_boss(10, 10)
	_check("boss mobile créé", boss != null)
	if boss == null:
		controller.cleanup()
		return
	boss.max_hp = 5000000
	boss.hp = boss.max_hp
	boss.damage = 0
	var telegraph := false
	for _index in range(520):
		controller.step()
		if telegraph:
			continue
		for value in farm.events:
			var event := value as Dictionary
			if str(event.get("type", "")) == "boss_attack_telegraph":
				telegraph = true
				break
	_check("attaque télégraphiée annoncée", telegraph
		and farm.boss_attacks_started >= 1)
	_check("attaque du boss résolue", farm.boss_attacks_resolved >= 1,
		str(farm.boss_attacks_resolved))
	var strike := false
	var barrage := false
	var total_hits := 0
	for value in farm.events:
		var event := value as Dictionary
		match str(event.get("type", "")):
			"boss_strike":
				strike = true
				total_hits += int(event.get("hits", 0))
			"boss_attack_telegraph":
				if str(event.get("kind", "")) == "barrage":
					barrage = true
	_check("frappe du boss tracée", strike)
	_check("les attaques touchent des modules", total_hits > 0, str(total_hits))
	_check("barrage alterné annoncé", barrage and farm.boss_pattern >= 2,
		str(farm.boss_pattern))
	_check("barrage résolu", farm.boss_attacks_resolved >= 4,
		str(farm.boss_attacks_resolved))
	_check("VFX du boss dans le budget", farm.boss_vfx_peak > 0
		and farm.boss_vfx_peak <= FARM_RUN.BOSS_VFX_BUDGET,
		"%d/%d" % [farm.boss_vfx_peak, FARM_RUN.BOSS_VFX_BUDGET])
	# Saturation volontaire : le plafond doit refuser les explosions en trop.
	var tagged := farm.debug_saturate_boss_vfx(20)
	_check("plafond VFX du boss bloquant", tagged == FARM_RUN.BOSS_VFX_BUDGET,
		str(tagged))
	var after_overflow := farm.debug_saturate_boss_vfx(8)
	_check("plafond VFX du boss stable",
		after_overflow == FARM_RUN.BOSS_VFX_BUDGET, str(after_overflow))
	var pending_before := farm.pending_crystals
	boss.take_damage(999999999)
	for _index in range(4):
		controller.step()
	_check("boss vaincu nettoyé", farm.boss == null and farm.boss_defeated == 1)
	_check("prime de boss payée", farm.pending_crystals > pending_before,
		"%d → %d" % [pending_before, farm.pending_crystals])
	var boss_clear_banner := DataStore.get_text("UI_FARM_BANNER_BOSS_CLEARED", "default")
	var boss_clear_reward := -1
	var boss_clear_gain := -1
	for event in farm.events:
		var event_type := str(event.get("type", ""))
		if event_type == "boss_defeated":
			boss_clear_reward = int(event.get("reward", 0))
		elif event_type == "wave_cleared" and int(event.get("wave", -1)) == farm.wave:
			boss_clear_gain = int(event.get("gain", 0))
	var boss_clear_ok := not boss_clear_banner.is_empty() \
		and boss_clear_reward >= 0 and boss_clear_gain >= 0
	if boss_clear_ok:
		boss_clear_banner = boss_clear_banner % [
			boss_clear_reward, farm.wave, boss_clear_gain]
	_check("bandeau conserve la prime", boss_clear_ok and farm.banner == boss_clear_banner,
		farm.banner)
	controller.cleanup()
	# Le vrai chemin de vague 5 doit créer le boss depuis le plan, sans
	# passer par le point d'entrée de debug du test précédent.
	var natural_state := ShipState.create_default()
	var natural := GameController.new()
	_check("niveau vague 5 chargé", natural.setup_farm(natural_state, 777),
		natural.level.error)
	if natural.enemies != null and natural.enemies.farm != null:
		var natural_farm := natural.enemies.farm
		natural_farm.debug_stop_spawning()
		# `_start_wave` incrémente la vague : on place le compteur juste avant
		# le palier pour exercer le vrai chemin de la vague 5.
		natural_farm.wave = 4
		natural_farm._start_wave(0)
		natural_farm._spawn_next()
		var natural_boss: EnemyAlien = natural_farm.boss
		_check("vague 5 naturelle : boss", natural_farm.wave == 5
			and natural_boss != null and natural_boss.is_farm_boss,
			"vague=%d, boss=%s, farmBoss=%s" % [natural_farm.wave,
				str(natural_boss != null),
				str(natural_boss.is_farm_boss if natural_boss != null else false)])
	natural.cleanup()


func _test_live_combat() -> void:
	_start("combat réel")
	var state := ShipState.create_demo()
	var controller := GameController.new()
	_check("niveau de combat chargé", controller.setup_farm(state, 9090), controller.level.error)
	for _index in range(180):
		controller.step()
	var target: EnemyAlien = null
	for value in controller.enemies.enemies:
		target = value as EnemyAlien
		if target != null:
			break
	_check("cible de combat disponible", target != null)
	if target == null:
		controller.cleanup()
		return
	var hp_before := target.hp
	for _index in range(600):
		if not target.dead:
			controller.set_pointer(target.position - controller.camera, true)
		controller.step()
		if target.dead:
			break
	controller.set_pointer(Vector2.ZERO, false)
	_check("les tourelles de la Faille blessent réellement",
		target.dead or target.hp < hp_before, "%d → %d" % [hp_before, target.hp])
	controller.cleanup()


func _test_reward_curve() -> void:
	_start("courbe de récompense")
	var run := FARM_RUN.new()
	var first := run.wave_reward(1, 0)
	var mid := run.wave_reward(15, 0)
	var late := run.wave_reward(60, 0)
	_check("premier bonus positif", first > 0)
	_check("bonus plafonné après la décroissance", late > 0 and late < mid,
		"%d / %d" % [late, mid])
	_check("la série augmente le bonus", run.wave_reward(15, 10) > mid)
	_check("le bonus ne descend jamais sous 1", run.wave_reward(500, 0) >= 1)
	var risk_first := run.risk_bonus_gain(1, 0)
	var risk_wave := run.risk_bonus_gain(10, 0)
	var risk_streak := run.risk_bonus_gain(1, 10)
	_check("bonus de risque positif", risk_first > 0)
	_check("bonus de risque porté par la vague", risk_wave > risk_first,
		"%d → %d" % [risk_first, risk_wave])
	_check("bonus de risque porté par la série", risk_streak > risk_first,
		"%d → %d" % [risk_first, risk_streak])
	_check("bonus de risque plafonné",
		run.risk_bonus_gain(60, 10) == run.risk_bonus_gain(30, 10))
	var risk_run := FARM_RUN.new()
	risk_run.wave = 2
	risk_run.combo = 2
	risk_run.no_damage_wave = true
	risk_run._clear_wave()
	_check("vague sans dégât ajoute le bonus de risque",
		risk_run.risk_bonus == risk_run.risk_bonus_gain(2, 3),
		"%d / %d" % [risk_run.risk_bonus, risk_run.risk_bonus_gain(2, 3)])
	var dirty_run := FARM_RUN.new()
	dirty_run.wave = 3
	dirty_run.no_damage_wave = false
	dirty_run._clear_wave()
	_check("vague avec dégât : aucun bonus de risque", dirty_run.risk_bonus == 0,
		str(dirty_run.risk_bonus))
	run.combo = 4
	run.no_damage_wave = true
	run.risk_bonus = 12
	run.on_ship_damage(3)
	_check("une touche casse la série", run.combo == 0 and run.damage_taken == 3)
	_check("une touche perd le bonus de risque", run.risk_bonus == 0,
		str(run.risk_bonus))
	_check("une touche mémorise le montant perdu", run.risk_bonus_lost == 12,
		str(run.risk_bonus_lost))
	var plan := run._build_plan(60)
	_check("plan de vague plafonné", plan.size() <= FARM_RUN.MAX_ACTIVE_ENEMIES,
		str(plan.size()))
	var low := {"hp": 10, "damage": 1, "delay": 180, "speed": 0.05, "attackSpeed": 0.05}
	var capped := low.duplicate(true)
	run.wave = 25
	run._apply_wave_scaling(low)
	run.wave = 60
	run._apply_wave_scaling(capped)
	_check("PV et dégâts plafonnés au palier 24",
		int(low["hp"]) == int(capped["hp"]) and int(low["damage"]) == int(capped["damage"]))


func _test_farm_alerts() -> void:
	_start("alertes hors écran")
	var state := ShipState.create_default()
	var screen := _make_screen(state, FARM_ALERT_SAVE)
	_check("écran Faille des alertes démarré", screen.controller != null)
	if screen.controller == null:
		return
	screen.advance_frames(170)
	var controller := screen.controller
	controller.projectiles.clear()
	controller.enemies.enemies.clear()
	controller.enemies.spies.clear()
	var camera := controller.camera
	var profile := {"id": "alert_test", "bounds": 12.0, "hpBase": 1,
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
	var incoming := controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 240), 0.0, 1, 0, null)
	var outgoing := controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(860, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_test_bullet(
		camera + Vector2(-40, 200), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(410, 530), -PI / 2.0, 1, 0, null)
	var alerts := FARM_ALERTS.collect(controller, Vector2(820, 480))
	_check("deux ennemis hors écran comptés en haut",
		int(alerts["top"]["enemies"]) == 2, str(alerts["top"]["enemies"]))
	_check("ennemi visible ignoré",
		int(alerts["top"]["enemies"]) + int(alerts["top"]["shots"]) == 2)
	_check("tir entrant hors écran compté à gauche",
		int(alerts["left"]["shots"]) == 1, str(alerts["left"]["shots"]))
	_check("tir entrant créé", incoming != null)
	_check("tir sortant ignoré", outgoing != null
		and int(alerts["right"]["shots"]) == 0)
	_check("tir allié ignoré", int(alerts["left"]["shots"]) == 1)
	_check("ennemi partiellement coupé compté à gauche",
		int(alerts["left"]["enemies"]) == 1, str(alerts["left"]["enemies"]))
	_check("ennemi hors écran compté à droite",
		int(alerts["right"]["enemies"]) == 1, str(alerts["right"]["enemies"]))
	_check("espion hors écran compté en bas",
		int(alerts["bottom"]["enemies"]) == 1, str(alerts["bottom"]["enemies"]))
	_check("tir entrant compté en bas",
		int(alerts["bottom"]["shots"]) == 1, str(alerts["bottom"]["shots"]))
	var top_entry: Dictionary = alerts["top"]
	var anchor := FARM_ALERTS.alert_anchor("top", top_entry,
		Vector2(820, 480), 120.0)
	_check("bandeau haut sous le HUD",
		anchor.y >= 100.0 and anchor.y <= 130.0, str(anchor))
	var right_anchor := FARM_ALERTS.alert_anchor("right", alerts["right"],
		Vector2(820, 480), 120.0)
	_check("bandeau droit aligné sur la menace",
		is_equal_approx(right_anchor.y, 120.0), str(right_anchor))
	var bottom_anchor := FARM_ALERTS.alert_anchor("bottom", alerts["bottom"],
		Vector2(820, 480), 120.0)
	var back := HUD_GEOMETRY.back_rect()
	_check("bandeau bas avant le bouton retour",
		bottom_anchor.x + 60.0 < back.position.x, str(bottom_anchor))
	screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_ALERT_SAVE)


func _make_screen(state: ShipState, path: String) -> GameScreen:
	_clean(path)
	var screen := GameScreen.new()
	screen.size = Vector2(App.STAGE_SIZE)
	add_child(screen)
	screen.setup({
		"state": state,
		"savePath": path,
		"farm": true,
		"farmSeed": 12345,
	})
	screen.set_process(false)
	return screen


func _test_extraction() -> void:
	_start("extraction")
	var state := ShipState.create_default()
	state.crystals = 0
	state.score = 500
	var screen := _make_screen(state, FARM_SAVE)
	_check("écran Faille démarré", screen.controller != null and screen.controller.farm_mode)
	if screen.controller == null:
		return
	screen.advance_frames(170)
	var farm := screen.controller.enemies.farm
	_check("vague en cours avant extraction", farm != null and farm.wave >= 1)
	if farm == null:
		return
	# Vider le décor de ses ressources initiales : le test mesure uniquement
	# les cristaux chargés dans le vaisseau et le bonus de vague.
	screen.controller.environment.resources.clear()
	screen.controller.environment.crystals_collected = 0
	farm.pending_crystals = 40
	farm.risk_bonus = 9
	screen.controller.state.score = 99
	var module: GameShipModule = null
	for value in screen.controller.ship.modules:
		var candidate := value as GameShipModule
		if candidate != null and candidate.alive:
			module = candidate
			break
	if module != null:
		module.loaded_items.append("res_C")
		module.loaded_items.append("res_R")
	_check("extraction acceptée", screen.controller.farm_extract())
	_check("phase de fin Faille", screen.controller.state.phase == GameState.Phase.WON
		and screen.controller.state.reason == "farm_extracted")
	_check("banque d'extraction à 100 %", state.crystals == 50, str(state.crystals))
	_check("rare conservé à 100 %", state.crystals_r == 2, str(state.crystals_r))
	_check("run compté", state.farm_runs == 1 and state.farm_best_wave >= 1)
	_check("butin total cumulé", state.farm_total_crystals == 50)
	var farm_entry: Dictionary = state.economy_history[0] if state.economy_history.size() == 2 else {}
	var farm_gather: Dictionary = state.economy_history[1] if state.economy_history.size() == 2 else {}
	_check("historique Faille : butin et récolte tracés",
		state.economy_history.size() == 2
		and str(farm_entry.get("kind", "")) == "farm"
		and int(farm_entry.get("amount", 0)) == 50
		and int(farm_entry.get("balance", -1)) == 50
		and int((farm_entry.get("detail", {}) as Dictionary).get("wave", 0)) == state.farm_best_wave
		and str(farm_gather.get("kind", "")) == "gather"
		and str(farm_gather.get("currency", "")) == "R"
		and int(farm_gather.get("amount", 0)) == 1
		and int(farm_gather.get("balance", -1)) == state.crystals_r,
		str(state.economy_history))
	_check("aucune planète complétée", state.completed_levels.is_empty())
	_check("aucune récompense de campagne", state.pending_reward.is_empty())
	_check("aucun essai de campagne", state.tries == 0)
	_check("score de campagne inchangé", state.score == 500, str(state.score))
	_check("résultat Faille disponible", int(screen.controller.farm_result.get("crystals", -1)) == 50)
	_check("bonus de risque sécurisé à l'extraction",
		int(screen.controller.farm_result.get("riskBonus", 0)) == 9
		and int(screen.controller.farm_result.get("riskBonusSecured", 0)) == 9)
	var reloaded := ShipState.new(ModuleCatalog.new())
	_check("sauvegarde de Faille relue", reloaded.load_from_file(FARM_SAVE), reloaded.error)
	_check("statistiques sauvegardées",
		reloaded.farm_runs == 1 and reloaded.farm_best_wave >= 1
		and reloaded.farm_total_crystals == 50)
	screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_SAVE)


func _test_empty_extraction() -> void:
	_start("extraction sans butin")
	var state := ShipState.create_default()
	state.crystals = 0
	var screen := _make_screen(state, FARM_EMPTY_SAVE)
	_check("écran Faille vide démarré", screen.controller != null)
	if screen.controller == null:
		return
	_check("aucune ressource ambiante offerte",
		screen.controller.environment.resources.is_empty(),
		str(screen.controller.environment.resources.size()))
	screen.advance_frames(170)
	_check("extraction vide acceptée pendant la vague", screen.controller.farm_extract())
	_check("aucun cristal gratuit", state.crystals == 0, str(state.crystals))
	_check("extraction vide tracée", state.farm_runs == 1
		and int(screen.controller.farm_result.get("crystals", -1)) == 0)
	_check("extraction vide : aucune opération nulle dans l'historique",
		state.economy_history.is_empty(), str(state.economy_history))
	screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_EMPTY_SAVE)


func _test_extract_confirmation() -> void:
	_start("confirmation d'extraction")
	var state := ShipState.create_default()
	state.crystals = 0
	var screen := _make_screen(state, FARM_CONFIRM_SAVE)
	_check("écran de confirmation démarré", screen.controller != null)
	if screen.controller == null:
		return
	screen.advance_frames(170)
	var farm := screen.controller.enemies.farm
	_check("Faille active pour la confirmation", farm != null)
	if farm == null:
		return
	screen.controller.environment.resources.clear()
	screen.controller.environment.crystals_collected = 0
	farm.pending_crystals = 0
	farm.risk_bonus = 5
	var old_top := Vector2(592, 29)
	screen.call("_begin_pointer", old_top)
	var top_inactive := screen.controller.state.is_playing() \
		and int(screen.get("_farm_confirm_frames")) == 0
	var center := GameUI.BACK_RECT.get_center()
	screen.call("_begin_pointer", center)
	_check("premier clic d'extraction sans effet, ancien bouton du haut inactif",
		top_inactive and screen.controller.state.is_playing()
		and int(screen.get("_farm_confirm_frames")) > 0)
	# La pause manuelle ne doit pas consommer la confirmation ; on passe par
	# le vrai `_set_paused` et `_process`, pas seulement par `_tick`.
	screen.call("_set_paused", true)
	var paused_started := bool(screen.get("_paused"))
	screen.call("_process", 0.5)
	var frozen := paused_started and int(screen.get("_farm_confirm_frames")) == 150 \
		and screen.ui.farm_confirm
	screen.call("_set_paused", false)
	_check("confirmation d'extraction gelée pendant la pause", frozen,
		"pause=%s, reste=%d, panneau=%s" % [str(paused_started),
			int(screen.get("_farm_confirm_frames")), str(screen.ui.farm_confirm)])
	# La minuterie avance au temps simulé (60 pas/s) : 74 images à 30 i/s
	# laissent 2 pas, la 75e image la termine.
	for _tick in range(74):
		screen.call("_tick_farm_confirm", 1.0 / 30.0)
	var remaining := int(screen.get("_farm_confirm_frames"))
	screen.call("_tick_farm_confirm", 1.0 / 30.0)
	_check("confirmation d'extraction : minuterie indépendante des FPS",
		remaining == 2 and int(screen.get("_farm_confirm_frames")) == 0
		and not screen.ui.farm_confirm,
		"reste %d, puis %d" % [remaining, int(screen.get("_farm_confirm_frames"))])
	# Un nouveau clic rouvre la confirmation, le suivant extrait.
	screen.call("_begin_pointer", center)
	screen.call("_begin_pointer", center)
	_check("second clic d'extraction confirmé",
		screen.controller.state.phase == GameState.Phase.WON)
	_check("extraction confirmée avec bonus", int(state.crystals) == 5,
		str(state.crystals))
	_check("bonus confirmé dans le résultat",
		int(screen.controller.farm_result.get("riskBonusSecured", 0)) == 5)
	screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_CONFIRM_SAVE)


func _test_loss() -> void:
	_start("destruction")
	var state := ShipState.create_default()
	state.crystals = 0
	var screen := _make_screen(state, FARM_LOSS_SAVE)
	_check("écran Faille de perte démarré", screen.controller != null)
	if screen.controller == null:
		return
	screen.advance_frames(20)
	screen.controller.environment.resources.clear()
	screen.controller.environment.crystals_collected = 0
	var farm := screen.controller.enemies.farm
	farm.pending_crystals = 10
	farm.risk_bonus = 9
	# Chemin réel d'une touche fatale : FarmRun perd le bonus avant que
	# l'état ne passe en défaite et que le panneau de fin ne soit construit.
	farm.on_ship_damage(1)
	var module: GameShipModule = null
	for value in screen.controller.ship.modules:
		var candidate := value as GameShipModule
		if candidate != null and candidate.alive:
			module = candidate
			break
	if module != null:
		for _index in range(3):
			module.loaded_items.append("res_C")
		for _index in range(2):
			module.loaded_items.append("res_R")
	screen.controller.state.lose("farm_test")
	_check("perte termine la Faille", screen.controller.state.phase == GameState.Phase.LOST)
	_check("moitié des cristaux conservée", state.crystals == 6, str(state.crystals))
	_check("moitié des ressources rares conservée", state.crystals_r == 2,
		str(state.crystals_r))
	_check("run compté après perte", state.farm_runs == 1)
	var loss_entry: Dictionary = state.economy_history[0] if state.economy_history.size() == 2 else {}
	var loss_gather: Dictionary = state.economy_history[1] if state.economy_history.size() == 2 else {}
	_check("historique Faille : perte à 50 % tracée",
		state.economy_history.size() == 2
		and str(loss_entry.get("kind", "")) == "farm"
		and int(loss_entry.get("amount", 0)) == 6
		and int(loss_entry.get("balance", -1)) == 6
		and int((loss_entry.get("detail", {}) as Dictionary).get("wave", 0)) == state.farm_best_wave
		and str(loss_gather.get("kind", "")) == "gather"
		and str(loss_gather.get("currency", "")) == "R"
		and int(loss_gather.get("amount", 0)) == 1
		and int(loss_gather.get("balance", -1)) == state.crystals_r,
		str(state.economy_history))
	_check("aucune planète complétée après perte", state.completed_levels.is_empty())
	_check("résultat de perte à 50 %",
		int(screen.controller.farm_result.get("salvage", -1)) == 50
		and int(screen.controller.farm_result.get("extracted", 1)) == 0
		and not bool(screen.controller.farm_result.get("abandoned", true)))
	_check("bonus de risque perdu à la destruction",
		int(screen.controller.farm_result.get("riskBonus", 1)) == 0
		and int(screen.controller.farm_result.get("riskBonusSecured", 1)) == 0
		and int(screen.controller.farm_result.get("riskBonusLost", 0)) == 9)
	screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_LOSS_SAVE)


func _test_abandon() -> void:
	_start("abandon")
	var prep_state := ShipState.create_default()
	var prep_screen := _make_screen(prep_state, FARM_ABANDON_SAVE)
	prep_screen.set("_render_mode", true)
	prep_screen.call("_begin_pointer", GameUI.BACK_RECT.get_center())
	_check("retour au portail pendant la préparation sans abandon",
		bool(prep_screen.get("_leaving"))
		and prep_screen.controller.state.is_playing()
		and prep_screen.controller.farm_result.is_empty()
		and prep_state.farm_runs == 0)
	prep_screen.queue_free()
	await get_tree().process_frame
	var state := ShipState.create_default()
	state.crystals = 2
	var screen := _make_screen(state, FARM_ABANDON_SAVE)
	_check("écran Faille d'abandon démarré", screen.controller != null)
	if screen.controller == null:
		return
	screen.advance_frames(170)
	var farm := screen.controller.enemies.farm
	_check("directeur d'abandon présent", farm != null)
	if farm != null:
		farm.risk_bonus = 7
	screen.call("_return_to_hangar")
	_check("abandon reste sur le panneau de fin",
		screen.controller.state.phase == GameState.Phase.LOST
		and screen.controller.state.reason == "farm_abandoned")
	_check("abandon distinct de la destruction",
		bool(screen.controller.farm_result.get("abandoned", false))
		and not bool(screen.controller.farm_result.get("extracted", true)))
	_check("abandon à la moitié du butin",
		int(screen.controller.farm_result.get("salvage", 0)) == FARM_RUN.LOSS_SALVAGE)
	_check("abandon compte le run", state.farm_runs == 1)
	_check("abandon perd le bonus de risque",
		int(screen.controller.farm_result.get("riskBonus", 0)) == 7
		and int(screen.controller.farm_result.get("riskBonusSecured", 1)) == 0)
	screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_ABANDON_SAVE)


func _test_daily_game() -> void:
	_start("défi quotidien hors ligne")
	_clean(FARM_DAILY_SAVE)
	var date_key := "2026-12-19"
	var state := ShipState.create_default()
	state.crystals = 0
	var screen := GameScreen.new()
	screen.size = Vector2(App.STAGE_SIZE)
	add_child(screen)
	screen.setup({
		"state": state,
		"savePath": FARM_DAILY_SAVE,
		"farm": true,
		"daily": true,
		"dailyDate": date_key,
		"farmSeed": 12345,
	})
	screen.set_process(false)
	_check("écran défi démarré", screen.controller != null and screen.controller.farm_mode)
	if screen.controller == null:
		screen.queue_free()
		await get_tree().process_frame
		_clean(FARM_DAILY_SAVE)
		return
	var expected_seed := DAILY_CHALLENGE.seed_for_date(date_key)
	_check("graine dérivée de la date, pas du paramètre",
		screen.controller.farm_seed == expected_seed and screen.controller.farm_seed != 12345,
		"%d / %d" % [screen.controller.farm_seed, expected_seed])
	screen.advance_frames(170)
	var farm := screen.controller.enemies.farm
	_check("vague de défi en cours", farm != null and farm.wave >= 1)
	if farm == null:
		screen.queue_free()
		await get_tree().process_frame
		_clean(FARM_DAILY_SAVE)
		return
	var wave_value := farm.wave
	var combo_value := farm.combo
	var expected_reward := DAILY_CHALLENGE.reward_for_wave(wave_value)
	screen.controller.environment.resources.clear()
	screen.controller.environment.crystals_collected = 0
	farm.pending_crystals = 40
	farm.risk_bonus = 0
	_check("extraction du défi acceptée", screen.controller.farm_extract())
	var result: Dictionary = screen.controller.farm_result
	var daily_result: Dictionary = result.get("daily", {})
	_check("résultat quotidien joint à la Faille",
		bool(daily_result.get("ok", false)) and str(result.get("dailyDate", "")) == date_key
		and int(result.get("dailyReward", -1)) == expected_reward,
		str(result))
	_check("tentative unique enregistrée et récompensée",
		state.daily_date == date_key and state.daily_attempted
		and state.daily_wave == wave_value and state.daily_combo == combo_value
		and state.daily_reward == expected_reward and state.daily_runs == 1
		and state.daily_best_wave == wave_value and state.daily_extracted,
		"vague %d / récompense %d / cristaux %d" % [state.daily_wave,
			state.daily_reward, state.crystals])
	var farm_crystals := int(result.get("crystals", 0))
	_check("cristaux de Faille + récompense plafonnée",
		farm_crystals == 40 and state.crystals == farm_crystals + expected_reward
		and state.crystals == farm_crystals + state.daily_reward,
		"%d + %d → %d" % [farm_crystals, expected_reward, state.crystals])
	var daily_farm_entry: Dictionary = state.economy_history[0] if state.economy_history.size() == 2 else {}
	var daily_entry: Dictionary = state.economy_history[1] if state.economy_history.size() == 2 else {}
	_check("historique défi : Faille et défi quotidien tracés",
		state.economy_history.size() == 2
		and str(daily_farm_entry.get("kind", "")) == "farm"
		and int(daily_farm_entry.get("amount", 0)) == 40
		and int((daily_farm_entry.get("detail", {}) as Dictionary).get("wave", 0)) == wave_value
		and str(daily_entry.get("kind", "")) == "daily"
		and int(daily_entry.get("amount", 0)) == expected_reward
		and int(daily_entry.get("balance", -1)) == state.crystals
		and int((daily_entry.get("detail", {}) as Dictionary).get("wave", 0)) == wave_value,
		str(state.economy_history))
	_check("Faille reste hors campagne",
		state.completed_levels.is_empty() and state.pending_reward.is_empty()
		and state.tries == 0)
	var reloaded := ShipState.new(ModuleCatalog.new())
	_check("défi relu depuis la sauvegarde disque",
		reloaded.load_from_file(FARM_DAILY_SAVE) and reloaded.daily_date == date_key
		and reloaded.daily_attempted and reloaded.daily_reward == expected_reward
		and reloaded.daily_runs == 1
		and JSON.stringify(reloaded.economy_history) == JSON.stringify(state.economy_history),
		reloaded.error)
	screen.queue_free()
	await get_tree().process_frame
	var second_state := ShipState.create_default()
	second_state.record_daily_attempt(date_key, 2, 0, true)
	var second := GameScreen.new()
	second.size = Vector2(App.STAGE_SIZE)
	add_child(second)
	second.setup({"state": second_state, "savePath": FARM_DAILY_SAVE, "farm": true,
		"daily": true, "dailyDate": date_key, "farmSeed": 12345})
	second.set_process(false)
	_check("seconde tentative du même jour refusée",
		second.controller == null and second_state.daily_runs == 1
		and second_state.crystals == 10)
	second.queue_free()
	await get_tree().process_frame
	var next_state := ShipState.create_default()
	next_state.record_daily_attempt(date_key, 2, 0, true)
	var next_screen := GameScreen.new()
	next_screen.size = Vector2(App.STAGE_SIZE)
	add_child(next_screen)
	next_screen.setup({"state": next_state, "savePath": FARM_DAILY_SAVE, "farm": true,
		"daily": true, "dailyDate": "2026-12-20", "farmSeed": 12345})
	next_screen.set_process(false)
	_check("jour suivant accepté avec sa propre graine",
		next_screen.controller != null
		and next_screen.controller.farm_seed == DAILY_CHALLENGE.seed_for_date("2026-12-20")
		and next_screen.controller.farm_seed != expected_seed)
	next_screen.queue_free()
	await get_tree().process_frame
	_clean(FARM_DAILY_SAVE)


func _test_portal() -> void:
	_start("portail")
	var state := ShipState.create_default()
	state.farm_best_wave = 12
	var packed := load("res://scenes/farm.tscn") as PackedScene
	_check("scène Faille chargeable par la route", packed != null)
	var screen: Control
	if packed != null:
		screen = packed.instantiate() as Control
	else:
		screen = FARM_SCREEN.new()
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(App.STAGE_SIZE)
	add_child(screen)
	screen.call("setup", {"renderMode": true, "state": state, "dailyDate": "2026-12-19"})
	_check("portail construit", screen.get("state") == state)
	_check("trois boutons de portail", (screen.call("button_rects") as Array).size() == 3)
	_check("état exposé", screen.call("get_state") == state)
	var launch: Dictionary = screen.call("launch_params")
	_check("le portail lance la Faille", bool(launch.get("farm", false))
		and launch.get("state") == state and str(launch.get("returnRoute", "")) == "farm")
	_check("graine de Faille renouvelée", int(launch.get("farmSeed", 0)) == 1337 + state.farm_runs * 7919)
	var daily_launch: Dictionary = screen.call("launch_daily_params")
	var daily_seed := DAILY_CHALLENGE.seed_for_date("2026-12-19")
	_check("le défi se lance avec la date et la graine locales",
		bool(daily_launch.get("farm", false)) and bool(daily_launch.get("daily", false))
		and daily_launch.get("state") == state
		and str(daily_launch.get("dailyDate", "")) == "2026-12-19"
		and int(daily_launch.get("farmSeed", 0)) == daily_seed
		and str(daily_launch.get("returnRoute", "")) == "farm", str(daily_launch))
	var joy_up := InputEventJoypadButton.new()
	joy_up.button_index = JOY_BUTTON_DPAD_UP
	joy_up.pressed = true
	var joy_down := InputEventJoypadButton.new()
	joy_down.button_index = JOY_BUTTON_DPAD_DOWN
	joy_down.pressed = true
	var pad_focus: Array = []
	for step in range(3):
		screen.call("_handle_joy_button", joy_up if step < 2 else joy_down)
		pad_focus.append(str(screen.get("_focus")))
	_check("manette : le défi quotidien est atteignable",
		pad_focus.has("daily") and pad_focus.has("launch"), str(pad_focus))
	var ready: Dictionary = screen.call("daily_launch_eligibility")
	_check("défi prêt le matin hors ligne",
		bool(ready.get("ok", false)) and str(ready.get("date", "")) == "2026-12-19")
	var status_before: Dictionary = screen.call("daily_status")
	_check("statut quotidien expose date, graine et plafond",
		bool(status_before.get("available", false))
		and not bool(status_before.get("attempted", true))
		and int(status_before.get("seed", 0)) == daily_seed
		and int(status_before.get("rewardCap", 0)) == DAILY_CHALLENGE.REWARD_CAP)
	state.pending_reward = {"grabber": 1}
	var pending: Dictionary = screen.call("daily_launch_eligibility")
	state.pending_reward = {}
	_check("récompense de campagne en attente : défi refusé",
		not bool(pending.get("ok", true)) and str(pending.get("code", "")) == "pending_reward"
		and not str(pending.get("notice", "")).is_empty())
	state.record_daily_attempt("2026-12-19", 3, 2, true)
	var done: Dictionary = screen.call("daily_launch_eligibility")
	var done_status: Dictionary = screen.call("daily_status")
	_check("déjà tenté : second lancement refusé avec avis",
		not bool(done.get("ok", true)) and str(done.get("code", "")) == "already_attempted"
		and str(done.get("notice", "")) == DataStore.get_text("UI_DAILY_ALREADY", "default")
		and not DataStore.get_text("UI_DAILY_ALREADY", "default").is_empty())
	_check("statut du jour terminé",
		not bool(done_status.get("available", true))
		and bool(done_status.get("attempted", false))
		and int(done_status.get("wave", 0)) == 3 and int(done_status.get("reward", 0)) == 15)
	var invalid := ShipState.create_default()
	invalid.modules.clear()
	screen.set("state", invalid)
	var invalid_eligibility: Dictionary = screen.call("daily_launch_eligibility")
	_check("vaisseau invalide : défi refusé",
		not bool(invalid_eligibility.get("ok", true))
		and not str(invalid_eligibility.get("notice", "")).is_empty())
	screen.set("state", state)
	screen.queue_free()
	await get_tree().process_frame


func _test_wide_portal() -> void:
	## Portail Faille sur mobile 20:9 : largeur logique étendue, sans étirement.
	_start("portail 20:9")
	STAGE_LAYOUT.force_fill_width = true
	var host := Control.new()
	host.size = Vector2(2400, 1080)
	add_child(host)
	var screen := FARM_SCREEN.new()
	host.add_child(screen)
	screen.call("setup", {"renderMode": true, "state": ShipState.create_default()})
	await get_tree().process_frame
	var stage: Control = screen.get("_stage")
	var stage_size: Vector2 = screen.get("_stage_size")
	_check("portail 20:9 : stage étendu sans étirement",
		stage != null and is_equal_approx(stage_size.x, 2400.0 / 2.25)
		and is_equal_approx(stage_size.y, 480.0)
		and stage.scale.is_equal_approx(Vector2.ONE * 2.25),
		"%s / %s" % [stage_size, stage.scale if stage != null else Vector2.ZERO])
	var back: Rect2 = screen.get("_back_rect")
	var launch: Rect2 = screen.get("_launch_rect")
	var summary: Rect2 = screen.get("_summary_rect")
	var daily_rect: Rect2 = screen.get("_daily_rect")
	var daily_launch: Rect2 = screen.get("_daily_launch_rect")
	_check("portail 20:9 : commandes ancrées au bord droit",
		back.end.x <= stage_size.x - 4.0 and back.position.x > 560.0
		and launch.end.x <= stage_size.x - 4.0
		and str(screen.call("_key_at", back.get_center())) == "back"
		and str(screen.call("_key_at", launch.get_center())) == "launch",
		"%s / %s" % [back, launch])
	_check("portail 20:9 : résumé et carte défi sur toute la largeur",
		is_equal_approx(summary.position.x, 20.0)
		and is_equal_approx(summary.end.x, stage_size.x - 20.0)
		and is_equal_approx(daily_rect.position.x, 20.0)
		and is_equal_approx(daily_rect.end.x, stage_size.x - 20.0)
		and daily_launch.end.x <= stage_size.x - 4.0
		and str(screen.call("_key_at", daily_launch.get_center())) == "daily",
		"%s / %s / %s" % [summary, daily_rect, daily_launch])
	host.queue_free()
	await get_tree().process_frame
	# Mobile 21:9 : même cadrage étendu, largeur logique 1120, sans déformation.
	var ultra_host := Control.new()
	ultra_host.size = Vector2(2520, 1080)
	add_child(ultra_host)
	var ultra_screen := FARM_SCREEN.new()
	ultra_host.add_child(ultra_screen)
	ultra_screen.call("setup", {"renderMode": true, "state": ShipState.create_default()})
	await get_tree().process_frame
	var ultra_stage: Control = ultra_screen.get("_stage")
	var ultra_size: Vector2 = ultra_screen.get("_stage_size")
	_check("portail 21:9 : stage étendu sans étirement",
		ultra_stage != null and is_equal_approx(ultra_size.x, 2520.0 / 2.25)
		and is_equal_approx(ultra_size.y, 480.0)
		and ultra_stage.scale.is_equal_approx(Vector2.ONE * 2.25),
		"%s / %s" % [ultra_size, ultra_stage.scale if ultra_stage != null else Vector2.ZERO])
	var ultra_back: Rect2 = ultra_screen.get("_back_rect")
	var ultra_launch: Rect2 = ultra_screen.get("_launch_rect")
	var ultra_summary: Rect2 = ultra_screen.get("_summary_rect")
	var ultra_daily: Rect2 = ultra_screen.get("_daily_rect")
	var ultra_daily_launch: Rect2 = ultra_screen.get("_daily_launch_rect")
	_check("portail 21:9 : commandes ancrées et résumé pleine largeur",
		ultra_back.end.x <= ultra_size.x - 4.0 and ultra_back.position.x > 560.0
		and ultra_launch.end.x <= ultra_size.x - 4.0
		and ultra_daily_launch.end.x <= ultra_size.x - 4.0
		and is_equal_approx(ultra_summary.position.x, 20.0)
		and is_equal_approx(ultra_summary.end.x, ultra_size.x - 20.0)
		and is_equal_approx(ultra_daily.position.x, 20.0)
		and is_equal_approx(ultra_daily.end.x, ultra_size.x - 20.0)
		and str(ultra_screen.call("_key_at", ultra_back.get_center())) == "back"
		and str(ultra_screen.call("_key_at", ultra_launch.get_center())) == "launch"
		and str(ultra_screen.call("_key_at", ultra_daily_launch.get_center())) == "daily",
		"%s / %s / %s" % [ultra_summary, ultra_daily, ultra_launch])
	ultra_host.queue_free()
	await get_tree().process_frame
	STAGE_LAYOUT.force_fill_width = false


func _test_hit_zones() -> void:
	_start("zones de clic")
	var screen := FARM_SCREEN.new()
	screen.size = Vector2(App.STAGE_SIZE)
	add_child(screen)
	screen.call("setup", {"renderMode": true, "state": ShipState.create_default()})
	_check("le centre de RETOUR renvoie back",
		str(screen.call("_key_at", FARM_SCREEN.BACK_RECT.get_center())) == "back")
	_check("le centre de LANCER renvoie launch",
		str(screen.call("_key_at", FARM_SCREEN.LAUNCH_RECT.get_center())) == "launch")
	_check("le centre du défi renvoie daily",
		str(screen.call("_key_at", FARM_SCREEN.DAILY_LAUNCH_RECT.get_center())) == "daily")
	_check("l'ancien RETOUR ne répond plus",
		str(screen.call("_key_at", LEGACY_BACK_RECT.get_center())) == "")
	_check("l'ancien LANCER ne répond plus",
		str(screen.call("_key_at", LEGACY_LAUNCH_RECT.get_center())) == "")
	# Sonde hors des nouvelles zones : l'ancienne bande de LANCER déborde sur
	# les deux boutons actuels, donc seul un point découvert prouve son retrait.
	_check("le bord de l'ancien RETOUR ne répond plus",
		str(screen.call("_key_at", Vector2(60, 435))) == "")
	_check("le bord de l'ancien LANCER ne répond plus",
		str(screen.call("_key_at", Vector2(530, 410))) == "")
	screen.queue_free()


func _test_entry_buttons() -> void:
	_start("entrées")
	var stage := Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE))
	var overlay := HangarOverlay.new()
	overlay.size = stage.size
	add_child(overlay)
	overlay.set_state(ShipState.create_default())
	var hits: Array = [0]
	overlay.farm_requested.connect(func() -> void: hits[0] = int(hits[0]) + 1)
	var farm_center := HangarOverlay.FARM_RECT.get_center()
	overlay._begin_press(farm_center)
	overlay._end_press(farm_center)
	_check("le clic FAILLE émet la navigation", int(hits[0]) == 1, str(hits[0]))
	var farm_bottom := Vector2(farm_center.x, HangarOverlay.FARM_RECT.end.y - 6.0)
	overlay._begin_press(farm_bottom)
	overlay._end_press(farm_bottom)
	_check("le bas de la carte FAILLE émet aussi la navigation",
		int(hits[0]) == 2, str(hits[0]))
	overlay._update_hover(farm_bottom)
	var farm_hover_key: String = str(overlay.get("_hover_key"))
	overlay.queue_free()
	_check("survol de la carte FAILLE", farm_hover_key == "farm", farm_hover_key)
	_check("bouton FAILLE dans le HUD",
		stage.encloses(HangarOverlay.FARM_RECT))
	_check("bouton FAILLE hors vente et fiche",
		not HangarOverlay.FARM_RECT.intersects(HangarOverlay.SELL_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.DESCRIPTION_RECT))
	_check("carte FAILLE plus haute que les chips et sans chevauchement",
		HangarOverlay.FARM_RECT.size.y >= HangarOverlay.TOP_FUEL_RECT.size.y + 10.0
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.TOP_FUEL_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.TOP_PLANET_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.STOCK_PANEL_RECT)
		and not HangarOverlay.FARM_RECT.intersects(HangarOverlay.GRID_RECT))
	_check("bouton rouge d'extraction dans le HUD",
		stage.encloses(GameUI.BACK_RECT)
		and GameUI.BACK_RECT.position.x >= 700.0
		and GameUI.BACK_RECT.position.y >= 400.0)
	var caption := GameUI.farm_extract_caption_rect()
	var caption_ok := (stage.encloses(caption)
		and not caption.intersects(GameUI.BACK_RECT)
		and caption.end.x <= GameUI.BACK_RECT.position.x)
	var original_back := GameUI.BACK_RECT
	var layout := Control.new()
	var moved := Control.new()
	moved.name = "BACK_RECT"
	moved.position = Vector2(700, 400)
	moved.size = Vector2(64, 52)
	layout.add_child(moved)
	var probe := GameUI.new()
	probe.sync_game_hud_layout(layout)
	var moved_caption := GameUI.farm_extract_caption_rect()
	var follows := (moved_caption.position.x < caption.position.x
		and moved_caption.end.x <= GameUI.BACK_RECT.position.x)
	GameUI.BACK_RECT = original_back
	probe.free()
	layout.free()
	_check("légende d'extraction près du bouton rouge et suit son déplacement",
		caption_ok and follows)
