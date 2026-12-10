class_name FarmRun
extends RefCounted
## Directeur de la Faille : vagues infinies, mais économie volontairement
## bornée. Le mode ne touche jamais aux planètes : il ne produit que des
## cristaux et des ressources, avec un bonus de vague qui plafonne et diminue
## après la quinzième vague. La série (combo) monte tant que la coque encaisse
## zéro dégât ; une seule touche la remet à zéro.
##
## Le directeur ne crée aucune entité de rendu : il utilise le `spawn_alien`
## existant d'EnemySystem, donc les aliens, les cibles, les drops et les sons
## restent ceux du combat des planètes.

const PREP_FRAMES := 150
const INTERMISSION_FRAMES := 150
const SPAWN_INTERVAL := 8
const MAX_ACTIVE_ENEMIES := 42
const COMBO_MAX := 10
const COMBO_STEP := 0.05
const EXTRACTION_SALVAGE := 100
const LOSS_SALVAGE := 50
const DPS_TIER_CAP := 24
## À partir de cette vague, le bonus de vague commence à diminuer. Les drops
## ordinaires restent, eux, la récompense du temps passé et du risque pris.
const REWARD_DECAY_WAVE := 15
const REWARD_FLOOR := 0.35

var enemies: EnemySystem = null
var rng: AS3Random = AS3Random.new(0)
var seed_value := 0
var wave := 0
var phase := "prep"
var timer := PREP_FRAMES
var pending: Array = []
var spawn_timer := 0
var wave_frame := 0
var active_spawned := 0
var damage_taken := 0
var combo := 0
var max_combo := 0
var no_damage_wave := true
var pending_crystals := 0
var banner := ""
var banner_frames := 0
var events: Array = []
var finished := false
var started_frame := 0


func setup(enemy_system: EnemySystem, seed_input: int) -> void:
	enemies = enemy_system
	seed_value = seed_input
	rng = AS3Random.new(seed_input ^ 0x5A17)
	wave = 0
	phase = "prep"
	timer = PREP_FRAMES
	pending.clear()
	spawn_timer = 0
	wave_frame = 0
	active_spawned = 0
	damage_taken = 0
	combo = 0
	max_combo = 0
	no_damage_wave = true
	pending_crystals = 0
	banner = "FAILLE PRÊTE"
	banner_frames = 90
	events.clear()
	finished = false
	started_frame = 0


func update(frame: int) -> void:
	if finished or enemies == null:
		return
	if started_frame == 0:
		started_frame = frame
	if banner_frames > 0:
		banner_frames -= 1
	match phase:
		"prep":
			timer -= 1
			if timer <= 0:
				_start_wave(frame)
		"active":
			wave_frame += 1
			if not pending.is_empty():
				spawn_timer -= 1
				if spawn_timer <= 0:
					_spawn_next()
					spawn_timer = SPAWN_INTERVAL
		"intermission":
			timer -= 1
			if timer <= 0:
				_start_wave(frame)
		_:
			pass


func debug_stop_spawning() -> void:
	## Banc de performance : fige le directeur sans supprimer les ennemis déjà
	## créés. Aucune vague suivante ne doit modifier la population mesurée.
	finished = true
	pending.clear()
	banner = ""
	banner_frames = 0


func after_cleanup(_frame: int) -> void:
	if finished or phase != "active":
		return
	if not pending.is_empty():
		return
	if _population() == 0:
		_clear_wave()


func on_ship_damage(amount: int) -> void:
	if finished or amount <= 0:
		return
	damage_taken += amount
	max_combo = maxi(max_combo, combo)
	no_damage_wave = false
	combo = 0


func _start_wave(frame: int) -> void:
	wave += 1
	phase = "active"
	wave_frame = 0
	active_spawned = 0
	no_damage_wave = true
	pending = _build_plan(wave)
	spawn_timer = 0
	banner = "VAGUE %d" % wave
	banner_frames = 120
	events.append({
		"type": "wave_started",
		"wave": wave,
		"count": pending.size(),
		"frame": frame,
	})


func _clear_wave() -> void:
	if no_damage_wave:
		combo = mini(COMBO_MAX, combo + 1)
	max_combo = maxi(max_combo, combo)
	var gain := wave_reward(wave, combo)
	pending_crystals += gain
	phase = "intermission"
	timer = INTERMISSION_FRAMES
	banner = "VAGUE %d TERMINÉE  +%d" % [wave, gain]
	banner_frames = 120
	events.append({
		"type": "wave_cleared",
		"wave": wave,
		"gain": gain,
		"combo": combo,
	})
	if events.size() > 120:
		events = events.slice(events.size() - 80, events.size())


func _build_plan(wave_number: int) -> Array:
	# Rampe lisible : la première vague est une mise en jambes, puis les trois
	# tailles arrivent progressivement. Le plafond de population évite qu'une
	# vague très avancée ne transforme l'écran en mur impossible à lire.
	var small := 4 + mini(wave_number, 18)
	var middle := 0
	if wave_number >= 2:
		middle = 1 + mini(int((wave_number - 2) / 2.0), 8)
	var big := 0
	if wave_number >= 4:
		big = 1 + mini(int((wave_number - 4) / 4.0), 5)
	var plan: Array = []
	for _index in range(small):
		plan.append("small")
	for _index in range(middle):
		plan.append("middle")
	for _index in range(big):
		plan.append("big")
	if plan.size() > MAX_ACTIVE_ENEMIES:
		plan.resize(MAX_ACTIVE_ENEMIES)
	# Mélange déterministe : les grosses unités n'arrivent pas toutes ensemble.
	for index in range(plan.size() - 1, 0, -1):
		var swap := int(rng.g() % (index + 1))
		var value: Variant = plan[index]
		plan[index] = plan[swap]
		plan[swap] = value
	return plan


