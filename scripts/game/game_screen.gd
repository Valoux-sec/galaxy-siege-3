class_name GameScreen
extends Control
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
## Écran de jeu interactif, route `game`.
##
## La scène de référence est `level1` (820 x 480) ; elle est cadrée par
## `StageLayout` : toute la largeur de la fenêtre est utilisée, avec un
## étirement horizontal d'au plus 8 % sur les formats proches du 16:9 et des
## proportions conservées sur les formats plus éloignés. Les commandes sont :
##   - clavier : flèches ou ZQSD/WASD ;
##   - souris : maintenir le bouton, direction par rapport au vaisseau ;
##   - tactile : même règle, ou joystick en bas à gauche.
## Aucun de ces chemins ne déplace directement le vaisseau : tous alimentent
## les mêmes entrées de poussée que Ship.as.

const SAVE_PATH := ShipState.PROFILE_PATH
const FIXED_STEP := 1.0 / 60.0
const MAX_CATCHUP := 6

var controller: GameController = null
var view: GameView = null
var ui: GameUI = null
var effects_node: Effects = null
var _stage: Control = null
var _background: ColorRect = null
var _render_mode := false
var _configured := false
var _accumulator := 0.0
var _escape_down := false
var _mouse_position := Vector2.ZERO
var _save_path := SAVE_PATH
var _profile: ShipState = null
var _reward_options: Array = []
var _outcome_claimed := false
var _loot_applied := false
var _metadata_applied := false
var _leaving := false
var _ui_hover := ""
var _boss_music_started := false
var _completed_final := false
var _victory_saved := false
## Route mémorisée avec la récompense en attente (galaxy-siege sauvegarde
## `returnRoute`) : elle est relue au rechargement mais la fin de partie
## revient toujours au hangar.
var _return_route := "hangar"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	set_process(true)


func _build() -> void:
	_background = ColorRect.new()
	_background.color = Color("05070c")
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage.clip_contents = true
	add_child(_stage)

	var frame := ColorRect.new()
	frame.color = Color("101724")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(-2, -2)
	frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	_stage.add_child(frame)

	view = GameView.new()
	view.position = Vector2.ZERO
	view.size = Vector2(App.STAGE_SIZE)
	_stage.add_child(view)

	ui = GameUI.new()
	ui.position = Vector2.ZERO
	ui.size = Vector2(App.STAGE_SIZE)
	_stage.add_child(ui)
	
	# Effects system (Coin.spawn, LosedDetail, Scream)
	effects_node = Effects.new()
	_stage.add_child(effects_node)


func _layout_stage() -> void:
	if _stage == null:
		return
	STAGE_LAYOUT.apply(_stage, size)


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	# Quelle que soit l'origine du lancement (carte ou hangar), la fin de partie
	# ramène au hangar ; seule la dernière planète ouvre la winroom.
	if params.has("savePath"):
		_save_path = str(params["savePath"])
	_return_route = str(params.get("returnRoute", "hangar"))
	var level_x := int(params.get("level", 0))
	var level_y := int(params.get("levelY", 0))
	if params.has("controller") and params["controller"] is GameController:
		controller = params["controller"]
	else:
		var catalog := ModuleCatalog.new()
		var state: ShipState
		if params.has("state") and params["state"] is ShipState:
			state = params["state"]
		elif bool(params.get("demo", false)):
			state = ShipState.create_demo(catalog)
		else:
			state = ShipState.new(catalog)
			if not state.load_from_file(_save_path):
				state = ShipState.create_default(catalog)
			if state.modules.is_empty():
				state = ShipState.create_default(catalog)
		if not state.pending_reward.is_empty():
			level_x = int(state.pending_reward["levelX"])
			level_y = int(state.pending_reward["levelY"])
		elif not params.has("level"):
			level_x = state.current_level.x
			level_y = state.current_level.y
		controller = GameController.new()
		if not controller.setup(state, level_x, level_y, state.pending_reward.is_empty()):
			push_error("[Game] chargement impossible : %s" % controller.level.error)
			return
	_profile = controller.ship.source_state
	if _profile != null:
		# GameplayScene.currentLevelX/Y : le niveau lancé devient le point
		# courant, y compris lorsqu'on rejoue une étoile accessible.
		_profile.current_level = Vector2i(level_x, level_y)
		if not _render_mode and _profile.pending_reward.is_empty():
			# Hangar.launch incrémente triesCounter avant de sauvegarder.
			_profile.mark_try()
			_save_profile()
	# GameplayScene.onShow : la scène de niveau choisit sa musique selon
	# `getCurrentLevelNum() % 3` (9/8, 61/60 ou 58/8).
	Audio.enter_level(controller.state.level_number)
	view.set_controller(controller)
	ui.set_controller(controller)
	# Connect Effects node to controller
	controller.effects = effects_node
	controller.enemies.effects = effects_node
	controller.phase_changed.connect(_on_phase_changed)
	if _profile != null and not _profile.pending_reward.is_empty():
		_restore_pending_reward()
	_accumulator = 0.0
	queue_redraw()


