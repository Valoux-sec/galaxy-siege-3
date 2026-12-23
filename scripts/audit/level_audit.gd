class_name LevelAudit
extends RefCounted
## Audit reproductible des 128 niveaux, sans rendu ni entrée humaine.
##
## Chaque niveau est chargé par le même LevelManager/GameController que le jeu.
## L'audit vérifie le terrain, le corridor, la configuration ennemie, les vagues,
## les rôles assignés, puis exécute réellement le boss : activation, passage
## forcé par les paliers 2 et 3 (seuils de PV), vague de zones télégraphiées du
## dernier souffle jusqu'à l'impact, fenêtre de vulnérabilité avec armes figées
## puis reprise, avant la victoire par projectile réel et le crédit de la
## récompense adaptée. Il ne prétend pas remplacer un parcours joueur complet :
## le vaisseau reste à son point de départ et un projectile de test détruit le
## cœur activé, sans combat joué à la main. La colonne `projectileVictory`
## conserve cette distinction.

const LEVEL_COUNT := 128
const CELL := 50

var catalog: ModuleCatalog
var state: ShipState
var rows: Array = []
var failures: Array = []


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		return {
			"ok": false,
			"version": App.VERSION,
			"error": "catalogue de modules indisponible",
			"levels": [],
			"failures": ["catalogue de modules indisponible"],
		}
	state = ShipState.create_demo(catalog)
	for level_x in range(LEVEL_COUNT):
		var row := _audit_level(level_x)
		rows.append(row)
		if not bool(row.get("ok", false)):
			failures.append({
				"level": level_x,
				"failedChecks": row.get("failedChecks", []),
			})
	return {
		"ok": failures.is_empty(),
		"version": App.VERSION,
		"checks": LEVEL_COUNT * 16,
		"bossStageSpecs": EnemyLevelConfig.BOSS_STAGES.duplicate(true),
		"levelsAudited": rows.size(),
		"levelsOk": rows.size() - failures.size(),
		"failures": failures,
		"notes": [
			"La victoire utilise la collision d'un projectile de test sur le cœur activé ; ce n'est pas un parcours manuel complet.",
			"La connectivité du corridor est vérifiée par recherche en largeur sur les cellules de terrain ouvertes.",
			"Les vagues sont validées par leur configuration déterministe, pas par une session de combat de 128 niveaux.",
			"Les rôles (rapide, résistant, distance, soutien) sont recomptés depuis la répartition déterministe des vagues et leurs profils sont vérifiés ; leurs télégraphes et effets restent couverts par --verify-enemies.",
			"Pour chaque niveau, le boss activé franchit réellement les seuils de 66 % et 33 %, lance sa vague de zones du dernier souffle (3 zones télégraphiées 46 images), subit l'impact, entre en vulnérabilité 72 images avec armes figées puis reprise, et crédite la récompense de base + 2 paliers à la victoire par projectile.",
			"La difficulté réelle et les timings restent à comparer à une vidéo originale absente.",
		],
		"levels": rows,
	}


