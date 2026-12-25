extends "res://scripts/game/game_screen_core.gd"
## Calque intermédiaire de `GameScreen` : pause, fin de partie, récompenses,
## Faille et retour au hangar. Il ne dépend que du socle.

func _refresh_pause_text() -> void:
	if _pause_title != null:
		var title := _t("UI_PAUSE_TITLE")
		_pause_title.text = title if not title.is_empty() else "PAUSE"
	if _pause_resume != null:
		var resume := _t("UI_PAUSE_RESUME")
		_pause_resume.text = resume if not resume.is_empty() else "CONTINUE"
	if _pause_quit != null:
		if _farm_mode:
			var quit_farm := _t("UI_PAUSE_QUIT_FARM")
			_pause_quit.text = quit_farm if not quit_farm.is_empty() else "QUIT (50% LOOT)"
		else:
			var back := _t("UI_BACK")
			_pause_quit.text = back if not back.is_empty() else "BACK"
	if _pause_touch_section != null:
		_pause_touch_section.text = _t("UI_PAUSE_SECTION_TOUCH")
	if _pause_touch_buttons.is_empty():
		return
	var settings := _current_touch_settings()
	var mode := str(settings.get("touchMode", "float"))
	var handed := bool(settings.get("leftHanded", false))
	var anchor := int(settings.get("anchorSlot", 0))
	var mode_key := "UI_PAUSE_STICK_FLOAT"
	if mode == "fixed":
		mode_key = "UI_PAUSE_STICK_FIXED"
	elif mode == "dynamic":
		mode_key = "UI_PAUSE_STICK_DYNAMIC"
	_set_pause_button_text("mode", _t(mode_key))
	_set_pause_button_text("handed", _t("UI_PAUSE_HAND_LEFT" if handed
		else "UI_PAUSE_HAND_RIGHT"))
	_set_pause_button_text("anchor", _t("UI_PAUSE_ANCHOR_MIDDLE" if anchor == 1
		else "UI_PAUSE_ANCHOR_BOTTOM"))
	_set_pause_button_text("scale", _t("UI_PAUSE_SIZE") % int(round(
		float(settings.get("scale", 1.0)) * 100.0)))
	_set_pause_button_text("opacity", _t("UI_PAUSE_OPACITY") % int(round(
		float(settings.get("opacity", 1.0)) * 100.0)))
	_set_pause_button_text("sensitivity", _t("UI_PAUSE_SENS") % int(round(
		float(settings.get("sensitivity", 1.0)) * 100.0)))
	var quality := str(settings.get("effectsQuality", "high"))
	var quality_key := "UI_PAUSE_FX_FULL"
	if quality == "low":
		quality_key = "UI_PAUSE_FX_REDUCED"
	elif quality == "medium":
		quality_key = "UI_PAUSE_FX_MEDIUM"
	_set_pause_button_text("effects", _t(quality_key))
	_set_pause_button_text("fps", _t("UI_PAUSE_FPS_30"
		if int(settings.get("fpsCap", 60)) == 30 else "UI_PAUSE_FPS_60"))
	_set_pause_button_text("haptics", _t("UI_PAUSE_HAPTICS_ON"
		if bool(settings.get("haptics", true)) else "UI_PAUSE_HAPTICS_OFF"))


func _activate_pause_setting(setting: String) -> void:
	## Applique un réglage tactile immédiatement : le contrôleur et le profil
	## sont mis à jour ensemble, puis la sauvegarde est écrite pour que le
	## choix survive à la fermeture de l'application.
	var settings := ShipState.cycled_touch_settings(_current_touch_settings(), setting)
	if _profile != null:
		_profile.apply_touch_settings(settings)
		_save_profile()
	if controller != null:
		controller.apply_touch_settings(settings)
	if not _render_mode:
		_apply_fps_cap(int(settings.get("fpsCap", 60)))
	_refresh_pause_text()
	_refresh_joystick_layer()
	if not _render_mode:
		Audio.play_sfx(2)
	if setting == "haptics":
		# Confirmation courte au moment où l'option vient d'être activée.
		HAPTICS.pulse(bool(settings.get("haptics", true)), "light")


