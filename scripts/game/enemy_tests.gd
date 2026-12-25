extends "res://scripts/game/enemy_core_tests.gd"


func run() -> Dictionary:
	db = EnemyDatabase.new()
	db.load_data()
	catalog = ModuleCatalog.new()
	_test_inventory()
	_test_configuration()
	_test_waves()
	_test_aliens()
	_test_enemy_roles()
	_test_role_behaviors_phase3()
	_test_spy()
	_test_boss_structure()
	_test_boss_phases_and_rewards()
	_test_boss_stage_cycles()
	_test_boss_attacks()
	_test_boss_combat_simulation()
	_test_full_boss_simulation()
	_test_projectiles()
	_test_lifecycle()
	_test_levels_and_configs()
	_test_level_formulas()

	_test_balance_scales()
	_test_wave_side_order()
	_test_boss_reference()
	_test_appearances()
	_test_assets()
	_test_determinism()
	_release_controllers()
	return {
		"version": App.VERSION,
		"cases": cases.size(),
		"checks": checks.size(),
		"failures": failures.size(),
		"failureDetails": failures,
		"caseResults": cases,
		"ok": failures.is_empty(),
	}


func _test_boss_phases_and_rewards() -> void:
	_start("paliers du boss, télégraphes, vulnérabilité et récompense")
	# 1. Configuration des paliers et transitions par les PV du cœur.
	var phase_controller := _quiet_controller(30)
	var phase_boss := phase_controller.enemies.boss
	_check("boss : trois paliers et assaut initial",
		phase_boss.combat_stage == 1 and phase_boss.stage_reached == 1
			and phase_boss.stage_plans().size() == 3
			and phase_boss.stage_name() == "assaut")
	_check("boss : récompense de base configurée",
		phase_boss.reward_base() > 0
			and phase_boss.reward_base() == int(phase_boss.plan.get("rewardBonus", 0))
			and phase_boss.phase_reward() == 0
			and phase_boss.claim_reward() == 0)
	phase_controller.debug_activate_boss()
	phase_controller.objective.hp = 16
	phase_boss.update(2, phase_controller.enemies._context(2))
	_check("boss : palier 2 sous 66 % des PV",
		phase_boss.combat_stage == 2 and phase_boss.stage_reached == 2
			and phase_boss.stage_name() == "pression"
			and _has_event_field(phase_boss.attack_events, "boss_phase_changed", "to", 2)
			and phase_boss.strike_cooldown <= BossController.STAGE_CHANGE_STRIKE_DELAY,
		"palier=%d nom=%s" % [phase_boss.combat_stage, phase_boss.stage_name()])
	phase_controller.objective.hp = 8
	phase_boss.update(3, phase_controller.enemies._context(3))
	_check("boss : palier 3 sous 33 % des PV",
		phase_boss.combat_stage == 3 and phase_boss.stage_reached == 3
			and phase_boss.stage_name() == "dernier_souffle"
			and _has_event_field(phase_boss.attack_events, "boss_phase_changed", "to", 3)
			and phase_boss.phase_reward() == 2,
		"palier=%d nom=%s" % [phase_boss.combat_stage, phase_boss.stage_name()])
	# 2. Attaque de zone télégraphiée, impact, vulnérabilité et reprise.
	var strike_controller := _quiet_controller(30)
	strike_controller.debug_activate_boss()
	var strike_boss := strike_controller.enemies.boss
	strike_boss.parts.clear()
	strike_boss.rays.clear()
	strike_boss.rays.append({
		"start": strike_boss.heart.position + Vector2(-105.0, 40.0),
		"angle": PI / 2.0, "delay": 30, "cw": 0.0, "firing": false,
		"length": 440.0, "dark": false, "paused": false,
	})
	strike_boss.taker.clear()
	for value in strike_boss.beams:
		(value as Dictionary)["damageDelay"] = 999999
	strike_boss.strike_cooldown = 0
	var frame := 100
	strike_boss.update(frame, strike_controller.enemies._context(frame))
	_check("zone : un télégraphe d'orbe annoncé",
		strike_boss.strikes.size() == 1
			and _has_event_field(strike_boss.attack_events, "boss_strike_telegraph",
				"kind", "orbe")
			and _has_event_field(strike_boss.attack_events, "boss_strike_telegraph",
				"frames", 54))
	if strike_boss.strikes.size() == 1:
		var strike := strike_boss.strikes[0] as Dictionary
		var target_id := str(strike.get("target", ""))
		var struck_target: ShipModuleTarget = null
		for value in strike_controller.enemies.module_targets:
			var candidate := value as ShipModuleTarget
			if candidate != null and candidate.module_id == target_id:
				struck_target = candidate
				break
		var struck_hp := struck_target.module.hp if struck_target != null else 0
		_check("zone : télégraphe lisible, immobile et sans dégât",
			struck_target != null and str(strike.get("state", "")) == "telegraph"
				and int(strike.get("telegraph_total", 0)) == 54
				and int(strike.get("telegraph_frames", 0)) == 54
				and absf(float(strike.get("radius", 0.0)) - 64.0) < 0.01
				and (strike.get("center", Vector2.ZERO) as Vector2).distance_to(struck_target.position) < 0.01,
			"cible=%s rayon=%.1f" % [target_id, float(strike.get("radius", 0.0))])
		var view := GameView.new()
		view.controller = strike_controller
		var telegraphs := view.boss_strike_telegraphs()
		_check("zone : télégraphe rendu pour l'écran",
			telegraphs.size() == 1
				and str((telegraphs[0] as Dictionary).get("kind", "")) == "orbe"
				and absf(float((telegraphs[0] as Dictionary).get("radius", 0.0)) - 64.0) < 0.01
				and float((telegraphs[0] as Dictionary).get("progress", -1.0)) >= 0.0,
			str(telegraphs))
		view.free()
		for _step in range(10):
			frame += 1
			strike_boss.update(frame, strike_controller.enemies._context(frame))
		_check("zone : aucun dégât pendant le télégraphe",
			str(strike.get("state", "")) == "telegraph"
				and int(strike.get("telegraph_frames", 0)) > 0
				and struck_hp > 0 and struck_target.module.hp == struck_hp)
		for _step in range(60):
			if str(strike.get("state", "")) != "telegraph":
				break
			frame += 1
			strike_boss.update(frame, strike_controller.enemies._context(frame))
		var resolved_hits := -1
		for value in strike_boss.attack_events:
			var event_entry := value as Dictionary
			if event_entry != null and str(event_entry.get("type", "")) == "boss_strike_resolved":
				resolved_hits = int(event_entry.get("hits", -1))
		_check("zone : impact télégraphié sur le module",
			str(strike.get("state", "")) == "impact"
				and struck_target.module.hp == struck_hp - int(strike.get("damage", 0))
				and _has_event_field(strike_boss.attack_events, "boss_strike_hit",
					"target", target_id)
				and resolved_hits >= 1,
			"PV module %d -> %d, dégâts=%d, touches=%d" % [struck_hp,
				struck_target.module.hp, int(strike.get("damage", 0)), resolved_hits])
		# Fenêtre de vulnérabilité : cœur exposé, faisceaux et parties en pause.
		var part := BossPart.new()
		part.setup_part(db.get_profile("lair_shoot"),
			strike_boss.heart.position + Vector2(60, 0), 30)
		part.activate()
		part.current_attack_delay = 0
		strike_boss.parts.append(part)
		var heart_hp := strike_controller.objective.hp
		var heart_applied := strike_controller.objective.take_damage(4)
		_check("vulnérabilité : cœur exposé et dégâts accrus",
			strike_boss.is_vulnerable() and heart_applied == 6
				and strike_controller.objective.hp == heart_hp - 6
				and is_equal_approx(strike_controller.objective.damage_taken_scale, 1.5)
				and _has_event_field(strike_boss.attack_events, "boss_vulnerable",
					"frames", 120),
			"appliqué=%d échelle=%.2f" % [heart_applied,
				strike_controller.objective.damage_taken_scale])
		var probe_beam := strike_boss.beams[0] as Dictionary
		var probe_ray := strike_boss.rays[0] as Dictionary
		var beam_phase_before := float(probe_beam.get("phase", 0.0))
		var beam_delay_before := int(probe_beam.get("damageDelay", 0))
		var ray_delay_before := int(probe_ray.get("delay", 0))
		var ray_cw_before := float(probe_ray.get("cw", 0.0))
		frame += 1
		strike_boss.update(frame, strike_controller.enemies._context(frame))
		_check("vulnérabilité : faisceaux, rayons et parties figés",
			bool(probe_beam.get("paused", false))
				and bool(probe_ray.get("paused", false))
				and absf(float(probe_beam.get("phase", 0.0)) - beam_phase_before) < 0.0001
				and int(probe_beam.get("damageDelay", 0)) == beam_delay_before
				and int(probe_ray.get("delay", 0)) == ray_delay_before
				and absf(float(probe_ray.get("cw", 0.0)) - ray_cw_before) < 0.0001
				and part.current_attack_delay == 0
				and not _has_event(strike_boss.attack_events, "lair_shot"),
			"pause faisceau=%s rayon=%s délai partie=%d" % [
				str(probe_beam.get("paused", false)),
				str(probe_ray.get("paused", false)), part.current_attack_delay])
		for _step in range(121):
			frame += 1
			strike_boss.update(frame, strike_controller.enemies._context(frame))
		_check("vulnérabilité : fin, reprise des armes et échelle rendue",
			not strike_boss.is_vulnerable()
				and is_equal_approx(strike_controller.objective.damage_taken_scale, 1.0)
				and _has_event(strike_boss.attack_events, "boss_vulnerable_end")
				and not bool(probe_beam.get("paused", true))
				and not bool(probe_ray.get("paused", true))
				and strike_boss.strikes.is_empty(),
			"vulnérable=%s échelle=%.2f" % [str(strike_boss.is_vulnerable()),
				strike_controller.objective.damage_taken_scale])
	# 3. Récompense adaptée : base + un palier par phase franchie.
	var reward_controller := _quiet_controller(30)
	var reward_boss := reward_controller.enemies.boss
	var base_reward := reward_controller.state.reward_crystals
	var expected_base := reward_boss.reward_base()
	reward_controller.debug_activate_boss()
	reward_boss.beams.clear()
	reward_boss.parts.clear()
	reward_boss.rays.clear()
	reward_boss.taker.clear()
	reward_controller.objective.hp = 16
	reward_boss.update(1, reward_controller.enemies._context(1))
	reward_controller.objective.hp = 8
	reward_boss.update(2, reward_controller.enemies._context(2))
	reward_controller.objective.take_damage(100)
	reward_controller.step()
	_check("récompense : base et bonus des trois paliers",
		reward_controller.state.phase == GameState.Phase.WON
			and reward_boss.stage_reached == 3
			and reward_controller.state.boss_stage_reached == 3
			and reward_controller.state.boss_reward_base == expected_base
			and reward_controller.state.boss_stage_bonus == 2
			and reward_controller.state.boss_reward_bonus == expected_base + 2
			and reward_controller.state.reward_crystals == base_reward + expected_base + 2
			and reward_controller.state.boss_reward_recorded
			and reward_boss.claim_reward() == 0,
		"récompense %d -> %d (base %d + %d)" % [base_reward,
			reward_controller.state.reward_crystals, expected_base,
			reward_controller.state.boss_stage_bonus])
	var second_record := reward_controller.state.record_boss_reward(expected_base, 2, 3)
	_check("récompense : crédit unique même après victoire",
		second_record == 0
			and reward_controller.state.reward_crystals == base_reward + expected_base + 2,
		"second crédit=%d" % second_record)
	var summary := reward_boss.summary()
	_check("boss : résumé complet des paliers et de la récompense",
		int(summary.get("combatStage", 0)) == 3
			and int(summary.get("stageReached", 0)) == 3
			and int(summary.get("stageCount", 0)) == 3
			and int(summary.get("rewardBonus", 0)) == expected_base + 2
			and summary.has("vulnerabilityFrames") and summary.has("strikes"))
	# Victoire directe sans traverser de palier : bonus de base seul.
	var direct_controller := _quiet_controller(30)
	var direct_boss := direct_controller.enemies.boss
	var direct_reward := direct_controller.state.reward_crystals
	var direct_base := direct_boss.reward_base()
	direct_controller.debug_activate_boss()
	direct_controller.objective.take_damage(100)
	direct_controller.step()
	_check("récompense : victoire directe, bonus de base seul",
		direct_controller.state.boss_stage_reached == 1
			and direct_controller.state.boss_stage_bonus == 0
			and direct_controller.state.boss_reward_bonus == direct_base
			and direct_controller.state.reward_crystals == direct_reward + direct_base)
	_end()