func _audit_level(level_x: int) -> Dictionary:
	var level_y := MapModel.level_center_y(level_x)
	var row := {
		"level": level_x,
		"y": level_y,
		"seed": 0,
		"width": 0,
		"height": 0,
		"reward": 0,
		"solidCells": 0,
		"terrainFingerprint": 0,
		"startOpen": false,
		"lairOpen": false,
		"corridorConnected": false,
		"presence": {},
		"waveCount": 0,
		"plannedEnemies": 0,
		"roleCounts": {},
		"roleTotal": 0,
		"initialSpies": 0,
		"bossParts": 0,
		"bossSideParts": 0,
		"beamCount": 0,
		"rayCount": 0,
		"bossStages": 0,
		"bossStageReached": 0,
		"bossTelegraphFrames": 0,
		"bossStrikeCount": 0,
		"bossVulnerabilityFrames": 0,
		"bossRewardBonus": 0,
		"bossRewardGranted": 0,
		"resourceCount": 0,
		"load": false,
		"configuration": false,
		"enemiesConfigured": false,
		"wavesConfigured": false,
		"bossConfigured": false,
		"rolesAssigned": false,
		"bossPhases": false,
		"bossTelegraphs": false,
		"bossVulnerability": false,
		"bossRewards": false,
		"resourcesPresent": false,
		"projectileVictory": false,
		"simulatedVictory": false,
		"rewardMatched": false,
		"ok": false,
		"failedChecks": [],
	}
	var failed: Array = row["failedChecks"]
	var controller := GameController.new()
	# La planète réelle du niveau X est sur la rangée centrale de la carte :
	# `y` change la graine, le terrain et les parties latérales du boss.
	var setup_ok := controller.setup(state, level_x, level_y, true)
	row["load"] = setup_ok
	if not setup_ok:
		failed.append("chargement")
		row["ok"] = false
		_release_controller(controller)
		return row

	var info := controller.level.current
	var terrain := controller.level.terrain
	row["seed"] = int(info.get("seed", 0))
	row["width"] = int(info.get("width", 0))
	row["height"] = int(info.get("height", 0))
	row["reward"] = int(info.get("rewardCrystals", 0))
	row["solidCells"] = terrain.solid_cells
	row["terrainFingerprint"] = terrain.fingerprint()
	var start := controller.level.ship_start(controller.ship.height)
	var lair := controller.level.lair_position()
	var start_cell := Vector2i(int(start.x / CELL), int(start.y / CELL))
	var lair_cell := Vector2i(int(lair.x / CELL), int(lair.y / CELL))
	row["startOpen"] = not terrain.is_ground_cell(start_cell.x, start_cell.y)
	row["lairOpen"] = not terrain.is_ground_cell(lair_cell.x, lair_cell.y)
	row["corridorConnected"] = _path_open(terrain, start_cell, lair_cell)
	row["configuration"] = int(controller.enemies.config.level_number) == level_x \
		and int(controller.enemies.config.level_y) == level_y
	var config := controller.enemies.config
	row["presence"] = config.presence.duplicate()
	row["waveCount"] = config.waves.size()
	var planned_counts := {"small": 0, "middle": 0, "big": 0}
	for wave in config.waves:
		var entry := wave as Dictionary
		for key in planned_counts.keys():
			planned_counts[key] = int(planned_counts[key]) + int(entry.get(key, 0))
	for key in planned_counts.keys():
		planned_counts[key] = int(planned_counts[key]) + int(config.global_wave.get(key, 0))
	var planned := 0
	for key in planned_counts.keys():
		planned += int(planned_counts[key])
	row["plannedEnemies"] = planned
	var role_counts := EnemyLevelConfig.role_counts_for_wave_counts(
		level_x, planned_counts)
	row["roleCounts"] = role_counts
	var role_total := 0
	for value in role_counts.values():
		role_total += int(value)
	row["roleTotal"] = role_total
	# Recalcul indépendant des rôles : seuils documentés (niveau 0-based).
	var expected_roles := {"fast": 0, "tank": 0, "ranged": 0, "support": 0}
	for ordinal in range(int(planned_counts["small"])):
		if level_x >= 1 and ordinal % 3 == 0:
			expected_roles["fast"] = int(expected_roles["fast"]) + 1
	for ordinal in range(int(planned_counts["middle"])):
		if level_x >= 5 and ordinal % 4 == 1:
			expected_roles["support"] = int(expected_roles["support"]) + 1
		if level_x >= 2 and ordinal % 4 == 0:
			expected_roles["ranged"] = int(expected_roles["ranged"]) + 1
	for ordinal in range(int(planned_counts["big"])):
		if level_x >= 4 and ordinal % 3 == 0:
			expected_roles["tank"] = int(expected_roles["tank"]) + 1
	var roles_match := true
	var expected_role_total := 0
	for role_id in ["fast", "tank", "ranged", "support"]:
		var count := int(expected_roles[role_id])
		expected_role_total += count
		if int(role_counts.get(role_id, -1)) != count:
			roles_match = false
		if count > 0:
			var role_profile := controller.enemies.database.get_profile("alien_" + role_id)
			if str(role_profile.get("role", "")) != role_id:
				roles_match = false
	row["rolesAssigned"] = roles_match and role_total == expected_role_total
	row["initialSpies"] = controller.enemies.spies.size()
	row["bossParts"] = (config.boss.get("parts", []) as Array).size()
	row["bossSideParts"] = (config.boss.get("sideParts", []) as Array).size()
	row["beamCount"] = int(config.boss.get("beamCount", 0))
	row["rayCount"] = int(config.boss.get("rayCount", 0))
	row["resourceCount"] = controller.environment.resources.size()
	row["enemiesConfigured"] = controller.enemies.config.error.is_empty()
	# Galaxy.generate autorise les trois tailles à être désactivées : on exige
	# au moins une vague, pas un nombre minimal d'ennemis planifiés. Ne pas
	# transformer cette spécificité AS3 en échec.
	row["wavesConfigured"] = config.waves.size() > 0
	row["bossConfigured"] = config.boss.has("heart") and int(config.boss.get("heartHp", 0)) > 0
	# Paliers du boss : configuration comparée à la source unique
	# EnemyLevelConfig.BOSS_STAGES, puis comportement réellement exécuté plus bas.
	var stage_list: Array = config.boss.get("stages", []) as Array
	row["bossStages"] = stage_list.size()
	var stage_specs: Array = EnemyLevelConfig.BOSS_STAGES
	var stages_valid := stage_list.size() == EnemyLevelConfig.BOSS_STAGE_COUNT \
		and stage_list.size() == stage_specs.size()
	if stages_valid:
		for index in range(stage_list.size()):
			if not _stage_specs_match(stage_list[index] as Dictionary,
					stage_specs[index] as Dictionary):
				stages_valid = false
	if stage_list.size() >= 3:
		var last_stage := stage_list[2] as Dictionary
		row["bossTelegraphFrames"] = int(last_stage.get("telegraphFrames", 0))
		row["bossStrikeCount"] = int(last_stage.get("strikeCount", 0))
		row["bossVulnerabilityFrames"] = int(last_stage.get("vulnerabilityFrames", 0))
	var expected_boss_reward := 4 + int(level_x / 8.0) \
		+ (1 if int(row["beamCount"]) >= 4 else 0) \
		+ (1 if int(row["rayCount"]) > 0 else 0)
	row["bossRewardBonus"] = expected_boss_reward
	var plan_reward_ok := int(config.boss.get("rewardBonus", -1)) == expected_boss_reward \
		and int(config.boss.get("stageCount", 0)) == 3
	row["resourcesPresent"] = controller.environment.resources.size() > 0
	if not bool(row["configuration"]):
		failed.append("configuration")
	if not bool(row["enemiesConfigured"]):
		failed.append("ennemis")
	if not bool(row["wavesConfigured"]):
		failed.append("vagues")
	if not bool(row["bossConfigured"]):
		failed.append("boss")
	if not bool(row["rolesAssigned"]):
		failed.append("rôles")
	if not bool(row["resourcesPresent"]):
		failed.append("ressources")
	if not bool(row["startOpen"]) or not bool(row["lairOpen"]):
		failed.append("zones ouvertes")
	if not bool(row["corridorConnected"]):
		failed.append("corridor")

	# Sonde comportementale du boss sur le niveau réel : activation, paliers 2
	# et 3 par les PV du cœur, vague télégraphiée du dernier souffle, impact,
	# vulnérabilité avec armes figées puis reprise. Aucun palier n'est simulé
	# par simple lecture de configuration.
	controller.debug_activate_objective()
	var boss := controller.enemies.boss
	# Sonde isolée : les parties et la pince sont couvertes par les tests
	# unitaires ; on les retire pour éviter d'ajouter des tirs/œufs pendant
	# la mesure, et l'impact de zone est compté sans entamer le vaisseau.
	boss.parts.clear()
	boss.taker.clear()
	var probe_context := controller.enemies._context(0)
	probe_context["damage_module"] = Callable(self, "_probe_strike_damage")
	var probe_frame := 1
	var activated_event_ok := _event_exists(boss.attack_events, "boss_activated", {
		"combatStage": 1, "stageCount": 3,
	})
	var heart_max_hp := maxi(1, boss.heart.max_hp)
	boss.heart.hp = maxi(1, int(floor(float(heart_max_hp) * 0.60)))
	boss.update(probe_frame, probe_context)
	probe_frame += 1
	var stage_two_ok := boss.combat_stage == 2 and boss.stage_reached == 2 \
		and _event_exists(boss.attack_events, "boss_phase_changed", {"from": 1, "to": 2})
	boss.heart.hp = maxi(1, int(floor(float(heart_max_hp) * 0.25)))
	boss.update(probe_frame, probe_context)
	probe_frame += 1
	var stage_three_ok := boss.combat_stage == 3 and boss.stage_reached == 3 \
		and _event_exists(boss.attack_events, "boss_phase_changed", {"from": 2, "to": 3})
	boss.strike_cooldown = 0
	boss.update(probe_frame, probe_context)
	probe_frame += 1
	var launched_count := boss.strikes.size()
	var strikes_well_formed := launched_count == 3
	for value in boss.strikes:
		var strike_entry := value as Dictionary
		if str(strike_entry.get("kind", "")) != "deluge" \
				or int(strike_entry.get("stage", 0)) != 3 \
				or int(strike_entry.get("telegraph_total", 0)) != 46 \
				or absf(float(strike_entry.get("radius", 0.0)) - 72.0) > 0.01:
			strikes_well_formed = false
	var telegraph_events_ok := _event_count(boss.attack_events,
		"boss_strike_telegraph", {"stage": 3, "kind": "deluge", "frames": 46}) == launched_count
	var strike_wait := 0
	while not boss.is_vulnerable() and strike_wait < 90:
		boss.update(probe_frame, probe_context)
		probe_frame += 1
		strike_wait += 1
	var resolved_events := _event_count(boss.attack_events,
		"boss_strike_resolved", {"stage": 3, "kind": "deluge"})
	var resolved_hits_ok := _event_has_field_at_least(boss.attack_events,
		"boss_strike_resolved", "hits", 1)
	var struck_ok := launched_count == 3 and strikes_well_formed \
		and telegraph_events_ok and resolved_events == launched_count \
		and resolved_hits_ok
	var vulnerability_started := boss.is_vulnerable()
	var vuln_frames_observed := boss.vulnerability_total
	var vuln_bonus_observed := boss.vulnerability_bonus
	var vuln_scale_observed := controller.objective.damage_taken_scale
	var vuln_event_ok := _event_exists(boss.attack_events, "boss_vulnerable", {
		"stage": 3, "frames": 72, "bonus": 1.0,
	})
	if boss.beams.is_empty() and boss.rays.is_empty():
		# Niveau sans arme fixe : rayon de sonde pour vérifier le gel effectif.
		boss.rays.append({
			"start": boss.heart.position + Vector2(-105.0, 40.0),
			"angle": PI / 2.0, "delay": 30, "cw": 0.0, "firing": false,
			"length": 440.0, "dark": false, "paused": false,
		})
	var beam_phases: Array = []
	var beam_delays: Array = []
	for value in boss.beams:
		var beam := value as Dictionary
		beam_phases.append(float(beam.get("phase", 0.0)))
		beam_delays.append(int(beam.get("damageDelay", 0)))
	var ray_delays: Array = []
	var ray_cws: Array = []
	for value in boss.rays:
		var ray := value as Dictionary
		ray_delays.append(int(ray.get("delay", 0)))
		ray_cws.append(float(ray.get("cw", 0.0)))
	var vuln_before := boss.vulnerability_frames
	boss.update(probe_frame, probe_context)
	probe_frame += 1
	var hazards_frozen := true
	for index in range(boss.beams.size()):
		var beam := boss.beams[index] as Dictionary
		if not bool(beam.get("paused", false)) \
				or absf(float(beam.get("phase", 0.0)) - float(beam_phases[index])) > 0.0001 \
				or int(beam.get("damageDelay", 0)) != int(beam_delays[index]):
			hazards_frozen = false
	for index in range(boss.rays.size()):
		var ray := boss.rays[index] as Dictionary
		if not bool(ray.get("paused", false)) \
				or int(ray.get("delay", 0)) != int(ray_delays[index]) \
				or absf(float(ray.get("cw", 0.0)) - float(ray_cws[index])) > 0.0001:
			hazards_frozen = false
	var vuln_tick_ok := vulnerability_started and boss.is_vulnerable() \
		and boss.vulnerability_frames == vuln_before - 1 \
		and is_equal_approx(controller.objective.damage_taken_scale, 2.0) \
		and hazards_frozen
	var resume_guard := 0
	while boss.is_vulnerable() and resume_guard < 100:
		boss.update(probe_frame, probe_context)
		probe_frame += 1
		resume_guard += 1
	var hazards_resumed := true
	for value in boss.beams:
		if bool((value as Dictionary).get("paused", false)):
			hazards_resumed = false
	for value in boss.rays:
		if bool((value as Dictionary).get("paused", false)):
			hazards_resumed = false
	var stage3_cooldown := int((stage_specs[2] as Dictionary).get("cooldown", 80))
	var resume_ok := not boss.is_vulnerable() and hazards_resumed \
		and is_equal_approx(controller.objective.damage_taken_scale, 1.0) \
		and _event_exists(boss.attack_events, "boss_vulnerable_end", {"stage": 3}) \
		and boss.strike_cooldown > 0 and boss.strike_cooldown <= stage3_cooldown
	# Victoire par projectile : même chemin de collision qu'un tir réel, sans
	# attendre un combat complet. Le cœur est déjà activé et a traversé les
	# trois paliers ; il tombe à zéro sous l'impact. Le vaisseau reste au point
	# de départ fixé par setup(), hors de portée de la base activée : le test
	# valide la destruction du cœur, pas la survie au contact du boss.
	controller.projectiles.clear()
	controller.projectiles.spawn_test_bullet(lair + Vector2(-30, 0), 0.0,
		999, 0, controller.objective)
	for _frame in range(12):
		if controller.state.is_playing():
			controller.step()
	row["projectileVictory"] = controller.state.phase == GameState.Phase.WON \
		and controller.state.objective_destroyed
	row["simulatedVictory"] = bool(row["projectileVictory"])
	var expected_full_reward := expected_boss_reward + 2
	row["bossStageReached"] = boss.stage_reached
	row["bossRewardGranted"] = controller.state.boss_reward_bonus
	row["bossPhases"] = stages_valid and stage_two_ok and stage_three_ok \
		and boss.defeated and boss.phase == 3 and boss.phase_name() == "destroyed" \
		and boss.stage_reached == 3
	row["bossTelegraphs"] = struck_ok and activated_event_ok
	row["bossVulnerability"] = vuln_event_ok and vuln_frames_observed == 72 \
		and absf(vuln_bonus_observed - 1.0) < 0.001 \
		and is_equal_approx(vuln_scale_observed, 2.0) \
		and vuln_tick_ok and resume_ok
	row["bossRewards"] = plan_reward_ok and int(row["reward"]) > 0 \
		and controller.state.boss_reward_base == expected_boss_reward \
		and controller.state.boss_stage_bonus == 2 \
		and controller.state.boss_stage_reached == 3 \
		and controller.state.boss_reward_bonus == expected_full_reward \
		and controller.state.boss_reward_recorded \
		and controller.state.reward_crystals == int(row["reward"]) + expected_full_reward
	row["rewardMatched"] = int(row["reward"]) > 0 \
		and controller.state.reward_crystals == int(row["reward"]) + controller.state.boss_reward_bonus
	if not bool(row["projectileVictory"]):
		failed.append("victoire")
	if not bool(row["bossPhases"]):
		failed.append("phases boss")
	if not bool(row["bossTelegraphs"]):
		failed.append("télégraphes boss")
	if not bool(row["bossVulnerability"]):
		failed.append("vulnérabilité boss")
	if not bool(row["bossRewards"]):
		failed.append("récompense boss")
	if not bool(row["rewardMatched"]):
		failed.append("récompense")
	row["ok"] = failed.is_empty()
	_release_controller(controller)
	return row