func _handle_keyboard_state() -> void:
	var escape_now := Input.is_key_pressed(KEY_ESCAPE)
	if escape_now and not _escape_down:
		_escape_down = true
		_handle_escape()
		return
	if not escape_now:
		_escape_down = false


func _handle_escape() -> void:
	if _leaving:
		return
	if _paused:
		_set_paused(false)
	elif _farm_mode and controller != null and controller.farm_can_extract():
		## En Faille, Échap/retour suit le même garde-fou que la flèche :
		## premier appui = confirmation, second appui = extraction.
		_toggle_farm_extract()
	else:
		Audio.play_sfx(2)
		_return_to_hangar()


func _toggle_farm_extract() -> void:
	if _farm_confirm_frames <= 0:
		_farm_confirm_frames = 150
		_farm_confirm_elapsed = 0.0
		if ui != null:
			ui.set_farm_confirm(true)
		Audio.play_sfx(2)
		return
	_farm_confirm_frames = 0
	_farm_confirm_elapsed = 0.0
	if ui != null:
		ui.set_farm_confirm(false)
	Audio.play_sfx(2)
	controller.farm_extract()


func handle_pause_touch(viewport_position: Vector2) -> bool:
	## Toucher sur Reprendre / Quitter / réglages : rectangles réels des
	## boutons natifs, testés dans l'événement brut (pas de souris émulée).
	if _pause_resume != null and _pause_resume.is_visible_in_tree() \
			and _pause_resume.get_global_rect().has_point(viewport_position):
		_set_paused(false)
		return true
	if _pause_quit != null and _pause_quit.is_visible_in_tree() \
			and _pause_quit.get_global_rect().has_point(viewport_position):
		Audio.play_sfx(2)
		_return_to_hangar()
		return true
	for setting in PAUSE_TOUCH_SETTINGS:
		var button := _pause_touch_buttons.get(setting) as Button
		if button != null and button.is_visible_in_tree() \
				and button.get_global_rect().has_point(viewport_position):
			_activate_pause_setting(str(setting))
			return true
	return false


func _confirm_pause_focus() -> void:
	var target := _pause_focused_button()
	if target == _pause_quit:
		Audio.play_sfx(2)
		_return_to_hangar()
	else:
		_set_paused(false)


func _handle_pause_joy_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_B:
			_set_paused(false)
			return true
		JOY_BUTTON_A:
			_confirm_pause_focus()
			return true
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT:
			_toggle_pause_focus()
			return true
		_:
			return false


func _handle_navigation_motion(motion: InputEventJoypadMotion) -> bool:
	if motion.axis == JOY_AXIS_LEFT_X:
		_nav_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_nav_stick_axes.y = motion.axis_value
	else:
		return false
	if controller == null or not controller.state.is_finished():
		return false
	var direction := _consume_nav_stick_direction()
	if direction != Vector2i.ZERO:
		_move_end_focus(direction)
	return true


func _move_end_focus(direction: Vector2i) -> bool:
	if controller == null or not controller.state.is_finished():
		return false
	if not _farm_mode and controller.state.phase == GameState.Phase.WON:
		# Parcours clavier/manette : cartes sélectionnables puis bouton de
		# confirmation (jamais une carte indisponible).
		var keys: Array = []
		for index in _selectable_reward_indices():
			keys.append("reward:%d" % int(index))
		keys.append("confirm")
		var step := 0
		if direction.x < 0 or direction.y < 0:
			step = -1
		elif direction.x > 0 or direction.y > 0:
			step = 1
		if step != 0:
			var current_key := _end_focus_key()
			var position := keys.find(current_key)
			if position < 0:
				position = 0
			else:
				position = posmod(position + step, keys.size())
			var next_key := str(keys[position])
			if next_key == "confirm":
				_confirm_focused = true
			else:
				_confirm_focused = false
				_reward_focus = int(next_key.trim_prefix("reward:"))
				_reward_selected = _reward_focus
				if ui != null:
					ui.set_reward_selection(_reward_focus)
			Audio.play_sfx(3)
	_sync_end_focus_visual()
	return true


