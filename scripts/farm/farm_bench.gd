extends Control
## Banc de performance reproductible de la Faille.
##
## Il monte un vrai GameScreen en mode Faille, remplit le niveau avec 37 ou 42
## ennemis, puis mesure six phases : combat actif, salves d'explosions,
## impacts, boucliers, faisceaux, puis un boss de palier télégraphié. Les
## ennemis gardent des PV élevés pour que la charge reste stable ; les effets
## sont ajoutés au même ProjectileSystem que le jeu et le boss au même
## directeur de Faille. Chaque phase échoue si son p99 dépasse
## `P99_BUDGET_MS`.
##
## Commande (voir docs/TECHNICAL.md §4.3) :
##   "$GODOT" --path . --disable-vsync --audio-driver Dummy -- --bench-farm
##
## Le banc refuse le mode --headless : il mesure le rendu réel, pas la
## simulation. Il force aussi le vsync hors service, plafonne les FPS à zéro
## et coupe le son pour limiter le bruit de mesure.

const GAME_SCREEN := preload("res://scripts/game/game_screen.gd")
const FARM_RUN := preload("res://scripts/game/farm_run.gd")
const FARM_ALERTS := preload("res://scripts/game/farm_alerts.gd")

const ENEMY_HP := 10_000_000
const SHIP_HP := 10_000_000
const BENCH_SAVE := "user://farm_bench_save.json"
const GRID_COLUMNS := 7
const LAYOUT_PERIOD_FRAMES := 60
const BURST_INTERVAL_FRAMES := 60
const MAX_ENEMIES := 120
const TARGET_FPS := 60.0
## Seuil des 1 % d'images les plus lentes : 33,3 ms, soit 30 FPS. Il reste
## au-dessus de la cible 60 FPS pour détecter les à-coups, pas le bruit
## normal d'une frame à 60 FPS.
const P99_BUDGET_MS := 33.3
const PHASE_IMPACTS := "impacts"
const PHASE_SHIELDS := "shields"
const PHASE_BEAMS := "beams"
const IMPACT_INTERVAL_FRAMES := 12
const SHIELD_BURST_COUNT := 12
const SHIELD_INTERVAL_FRAMES := 24
const BEAM_STRESS_COUNT := 6
## Marqueurs des objets créés par le banc : les critères de phase ne comptent
## pas les impacts ou les tirs du combat ambiant.
const BENCH_IMPACT_SOURCE := "farm_bench_impact"
const BENCH_SHIELD_OWNER := "farm_bench_shield"
const BENCH_BEAM_OWNER := "farm_bench_beam"