func _exit_tree() -> void:
	if not _render_mode:
		Audio.stop_music()
	if controller != null:
		# GameController.cleanup() déconnecte `state.phase_changed` mais pas
		# `controller.phase_changed` : couper la connexion inverse ici sinon
		# le contrôleur garde une référence vers un écran en voie de destruction.
		var phase_cb := Callable(self, "_on_phase_changed")
		if controller.phase_changed.is_connected(phase_cb):
			controller.phase_changed.disconnect(phase_cb)
		controller.cleanup()
		controller = null
	if effects_node != null:
		effects_node.clear()
		effects_node = null


func _process(delta: float) -> void:
	if controller == null or _render_mode:
		return
	_handle_keyboard_state()
	var keyboard := {
		"up": Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z),
		"down": Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S),
		"left": Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q),
		"right": Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D),
	}
	controller.set_input(keyboard)
	_accumulator += delta
	var steps := 0
	while _accumulator >= FIXED_STEP and steps < MAX_CATCHUP:
		controller.step()
		_consume_audio()
		_accumulator -= FIXED_STEP
		steps += 1
	if steps == MAX_CATCHUP:
		_accumulator = 0.0


func _handle_keyboard_state() -> void:
	var escape_now := Input.is_key_pressed(KEY_ESCAPE)
	if escape_now and not _escape_down:
		_escape_down = true
		Audio.play_sfx(2)
		_return_to_hangar()
		return
	if not escape_now:
		_escape_down = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_mouse_position = motion.position
		var stage_position := _to_stage(motion.position)
		ui.mouse_position = stage_position
		_update_ui_hover(stage_position)
		accept_event()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_pointer(_to_stage(mouse.position))
		else:
			_end_pointer(_to_stage(mouse.position))
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_pointer(_to_stage(touch.position))
		else:
			_end_pointer(_to_stage(touch.position))
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		controller.set_pointer(_to_stage(drag.position), true)
		accept_event()


func _begin_pointer(stage_position: Vector2) -> void:
	if controller == null:
		return
	if controller.state.is_finished():
		if controller.state.phase == GameState.Phase.WON:
			# LevelCongrats reward buttons (left/right)
			if _reward_options.size() > 0:
				var btn_left_rect := Rect2(GameUI.WIN_REWARD_BTN_LEFT - GameUI.WIN_REWARD_BTN_RECT_SIZE / 2.0, GameUI.WIN_REWARD_BTN_RECT_SIZE)
				if btn_left_rect.has_point(stage_position):
					_claim_reward(0)
					return
			if _reward_options.size() > 1:
				var btn_right_rect := Rect2(GameUI.WIN_REWARD_BTN_RIGHT - GameUI.WIN_REWARD_BTN_RECT_SIZE / 2.0, GameUI.WIN_REWARD_BTN_RECT_SIZE)
				if btn_right_rect.has_point(stage_position):
					_claim_reward(1)
					return
			if _reward_options.is_empty():
				if GameUI.WIN_OK_RECT.has_point(stage_position):
					_claim_reward(-1)
					return
		if GameUI.WIN_OK_RECT.has_point(stage_position):
			Audio.play_sfx(2)
			_return_to_hangar()
		return
	if GameUI.BACK_RECT.has_point(stage_position):
		Audio.play_sfx(2)
		_return_to_hangar()
		return
	# Module.addBtn : les boutons 55/56/57 sont des MButton posés au centre du
	# module. Le clic les active et ne devient pas un ordre de déplacement ;
	# le son est mis en file et joué au pas suivant.
	var pressed := controller.pressed_module_button(
		stage_position + controller.camera)
	if pressed != null:
		controller.activate_module_button(pressed.id)
		return
	controller.set_pointer(stage_position, true)


func _end_pointer(stage_position: Vector2) -> void:
	if controller == null:
		return
	controller.set_pointer(stage_position, false)


func _to_stage(global_position: Vector2) -> Vector2:
	if _stage == null or _stage.scale.x <= 0.0 or _stage.scale.y <= 0.0:
		return global_position
	var local := global_position - _stage.position
	return Vector2(local.x / _stage.scale.x, local.y / _stage.scale.y)