func _test_boss_stage_cycles() -> void:
	_start("paliers 2 et 3 du boss : vagues, vulnérabilité et reprise")
	for target_stage in [2, 3]:
		var target_stage_value: int = int(target_stage)
		var spec: Dictionary = EnemyLevelConfig.BOSS_STAGES[target_stage_value - 1] as Dictionary
		var cycle_controller := _quiet_controller(30)
		var cycle_boss := cycle_controller.enemies.boss
		cycle_controller.debug_activate_boss()
		cycle_boss.parts.clear()
		cycle_boss.rays.clear()
		cycle_boss.taker.clear()
		for value in cycle_boss.beams:
			(value as Dictionary)["damageDelay"] = 999999
		var max_hp := maxi(1, cycle_controller.objective.max_hp)
		cycle_controller.objective.hp = maxi(1, int(floor(float(max_hp) * 0.60)))
		cycle_boss.update(1, cycle_controller.enemies._context(1))
		if target_stage_value == 3:
			cycle_controller.objective.hp = maxi(1, int(floor(float(max_hp) * 0.25)))
			cycle_boss.update(2, cycle_controller.enemies._context(2))
		cycle_boss.strike_cooldown = 0
		var launch_frame: int = 10 + target_stage_value
		cycle_boss.update(launch_frame, cycle_controller.enemies._context(launch_frame))
		var expected_count := int(spec.get("strikeCount", 1))
		var kinds_ok := cycle_boss.strikes.size() == expected_count
		for value in cycle_boss.strikes:
			var strike := value as Dictionary
			if str(strike.get("kind", "")) != str(spec.get("kind", "")) \
					or int(strike.get("telegraph_total", 0)) != int(spec.get("telegraphFrames", 0)) \
					or absf(float(strike.get("radius", 0.0)) - float(spec.get("strikeRadius", 0.0))) > 0.01:
				kinds_ok = false
		_check("palier %d : %d zones %s télégraphiées %d images" % [target_stage_value,
			expected_count, str(spec.get("kind", "")), int(spec.get("telegraphFrames", 0))],
			cycle_boss.combat_stage == target_stage_value and kinds_ok
				and _has_event_field(cycle_boss.attack_events, "boss_strike_telegraph",
					"stage", target_stage_value)
				and _has_event_field(cycle_boss.attack_events, "boss_strike_telegraph",
					"frames", int(spec.get("telegraphFrames", 0))),
			"palier=%d zones=%d" % [cycle_boss.combat_stage, cycle_boss.strikes.size()])
		var frame: int = launch_frame + 1
		var guard := 0
		while not cycle_boss.is_vulnerable() and guard < 80:
			cycle_boss.update(frame, cycle_controller.enemies._context(frame))
			frame += 1
			guard += 1
		var expected_frames := int(spec.get("vulnerabilityFrames", 0))
		var expected_bonus := float(spec.get("vulnerabilityBonus", 0.0))
		var heart_before := cycle_controller.objective.hp
		var probe_damage := 4 if target_stage_value == 2 else 2
		var heart_applied := cycle_controller.objective.take_damage(probe_damage)
		var expected_applied := int(round(float(probe_damage) * (1.0 + expected_bonus)))
		_check("palier %d : vulnérabilité %d images, cœur +%.0f %%" % [target_stage_value,
			expected_frames, expected_bonus * 100.0],
			cycle_boss.is_vulnerable()
				and cycle_boss.vulnerability_total == expected_frames
				and absf(cycle_boss.vulnerability_bonus - expected_bonus) < 0.001
				and is_equal_approx(cycle_controller.objective.damage_taken_scale, 1.0 + expected_bonus)
				and heart_applied == expected_applied
				and cycle_controller.objective.hp == heart_before - expected_applied
				and _has_event_field(cycle_boss.attack_events, "boss_vulnerable",
					"frames", expected_frames),
			"vulnérable=%s durée=%d bonus=%.2f appliqué=%d/%d" % [
				str(cycle_boss.is_vulnerable()), cycle_boss.vulnerability_total,
				cycle_boss.vulnerability_bonus, heart_applied, expected_applied])
		var end_guard := 0
		while cycle_boss.is_vulnerable() and end_guard < 130:
			cycle_boss.update(frame, cycle_controller.enemies._context(frame))
			frame += 1
			end_guard += 1
		_check("palier %d : fin de vulnérabilité et reprise" % target_stage_value,
			not cycle_boss.is_vulnerable()
				and is_equal_approx(cycle_controller.objective.damage_taken_scale, 1.0)
				and _has_event_field(cycle_boss.attack_events, "boss_vulnerable_end",
					"stage", target_stage_value)
				and cycle_boss.strike_cooldown > 0
				and cycle_boss.strike_cooldown <= int(spec.get("cooldown", 0)),
			"vulnérable=%s échelle=%.2f recharge=%d" % [
				str(cycle_boss.is_vulnerable()),
				cycle_controller.objective.damage_taken_scale, cycle_boss.strike_cooldown])
	_end()


func _test_boss_combat_simulation() -> void:
	## Combat réel : le vaisseau mobile pilote sous le cœur, son laser chargé
	## vise et blesse le boss pendant que les faisceaux balaient la zone. Le
	## niveau 32 couvre les premiers combats à quatre faisceaux ; le niveau 124
	## couvre le pire cas de la campagne : dix faisceaux et 42 dégâts par
	## impact. Le vaisseau doit rester vivant, armé et contrôlable dans les deux
	## cas, y compris pendant les dernières frames.
	_start("simulation de combat réel avec le boss")
	for scenario in [
		{"level": 32, "beams": 4},
		{"level": 124, "beams": 10},
	]:
		var level_x := int(scenario["level"])
		var expected_beams := int(scenario["beams"])
		var prefix := "niveau %d" % level_x
		var result := _simulate_boss_combat(level_x, 420)
		_check(prefix + " : vaisseau de simulation équipé",
			bool(result.get("ready", false)), str(result.get("error", "")))
		if not bool(result.get("ready", false)):
			continue
		_check(prefix + " : %d faisceaux actifs" % expected_beams,
			int(result.get("beams", 0)) == expected_beams,
			str(result.get("beams", 0)))
		_check(prefix + " : vaisseau réellement déplacé",
			float(result.get("travelled", 0.0)) > 80.0
				and float(result.get("max_away", 0.0)) > 40.0,
			"trajet=%.1f, écart max=%.1f" % [
				float(result.get("travelled", 0.0)),
				float(result.get("max_away", 0.0))])
		_check(prefix + " : le laser joueur blesse le cœur",
			int(result.get("shots", 0)) > 0
				and int(result.get("laser_hits", 0)) > 0
				and int(result.get("heart_after", 0)) < int(result.get("heart_before", 0))
				and int(result.get("heart_after", 0)) > 0,
			"tirs=%d, impacts=%d, PV=%d -> %d" % [
				int(result.get("shots", 0)), int(result.get("laser_hits", 0)),
				int(result.get("heart_before", 0)), int(result.get("heart_after", 0))])
		var expected_damage := 1 + int(level_x / 3)
		_check(prefix + " : les faisceaux blessent plusieurs modules",
			int(result.get("beam_hits", 0)) > 0
				and int(result.get("beam_targets", 0)) > 1
				and int(result.get("hull_after", 0)) < int(result.get("hull_before", 0))
				and bool(result.get("beam_damage_ok", false)),
			"impacts=%d, cibles=%d, dégâts=%d attendus/impact, PV=%d -> %d" % [
				int(result.get("beam_hits", 0)), int(result.get("beam_targets", 0)),
				expected_damage, int(result.get("hull_before", 0)),
				int(result.get("hull_after", 0))])
		_check(prefix + " : partie toujours jouable en fin de combat",
			int(result.get("death_frame", 0)) < 0
				and bool(result.get("playing", false))
				and bool(result.get("laser_alive", false))
				and bool(result.get("cabin_alive", false))
				and str(result.get("boss_phase", "")) == "active"
				and float(result.get("tail_travel", 0.0)) > 3.0
				and int(result.get("tail_shots", 0)) > 0,
			"mort=%d, état=%s, cabine=%s, laser=%s, boss=%s, trajet fin=%.1f, tirs fin=%d" % [
				int(result.get("death_frame", 0)), str(result.get("phase", "")),
				str(result.get("cabin_alive", false)),
				str(result.get("laser_alive", false)),
				str(result.get("boss_phase", "")),
				float(result.get("tail_travel", 0.0)), int(result.get("tail_shots", 0))])
		_check(prefix + " : attaque télégraphiée puis vulnérabilité",
			int(result.get("strike_telegraphs", 0)) >= 1
				and int(result.get("strike_resolved", 0)) >= 1
				and int(result.get("vulnerable_frames", 0)) > 0
				and int(result.get("phase_changes", 0)) >= 1,
			"télégraphes=%d résolutions=%d coups=%d vulnérable=%d paliers=%d" % [
				int(result.get("strike_telegraphs", 0)),
				int(result.get("strike_resolved", 0)),
				int(result.get("strike_hits", 0)),
				int(result.get("vulnerable_frames", 0)),
				int(result.get("phase_changes", 0))])
	_end()