var _screen: GameScreen = null
var _counts: Array[int] = []
var _enemy_kinds: Array = []
var _positions: Array[Vector2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_run.call_deferred()


func _run() -> void:
	if App.bench_farm_selftest:
		var selftest_error := _validate_logic()
		print("FARM_BENCH_SELFTEST " + JSON.stringify({
			"ok": selftest_error.is_empty(), "error": selftest_error,
		}))
		get_tree().quit(0 if selftest_error.is_empty() else 1)
		return
	if DisplayServer.get_name() == "headless":
		_abort("le banc de rendu refuse --headless : lancez une fenêtre réelle")
		return
	_counts = _parse_counts(App.bench_enemies)
	if _counts.is_empty():
		_abort("aucun nombre d'ennemis valide dans --bench-enemies")
		return
	var logic_error := _validate_logic()
	if not logic_error.is_empty():
		_abort("auto-test interne : " + logic_error)
		return

	_prepare_display()
	await get_tree().process_frame
	await get_tree().process_frame
	var actual_window := DisplayServer.window_get_size()
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x < 320.0 or viewport_size.y < 240.0:
		_abort("viewport trop petit : %s" % str(viewport_size))
		return

	var scenarios: Array = []
	for count in _counts:
		var scenario := await _run_scenario(count, viewport_size)
		if scenario.is_empty():
			return
		scenarios.append(scenario)

	var ok := true
	for scenario in scenarios:
		if not bool(scenario.get("ok", false)):
			ok = false
	var report := {
		"ok": ok,
		"version": App.VERSION,
		"godot": str(Engine.get_version_info().get("string", "")),
		"date": Time.get_datetime_string_from_system(),
		"os": OS.get_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"vendor": RenderingServer.get_video_adapter_vendor(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")),
		"windowRequested": [App.bench_size.x, App.bench_size.y],
		"windowActual": [actual_window.x, actual_window.y],
		"screenSize": [int(viewport_size.x), int(viewport_size.y)],
		"seed": App.bench_seed,
		"warmupSeconds": App.bench_warmup,
		"activeSeconds": App.bench_seconds,
		"burstSeconds": App.bench_burst_seconds,
		"bossSeconds": App.bench_boss_seconds,
		"enemyHp": ENEMY_HP,
		"shipHp": SHIP_HP,
		"targetFps": TARGET_FPS,
		"p99BudgetMs": P99_BUDGET_MS,
		"scenarios": scenarios,
	}
	_print_report(report)
	var written := _write_report(report)
	get_tree().quit(0 if ok and written else 1)


func _prepare_display() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(App.bench_size)
	# Le banc ne mesure pas l'audio : couper le bus évite les lectures et les
	# variations de charge sans modifier les réglages du joueur.
	Audio.stop_all_sfx()
	Audio.stop_music()
	AudioServer.set_bus_mute(0, true)


func _run_scenario(count: int, viewport_size: Vector2) -> Dictionary:
	_screen = GAME_SCREEN.new()
	_screen.position = Vector2.ZERO
	_screen.size = viewport_size
	add_child(_screen)
	await get_tree().process_frame
	_screen.setup({
		"state": ShipState.create_demo(),
		"savePath": BENCH_SAVE,
		"farm": true,
		"farmSeed": App.bench_seed,
	})
	if _screen.controller == null:
		_abort("écran Faille non initialisé pour %d ennemis" % count)
		return {}

	var controller := _screen.controller
	var render_info: Dictionary = _screen.debug_render_info()
	_stop_wave_director(controller)
	_enemy_kinds = _composition(count)
	_positions = _grid_positions(controller, count)
	var spawned := _spawn_enemies(controller, count)
	if spawned != count:
		_abort("population incomplète : %d/%d ennemis créés" % [spawned, count])
		return {}
	_protect_ship(controller)
	_maintain_layout(controller)
	var alert_probe := await _probe_alerts(controller)
	if not bool(alert_probe.get("ok", false)):
		_abort("sonde d'alertes hors écran invalide : %s" % str(alert_probe))
		return {}
	_prewarm_vfx(controller)

	var warmed := await _wait_simulation(controller, _frames(App.bench_warmup))
	if not warmed:
		_abort("échauffement interrompu pour %d ennemis" % count)
		return {}
	_maintain_layout(controller)
	var active := await _measure(controller, count, _frames(App.bench_seconds), false)
	if active.is_empty():
		return {}
	_maintain_layout(controller)
	var burst := await _measure(controller, count, _frames(App.bench_burst_seconds), true)
	if burst.is_empty():
		return {}
	_maintain_layout(controller)
	var impacts := await _measure(controller, count,
		_frames(App.bench_burst_seconds), false, false, PHASE_IMPACTS)
	if impacts.is_empty():
		return {}
	_maintain_layout(controller)
	var shields := await _measure(controller, SHIELD_BURST_COUNT,
		_frames(App.bench_burst_seconds), false, false, PHASE_SHIELDS)
	if shields.is_empty():
		return {}
	_maintain_layout(controller)
	var beams := await _measure_beams(controller)
	if beams.is_empty():
		return {}

	var population_end := _population(controller)
	var active_ok := bool(active.get("ok", false))
	var burst_ok := bool(burst.get("ok", false))
	var impacts_ok := bool(impacts.get("ok", false))
	var shields_ok := bool(shields.get("ok", false))
	var beams_ok := bool(beams.get("ok", false))
	var explosion_ok := int(burst.get("effectsPeak", 0)) >= count
	var boss := await _measure_boss(controller)
	if boss.is_empty():
		return {}
	var boss_ok := bool(boss.get("ok", false))
	var scenario := {
		"enemies": count,
		"composition": _composition_summary(),
		"render": render_info,
		"active": active,
		"explosions": burst,
		"impacts": impacts,
		"shields": shields,
		"beams": beams,
		"boss": boss,
		"populationEnd": population_end,
		"populationOk": population_end == count,
		"explosionsOk": explosion_ok,
		"impactsOk": impacts_ok,
		"shieldsOk": shields_ok,
		"beamsOk": beams_ok,
		"bossOk": boss_ok,
		"alerts": alert_probe,
		"ok": active_ok and burst_ok and impacts_ok and shields_ok and beams_ok \
			and boss_ok and population_end == count and explosion_ok \
			and bool(alert_probe.get("ok", false)),
	}
	_teardown_screen()
	await get_tree().process_frame
	return scenario


func _probe_alerts(controller: GameController) -> Dictionary:
	## Sonde déterministe : un ennemi au-dessus et un tir entrant à gauche sont
	## créés, la simulation est gelée pendant deux frames de rendu, puis ils sont
	## retirés avant la mesure de performance. Elle prouve que la couche d'alertes
	## est active dans le vrai rendu sans qu'un pas de jeu détruise le tir.
	var camera := controller.camera
	var probe := controller.enemies.debug_spawn_wave_at("small",
		camera + Vector2(410, -40))
	if probe == null:
		return {"ok": false, "error": "ennemi de sonde non créé"}
	probe.max_hp = ENEMY_HP
	probe.hp = ENEMY_HP
	probe.active = true
	probe.dead = false
	probe.velocity = Vector2.ZERO
	var shot := controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 240), 0.0, 1, 0, null)
	if shot == null:
		controller.enemies.enemies.erase(probe)
		return {"ok": false, "error": "tir de sonde non créé"}
	# Geler la simulation pendant les deux frames de la sonde : un pas de jeu
	# peut détruire le tir (mur ou vaisseau) et rendre la sonde instable.
	var was_processing := _screen != null and _screen.is_processing()
	if was_processing:
		_screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var data := FARM_ALERTS.collect(controller, Vector2(820, 480))
	var top_enemies := int(data["top"]["enemies"])
	var left_shots := int(data["left"]["shots"])
	controller.enemies.enemies.erase(probe)
	controller.projectiles.projectiles.erase(shot)
	if was_processing:
		_screen.set_process(true)
	return {
		"ok": top_enemies >= 1 and left_shots >= 1,
		"topEnemies": top_enemies,
		"leftShots": left_shots,
	}


func _stop_wave_director(controller: GameController) -> void:
	## Le directeur de la Faille créerait ses propres vagues après 150 frames.
	## Le banc tient une population fixe ; on l'arrête avant la première vague.
	var farm := controller.enemies.farm
	if farm != null:
		farm.debug_stop_spawning()


