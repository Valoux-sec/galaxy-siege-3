class_name BalanceSimulation
extends RefCounted
## Simulation déterministe des 128 niveaux pour plusieurs stratégies de vaisseau.
##
## Source réelle : LevelManager (terrain, graine, récompense), EnemyDatabase et
## EnemyLevelConfig (vagues, PV, dégâts, rôles, boss), LevelEnvironment (cycle
## des environnements) et ShipStats (DPS, portée, résistance, synergies des
## constructions). Le modèle est volontairement analytique, pas image par image :
## il estime le temps de destruction, la pression subie et la marge de survie de
## chaque stratégie à partir des valeurs réellement chargées par le jeu. Les
## constructions sont des archétypes à coût voisin : 25 crédits d'amorçage et
## un plafond de module 1 + niveau / 3 sont des hypothèses de modélisation
## explicites (le budget réel de départ est 0 et les déblocages réels passent
## par les récompenses). Les échelles d'overrides sont appliquées comme au runtime :
## `ceil()` par ennemi (PV et dégâts avant les modificateurs de rôle) et par
## partie du boss ; les espions et le cœur ne sont pas mis à l'échelle.
## Plafond de population : `ENEMY_CAP = 130` unités par vague ; au-delà, les
## menaces `threat`/`baseThreat` sont multipliées par `130 / effectif` (les PV
## ne sont pas plafonnés). Le plafond est exporté sous `enemyCap`.

const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const LEVEL_COUNT := 128
const ENEMY_CAP := 130
const STARTER_CREDITS := 25
const MODULE_LEVEL_STEP := 3
const MODULE_LEVEL_MAX := 20
const MELEE_APPROACH_FACTOR := 0.65
const BOSS_VULNERABILITY_FACTOR := 1.10
const BOSS_HEART_HP := 25
const HAZARD_ASTEROID_DPS := 0.6
const RUNTIME_SCALE_EPSILON := 0.001
const ROLE_HP_MULTIPLIERS := {"fast": 0.8, "ranged": 0.9, "support": 1.25, "tank": 1.6}

const STRATEGIES := [
	{
		"id": "defensive", "name": "Défensive",
		"description": "2 RIFFLE, 2 SHIELD en réseau, 1 FUEL, cabine de départ",
		"modules": [
			{"type_id": 10, "cell": [2, 0]}, {"type_id": 10, "cell": [3, 0]},
			{"type_id": 20, "cell": [2, 1]}, {"type_id": 20, "cell": [3, 1]},
			{"type_id": 5, "cell": [4, 0]},
		],
	},
	{
		"id": "offensive", "name": "Offensive",
		"description": "3 RIFFLE alignés, 1 ROCKET, 1 FUEL adjacent",
		"modules": [
			{"type_id": 10, "cell": [2, 0]}, {"type_id": 10, "cell": [3, 0]},
			{"type_id": 10, "cell": [4, 0]}, {"type_id": 30, "cell": [5, 0]},
			{"type_id": 5, "cell": [5, 1]},
		],
	},
	{
		"id": "balanced", "name": "Équilibrée",
		"description": "2 RIFFLE, 1 LASER, 2 SHIELD en réseau, 1 FUEL",
		"modules": [
			{"type_id": 10, "cell": [2, 0]}, {"type_id": 10, "cell": [3, 0]},
			{"type_id": 15, "cell": [4, 0]}, {"type_id": 5, "cell": [4, 1]},
			{"type_id": 20, "cell": [2, 1]}, {"type_id": 20, "cell": [3, 1]},
		],
	},
	{
		"id": "long_range", "name": "Tir à distance",
		"description": "2 LASER alignés, 1 ROCKET, 1 SHIELD, 1 FUEL adjacent",
		"modules": [
			{"type_id": 15, "cell": [2, 0]}, {"type_id": 15, "cell": [3, 0]},
			{"type_id": 30, "cell": [4, 0]}, {"type_id": 5, "cell": [4, 1]},
			{"type_id": 20, "cell": [5, 0]},
		],
	},
]

