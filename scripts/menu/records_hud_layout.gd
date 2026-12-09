@tool
extends Control
const SCENE_VIEW := preload("res://scripts/viewer/scene_view.gd")
## Aperçu éditeur de la scène `recordsRoom` : dessine le vrai overlay
## sous les nœuds du layout, pour que les zones soient éditables à la
## souris dans l'éditeur.
##
## Le nœud `RecordsLayout` de `scenes/records.tscn` porte ce
## script ; en jeu, l'écran crée son propre overlay et cache ce layout,
## donc un seul overlay tourne et le rendu ne change pas. Même motif que
## `hangar_hud_layout.gd`, qui en est le modèle.

@export var preview_records_room := true:
	set(value):
		preview_records_room = value
		_refresh()

var _backdrop: Control = null
var _preview: RecordsOverlay = null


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
	if not preview_records_room:
		_remove_preview()
		return
	_ensure_backdrop()
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_records_layout(self, false)


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = RecordsOverlay.new()
	_preview.name = "Preview"
	# L'aperçu ne doit jamais capter les clics de l'éditeur.
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)


func _remove_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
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
	_backdrop.set("scene_name", "recordsRoom")
	if _backdrop.has_method("set_scene"):
		_backdrop.call("set_scene", "recordsRoom")


func _remove_backdrop() -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = null
