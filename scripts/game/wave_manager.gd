class_name WaveManager
extends RefCounted
## Exécution des vagues, distincte de leur configuration.
##
## `Wave.init` prépare 2-3 vagues locales et une vague globale. Une vague
## locale se déclenche quand la progression caméra atteint son `pos`; ses
## unités sont créées tant que la population reste sous 130. La vague globale
## libère une unité par appel, lorsque son `pos` est atteint, comme
## `Wave.spawnGlobal` ; elle ignore le plafond local.

var config: EnemyLevelConfig = null
var local_waves: Array = []
var global_wave: Dictionary = {}
var next_local := 0
var active_plan: Dictionary = {}
var pending := {"big": 0, "middle": 0, "small": 0}
var global_pending := {"big": 0, "middle": 0, "small": 0}
var global_started := false
var spawn_callback: Callable
var population_callback: Callable
var active_spawn_rng: AS3Random = null
## Vrai pendant l'appel de spawn d'une vague globale : `Wave.spawnGlobal`
## ignore le plafond local de 130 unités, contrairement aux vagues locales.
var active_global_spawn := false
var wave_banner := ""
var banner_frames := 0
var camera_lock_frames := 0
var events: Array = []
var spawned_total := 0
var local_spawned := 0
var global_spawned := 0
var local_seed := 0
# État de la vague globale : Wave.spawnGlobal réinitialise Random.seed(seed)
# à chaque appel, avance pos puis conserve l'état dans seed.
var global_pos := 0.0
var global_seed := 0


func release() -> void:
	## Les callbacks de spawn/population sont des méthodes liées d'EnemySystem.
	spawn_callback = Callable()
	population_callback = Callable()
	config = null
	local_waves.clear()
	global_wave.clear()
	active_plan.clear()
	active_spawn_rng = null


func setup(config_value: EnemyLevelConfig) -> void:
	config = config_value
	local_waves = config.waves.duplicate(true)
	global_wave = config.global_wave.duplicate(true)
	next_local = 0
	active_plan = {}
	pending = {"big": 0, "middle": 0, "small": 0}
	global_pending = {
		"big": int(global_wave.get("big", 0)),
		"middle": int(global_wave.get("middle", 0)),
		"small": int(global_wave.get("small", 0)),
	}
	global_started = false
	_local_rng = AS3Random.new(0)
	_global_rng = AS3Random.new(0)
	active_spawn_rng = null
	wave_banner = ""
	banner_frames = 0
	camera_lock_frames = 0
	events.clear()
	spawned_total = 0
	local_spawned = 0
	global_spawned = 0
	local_seed = 0
	global_pos = float(global_wave.get("trigger", 0.0))
	global_seed = 0


