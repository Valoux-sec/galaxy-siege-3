extends Control
## Écran des objectifs : liste dynamique d'actions recommandées selon l'état
## réel du joueur, avec barre de progression, prochaine étape et bouton qui
## ouvre directement le bon écran. Les objectifs accomplis restent visibles.

signal route_requested(route: String)
signal back_requested
signal tutorial_requested
signal progress_requested

const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
const TOOLTIPS := preload("res://scripts/ux/tooltip_catalog.gd")
const ACTION_BUTTON := preload("res://scripts/ux/ux_action_button.gd")
const TOOLTIP_LAYER := preload("res://scripts/ux/tooltip_layer.gd")

const STAGE := Vector2(820.0, 480.0)
const PAGE_SIZE := 4
const CARD_HEIGHT := 84.0
const CARD_STEP := 88.0
const CARD_TOP := 80.0

var state: ShipState = null
var active: Array = []
var done_list: Array = []
var _page := 0
var _buttons: Dictionary = {}
var _action_buttons: Array = []
var _tooltip_layer: Control = null
var _render_mode := false
var _bar_progress := 1.0:
	set(value):
		_bar_progress = value
		queue_redraw()
var _tween: Tween = null
var _ready_done := false
var _suppress_focus_tip := false


func _ready() -> void:
	_ensure_ready()
	_refresh()
	_layout_buttons()
	if not _render_mode:
		_animate_bars()


func _ensure_ready() -> void:
	if _ready_done:
		return
	_ready_done = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	theme = UX_THEME.build()
	size = STAGE
	custom_minimum_size = STAGE
	_build_buttons()
	_build_tooltip_layer()
	if not resized.is_connected(_layout_buttons):
		resized.connect(_layout_buttons)
	if not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)


func setup(state_value: ShipState, render_mode: bool = false) -> void:
	_ensure_ready()
	state = state_value
	_render_mode = render_mode
	_page = 0
	_refresh()
	_layout_buttons()
	if _render_mode:
		_bar_progress = 1.0
	else:
		_animate_bars()
		if is_inside_tree():
			_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	## Focus par defaut sur l'action prioritaire de la page, sinon Retour.
	if _render_mode or not is_inside_tree():
		return
	var target: Button = null
	for entry in _action_buttons:
		var candidate := (entry as Dictionary).get("button", null) as Button
		if candidate != null and candidate.focus_mode != Control.FOCUS_NONE:
			target = candidate
			break
	if target == null:
		target = _buttons.get("back", null) as Button
	if target == null or target.focus_mode == Control.FOCUS_NONE:
		return
	_suppress_focus_tip = true
	target.grab_focus()
	_suppress_focus_tip = false


func set_state(state_value: ShipState) -> void:
	state = state_value
	_page = 0
	_refresh()


func get_active() -> Array:
	return active


func get_done() -> Array:
	return done_list


func page_count() -> int:
	return maxi(1, int(ceil(float(active.size()) / float(PAGE_SIZE))))


func current_page() -> int:
	return _page


func visible_objectives() -> Array:
	var result: Array = []
	var start := _page * PAGE_SIZE
	for index in range(start, mini(start + PAGE_SIZE, active.size())):
		result.append(active[index])
	return result


func get_button(key: String) -> Button:
	return _buttons.get(key, null) as Button


func get_action_button(id: String) -> Button:
	for entry in _action_buttons:
		if str((entry as Dictionary).get("id", "")) == id:
			return (entry as Dictionary).get("button", null) as Button
	return null


func get_tooltip_layer() -> Control:
	return _tooltip_layer


func hide_tooltip() -> void:
	if _tooltip_layer != null:
		_tooltip_layer.call("hide_tip")


