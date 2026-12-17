extends Control
## Écran de progression : campagne, vaisseau, trophées, technologies
## débloquées, étapes clés et objectifs. Chaque barre affiche valeur actuelle,
## cible, pourcentage et prochaine étape, avec une animation Tween discrète.

signal back_requested
signal objectives_requested
signal tutorial_requested

const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const UX_THEME := preload("res://scripts/ux/ux_theme.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")
const ACTION_BUTTON := preload("res://scripts/ux/ux_action_button.gd")
const TOOLTIP_LAYER := preload("res://scripts/ux/tooltip_layer.gd")

const STAGE := Vector2(820.0, 480.0)

var state: ShipState = null
var summary: Dictionary = {}
var _buttons: Dictionary = {}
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
	## Le bouton Objectifs est l'action la plus utile apres la lecture.
	if _render_mode or not is_inside_tree():
		return
	var target := _buttons.get("objectives", null) as Button
	if target == null or target.focus_mode == Control.FOCUS_NONE:
		target = _buttons.get("back", null) as Button
	if target == null or target.focus_mode == Control.FOCUS_NONE:
		return
	_suppress_focus_tip = true
	target.grab_focus()
	_suppress_focus_tip = false


func set_state(state_value: ShipState) -> void:
	state = state_value
	_refresh()


func get_summary() -> Dictionary:
	return summary


func get_button(key: String) -> Button:
	return _buttons.get(key, null) as Button


func buttons() -> Dictionary:
	return _buttons


func get_tooltip_layer() -> Control:
	return _tooltip_layer


func hide_tooltip() -> void:
	if _tooltip_layer != null:
		_tooltip_layer.call("hide_tip")


func get_ratios() -> Dictionary:
	var done := int(summary.get("objectives_done", 0))
	var total := maxi(1, int(summary.get("objectives_total", 1)))
	return {
		"campaign": float(summary.get("campaign_ratio", 0.0)),
		"ship": float(summary.get("ship_ratio", 0.0)),
		"trophies": float(summary.get("trophies_ratio", 0.0)),
		"tech": float(summary.get("tech_ratio", 0.0)),
		"objectives": clampf(float(done) / float(total), 0.0, 1.0),
		"milestones": clampf(float(int(summary.get("milestones_done", 0)))
			/ float(maxi(1, int(summary.get("milestones_total", 1)))), 0.0, 1.0),
	}


func _build_buttons() -> void:
	if not _buttons.is_empty():
		return
	var specs := [
		["back", "back", "UX_BACK", UX_KIT.CYAN],
		["objectives", "star", "UX_OBJECTIVES", UX_KIT.AMBER],
		["tutorial", "crew", "UX_TUTORIAL", UX_KIT.CYAN],
	]
	for spec in specs:
		var key := str(spec[0])
		var button := ACTION_BUTTON.new()
		button.name = "Btn_" + key
		button.text = UX_TEXTS.t(str(spec[2]))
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
	_place("objectives", Rect2(134.0, 438.0, 140.0, 32.0))
	_place("tutorial", Rect2(282.0, 438.0, 150.0, 32.0))


func _place(key: String, rect: Rect2) -> void:
	var button := _buttons.get(key, null) as Button
	if button == null:
		return
	button.position = rect.position
	button.size = rect.size


func _refresh() -> void:
	summary = GUIDE_MODEL.progression_summary(state)
	if _buttons.has("back"):
		(_buttons["back"] as Button).text = UX_TEXTS.t("UX_BACK")
	if _buttons.has("objectives"):
		(_buttons["objectives"] as Button).text = UX_TEXTS.t("UX_OBJECTIVES")
	if _buttons.has("tutorial"):
		(_buttons["tutorial"] as Button).text = UX_TEXTS.t("UX_TUTORIAL")
	queue_redraw()


func _on_language_changed(_language: String) -> void:
	_refresh()


func _on_button_pressed(key: String) -> void:
	if _render_mode:
		return
	if key == "back":
		back_requested.emit()
	elif key == "objectives":
		objectives_requested.emit()
	elif key == "tutorial":
		tutorial_requested.emit()


func _on_button_hover(key: String) -> void:
	if _render_mode or _suppress_focus_tip or _tooltip_layer == null:
		return
	var button := _buttons.get(key, null) as Button
	if button == null:
		return
	_tooltip_layer.call("show_tip", key, Rect2(button.position, button.size))


func _on_button_unhover() -> void:
	hide_tooltip()


