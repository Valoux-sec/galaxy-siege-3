extends Control
## Démo interactive des composants Retro UI
## Lancez avec : godot --path . -- --scene=res://scripts/ui/demo.tscn

const RETRO_UI := preload("res://scripts/ui/components/_init.gd")
const DESIGN := preload("res://scripts/ui/design_system.gd")

var _toast_demo_timer := 0.0


func _ready() -> void:
	RETRO_UI.initialize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Fond avec grille + scanlines
	set_process(true)
	
	_build_demo()


func _process(delta: float) -> void:
	_toast_demo_timer += delta
	if _toast_demo_timer > 8.0:
		_toast_demo_timer = 0.0
		# Démo toasts aléatoires
		var types := [0, 1, 2, 3]
		var msgs := [
			"SYSTEM ONLINE",
			"MODULE INSTALLED",
			"FUEL LOW - REFUEL REQUIRED",
			"ACCESS DENIED - AUTH FAILED"
		]
		var i := randi() % types.size()
		match i:
			0:
				RETRO_UI.toast_info(msgs[i])
			1:
				RETRO_UI.toast_success(msgs[i])
			2:
				RETRO_UI.toast_warning(msgs[i])
			_:
				RETRO_UI.toast_error(msgs[i])


func _draw() -> void:
	# Fond profond
	draw_rect(Rect2(Vector2.ZERO, size), DESIGN.BG_DEEP)
	
	# Grille de fond
	DESIGN.draw_grid_background(self, Rect2(Vector2.ZERO, size), 64.0)
	
	# Overlay CRT
	DESIGN.draw_crt_overlay(self, size)


func _build_demo() -> void:
	var y := 40.0
	var spacing := 120.0
	var panel_w := 500.0
	var center_x := (size.x - panel_w) / 2.0
	
	# Titre principal
	var title_panel := RETRO_UI.create_panel("RETRO UI COMPONENTS DEMO", 1)
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title_panel.position = Vector2(center_x, y)
	title_panel.size = Vector2(panel_w, 80)
	add_child(title_panel)
	y += 90.0
	
	# 1. Boutons
	y = _add_button_section(center_x, y, panel_w)
	y += spacing
	
	# 2. Inputs (Slider, Toggle, Text)
	y = _add_input_section(center_x, y, panel_w)
	y += spacing
	
	# 3. Panels variés
	y = _add_panel_section(center_x, y, panel_w)
	y += spacing
	
	# 4. Toast demo
	y = _add_toast_section(center_x, y, panel_w)
	
	# Footer
	var footer_panel := RETRO_UI.create_panel("PRESS KEYS 1-4 FOR TOASTS  |  ARROWS FOR NAV  |  ESC TO EXIT")
	footer_panel.size = Vector2(panel_w, 40)
	footer_panel.position = Vector2(center_x, size.y - 60)
	add_child(footer_panel)


func _add_button_section(center_x: float, y: float, panel_w: float) -> float:
	var panel := RETRO_UI.create_panel("BUTTONS — PRIMARY / SECONDARY / ACCENT / GHOST / DANGER", 1)
	panel.size = Vector2(panel_w, 100)
	panel.position = Vector2(center_x, y)
	add_child(panel)
	
	var content_rect := panel.get_content_rect()
	var btn_y := content_rect.position.y + 10
	var btn_x := content_rect.position.x + 10
	
	var variants := [0, 1, 2, 3, 4]
	var labels := ["PRIMARY", "SECONDARY", "ACCENT", "GHOST", "DANGER"]
	
	for i in range(variants.size()):
		var btn := RETRO_UI.create_button(labels[i], variants[i])
		btn.position = Vector2(btn_x + i * 95, btn_y)
		btn.size = Vector2(85, 32)
		panel.add_child(btn)
		# Connecter pour démo
		btn.pressed_signal.connect(_on_btn_pressed.bind(labels[i]))
	
	return y + panel.size.y