func _composition(count: int) -> Array:
	var counts := _composition_counts(count)
	var kinds: Array = []
	for kind in ["small", "middle", "big"]:
		for _index in range(int(counts[kind])):
			kinds.append(kind)
	# Mélange déterministe : les grosses unités ne restent pas groupées en bas.
	var rng := AS3Random.new(App.bench_seed + count)
	for index in range(kinds.size() - 1, 0, -1):
		var swap := int(rng.g() % (index + 1))
		var value: Variant = kinds[index]
		kinds[index] = kinds[swap]
		kinds[swap] = value
	return kinds


func _composition_counts(count: int) -> Dictionary:
	var small := maxi(1, int(floor(float(count) * 0.60)))
	var middle := int(floor(float(count) * 0.25))
	var big := maxi(0, count - small - middle)
	return {"small": small, "middle": middle, "big": big}


func _composition_summary() -> Dictionary:
	var counts := {"small": 0, "middle": 0, "big": 0}
	for kind in _enemy_kinds:
		var key := str(kind)
		counts[key] = int(counts.get(key, 0)) + 1
	return counts


func _validate_logic() -> String:
	## Garde-fou : les compositions et les percentiles sont la base des chiffres
	## publiés. Une dérive ici fausserait toutes les passes sans erreur visible.
	var parsed := _parse_counts("37,42")
	if parsed.size() != 2 or parsed[0] != 37 or parsed[1] != 42:
		return "lecture des charges incorrecte"
	var c37 := _composition_counts(37)
	if int(c37["small"]) != 22 or int(c37["middle"]) != 9 \
			or int(c37["big"]) != 6:
		return "composition 37 incorrecte"
	var c42 := _composition_counts(42)
	if int(c42["small"]) != 25 or int(c42["middle"]) != 10 \
			or int(c42["big"]) != 7:
		return "composition 42 incorrecte"
	var values: Array = [1.0, 2.0, 3.0, 4.0, 5.0]
	if _percentile(values, 0.5) != 3.0 or _percentile(values, 0.99) != 5.0:
		return "percentiles incorrects"
	var samples: Array[float] = [10.0, 10.0, 10.0]
	var effects: Array[int] = [1, 1, 1]
	var stats := _statistics(samples, effects)
	if float(stats.get("fpsMedian", 0.0)) != 100.0 \
			or int(stats.get("effectsPeak", 0)) != 1:
		return "statistiques incorrectes"
	if not bool(stats.get("p99Ok", false)) \
			or float(stats.get("p99BudgetMs", 0.0)) != P99_BUDGET_MS:
		return "seuil p99 absent des statistiques"
	var slow_samples: Array[float] = [40.0, 40.0, 40.0]
	var slow_stats := _statistics(slow_samples, effects)
	if bool(slow_stats.get("p99Ok", true)):
		return "p99 lent accepté"
	var edge_samples: Array[float] = [P99_BUDGET_MS, P99_BUDGET_MS, P99_BUDGET_MS]
	var edge_stats := _statistics(edge_samples, effects)
	if not bool(edge_stats.get("p99Ok", false)):
		return "borne p99 refusée"
	var over_samples: Array[float] = [P99_BUDGET_MS + 0.1, P99_BUDGET_MS + 0.1,
		P99_BUDGET_MS + 0.1]
	var over_stats := _statistics(over_samples, effects)
	if bool(over_stats.get("p99Ok", true)):
		return "p99 au-dessus de la borne accepté"
	if P99_BUDGET_MS <= 16.667 or P99_BUDGET_MS >= 100.0:
		return "seuil p99 hors plage"
	if not _boss_budget_ok(4, 12, 12) or _boss_budget_ok(13, 12, 12) \
			or _boss_budget_ok(4, 11, 12):
		return "budget VFX du boss incorrect"
	if IMPACT_INTERVAL_FRAMES < 1 or SHIELD_BURST_COUNT < 4 \
			or SHIELD_INTERVAL_FRAMES < 1 or BEAM_STRESS_COUNT < 2:
		return "paramètres des phases d'effets incorrects"
	if not FARM_RUN.is_boss_wave(5) or not FARM_RUN.is_boss_wave(10) \
			or FARM_RUN.is_boss_wave(4) or FARM_RUN.is_boss_wave(0):
		return "paliers de boss incorrects"
	if FARM_RUN.BOSS_VFX_BUDGET < 4:
		return "budget VFX du boss trop bas"
	return ""


func _grid_positions(controller: GameController, count: int) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var columns := mini(GRID_COLUMNS, maxi(1, count))
	var rows := maxi(1, ceili(float(count) / float(columns)))
	var camera := controller.camera
	var left := camera.x + 55.0
	var right := camera.x + 765.0
	var top := camera.y + 40.0
	var bottom := camera.y + 420.0
	for index in range(count):
		var row := int(float(index) / float(columns))
		var column := index % columns
		var in_row := mini(columns, count - row * columns)
		var offset := int(float(columns - in_row) / 2.0)
		var x := left + (right - left) * (float(column + offset) + 0.5) / float(columns)
		var y := top + (bottom - top) * (float(row) + 0.5) / float(rows)
		positions.append(Vector2(x, y))
	return positions


func _spawn_enemies(controller: GameController, count: int) -> int:
	var spawned := 0
	for index in range(count):
		var kind := str(_enemy_kinds[index])
		var alien := controller.enemies.debug_spawn_wave_at(kind, _positions[index])
		if alien == null:
			continue
		alien.max_hp = ENEMY_HP
		alien.hp = ENEMY_HP
		alien.is_kamikaze = false
		alien.active = true
		alien.dead = false
		alien.velocity = Vector2.ZERO
		spawned += 1
	return spawned