var catalog: ModuleCatalog
var database: EnemyDatabase
var level_manager: LevelManager
var errors: Array = []


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.load_catalog():
		return _failure("catalogue de modules indisponible")
	database = EnemyDatabase.new()
	if not database.load_data():
		return _failure("base d'ennemis indisponible")
	level_manager = LevelManager.new()
	if not level_manager.load_data():
		return _failure("niveaux indisponibles")
	var data_start_crystals := 0
	var levels_file := FileAccess.open("res://Data/levels.json", FileAccess.READ)
	if levels_file != null:
		var parsed: Variant = JSON.parse_string(levels_file.get_as_text())
		levels_file.close()
		if typeof(parsed) == TYPE_DICTIONARY:
			data_start_crystals = int(((parsed as Dictionary).get("economy", {}) as Dictionary).get("startCrystals", 0))
	var levels: Array = []
	var cumulative := STARTER_CREDITS
	for level_x in range(LEVEL_COUNT):
		# Chaque niveau X n'existe qu'à la rangée centrale de sa colonne de
		# carte (`yBand`) : charger y = 0 fausse graine, terrain et boss.
		var level_y := MapModel.level_center_y(level_x)
		var level_data := level_manager.load_level(level_x, level_y)
		if level_data.is_empty():
			return _failure("niveau %d illisible" % level_x)
		var config := EnemyLevelConfig.new()
		if not config.configure(level_data, database, false):
			return _failure("configuration ennemie du niveau %d : %s" % [level_x, config.error])
		var reward := int(level_data.get("rewardCrystals", 0)) \
			+ int((config.boss as Dictionary).get("rewardBonus", 0))
		levels.append(_simulate_level(level_x, level_y, level_data, config, cumulative))
		cumulative += reward
	var strategies: Array = []
	for strategy in STRATEGIES:
		strategies.append({
			"id": str(strategy["id"]),
			"name": str(strategy["name"]),
			"description": str(strategy["description"]),
		})
	return {
		"ok": errors.is_empty(),
		"version": App.VERSION,
		"errors": errors,
		"strategies": strategies,
		"starterCredits": STARTER_CREDITS,
		"dataStartCrystals": data_start_crystals,
		"moduleLevelStep": MODULE_LEVEL_STEP,
		"moduleLevelMax": MODULE_LEVEL_MAX,
		"enemyCap": ENEMY_CAP,
		"model": {
			"clearSeconds": "PV ennemis effectifs / DPS soutenu de la construction",
			"pressure": "dégâts subis estimés / résistance (bouclier + coque)",
			"margin": "résistance / dégâts subis estimés",
			"bossVulnerabilityFactor": BOSS_VULNERABILITY_FACTOR,
			"meleeApproachFactor": MELEE_APPROACH_FACTOR,
			"assumptions": {
				"starterCredits": "25 crédits d'amorçage (hypothèse ; Data/levels.json startCrystals = 0)",
				"moduleLevelCap": "1 + niveau/3 (hypothèse ; déblocage réel par récompenses)",
				"runtimeRounding": "ceil() par ennemi (PV et dégâts avant rôle) et par partie du boss comme au runtime ; espions et cœur non mis à l'échelle",
			},
			"heuristics": {
				"roleHpMultipliers": ROLE_HP_MULTIPLIERS,
				"tankDamageReduction": 0.2,
				"meleeApproachFactors": {"small": 0.65, "middle": 1.0, "big": 0.65},
				"bigShooterApproach": 1.0,
				"exposureByEnvironment": {"asteroids": 1.06, "turbulence": 1.05, "gravity": 1.07},
				"spyDamagePerSecond": 0.4,
				"asteroidDps": HAZARD_ASTEROID_DPS,
				"bossThreat": "damage x 0,25 x (1 + 0,08 x faisceaux + 0,12 x rayons + 0,02 x pièces latérales)",
			},
		},
		"levels": levels,
	}


func _failure(message: String) -> Dictionary:
	errors.append(message)
	return {"ok": false, "version": App.VERSION, "errors": errors, "levels": []}


