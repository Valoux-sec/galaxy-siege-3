@tool
extends Control
## Aperçu éditeur de la scène `shop` : dessine le vrai overlay sous
## les nœuds du layout, pour que les zones soient éditables à la souris.
##
## Le nœud `shopLayout` de `scenes/shop.tscn` porte ce script ;
## en jeu, l'écran crée son propre overlay et cache ce layout, donc un seul
## overlay tourne et le rendu ne change pas. Même motif que
## `hangar_hud_layout.gd`, qui en est le modèle.

@export var preview_shop := true:
	set(value):
		preview_shop = value
		_refresh()

var _preview: ShopOverlay = null


func _ready() -> void:
	_refresh()


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(false)


func _exit_tree() -> void:
	_remove_preview()


func _refresh() -> void:
	if not Engine.is_editor_hint():
		return
	if not preview_shop:
		_remove_preview()
		return
	_ensure_preview()
	if _preview == null:
		return
	_connect_elements()
	_preview.sync_shop_layout(self, false)
	_redraw_preview()


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = ShopOverlay.new()
	_preview.name = "Preview"
	# L'aperçu ne doit jamais capter les clics de l'éditeur.
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)


func _connect_elements() -> void:
	if not item_rect_changed.is_connected(_on_element_rect_changed):
		item_rect_changed.connect(_on_element_rect_changed)
	for element_value in get_children():
		var element := element_value as Control
		if element == null:
			continue
		if not element.item_rect_changed.is_connected(_on_element_rect_changed):
			element.item_rect_changed.connect(_on_element_rect_changed)


func _on_element_rect_changed() -> void:
	if not Engine.is_editor_hint() or _preview == null:
		return
	_preview.sync_shop_layout(self, false)
	_redraw_preview()


func _redraw_preview() -> void:
	if _preview == null or not is_instance_valid(_preview):
		return
	_preview.queue_redraw()
	for child in _preview.get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()
		for grandchild in child.get_children():
			if grandchild is CanvasItem:
				(grandchild as CanvasItem).queue_redraw()


func _remove_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
