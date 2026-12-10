@tool
extends Control
## Aperçu éditeur de la scène `craft` (l'atelier).
##
## Le nœud `CraftLayout` de `scenes/craft.tscn` porte ce script ; en jeu,
## `CraftScreen` crée son propre overlay et cache ce layout, donc un seul
## overlay tourne et le rendu ne change pas. Même motif que
## `hangar_hud_layout.gd`, qui en est le modèle.
##
## Craft est le dernier écran : son overlay exposait sa géométrie en
## fonctions (`ok_rect()`, `add_rects()`...) et non en static var, donc les
## static var ont été ajoutées en plus, en gardant les fonctions comme
## surcouche pour les tests.

@export var preview_craft := true:
	set(value):
		preview_craft = value
		_refresh()

const SCENE_VIEW := preload("res://scripts/viewer/scene_view.gd")

var _backdrop: Control = null
var _preview: CraftOverlay = null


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
	_ensure_backdrop()
	if not preview_craft:
		_remove_preview()
		return
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_craft_layout(self, false)


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = CraftOverlay.new()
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
	## Le décor de l'atelier, sous les nœuds éditables : sans lui, l'éditeur
	## ne montre que les zones vides et on ne voit pas ce qu'on décale.
	if _backdrop != null and is_instance_valid(_backdrop):
		return
	_backdrop = SCENE_VIEW.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	# Dessiné le plus bas : derrière les nœuds du layout et leur aperçu.
	move_child(_backdrop, 0)
	_backdrop.set("scene_name", "craft")
	if _backdrop.has_method("set_scene"):
		_backdrop.call("set_scene", "craft")


func _remove_backdrop() -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = null
