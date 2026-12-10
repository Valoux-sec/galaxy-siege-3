@tool
extends Control
const SCENE_VIEW := preload("res://scripts/viewer/scene_view.gd")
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

var _backdrop: Control = null
var _preview: GameUI = null
var _demo_controller: GameController = null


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
	if not preview_game:
		_remove_preview()
		return
	_ensure_backdrop()
	_ensure_preview()
	if _preview == null:
		return
	_preview.sync_game_hud_layout(self, false)
	if _preview.controller == null:
		if _demo_controller == null:
			_demo_controller = _make_demo_controller()
		_preview.set_controller(_demo_controller)


func _make_demo_controller() -> GameController:
	## Le HUD ne dessine rien sans partie : donner à l'aperçu une partie
	## complète mais jetable, nettoyée avec le preview.
	var catalog := ModuleCatalog.new()
	var state := ShipState.create_demo(catalog)
	var controller := GameController.new()
	controller.setup(state, 0, 0, true)
	return controller


func _ensure_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		return
	_preview = GameUI.new()
	_preview.name = "Preview"
	# L'aperçu ne doit jamais capter les clics de l'éditeur.
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)


func _remove_preview() -> void:
	if _demo_controller != null:
		var effects := _demo_controller.effects
		_demo_controller.cleanup()
		if effects != null and not effects.is_inside_tree():
			effects.free()
		_demo_controller = null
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
	_backdrop.set("scene_name", "level1")
	if _backdrop.has_method("set_scene"):
		_backdrop.call("set_scene", "level1")


func _remove_backdrop() -> void:
	if _backdrop != null and is_instance_valid(_backdrop):
		_backdrop.queue_free()
	_backdrop = null
