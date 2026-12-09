@tool
extends Control
## Aperçu éditeur de la scène `settings` : dessine le vrai overlay sous les
## nœuds du layout, pour que les zones soient éditables à la souris.
##
## Le nœud `SettingsLayout` de `scenes/settings.tscn` porte ce script ; en jeu,
## `SettingsScreen` crée son propre overlay et cache ce layout, donc un seul
## overlay tourne et le rendu ne change pas. Même motif que
## `hangar_hud_layout.gd`, qui en est le modèle.

@export var preview_settings := true:
	set(value):
		preview_settings = value
		_refresh()

var _preview: SettingsOverlay = null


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
	if not preview_settings:
		_remove_preview()
		return
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_settings_layout(self, false)


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = SettingsOverlay.new()
	_preview.name = "SettingsPreview"
	# L'aperçu ne doit jamais capter les clics de l'éditeur.
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)


func _remove_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.queue_free()
	_preview = null