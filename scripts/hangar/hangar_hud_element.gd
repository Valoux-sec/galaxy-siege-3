@tool
extends Control
## Guide d'un élément du HUD, dessiné par le nœud lui-même : cliquer sur la
## boîte sélectionne l'élément, pas un enfant. L'aperçu @tool du HudLayout
## masque ce guide quand le vrai HUD est dessiné.

@export var guide_color := Color(0.44, 0.94, 0.78, 0.12):
	set(value):
		guide_color = value
		queue_redraw()

@export var show_guide := true:
	set(value):
		show_guide = value
		queue_redraw()


func set_guide_visible(value: bool) -> void:
	show_guide = value


func _ready() -> void:
	if Engine.is_editor_hint():
		item_rect_changed.connect(queue_redraw)
		queue_redraw()


func _draw() -> void:
	if not Engine.is_editor_hint() or not show_guide:
		return
	draw_rect(Rect2(Vector2.ZERO, size), guide_color, true)
	draw_rect(Rect2(Vector2.ZERO, size),
		Color(0.44, 0.94, 0.78, 0.35), false, 1.0)
