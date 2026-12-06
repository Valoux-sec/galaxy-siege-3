class_name RetroUI
extends RefCounted
## Point d'entrée unique pour tous les composants Retro UI
##
## Usage :
##   var btn := RetroUI.Button.new()
##   var panel := RetroUI.Panel.new()
##   RetroUI.Toast.success("Bienvenue !")

const DESIGN := preload("res://scripts/ui/design_system.gd")
const BUTTON := preload("res://scripts/ui/components/button.gd")
const PANEL := preload("res://scripts/ui/components/panel.gd")
const TOAST := preload("res://scripts/ui/components/toast.gd")
const INPUT := preload("res://scripts/ui/components/input.gd")


static func create_button(text: String = "", variant: int = 0, size: int = 1) -> RetroButton:
	var btn := BUTTON.new()
	btn.text = text
	btn.variant = variant
	btn.size_enum = size
	return btn


static func create_panel(title: String = "", variant: int = 0) -> RetroPanel:
	var p := PANEL.new()
	p.title = title
	p.variant = variant
	return p


static func toast_info(message: String, duration: float = 3.0) -> RetroToast:
	return TOAST.info(message, duration)


static func toast_success(message: String, duration: float = 3.0) -> RetroToast:
	return TOAST.success(message, duration)


static func toast_warning(message: String, duration: float = 4.0) -> RetroToast:
	return TOAST.warning(message, duration)


static func toast_error(message: String, duration: float = 5.0) -> RetroToast:
	return TOAST.error(message, duration)


static func create_input(input_type: int = 0, label: String = "", placeholder: String = "") -> RetroInput:
	var inp := INPUT.new()
	inp.input_type = input_type
	inp.label = label
	inp.placeholder = placeholder
	return inp


static func create_slider(label: String = "", min_val: float = 0.0, max_val: float = 1.0, initial: float = 0.0) -> RetroInput:
	var inp := INPUT.new()
	inp.input_type = RetroInput.InputType.SLIDER
	inp.label = label
	inp.min_value = min_val
	inp.max_value = max_val
	inp.initial_float = initial
	return inp


static func create_toggle(label: String = "", initial: bool = false) -> RetroInput:
	var inp := INPUT.new()
	inp.input_type = RetroInput.InputType.TOGGLE
	inp.label = label
	inp.initial_float = 1.0 if initial else 0.0
	return inp


static func initialize() -> void:
	DESIGN.init()
	print("[RetroUI] Design System initialized - Retro-Gaming Minimalist HD")