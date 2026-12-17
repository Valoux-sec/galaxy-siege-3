extends Control
## Tableau de bord principal : informations essentielles, ressources,
## occasions disponibles, objectif prioritaire, progression et accès rapide.
## Le contenu est dessiné en vectoriel ; les actions sont des Button natifs
## avec thème, focus clavier, badges et infobulles.

signal route_requested(route: String)
signal tutorial_requested
signal settings_requested
signal menu_requested

const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
const ACTION_BUTTON := preload("res://scripts/ux/ux_action_button.gd")
const TOOLTIP_LAYER := preload("res://scripts/ux/tooltip_layer.gd")

const STAGE := Vector2(820.0, 480.0)
const QUICK_KEYS := ["hangar", "map", "shop", "craft", "farm", "progress", "objectives"]

var state: ShipState = null
var summary: Dictionary = {}
var objectives: Array = []
var alerts: Array = []
var _buttons: Dictionary = {}
var _tooltip_layer: Control = null
var _render_mode := false
var _notice := ""
var _notice_timer := 0.0
var _top_objective: Dictionary = {}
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
		if is_inside_tree():
			_grab_initial_focus.call_deferred()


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
	_refresh()
	_layout_buttons()
	if _render_mode:
		_bar_progress = 1.0
	else:
		_animate_bars()
		if is_inside_tree():
			_grab_initial_focus.call_deferred()


func _grab_initial_focus() -> void:
	## Focus par defaut : l'action prioritaire, sinon le hangar. Ignore si
	## le tutoriel modal a desactive les boutons dessous.
	if _render_mode or not is_inside_tree():
		return
	var target := _buttons.get("goal_action", null) as Button
	if target == null or target.disabled or target.focus_mode == Control.FOCUS_NONE:
		target = _buttons.get("hangar", null) as Button
	if target == null or target.focus_mode == Control.FOCUS_NONE:
		return
	_suppress_focus_tip = true
	target.grab_focus()
	_suppress_focus_tip = false


func set_focus_enabled(enabled: bool) -> void:
	## Le tutoriel modal rend les boutons dessous inatteignables au clavier.
	for button_value in _buttons.values():
		var button := button_value as Button
		if button != null:
			button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if not enabled:
		hide_tooltip()


func set_state(state_value: ShipState) -> void:
	state = state_value
	_refresh()


func get_summary() -> Dictionary:
	return summary


func get_top_objective() -> Dictionary:
	return _top_objective


func get_alerts() -> Array:
	return alerts


func get_objectives() -> Array:
	return objectives


func get_button(key: String) -> Button:
	return _buttons.get(key, null) as Button


func buttons() -> Dictionary:
	return _buttons


func get_tooltip_layer() -> Control:
	return _tooltip_layer


func hide_tooltip() -> void:
	if _tooltip_layer != null:
		_tooltip_layer.call("hide_tip")


func show_notice(text: String) -> void:
	_notice = text
	_notice_timer = 3.5
	queue_redraw()


func _build_buttons() -> void:
	if not _buttons.is_empty():
		return
	var specs := [
		["tutorial", "", "UX_TUTORIAL", false, 8],
		["settings", "", "UX_SETTINGS", false, 8],
		["menu", "", "UX_MENU", false, 8],
		["hangar", "rocket", "UX_HANGAR", true, 12],
		["map", "map", "UX_MAP", false, 9],
		["shop", "shop", "UX_SHOP", false, 9],
		["craft", "craft", "UX_CRAFT", false, 9],
		["farm", "rift", "UX_FARM", false, 9],
		["progress", "star", "UX_PROGRESS", false, 9],
		["objectives", "crew", "UX_OBJECTIVES", false, 9],
		["goal_action", "rocket", "UX_GO", false, 9],
	]
	for spec in specs:
		var key := str(spec[0])
		var button := ACTION_BUTTON.new()
		button.name = "Btn_" + key
		button.text = UX_TEXTS.t(str(spec[2]))
		button.add_theme_font_size_override("font_size", int(spec[4]))
		var primary := bool(spec[3])
		var accent := Color("#061018") if primary else UX_KIT.CYAN
		if key == "goal_action":
			accent = UX_KIT.AMBER
		button.call("setup", str(spec[1]), "", accent, primary)
		button.pressed.connect(_on_button_pressed.bind(key))
		button.mouse_entered.connect(_on_button_hover.bind(key))
		button.mouse_exited.connect(_on_button_unhover.bind(key))
		button.focus_entered.connect(_on_button_hover.bind(key))
		button.focus_exited.connect(_on_button_unhover.bind(key))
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
	if _buttons.is_empty():
		return
	_place("tutorial", Rect2(556.0, 8.0, 82.0, 28.0))
	_place("settings", Rect2(646.0, 8.0, 82.0, 28.0))
	_place("menu", Rect2(736.0, 8.0, 70.0, 28.0))
	_place("hangar", Rect2(310.0, 290.0, 232.0, 66.0))
	_place("map", Rect2(550.0, 290.0, 116.0, 66.0))
	_place("shop", Rect2(674.0, 290.0, 116.0, 66.0))
	_place("craft", Rect2(310.0, 366.0, 116.0, 66.0))
	_place("farm", Rect2(434.0, 366.0, 116.0, 66.0))
	_place("progress", Rect2(558.0, 366.0, 116.0, 66.0))
	_place("objectives", Rect2(682.0, 366.0, 108.0, 66.0))
	_place("goal_action", Rect2(690.0, 118.0, 104.0, 30.0))