func update(progress: float) -> void:
	if banner_frames > 0:
		banner_frames -= 1
	var population := _population()
	# `Wave.spawnProcess` remet `lockScreenCounter = 35` à chaque frame tant
	# qu'une vague locale n'a pas fini d'apparaître. Ensuite le compteur ne
	# descend que lorsque `Unit.enemies.length == 0`, comme GameplayScene.
	var spawning := not active_plan.is_empty()
	if active_plan.is_empty() and next_local < local_waves.size():
		var plan := local_waves[next_local] as Dictionary
		if progress >= float(plan.get("trigger", 0.0)):
			active_plan = plan.duplicate(true)
			pending = {
				"big": int(plan.get("big", 0)),
				"middle": int(plan.get("middle", 0)),
				"small": int(plan.get("small", 0)),
			}
			next_local += 1
			# Wave.seed vaut 0 pour chaque vague locale (init ne l'assigne pas).
			local_seed = 0
			wave_banner = DataStore.get_text("UI_HUD_WAVE", "default") % next_local
			banner_frames = 120
			spawning = true
			events.append({
				"type": "wave_started", "wave": next_local,
				"frameProgress": progress, "plan": active_plan.duplicate(true),
			})
	if spawning:
		camera_lock_frames = 35
	elif camera_lock_frames > 0 and population == 0:
		camera_lock_frames -= 1
	if not active_plan.is_empty():
		# Wave.spawn : Random.seed(seed), puis seed = Random.r en fin d'appel.
		# Le champ seed de chaque vague locale démarre à 0 et avance d'une
		# frame à l'autre si le plafond interrompt la file.
		_local_rng.set_seed(local_seed)
		while population < EnemyLevelConfig.ENEMY_CAP and _has_pending(pending):
			var kind := _next_kind(pending, _local_rng)
			if kind.is_empty():
				break
			pending[kind] = int(pending[kind]) - 1
			_spawn(kind, active_plan)
			population += 1
			spawned_total += 1
		local_seed = _local_rng.state
		if not _has_pending(pending):
			events.append({"type": "wave_cleared", "wave": next_local})
			active_plan = {}
	if not global_started and progress >= float(global_wave.get("trigger", 0.0)):
		global_started = true
		events.append({"type": "global_wave_started", "frameProgress": progress})
	if global_started and _has_pending(global_pending) and global_pos <= progress:
		# Wave.spawnGlobal : pas de plafond Unit.enemies, une unité par appel.
		# pos avance d'un pas aléatoire, puis seed conserve l'état du RNG.
		_global_rng.set_seed(global_seed)
		var total := int(global_pending.get("big", 0)) \
			+ int(global_pending.get("middle", 0)) \
			+ int(global_pending.get("small", 0))
		var step := (config.galaxy_size - global_pos) / maxf(1.0, float(total)) \
			* (_global_rng.rnd() * 3.0)
		global_pos += step
		var kind := _next_kind(global_pending, _global_rng)
		if not kind.is_empty():
			global_pending[kind] = int(global_pending[kind]) - 1
			_spawn(kind, global_wave)
			spawned_total += 1
		if not _has_pending(global_pending):
			global_pos = INF
		global_seed = _global_rng.state


func _spawn(kind: String, plan: Dictionary) -> void:
	# Le même état Random sert au tirage de taille puis à spawnAlienAtSide
	# (x, ordre, rotation, vitesses), comme l'unique Random de l'AS3.
	active_global_spawn = plan.get("kind", "local") == "global"
	active_spawn_rng = _global_rng if active_global_spawn else _local_rng
	if plan.get("kind", "local") == "global":
		global_spawned += 1
	else:
		local_spawned += 1
	if spawn_callback.is_valid():
		var side_key := "bigSide"
		var offset := -35.0
		if kind == "small":
			side_key = "smallSide"
			offset = 0.0
		elif kind == "middle":
			side_key = "middleSide"
			offset = -15.0
		spawn_callback.call(kind, int(plan.get(side_key, 0)), offset)


func _next_kind(source: Dictionary, rng: AS3Random) -> String:
	# Wave.spawnOne : boucle jusqu'à trouver une taille encore disponible.
	# Les vagues locales et la vague globale utilisent deux états de seed
	# séparés, comme les deux instances de Wave de l'AS3.
	for _attempt in range(4096):
		var roll := int(rng.g() & 0xFF)
		if roll < 150 and int(source.get("small", 0)) > 0:
			return "small"
		if roll < 230 and int(source.get("middle", 0)) > 0:
			return "middle"
		if int(source.get("big", 0)) > 0:
			return "big"
		if not _has_pending(source):
			break
	return ""


var _local_rng: AS3Random = AS3Random.new(0)
var _global_rng: AS3Random = AS3Random.new(0)




func _population() -> int:
	if population_callback.is_valid():
		return int(population_callback.call())
	return 0


func _has_pending(source: Dictionary) -> bool:
	return int(source.get("big", 0)) > 0 or int(source.get("middle", 0)) > 0 \
		or int(source.get("small", 0)) > 0


func remaining() -> int:
	return int(pending.get("big", 0)) + int(pending.get("middle", 0)) \
		+ int(pending.get("small", 0))


func summary() -> Dictionary:
	return {
		"localWaves": local_waves.duplicate(true),
		"globalWave": global_wave.duplicate(true),
		"nextLocal": next_local,
		"activeWave": active_plan.duplicate(true),
		"remaining": remaining(),
		"globalRemaining": int(global_pending.get("big", 0))
			+ int(global_pending.get("middle", 0))
			+ int(global_pending.get("small", 0)),
		"globalStarted": global_started,
		"banner": wave_banner,
		"spawned": spawned_total,
		"localSpawned": local_spawned,
		"globalSpawned": global_spawned,
		"globalPos": global_pos,
		"events": events.duplicate(true),
	}