func _simulate_level(level_x: int, level_y: int, level_data: Dictionary, config: EnemyLevelConfig, budget_before: int) -> Dictionary:
	var presence: Dictionary = config.presence
	var settings: Dictionary = config.settings
	var waves: Array = []
	for value in config.waves:
		waves.append(value as Dictionary)
	if not (config.global_wave as Dictionary).is_empty():
		waves.append(config.global_wave as Dictionary)
	var totals := {"small": 0, "middle": 0, "big": 0}
	for wave in waves:
		for key in totals.keys():
			totals[key] = int(totals[key]) + maxi(0, int(wave.get(key, 0)))
	var role_counts := EnemyLevelConfig.role_counts_for_wave_counts(level_x, totals)
	var scales := {
		"enemyHp": config.enemy_hp_scale, "enemyDamage": config.enemy_damage_scale,
		"bossHp": config.boss_hp_scale,
	}
	var enemy_models := _build_enemy_models(settings, totals, role_counts, scales)
	var wave_rows: Array = []
	var wave_threat_rows: Array = []
	for wave in waves:
		# Les compositions AS3 peuvent produire un reliquat négatif : le
		# WaveManager ne crée alors aucun ennemi de cette taille.
		var counts := {
			"small": maxi(0, int(wave.get("small", 0))),
			"middle": maxi(0, int(wave.get("middle", 0))),
			"big": maxi(0, int(wave.get("big", 0))),
		}
		var hp := 0.0
		var base_hp := 0.0
		var threat := 0.0
		var base_threat := 0.0
		for size_value in ["small", "middle", "big"]:
			var size_key := str(size_value)
			var count := int(counts[size_key])
			if count <= 0:
				continue
			var model: Dictionary = enemy_models[size_key]
			var total := int(model.get("total", 0))
			if total <= 0:
				continue
			var scale := float(count) / float(total)
			hp += float(model["hpTotal"]) * scale
			base_hp += float(model["baseHpTotal"]) * scale
			threat += float(model["threatTotal"]) * scale
			base_threat += float(model["baseThreatTotal"]) * scale
		var count_total := int(counts["small"]) + int(counts["middle"]) + int(counts["big"])
		var cap_scale := minf(1.0, float(ENEMY_CAP) / float(maxi(1, count_total)))
		wave_rows.append({
			"kind": str(wave.get("kind", "local")),
			"small": int(counts["small"]),
			"middle": int(counts["middle"]),
			"big": int(counts["big"]),
			"power": int(wave.get("power", 0)),
			"hp": round(hp * 100.0) / 100.0,
		})
		wave_threat_rows.append({
			"hp": hp, "threat": threat * cap_scale,
			"baseHp": base_hp, "baseThreat": base_threat * cap_scale,
			"count": count_total,
		})
	# Boss : parties réelles + cœur, cœurs latéraux, faisceaux et rayons.
	var boss: Dictionary = config.boss
	var boss_parts_hp := 0.0
	var boss_parts_scaled_hp := 0.0
	var boss_part_hp_base: Array = []
	for value in boss.get("parts", []):
		var part := value as Dictionary
		var part_hp := int(part.get("hp", 0))
		boss_parts_hp += float(part_hp)
		boss_parts_scaled_hp += float(_runtime_boss_part_hp(part_hp, float(scales["bossHp"])))
		boss_part_hp_base.append(part_hp)
	var boss_side_parts := (boss.get("sideParts", []) as Array).size()
	var heart_hp := float(boss.get("heartHp", BOSS_HEART_HP))
	var beam_count := int(boss.get("beamCount", 0))
	var ray_count := int(boss.get("rayCount", 0))
	var boss_damage := int(boss.get("damage", 0))
	var boss_base_threat := float(boss_damage) * 0.25 \
		* (1.0 + 0.08 * float(beam_count) + 0.12 * float(ray_count) \
		+ 0.02 * float(boss_side_parts))
	var spy_count := _spy_count(int(config.seed_value), level_x)
	# Les espions ne reçoivent pas les échelles d'override au runtime.
	var spy_hp := float(spy_count) * float(5 + int(level_x / 2.0))
	var current_enemy_hp: float = 0.0
	var base_enemy_hp: float = 0.0
	for size_value in ["small", "middle", "big"]:
		var model: Dictionary = enemy_models[str(size_value)]
		current_enemy_hp += float(model["hpTotal"])
		base_enemy_hp += float(model["baseHpTotal"])
	current_enemy_hp += spy_hp
	base_enemy_hp += spy_hp
	var env_kind := LevelEnvironment.kind_for_level(level_x)
	var env_name := LevelEnvironment.kind_name_for(env_kind)
	var intensity := LevelEnvironment.INTENSITY_MIN \
		+ (LevelEnvironment.INTENSITY_MAX - LevelEnvironment.INTENSITY_MIN) \
		* clampf(float(level_x) / 127.0, 0.0, 1.0)
	var exposure := 1.0
	match env_kind:
		LevelEnvironment.Kind.ASTEROIDS:
			exposure = 1.0 + 0.06 * intensity
		LevelEnvironment.Kind.TURBULENCE:
			exposure = 1.0 + 0.05 * intensity
		LevelEnvironment.Kind.GRAVITY:
			exposure = 1.0 + 0.07 * intensity
	current_enemy_hp = round(current_enemy_hp * 100.0) / 100.0
	base_enemy_hp = round(base_enemy_hp * 100.0) / 100.0
	var current_boss_hp: float = round((boss_parts_scaled_hp + heart_hp) * 100.0) / 100.0
	var base_boss_hp: float = round((boss_parts_hp + heart_hp) * 100.0) / 100.0
	var evaluations := _evaluate_strategies(level_x, budget_before,
		current_enemy_hp, current_boss_hp, base_enemy_hp, base_boss_hp,
		wave_threat_rows, boss_base_threat, spy_count,
		env_kind, intensity, exposure)
	var current_total_hp: float = round((current_enemy_hp + current_boss_hp) * 100.0) / 100.0
	var enemy_units: Array = []
	for size_value in ["small", "middle", "big"]:
		var model: Dictionary = enemy_models[str(size_value)]
		for unit_value in (model.get("units", []) as Array):
			enemy_units.append((unit_value as Dictionary).duplicate(true))
	var pattern_key := "%s|%d|%s|%s|%s" % [
		_presence_key(presence),
		waves.size(),
		str(boss.get("interior", "")),
		str(boss.get("sideKey", "")),
		env_name,
	]
	return {
		"level": level_x,
		"y": level_y,
		"number": level_x + 1,
		"seed": int(level_data.get("seed", 0)),
		"waveCount": config.waves.size(),
		"plannedEnemies": int(totals["small"]) + int(totals["middle"]) + int(totals["big"]),
		"presence": presence.duplicate(),
		"roleCounts": role_counts.duplicate(),
		"setupSpies": spy_count,
		"waves": wave_rows,
		"patternKey": pattern_key,
		"enemyHp": current_enemy_hp,
		"baseEnemyHp": base_enemy_hp,
		"enemyUnits": enemy_units,
		"bossHp": current_boss_hp,
		"bossPartsHp": round(boss_parts_hp * 100.0) / 100.0,
		"bossPartsHpScaled": round(boss_parts_scaled_hp * 100.0) / 100.0,
		"bossPartHpBase": boss_part_hp_base,
		"bossParts": boss_part_hp_base.size(),
		"bossSideParts": boss_side_parts,
		"beams": beam_count,
		"rays": ray_count,
		"heartHp": heart_hp,
		"totalHp": current_total_hp,
		"environment": env_name,
		"environmentIntensity": round(intensity * 100.0) / 100.0,
		"exposure": round(exposure * 100.0) / 1000.0,
		"balanceScales": {
			"enemyHp": round(float(scales["enemyHp"]) * 1000.0) / 1000.0,
			"enemyDamage": round(float(scales["enemyDamage"]) * 1000.0) / 1000.0,
			"bossHp": round(float(scales["bossHp"]) * 1000.0) / 1000.0,
		},
		"strategies": evaluations["current"],
		"baselineStrategies": evaluations["baseline"],
	}