func _protect_ship(controller: GameController) -> void:
	## Le banc dure assez longtemps pour qu'un vaisseau normal meure. On garde
	## les modules vivants pour ne pas arrêter la simulation au milieu d'une
	## mesure ; les tirs et les impacts restent actifs.
	controller.ship.current_fuel = maxf(controller.ship.current_fuel, 10000.0)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive:
			module.max_hp = SHIP_HP
			module.hp = SHIP_HP


func _maintain_layout(controller: GameController) -> void:
	_protect_ship(controller)
	var index := 0
	for value in controller.enemies.enemies:
		var alien := value as EnemyAlien
		if alien == null or not alien.alive():
			continue
		# Le boss doit pouvoir avancer et lancer ses attaques : le remettre
		# dans la grille fausserait à la fois ses dégâts et la mesure.
		if alien.is_farm_boss:
			continue
		if index >= _positions.size():
			break
		alien.position = _positions[index]
		alien.velocity = Vector2.ZERO
		alien.max_hp = ENEMY_HP
		alien.hp = ENEMY_HP
		alien.active = true
		index += 1


func _population(controller: GameController) -> int:
	var population := 0
	for value in controller.enemies.enemies:
		var alien := value as EnemyAlien
		if alien != null and alien.alive():
			population += 1
	return population


func _prewarm_vfx(controller: GameController) -> void:
	## Compiler les shaders et charger les feuilles hors de la mesure : deux
	## explosions aux extrémités suffisent.
	var camera := controller.camera
	controller.projectiles.effects.append(
		GameEffect.create_enemy_explosion(camera + Vector2(50, 60), true))
	controller.projectiles.effects.append(
		GameEffect.create_enemy_explosion(camera + Vector2(760, 420), false))
	# Les phases d'impacts et de boucliers utilisent d'autres feuilles : les
	# charger ici évite de compter leur premier accès dans la mesure.
	controller.projectiles.effects.append(
		GameEffect.create_hit(camera + Vector2(90, 90), 1, Vector2.DOWN))
	controller.projectiles.effects.append(
		GameEffect.create_hit(camera + Vector2(730, 390), 3, Vector2.UP))
	controller.projectiles.effects.append(
		GameEffect.create_shield_hit(camera + Vector2(410, 240), 40.0, Vector2.RIGHT))


func _wait_simulation(controller: GameController, frames: int) -> bool:
	var start := controller.state.time_frames
	var end := start + frames
	var deadline := Time.get_ticks_msec() + 30000 + int(float(frames) / 60.0 * 2000.0)
	while controller.state.time_frames < end:
		await get_tree().process_frame
		if not controller.state.is_playing():
			return false
		if Time.get_ticks_msec() > deadline:
			return false
	return true


func _boss_budget_ok(natural_peak: int, saturated: int, after: int) -> bool:
	return natural_peak <= FARM_RUN.BOSS_VFX_BUDGET \
		and saturated == FARM_RUN.BOSS_VFX_BUDGET \
		and after == FARM_RUN.BOSS_VFX_BUDGET


func _measure_boss(controller: GameController) -> Dictionary:
	var farm := controller.enemies.farm
	if farm == null:
		_abort("directeur Faille absent pour la phase boss")
		return {}
	var boss := farm.debug_start_boss(10, 10)
	if boss == null:
		_abort("boss de palier non créé")
		return {}
	# Le boss doit rester vivant pendant la mesure ; ses attaques et ses VFX,
	# eux, tournent normalement. Le vaisseau reste protégé.
	boss.max_hp = ENEMY_HP
	boss.hp = ENEMY_HP
	boss.damage = 0
	_protect_ship(controller)
	var stats := await _measure(controller, 0, _frames(App.bench_boss_seconds), false, true)
	if stats.is_empty():
		return {}
	var natural_peak := int(stats.get("bossVfxPeak",
		stats.get("bossEffectsPeak", 0)))
	stats["bossVfxPeak"] = natural_peak
	stats["bossAttacks"] = farm.boss_attacks_resolved
	stats["bossPatterns"] = farm.boss_pattern
	stats["bossVfxBudget"] = FARM_RUN.BOSS_VFX_BUDGET
	# Le pic naturel ne suffit pas : on sature le budget pour prouver que le
	# plafond refuse réellement les explosions en trop, puis on retente.
	var saturated := farm.debug_saturate_boss_vfx(FARM_RUN.BOSS_VFX_BUDGET + 8)
	var after_saturation := farm.debug_saturate_boss_vfx(8)
	stats["bossSaturationPeak"] = saturated
	stats["bossSaturationAfter"] = after_saturation
	var budget_ok := _boss_budget_ok(natural_peak, saturated, after_saturation)
	stats["budgetOk"] = budget_ok
	stats["ok"] = bool(stats.get("ok", false)) and budget_ok
	if not budget_ok:
		stats["error"] = "plafond VFX du boss non respecté : naturel=%d, saturé=%d, après=%d (budget %d)" % [
			natural_peak, saturated, after_saturation, FARM_RUN.BOSS_VFX_BUDGET]
	return stats