func _build_buttons() -> void:
	if not _buttons.is_empty():
		return
	var specs := [
		["back", "back", "UX_BACK", UX_KIT.CYAN],
		["tutorial", "crew", "UX_TUTORIAL", UX_KIT.CYAN],
		["progress", "star", "UX_PROGRESS", UX_KIT.AMBER],
		["prev", "", "‹", UX_KIT.CYAN],
		["next", "", "›", UX_KIT.CYAN],
	]
	for spec in specs:
		var key := str(spec[0])
		var button := ACTION_BUTTON.new()
		button.name = "Btn_" + key
		button.text = UX_TEXTS.t(str(spec[2])) if key != "prev" and key != "next" else str(spec[2])
		button.add_theme_font_size_override("font_size", 9)
		button.call("setup", str(spec[1]), "", spec[3] as Color, false)
		button.pressed.connect(_on_button_pressed.bind(key))
		button.mouse_entered.connect(_on_button_hover.bind(key))
		button.mouse_exited.connect(_on_button_unhover)
		button.focus_entered.connect(_on_button_hover.bind(key))
		button.focus_exited.connect(_on_button_unhover)
		add_child(button)
		_buttons[key] = button


func _build_tooltip_layer() -> void:
	if _tooltip_layer != null:
		return
	_tooltip_layer = TOOLTIP_LAYER.new()
	_tooltip_layer.name = "TooltipLayer"
	_tooltip_layer.position = Vector2.ZERO
	_tooltip_layer.size = STAGE
	add_child(_tooltip_layer)


func _layout_buttons() -> void:
	_place("back", Rect2(16.0, 438.0, 110.0, 32.0))
	_place("tutorial", Rect2(134.0, 438.0, 150.0, 32.0))
	_place("progress", Rect2(292.0, 438.0, 150.0, 32.0))
	_place("prev", Rect2(476.0, 52.0, 28.0, 24.0))
	_place("next", Rect2(532.0, 52.0, 28.0, 24.0))
	_layout_action_buttons()


func _place(key: String, rect: Rect2) -> void:
	var button := _buttons.get(key, null) as Button
	if button == null:
		return
	button.position = rect.position
	button.size = rect.size


func _layout_action_buttons() -> void:
	for index in range(_action_buttons.size()):
		var entry: Dictionary = _action_buttons[index]
		var button := entry.get("button", null) as Button
		if button == null:
			continue
		var y := CARD_TOP + float(index) * CARD_STEP
		button.position = Vector2(14.0 + 546.0 - 12.0 - 184.0, y + 26.0)
		button.size = Vector2(184.0, 32.0)


func _refresh() -> void:
	active = GUIDE_MODEL.active_objectives(state)
	done_list = GUIDE_MODEL.done_objectives(state)
	_page = clampi(_page, 0, page_count() - 1)
	if _buttons.has("back"):
		(_buttons["back"] as Button).text = UX_TEXTS.t("UX_BACK")
	if _buttons.has("tutorial"):
		(_buttons["tutorial"] as Button).text = UX_TEXTS.t("UX_TUTORIAL")
	if _buttons.has("progress"):
		(_buttons["progress"] as Button).text = UX_TEXTS.t("UX_PROGRESS")
	var prev_button := _buttons.get("prev", null) as Button
	var next_button := _buttons.get("next", null) as Button
	if prev_button != null:
		prev_button.disabled = _page <= 0
	if next_button != null:
		next_button.disabled = _page >= page_count() - 1
	_rebuild_action_buttons()
	queue_redraw()
	if is_inside_tree() and not _render_mode:
		_grab_initial_focus.call_deferred()


func _rebuild_action_buttons() -> void:
	for entry in _action_buttons:
		var old_button := (entry as Dictionary).get("button", null) as Button
		if old_button != null:
			old_button.queue_free()
	_action_buttons.clear()
	var visible := visible_objectives()
	for index in range(visible.size()):
		var objective: Dictionary = visible[index]
		var id := str(objective.get("id", ""))
		var button := ACTION_BUTTON.new()
		button.name = "ObjAction_" + id
		button.text = UX_TEXTS.t(str(objective.get("action_key", "UX_GO")))
		button.add_theme_font_size_override("font_size", 8)
		button.call("setup", str(objective.get("icon", "star")), "",
			UX_KIT.AMBER if index == 0 and _page == 0 else UX_KIT.CYAN, false)
		button.pressed.connect(_on_objective_pressed.bind(id))
		button.mouse_entered.connect(_on_action_hover.bind(id))
		button.mouse_exited.connect(_on_button_unhover)
		button.focus_entered.connect(_on_action_hover.bind(id))
		button.focus_exited.connect(_on_button_unhover)
		add_child(button)
		_action_buttons.append({"id": id, "button": button})
	if _tooltip_layer != null:
		move_child(_tooltip_layer, get_child_count() - 1)
	_layout_action_buttons()