func _simulate_boss_combat(level_x: int, frames: int) -> Dictionary:
	## Prépare le vaisseau de test puis exécute de vrais pas de jeu : entrée
	## clavier simulée, ciblage et tir du laser, faisceaux du boss et résolution
	## des collisions. Retourne les mesures vérifiées par le cas.
	var result := {"ready": false, "error": ""}
	# Vaisseau de haut niveau plausible : trois cabines blindées en première
	# ligne, le laser au centre sous elles, grappin et réservoir au milieu.
	var state := ShipState.new(catalog)
	var hull_ready := true
	for cell in [Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		hull_ready = state.add_module(0, 6, "ship", cell) != null and hull_ready
	hull_ready = state.add_module(25, 1, "ship", Vector2i(4, 3)) != null and hull_ready
	hull_ready = state.add_module(5, 6, "ship", Vector2i(5, 3)) != null and hull_ready
	var laser_source := state.add_module(15, 6, "ship", Vector2i(4, 4))
	result["error"] = state.error
	if not hull_ready or laser_source == null:
		return result
	var controller := _controller(level_x, state)
	controller.enemies.waves.local_waves.clear()
	controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	controller.enemies.spies.clear()
	var boss := controller.enemies.boss
	controller.debug_activate_boss()
	boss.parts.clear()
	var heart := controller.objective
	# Les parties retirées du boss ne doivent plus détourner le ciblage du
	# laser : seule le cœur reste une cible enregistrée.
	controller.weapons.clear_targets()
	controller.weapons.register_target(heart)
	controller.debug_place_ship(heart.position + Vector2(0, 160))
	var laser: GameShipModule = null
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.type_id == 15:
			laser = module
	if laser == null or controller.ship.first_cabin() == null:
		result["error"] = "laser ou cabine absent"
		return result
	result["ready"] = true
	result["beams"] = boss.beams.size()
	var start_position := controller.ship.position
	var last_position := start_position
	var travelled := 0.0
	var tail_travel := 0.0
	var max_away := 0.0
	var shots := 0
	var tail_shots := 0
	var death_frame := -1
	var vulnerable_frames := 0
	var heart_hp_before := heart.hp
	var hull_before := 0
	for value in controller.ship.modules:
		var module_before := value as GameShipModule
		if module_before != null and module_before.alive:
			hull_before += module_before.hp
	for frame in range(frames):
		var command := {}
		if frame % 360 < 180:
			command["right"] = true
		else:
			command["left"] = true
		controller.set_input(command)
		controller.step()
		var step_distance := controller.ship.position.distance_to(last_position)
		travelled += step_distance
		if frame >= frames - 60:
			tail_travel += step_distance
		last_position = controller.ship.position
		var step_shots := controller.weapons.shot_events.size()
		shots += step_shots
		if frame >= frames - 150:
			tail_shots += step_shots
		max_away = maxf(max_away, controller.ship.position.distance_to(start_position))
		if boss.is_vulnerable():
			vulnerable_frames += 1
		if death_frame < 0 and not controller.state.is_playing():
			death_frame = frame
	var hull_after := 0
	for value in controller.ship.modules:
		var module_after := value as GameShipModule
		if module_after != null and module_after.alive:
			hull_after += module_after.hp
	var laser_hits := 0
	for value in controller.module_hit_events:
		var entry := value as Dictionary
		if str(entry.get("target", "")) == heart.id:
			laser_hits += 1
	var beam_hits := _event_count(boss.attack_events, "beam_hit")
	var beam_target_ids := {}
	var strike_telegraphs := 0
	var strike_resolved := 0
	var strike_hits := 0
	var phase_changes := 0
	var strike_pairs: Array = []
	for value in boss.attack_events:
		if not value is Dictionary:
			continue
		var attack := value as Dictionary
		match str(attack.get("type", "")):
			"beam_hit":
				beam_target_ids[str(attack.get("target", ""))] = true
			"boss_strike_telegraph":
				strike_telegraphs += 1
			"boss_strike_resolved":
				strike_resolved += 1
			"boss_strike_hit":
				strike_hits += 1
				strike_pairs.append("%s:%d" % [str(attack.get("target", "")),
					int(attack.get("amount", 0))])
			"boss_phase_changed":
				phase_changes += 1
	var expected_beam_damage := 1 + int(level_x / 3)
	var beam_damage_ok := controller.enemies.hit_events.size() == beam_hits + strike_hits
	for value in controller.enemies.hit_events:
		var entry := value as Dictionary
		var amount := int(entry.get("amount", 0))
		if amount == expected_beam_damage:
			continue
		var key := "%s:%d" % [str(entry.get("target", "")), amount]
		if strike_pairs.has(key):
			strike_pairs.erase(key)
			continue
		beam_damage_ok = false
	if not strike_pairs.is_empty():
		beam_damage_ok = false
	result["travelled"] = travelled
	result["tail_travel"] = tail_travel
	result["max_away"] = max_away
	result["shots"] = shots
	result["tail_shots"] = tail_shots
	result["laser_hits"] = laser_hits
	result["heart_before"] = heart_hp_before
	result["heart_after"] = heart.hp
	result["beam_hits"] = beam_hits
	result["beam_targets"] = beam_target_ids.size()
	result["beam_damage_ok"] = beam_damage_ok
	result["strike_telegraphs"] = strike_telegraphs
	result["strike_resolved"] = strike_resolved
	result["strike_hits"] = strike_hits
	result["vulnerable_frames"] = vulnerable_frames
	result["phase_changes"] = phase_changes
	result["hull_before"] = hull_before
	result["hull_after"] = hull_after
	result["death_frame"] = death_frame
	result["playing"] = controller.state.is_playing()
	result["laser_alive"] = laser.alive
	result["cabin_alive"] = controller.ship.first_cabin() != null
	result["boss_phase"] = boss.phase_name()
	result["phase"] = controller.state.phase
	controller.set_input({})
	return result


func _test_full_boss_simulation() -> void:
	## Scénario sans raccourci : toutes les parties du boss restent en place et
	## enregistrées comme cibles. Le vaisseau part hors de la zone d'éveil,
	## entre par ses propres entrées, puis manoeuvre pendant que le laser
	## acquiert seul sa cible et que le boss complet riposte.
	_start("simulation du boss complet avec vaisseau mobile")
	var result := _simulate_full_boss(32, 420)
	_check("vaisseau de simulation équipé", bool(result.get("ready", false)),
		str(result.get("error", "")))
	if not bool(result.get("ready", false)):
		_end()
		return
	_check("boss complet conservé : parties, tourelles, œufs et blocs",
		int(result.get("parts_before", 0)) >= 20
			and int(result.get("parts_after", 0)) == int(result.get("parts_before", 0))
			and int(result.get("shooters_before", 0)) > 0
			and int(result.get("eggs_before", 0)) > 0
			and int(result.get("blocks_before", 0)) > 0,
		"parties=%d -> %d, tourelles=%d, œufs=%d, blocs=%d" % [
			int(result.get("parts_before", 0)), int(result.get("parts_after", 0)),
			int(result.get("shooters_before", 0)), int(result.get("eggs_before", 0)),
			int(result.get("blocks_before", 0))])
	_check("toutes les parties et le cœur restent enregistrés comme cibles",
		bool(result.get("targets_initial", false))
			and bool(result.get("targets_end", false)),
		"initial=%s, fin=%s" % [str(result.get("targets_initial", false)),
			str(result.get("targets_end", false))])
	_check("boss dormant et hors de portée au départ",
		bool(result.get("dormant_before", false))
			and float(result.get("start_gap", 0.0)) > 300.0,
		"dormant=%s, écart=%.1f" % [str(result.get("dormant_before", false)),
			float(result.get("start_gap", 0.0))])
	_check("activation naturelle par l'approche du vaisseau",
		int(result.get("activation_frame", -1)) > 0
			and bool(result.get("activation_inside", false))
			and int(result.get("activation_events", 0)) == 1
			and bool(result.get("activation_event_frame_ok", false))
			and int(result.get("boss_activated_events", 0)) == 1
			and float(result.get("approach_travel", 0.0)) > 60.0
			and int(result.get("pre_activation_acquisitions", -1)) == 0
			and int(result.get("pre_activation_shots", -1)) == 0,
		"frame=%d, zone=(%.1f×%.1f), événements=%d, activation=%d, approche=%.1f, acquisitions avant=%d, tirs avant=%d" % [
			int(result.get("activation_frame", -1)),
			float(result.get("activation_dx", 0.0)), float(result.get("activation_dy", 0.0)),
			int(result.get("activation_events", 0)), int(result.get("boss_activated_events", 0)),
			float(result.get("approach_travel", 0.0)),
			int(result.get("pre_activation_acquisitions", -1)),
			int(result.get("pre_activation_shots", -1))])
	_check("toutes les parties s'éveillent et le boss passe actif",
		str(result.get("boss_phase", "")) == "active"
			and int(result.get("active_parts_after", 0)) == int(result.get("parts_before", 0))
			and int(result.get("beams", 0)) > 0
			and int(result.get("beams", 0)) == int(result.get("beams_expected", -1)),
		"phase=%s, parties actives=%d/%d, faisceaux=%d attendus=%d" % [
			str(result.get("boss_phase", "")), int(result.get("active_parts_after", 0)),
			int(result.get("parts_before", 0)), int(result.get("beams", 0)),
			int(result.get("beams_expected", -1))])
	_check("ciblage naturel : la plus proche cible valide est acquise",
		int(result.get("first_target_frame", -1)) >= int(result.get("activation_frame", 0))
			and bool(result.get("first_target_is_part", false))
			and bool(result.get("first_target_targetable", false))
			and bool(result.get("first_target_registered", false))
			and int(result.get("first_target_candidates", 0)) >= 3
			and bool(result.get("first_target_expected", false))
			and int(result.get("acquisition_count", 0)) >= 1,
		"cible=%s, partie=%s, cible valide=%s, enregistrée=%s, candidates=%d, attendue=%s, frame=%d" % [
			str(result.get("first_target", "")), str(result.get("first_target_is_part", false)),
			str(result.get("first_target_targetable", false)),
			str(result.get("first_target_registered", false)),
			int(result.get("first_target_candidates", 0)),
			str(result.get("first_target_expected", false)),
			int(result.get("first_target_frame", -1))])
	_check("le laser blesse les parties du boss sans cible forcée",
		int(result.get("shots", 0)) > 0
			and int(result.get("shots_on_boss", 0)) == int(result.get("shots", 0))
			and bool(result.get("first_target_damaged", false))
			and int(result.get("damaged_parts", 0)) > 0
			and int(result.get("part_damage", 0)) > 0
			and int(result.get("heart_after", 0)) > 0,
		"tirs=%d, sur le boss=%d, cible blessée=%s, parties blessées=%d, dégâts=%d, cœur=%d/%d" % [
			int(result.get("shots", 0)), int(result.get("shots_on_boss", 0)),
			str(result.get("first_target_damaged", false)),
			int(result.get("damaged_parts", 0)), int(result.get("part_damage", 0)),
			int(result.get("heart_after", 0)), int(result.get("heart_before", 0))])
	_check("le boss complet attaque : tourelles, œufs et faisceaux",
		int(result.get("lair_shots", 0)) > 0
			and int(result.get("egg_spawns", 0)) > 0
			and int(result.get("beam_hits", 0)) > 0,
		"tourelles=%d, œufs=%d, faisceaux=%d" % [
			int(result.get("lair_shots", 0)), int(result.get("egg_spawns", 0)),
			int(result.get("beam_hits", 0))])
	_check("le boss complet télégraphie ses attaques de zone et s'expose",
		int(result.get("strike_telegraphs", 0)) >= 1
			and int(result.get("strike_resolved", 0)) >= 1
			and int(result.get("vulnerable_frames", 0)) > 0,
		"télégraphes=%d résolutions=%d vulnérable=%d" % [
			int(result.get("strike_telegraphs", 0)),
			int(result.get("strike_resolved", 0)),
			int(result.get("vulnerable_frames", 0))])
	_check("vaisseau mobile et jouable jusqu'à la fin",
		int(result.get("death_frame", 0)) < 0
			and bool(result.get("playing", false))
			and bool(result.get("laser_alive", false))
			and bool(result.get("cabin_alive", false))
			and float(result.get("fuel", 0.0)) > 0.0
			and int(result.get("hull_after", 0)) > 0
			and int(result.get("hull_after", 0)) < int(result.get("hull_before", 0))
			and float(result.get("travelled", 0.0)) > 150.0
			and float(result.get("max_away", 0.0)) > 60.0
			and float(result.get("tail_travel", 0.0)) > 3.0
			and int(result.get("tail_shots", 0)) > 0,
		"mort=%d, en jeu=%s, laser=%s, cabine=%s, carburant=%.1f, coque=%d/%d, trajet=%.1f, écart max=%.1f, fin=%.1f, tirs fin=%d" % [
			int(result.get("death_frame", -1)), str(result.get("playing", false)),
			str(result.get("laser_alive", false)), str(result.get("cabin_alive", false)),
			float(result.get("fuel", 0.0)), int(result.get("hull_after", 0)),
			int(result.get("hull_before", 0)), float(result.get("travelled", 0.0)),
			float(result.get("max_away", 0.0)), float(result.get("tail_travel", 0.0)),
			int(result.get("tail_shots", 0))])
	_end()


func _simulate_full_boss(level_x: int, frames: int) -> Dictionary:
	## Vaisseau de test plausible : trois cabines blindées, laser chargé,
	## grappin et réservoir. Aucun appel de débogage n'active le boss, ne retire
	## une partie ni ne remplace les cibles enregistrées par `EnemySystem`.
	var result := {"ready": false, "error": ""}
	var state := ShipState.new(catalog)
	var hull_ready := true
	for cell in [Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2)]:
		hull_ready = state.add_module(0, 6, "ship", cell) != null and hull_ready
	hull_ready = state.add_module(25, 1, "ship", Vector2i(4, 3)) != null and hull_ready
	hull_ready = state.add_module(5, 6, "ship", Vector2i(5, 3)) != null and hull_ready
	var laser_source := state.add_module(15, 6, "ship", Vector2i(4, 4))
	result["error"] = state.error
	if not hull_ready or laser_source == null:
		return result
	var controller := _controller(level_x, state)
	# Les vagues et les espions sont écartés pour isoler le boss ; le ciblage
	# des parties reste celui du jeu, sans toucher à `weapons.targets`.
	controller.enemies.waves.local_waves.clear()
	controller.enemies.waves.global_wave["trigger"] = 1000000000.0
	controller.enemies.spies.clear()
	var boss := controller.enemies.boss
	var heart := controller.objective
	var laser: GameShipModule = null
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module != null and module.type_id == 15:
			laser = module
	if laser == null or controller.ship.first_cabin() == null:
		result["error"] = "laser ou cabine absent"
		return result
	result["ready"] = true
	var parts_before := boss.parts.size()
	var shooters_before := 0
	var eggs_before := 0
	var blocks_before := 0
	for value in boss.parts:
		var part := value as BossPart
		if part == null:
			continue
		if part.role == "boss_shooter":
			shooters_before += 1
		elif part.role == "boss_egg":
			eggs_before += 1
		elif part.role == "boss_block":
			blocks_before += 1
	result["parts_before"] = parts_before
	result["shooters_before"] = shooters_before
	result["eggs_before"] = eggs_before
	result["blocks_before"] = blocks_before
	result["targets_initial"] = _targets_include_boss(
		controller.weapons.targets, boss, heart)
	result["dormant_before"] = not heart.activated \
		and boss.phase_name() == "dormant" and boss.active_part_count() == 0
	result["beams_expected"] = int(boss.plan.get("beamCount", 0))
	# Départ hors de la boîte d'éveil (500 × 300) : le vaisseau doit monter
	# lui-même dans la zone. L'emplacement est un simple cadrage de scénario.
	controller.debug_place_ship(heart.position + Vector2(0, 420))
	result["start_gap"] = absf(controller.ship.position.y - heart.position.y)
	var start_position := controller.ship.position
	var hull_before := 0
	for value in controller.ship.modules:
		var module_before := value as GameShipModule
		if module_before != null and module_before.alive:
			hull_before += module_before.hp
	var heart_before := heart.hp
	var last_position := start_position
	var travelled := 0.0
	var approach_travel := 0.0
	var tail_travel := 0.0
	var max_away := 0.0
	var shots := 0
	var shots_on_boss := 0
	var tail_shots := 0
	var activation_frame := -1
	var activation_time_frame := -1
	var active_frame := -1
	var death_frame := -1
	var vulnerable_frames := 0
	var pre_activation_acquisitions := 0
	var pre_activation_shots := 0
	var first_target_frame := -1
	var first_target: CombatTarget = null
	var first_target_name := ""
	var first_target_is_part := false
	var first_target_targetable := false
	var first_target_registered := false
	var first_target_candidates := 0
	var first_target_expected := false
	for frame in range(1500):
		var command := {}
		if not heart.activated:
			command["up"] = true
		else:
			if frame % 180 < 90:
				command["right"] = true
			else:
				command["left"] = true
			var dy := controller.ship.position.y - heart.position.y
			if dy > 190.0:
				command["up"] = true
			elif dy < 140.0:
				command["down"] = true
		controller.set_input(command)
		if not heart.activated:
			pre_activation_acquisitions = controller.weapons.acquisition_events
			pre_activation_shots = shots
		controller.step()
		var step_distance := controller.ship.position.distance_to(last_position)
		travelled += step_distance
		if activation_frame < 0:
			approach_travel += step_distance
		if active_frame >= 0 and frame >= active_frame + frames - 150:
			tail_travel += step_distance
		last_position = controller.ship.position
		max_away = maxf(max_away, controller.ship.position.distance_to(start_position))
		var step_shots := controller.weapons.shot_events.size()
		shots += step_shots
		if active_frame >= 0 and frame >= active_frame + frames - 150:
			tail_shots += step_shots
		if step_shots > 0 and laser.gun != null and laser.gun.target != null \
				and (boss.parts.has(laser.gun.target) or laser.gun.target == heart):
			shots_on_boss += step_shots
		if heart.activated and activation_frame < 0:
			activation_frame = frame
			activation_time_frame = controller.state.time_frames
			result["activation_dx"] = absf(controller.ship.position.x - heart.position.x)
			result["activation_dy"] = absf(controller.ship.position.y - heart.position.y)
			result["activation_inside"] = float(result["activation_dx"]) < 500.0 \
				and float(result["activation_dy"]) < 300.0
			result["pre_activation_acquisitions"] = pre_activation_acquisitions
			result["pre_activation_shots"] = pre_activation_shots
		if boss.phase_name() == "active" and active_frame < 0:
			active_frame = frame
		if laser.gun != null and laser.gun.target != null:
			var target_now := laser.gun.target as CombatTarget
			if first_target == null:
				first_target = target_now
				first_target_frame = frame
				first_target_name = str(target_now.id)
				first_target_is_part = boss.parts.has(target_now)
				first_target_targetable = target_now.is_targetable()
				first_target_registered = controller.weapons.targets.has(target_now)
				first_target_candidates = _count_laser_candidates(
					laser, controller.weapons.targets)
				first_target_expected = _expected_laser_target(
					laser, controller.weapons.targets) == target_now
		if boss.is_vulnerable():
			vulnerable_frames += 1
		if death_frame < 0 and not controller.state.is_playing():
			death_frame = frame
		if active_frame >= 0 and frame >= active_frame + frames:
			break
	controller.set_input({})
	var first_target_damaged := false
	if first_target is BossPart:
		var first_part := first_target as BossPart
		first_target_damaged = first_part.hp < first_part.max_hp
	var damaged_parts := 0
	var part_damage := 0
	for value in boss.parts:
		var part_after := value as BossPart
		if part_after != null and part_after.hp < part_after.max_hp:
			damaged_parts += 1
			part_damage += part_after.max_hp - part_after.hp
	var hull_after := 0
	for value in controller.ship.modules:
		var module_after := value as GameShipModule
		if module_after != null and module_after.alive:
			hull_after += module_after.hp
	var attack_counts := {}
	for value in boss.attack_events:
		if value is Dictionary:
			var event := value as Dictionary
			var event_type := str(event.get("type", ""))
			attack_counts[event_type] = int(attack_counts.get(event_type, 0)) + 1
	var activation_events := 0
	var activation_event_frame_ok := false
	for value in controller.objective_events:
		if value is Dictionary:
			var event := value as Dictionary
			if str(event.get("type", "")) == "activated":
				activation_events += 1
				if int(event.get("frame", -1)) == activation_time_frame:
					activation_event_frame_ok = true
	result["parts_after"] = boss.parts.size()
	result["active_parts_after"] = boss.active_part_count()
	result["targets_end"] = _targets_include_boss(
		controller.weapons.targets, boss, heart)
	result["activation_frame"] = activation_frame
	result["activation_events"] = activation_events
	result["activation_event_frame_ok"] = activation_event_frame_ok
	result["boss_activated_events"] = int(attack_counts.get("boss_activated", 0))
	result["boss_phase"] = boss.phase_name()
	result["beams"] = boss.beams.size()
	result["first_target_frame"] = first_target_frame
	result["first_target"] = first_target_name
	result["first_target_is_part"] = first_target_is_part
	result["first_target_targetable"] = first_target_targetable
	result["first_target_registered"] = first_target_registered
	result["first_target_candidates"] = first_target_candidates
	result["first_target_expected"] = first_target_expected
	result["acquisition_count"] = controller.weapons.acquisition_events
	result["shots"] = shots
	result["shots_on_boss"] = shots_on_boss
	result["first_target_damaged"] = first_target_damaged
	result["damaged_parts"] = damaged_parts
	result["part_damage"] = part_damage
	result["heart_before"] = heart_before
	result["heart_after"] = heart.hp
	result["lair_shots"] = int(attack_counts.get("lair_shot", 0))
	result["egg_spawns"] = int(attack_counts.get("egg_spawn", 0))
	result["beam_hits"] = int(attack_counts.get("beam_hit", 0))
	result["strike_telegraphs"] = int(attack_counts.get("boss_strike_telegraph", 0))
	result["strike_resolved"] = int(attack_counts.get("boss_strike_resolved", 0))
	result["vulnerable_frames"] = vulnerable_frames
	result["hull_before"] = hull_before
	result["hull_after"] = hull_after
	result["travelled"] = travelled
	result["approach_travel"] = approach_travel
	result["tail_travel"] = tail_travel
	result["max_away"] = max_away
	result["tail_shots"] = tail_shots
	result["death_frame"] = death_frame
	result["playing"] = controller.state.is_playing()
	result["laser_alive"] = laser.alive
	result["cabin_alive"] = controller.ship.first_cabin() != null
	result["fuel"] = controller.ship.current_fuel
	return result