func _spy_count(seed_value: int, level_x: int) -> int:
	## Même tirage et même boucle que EnemySystem._spawn_level_spies.
	## Le compteur AS3 reste un Number : une part fractionnaire positive crée
	## un espion de plus (1.3 -> deux espions avant de passer sous zéro).
	if level_x <= 0:
		return 0
	var spy_rng := AS3Random.new(seed_value + 0x5EED)
	var remaining := minf(2.0, float(spy_rng.g() % level_x) / 15.0)
	var count := 0
	while remaining > 0.0:
		count += 1
		remaining -= 1.0
	return count


func _evaluate_strategies(level_x: int, budget_before: int,
		enemy_hp_total: float, boss_hp_total: float,
		base_enemy_hp_total: float, base_boss_hp_total: float,
		wave_threat_rows: Array, boss_base_threat: float,
		spy_count: int, env_kind: int, intensity: float,
		exposure: float) -> Dictionary:
	var current: Dictionary = {}
	var baseline: Dictionary = {}
	for strategy in STRATEGIES:
		var loadout := _build_loadout(strategy, level_x, budget_before)
		var stats: Dictionary = SHIP_STATS.evaluate(loadout["entries"], catalog)
		var key := str(strategy["id"])
		current[key] = _evaluate_strategy(loadout, stats, budget_before,
			enemy_hp_total, boss_hp_total, wave_threat_rows, boss_base_threat,
			spy_count, env_kind, intensity, exposure, false)
		baseline[key] = _evaluate_strategy(loadout, stats, budget_before,
			base_enemy_hp_total, base_boss_hp_total, wave_threat_rows,
			boss_base_threat, spy_count, env_kind, intensity, exposure, true)
	return {"current": current, "baseline": baseline}