func _confirm_reward_selection() -> void:
	## Seul chemin d'engagement depuis l'interface : un appui sur le bouton
	## de confirmation (ou A/Entrée sur celui-ci).
	if controller == null or _farm_mode or controller.state.phase != GameState.Phase.WON:
		return
	if _claim_in_progress or _outcome_claimed:
		return
	var selectable := _selectable_reward_indices()
	if selectable.is_empty():
		# Aucune carte sélectionnable : continuer crédite la récompense.
		_claim_reward(-1)
		return
	if not selectable.has(_reward_selected):
		_sync_reward_selection_default()
	if not selectable.has(_reward_selected):
		if ui != null:
			ui.set_reward_error(_t("UI_WIN_REWARD_REQUIRED"))
		return
	_claim_reward(_reward_selected)


func _confirm_end_focus() -> void:
	if controller == null or not controller.state.is_finished():
		return
	_sync_end_focus_visual()
	if _farm_mode:
		Audio.play_sfx(2)
		_return_to_hangar()
		return
	if controller.state.phase == GameState.Phase.WON:
		var selectable := _selectable_reward_indices()
		if selectable.is_empty() or _confirm_focused:
			_confirm_reward_selection()
			return
		# Premier appui sur une carte : la sélectionner puis déplacer le focus
		# sur le bouton de confirmation ; le second appui confirme.
		var index := _ensure_reward_focus()
		if _is_reward_selectable(index):
			_select_reward(index)
			_confirm_focused = true
			Audio.play_sfx(3)
			_sync_end_focus_visual()
		return
	Audio.play_sfx(2)
	_return_to_hangar()


func _update_ui_hover(stage_position: Vector2) -> void:
	var key := ""
	if controller == null:
		return
	if controller.state.is_finished():
		if _farm_mode:
			if _win_ok_rect().has_point(stage_position):
				key = "end"
		else:
			if controller.state.phase == GameState.Phase.WON:
				var count := _reward_options.size()
				for index in range(mini(2, count)):
					if _reward_card_rect(index, count).has_point(stage_position):
						if _is_reward_selectable(index):
							key = "reward:%d" % index
						break
				if key.is_empty() and _win_ok_rect().has_point(stage_position):
					key = "confirm"
			elif _win_ok_rect().has_point(stage_position):
				key = "end"
	elif _pause_rect().has_point(stage_position) and controller.state.is_playing():
		key = "pause"
	elif _farm_mode and controller.farm_can_extract() \
			and _back_rect().has_point(stage_position):
		key = "farm_extract"
	elif _back_rect().has_point(stage_position):
		key = "back"
	if key == _ui_hover:
		return
	_ui_hover = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _consume_audio() -> void:
	if _render_mode or controller == null:
		return
	# Un seul passage par pas de jeu : après la fin, `time_frames` reste figé
	# et les files du dernier pas ne doivent pas être rejouées à chaque frame.
	var frame := controller.state.time_frames
	if frame == _audio_frame:
		return
	_audio_frame = frame
	# AlienHeart.init : l'intro de boss ne démarre qu'à l'activation réelle
	# de la base (started == 2), pas dès la simple détection du cœur.
	if controller.enemies.boss.phase == 2 and not _boss_music_started:
		_boss_music_started = true
		Audio.play_music(AudioCatalog.boss_intro(controller.state.level_number),
			AudioCatalog.BOSS_LOOP_ID, 1.0, true)
	for cue in controller.audio_events:
		_play_cue(cue)
		if int((cue as Dictionary).get("id", 0)) == 25 and controller.ship.current_fuel <= 0.0:
			ui.show_fuel_alert()
	for cue in controller.enemies.audio_events:
		_play_cue(cue)
	for pickup in controller.environment.pickup_events:
		var kind := str((pickup as Dictionary).get("kind", ""))
		Audio.play_sfx(14 if kind == "res_C" else 17)
	for event in controller.objective_events:
		if str((event as Dictionary).get("type", "")) == "destroyed":
			haptic_feedback("strong")
	for shot in controller.weapons.shot_events:
		var entry := shot as Dictionary
		var type_id := int(entry.get("type", 0))
		var damage := int(entry.get("damage", 1))
		var ids := AudioCatalog.weapon_sound_ids(type_id)
		Audio.play_sfx_variant(ids, AudioCatalog.weapon_volume(type_id, damage))
	for hit in controller.projectiles.hits:
		var info := hit as Dictionary
		if str(info.get("kind", "")) == "rocket":
			Audio.play_sfx_variant([43, 44], minf(0.7,
				0.3 + float(info.get("damage", 1)) / 10.0))