func _targets_include_boss(targets: Array, boss: BossController,
		heart: ObjectiveTarget) -> bool:
	if not targets.has(heart):
		return false
	for value in boss.parts:
		if not targets.has(value):
			return false
	return true


func _expected_laser_target(laser: GameShipModule, targets: Array) -> CombatTarget:
	## Même règle que le laser chargé : priorité aux tireurs, sinon la cible
	## valide la plus proche dans la portée.
	var shooter: CombatTarget = null
	var shooter_distance := laser.weapon_range
	var other: CombatTarget = null
	var other_distance := laser.weapon_range
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		var distance := laser.position.distance_to(candidate.position) - candidate.bounds
		if candidate.is_shooter:
			if distance < shooter_distance:
				shooter_distance = distance
				shooter = candidate
		elif distance < other_distance:
			other_distance = distance
			other = candidate
	return shooter if shooter != null else other


func _count_laser_candidates(laser: GameShipModule, targets: Array) -> int:
	var count := 0
	for value in targets:
		var candidate := value as CombatTarget
		if candidate == null or not candidate.is_targetable():
			continue
		if laser.position.distance_to(candidate.position) - candidate.bounds \
				<= laser.weapon_range:
			count += 1
	return count


func _test_projectiles() -> void:
	_start("projectiles ennemis")
	var controller := _controller(0)
	var module_target := controller.enemies.module_targets[0] as ShipModuleTarget
	var hp_before := module_target.module.hp
	var projectile := controller.projectiles.spawn_enemy_projectile(
		module_target.position, 0.0, 2, 3, module_target)
	_check("projectile ennemi créé", projectile != null and projectile.is_enemy)
	if projectile == null:
		_end()
		return
	_check("type ennemi", projectile.kind == "enemy_bullet")
	_check("propriétaire ennemi", projectile.owner_type == -1)
	_check("cible module", projectile.target == module_target)
	var enemy_count := controller.projectiles.count_by_kind("enemy_bullet")
	_check("comptage projectiles ennemis", enemy_count >= 1)
	controller.projectiles.update(controller.weapons.targets,
		controller.enemies.shield_fields)
	_check("module endommagé par tir ennemi", module_target.module.hp < hp_before,
		"%d -> %d" % [hp_before, module_target.module.hp])
	_check("résumé inclut les tirs ennemis", int(controller.projectiles.summary().get("enemyShots", 0)) >= 1)
	# Un tir du joueur touche et détruit un alien, avec recul.
	var alien := controller.enemies.spawn_alien(db.get_profile("alien_small"),
		controller.enemies.config.settings_for("small"),
		controller.ship.position + Vector2(160, 0))
	alien.velocity = Vector2.ZERO
	var velocity_before := alien.velocity
	var bullet := controller.projectiles.spawn_test_bullet(
		alien.position, 0.0, 1, 0, alien)
	_check("balle joueur", bullet != null and not bullet.is_enemy)
	controller.projectiles.update(controller.weapons.targets,
		controller.enemies.shield_fields)
	_check("alien touché", alien.dead or alien.velocity != velocity_before)
	controller.enemies.post_projectiles(1)
	_check("score alien", controller.state.score >= 1)
	_check("champ de collision", alien.bounds == 15.0)
	_end()


