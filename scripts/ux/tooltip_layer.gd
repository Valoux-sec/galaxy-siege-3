extends Control
## Calque d'infobulle au-dessus d'un écran. Ignore la souris : il ne bloque
## jamais les boutons. Affiche le catalogue (à quoi ça sert / quand / avantage).

const UX_KIT := preload("res://scripts/ux/ux_kit.gd")
const TOOLTIPS := preload("res://scripts/ux/tooltip_catalog.gd")

var _key := ""
var _anchor := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = Vector2(App.STAGE_SIZE)
	visible = true


func show_tip(key: String, anchor: Rect2) -> void:
	if not TOOLTIPS.has(key):
		hide_tip()
		return
	_key = key
	_anchor = anchor
	queue_redraw()


func hide_tip() -> void:
	if _key.is_empty():
		return
	_key = ""
	queue_redraw()


func current_key() -> String:
	return _key


func _draw() -> void:
	if _key.is_empty():
		return
	var tip := TOOLTIPS.get_tip(_key)
	if tip.is_empty():
		return
	UX_KIT.draw_tooltip(self, _anchor, tip, size)