func _measure(controller: GameController, count: int, frames: int, burst: bool,
		boss_mode: bool = false, effect_mode: String = "") -> Dictionary:
	var start_frame := controller.state.time_frames
	var end_frame := start_frame + frames
	var samples: Array[float] = []
	var effect_samples: Array[int] = []
	var boss_effect_samples: Array[int] = []
	var impact_samples: Array[int] = []
	var shield_samples: Array[int] = []
	var beam_samples: Array[int] = []
	var bursts := 0
	var impact_bursts := 0
	var shield_bursts := 0
	var shield_hits := 0
	var shield_hit_ids := {}
	var beam_count := _count_bench_beams(controller) \
		if effect_mode == PHASE_BEAMS else 0
	var next_burst := start_frame
	var next_effect := start_frame
	var last_layout := start_frame
	var last_usec := Time.get_ticks_usec()
	var aborted := false
	var long_frames := 0
	var freeze_frames := 0
	var deadline := Time.get_ticks_msec() + 30000 + int(float(frames) / 60.0 * 3000.0)

	while controller.state.time_frames < end_frame:
		var frame := controller.state.time_frames
		if burst and frame >= next_burst:
			_spawn_explosions(controller, count)
			bursts += 1
			next_burst = frame + BURST_INTERVAL_FRAMES
		elif effect_mode == PHASE_IMPACTS and frame >= next_effect:
			_spawn_impacts(controller, count)
			impact_bursts += 1
			next_effect = frame + IMPACT_INTERVAL_FRAMES
		elif effect_mode == PHASE_SHIELDS and frame >= next_effect:
			_spawn_shield_hits(controller, count)
			shield_bursts += 1
			next_effect = frame + SHIELD_INTERVAL_FRAMES
		if frame - last_layout >= LAYOUT_PERIOD_FRAMES:
			_maintain_layout(controller)
			last_layout = frame
		await get_tree().process_frame
		if not controller.state.is_playing():
			aborted = true
			break
		var now := Time.get_ticks_usec()
		var elapsed := float(now - last_usec) / 1000.0
		last_usec = now
		if elapsed > 0.0:
			samples.append(elapsed)
			if elapsed >= 1000.0:
				freeze_frames += 1
			elif elapsed >= 100.0:
				long_frames += 1
		effect_samples.append(controller.projectiles.effects.size())
		if effect_mode == PHASE_IMPACTS:
			impact_samples.append(_count_impact_effects(controller))
		elif effect_mode == PHASE_SHIELDS:
			shield_samples.append(_count_shield_effects(controller))
			shield_hits += _collect_shield_hits(controller, shield_hit_ids)
		elif effect_mode == PHASE_BEAMS:
			beam_samples.append(_count_bench_beams(controller))
		if boss_mode:
			var boss_farm := controller.enemies.farm
			boss_effect_samples.append(boss_farm.boss_vfx_count() if boss_farm != null else 0)
		if Time.get_ticks_msec() > deadline:
			aborted = true
			break

	var stats := _statistics(samples, effect_samples)
	stats["longFrames"] = long_frames
	stats["freezeFrames"] = freeze_frames
	stats["bursts"] = bursts
	stats["explosionInstances"] = bursts * count if burst else 0
	var impact_peak := _peak(impact_samples)
	var shield_peak := _peak(shield_samples)
	var beam_peak := _peak(beam_samples)
	var beam_frames := 0
	for value in beam_samples:
		if value > 0:
			beam_frames += 1
	var phase_ok := true
	if effect_mode == PHASE_IMPACTS:
		stats["impactBursts"] = impact_bursts
		stats["impactInstances"] = impact_bursts * count
		stats["impactPeak"] = impact_peak
		phase_ok = impact_bursts >= 2 and impact_peak >= count
	elif effect_mode == PHASE_SHIELDS:
		stats["shieldBursts"] = shield_bursts
		stats["shieldInstances"] = shield_bursts * count
		stats["shieldHits"] = shield_hits
		stats["shieldPeak"] = shield_peak
		phase_ok = shield_bursts >= 2 and shield_hits >= 4 and shield_peak >= 1
	elif effect_mode == PHASE_BEAMS:
		stats["beamCount"] = beam_count
		stats["beamPeak"] = beam_peak
		stats["beamFrames"] = beam_frames
		phase_ok = beam_count >= 2 and beam_peak >= 2 and beam_frames >= 30
	var p99_ok := bool(stats.get("p99Ok", false))
	stats["ok"] = not aborted and samples.size() >= 30 and freeze_frames == 0 \
		and p99_ok and phase_ok
	if boss_mode:
		var boss_peak := _peak(boss_effect_samples)
		var farm := controller.enemies.farm
		var attacks := farm.boss_attacks_resolved if farm != null else 0
		stats["bossEffectsPeak"] = boss_peak
		stats["bossVfxPeak"] = boss_peak
		stats["bossAttacks"] = attacks
		stats["bossVfxBudget"] = FARM_RUN.BOSS_VFX_BUDGET
		stats["budgetOk"] = boss_peak <= FARM_RUN.BOSS_VFX_BUDGET
		stats["ok"] = bool(stats["ok"]) and attacks >= 1 and boss_peak > 0 \
			and bool(stats["budgetOk"])
	if freeze_frames > 0:
		stats["error"] = "gel d'au moins 1 s pendant la mesure"
	elif aborted:
		stats["error"] = "simulation arrêtée ou trop lente avant la fin de la mesure"
	elif not p99_ok:
		stats["error"] = "p99 %.2f ms > seuil %.1f ms" % [
			float(stats.get("msP99", 0.0)), P99_BUDGET_MS]
	elif not phase_ok:
		stats["error"] = "charge de la phase %s insuffisante" % effect_mode
	elif boss_mode:
		if int(stats.get("bossAttacks", 0)) < 1:
			stats["error"] = "aucune attaque télégraphiée du boss pendant la mesure"
		elif not bool(stats.get("budgetOk", false)):
			stats["error"] = "budget VFX du boss dépassé : %d > %d" % [
				int(stats.get("bossEffectsPeak", 0)), FARM_RUN.BOSS_VFX_BUDGET]
	return stats