func _test_lifecycle() -> void:
	_start("cycle de vie et performances")
	var controller := _controller(0)
	var created := 0
	for index in range(150):
		var alien := controller.enemies.spawn_alien(db.get_profile("alien_small"),
			controller.enemies.config.settings_for("small"),
			Vector2(index % 700, 500))
		if alien != null:
			created += 1
	_check("plafond de population", controller.enemies.enemies.size() <= 130,
		str(controller.enemies.enemies.size()))
	_check("créations comptées", created == controller.enemies.enemies.size())
	var projectiles_before := controller.projectiles.projectiles.size()
	for index in range(600):
		controller.projectiles.spawn_test_bullet(Vector2(10, 10), 0.0, 1, 0, null)
	_check("plafond projectiles", controller.projectiles.projectiles.size() <= 512,
		str(controller.projectiles.projectiles.size()))
	_check("pas de croissance illimitée", controller.projectiles.projectiles.size()
		>= projectiles_before)
	# Destruction totale : toutes les cibles doivent être retirées.
	for value in controller.enemies.enemies.duplicate():
		(value as EnemyAlien).take_damage(999)
	controller.enemies.post_projectiles(2)
	_check("ennemis nettoyés", controller.enemies.enemies.is_empty())
	_check("cibles nettoyées", controller.weapons.targets.size() == 1)
	var summary := controller.enemies.summary()
	_check("résumé sérialisable", summary.has("config") and summary.has("boss")
		and summary.has("waves"))
	_check("pas de nœud de scène par ennemi", controller.enemies.enemies is Array)
	_end()


func _test_levels_and_configs() -> void:
	_start("plusieurs niveaux et configurations")
	for level_x in [0, 2, 4, 30, 64, 127]:
		var controller := _controller(level_x)
		var ok := controller != null and controller.enemies != null
		_check("niveau %d intégré" % level_x, ok)
		if not ok:
			continue
		_check("niveau %d configuré" % level_x,
			controller.enemies.config.level_number == level_x)
		for _index in range(8):
			controller.step()
		_check("niveau %d jouable" % level_x, controller.state.is_playing()
			or controller.state.is_finished())
		_check("niveau %d caméra" % level_x, controller.camera.length() >= 0.0)
	var states := [
		ShipState.create_default(catalog),
		ShipState.create_demo(catalog),
		ShipState.create_catalog_demo(catalog),
	]
	var config_case := 0
	for source in states:
		var controller := _controller(4, source)
		_check("configuration vaisseau %d" % config_case,
			controller != null and controller.enemies != null)
		config_case += 1
	var c4 := _controller(4)
	_check("base niveau 4 construite", c4.enemies.boss.plan.get("interior", "") != "")
	_check("parties niveau 4", c4.enemies.boss.parts.size() >= 1,
		str(c4.enemies.boss.parts.size()))
	_check("ciblage du cœur enregistré", c4.weapons.targets.has(c4.objective))
	_end()


func _test_level_formulas() -> void:
	_start("formules AS3 des 128 niveaux")
	var levels := LevelManager.new()
	# Chemin sans textures : les formules restent, les apparences non.
	var light := EnemyLevelConfig.new()
	light.configure(levels.load_level(30), db, false)
	_check("plan sans apparences", light.appearances.is_empty())
	_check("sans apparences, attackPoint du profil",
		float(light.settings_for("small").get("attackPoint", -1)) == 15.0)
	var all_three := 0
	var indices_match := true
	for level_x in range(128):
		var data := levels.load_level(level_x)
		var config := EnemyLevelConfig.new()
		# Les formules ne regardent pas les textures : composer 128 × 3
		# apparences dominerait la suite sans rien vérifier de plus.
		if not config.configure(data, db, false):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		if config.level_number != level_x:
			indices_match = false
		var reference := _reference_presence(config.seed_value, level_x)
		_check("niveau %d présence AS3" % level_x,
			JSON.stringify(config.presence) == JSON.stringify(reference), str(config.presence))
		# Branche AS3 morte (voir EnemyLevelConfig.configure) : la puissance
		# reste 26 + 20 × niveau et aucune taille n'est doublée.
		_check("niveau %d puissance 26+20×niveau" % level_x,
			config.galaxy_power == 26 + level_x * 20, str(config.galaxy_power))
		if bool(config.presence["small"]) and bool(config.presence["middle"]) \
				and bool(config.presence["big"]):
			all_three += 1
		# `AlienSettings.multiply(2)` doublait PV et dégâts ; les dégâts varient
		# selon les modificateurs tirés par `init`, les PV suffisent donc ici.
		var base_hp := true
		var mismatch := ""
		for key in config.settings:
			var entry := config.settings[key] as Dictionary
			var size_value := int(entry.get("size", 1))
			if int(entry.get("hp", 0)) != _reference_hp(level_x, size_value):
				base_hp = false
				mismatch += "%s hp=%d/%d " % [key,
					int(entry.get("hp", 0)), _reference_hp(level_x, size_value)]
		_check("niveau %d PV de base" % level_x, base_hp, mismatch)
	# La division entière AS3 laisse les trois tailles sur 77 niveaux ; un
	# compteur flottant n'en laisse que 74.
	_check("77 niveaux avec les trois tailles", all_three == 77, str(all_three))
	# Les oracles ci-dessus prennent le numéro de boucle pour le numéro de
	# niveau : ce contrôle rend la correspondance explicite.
	_check("numéros de niveau alignés sur Data/levels.json", indices_match)
	var level_30 := EnemyLevelConfig.new()
	level_30.configure(levels.load_level(30), db, false)
	_check("niveau 30 : trois tailles présentes",
		bool(level_30.presence["small"]) and bool(level_30.presence["middle"])
		and bool(level_30.presence["big"]), str(level_30.presence))
	_end()