func _probe_strike_damage(_target: Variant, amount: int,
		_impulse: Variant) -> Dictionary:
	## Compte l'impact de zone de la sonde sans détruire les modules du
	## vaisseau (les dégâts réels de zone sont testés par --verify-enemies).
	return {"applied": amount, "destroyed": false, "gameOver": false, "drops": []}


func _stage_specs_match(entry: Dictionary, spec: Dictionary) -> bool:
	for key in ["stage", "strikeCount", "telegraphFrames", "impactFrames",
			"vulnerabilityFrames", "cooldown"]:
		if int(entry.get(key, -999999)) != int(spec.get(key, -1)):
			return false
	for key in ["threshold", "strikeRadius", "vulnerabilityBonus", "damageScale"]:
		if absf(float(entry.get(key, -999.0)) - float(spec.get(key, -1.0))) > 0.001:
			return false
	for key in ["name", "kind"]:
		if str(entry.get(key, "")) != str(spec.get(key, "")):
			return false
	return true


func _event_exists(events: Array, event_type: String, fields: Dictionary = {}) -> bool:
	for value in events:
		if not value is Dictionary:
			continue
		var entry := value as Dictionary
		if str(entry.get("type", "")) != event_type:
			continue
		if _event_fields_match(entry, fields):
			return true
	return false