func _place(key: String, rect: Rect2) -> void:
	var button := _buttons.get(key, null) as Button
	if button == null:
		return
	button.position = rect.position
	button.size = rect.size


func _refresh() -> void:
	summary = GUIDE_MODEL.progression_summary(state)
	objectives = GUIDE_MODEL.objectives(state)
	alerts = GUIDE_MODEL.alerts(state)
	_top_objective = GUIDE_MODEL.top_objective(state)
	var badges := GUIDE_MODEL.dashboard_badges(state)
	for key in QUICK_KEYS:
		var button := _buttons.get(key, null) as Button
		if button == null:
			continue
		button.text = UX_TEXTS.t(_button_text_key(key))
		button.call("set_badge", str(badges.get(key, "")))
		if key == "craft":
			var locked := state != null and state.engineers < GUIDE_MODEL.LAB_ENGINEERS
			button.call("set_icon", "lock" if locked else "craft")
			button.set("accent", UX_KIT.MUTED if locked else UX_KIT.CYAN)
			if button.get("_decor") != null:
				(button.get("_decor") as Control).queue_redraw()
	var goal_button := _buttons.get("goal_action", null) as Button
	if goal_button != null:
		if _top_objective.is_empty():
			goal_button.disabled = true
			goal_button.text = UX_TEXTS.t("UX_GO")
		else:
			goal_button.disabled = false
			goal_button.text = UX_TEXTS.t(str(_top_objective.get("action_key", "UX_GO")))
			goal_button.call("set_icon", str(_top_objective.get("icon", "rocket")))
	queue_redraw()


func _button_text_key(key: String) -> String:
	if key == "tutorial":
		return "UX_TUTORIAL"
	if key == "settings":
		return "UX_SETTINGS"
	if key == "menu":
		return "UX_MENU"
	if key == "hangar":
		return "UX_HANGAR"
	if key == "map":
		return "UX_MAP"
	if key == "shop":
		return "UX_SHOP"
	if key == "craft":
		return "UX_CRAFT"
	if key == "farm":
		return "UX_FARM"
	if key == "progress":
		return "UX_PROGRESS"
	if key == "objectives":
		return "UX_OBJECTIVES"
	return "UX_GO"


func _on_language_changed(_language: String) -> void:
	_refresh()


func _on_button_pressed(key: String) -> void:
	if _render_mode:
		return
	if key == "tutorial":
		tutorial_requested.emit()
	elif key == "settings":
		settings_requested.emit()
	elif key == "menu":
		menu_requested.emit()
	elif key == "goal_action":
		if not _top_objective.is_empty():
			route_requested.emit(str(_top_objective.get("route", "hangar")))
	elif key == "craft" and state != null and state.engineers < GUIDE_MODEL.LAB_ENGINEERS:
		show_notice(UX_TEXTS.format("UX_DASH_LOCKED_CRAFT", [state.engineers]))
	else:
		route_requested.emit(key)


func _on_button_hover(key: String) -> void:
	if _render_mode or _suppress_focus_tip or _tooltip_layer == null:
		return
	var button := _buttons.get(key, null) as Button
	if button == null:
		return
	var tip_key := key
	if key == "goal_action":
		tip_key = "dash_goal"
	_tooltip_layer.call("show_tip", tip_key, Rect2(button.position, button.size))


func _on_button_unhover(_key: String) -> void:
	hide_tooltip()


