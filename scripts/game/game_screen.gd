class_name GameScreen
extends Control
## Écran de jeu interactif, route `game`.
##
## La scène de référence est `level1` (820 x 480) mais le jeu est centré et mis
## à l'échelle uniformément pour conserver les proportions sur toute fenêtre.
## Les commandes sont :
##   - clavier : flèches ou ZQSD/WASD ;
##   - souris : maintenir le bouton, direction par rapport au vaisseau ;
##   - tactile : même règle, ou joystick en bas à gauche.
## Aucun de ces chemins ne déplace directement le vaisseau : tous alimentent
## les mêmes entrées de poussée que Ship.as.

const SAVE_PATH := "user://galaxy_siege_ship.json"
const FIXED_STEP := 1.0 / 60.0
const MAX_CATCHUP := 6

var controller: GameController = null
var view: GameView = null
var ui: GameUI = null
var _stage: Control = null
var _background: ColorRect = null
var _render_mode := false
var _configured := false
var _accumulator := 0.0
var _escape_down := false
var _mouse_position := Vector2.ZERO
var _save_path := SAVE_PATH
var _return_route := "hangar"
var _profile: ShipState = null
var _reward_options: Array = []
var _outcome_claimed := false
var _loot_applied := false
var _metadata_applied := false
var _leaving := false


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
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_background)

	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	_stage.size = Vector2(App.STAGE_SIZE)
	_stage.clip_contents = true
	add_child(_stage)

	var frame := ColorRect.new()
	frame.color = Color("101724")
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


func _layout_stage() -> void:
	if _stage == null:
		return
	var available := size
	var scale_factor := minf(available.x / App.STAGE_SIZE.x, available.y / App.STAGE_SIZE.y)
	scale_factor = maxf(0.1, scale_factor)
	_stage.scale = Vector2(scale_factor, scale_factor)
	_stage.position = Vector2(
		floorf((available.x - App.STAGE_SIZE.x * scale_factor) / 2.0),
		floorf((available.y - App.STAGE_SIZE.y * scale_factor) / 2.0))


func setup(params: Dictionary) -> void:
	if _configured:
		return
	_configured = true
	_render_mode = bool(params.get("renderMode", false))
	_return_route = str(params.get("returnRoute", "hangar"))
	if params.has("savePath"):
		_save_path = str(params["savePath"])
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
		if not params.has("level"):
			level_x = state.current_level.x
			level_y = state.current_level.y
		controller = GameController.new()
		if not controller.setup(state, level_x, level_y):
			push_error("[Game] chargement impossible : %s" % controller.level.error)
			return
	_profile = controller.ship.source_state
	if _profile != null:
		# GameplayScene.currentLevelX/Y : le niveau lancé devient le point
		# courant, y compris lorsqu'on rejoue une étoile accessible.
		_profile.current_level = Vector2i(level_x, level_y)
		if not _render_mode:
			# Hangar.launch incrémente triesCounter avant de sauvegarder.
			_profile.mark_try()
			_save_profile()
	view.set_controller(controller)
	ui.set_controller(controller)
	controller.phase_changed.connect(_on_phase_changed)
	_accumulator = 0.0
	queue_redraw()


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
		_accumulator -= FIXED_STEP
		steps += 1
	if steps == MAX_CATCHUP:
		_accumulator = 0.0


func _handle_keyboard_state() -> void:
	var escape_now := Input.is_key_pressed(KEY_ESCAPE)
	if escape_now and not _escape_down:
		_escape_down = true
		_return_to_hangar()
		return
	if not escape_now:
		_escape_down = false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_mouse_position = motion.position
		ui.mouse_position = _to_stage(motion.position)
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
		if controller.state.phase == GameState.Phase.WON and not _reward_options.is_empty():
			for index in range(GameUI.REWARD_RECTS.size()):
				if GameUI.REWARD_RECTS[index].has_point(stage_position):
					_claim_reward(index)
					return
		if GameUI.END_BUTTON_RECT.has_point(stage_position):
			_return_to_hangar()
		return
	if GameUI.BACK_RECT.has_point(stage_position):
		_return_to_hangar()
		return
	controller.set_pointer(stage_position, true)


func _end_pointer(stage_position: Vector2) -> void:
	if controller == null:
		return
	controller.set_pointer(stage_position, false)


func _to_stage(global_position: Vector2) -> Vector2:
	if _stage == null or _stage.scale.x <= 0.0:
		return global_position
	return (global_position - _stage.position) / _stage.scale.x


func advance_frames(count: int) -> void:
	if controller == null:
		return
	for _index in range(count):
		controller.step()
	view.queue_redraw()
	ui.queue_redraw()


func _on_phase_changed(phase: int) -> void:
	queue_redraw()
	if phase == GameState.Phase.WON or phase == GameState.Phase.LOST:
		controller.set_input({})
		controller.set_pointer(Vector2.ZERO, false)
	if phase == GameState.Phase.WON and _profile != null:
		# GameplayScene.win -> completeLevel : la progression est écrite avant
		# le panneau de récompense ; les cristaux ne le sont qu'à la validation.
		_apply_game_metadata()
		_profile.complete_level(controller.state.level_x, controller.state.level_y)
		_save_profile()
		_reward_options = ProgressRules.award_choices(
			_profile, controller.state.level_number, controller.state.seed, 2)
		ui.set_reward_options(_reward_options)
		if _reward_options.is_empty():
			ui.set_reward_error("Aucune amélioration disponible")


func _claim_reward(index: int) -> void:
	if _outcome_claimed or controller == null or _profile == null:
		return
	var chosen: Dictionary = {}
	if index >= 0 and index < _reward_options.size():
		chosen = _reward_options[index]
	if not chosen.is_empty():
		var granted := _profile.grant_award(int(chosen.get("type", -1)),
			int(chosen.get("level", 1)))
		if not bool(granted.get("ok", false)):
			ui.set_reward_error("Récompense impossible : %s" % str(granted.get("reason", "")))
			return
	_apply_game_metadata()
	_outcome_claimed = true
	_profile.crystals += controller.state.reward_crystals
	_apply_loot()
	_save_profile()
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
	_profile.apply_collected_resources(items)


func _save_profile() -> void:
	if _render_mode or _profile == null:
		return
	if not _profile.save_to_file(_save_path):
		push_warning("[Game] sauvegarde impossible : %s" % _profile.error)


func _return_to_hangar() -> void:
	if controller == null:
		return
	if controller.state.phase == GameState.Phase.WON and not _outcome_claimed:
		# Quitter une victoire sans cliquer une récompense ne doit pas perdre
		# les cristaux : l'original exige winOkClick, on choisit la première
		# amélioration disponible pour conserver la transaction.
		if not _reward_options.is_empty():
			_claim_reward(0)
			return
		_apply_game_metadata()
		_outcome_claimed = true
		_profile.crystals += controller.state.reward_crystals
	_apply_game_metadata()
	_apply_loot()
	_save_profile()
	_leave_game()


func _leave_game() -> void:
	if _leaving:
		return
	_leaving = true
	controller.set_pointer(Vector2.ZERO, false)
	controller.set_input({})
	var state: ShipState = controller.ship.source_state if controller != null else null
	var route := _return_route
	call_deferred("_deferred_return", state, route)


func _deferred_return(state: ShipState, route: String = "hangar") -> void:
	if Router != null and Router.has_method("goto"):
		if route == "map":
			Router.goto("map", {"state": state})
		else:
			Router.goto("hangar", {"state": state})