func _spawn_next() -> void:
	if pending.is_empty() or enemies == null:
		return
	var kind := str(pending[0])
	var settings_key := "small"
	var profile_id := "alien_small"
	match kind:
		"middle":
			settings_key = "middle"
			profile_id = "alien_middle"
		"big":
			settings_key = "big"
			profile_id = "alien_big"
	if not enemies.config.settings.has(settings_key):
		pending.pop_front()
		return
	var profile := enemies.database.get_profile(profile_id)
	if profile.is_empty():
		pending.pop_front()
		return
	var settings := enemies.config.settings_for(settings_key)
	_apply_wave_scaling(settings)
	var at := _spawn_position()
	if at == Vector2.ZERO:
		return
	var alien := enemies.spawn_alien(profile, settings, at, rng)
	if alien != null:
		pending.pop_front()
		active_spawned += 1


func _apply_wave_scaling(settings: Dictionary) -> void:
	## La difficulté monte vite au début puis s'aplatit : au-delà du palier 24,
	## seuls le nombre et la composition des vagues augmentent. Cela garde le
	## mode « infini » sans rendre les PV ou les dégâts exponentiels.
	var tier := mini(maxi(0, wave - 1), DPS_TIER_CAP)
	var hp_factor := 1.0 + float(tier) * 0.055
	var base_hp := maxi(1, int(settings.get("hp", 1)))
	settings["hp"] = maxi(1, int(ceil(float(base_hp) * hp_factor)))
	var base_damage := maxi(1, int(settings.get("damage", 1)))
	settings["damage"] = base_damage + mini(int(tier / 6.0), 4)
	var base_delay := maxi(30, int(settings.get("delay", 180)))
	settings["delay"] = maxi(36, int(float(base_delay) * (1.0 - float(mini(tier, 20)) * 0.018)))
	settings["speed"] = float(settings.get("speed", 0.05)) * (1.0 + float(mini(tier, 16)) * 0.012)
	settings["attackSpeed"] = float(settings.get("attackSpeed", 0.05)) * (1.0 + float(mini(tier, 16)) * 0.01)


func _spawn_position() -> Vector2:
	var level_width := float(enemies.level.get("width", 18)) * 50.0
	var level_height := float(enemies.level.get("height", 20)) * 50.0
	var camera := enemies.camera
	for attempt in range(10):
		var x := camera.x + 45.0 + float(rng.g() % 710)
		var y := camera.y - 28.0 - float(rng.g() % 95)
		x = clampf(x, 22.0, level_width - 22.0)
		y = clampf(y, 22.0, level_height - 90.0)
		if enemies.environment == null or enemies.environment.terrain == null:
			return Vector2(x, y)
		if not enemies.environment.terrain.is_ground_world(Vector2(x, y)):
			return Vector2(x, y)
	# Repli systématique : près de la bordure haute de l'arène, les tirages
	# aléatoires peuvent tous tomber dans le mur. Sans ce balayage, le plan
	# resterait vide et la vague ne se terminerait jamais.
	if enemies.environment != null and enemies.environment.terrain != null:
		var max_x := maxi(24, int(level_width) - 22)
		var max_y := maxi(70, int(level_height) - 90)
		for scan_y in range(70, max_y, 40):
			for scan_x in range(24, max_x, 40):
				var candidate := Vector2(float(scan_x), float(scan_y))
				if not enemies.environment.terrain.is_ground_world(candidate):
					return candidate
	return Vector2.ZERO


func _population() -> int:
	if enemies == null:
		return 0
	return enemies.enemies.size() + enemies.spies.size()


func wave_reward(wave_number: int, combo_value: int) -> int:
	## Bonus de fin de vague, indépendant des cristaux lâchés par les aliens.
	## Le rendement décroît après la vague 15 et plancher à 35 %, pour qu'une
	## session de deux heures ne soit pas strictement plus rentable qu'une
	## série de runs courts et risqués.
	var base := 6 + mini(maxi(0, wave_number), 8)
	var milestone := 5 if wave_number > 0 and wave_number % 5 == 0 else 0
	var decay := 1.0
	if wave_number > REWARD_DECAY_WAVE:
		decay = maxf(REWARD_FLOOR,
			1.0 - float(wave_number - REWARD_DECAY_WAVE) * 0.05)
	var combo_multiplier := 1.0 + float(clampi(combo_value, 0, COMBO_MAX)) * COMBO_STEP
	return maxi(1, int(floor(float(base + milestone) * decay * combo_multiplier)))


func snapshot() -> Dictionary:
	return {
		"wave": wave,
		"phase": phase,
		"timer": timer,
		"pendingSpawns": pending.size(),
		"activeSpawned": active_spawned,
		"population": _population(),
		"combo": combo,
		"maxCombo": max_combo,
		"pendingCrystals": pending_crystals,
		"damageTaken": damage_taken,
		"banner": banner,
		"bannerFrames": banner_frames,
		"events": events.duplicate(true),
	}
