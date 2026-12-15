@tool
extends Control
const BACKDROP := preload("res://scripts/menu/details_backdrop.gd")
## Aperçu éditeur de la scène `details` : dessine le vrai overlay sous
## les nœuds du layout, pour que les zones soient éditables à la souris.
##
## Le nœud `detailsLayout` de `scenes/details.tscn` porte ce script ;
## en jeu, l'écran crée son propre overlay et cache ce layout, donc un seul
## overlay tourne et le rendu ne change pas. Même motif que
## `hangar_hud_layout.gd`, qui en est le modèle.

@export var preview_details := true:
	set(value):
		preview_details = value
		_refresh()

var _backdrop: Control = null
var _preview: DetailsOverlay = null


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
	if not preview_details:
		_remove_preview()
		_remove_backdrop()
		return
	_ensure_backdrop()
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_details_layout(self, false)


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = DetailsOverlay.new()
	_preview.name = "Preview"
	add_child(_preview)
	# `_ready()` remet le filtre à STOP : on l'ignore après l'ajout pour que
	# l'aperçu ne capte jamais les clics de l'éditeur.
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _remove_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null


func _ensure_backdrop() -> void:
	## Le décor de la scène, sous les nœuds éditables : sans lui, l'éditeur
	## ne montre que les zones vides et on ne voit pas ce qu'on décale.
	if _backdrop != null and is_instance_valid(_backdrop):
		return
	_backdrop = BACKDROP.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.size = Vector2(App.STAGE_SIZE)
	add_child(_backdrop)
	# Dessiné le plus bas : derrière les nœuds du layout et leur aperçu.
	move_child(_backdrop, 0)


func _remove_backdrop() -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = null