func _measure_beams(controller: GameController) -> Dictionary:
	## Les faisceaux sont créés sur des propriétaires runtime indépendants du
	## vaisseau : ils suivent le vrai chemin de rendu et de collision, sans
	## ajouter de modules au vaisseau pour les phases suivantes.
	var spawned := _spawn_beam_stress(controller)
	if spawned < BEAM_STRESS_COUNT:
		_clear_beams(controller)
		_abort("faisceaux de stress incomplets : %d/%d" % [spawned, BEAM_STRESS_COUNT])
		return {}
	var stats := await _measure(controller, 0, _frames(App.bench_burst_seconds),
		false, false, PHASE_BEAMS)
	_clear_beams(controller)
	return stats


func _spawn_beam_stress(controller: GameController) -> int:
	var camera := controller.camera
	var specs := [
		{"offset": Vector2(80, 70), "angle": 0.35},
		{"offset": Vector2(250, 60), "angle": 0.55},
		{"offset": Vector2(430, 80), "angle": 0.75},
		{"offset": Vector2(610, 60), "angle": 1.0},
		{"offset": Vector2(730, 120), "angle": 1.25},
		{"offset": Vector2(160, 400), "angle": -0.6},
	]
	var spawned := 0
	for spec in specs:
		var offset: Vector2 = spec["offset"]
		var angle := float(spec["angle"])
		var owner := GameShipModule.new()
		owner.id = BENCH_BEAM_OWNER
		owner.position = camera + offset
		owner.alive = true
		owner.is_shooter = true
		owner.damage = 1
		owner.weapon_range = 360.0
		owner.level = 6
		owner.bullet_type = 1
		owner.laser_beam_frames = 1_000_000
		owner.gun = GameGun.new()
		owner.gun.module = owner
		owner.gun.angle = angle
		owner.gun.shoot_point = 0.0
		var beam := controller.projectiles.spawn_laser_beam(owner, owner.position, angle)
		if beam != null:
			spawned += 1
		else:
			owner.release()
	return spawned


func _clear_beams(controller: GameController) -> void:
	var kept: Array = []
	for value in controller.projectiles.projectiles:
		var projectile := value as GameProjectile
		if projectile != null and projectile.kind == "laser_beam" \
				and projectile.owner_id == BENCH_BEAM_OWNER:
			if projectile.beam_owner != null:
				projectile.beam_owner.laser_beam_frames = 0
				projectile.beam_owner.release()
			continue
		kept.append(value)
	controller.projectiles.projectiles = kept


func _count_bench_beams(controller: GameController) -> int:
	var count := 0
	for value in controller.projectiles.projectiles:
		var projectile := value as GameProjectile
		if projectile != null and projectile.kind == "laser_beam" \
				and projectile.owner_id == BENCH_BEAM_OWNER:
			count += 1
	return count


func _spawn_impacts(controller: GameController, count: int) -> void:
	## Salve d'impacts du pack VFX, répartie comme les explosions. Un tiers
	## utilise BigHit pour exercer les deux feuilles.
	var camera := controller.camera
	var columns := GRID_COLUMNS
	var rows := maxi(1, ceili(float(count) / float(columns)))
	for index in range(count):
		var row := int(float(index) / float(columns))
		var column := index % columns
		var x := camera.x + 30.0 + 760.0 * (float(column) + 0.5) / float(columns)
		var y := camera.y + 30.0 + 420.0 * (float(row) + 0.5) / float(rows)
		var damage := 3 if index % 3 == 0 else 1
		var effect := GameEffect.create_hit(Vector2(x, y), damage, Vector2.DOWN)
		effect.source = BENCH_IMPACT_SOURCE
		controller.projectiles.effects.append(effect)


func _spawn_shield_hits(controller: GameController, count: int) -> void:
	## Tirs ennemis lancés juste à l'extérieur des champs 20/40 : ils entrent
	## dans le disque au pas suivant et suivent le vrai chemin de blocage.
	var shields: Array = []
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive and module.is_shield:
			shields.append(module)
	if shields.is_empty():
		return
	var frame := controller.state.time_frames
	for index in range(count):
		var module := shields[index % shields.size()] as GameShipModule
		var angle := TAU * float(index) / float(maxi(1, count)) \
			+ float(frame) * 0.017
		var direction := Vector2.RIGHT.rotated(angle)
		var origin := module.position \
			+ direction * (module.shield_field_radius() + 8.0)
		var shot := controller.projectiles.spawn_enemy_projectile(
			origin, direction.angle() + PI, 1, 0, null)
		if shot != null:
			shot.owner_id = BENCH_SHIELD_OWNER


func _count_impact_effects(controller: GameController) -> int:
	var count := 0
	for value in controller.projectiles.effects:
		var effect := value as GameEffect
		if effect != null and effect.source == BENCH_IMPACT_SOURCE:
			count += 1
	return count


func _count_shield_effects(controller: GameController) -> int:
	var count := 0
	for value in controller.projectiles.effects:
		var effect := value as GameEffect
		if effect != null and effect.timeline_kind == "shield_f":
			count += 1
	return count


