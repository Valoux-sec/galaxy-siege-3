extends SceneTree

var drawn := 0
var panel_calls := 0


func _initialize() -> void:
	var probe := Control.new()
	probe.size = Vector2(100, 100)
	probe.draw.connect(func() -> void: drawn += 1)
	root.add_child(probe)
	probe.queue_redraw()
	await process_frame
	await process_frame
	print("DRAW_PROBE drawn=", drawn)
	quit()