func _on_language_changed(_language: String) -> void:
	_refresh()


func _objective_by_id(id: String) -> Dictionary:
	for objective in active:
		if str((objective as Dictionary).get("id", "")) == id:
			return objective as Dictionary
	return {}


func _on_objective_pressed(id: String) -> void:
	if _render_mode:
		return
	var objective := _objective_by_id(id)
	if objective.is_empty():
		return
	route_requested.emit(str(objective.get("route", "hangar")))


func _on_action_hover(id: String) -> void:
	if _render_mode or _suppress_focus_tip or _tooltip_layer == null:
		return
	var objective := _objective_by_id(id)
	var button := get_action_button(id)
	if objective.is_empty() or button == null:
		return
	var tip_key := TOOLTIPS.tooltip_key_for_route(str(objective.get("route", "hangar")))
	_tooltip_layer.call("show_tip", tip_key, Rect2(button.position, button.size))


func _on_button_hover(key: String) -> void:
	if _render_mode or _suppress_focus_tip or _tooltip_layer == null:
		return
	var button := _buttons.get(key, null) as Button
	if button == null:
		return
	var tip_key := key
	if key == "prev" or key == "next":
		tip_key = "objectives"
	_tooltip_layer.call("show_tip", tip_key, Rect2(button.position, button.size))


func _on_button_unhover() -> void:
	hide_tooltip()


func _on_button_pressed(key: String) -> void:
	if _render_mode:
		return
	if key == "back":
		back_requested.emit()
	elif key == "tutorial":
		tutorial_requested.emit()
	elif key == "progress":
		progress_requested.emit()
	elif key == "prev":
		_change_page(-1)
	elif key == "next":
		_change_page(1)


func _change_page(delta: int) -> void:
	var target := clampi(_page + delta, 0, page_count() - 1)
	if target == _page:
		return
	_page = target
	_refresh()
	_layout_buttons()