func _add_input_section(center_x: float, y: float, panel_w: float) -> float:
	var panel := RETRO_UI.create_panel("INPUTS — SLIDER / TOGGLE / TEXT FIELD", 1)
	panel.size = Vector2(panel_w, 140)
	panel.position = Vector2(center_x, y)
	add_child(panel)
	
	var content_rect := panel.get_content_rect()
	var start_y := content_rect.position.y + 10
	var start_x := content_rect.position.x + 10
	
	# Slider
	var slider := RETRO_UI.create_slider("MASTER VOLUME", 0.0, 1.0, 0.7)
	slider.position = Vector2(start_x, start_y)
	slider.size = Vector2(300, 36)
	panel.add_child(slider)
	slider.value_changed.connect(_on_slider_changed.bind("Volume"))
	
	# Toggle
	var toggle := RETRO_UI.create_toggle("AUTO-SAVE", true)
	toggle.position = Vector2(start_x, start_y + 45)
	toggle.size = Vector2(200, 36)
	panel.add_child(toggle)
	toggle.value_changed.connect(_on_toggle_changed.bind("Auto-Save"))
	
	# Text field
	var text_input := RETRO_UI.create_input(0, "PLAYER NAME", "ENTER NAME...")
	text_input.position = Vector2(start_x, start_y + 90)
	text_input.size = Vector2(300, 36)
	panel.add_child(text_input)
	text_input.text_submitted.connect(_on_text_submitted)
	
	return y + panel.size.y


func _add_panel_section(center_x: float, y: float, panel_w: float) -> float:
	var panel := RETRO_UI.create_panel("PANELS — DEFAULT / HIGHLIGHTED / FOCUSED / ERROR", 1)
	panel.size = Vector2(panel_w, 130)
	panel.position = Vector2(center_x, y)
	add_child(panel)
	
	var content_rect := panel.get_content_rect()
	var start_y := content_rect.position.y + 10
	var start_x := content_rect.position.x + 10
	
	var variants := [0, 1, 2, 3]
	var titles := ["DEFAULT PANEL", "HIGHLIGHTED", "FOCUSED", "ERROR STATE"]
	var contents := [
		"Standard panel with subtle corners and border.",
		"Highlighted for important content or hover state.",
		"Focused via keyboard navigation (Tab).",
		"Error state for validation failures."
	]
	
	for i in range(variants.size()):
		var p := RETRO_UI.create_panel(titles[i], variants[i])
		p.position = Vector2(start_x, start_y + i * 30)
		p.size = Vector2(480, 26)
		panel.add_child(p)
	
	return y + panel.size.y


func _add_toast_section(center_x: float, y: float, panel_w: float) -> float:
	var panel := RETRO_UI.create_panel("TOASTS — AUTO DEMO (every 8s) — PRESS 1-4", 1)
	panel.size = Vector2(panel_w, 60)
	panel.position = Vector2(center_x, y)
	add_child(panel)
	
	var content_rect := panel.get_content_rect()
	var hint := Label.new()
	hint.text = "1=INFO  2=SUCCESS  3=WARNING  4=ERROR"
	hint.position = Vector2(content_rect.position.x + 10, content_rect.position.y + 8)
	panel.add_child(hint)
	
	return y + panel.size.y


# --- Callbacks démo ---------------------------------------------------------

func _on_btn_pressed(name: String) -> void:
	RETRO_UI.toast_info("Button pressed: " + name)


func _on_slider_changed(value: float, name: String) -> void:
	# Pas de toast pour chaque changement (trop spam)
	pass


func _on_toggle_changed(value: float, name: String) -> void:
	var state := "ON" if value > 0.5 else "OFF"
	RETRO_UI.toast_success(name + " -> " + state)


func _on_text_submitted(text: String) -> void:
	RETRO_UI.toast_info("Name set: " + text)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				RETRO_UI.toast_info("SYSTEM STATUS: ALL SYSTEMS NOMINAL")
			KEY_2:
				RETRO_UI.toast_success("MISSION COMPLETE: SECTOR CLEARED")
			KEY_3:
				RETRO_UI.toast_warning("SHIELD CAPACITY BELOW 25%")
			KEY_4:
				RETRO_UI.toast_error("CRITICAL FAILURE: HULL BREACH DETECTED")
			KEY_ESCAPE:
				get_tree().quit()