func _animate_bars() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_bar_progress = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "_bar_progress", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	UX_KIT.draw_backdrop(self, UX_KIT.GREEN, 20261217)
	var text_font := UX_KIT.font()
	_draw_header(text_font)
	_draw_campaign_card(text_font)
	_draw_ship_card(text_font)
	_draw_trophies_card(text_font)
	_draw_objectives_card(text_font)
	_draw_tech_card(text_font)
	_draw_milestones_card(text_font)
	draw_line(Vector2(14.0, 432.0), Vector2(806.0, 432.0), Color(0.2, 0.4, 0.55, 0.4), 1.0)


func _draw_header(text_font: Font) -> void:
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 27.0), UX_TEXTS.t("UX_PROGRESS_TITLE"), 16, UX_KIT.CYAN)
	UX_KIT.draw_text(self, text_font, Vector2(16.0, 41.0), UX_TEXTS.t("UX_PROGRESS_SUBTITLE"), 8, UX_KIT.MUTED)
	UX_KIT.draw_text(self, text_font, Vector2(484.0, 30.0),
		UX_TEXTS.format("UX_PROG_SCORE", [int(summary.get("score", 0)), int(summary.get("tries", 0))]),
		8, UX_KIT.MUTED, 320.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_campaign_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 54.0, 386.0, 92.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 72.0), UX_TEXTS.t("UX_PROG_CAMPAIGN"), 8, UX_KIT.GREEN)
	var total := int(summary.get("campaign_total", 128))
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 90.0),
		UX_TEXTS.format("UX_PROG_CAMPAIGN_DESC", [int(summary.get("current_planet", 1)), total]), 11, UX_KIT.TEXT)
	UX_KIT.draw_bar(self, Rect2(28.0, 98.0, 358.0, 12.0), float(summary.get("campaign_ratio", 0.0)),
		UX_KIT.GREEN, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	var done := int(summary.get("campaign_done", 0)) >= total
	var next_text := UX_TEXTS.t("UX_PROG_CAMPAIGN_DONE") if done else UX_TEXTS.format("UX_PROG_CAMPAIGN_NEXT", [int(summary.get("next_planet", 1))])
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 128.0), UX_KIT.fit_text(text_font, next_text, 300.0, 8), 8,
		UX_KIT.GREEN if done else UX_KIT.AMBER)
	UX_KIT.draw_text(self, text_font, Vector2(326.0, 128.0),
		"%d%%" % int(round(float(summary.get("campaign_ratio", 0.0)) * 100.0)), 8, UX_KIT.MUTED, 60.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_ship_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 154.0, 386.0, 92.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 172.0), UX_TEXTS.t("UX_PROG_SHIP"), 8, UX_KIT.CYAN)
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 190.0),
		UX_TEXTS.format("UX_PROG_SHIP_DESC", [int(summary.get("ship_level", 1)), int(summary.get("ship_max", 10))]), 11, UX_KIT.TEXT)
	UX_KIT.draw_bar(self, Rect2(28.0, 198.0, 358.0, 12.0), float(summary.get("ship_ratio", 0.0)),
		UX_KIT.CYAN, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	var next_text := UX_TEXTS.t("UX_PROG_SHIP_MAX")
	if not bool(summary.get("ship_maxed", false)):
		var cost := int(summary.get("ship_next_cost", 0))
		next_text = UX_TEXTS.format("UX_PROG_SHIP_NEXT", [cost, int(summary.get("crystals", 0)), cost])
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 228.0), UX_KIT.fit_text(text_font, next_text, 300.0, 8), 8,
		UX_KIT.GREEN if bool(summary.get("ship_maxed", false)) else (UX_KIT.AMBER if bool(summary.get("ship_affordable", false)) else UX_KIT.MUTED))
	UX_KIT.draw_text(self, text_font, Vector2(326.0, 228.0),
		"%d%%" % int(round(float(summary.get("ship_ratio", 0.0)) * 100.0)), 8, UX_KIT.MUTED, 60.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_trophies_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 254.0, 386.0, 92.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 272.0), UX_TEXTS.t("UX_PROG_TROPHIES"), 8, UX_KIT.AMBER)
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 290.0),
		UX_TEXTS.format("UX_PROG_TROPHIES_DESC", [int(summary.get("trophies_done", 0)), int(summary.get("trophies_total", 5))]), 11, UX_KIT.TEXT)
	UX_KIT.draw_bar(self, Rect2(28.0, 298.0, 358.0, 12.0), float(summary.get("trophies_ratio", 0.0)),
		UX_KIT.AMBER, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	var next_trophy: Dictionary = summary.get("trophy_next", {})
	var next_text := UX_TEXTS.t("UX_PROG_TROPHY_ALL")
	if not next_trophy.is_empty():
		next_text = UX_TEXTS.format("UX_PROG_TROPHY_NEXT", [str(next_trophy.get("title", "")),
			int(next_trophy.get("progress", 0)), int(next_trophy.get("target", 1))])
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 328.0), UX_KIT.fit_text(text_font, next_text, 300.0, 8), 8,
		UX_KIT.GREEN if next_trophy.is_empty() else UX_KIT.AMBER)
	UX_KIT.draw_text(self, text_font, Vector2(326.0, 328.0),
		"%d%%" % int(round(float(summary.get("trophies_ratio", 0.0)) * 100.0)), 8, UX_KIT.MUTED, 60.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_objectives_card(text_font: Font) -> void:
	var rect := Rect2(14.0, 354.0, 386.0, 72.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 372.0), UX_TEXTS.t("UX_OBJECTIVES"), 8, UX_KIT.AMBER)
	var done := int(summary.get("objectives_done", 0))
	var total := int(summary.get("objectives_total", 0))
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 390.0),
		UX_TEXTS.format("UX_PROG_OBJECTIVES", [done, total]), 10, UX_KIT.TEXT)
	var ratio := clampf(float(done) / float(maxi(1, total)), 0.0, 1.0)
	UX_KIT.draw_bar(self, Rect2(28.0, 398.0, 358.0, 10.0), ratio, UX_KIT.AMBER,
		Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	var top := GUIDE_MODEL.top_objective(state)
	var line := UX_TEXTS.t("UX_OBJ_NONE") if top.is_empty() else UX_TEXTS.t(str(top.get("title_key", "")))
	UX_KIT.draw_text(self, text_font, Vector2(28.0, 420.0), UX_KIT.fit_text(text_font, line, 358.0, 8), 8,
		UX_KIT.GREEN if top.is_empty() else UX_KIT.MUTED)


func _draw_tech_card(text_font: Font) -> void:
	var rect := Rect2(414.0, 54.0, 392.0, 168.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(428.0, 72.0), UX_TEXTS.t("UX_PROG_TECH"), 8, UX_KIT.CYAN)
	UX_KIT.draw_text(self, text_font, Vector2(428.0, 88.0),
		UX_TEXTS.format("UX_PROG_TECH_DESC", [int(summary.get("tech_unlocked", 0)), int(summary.get("tech_total", 0))]), 9, UX_KIT.TEXT)
	UX_KIT.draw_bar(self, Rect2(428.0, 94.0, 364.0, 8.0), float(summary.get("tech_ratio", 0.0)),
		UX_KIT.CYAN, Color(0.04, 0.08, 0.13, 0.95), _bar_progress)
	var tech: Array = summary.get("tech", [])
	for index in range(tech.size()):
		var entry: Dictionary = tech[index]
		var column := index % 2
		var row := index / 2
		var x := 428.0 + float(column) * 184.0
		var y := 120.0 + float(row) * 15.0
		var unlocked := bool(entry.get("unlocked", false))
		var color := UX_KIT.TEXT if unlocked else UX_KIT.DIM
		UX_KIT.draw_text(self, text_font, Vector2(x, y),
			UX_KIT.fit_text(text_font, str(entry.get("name", "")), 128.0, 8), 8, color)
		var level_text := "—" if not unlocked else UX_TEXTS.format("UX_PROG_TECH_LEVEL_SHORT", [int(entry.get("level", 0))])
		UX_KIT.draw_text(self, text_font, Vector2(x + 130.0, y), level_text, 8,
			UX_KIT.CYAN if unlocked else UX_KIT.DIM, 52.0, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_milestones_card(text_font: Font) -> void:
	var rect := Rect2(414.0, 230.0, 392.0, 196.0)
	UX_KIT.draw_panel(self, rect, UX_KIT.BG_PANEL, UX_KIT.BORDER, 10, true)
	UX_KIT.draw_text(self, text_font, Vector2(428.0, 248.0), UX_TEXTS.t("UX_PROG_STEPS"), 8, UX_KIT.GREEN)
	var milestones: Array = summary.get("milestones", [])
	for index in range(milestones.size()):
		var entry: Dictionary = milestones[index]
		var column := index % 2
		var row := index / 2
		var x := 428.0 + float(column) * 186.0
		var y := 260.0 + float(row) * 40.0
		var done := bool(entry.get("done", false))
		var accent := UX_KIT.GREEN if done else UX_KIT.DIM
		UX_KIT.draw_check(self, Vector2(x + 8.0, y + 10.0), 7.0, done, accent)
		var title := UX_TEXTS.t(str(entry.get("title_key", "")))
		UX_KIT.draw_wrapped(self, text_font, Vector2(x + 22.0, y + 8.0), title, 8,
			UX_KIT.TEXT if done else UX_KIT.MUTED, 158.0, 2, 10.0)
		UX_KIT.draw_text(self, text_font, Vector2(x + 22.0, y + 30.0),
			"%d / %d" % [int(entry.get("progress", 0)), int(entry.get("target", 1))], 7, accent)