func _evaluate_strategy(loadout: Dictionary, stats: Dictionary,
		budget_before: int, enemy_hp_total: float, boss_hp_total: float,
		wave_threat_rows: Array, boss_base_threat: float, spy_count: int,
		env_kind: int, intensity: float, exposure: float,
		baseline: bool) -> Dictionary:
	var dps := maxf(float(stats.get("dps", 0.0)), 0.5)
	var resistance := maxf(float(stats.get("resistance", 1.0)), 1.0)
	var shield_reduction := float(stats.get("shieldReductionPercent", 0)) / 100.0
	var wave_seconds := enemy_hp_total / dps
	var boss_seconds := boss_hp_total / maxf(dps * BOSS_VULNERABILITY_FACTOR, 0.5)
	var clear_seconds := wave_seconds + boss_seconds
	var incoming := 0.0
	for wave_row in wave_threat_rows:
		var wave_hp: float = float(wave_row["baseHp"]) if baseline else float(wave_row["hp"])
		var wave_threat: float = float(wave_row["baseThreat"]) if baseline else float(wave_row["threat"])
		var wave_clear := wave_hp / dps
		incoming += wave_threat * wave_clear
	incoming *= exposure
	incoming += boss_base_threat * boss_seconds * exposure
	incoming += float(spy_count) * 0.4 * clear_seconds
	incoming *= (1.0 - shield_reduction)
	var hazard_damage := 0.0
	if env_kind == LevelEnvironment.Kind.ASTEROIDS:
		hazard_damage = HAZARD_ASTEROID_DPS * intensity * clear_seconds
	var damage_taken := incoming + hazard_damage
	var pressure := damage_taken / resistance
	var margin := resistance / maxf(damage_taken, 1.0)
	return {
		"tier": float(loadout["tier"]),
		"tierMin": int(loadout["tierMin"]),
		"tierMax": int(loadout["tierMax"]),
		"moduleLevels": (loadout["levels"] as Array).duplicate(),
		"cost": int(loadout["cost"]),
		"budget": budget_before,
		"dps": round(dps * 100.0) / 100.0,
		"multiDps": round(float(stats.get("multiDps", 0.0)) * 100.0) / 100.0,
		"burst": round(float(stats.get("burst", 0.0)) * 100.0) / 100.0,
		"resistance": int(stats.get("resistance", 0)),
		"hull": int(stats.get("hull", 0)),
		"shield": int(stats.get("shield", 0)),
		"shieldReductionPercent": int(stats.get("shieldReductionPercent", 0)),
		"speedPercent": int(stats.get("speedPercent", 100)),
		"range": round(float(stats.get("range", 0.0)) * 100.0) / 100.0,
		"fuelEndurance": round(float(stats.get("fuelEndurance", 0.0)) * 10.0) / 10.0,
		"synergies": (stats.get("synergies", []) as Array).duplicate(),
		"clearSeconds": round(clear_seconds * 100.0) / 100.0,
		"waveSeconds": round(wave_seconds * 100.0) / 100.0,
		"bossSeconds": round(boss_seconds * 100.0) / 100.0,
		"damageTaken": round(damage_taken * 100.0) / 100.0,
		"pressure": round(pressure * 1000.0) / 1000.0,
		"margin": round(margin * 1000.0) / 1000.0,
	}