func _update_ui_hover(stage_position: Vector2) -> void:
	var key := ""
	if controller == null:
		return
	if controller.state.is_finished():
		if controller.state.phase == GameState.Phase.WON:
			if _reward_options.size() > 0:
				var btn_left_rect := Rect2(GameUI.WIN_REWARD_BTN_LEFT - GameUI.WIN_REWARD_BTN_RECT_SIZE / 2.0, GameUI.WIN_REWARD_BTN_RECT_SIZE)
				if btn_left_rect.has_point(stage_position):
					key = "reward:0"
			if _reward_options.size() > 1:
				var btn_right_rect := Rect2(GameUI.WIN_REWARD_BTN_RIGHT - GameUI.WIN_REWARD_BTN_RECT_SIZE / 2.0, GameUI.WIN_REWARD_BTN_RECT_SIZE)
				if btn_right_rect.has_point(stage_position):
					key = "reward:1"
			if _reward_options.is_empty() and GameUI.WIN_OK_RECT.has_point(stage_position):
				key = "end"
		elif GameUI.WIN_OK_RECT.has_point(stage_position):
			key = "end"
	elif GameUI.BACK_RECT.has_point(stage_position):
		key = "back"
	if key == _ui_hover:
		return
	_ui_hover = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _consume_audio() -> void:
	if _render_mode or controller == null:
		return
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
	for shot in controller.weapons.shot_events:
		var entry := shot as Dictionary
		var type_id := int(entry.get("type", 0))
		var damage := int(entry.get("damage", 1))
		var ids := AudioCatalog.weapon_sound_ids(type_id)
		Audio.play_sfx_variant(ids, AudioCatalog.weapon_volume(type_id, damage))
		if type_id != 30:
			var module := controller.ship.module_by_id(str(entry.get("module", "")))
			if module != null and module.gun != null:
				controller.projectiles.effects.append(GameEffect.create_muzzle(
					module.gun.flash_position(), float(entry.get("angle", 0.0)),
					damage, int(entry.get("bulletType", 0))))
	for hit in controller.projectiles.hits:
		var info := hit as Dictionary
		if str(info.get("kind", "")) == "rocket":
			Audio.play_sfx_variant([43, 44], minf(0.7,
				0.3 + float(info.get("damage", 1)) / 10.0))


func _play_cue(cue: Variant) -> void:
	if typeof(cue) != TYPE_DICTIONARY:
		return
	var entry := cue as Dictionary
	var id := int(entry.get("id", 0))
	var volume := float(entry.get("volume", 1.0))
	var delay := float(entry.get("delay", 0.0))
	if delay > 0.0:
		Audio.schedule_sfx(id, delay, volume)
	else:
		Audio.play_sfx(id, volume)


func advance_frames(count: int) -> void:
	if controller == null:
		return
	for _index in range(count):
		controller.step()
		_consume_audio()
	view.queue_redraw()
	ui.queue_redraw()


func _on_phase_changed(phase: int) -> void:
	queue_redraw()
	if not _render_mode:
		if phase == GameState.Phase.WON:
			# GameplayScene.playWinMusic : Mus_win ne boucle pas.
			Audio.play_music(AudioCatalog.WIN_MUSIC_ID, 0, 1.0, true)
			# Reset win panel animation time for new victory
			if ui != null:
				ui.reset_win_time()
		elif phase == GameState.Phase.LOST:
			Audio.stop_music()
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		controller.set_input({})
		controller.set_pointer(Vector2.ZERO, false)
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
		_apply_loot()
		_profile.pending_reward = {
			"levelX": controller.state.level_x,
			"levelY": controller.state.level_y,
			"crystals": controller.state.reward_crystals,
			"options": _reward_options.duplicate(true),
			"grabber": grabber_unlocked,
			"returnRoute": _return_route,
			"stored": controller.environment.resources_stored,
		}
		ui.set_reward_options(_reward_options)
		_victory_saved = _save_profile()
		if not _victory_saved:
			ui.set_reward_error("Sauvegarde impossible : réessayez le choix.")


func _restore_pending_reward() -> void:
	var pending := _profile.pending_reward
	_return_route = str(pending["returnRoute"])
	_completed_final = int(pending["levelX"]) >= ProgressRules.FINAL_LEVEL
	_reward_options = (pending["options"] as Array).duplicate(true)
	controller.state.phase = GameState.Phase.WON
	controller.state.reason = "objective_destroyed"
	controller.state.objective_destroyed = true
	controller.state.reward_crystals = int(pending["crystals"])
	# Le panneau doit retrouver le total de la victoire, même si l'environnement
	# vient d'être régénéré et a remis son compteur à zéro.
	controller.environment.resources_stored = maxi(0, int(pending.get("stored", 0)))
	_loot_applied = true
	_metadata_applied = true
	_victory_saved = true
	ui.set_reward_options(_reward_options)