func _reference_presence(seed_value: int, level_number: int) -> Dictionary:
	var rng := AS3Random.new(seed_value)
	var presence := {"small": true, "middle": true, "big": true}
	if level_number >= 4:
		# Galaxy.generate : `_loc8_` est un int, donc count²/18 est tronqué.
		var count := int(rng.g() & 7)
		count = int(count * count / 18.0)
		while count > 0:
			var roll := rng.g() & 0x7F
			if roll < 42:
				presence["small"] = false
			elif roll < 84:
				presence["middle"] = false
			else:
				presence["big"] = false
			count -= 1
	elif level_number >= 2:
		presence["big"] = false
	else:
		presence["big"] = false
		presence["middle"] = false
	return presence


func _reference_hp(level_number: int, size_value: int) -> int:
	var multiplier := 1 + mini(int(level_number / 10.0), 3)
	return int(multiplier * maxf(1.0, float(size_value) / 2.0))


func _test_wave_side_order() -> void:
	_start("ordre des tirages de côté")
	var levels := LevelManager.new()
	for level_x in [4, 30, 45, 127]:
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		var rng := AS3Random.new(config.seed_value + 44)
		var count := int(2 + rng.rnd() * 2.0)
		_check("niveau %d nombre de vagues" % level_x, count == config.waves.size(),
			str(config.waves.size()))
		# Wave.init compose dans l'ordre des positions décroissantes, puis trie.
		var ordered := config.waves.duplicate()
		ordered.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
			return float(first.get("trigger", 0)) > float(second.get("trigger", 0)))
		for index in range(mini(count, ordered.size())):
			# Wave.init tire la position de la vague avant sa composition.
			rng.rnd()
			var wave := ordered[index] as Dictionary
			var reference := _reference_wave(int(wave.get("power", 0)), config.presence, rng)
			_check("niveau %d vague %d composition AS3" % [level_x, index + 1],
				JSON.stringify(_wave_counts(wave)) == JSON.stringify(_wave_counts(reference)))
			# Wave.as tire bigSide, puis smallSide, puis midSide.
			_check("niveau %d vague %d côtés AS3" % [level_x, index + 1],
				int(wave.get("bigSide", -1)) == int(reference["bigSide"])
				and int(wave.get("smallSide", -1)) == int(reference["smallSide"])
				and int(wave.get("middleSide", -1)) == int(reference["middleSide"]))
		var global_reference := _reference_wave(
			int(config.global_wave.get("power", 0)), config.presence, rng)
		_check("niveau %d côtés de la vague globale AS3" % level_x,
			int(config.global_wave.get("bigSide", -1)) == int(global_reference["bigSide"])
			and int(config.global_wave.get("smallSide", -1)) == int(global_reference["smallSide"])
			and int(config.global_wave.get("middleSide", -1)) == int(global_reference["middleSide"]))
	_end()


func _reference_wave(power: int, presence: Dictionary, rng: AS3Random) -> Dictionary:
	var remaining := maxi(0, power)
	var big := 0
	var middle := 0
	var small := 0
	if bool(presence["big"]):
		big = int(round(rng.rnd() * (float(remaining) / 16.0)))
		remaining -= big * 16
	if bool(presence["middle"]):
		middle = int(round(rng.rnd() * (float(remaining) / 4.0)))
		remaining -= middle * 4
	if bool(presence["small"]):
		small = int(round(rng.rnd() * float(remaining)))
		remaining -= small
	if bool(presence["small"]):
		small += int(ceil(float(remaining)))
	elif bool(presence["middle"]):
		middle += int(ceil(float(remaining) / 4.0))
	elif bool(presence["big"]):
		big += int(ceil(float(remaining) / 16.0))
	return {
		"big": big, "middle": middle, "small": small,
		"bigSide": rng.g(), "smallSide": rng.g(), "middleSide": rng.g(),
	}


func _wave_counts(wave: Dictionary) -> Dictionary:
	return {
		"big": int(wave.get("big", 0)),
		"middle": int(wave.get("middle", 0)),
		"small": int(wave.get("small", 0)),
	}


func _test_boss_reference() -> void:
	_start("base-boss comparée à AlienBaseGenerator")
	var levels := LevelManager.new()
	for level_x in [3, 17, 30, 45, 64, 127]:
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		var reference := _reference_boss(config.seed_value, level_x)
		var parts: Array = config.boss.get("parts", [])
		_check("niveau %d nombre de parties" % level_x,
			parts.size() == (reference["parts"] as Array).size(),
			"%d != %d" % [parts.size(), (reference["parts"] as Array).size()])
		var same := true
		for index in range(mini(parts.size(), (reference["parts"] as Array).size())):
			var actual := parts[index] as Dictionary
			var expected := (reference["parts"] as Array)[index] as Dictionary
			if str(actual.get("profile", "")) != str(expected.get("profile", "")) \
					or not _same_offsets(actual.get("offset", []), expected.get("offset", [])):
				same = false
		_check("niveau %d parties AS3" % level_x, same)
		_check("niveau %d côtés AS3" % level_x,
			_same_sides(config.boss.get("sideParts", []), reference["sideParts"]))
		_check("niveau %d blocs de base" % level_x,
			int(config.boss.get("baseBlocks", -1)) == int(reference["baseBlocks"]))
	_end()


func _same_offsets(a: Variant, b: Variant) -> bool:
	var left := a as Array
	var right := b as Array
	if left.size() != right.size():
		return false
	for index in range(left.size()):
		if absf(float(left[index]) - float(right[index])) > 0.001:
			return false
	return true


func _same_sides(a: Variant, b: Variant) -> bool:
	var left := a as Array
	var right := b as Array
	if left.size() != right.size():
		return false
	for index in range(left.size()):
		var first := left[index] as Dictionary
		var second := right[index] as Dictionary
		if str(first.get("side", "")) != str(second.get("side", "")) \
				or not _same_offsets(first.get("offset", []), second.get("offset", [])) \
				or absf(float(first.get("scaleX", 1)) - float(second.get("scaleX", 1))) > 0.001:
			return false
	return true


func _reference_boss(seed_value: int, level_number: int) -> Dictionary:
	var rng := AS3Random.new(seed_value)
	# generateBaseHere : `_loc10_` est un int, chaque ajout est tronqué.
	var count_parts := -1.0
	count_parts = float(int(count_parts + minf(float(level_number) / 2.0, 5.0)))
	count_parts = float(int(count_parts + minf(float(level_number) / 8.0, 5.0)))
	count_parts = float(int(count_parts + minf(float(level_number) / 16.0, 5.0)))
	count_parts = float(int(count_parts + minf(float(level_number) / 32.0, 5.0)))
	var rolls: Array = []
	var base_blocks := 0
	var remaining := int(count_parts)
	while remaining > 0:
		var roll := rng.g() & 0xFF
		if roll < 50:
			rolls.append("lair_egg")
		elif roll < 170:
			rolls.append("lair_shoot")
		else:
			base_blocks += 1
		remaining -= 1
	if level_number > 1:
		rolls.insert(rng.g() % (rolls.size() + 1), "lair_shoot")
	var queue: Array = []
	for index in range(rolls.size() - 1, -1, -1):
		queue.append(rolls[index])
	for _index in range(base_blocks):
		queue.append("lair_base")
	var parts: Array = []
	var sides: Array = []
	var cur_x := 1
	var cur_y := 0
	var latest_x := 0
	var latest_y := 0
	var eyes_defined := false
	for part_id in queue:
		parts.append({"profile": str(part_id), "offset": [cur_x * 60, cur_y * 55]})
		if cur_x != 0:
			parts.append({"profile": str(part_id), "offset": [-cur_x * 60, cur_y * 55]})
		if latest_y != cur_y:
			_reference_side(sides, latest_x, latest_y, rng, eyes_defined)
			eyes_defined = true
			latest_y = cur_y
		latest_x = cur_x
		cur_x += 1
		if cur_x > 2 + rng.g() % mini(6, 2 + int(level_number / 8.0)):
			cur_x = 0
			cur_y += 1
	_reference_side(sides, latest_x, latest_y, rng, eyes_defined)
	return {"parts": parts, "sideParts": sides, "baseBlocks": base_blocks}


func _reference_side(sides: Array, latest_x: int, latest_y: int,
		rng: AS3Random, eyes_defined: bool) -> void:
	# addSides() : eyeLX vaut NaN au premier appel, donc aucun rnd() consommé.
	if eyes_defined:
		rng.rnd()
	sides.append({"side": "left", "offset": [-latest_x * 60 - 45, latest_y * 55],
		"scaleX": 1})
	sides.append({"side": "right", "offset": [latest_x * 60 + 45, latest_y * 55],
		"scaleX": -1})