func _runtime_enemy_hp(base_hp: int, scale: float, role: String) -> int:
	var hp := base_hp
	if absf(scale - 1.0) > RUNTIME_SCALE_EPSILON:
		hp = maxi(1, int(ceil(float(hp) * scale)))
	if ROLE_HP_MULTIPLIERS.has(role):
		hp = maxi(1, int(ceil(float(hp) * float(ROLE_HP_MULTIPLIERS[role]))))
	return hp


func _runtime_enemy_damage(base_damage: int, scale: float, role: String) -> int:
	var damage := base_damage
	if absf(scale - 1.0) > RUNTIME_SCALE_EPSILON and damage > 0:
		damage = maxi(1, int(ceil(float(damage) * scale)))
	match role:
		"fast":
			damage = maxi(1, int(ceil(float(damage) * 0.75)))
		"tank":
			damage += maxi(1, int(ceil(float(damage) * 0.35)))
		"ranged":
			damage = maxi(1, damage)
		"support":
			damage = 0
	return damage


func _runtime_enemy_delay(base_delay: int, role: String) -> int:
	var delay := maxi(1, base_delay)
	match role:
		"tank":
			delay = maxi(30, int(ceil(float(delay) * 1.15)))
		"ranged":
			delay = maxi(60, int(ceil(float(delay) * 1.1)))
	return delay


func _enemy_approach(size_key: String, role: String, is_shooter: bool) -> float:
	var shooter := is_shooter
	match role:
		"fast", "tank", "support":
			shooter = false
		"ranged":
			shooter = true
	if size_key == "middle":
		return 1.0 if shooter else 0.85
	return 1.0 if shooter else MELEE_APPROACH_FACTOR


func _runtime_boss_part_hp(base_hp: int, scale: float) -> int:
	if absf(scale - 1.0) <= RUNTIME_SCALE_EPSILON:
		return base_hp
	return maxi(1, int(ceil(float(base_hp) * scale)))


func _roles_for_size(size_key: String, role_counts: Dictionary, totals: Dictionary) -> Dictionary:
	var total := maxi(0, int(totals.get(size_key, 0)))
	if size_key == "small":
		var fast := clampi(int(role_counts.get("fast", 0)), 0, total)
		return {"plain": total - fast, "fast": fast}
	if size_key == "middle":
		var ranged := clampi(int(role_counts.get("ranged", 0)), 0, total)
		var support := clampi(int(role_counts.get("support", 0)), 0, total - ranged)
		return {"plain": total - ranged - support, "ranged": ranged, "support": support}
	var tank := clampi(int(role_counts.get("tank", 0)), 0, total)
	return {"plain": total - tank, "tank": tank}


