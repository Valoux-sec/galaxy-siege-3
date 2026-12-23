extends Node
## Routeur minimal : une route -> une PackedScene, instanciée dans un hôte.
##
## Étape 1 : une seule route réelle (`viewer`) ; `render` sert au mode CLI.
## Les écrans futurs (hangar, carte, boutique, mission) s'enregistreront ici
## sans modifier les appelants. Les bascules sont synchrones ; seule exception,
## `start_route_preload()` permet à l'écran de chargement de préparer le menu
## principal en arrière-plan, requête toujours consommée ou soldée par `goto()`.


const ROUTES := {
	"language_select": "res://scenes/language_select.tscn",
	"loading": "res://scenes/loading.tscn",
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
var _transition_tween: Tween = null
var _transition_token := 0
var _preload_route := ""
var _preload_path := ""
var _preloaded_scenes: Dictionary = {}
## Tests uniquement (actif seulement en `App.test_mode`) : remplace
## `PackedScene.instantiate()` pour simuler une scène invalide.
var _instantiate_override: Callable = Callable()
const MAX_HISTORY := 32
## Durée du voile de fondu après le changement d'écran : 0,12 s avec une
## sortie douce, au lieu de 0,28 s puis 0,16 s linéaires. Le voile ne part plus
## d'un noir opaque : il démarre à 84 % pour laisser voir le nouvel écran dès
## la première image.
const TRANSITION_FADE_SECONDS := 0.12
const TRANSITION_START_ALPHA := 0.84
## Préparation faite une seule fois après le premier écran : les deux
## textures de fond teintées (l1/l2) sont calculées sur des threads d'image.
## Hors écran de chargement, aucun chargement de scène en arrière-plan : un
## `load_threaded_request` encore actif retardait fortement une bascule
## synchrone demandée entre-temps (plus de 600 ms mesurés sur un clic pendant
## le préchargement). Seule route préchargée : `main_menu` pendant
## `LoadingScreen`, requête soldée par `goto()`.
var _prewarm_started := false


func _exit_tree() -> void:
	_preloaded_scenes.clear()
	SceneView.wait_space_tints()


func start_route_preload(route: String) -> bool:
	## Prépare une route en arrière-plan sans bloquer : réservé à l'écran de
	## chargement. Une seule requête à la fois ; le résultat est gardé pour le
	## prochain `goto()` de cette route.
	if App.test_mode or not ROUTES.has(route):
		return false
	if _preloaded_scenes.has(route):
		return true
	if not _preload_path.is_empty():
		return _preload_route == route
	var path := str(ROUTES[route])
	if not ResourceLoader.exists(path):
		return false
	if ResourceLoader.load_threaded_request(path) != OK:
		return false
	_preload_route = route
	_preload_path = path
	return true


func poll_route_preload() -> bool:
	## Sondage non bloquant : récupère la scène dès qu'elle est prête, sans
	## jamais attendre une requête encore en cours.
	if _preload_path.is_empty():
		return false
	var status := ResourceLoader.load_threaded_get_status(_preload_path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var path := _preload_path
		var pending_route := _preload_route
		_preload_path = ""
		_preload_route = ""
		var packed := ResourceLoader.load_threaded_get(path) as PackedScene
		if packed == null:
			return false
		_preloaded_scenes[pending_route] = packed
		return true
	if status == ResourceLoader.THREAD_LOAD_FAILED \
			or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_preload_path = ""
		_preload_route = ""
	return false


func route_preload_pending(route: String = "") -> bool:
	if not _preload_path.is_empty() \
			and (route.is_empty() or _preload_route == route):
		return true
	if route.is_empty():
		return not _preloaded_scenes.is_empty()
	return _preloaded_scenes.has(route)


func _take_preloaded_scene(route: String) -> PackedScene:
	## Consomme la requête de cette route (en attendant sa fin si elle court
	## encore : `goto` a besoin de la scène maintenant) ou, sinon, solde la
	## requête en cours pour ne jamais laisser un chargement actif qui
	## retarderait le `load()` synchrone d'une autre route.
	if _preload_route == route and not _preload_path.is_empty():
		var path := _preload_path
		_preload_route = ""
		_preload_path = ""
		return ResourceLoader.load_threaded_get(path) as PackedScene
	if not _preload_path.is_empty():
		_settle_pending_preload()
	if _preloaded_scenes.has(route):
		var cached := _preloaded_scenes[route] as PackedScene
		_preloaded_scenes.erase(route)
		return cached
	return null


func _settle_pending_preload() -> void:
	if _preload_path.is_empty():
		return
	var path := _preload_path
	var pending_route := _preload_route
	_preload_path = ""
	_preload_route = ""
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_LOADED \
			or status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var packed := ResourceLoader.load_threaded_get(path) as PackedScene
		if packed != null:
			_preloaded_scenes[pending_route] = packed


func _schedule_prewarm() -> void:
	if _prewarm_started or App.test_mode:
		return
	_prewarm_started = true
	SceneView.prewarm_space_tints()


func set_host(host: Node) -> void:
	_host = host


func _instantiate_scene(packed: PackedScene) -> Node:
	if App.test_mode and _instantiate_override.is_valid():
		return _instantiate_override.call(packed) as Node
	return packed.instantiate()


func goto(route: String, params: Dictionary = {}) -> bool:
	## Bascule transactionnelle : l'ancien écran reste en place tant que le
	## nouveau n'est pas instancié, ajouté et configuré. Une scène invalide ne
	## laisse donc jamais l'hôte vide ni l'état du routeur incohérent.
	if _host == null:
		_fail(route, "aucun hôte (set_host non appelé)")
		return false
	if not ROUTES.has(route):
		_fail(route, "route inconnue")
		return false
	var packed := _take_preloaded_scene(route)
	if packed == null:
		packed = load(str(ROUTES[route])) as PackedScene
	if packed == null:
		_fail(route, "scène introuvable : %s" % ROUTES[route])
		return false

	var screen := _instantiate_scene(packed)
	if screen == null:
		_fail(route, "instanciation impossible : %s" % ROUTES[route])
		return false
	# Les écrans construisent leurs nœuds dans `_ready` : ils doivent être
	# dans l'arbre avant que `setup` ne les configure.
	_host.add_child(screen)
	if screen.has_method("setup"):
		screen.call("setup", params)

	var previous := current_screen
	if previous != null and previous != screen:
		var previous_parent := previous.get_parent()
		if previous_parent != null:
			previous_parent.remove_child(previous)
		previous.queue_free()
	current_screen = screen
	current_route = route
	history.append(route)
	if history.size() > MAX_HISTORY:
		history.pop_front()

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
	# Un nouveau passage tue le tween précédent : deux fondus qui se chevauchent
	# lors de clics rapides ne se disputent pas l'alpha du voile.
	if _transition_tween != null:
		if is_instance_valid(_transition_tween) and _transition_tween.is_valid():
			_transition_tween.kill()
		_transition_tween = null
	_transition_token += 1
	var token := _transition_token
	_transition.visible = true
	_transition.modulate.a = TRANSITION_START_ALPHA
	_transition.move_to_front()
	var tween := _transition.create_tween()
	_transition_tween = tween
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_transition, "modulate:a", 0.0, TRANSITION_FADE_SECONDS)
	tween.tween_callback(func() -> void:
		if token == _transition_token:
			_transition.visible = false
		if _transition_tween == tween:
			_transition_tween = null)


func _fail(route: String, reason: String) -> void:
	push_error("[Router] %s : %s" % [route, reason])