func advance_frames(count: int) -> void:
	if controller == null:
		return
	for _index in range(count):
		controller.step()
		_consume_audio()
	_sync_effects_position()
	view.queue_redraw()
	ui.queue_redraw()


func _on_phase_changed(phase: int) -> void:
	queue_redraw()
	if phase == GameState.Phase.WON:
		haptic_feedback("strong")
	elif phase == GameState.Phase.LOST:
		haptic_feedback("medium")
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		_reward_focus = 0
		_confirm_focused = false
		if phase == GameState.Phase.WON:
			_reward_selected = -1
	if not _render_mode:
		if phase == GameState.Phase.WON:
			_start_victory_presentation()
		elif phase == GameState.Phase.LOST:
			Audio.stop_music()
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		if _paused:
			_set_paused(false)
		_cancel_pointer()
		controller.set_input({})
		if not _render_mode:
			_grab_initial_focus.call_deferred()
	if _farm_mode:
		if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
			_finish_farm(phase == GameState.Phase.WON, _farm_abandoning)
		return
	if phase == GameState.Phase.WON and _profile != null:
		if _profile.give_achievement("KILL3BOSS"):
			Audio.play_sfx(1)
		_completed_final = controller.state.level_x >= ProgressRules.FINAL_LEVEL
		_apply_game_metadata()
		var first_clear := _profile.complete_level(controller.state.level_x,
			controller.state.level_y)
		var grabber_unlocked := ProgressRules.auto_unlock_grabber(_profile, first_clear)
		_reward_options = ProgressRules.award_choices(
			_profile, controller.state.level_number, controller.state.seed, 2)
		# Sauvegarder le butin et les choix avec la victoire avant toute sélection.
		# Le solde d'avant mission est mémorisé pour la ventilation exacte des
		# récompenses (butin crédité par `_apply_loot`, récompense plus tard).
		var crystals_before := int(_profile.crystals)
		_apply_loot()
		var loot_crystals := maxi(0, int(_profile.crystals) - crystals_before)
		_finalize_battle_report(true)
		var performance_bonus := int(controller.state.battle_report.get("bonus", 0))
		var boss_bonus := maxi(0, controller.state.boss_reward_bonus)
		var total_reward := maxi(0, controller.state.reward_crystals)
		_profile.pending_reward = {
			"levelX": controller.state.level_x,
			"levelY": controller.state.level_y,
			"crystals": total_reward,
			"baseCrystals": maxi(0, total_reward - performance_bonus - boss_bonus),
			"performanceBonus": performance_bonus,
			"bossBonus": boss_bonus,
			"bossStages": maxi(0, controller.state.boss_stage_reached),
			"crystalsBefore": crystals_before,
			"lootCrystals": loot_crystals,
			"modulesAlive": controller.ship.alive_modules().size(),
			"modulesTotal": controller.ship.modules.size(),
			"report": controller.state.battle_report.duplicate(true),
			"options": _reward_options.duplicate(true),
			"grabber": grabber_unlocked,
			"returnRoute": _return_route,
			"stored": controller.environment.resources_stored,
		}
		ui.set_reward_options(_reward_options)
		ui.set_reward_error("")
		_sync_reward_selection_default()
		_victory_saved = _save_profile()
		if not _victory_saved:
			ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
	elif phase == GameState.Phase.LOST and _profile != null:
		_finalize_battle_report(false)
		_save_profile()