func _collect_shield_hits(controller: GameController, seen: Dictionary) -> int:
	var hits := 0
	for value in controller.projectiles.projectiles:
		var projectile := value as GameProjectile
		if projectile == null or projectile.owner_id != BENCH_SHIELD_OWNER \
				or not projectile.reflected or projectile.deflected_by.is_empty():
			continue
		var instance_id := projectile.get_instance_id()
		if seen.has(instance_id):
			continue
		seen[instance_id] = true
		hits += 1
	return hits


func _peak(values: Array[int]) -> int:
	var peak := 0
	for value in values:
		peak = maxi(peak, value)
	return peak


func _spawn_explosions(controller: GameController, count: int) -> void:
	## Une salve de count explosions, réparties sur tout l'écran. Le mélange
	## Explosion1 / Explosion2 exerce les deux feuilles VFX.
	var camera := controller.camera
	var columns := GRID_COLUMNS
	var rows := maxi(1, ceili(float(count) / float(columns)))
	for index in range(count):
		var row := int(float(index) / float(columns))
		var column := index % columns
		var x := camera.x + 30.0 + 760.0 * (float(column) + 0.5) / float(columns)
		var y := camera.y + 30.0 + 420.0 * (float(row) + 0.5) / float(rows)
		controller.projectiles.effects.append(
			GameEffect.create_enemy_explosion(Vector2(x, y), (index % 2) == 0))


func _statistics(samples: Array[float], effects: Array[int]) -> Dictionary:
	if samples.is_empty():
		return {
			"ok": false, "frames": 0, "durationSeconds": 0.0,
			"fpsMean": 0.0, "fpsMedian": 0.0, "fpsP99": 0.0,
			"msMean": 0.0, "msMedian": 0.0, "msP95": 0.0,
			"msP99": 0.0, "msMax": 0.0, "slowFrames16": 0,
			"p99BudgetMs": P99_BUDGET_MS, "p99Ok": false,
			"effectsPeak": 0, "effectsMedian": 0,
		}
	var sorted_samples := samples.duplicate()
	sorted_samples.sort()
	var total := 0.0
	for value in samples:
		total += value
	var mean := total / float(samples.size())
	var median := _percentile(sorted_samples, 0.5)
	var p95 := _percentile(sorted_samples, 0.95)
	var p99 := _percentile(sorted_samples, 0.99)
	var slow_frames := 0
	for value in samples:
		if value > 16.667:
			slow_frames += 1
	var sorted_effects := effects.duplicate()
	sorted_effects.sort()
	return {
		"ok": true,
		"frames": samples.size(),
		"durationSeconds": _round2(total / 1000.0),
		"fpsMean": _round2(1000.0 / maxf(mean, 0.001)),
		"fpsMedian": _round2(1000.0 / maxf(median, 0.001)),
		"fpsP99": _round2(1000.0 / maxf(p99, 0.001)),
		"msMean": _round2(mean),
		"msMedian": _round2(median),
		"msP95": _round2(p95),
		"msP99": _round2(p99),
		"msMax": _round2(float(sorted_samples[sorted_samples.size() - 1])),
		"slowFrames16": slow_frames,
		"p99BudgetMs": P99_BUDGET_MS,
		"p99Ok": p99 <= P99_BUDGET_MS,
		"effectsPeak": int(sorted_effects[sorted_effects.size() - 1]),
		"effectsMedian": int(_percentile(sorted_effects, 0.5)),
	}


func _percentile(values: Array, ratio: float) -> float:
	if values.is_empty():
		return 0.0
	var index := clampi(ceili(ratio * float(values.size())) - 1, 0, values.size() - 1)
	return float(values[index])


func _round2(value: float) -> float:
	return round(value * 100.0) / 100.0


func _frames(seconds: float) -> int:
	return maxi(30, roundi(seconds * 60.0))


func _parse_counts(text: String) -> Array[int]:
	var result: Array[int] = []
	var source := text.strip_edges()
	if source.is_empty():
		source = "37,42"
	for part in source.split(",", false):
		var value := int(part.strip_edges())
		if value < 1 or value > MAX_ENEMIES:
			push_warning("[FarmBench] nombre ignoré (attendu 1..%d) : %d" % [MAX_ENEMIES, value])
			continue
		if not result.has(value):
			result.append(value)
	result.sort()
	return result


func _teardown_screen() -> void:
	if _screen != null:
		# Casser les références croisées avant la sortie : le rapport ne doit
		# pas laisser les aliens, leurs cibles et les projectiles en vie.
		if _screen.controller != null:
			var controller := _screen.controller
			if controller.enemies != null:
				if controller.enemies.farm != null:
					controller.enemies.farm.boss = null
					controller.enemies.farm.boss_attacks.clear()
				controller.enemies.enemies.clear()
				controller.enemies.spies.clear()
				controller.enemies.module_targets.clear()
			if controller.projectiles != null:
				controller.projectiles.clear()
			if controller.weapons != null:
				controller.weapons.clear_targets()
		_screen.queue_free()
		_screen = null
	_positions.clear()
	_enemy_kinds.clear()
	Audio.stop_all_sfx()


