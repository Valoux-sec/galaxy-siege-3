extends Control
## Capture reproductible de l'aperçu ×3 FUEL en 1280 × 720.
## Lancer : godot --path . res://scenes/fuel_preview_capture.tscn

const OUTPUT := "res://docs/renders/modules/fuel-preview-1280x720.png"
const OUTPUT_LEVEL10 := "res://docs/renders/modules/fuel-preview-level10-1280x720.png"
const LAB := preload("res://scripts/viewer/module_lab.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().size = Vector2i(1280, 720)
	await get_tree().process_frame
	var lab: Control = LAB.new()
	# Rendu reproductible : châssis au niveau 1 du vaisseau, sans lire le profil.
	lab.call("setup", {"renderMode": true})
	add_child(lab)
	await get_tree().process_frame
	lab.set("_hover", Vector2i(-1, -1))
	var first := await _capture(lab, Vector2i(4, 0), OUTPUT)
	var second := await _capture(lab, Vector2i(4, 9), OUTPUT_LEVEL10)
	get_tree().quit(0 if first == OK and second == OK else 1)


func _capture(lab: Control, key: Vector2i, output: String) -> Error:
	lab.set("_selected", key)
	lab.call("generate_now")
	lab.call("_refresh")
	for _i in range(3):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(output)
	var error := image.save_png(path)
	print("FUEL_PREVIEW %dx%d %s (%s)" % [image.get_width(),
		image.get_height(), path, error_string(error)])
	return error