func _finish_farm(extracted: bool, abandoned: bool = false) -> void:
	## Banque unique de la Faille. Une extraction garde 100 % du butin ; une
	## destruction n'en garde que la moitié. Le bonus de risque, lui, n'est
	## versé qu'à l'extraction : destruction et abandon le perdent en entier.
	## Aucun appel à `complete_level`, à `award_choices` ou à un trophée de
	## campagne n'est fait ici.
	if _farm_finished or _profile == null or controller == null:
		return
	_farm_finished = true
	_apply_game_metadata()
	var farm := controller.enemies.farm if controller.enemies != null else null
	if farm != null:
		farm.finished = true
	var items: Array = []
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive:
			continue
		for kind in module.loaded_items:
			items.append(str(kind))
		module.loaded_items.clear()
	if extracted:
		# Une extraction réussie récupère aussi les derniers cristaux tombés
		# au sol, comme la victoire d'une planète. Une destruction, elle, les
		# perd : c'est le coût du risque.
		items.append_array(controller.environment.claim_remaining_items())
	var wave_value := farm.wave if farm != null else 0
	var combo_value := farm.max_combo if farm != null else 0
	var bonus := int(farm.pending_crystals) if farm != null else 0
	var risk_bonus := int(farm.risk_bonus) if farm != null else 0
	var risk_bonus_lost := int(farm.risk_bonus_lost) if farm != null else 0
	var base_crystals := items.count("res_C") + bonus
	var salvage := FARM_RUN.EXTRACTION_SALVAGE if extracted else FARM_RUN.LOSS_SALVAGE
	base_crystals = maxi(0,
		int(floor(float(base_crystals) * float(salvage) / 100.0)))
	# Le bonus de risque passe APRÈS la décote : il vaut 100 % à l'extraction
	# et 0 % après une destruction ou un abandon.
	var secured_risk := risk_bonus if extracted else 0
	var crystals := base_crystals + secured_risk
	var kept_items := items if extracted else _halve_items(items)
	_profile.credit_crystals(crystals, "farm", {"wave": wave_value})
	_profile.apply_collected_resources(kept_items)
	_profile.farm_runs += 1
	_profile.farm_best_wave = maxi(_profile.farm_best_wave, wave_value)
	_profile.farm_best_combo = maxi(_profile.farm_best_combo, combo_value)
	_profile.farm_total_crystals += crystals
	var daily_result: Dictionary = {}
	if _daily_mode:
		daily_result = _profile.record_daily_attempt(_daily_date, wave_value,
			combo_value, extracted)
	controller.environment.crystals_collected = 0
	controller.environment.resources_stored = 0
	controller.environment.resources.clear()
	_loot_applied = true
	_metadata_applied = true
	_farm_result = {
		"extracted": extracted,
		"abandoned": abandoned,
		"wave": wave_value,
		"maxCombo": combo_value,
		"crystals": crystals,
		"salvage": salvage,
		"items": kept_items.size(),
		"pendingCrystals": bonus,
		"riskBonus": risk_bonus,
		"riskBonusLost": 0 if extracted else risk_bonus_lost,
		"riskBonusSecured": secured_risk,
	}
	if _daily_mode:
		_farm_result["daily"] = daily_result.duplicate(true)
		_farm_result["dailyDate"] = _daily_date
		_farm_result["dailyReward"] = int(daily_result.get("reward", 0))
	var saved := _save_profile()
	if not saved:
		_farm_result["saveFailed"] = true
	controller.farm_result = _farm_result.duplicate(true)
	ui.queue_redraw()