func _animate_bars() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_bar_progress = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "_bar_progress", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _notice_timer <= 0.0:
		return
	_notice_timer = maxf(0.0, _notice_timer - delta)
	if _notice_timer == 0.0:
		_notice = ""
	queue_redraw()


func _draw() -> void:
	UX_KIT.draw_backdrop(self, UX_KIT.CYAN, 20261216)
	var text_font := UX_KIT.font()
	_draw_header(text_font)
	_draw_ship_card(text_font)
	_draw_campaign_card(text_font)
	_draw_resources_card(text_font)
	_draw_goal_card(text_font)
	_draw_alerts_card(text_font)
	_draw_quick_card(text_font)
	if not _notice.is_empty():
		UX_KIT.draw_text(self, text_font, Vector2(16.0, 454.0),
			UX_KIT.fit_text(text_font, _notice, 788.0, 9), 9, UX_KIT.AMBER)


func _draw_header(text_font: Font) -> void:
	draw_rect(Rect2(0.0, 0.0, STAGE.x, 44.0), Color(0.03, 0.055, 0.1, 0.94))
	draw_line(Vector2(0.0, 44.0), Vector2(STAGE.x, 44.0), Color(0.0, 1.0, 0.88, 0.35), 1.0)
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 23.0), UX_TEXTS.t("UX_DASHBOARD_TITLE"), 15, UX_KIT.CYAN)
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 37.0), UX_TEXTS.t("UX_DASHBOARD_SUBTITLE"), 8, UX_KIT.MUTED)


func _draw_ship_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 54.0, 272.0, 108.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 72.0), UX_TEXTS.t("UX_DASH_SHIP"), 8, UX_KIT.CYAN)
	var level := int(summary.get("ship_level", 1))
	var max_level := int(summary.get("ship_max", 10))
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 89.0),
		UX_TEXTS.format("UX_DASH_SHIP_LEVEL", [level, max_level]), 10, UX_KIT.TEXT)
	UX_KIT.draw_bar(self, Rect2(26.0, 97.0, 248.0, 10.0), float(summary.get("ship_ratio", 0.0)),
		UX_KIT.CYAN, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	if bool(summary.get("ship_maxed", false)):
		UX_KIT.draw_text(self, text_font, Vector2(26.0, 122.0), UX_TEXTS.t("UX_DASH_SHIP_MAX"), 8, UX_KIT.GREEN)
	else:
		UX_KIT.draw_text(self, text_font, Vector2(26.0, 122.0),
			UX_TEXTS.format("UX_DASH_SHIP_NEXT", [int(summary.get("ship_next_cost", 0))]), 8,
			UX_KIT.AMBER if bool(summary.get("ship_affordable", false)) else UX_KIT.MUTED)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 138.0),
		UX_TEXTS.format("UX_DASH_MODULES", [int(summary.get("modules_total", 0)),
			int(summary.get("port_size", 0)), int(summary.get("port_max", 45))]), 8, UX_KIT.MUTED)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 152.0),
		UX_TEXTS.format("UX_DASH_ENGINEERS", [int(summary.get("engineers", 0))]), 8, UX_KIT.MUTED)


func _draw_campaign_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 170.0, 272.0, 86.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 188.0), UX_TEXTS.t("UX_DASH_CAMPAIGN"), 8, UX_KIT.GREEN)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 205.0),
		UX_TEXTS.format("UX_DASH_PLANET", [int(summary.get("current_planet", 1)),
			int(summary.get("campaign_total", 128))]), 10, UX_KIT.TEXT)
	UX_KIT.draw_bar(self, Rect2(26.0, 213.0, 248.0, 10.0), float(summary.get("campaign_ratio", 0.0)),
		UX_KIT.GREEN, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 240.0),
		UX_TEXTS.format("UX_DASH_TROPHIES", [int(summary.get("trophies_done", 0)),
			int(summary.get("trophies_total", 5))]), 8, UX_KIT.MUTED)
	UX_KIT.draw_bar(self, Rect2(26.0, 245.0, 248.0, 6.0), float(summary.get("trophies_ratio", 0.0)),
		UX_KIT.AMBER, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)


