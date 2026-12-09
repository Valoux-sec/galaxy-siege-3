extends Node
## Routeur minimal : une route -> une PackedScene, instanciée dans un hôte.
##
## Étape 1 : une seule route réelle (`viewer`) ; `render` sert au mode CLI.
## Les écrans futurs (hangar, carte, boutique, mission) s'enregistreront ici
## sans modifier les appelants.

signal route_changed(route: String, params: Dictionary)
signal route_failed(route: String, reason: String)

const ROUTES := {
	"main_menu": "res://scenes/main_menu.tscn",
	"trophies": "res://scenes/trophies.tscn",
	"winroom": "res://scenes/winroom.tscn",
	"details": "res://scenes/details.tscn",
	"craft": "res://scenes/craft.tscn",
	"records": "res://scenes/records.tscn",
	"viewer": "res://scenes/viewer.tscn",
	"render": "res://scenes/render.tscn",
	"generators": "res://scenes/generator_lab.tscn",
	"modules": "res://scenes/module_lab.tscn",
	"hangar": "res://scenes/hangar.tscn",
	"map": "res://scenes/map.tscn",
	"farm": "res://scenes/farm.tscn",
	"shop": "res://scenes/shop.tscn",
	"settings": "res://scenes/settings.tscn",
	"game": "res://scenes/game.tscn",
}

var current_route := ""
var current_screen: Node = null
var history: Array[String] = []

var _host: Node = null
var _transition: ColorRect = null
var _transition_token := 0
const MAX_HISTORY := 32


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
	if history.size() > MAX_HISTORY:
		history.pop_front()

	if screen.has_method("setup"):
		screen.call("setup", params)

	_play_transition()
	route_changed.emit(route, params)
	return true


func back() -> bool:
	if history.size() < 2:
		return false
	history.pop_back()
	var previous := str(history.pop_back())
	return goto(previous)


func _play_transition() -> void:
	if _host == null or not (_host is Control):
		return
	if _transition == null:
		_transition = ColorRect.new()
		_transition.color = Color(0.015, 0.02, 0.035, 1.0)
		_transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transition.z_index = 1000
		(_host as Control).add_child(_transition)
		_transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# L'APK utilise un voile de fondu entre les scènes. On conserve le même
	# principe sans retarder le changement d'écran demandé par le routeur.
	_transition_token += 1
	var token := _transition_token
	_transition.visible = true
	_transition.modulate.a = 1.0
	_transition.move_to_front()
	var tween := _transition.create_tween()
	tween.tween_property(_transition, "modulate:a", 0.0, 0.28)
	tween.tween_callback(func() -> void:
		if token == _transition_token:
			_transition.visible = false)


func _fail(route: String, reason: String) -> void:
	push_error("[Router] %s : %s" % [route, reason])
	route_failed.emit(route, reason)