func _restore_pending_reward() -> void:
	var pending := _profile.pending_reward
	_return_route = str(pending["returnRoute"])
	_completed_final = int(pending["levelX"]) >= ProgressRules.FINAL_LEVEL
	_reward_options = (pending["options"] as Array).duplicate(true)
	controller.state.phase = GameState.Phase.WON
	controller.state.reason = "objective_destroyed"
	controller.state.objective_destroyed = true
	controller.state.reward_crystals = int(pending["crystals"])
	var saved_report: Variant = pending.get("report", {})
	controller.state.battle_report = BATTLE_REPORT.from_saved(
		saved_report if typeof(saved_report) == TYPE_DICTIONARY else {},
		controller.state, _profile, true)
	var restored_report: Dictionary = controller.state.battle_report
	controller.state.boss_reward_bonus = maxi(0, int(pending.get("bossBonus",
		restored_report.get("bossBonus", 0))))
	controller.state.boss_reward_base = maxi(0, int(restored_report.get("bossBase", 0)))
	controller.state.boss_stage_bonus = maxi(0, int(restored_report.get("bossStageBonus", 0)))
	controller.state.boss_stage_reached = maxi(0, int(pending.get("bossStages",
		restored_report.get("bossStages", 0))))
	_battle_recorded = true
	# Le panneau doit retrouver le total de la victoire, même si l'environnement
	# vient d'être régénéré et a remis son compteur à zéro.
	controller.environment.resources_stored = maxi(0, int(pending.get("stored", 0)))
	_loot_applied = true
	_metadata_applied = true
	_victory_saved = true
	ui.set_reward_options(_reward_options)
	_reward_focus = 0
	_confirm_focused = false
	_reward_selected = -1
	_sync_reward_selection_default()
	if ui != null:
		ui.set_reward_error("")
	# La reprise d'un choix en attente passe directement en phase WON, sans
	# transition : il faut rejouer la musique de victoire et le panneau.
	_start_victory_presentation()


func _claim_reward(index: int) -> void:
	## Engage réellement la récompense (déblocage gratuit ou continuation sans
	## achat). Bloqué par `_claim_in_progress` : deux appuis rapides ne peuvent
	## pas créditer deux fois ni débloquer deux modules.
	if _claim_in_progress or _outcome_claimed or controller == null \
			or _profile == null or _profile.pending_reward.is_empty():
		return
	var valid_choice := index >= 0 and index < _reward_options.size()
	var skip_allowed := index == -1 and _selectable_reward_indices().is_empty()
	if not (valid_choice or skip_allowed):
		return
	# Une carte déjà possédée ou absente du catalogue ne peut jamais être
	# créditée, même par un appel direct ou un ancien chemin d'interface.
	if valid_choice and not _is_reward_selectable(index):
		return
	_claim_in_progress = true
	if not _victory_saved:
		_victory_saved = _save_profile()
		if not _victory_saved:
			_claim_in_progress = false
			ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
			return
	Audio.play_sfx(2)
	var before := _profile.to_dict()
	if index >= 0:
		var chosen: Dictionary = _reward_options[index]
		var granted := _profile.grant_award(int(chosen.get("type", -1)),
			int(chosen.get("level", 1)))
		if not bool(granted.get("ok", false)):
			_claim_in_progress = false
			ui.set_reward_error(_t("UI_WIN_REWARD_FAILED") % _reward_error_reason(granted))
			return
	var campaign_level := int(_profile.pending_reward.get("levelX", 0)) + 1
	_profile.credit_crystals(int(_profile.pending_reward["crystals"]), "reward",
		{"level": campaign_level})
	_profile.pending_reward.clear()
	if not _save_profile():
		if not _profile.from_dict(before):
			push_error("[Game] restauration de la récompense impossible : %s" % _profile.error)
		_claim_in_progress = false
		ui.set_reward_error(_t("UI_WIN_SAVE_FAILED"))
		return
	_outcome_claimed = true
	_leave_game()


