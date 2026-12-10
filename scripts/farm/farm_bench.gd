extends Control
## Banc de performance reproductible de la Faille.
##
## Il monte un vrai GameScreen en mode Faille, remplit l'arène avec 37 ou 42
## ennemis, puis mesure deux phases : combat actif, puis combat + salves
## d'explosions. Les ennemis gardent des PV élevés pour que la charge reste
## stable ; les explosions sont ajoutées au même ProjectileSystem que le jeu.
##
## Commande (voir docs/TECHNICAL.md §4.3) :
##   "$GODOT" --path . --disable-vsync --audio-driver Dummy -- --bench-farm
##
## Le banc refuse le mode --headless : il mesure le rendu réel, pas la
## simulation. Il force aussi le vsync hors service, plafonne les FPS à zéro
## et coupe le son pour limiter le bruit de mesure.

const GAME_SCREEN := preload("res://scripts/game/game_screen.gd")

const ENEMY_HP := 10_000_000
const SHIP_HP := 10_000_000
const BENCH_SAVE := "user://farm_bench_save.json"
const GRID_COLUMNS := 7
const LAYOUT_PERIOD_FRAMES := 60
const BURST_INTERVAL_FRAMES := 60
const MAX_ENEMIES := 120
const TARGET_FPS := 60.0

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
		"enemyHp": ENEMY_HP,
		"shipHp": SHIP_HP,
		"targetFps": TARGET_FPS,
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

	var population_end := _population(controller)
	var active_ok := bool(active.get("ok", false))
	var burst_ok := bool(burst.get("ok", false))
	var explosion_ok := int(burst.get("effectsPeak", 0)) >= count
	var scenario := {
		"enemies": count,
		"composition": _composition_summary(),
		"render": render_info,
		"active": active,
		"explosions": burst,
		"populationEnd": population_end,
		"populationOk": population_end == count,
		"explosionsOk": explosion_ok,
		"ok": active_ok and burst_ok and population_end == count and explosion_ok,
	}
	_teardown_screen()
	await get_tree().process_frame
	return scenario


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


func _measure(controller: GameController, count: int, frames: int, burst: bool) -> Dictionary:
	var start_frame := controller.state.time_frames
	var end_frame := start_frame + frames
	var samples: Array[float] = []
	var effect_samples: Array[int] = []
	var bursts := 0
	var next_burst := start_frame
	var last_layout := start_frame
	var last_usec := Time.get_ticks_usec()
	var aborted := false
	var long_frames := 0
	var freeze_frames := 0
	var deadline := Time.get_ticks_msec() + 30000 + int(float(frames) / 60.0 * 3000.0)

	while controller.state.time_frames < end_frame:
		if burst and controller.state.time_frames >= next_burst:
			_spawn_explosions(controller, count)
			bursts += 1
			next_burst = controller.state.time_frames + BURST_INTERVAL_FRAMES
		if controller.state.time_frames - last_layout >= LAYOUT_PERIOD_FRAMES:
			_maintain_layout(controller)
			last_layout = controller.state.time_frames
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
		if Time.get_ticks_msec() > deadline:
			aborted = true
			break

	var stats := _statistics(samples, effect_samples)
	stats["longFrames"] = long_frames
	stats["freezeFrames"] = freeze_frames
	stats["ok"] = not aborted and samples.size() >= 30 and freeze_frames == 0
	stats["bursts"] = bursts
	stats["explosionInstances"] = bursts * count if burst else 0
	if freeze_frames > 0:
		stats["error"] = "gel d'au moins 1 s pendant la mesure"
	elif aborted:
		stats["error"] = "simulation arrêtée ou trop lente avant la fin de la mesure"
	return stats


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
	print("[FarmBench] GPU %s (%s), seed %d, cible %.0f FPS" % [
		str(report["adapter"]), str(report["vendor"]), int(report["seed"]), TARGET_FPS,
	])
	for scenario in report["scenarios"]:
		var active: Dictionary = scenario["active"]
		var burst: Dictionary = scenario["explosions"]
		var render: Dictionary = scenario.get("render", {})
		var stage_scale: Array = render.get("stageScale", [0.0, 0.0])
		var world_size: Array = render.get("worldSize", [0, 0])
		print("[FarmBench] %d ennemis · stage x%.2f, monde %d x %d, plafond x%.2f" % [
			int(scenario["enemies"]), float(stage_scale[0]),
			int(world_size[0]), int(world_size[1]),
			float(render.get("worldScaleCap", 0.0)),
		])
		print("[FarmBench] %d ennemis · actif : %.1f FPS médian, p99 %.2f ms, %d images" % [
			int(scenario["enemies"]), float(active.get("fpsMedian", 0.0)),
			float(active.get("msP99", 0.0)), int(active.get("frames", 0)),
		])
		print("[FarmBench] %d ennemis · explosions : %.1f FPS médian, p99 %.2f ms, %d salves, pic %d effets" % [
			int(scenario["enemies"]), float(burst.get("fpsMedian", 0.0)),
			float(burst.get("msP99", 0.0)), int(burst.get("bursts", 0)),
			int(burst.get("effectsPeak", 0)),
		])
		if not bool(scenario.get("ok", false)):
			print("[FarmBench] scénario %d invalide : population=%d, explosionsOk=%s, activeOk=%s, burstOk=%s" % [
				int(scenario["enemies"]), int(scenario["populationEnd"]),
				str(scenario["explosionsOk"]), str(active.get("ok", false)),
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
