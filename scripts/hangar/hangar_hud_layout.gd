@tool
class_name HangarHudLayout
extends Control
## Aperçu éditeur du HUD du hangar : dessine le vrai overlay sous les nœuds
## du layout. Le nœud `HudLayout` de `scenes/hangar.tscn` porte ce script ;
## en jeu, `HangarScreen` crée son propre overlay et cache ce layout.

@export var preview_hud := true:
	set(value):
		preview_hud = value
		_refresh()

var _preview: HangarOverlay = null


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
	_set_guides_visible(not preview_hud)
	if not preview_hud:
		_remove_preview()
		return
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_hud_layout(self, false)
	_redraw_preview()


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_connect_elements()
		return
	var host := get_parent()
	if host == null:
		return
	var catalog := ModuleCatalog.new()
	var demo := ShipState.create_demo(catalog)
	demo.engineers = 4
	demo.containers.append(1)
	var selected := ""
	var ship_modules := demo.get_ship_modules()
	if not ship_modules.is_empty():
		selected = (ship_modules[0] as ShipModule).id
	_preview = HangarOverlay.new()
	_preview.name = "HudPreview"
	_preview.size = size
	_preview.set_render_mode(true)
	_preview.set_state(demo, selected)
	_preview.sync_hud_layout(self, false)
	_preview.ready.connect(_on_preview_ready)
	# Le root est encore en train de construire ses enfants quand `_ready`
	# s'exécute : l'ajout différé évite « parent is busy setting up children ».
	host.add_child.call_deferred(_preview, false, Node.INTERNAL_MODE_BACK)


func _on_preview_ready() -> void:
	if _preview == null:
		return
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.set_process(false)
	for child in _preview.get_children():
		child.set_process(false)
		for grandchild in child.get_children():
			grandchild.set_process(false)
	_connect_elements()
	_redraw_preview()


func _remove_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null


func _set_guides_visible(value: bool) -> void:
	for element_value in get_children():
		var element := element_value as Control
		if element == null:
			continue
		if element.has_method("set_guide_visible"):
			element.call("set_guide_visible", value)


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
	_preview.sync_hud_layout(self, false)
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