func handle_back() -> bool:
	if _render_mode or controller == null:
		return false
	if _paused:
		_set_paused(false)
		return true
	if _farm_mode and controller.farm_can_extract():
		## Retour Android : même confirmation en deux appuis que la flèche
		## et Échap, pour ne pas perdre 50 % du butin sur un appui unique.
		_toggle_farm_extract()
		return true
	_return_to_hangar()
	return true


func handle_app_pause() -> void:
	# La partie en cours reste en mémoire lors d'une simple mise en pause ;
	# le profil est sauvegardé pour ne pas perdre la progression déjà acquise
	# si Android tue le processus en arrière-plan. Le pointeur est coupé et le
	# menu de pause est affiché au retour dans l'application.
	_cancel_pointer()
	if controller != null and controller.state.phase == GameState.Phase.PLAYING:
		# `_set_paused` sauvegarde aussi ; ne pas écrire deux fois.
		_set_paused(true)
	elif not _render_mode:
		_save_profile()


func _set_paused(value: bool) -> void:
	if _paused == value or _pause_layer == null:
		return
	if value and (controller == null or controller.state.phase != GameState.Phase.PLAYING):
		return
	_paused = value
	_pause_layer.visible = value
	# Le monde et le HUD sont figés pendant la pause : inutile de les
	# redessiner à chaque image derrière le panneau. La reprise relance le
	# traitement et redessine immédiatement l'état courant.
	if view != null:
		view.set_process(not value)
		if not value:
			view.queue_redraw()
	if ui != null:
		ui.set_process(not value)
		if not value:
			ui.queue_redraw()
	if effects_node != null:
		effects_node.set_process(not value)
		if not value:
			effects_node.queue_redraw()
	if value and not _render_mode:
		# Une pause manuelle doit protéger la progression comme la pause
		# Android : un kill pendant que le menu est ouvert ne doit pas perdre
		# les cristaux, les modules ou le butin encore au sol.
		if controller != null:
			controller.environment.persist_level_resources()
		_save_profile()
	_cancel_pointer()
	if controller != null:
		controller.set_input({})
		controller.set_pointer(Vector2.ZERO, false)
	_accumulator = 0.0
	_pause_stick_axes = Vector2.ZERO
	_pause_stick_direction = Vector2i.ZERO
	if value:
		_refresh_pause_text()
		if _pause_resume != null and _pause_resume.is_inside_tree():
			_pause_resume.grab_focus()
	elif is_inside_tree():
		grab_focus()


func _return_to_hangar() -> void:
	if controller == null:
		return
	if _farm_mode:
		if not _farm_finished:
			var farm := controller.enemies.farm if controller.enemies != null else null
			if farm != null and farm.phase == "prep":
				# Avant le départ, quitter ne risque aucun butin : retour direct
				# au portail, sans panneau de fin ni run compté.
				if _paused:
					_set_paused(false)
				_leave_game()
				return
			# Quitter en cours de partie est un abandon : on termine le run et on
			# laisse le panneau de fin s'afficher. Le joueur ne retourne au
			# portail qu'après avoir vu son butin conservé.
			_farm_abandoning = true
			if controller.state.is_playing():
				controller.state.lose("farm_abandoned")
			_finish_farm(false, true)
			if _paused:
				_set_paused(false)
			return
		if _paused:
			_set_paused(false)
		_apply_game_metadata()
		_apply_loot()
		_save_profile()
		_leave_game()
		return
	if _paused:
		_set_paused(false)
	if controller.state.phase == GameState.Phase.WON and not _outcome_claimed:
		# Continuer sans acheter n'est permis que s'il n'y a aucune carte
		# sélectionnable (aucune option ou toutes déjà possédées/indisponibles).
		if _selectable_reward_indices().is_empty():
			_confirm_reward_selection()
		else:
			ui.set_reward_error(_t("UI_WIN_REWARD_REQUIRED"))
		return
	_apply_game_metadata()
	_apply_loot()
	if not _render_mode and _profile != null and controller.state.phase != GameState.Phase.WON:
		controller.environment.persist_level_resources()
	_save_profile()
	_leave_game()