func _draw_resources_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 264.0, 272.0, 150.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(26.0, 282.0), UX_TEXTS.t("UX_DASH_RESOURCES"), 8, UX_KIT.AMBER)
	var chips := [
		["crystal", "UX_DASH_CRYSTALS", str(int(summary.get("crystals", 0))), UX_KIT.AMBER],
		["crystal", "UX_DASH_RGB_R", str(int(summary.get("crystals_r", 0))), UX_KIT.CRYSTAL_R],
		["crystal", "UX_DASH_RGB_G", str(int(summary.get("crystals_g", 0))), UX_KIT.CRYSTAL_G],
		["crystal", "UX_DASH_RGB_B", str(int(summary.get("crystals_b", 0))), UX_KIT.CRYSTAL_B],
		["capacity", "UX_DASH_CONTAINERS", str(int(summary.get("containers", 0))), UX_KIT.CYAN],
		["crew", "UX_DASH_ENGINEERS_LABEL", str(int(summary.get("engineers", 0))), UX_KIT.MAGENTA],
	]
	for index in range(chips.size()):
		var chip: Array = chips[index]
		var column := index % 2
		var row := index / 2
		var chip_rect := Rect2(24.0 + float(column) * 128.0, 292.0 + float(row) * 38.0, 124.0, 34.0)
		UX_KIT.draw_chip(self, chip_rect, str(chip[0]), UX_TEXTS.t(str(chip[1])), str(chip[2]), chip[3] as Color)


func _draw_goal_card(text_font: Font) -> void:
	var rect := Rect2(298.0, 54.0, 508.0, 104.0)
	UX_KIT.draw_panel(self, rect, Color(0.06, 0.075, 0.1, 0.96), Color(1.0, 0.8, 0.0, 0.55), 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(312.0, 72.0), UX_TEXTS.t("UX_DASH_GOAL"), 8, UX_KIT.AMBER)
	if _top_objective.is_empty():
		UX_KIT.draw_wrapped(self, text_font, Vector2(312.0, 94.0), UX_TEXTS.t("UX_OBJ_NONE"),
			10, UX_KIT.GREEN, 470.0, 2, 13.0)
		return
	UX_KIT.draw_text(self, text_font, Vector2(312.0, 91.0),
		UX_KIT.fit_text(text_font, UX_TEXTS.t(str(_top_objective.get("title_key", ""))), 360.0, 12),
		12, UX_KIT.TEXT)
	UX_KIT.draw_wrapped(self, text_font, Vector2(312.0, 105.0),
		UX_TEXTS.t(str(_top_objective.get("desc_key", ""))), 8, UX_KIT.MUTED, 360.0, 2, 10.0)
	UX_KIT.draw_bar(self, Rect2(312.0, 128.0, 360.0, 8.0), float(_top_objective.get("ratio", 0.0)),
		UX_KIT.AMBER, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	var progress := int(_top_objective.get("progress", 0))
	var target := int(_top_objective.get("target", 1))
	var percent := int(round(float(_top_objective.get("ratio", 0.0)) * 100.0))
	UX_KIT.draw_text(self, text_font, Vector2(312.0, 148.0),
		"%d / %d  ·  %d%%" % [progress, target, percent], 8, UX_KIT.MUTED)


func _draw_alerts_card(text_font: Font) -> void:
	var rect := Rect2(298.0, 166.0, 508.0, 96.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(312.0, 184.0), UX_TEXTS.t("UX_DASH_ACTIONS"), 8, UX_KIT.CYAN)
	if alerts.size() > 3:
		UX_KIT.draw_text(self, text_font, Vector2(620.0, 184.0),
			UX_TEXTS.format("UX_DASH_ALERT_MORE", [alerts.size() - 3]), 8, UX_KIT.AMBER,
			172.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if alerts.is_empty():
		UX_KIT.draw_text(self, text_font, Vector2(312.0, 210.0), UX_TEXTS.t("UX_DASH_NO_ALERT"), 9, UX_KIT.MUTED)
		return
	var shown := mini(alerts.size(), 3)
	for index in range(shown):
		var alert: Dictionary = alerts[index]
		var y := 204.0 + float(index) * 20.0
		var accent := UX_KIT.AMBER if index == 0 else UX_KIT.CYAN
		UX_KIT.draw_icon(self, str(alert.get("icon", "star")), Vector2(320.0, y - 3.0), 6.0, accent)
		var args: Array = alert.get("args", [])
		var text := UX_TEXTS.format(str(alert.get("text_key", "")), args)
		UX_KIT.draw_text(self, text_font, Vector2(334.0, y),
			UX_KIT.fit_text(text_font, text, 456.0, 9), 9, UX_KIT.TEXT)


func _draw_quick_card(text_font: Font) -> void:
	var rect := Rect2(298.0, 270.0, 508.0, 196.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(312.0, 286.0), UX_TEXTS.t("UX_DASH_QUICK"), 8, UX_KIT.CYAN)