func _test_appearances() -> void:
	_start("apparences des aliens par niveau")
	var levels := LevelManager.new()
	var fixed_textures := {"small": 33, "middle": 36, "big": 38}
	var first_images := {}
	for level_x in [4, 30, 45, 127]:
		var config := EnemyLevelConfig.new()
		if not config.configure(levels.load_level(level_x), db):
			_check("niveau %d configuré" % level_x, false, config.error)
			continue
		var expected_eyes := _reference_eyes_seed(config.seed_value)
		for key in ["small", "middle", "big"]:
			var appearance: Dictionary = config.appearance_for(key)
			if not bool(config.presence.get(key, false)):
				_check("niveau %d %s sans apparence" % [level_x, key], appearance.is_empty())
				continue
			var texture := appearance.get("texture", null) as Texture2D
			_check("niveau %d %s texture générée" % [level_x, key], texture != null)
			if texture == null:
				continue
			_check("niveau %d %s frame des yeux AS3" % [level_x, key],
				int(appearance.get("eyesSeed", -1)) == expected_eyes)
			var settings := config.settings_for(key)
			_check("niveau %d %s attackPoint de l'apparence" % [level_x, key],
				float(settings.get("attackPoint", -1))
				== float(appearance.get("attackPoint", -2)))
			var image := texture.get_image()
			var fixed := HangarAssets.texture(int(fixed_textures[key]), 0)
			_check("niveau %d %s corps régénéré" % [level_x, key],
				image != null and fixed != null
				and image.get_data() != fixed.get_image().get_data())
			var signature := image.get_data() if image != null else PackedByteArray()
			if first_images.has(key):
				_check("niveau %d %s apparence propre au niveau" % [level_x, key],
					first_images[key] != signature)
			else:
				first_images[key] = signature
	var data := levels.load_level(30)
	var a := EnemyLevelConfig.new()
	var b := EnemyLevelConfig.new()
	EnemyLevelConfig.clear_appearance_cache()
	a.configure(data, db)
	EnemyLevelConfig.clear_appearance_cache()
	b.configure(data, db)
	var image_a := (a.appearance_for("small").get("texture", null) as Texture2D)
	var image_b := (b.appearance_for("small").get("texture", null) as Texture2D)
	_check("même seed = même apparence", image_a != null and image_b != null
		and image_a.get_image().get_data() == image_b.get_image().get_data())
	# Cache d'apparences : un second niveau identique réutilise la texture
	# composée (même objet) et réaligne attackPoint dans les réglages.
	EnemyLevelConfig.clear_appearance_cache()
	var cached := EnemyLevelConfig.new()
	cached.configure(data, db)
	var cached_texture := cached.appearance_for("small").get("texture", null) as Texture2D
	var cached_attack := float(cached.appearance_for("small").get("attackPoint", 0.0))
	var cached_arms := (cached.appearance_for("big").get("arms", []) as Array).size()
	var hit := EnemyLevelConfig.new()
	hit.configure(data, db)
	_check("cache : apparence réutilisée",
		cached_texture != null
		and hit.appearance_for("small").get("texture", null) == cached_texture
		and float(hit.settings_for("small").get("attackPoint", -1.0)) == cached_attack)
	# Les dictionnaires rendus à l'appelant sont des copies : les modifier ne
	# doit pas contaminer l'entrée mémorisée.
	hit.appearance_for("small")["attackPoint"] = -999.0
	(hit.appearance_for("big")["arms"] as Array).clear()
	var isolated := EnemyLevelConfig.new()
	isolated.configure(data, db)
	var isolated_appearance: Dictionary = isolated.appearance_for("small")
	_check("cache : copie isolée",
		float(isolated_appearance.get("attackPoint", 0.0)) == cached_attack
		and (isolated.appearance_for("big").get("arms", []) as Array).size() == cached_arms
		and isolated_appearance.get("texture", null) == cached_texture)
	# Cache borné : la première entrée est évincée au-delà de la limite.
	EnemyLevelConfig.clear_appearance_cache()
	var oldest := EnemyLevelConfig.new()
	oldest.configure(levels.load_level(4), db)
	var oldest_seed := oldest.seed_value
	var last_seed := 0
	for level_x in [30, 45, 127, 6, 7, 8]:
		var extra := EnemyLevelConfig.new()
		extra.configure(levels.load_level(level_x), db)
		last_seed = extra.seed_value
	var kept_seeds: Array = []
	for key_value in EnemyLevelConfig._appearance_cache.keys():
		kept_seeds.append(int(str(key_value).split(":")[0]))
	_check("cache : borne FIFO",
		EnemyLevelConfig._appearance_cache.size() == EnemyLevelConfig.APPEARANCE_CACHE_LIMIT
		and not kept_seeds.has(oldest_seed) and kept_seeds.has(last_seed))
	EnemyLevelConfig.clear_appearance_cache()
	_end()


func _reference_eyes_seed(seed_value: int) -> int:
	# recreateTextures : 6 rnd() (matrice de fond), 1 g() (tileset),
	# 6 rnd() (aliensColor), 1 g() (handFrame du cou), puis _loc10_.
	var rng := AS3Random.new(seed_value + EnemyLevelConfig.TEXTURE_SEED_OFFSET)
	for _index in range(6):
		rng.rnd()
	rng.g()
	for _index in range(6):
		rng.rnd()
	rng.g()
	return rng.g()


func _test_assets() -> void:
	_start("ressources graphiques ennemies")
	for animation_id in [33, 36, 38, 40, 42, 82, 83, 117, 118, 121, 122,
			123, 124, 125, 126, 127, 176, 177, 183, 184, 186, 187, 188]:
		var texture := HangarAssets.texture(animation_id, 0)
		_check("texture %d" % animation_id, texture != null)
	var alien := db.get_profile("alien_big")
	for part in alien.get("parts", []):
		_check("main animation %d" % int(part), HangarAssets.texture(int(part), 0) != null)
	for animation_id in [121, 122, 123]:
		var profile := db.get_profile("lair_egg" if animation_id == 121
			else ("lair_shoot" if animation_id == 122 else "lair_base"))
		_check("animation partie %d" % animation_id,
			HangarAssets.texture(int(profile.get("texture", 0)), 1) != null)
	_check("police de bannière", HangarAssets.font() != null)
	_end()


func _test_determinism() -> void:
	_start("déterminisme et répétabilité")
	var a := _controller(30)
	var b := _controller(30)
	_check("mêmes vagues", a.enemies.config.waves == b.enemies.config.waves)
	_check("même boss", a.enemies.config.boss == b.enemies.config.boss)
	_check("même caméra initiale", a.camera.is_equal_approx(b.camera))
	_check("même nombre de parties", a.enemies.boss.parts.size() == b.enemies.boss.parts.size())
	var alien_a := a.enemies.spawn_alien(db.get_profile("alien_small"),
		a.enemies.config.settings_for("small"), Vector2(100, a.camera.y + 100))
	var alien_b := b.enemies.spawn_alien(db.get_profile("alien_small"),
		b.enemies.config.settings_for("small"), Vector2(100, b.camera.y + 100))
	_check("mêmes paramètres alien", alien_a != null and alien_b != null
		and alien_a.hp == alien_b.hp and alien_a.speed == alien_b.speed
		and alien_a.attack_speed == alien_b.attack_speed
		and alien_a.delay == alien_b.delay)
	_check("seed fixe", a.enemies.config.seed_value == b.enemies.config.seed_value)
	_end()


func _simulation_runtime_matches(report: Dictionary, level_x: int,
		controller: GameController) -> bool:
	## Compare la ligne de simulation aux objets runtime réels (config, ennemis,
	## espions, parties du boss et cœur) pour un niveau donné.
	var rows: Array = report.get("levels", [])
	if level_x < 0 or level_x >= rows.size():
		return false
	var row: Dictionary = rows[level_x]
	if int(row.get("level", -1)) != level_x:
		return false
	var config: EnemyLevelConfig = controller.enemies.config
	if config.level_number != level_x \
			or config.level_y != int(row.get("y", 0)):
		return false
	var scales: Dictionary = row.get("balanceScales", {})
	if absf(float(scales.get("enemyHp", -1.0)) - config.enemy_hp_scale) > 0.001 \
			or absf(float(scales.get("enemyDamage", -1.0)) - config.enemy_damage_scale) > 0.001 \
			or absf(float(scales.get("bossHp", -1.0)) - config.boss_hp_scale) > 0.001:
		return false
	var units: Array = row.get("enemyUnits", [])
	if units.is_empty():
		return false
	var current_total := 0.0
	var base_total := 0.0
	for value in units:
		if not (value is Dictionary):
			return false
		var unit := value as Dictionary
		var size_key := str(unit.get("size", ""))
		var role := str(unit.get("role", "plain"))
		var count := int(unit.get("count", 0))
		if count <= 0 or not ["small", "middle", "big"].has(size_key) \
				or not ["plain", "fast", "tank", "ranged", "support"].has(role):
			return false
		var settings := config.settings_for(size_key).duplicate(true)
		var profile_id := "alien_" + (size_key if role == "plain" else role)
		var profile := db.get_profile(profile_id)
		if profile.is_empty():
			return false
		var runtime := EnemyAlien.new()
		runtime.setup_alien(profile, settings, Vector2.ZERO, AS3Random.new(1), 0,
			config.enemy_hp_scale, config.enemy_damage_scale)
		var neutral := EnemyAlien.new()
		neutral.setup_alien(profile, settings, Vector2.ZERO, AS3Random.new(1), 0,
			1.0, 1.0)
		if runtime.max_hp != int(unit.get("hp", -1)) \
				or runtime.damage != int(unit.get("damage", -1)) \
				or runtime.delay != int(unit.get("delay", -1)):
			return false
		current_total += float(count * runtime.max_hp)
		base_total += float(count * neutral.max_hp)
	var spies: Array = controller.enemies.spies
	if spies.size() != int(row.get("setupSpies", -1)):
		return false
	var spy_base_hp := 5 + int(float(config.level_number) / 2.0)
	var spy_total := 0.0
	for value in spies:
		var spy := value as EnemySpy
		if spy == null or spy.max_hp != spy_base_hp or spy.hp != spy_base_hp:
			return false
		spy_total += float(spy.max_hp)
	if absf(current_total + spy_total - float(row.get("enemyHp", -1.0))) > 0.001 \
			or absf(base_total + spy_total - float(row.get("baseEnemyHp", -1.0))) > 0.001:
		return false
	var boss: BossController = controller.enemies.boss
	if boss == null or boss.heart == null:
		return false
	var part_base: Array = row.get("bossPartHpBase", [])
	if boss.parts.size() != part_base.size() \
			or boss.parts.size() != int(row.get("bossParts", -1)):
		return false
	var runtime_part_total := 0.0
	var base_part_total := 0.0
	for index in range(boss.parts.size()):
		var part := boss.parts[index] as BossPart
		var base_hp := int(part_base[index])
		var expected_hp := base_hp
		if absf(float(config.boss_hp_scale) - 1.0) > 0.001:
			expected_hp = maxi(1, int(ceil(float(base_hp) * float(config.boss_hp_scale))))
		if part == null or part.max_hp != expected_hp or part.hp != expected_hp:
			return false
		runtime_part_total += float(part.max_hp)
		base_part_total += float(base_hp)
	if absf(runtime_part_total - float(row.get("bossPartsHpScaled", -1.0))) > 0.001 \
			or absf(base_part_total - float(row.get("bossPartsHp", -1.0))) > 0.001:
		return false
	if boss.heart.max_hp != int(row.get("heartHp", -1)) or boss.heart.max_hp != 25:
		return false
	return absf(runtime_part_total + float(boss.heart.max_hp) \
		- float(row.get("bossHp", -1.0))) <= 0.001