func _print_report(report: Dictionary) -> void:
	print("[FarmBench] fenêtre demandée %d x %d, fenêtre réelle %d x %d, écran %d x %d" % [
		int(report["windowRequested"][0]), int(report["windowRequested"][1]),
		int(report["windowActual"][0]), int(report["windowActual"][1]),
		int(report["screenSize"][0]), int(report["screenSize"][1]),
	])
	print("[FarmBench] GPU %s (%s), seed %d, cible %.0f FPS, seuil p99 %.1f ms" % [
		str(report["adapter"]), str(report["vendor"]), int(report["seed"]),
		TARGET_FPS, float(report.get("p99BudgetMs", P99_BUDGET_MS)),
	])
	for scenario in report["scenarios"]:
		var active: Dictionary = scenario["active"]
		var burst: Dictionary = scenario["explosions"]
		var impacts: Dictionary = scenario["impacts"]
		var shields: Dictionary = scenario["shields"]
		var beams: Dictionary = scenario["beams"]
		var render: Dictionary = scenario.get("render", {})
		var stage_scale: Array = render.get("stageScale", [0.0, 0.0])
		var world_size: Array = render.get("worldSize", [0, 0])
		print("[FarmBench] %d ennemis · stage x%.2f, monde %d x %d, plafond x%.2f" % [
			int(scenario["enemies"]), float(stage_scale[0]),
			int(world_size[0]), int(world_size[1]),
			float(render.get("worldScaleCap", 0.0)),
		])
		print("[FarmBench] %d ennemis · actif : %.1f FPS médian, p99 %.2f ms (%s), %d images" % [
			int(scenario["enemies"]), float(active.get("fpsMedian", 0.0)),
			float(active.get("msP99", 0.0)), str(active.get("p99Ok", false)),
			int(active.get("frames", 0)),
		])
		print("[FarmBench] %d ennemis · explosions : %.1f FPS médian, p99 %.2f ms (%s), %d salves, pic %d effets" % [
			int(scenario["enemies"]), float(burst.get("fpsMedian", 0.0)),
			float(burst.get("msP99", 0.0)), str(burst.get("p99Ok", false)),
			int(burst.get("bursts", 0)), int(burst.get("effectsPeak", 0)),
		])
		print("[FarmBench] %d ennemis · impacts : %.1f FPS médian, p99 %.2f ms (%s), %d salves, pic %d impacts" % [
			int(scenario["enemies"]), float(impacts.get("fpsMedian", 0.0)),
			float(impacts.get("msP99", 0.0)), str(impacts.get("p99Ok", false)),
			int(impacts.get("impactBursts", 0)), int(impacts.get("impactPeak", 0)),
		])
		print("[FarmBench] %d ennemis · boucliers : %.1f FPS médian, p99 %.2f ms (%s), %d tirs, %d blocages, pic %d arcs" % [
			int(scenario["enemies"]), float(shields.get("fpsMedian", 0.0)),
			float(shields.get("msP99", 0.0)), str(shields.get("p99Ok", false)),
			int(shields.get("shieldInstances", 0)), int(shields.get("shieldHits", 0)),
			int(shields.get("shieldPeak", 0)),
		])
		print("[FarmBench] %d ennemis · faisceaux : %.1f FPS médian, p99 %.2f ms (%s), %d faisceaux, pic %d, %d images actives" % [
			int(scenario["enemies"]), float(beams.get("fpsMedian", 0.0)),
			float(beams.get("msP99", 0.0)), str(beams.get("p99Ok", false)),
			int(beams.get("beamCount", 0)), int(beams.get("beamPeak", 0)),
			int(beams.get("beamFrames", 0)),
		])
		var alerts: Dictionary = scenario.get("alerts", {})
		print("[FarmBench] %d ennemis · alertes : %d ennemi(s) haut, %d tir(s) gauche, ok=%s" % [
			int(scenario["enemies"]), int(alerts.get("topEnemies", 0)),
			int(alerts.get("leftShots", 0)), str(alerts.get("ok", false)),
		])
		var boss: Dictionary = scenario.get("boss", {})
		print("[FarmBench] %d ennemis · boss : %d pattern(s), %d impact(s), VFX %d/%d (saturation %d→%d), %.1f FPS médian, p99 %.2f ms (%s)" % [
			int(scenario["enemies"]), int(boss.get("bossPatterns", 0)),
			int(boss.get("bossAttacks", 0)), int(boss.get("bossEffectsPeak", 0)),
			int(boss.get("bossVfxBudget", 0)),
			int(boss.get("bossSaturationPeak", 0)),
			int(boss.get("bossSaturationAfter", 0)),
			float(boss.get("fpsMedian", 0.0)), float(boss.get("msP99", 0.0)),
			str(boss.get("p99Ok", false)),
		])
		if not bool(scenario.get("ok", false)):
			print("[FarmBench] scénario %d invalide : population=%d, explosionsOk=%s, impactsOk=%s, shieldsOk=%s, beamsOk=%s, bossOk=%s, activeOk=%s, burstOk=%s" % [
				int(scenario["enemies"]), int(scenario["populationEnd"]),
				str(scenario["explosionsOk"]), str(scenario.get("impactsOk", false)),
				str(scenario.get("shieldsOk", false)), str(scenario.get("beamsOk", false)),
				str(scenario.get("bossOk", false)), str(active.get("ok", false)),
				str(burst.get("ok", false)),
			])
	print("[FarmBench] ok=%s" % str(report["ok"]))
	print("FARM_BENCH " + JSON.stringify(report))


func _write_report(report: Dictionary) -> bool:
	var output := App.bench_output.strip_edges()
	if output.is_empty():
		return true
	var path := App.absolute_path(output)
	var directory := path.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("[FarmBench] rapport impossible à écrire : %s" % path)
		return false
	file.store_string(JSON.stringify(report, "  ") + "\n")
	file.close()
	print("[FarmBench] rapport -> %s" % path)
	return true


func _abort(message: String) -> void:
	push_error("[FarmBench] " + message)
	print("FARM_BENCH " + JSON.stringify({"ok": false, "error": message}))
	get_tree().quit(1)