func _event_count(events: Array, event_type: String, fields: Dictionary = {}) -> int:
	var count := 0
	for value in events:
		if not value is Dictionary:
			continue
		var entry := value as Dictionary
		if str(entry.get("type", "")) != event_type:
			continue
		if _event_fields_match(entry, fields):
			count += 1
	return count


func _event_has_field_at_least(events: Array, event_type: String, field: String,
		minimum: int) -> bool:
	for value in events:
		if not value is Dictionary:
			continue
		var entry := value as Dictionary
		if str(entry.get("type", "")) != event_type:
			continue
		if int(entry.get(field, -1)) >= minimum:
			return true
	return false


func _event_fields_match(entry: Dictionary, fields: Dictionary) -> bool:
	for key in fields.keys():
		var expected: Variant = fields[key]
		var actual: Variant = entry.get(key, null)
		if actual == null:
			return false
		if typeof(expected) == TYPE_FLOAT or typeof(actual) == TYPE_FLOAT:
			if absf(float(actual) - float(expected)) > 0.001:
				return false
		elif typeof(expected) == TYPE_INT:
			if int(actual) != int(expected):
				return false
		elif str(actual) != str(expected):
			return false
	return true


func _release_controller(controller: GameController) -> void:
	# L'audit crée 128 contrôleurs RefCounted : appeler le même nettoyage que
	# GameScreen pour ne pas conserver les modules/tourelles jusqu'à la sortie.
	# Aucun écran ne monte le Effects de ces contrôleurs : le libérer ici, sinon
	# chaque niveau laisse un CanvasItem et un ObjectDB jusqu'à la fin du process.
	var detached_effects := controller.effects
	controller.cleanup()
	if detached_effects != null and not detached_effects.is_inside_tree():
		detached_effects.free()


func _path_open(terrain: TerrainGenerator, start: Vector2i, goal: Vector2i) -> bool:
	if terrain.is_ground_cell(start.x, start.y) or terrain.is_ground_cell(goal.x, goal.y):
		return false
	var queue: Array = [start]
	var seen := {}
	seen[start] = true
	var head := 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		if cell == goal:
			return true
		for delta in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var next: Vector2i = cell + delta
			if seen.has(next):
				continue
			if terrain.is_ground_cell(next.x, next.y):
				continue
			seen[next] = true
			queue.append(next)
	return false