func _test_balance_scales() -> void:
	_start("échelles d'équilibrage")
	var simulation_report: Dictionary = load("res://scripts/audit/balance_simulation.gd").new().run()
	var simulation_levels: Array = simulation_report.get("levels", [])
	var sampled := [0, 7, 16, 17, 52, 61, 120, 126, 127]
	var levels := LevelManager.new()
	var bad := 0
	for level_x in sampled:
		var level_y := MapModel.level_center_y(level_x)
		var data := levels.load_level(level_x, level_y)
		var config := EnemyLevelConfig.new()
		if not config.configure(data, db):
			bad += 1
			continue
		var override: Dictionary = data.get("balanceOverride", {})
		var hp := float(override.get("enemyHpScale", 1.0))
		var dmg := float(override.get("enemyDamageScale", 1.0))
		var boss := float(override.get("bossHpScale", 1.0))
		if absf(config.enemy_hp_scale - hp) > 0.001 \
				or absf(config.enemy_damage_scale - dmg) > 0.001 \
				or absf(config.boss_hp_scale - boss) > 0.001:
			bad += 1
		var summary := config.summary()
		var scales: Dictionary = summary.get("balanceScales", {})
		if absf(float(scales.get("enemyHp", 0.0)) - hp) > 0.001 \
				or absf(float(scales.get("enemyDamage", 0.0)) - dmg) > 0.001 \
				or absf(float(scales.get("bossHp", 0.0)) - boss) > 0.001:
			bad += 1
		if level_x >= simulation_levels.size():
			bad += 1
		else:
			var sim_row: Dictionary = simulation_levels[level_x]
			var sim_scales: Dictionary = sim_row.get("balanceScales", {})
			if int(sim_row.get("level", -1)) != level_x \
					or absf(float(sim_scales.get("enemyHp", 0.0)) - hp) > 0.001 \
					or absf(float(sim_scales.get("enemyDamage", 0.0)) - dmg) > 0.001 \
					or absf(float(sim_scales.get("bossHp", 0.0)) - boss) > 0.001:
				bad += 1
	_check("configs : échelles des overrides (9 niveaux témoins)",
		bad == 0 and bool(simulation_report.get("ok", false))
		and simulation_levels.size() == 128, str(bad))
	var data0 := levels.load_level(0, 0)
	var free_config := EnemyLevelConfig.new()
	_check("config sans override = 1.0", free_config.configure(data0, db)
		and is_equal_approx(free_config.enemy_hp_scale, 1.0)
		and is_equal_approx(free_config.enemy_damage_scale, 1.0)
		and is_equal_approx(free_config.boss_hp_scale, 1.0))
	var clamped_data := data0.duplicate(true)
	clamped_data["balanceOverride"] = {
		"enemyHpScale": 9.0, "enemyDamageScale": 0.01,
		"bossHpScale": 5.0,
	}
	var clamped := EnemyLevelConfig.new()
	_check("échelles bornées [0.25 ; 4.0]", clamped.configure(clamped_data, db)
		and is_equal_approx(clamped.enemy_hp_scale, 4.0)
		and is_equal_approx(clamped.enemy_damage_scale, 0.25)
		and is_equal_approx(clamped.boss_hp_scale, 4.0),
		"%.2f / %.2f / %.2f" % [clamped.enemy_hp_scale,
			clamped.enemy_damage_scale, clamped.boss_hp_scale])
	var data17 := levels.load_level(16, 0)
	var farm := EnemyLevelConfig.new()
	_check("Faille : échelles remises à 1.0", farm.configure_farm(data17, db, 123)
		and is_equal_approx(farm.enemy_hp_scale, 1.0)
		and is_equal_approx(farm.enemy_damage_scale, 1.0)
		and is_equal_approx(farm.boss_hp_scale, 1.0))
	var c17 := _controller(16, null, MapModel.level_center_y(16))
	_check("contrôleur 17 : config 0.30 et simulation exacte",
		is_equal_approx(c17.enemies.config.enemy_hp_scale, 0.30)
		and is_equal_approx(c17.enemies.config.enemy_damage_scale, 0.30)
		and is_equal_approx(c17.enemies.config.boss_hp_scale, 0.30)
		and _simulation_runtime_matches(simulation_report, 16, c17))
	var settings17 := c17.enemies.config.settings_for("big").duplicate(true)
	var base_hp17 := int(settings17.get("hp", 1))
	var base_dmg17 := int(settings17.get("damage", 1))
	var alien17 := c17.enemies.spawn_alien(db.get_profile("alien_big"),
		settings17, c17.ship.position + Vector2(120, 0))
	_check("alien niveau 17 : PV et dégâts x0.30",
		alien17 != null
		and alien17.hp == maxi(1, int(ceil(float(base_hp17) * 0.30)))
		and alien17.max_hp == alien17.hp
		and alien17.damage == maxi(1, int(ceil(float(base_dmg17) * 0.30))),
		"PV %d/%d dégâts %d/%d" % [
			alien17.hp if alien17 != null else -1, base_hp17,
			alien17.damage if alien17 != null else -1, base_dmg17])
	# Arrondi runtime : un petit ennemi garde au moins 1 PV et 1 dégât.
	var small17_settings := c17.enemies.config.settings_for("small").duplicate(true)
	var small17 := c17.enemies.spawn_alien(db.get_profile("alien_small"),
		small17_settings, c17.ship.position + Vector2(-120, 0))
	_check("alien niveau 17 : petit ennemi arrondi ceil()",
		small17 != null
		and small17.hp == maxi(1, int(ceil(float(int(small17_settings.get("hp", 1))) * 0.30)))
		and small17.damage == maxi(1, int(ceil(float(int(small17_settings.get("damage", 1))) * 0.30))),
		"PV %d dégâts %d" % [small17.hp if small17 != null else -1,
			small17.damage if small17 != null else -1])
	var from_boss17 := c17.enemies._spawn_small_from_boss(
		c17.ship.position + Vector2(0, 100), 0.0)
	_check("spawn depuis le boss : échelles appliquées",
		from_boss17 != null
		and from_boss17.hp == maxi(1, int(ceil(float(int(small17_settings.get("hp", 1))) * 0.30)))
		and from_boss17.damage == maxi(1, int(ceil(float(int(small17_settings.get("damage", 1))) * 0.30))))
	var c127 := _controller(126, null, MapModel.level_center_y(126))
	var settings127 := c127.enemies.config.settings_for("middle").duplicate(true)
	var base_hp127 := int(settings127.get("hp", 1))
	var base_dmg127 := int(settings127.get("damage", 1))
	var scale_hp127 := c127.enemies.config.enemy_hp_scale
	var scale_dmg127 := c127.enemies.config.enemy_damage_scale
	var scale_boss127 := c127.enemies.config.boss_hp_scale
	var alien127 := c127.enemies.spawn_alien(db.get_profile("alien_middle"),
		settings127, c127.ship.position + Vector2(120, 0))
	_check("alien niveau 127 : override facile (1.15 / 3.047 / 1.15)",
		alien127 != null
		and is_equal_approx(scale_hp127, 1.15)
		and is_equal_approx(scale_dmg127, 3.047)
		and is_equal_approx(scale_boss127, 1.15)
		and alien127.hp == maxi(1, int(ceil(float(base_hp127) * scale_hp127)))
		and alien127.damage == maxi(1, int(ceil(float(base_dmg127) * scale_dmg127))),
		"échelles %s/%s/%s PV %d/%d dégâts %d/%d" % [
			str(scale_hp127), str(scale_dmg127), str(scale_boss127),
			alien127.hp if alien127 != null else -1, base_hp127,
			alien127.damage if alien127 != null else -1, base_dmg127])
	var tank_profile := db.get_profile("alien_tank")
	var tank_settings := {
		"size": 1, "hp": 20, "damage": 10, "wavePower": 0.1,
		"waveFrequ": 0.1, "speed": 0.2, "attackSpeed": 0.4, "range": 50,
		"delay": 180, "isShoot": false, "isCamicadze": false, "attackPoint": 15.0,
	}
	var unscaled := EnemyAlien.new()
	unscaled.setup_alien(tank_profile, tank_settings, Vector2.ZERO,
		AS3Random.new(7), 0, 1.0, 1.0)
	var scaled := EnemyAlien.new()
	scaled.setup_alien(tank_profile, tank_settings, Vector2.ZERO,
		AS3Random.new(7), 0, 0.5, 0.5)
	var expected_hp := maxi(1, int(ceil(float(maxi(1, int(ceil(20.0 * 0.5))))
		* EnemyAlien.TANK_HP_SCALE)))
	var expected_damage := 5 + maxi(1, int(ceil(5.0 * 0.35)))
	_check("rôle résistant : échelle appliquée avant le rôle",
		scaled.hp == expected_hp and scaled.damage == expected_damage
		and unscaled.hp == maxi(1, int(ceil(20.0 * EnemyAlien.TANK_HP_SCALE)))
		and unscaled.damage == 10 + maxi(1, int(ceil(10.0 * 0.35))),
		"PV %d/%d dégâts %d/%d" % [scaled.hp, expected_hp,
			scaled.damage, expected_damage])
	var boss17_plan: Array = c17.enemies.boss.plan.get("parts", [])
	var boss17_ok := not boss17_plan.is_empty() \
		and c17.enemies.boss.parts.size() == boss17_plan.size()
	if boss17_ok:
		for index in range(boss17_plan.size()):
			var entry: Dictionary = boss17_plan[index]
			var part := c17.enemies.boss.parts[index] as BossPart
			var expected := maxi(1, int(ceil(float(int(entry.get("hp", 1))) * 0.30)))
			if part == null or part.max_hp != expected or part.hp != expected:
				boss17_ok = false
				break
	_check("parties du boss niveau 17 : PV x0.30", boss17_ok)
	var boss127_plan: Array = c127.enemies.boss.plan.get("parts", [])
	var boss127_ok := not boss127_plan.is_empty() \
		and c127.enemies.boss.parts.size() == boss127_plan.size()
	if boss127_ok:
		for index in range(boss127_plan.size()):
			var entry: Dictionary = boss127_plan[index]
			var part := c127.enemies.boss.parts[index] as BossPart
			var expected := maxi(1, int(ceil(float(int(entry.get("hp", 1))) * scale_boss127)))
			if part == null or part.max_hp != expected or part.hp != expected:
				boss127_ok = false
				break
	_check("parties du boss niveau 127 : override facile et simulation exacte",
		boss127_ok and _simulation_runtime_matches(simulation_report, 126, c127))
	var c3 := _controller(2, null, MapModel.level_center_y(2))
	var boss3_plan: Array = c3.enemies.boss.plan.get("parts", [])
	var boss3_ok := not boss3_plan.is_empty() \
		and c3.enemies.boss.parts.size() == boss3_plan.size()
	if boss3_ok:
		for index in range(boss3_plan.size()):
			var entry: Dictionary = boss3_plan[index]
			var part := c3.enemies.boss.parts[index] as BossPart
			if part == null or part.max_hp != int(entry.get("hp", 0)):
				boss3_ok = false
				break
	_check("parties du boss niveau 3 : PV d'origine et simulation exacte",
		boss3_ok and _simulation_runtime_matches(simulation_report, 2, c3))
	_end()
