@tool
class_name HangarHudLayout
extends Control
## Aperçu éditeur du HUD du hangar : dessine le vrai overlay sous les nœuds
## du layout. Le nœud `HudPreview` de `scenes/hangar.tscn` porte l'overlay ;
## en jeu, il reste masqué et `HangarScreen` crée son propre overlay.

@export var preview_hud := true:
	set(value):
		preview_hud = value
		_refresh()

const PREVIEW_NAME := "HudPreview"

var _preview: HangarOverlay = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		var preview := _find_preview()
		if preview != null:
			preview.visible = false
			preview.queue_free()
		return
	_refresh()


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(false)


func _exit_tree() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.visible = false
	_preview = null


func _find_preview() -> HangarOverlay:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null(PREVIEW_NAME) as HangarOverlay


func _refresh() -> void:
	if not Engine.is_editor_hint():
		return
	_set_guides_visible(not preview_hud)
	if not preview_hud:
		if _preview != null and is_instance_valid(_preview):
			_preview.visible = false
		return
	_ensure_preview()
	if _preview == null:
		return
	_preview.visible = true
	_preview.sync_hud_layout(self, false)
	_redraw_preview()


func _ensure_preview() -> void:
	if _preview == null or not is_instance_valid(_preview):
		_preview = _find_preview()
	if _preview == null:
		return
	if _preview.state == null:
		var catalog := ModuleCatalog.new()
		var demo := ShipState.create_demo(catalog)
		demo.engineers = 4
		demo.containers.append(1)
		var selected := ""
		var ship_modules := demo.get_ship_modules()
		if not ship_modules.is_empty():
			selected = (ship_modules[0] as ShipModule).id
		_preview.set_state(demo, selected)
		_preview.set_render_mode(true)
	_preview.size = size
	_preview.position = Vector2.ZERO
	_preview.z_index = 1
	_connect_elements()
	if _preview.is_node_ready():
		_stop_preview(_preview)
	elif not _preview.ready.is_connected(_on_preview_ready):
		_preview.ready.connect(_on_preview_ready, CONNECT_ONE_SHOT)
	_redraw_preview()


func _on_preview_ready() -> void:
	if _preview == null or not is_instance_valid(_preview):
		return
	_stop_preview(_preview)
	_redraw_preview()


func _stop_preview(preview: HangarOverlay) -> void:
	## L'aperçu est une image fixe : il ne prend ni la souris ni le temps.
	## `HangarOverlay._ready` remet ces valeurs, d'où l'appel après `ready`.
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.set_process(false)
	for child in preview.get_children():
		child.set_process(false)
		for grandchild in child.get_children():
			grandchild.set_process(false)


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
