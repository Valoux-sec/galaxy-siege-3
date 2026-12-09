@tool
extends Control
## Aperçu éditeur de la scène `game` : dessine le vrai overlay
## sous les nœuds du layout, pour que les zones soient éditables à la
## souris dans l'éditeur.
##
## Le nœud `GameHudLayout` de `scenes/game.tscn` porte ce
## script ; en jeu, l'écran crée son propre overlay et cache ce layout,
## donc un seul overlay tourne et le rendu ne change pas. Même motif que
## `hangar_hud_layout.gd`, qui en est le modèle.

@export var preview_game := true:
	set(value):
		preview_game = value
		_refresh()

var _preview: GameUI = null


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
	if not preview_game:
		_remove_preview()
		return
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_game_hud_layout(self, false)


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = GameUI.new()
	_preview.name = "Preview"
	# L'aperçu ne doit jamais capter les clics de l'éditeur.
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)


func _remove_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null
