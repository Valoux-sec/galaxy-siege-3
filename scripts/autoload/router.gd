extends Node
## Routeur minimal : une route -> une PackedScene, instanciée dans un hôte.
##
## Étape 1 : une seule route réelle (`viewer`) ; `render` sert au mode CLI.
## Les écrans futurs (hangar, carte, boutique, mission) s'enregistreront ici
## sans modifier les appelants.

signal route_changed(route: String, params: Dictionary)
signal route_failed(route: String, reason: String)

const ROUTES := {
	"viewer": "res://scenes/viewer.tscn",
	"render": "res://scenes/render.tscn",
	"generators": "res://scenes/generator_lab.tscn",
	"hangar": "res://scenes/hangar.tscn",
	"map": "res://scenes/map.tscn",
	"shop": "res://scenes/shop.tscn",
	"game": "res://scenes/game.tscn",
}

var current_route := ""
var current_screen: Node = null
var history: Array[String] = []

var _host: Node = null


func set_host(host: Node) -> void:
	_host = host


func goto(route: String, params: Dictionary = {}) -> bool:
	if _host == null:
		_fail(route, "aucun hôte (set_host non appelé)")
		return false
	if not ROUTES.has(route):
		_fail(route, "route inconnue")
		return false
	var packed := load(str(ROUTES[route])) as PackedScene
	if packed == null:
		_fail(route, "scène introuvable : %s" % ROUTES[route])
		return false

	if current_screen != null:
		_host.remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null

	var screen := packed.instantiate()
	_host.add_child(screen)
	current_screen = screen
	current_route = route
	history.append(route)

	if screen.has_method("setup"):
		screen.call("setup", params)

	route_changed.emit(route, params)
	return true


func back() -> bool:
	if history.size() < 2:
		return false
	history.pop_back()
	var previous := str(history.pop_back())
	return goto(previous)


func _fail(route: String, reason: String) -> void:
	push_error("[Router] %s : %s" % [route, reason])
	route_failed.emit(route, reason)