func _build_enemy_models(settings: Dictionary, totals: Dictionary,
		role_counts: Dictionary, scales: Dictionary) -> Dictionary:
	var models: Dictionary = {}
	for size_value in ["small", "middle", "big"]:
		var size_key := str(size_value)
		var total := maxi(0, int(totals.get(size_key, 0)))
		var model: Dictionary = {
			"total": total, "units": [], "hpTotal": 0.0,
			"baseHpTotal": 0.0, "threatTotal": 0.0, "baseThreatTotal": 0.0,
		}
		if total > 0 and settings.has(size_key):
			var size_settings: Dictionary = settings[size_key]
			var base_hp := int(size_settings.get("hp", 1))
			var base_damage := int(size_settings.get("damage", 1))
			var base_delay := maxi(1, int(size_settings.get("delay", 180)))
			var is_shoot := bool(size_settings.get("isShoot", false))
			var role_map := _roles_for_size(size_key, role_counts, totals)
			for role_value in ["plain", "fast", "tank", "ranged", "support"]:
				var role := str(role_value)
				var count := int(role_map.get(role, 0))
				if count <= 0:
					continue
				var runtime_role := "" if role == "plain" else role
				var hp_current := _runtime_enemy_hp(base_hp, float(scales["enemyHp"]), runtime_role)
				var hp_base := _runtime_enemy_hp(base_hp, 1.0, runtime_role)
				var damage_current := _runtime_enemy_damage(base_damage, float(scales["enemyDamage"]), runtime_role)
				var damage_base := _runtime_enemy_damage(base_damage, 1.0, runtime_role)
				var delay := _runtime_enemy_delay(base_delay, runtime_role)
				var approach := _enemy_approach(size_key, runtime_role, is_shoot)
				var delay_seconds := 60.0 / float(maxi(delay, 1))
				model["hpTotal"] = float(model["hpTotal"]) + float(count * hp_current)
				model["baseHpTotal"] = float(model["baseHpTotal"]) + float(count * hp_base)
				model["threatTotal"] = float(model["threatTotal"]) + float(count) * float(damage_current) * delay_seconds * approach
				model["baseThreatTotal"] = float(model["baseThreatTotal"]) + float(count) * float(damage_base) * delay_seconds * approach

				(model["units"] as Array).append({
					"size": size_key, "role": role, "count": count,
					"baseHp": base_hp, "hp": hp_current,
					"baseDamage": base_damage, "damage": damage_current,
					"baseDelay": base_delay, "delay": delay,
				})
		models[size_key] = model
	return models


func _presence_key(presence: Dictionary) -> String:
	var parts: Array = []
	for key in ["small", "middle", "big"]:
		if bool(presence.get(key, false)):
			parts.append(key.substr(0, 1).to_upper())
		else:
			parts.append("-")
	return "".join(parts)


func _build_loadout(strategy: Dictionary, level_x: int, budget: int) -> Dictionary:
	## Achat séquentiel : chaque module démarre au niveau 1, puis les paliers
	## suivants sont achetés tour à tour tant que le budget cumulé le permet et
	## que le plafond de progression (1 + niveau / 3) n'est pas atteint. Le coût
	## est la somme réellement dépensée pour tous les paliers achetés.
	var level_cap := clampi(1 + int(level_x / float(MODULE_LEVEL_STEP)), 1, MODULE_LEVEL_MAX)
	var modules: Array = strategy["modules"]
	var module_levels: Array = []
	var cost := 0
	for module in modules:
		var type_id := int((module as Dictionary)["type_id"])
		module_levels.append(1)
		cost += int(catalog.stats_for(type_id, 1).get("price", 0))
	var progressed := true
	while progressed:
		progressed = false
		for index in range(modules.size()):
			var current := int(module_levels[index])
			if current >= level_cap:
				continue
			var type_id := int((modules[index] as Dictionary)["type_id"])
			var next_price := int(catalog.stats_for(type_id, current + 1).get("price", 0))
			if cost + next_price > budget:
				continue
			cost += next_price
			module_levels[index] = current + 1
			progressed = true
	var level_sum := 0
	var level_min := MODULE_LEVEL_MAX
	var level_max := 1
	for value in module_levels:
		level_sum += int(value)
		level_min = mini(level_min, int(value))
		level_max = maxi(level_max, int(value))
	var entries: Array = [{"id": "cabin", "type_id": 0, "level": 1, "cell": [0, 1]}]
	for index in range(modules.size()):
		var entry := modules[index] as Dictionary
		entries.append({
			"id": "m%d" % (index + 1),
			"type_id": int(entry["type_id"]),
			"level": int(module_levels[index]),
			"cell": entry["cell"],
		})
	var average := float(level_sum) / float(maxi(1, modules.size()))
	return {"tier": round(average * 10.0) / 10.0, "tierMin": level_min,
		"tierMax": level_max, "levels": module_levels, "cost": cost,
		"entries": entries}