func _claim_reward(index: int) -> void:
	if _outcome_claimed or controller == null or _profile == null \
			or _profile.pending_reward.is_empty():
		return
	if not ((index >= 0 and index < _reward_options.size()) \
			or (index == -1 and _reward_options.is_empty())):
		return
	if not _victory_saved:
		_victory_saved = _save_profile()
		if not _victory_saved:
			ui.set_reward_error("Sauvegarde impossible : réessayez le choix.")
			return
	Audio.play_sfx(2)
	var before := _profile.to_dict()
	if index >= 0:
		var chosen: Dictionary = _reward_options[index]
		var granted := _profile.grant_award(int(chosen.get("type", -1)),
			int(chosen.get("level", 1)))
		if not bool(granted.get("ok", false)):
			ui.set_reward_error("Récompense impossible : %s" % str(granted.get("reason", "")))
			return
	_profile.crystals += int(_profile.pending_reward["crystals"])
	_profile.pending_reward.clear()
	if not _save_profile():
		if not _profile.from_dict(before):
			push_error("[Game] restauration de la récompense impossible : %s" % _profile.error)
		ui.set_reward_error("Sauvegarde impossible : réessayez le choix.")
		return
	_outcome_claimed = true
	_leave_game()


func _apply_game_metadata() -> void:
	## GameplayScene.score est cumulatif ; triesCounter repart à zéro sur une
	## victoire (GameplayScene.win, juste après le suivi analytique).
	if _metadata_applied or _render_mode or _profile == null or controller == null:
		return
	_metadata_applied = true
	_profile.score += controller.state.score
	if controller.state.phase == GameState.Phase.WON:
		_profile.tries = 0


func _apply_loot() -> void:
	if _loot_applied or _profile == null or controller == null:
		return
	_loot_applied = true
	var items: Array = []
	for module in controller.ship.modules:
		if module == null or not module.alive:
			continue
		for kind in module.loaded_items:
			items.append(str(kind))
		module.loaded_items.clear()
	# Une victoire récupère aussi les matériaux restés au sol : sans cela,
	# terminer le niveau les perd définitivement. L'APK les sauvegardait pour
	# une reprise, mais ne les créditait jamais.
	if controller.state.phase == GameState.Phase.WON:
		# L'environnement compte aussi ces restes dans resources_stored.
		items.append_array(controller.environment.claim_remaining_items())
	# Les cristaux ordinaires sont comptés en partie, puis crédités avec le
	# butin à la victoire ou au retour ; les ressources tombées ne figurent
	# plus dans les modules.
	_profile.crystals += items.count("res_C")
	controller.environment.crystals_collected = 0
	_profile.apply_collected_resources(items)


func _save_profile() -> bool:
	if _profile == null:
		return false
	if _render_mode:
		return true
	if not _profile.save_to_file(_save_path):
		push_warning("[Game] sauvegarde impossible : %s" % _profile.error)
		return false
	return true


func handle_back() -> bool:
	if _render_mode or controller == null:
		return false
	_return_to_hangar()
	return true


func handle_app_pause() -> void:
	# La partie en cours reste en mémoire lors d'une simple mise en pause ;
	# le profil est sauvegardé pour ne pas perdre la progression déjà acquise
	# si Android tue le processus en arrière-plan.
	if not _render_mode:
		_save_profile()


func _return_to_hangar() -> void:
	if controller == null:
		return
	if controller.state.phase == GameState.Phase.WON and not _outcome_claimed:
		if _reward_options.is_empty():
			_claim_reward(-1)
		else:
			ui.set_reward_error("Choisissez une amélioration pour continuer.")
		return
	_apply_game_metadata()
	_apply_loot()
	if not _render_mode and _profile != null and controller.state.phase != GameState.Phase.WON:
		controller.environment.persist_level_resources()
	_save_profile()
	_leave_game()


func _leave_game() -> void:
	if _leaving:
		return
	_leaving = true
	if not _render_mode:
		Audio.stop_music()
	controller.set_pointer(Vector2.ZERO, false)
	controller.set_input({})
	var state: ShipState = null
	if controller != null and controller.ship != null:
		state = controller.ship.source_state
	var route := "winroom" if _completed_final else "hangar"
	call_deferred("_deferred_return", state, route)


func _deferred_return(state: ShipState, route: String = "hangar") -> void:
	if Router != null and Router.has_method("goto"):
		if route == "winroom":
			Router.goto("winroom", {"state": state, "savePath": _save_path})
		# La fin de partie revient toujours au hangar, jamais à la carte.
		else:
			Router.goto("hangar", {"state": state, "savePath": _save_path})
