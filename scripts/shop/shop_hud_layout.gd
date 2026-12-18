@tool
extends Control
const SCENE_VIEW := preload("res://scripts/viewer/scene_view.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")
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

var _backdrop: Control = null
var _preview: ShopOverlay = null
var _demo_state: ShipState = null


func _ready() -> void:
	_refresh()


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(false)


func _exit_tree() -> void:
	_remove_preview()
	_remove_backdrop()


func _refresh() -> void:
	if not Engine.is_editor_hint():
		return
	_ensure_backdrop()
	if not preview_shop:
		_remove_preview()
		return
	_ensure_backdrop()
	_ensure_preview()
	if _preview == null:
		return
	_connect_elements()
	_preview.sync_shop_layout(self, false)
	if _preview.state == null:
		_demo_state = ShipState.create_demo(ModuleCatalog.new())
		_preview.set_state(_demo_state)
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
		if element == null or element == _preview:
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
	_demo_state = null
	_remove_backdrop()


func _ensure_backdrop() -> void:
	## Le décor de la scène, sous les nœuds éditables : sans lui, l'éditeur
	## ne montre que les zones vides et on ne voit pas ce qu'on décale.
	if _backdrop != null and is_instance_valid(_backdrop):
		return
	_backdrop = SCENE_VIEW.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	# Dessiné le plus bas : derrière les nœuds du layout et leur aperçu.
	move_child(_backdrop, 0)
	_backdrop.set("scene_name", "shop")
	if _backdrop.has_method("set_scene"):
		_backdrop.call("set_scene", "shop")
	if _backdrop.has_method("set_hidden_names"):
		_backdrop.call("set_hidden_names",
			PackedStringArray(SHOP_GEOMETRY.HIDDEN_BASE_NAMES))
	if _backdrop.has_method("set_hidden_self_animations"):
		_backdrop.call("set_hidden_self_animations",
			PackedInt32Array([SHOP_GEOMETRY.TRASH_ICON_ANIMATION]))
	if _backdrop.has_method("set_node_shifts"):
		_backdrop.call("set_node_shifts", {"trash": SHOP_GEOMETRY.SELL_SHIFT})


func _remove_backdrop() -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = null