func _animate_bars() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_bar_progress = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "_bar_progress", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	UX_KIT.draw_backdrop(self, UX_KIT.AMBER, 20261218)
	var text_font := UX_KIT.font()
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 27.0), UX_TEXTS.t("UX_OBJECTIVES_TITLE"), 16, UX_KIT.AMBER)
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 41.0), UX_TEXTS.t("UX_OBJECTIVES_SUBTITLE"), 8, UX_KIT.MUTED)
	UX_KIT.draw_text(self, text_font, Vector2(464.0, 30.0),
		"%s %d  ·  %s %d" % [UX_TEXTS.t("UX_OBJ_RECOMMENDED"), active.size(),
			UX_TEXTS.t("UX_OBJ_COMPLETED"), done_list.size()],
		8, UX_KIT.MUTED, 340.0, HORIZONTAL_ALIGNMENT_RIGHT)
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 68.0), UX_TEXTS.t("UX_OBJ_RECOMMENDED"), 8, UX_KIT.AMBER)
	UX_KIT.draw_text(self, text_font, Vector2(504.0, 68.0),
		UX_TEXTS.format("UX_OBJ_PAGE", [_page + 1, page_count()]), 8, UX_KIT.MUTED, 28.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_active_cards(text_font)
	_draw_done_card(text_font)
	draw_line(Vector2(14.0, 432.0), Vector2(806.0, 432.0), Color(0.2, 0.4, 0.55, 0.4), 1.0)


func _draw_active_cards(text_font: Font) -> void:
	var visible := visible_objectives()
	if visible.is_empty():
		UX_KIT.draw_panel(self, Rect2(14.0, CARD_TOP, 546.0, 340.0), UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
		UX_KIT.draw_wrapped(self, text_font, Vector2(40.0, 230.0), UX_TEXTS.t("UX_OBJ_NONE"),
			11, UX_KIT.GREEN, 494.0, 3, 15.0)
		return
	for index in range(visible.size()):
		var objective: Dictionary = visible[index]
		var y := CARD_TOP + float(index) * CARD_STEP
		var rect := Rect2(14.0, y, 546.0, CARD_HEIGHT)
		var is_priority := index == 0 and _page == 0
		var accent := UX_KIT.AMBER if is_priority else UX_KIT.CYAN
		UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL,
			Color(accent.r, accent.g, accent.b, 0.6 if is_priority else 0.35), 10, is_priority)
		# Pastille d'icône.
		var icon_center := Vector2(36.0, y + 30.0)
		draw_circle(icon_center, 15.0, Color(accent.r, accent.g, accent.b, 0.14), true, -1.0, true)
		draw_arc(icon_center, 15.0, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.7), 1.2, true)
		UX_KIT.draw_icon(self, str(objective.get("icon", "star")), icon_center, 8.0, accent)
		UX_KIT.draw_text(self, text_font, Vector2(58.0, y + 21.0),
			UX_KIT.fit_text(text_font, UX_TEXTS.t(str(objective.get("title_key", ""))), 296.0, 11), 11, UX_KIT.TEXT)
		UX_KIT.draw_text(self, text_font, Vector2(58.0, y + 35.0),
			UX_KIT.fit_text(text_font, UX_TEXTS.t(str(objective.get("desc_key", ""))), 296.0, 8), 8, UX_KIT.MUTED)
		UX_KIT.draw_bar(self, Rect2(58.0, y + 44.0, 210.0, 8.0), float(objective.get("ratio", 0.0)),
			accent, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
		var progress_text := "%d / %d  ·  %d%%" % [int(objective.get("progress", 0)), int(objective.get("target", 1)),
			int(round(float(objective.get("ratio", 0.0)) * 100.0))]
		UX_KIT.draw_text(self, text_font, Vector2(274.0, y + 52.0),
			UX_KIT.fit_text(text_font, progress_text, 82.0, 8), 8, UX_KIT.MUTED)
		var next_text := UX_TEXTS.format(str(objective.get("next_key", "")), objective.get("next_args", []))
		UX_KIT.draw_text(self, text_font, Vector2(58.0, y + 69.0),
			UX_KIT.fit_text(text_font, next_text, 296.0, 8), 8, accent)
		if is_priority:
			UX_KIT.draw_text(self, text_font, Vector2(364.0, y + 15.0), UX_TEXTS.t("UX_OBJ_PRIORITY"),
				7, UX_KIT.AMBER, 184.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_done_card(text_font: Font) -> void:
	var rect := Rect2(574.0, 52.0, 232.0, 376.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(588.0, 70.0), UX_TEXTS.t("UX_OBJ_COMPLETED"), 8, UX_KIT.GREEN)
	if done_list.is_empty():
		UX_KIT.draw_wrapped(self, text_font, Vector2(588.0, 94.0), UX_TEXTS.t("UX_OBJ_NONE_DONE"),
			8, UX_KIT.MUTED, 204.0, 3, 11.0)
		return
	var shown := mini(done_list.size(), 9)
	for index in range(shown):
		var objective: Dictionary = done_list[index]
		var y := 96.0 + float(index) * 34.0
		UX_KIT.draw_check(self, Vector2(596.0, y - 3.0), 7.0, true, UX_KIT.GREEN)
		UX_KIT.draw_text(self, text_font, Vector2(610.0, y),
			UX_KIT.fit_text(text_font, UX_TEXTS.t(str(objective.get("title_key", ""))), 184.0, 8), 8, UX_KIT.TEXT)
		UX_KIT.draw_text(self, text_font, Vector2(610.0, y + 12.0),
			"%d / %d" % [int(objective.get("progress", 0)), int(objective.get("target", 1))], 7, UX_KIT.MUTED)
