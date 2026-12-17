extends Node
## Routeur minimal : une route -> une PackedScene, instanciée dans un hôte.
##
## Étape 1 : une seule route réelle (`viewer`) ; `render` sert au mode CLI.
## Les écrans futurs (hangar, carte, boutique, mission) s'enregistreront ici
## sans modifier les appelants.


const ROUTES := {
	"main_menu": "res://scenes/main_menu.tscn",
	"welcome": "res://scenes/welcome.tscn",
	"dashboard": "res://scenes/dashboard.tscn",
	"progress": "res://scenes/progress.tscn",
	"objectives": "res://scenes/objectives.tscn",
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
## Durée du voile de fondu après le changement d'écran. L'ancien 0,28 s
## ajoutait presque 300 ms de noir perçu à chaque bascule.
const TRANSITION_FADE_SECONDS := 0.16
## Préparation faite une seule fois après le premier écran : les deux
## textures de fond teintées (l1/l2) sont calculées sur des threads d'image.
## Aucun chargement de scène en arrière-plan : un `load_threaded_request`
## encore actif retardait fortement une bascule synchrone demandée entre-temps
## (plus de 600 ms mesurés sur un clic pendant le préchargement).
var _prewarm_started := false


func _exit_tree() -> void:
	SceneView.wait_space_tints()


func _schedule_prewarm() -> void:
	if _prewarm_started or App.test_mode:
		return
	_prewarm_started = true
	SceneView.prewarm_space_tints()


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
	if not _prewarm_started and not App.test_mode:
		call_deferred("_schedule_prewarm")
	return true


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
	tween.tween_property(_transition, "modulate:a", 0.0, TRANSITION_FADE_SECONDS)
	tween.tween_callback(func() -> void:
		if token == _transition_token:
			_transition.visible = false)


func _fail(route: String, reason: String) -> void:
	push_error("[Router] %s : %s" % [route, reason])
