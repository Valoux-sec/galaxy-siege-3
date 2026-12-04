extends Node
## Vérifie la sortie de l'écran carte par de vrais événements de clic : taper
## une planète disponible puis le bouton OK doit ouvrir le hangar (et non la
## partie), en transmettant le profil et le `savePath`.
## Lancer : godot --headless --path . -- --verify-map-nav

const TEST_ROOT := "user://map-navigation-test-%d"

var checks := 0
var failures: Array[String] = []
var test_dir := ""
var host: Control
var catalog: ModuleCatalog


func _ready() -> void:
	call_deferred("_run")


func _check(label: String, condition: bool, detail := "") -> void:
	checks += 1
	if not condition:
		failures.append(label)
		push_error("[MapNavigation] %s %s" % [label, detail])


func _run() -> void:
	test_dir = TEST_ROOT % Time.get_ticks_usec()
	var error := DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(test_dir))
	_check("répertoire de test créé", error == OK, error_string(error))
	catalog = ModuleCatalog.new()
	_check("catalogue disponible", catalog.loaded)
	if catalog.loaded:
		host = Control.new()
		host.size = Vector2(App.STAGE_SIZE)
		add_child(host)
		Router.set_host(host)
		await _test_planet_click()
	await _finish()


func _touch(at: Vector2) -> void:
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = pressed
		touch.position = at
		get_viewport().push_input(touch, true)


func _test_planet_click() -> void:
	var path := test_dir.path_join("map.json")
	var profile := ShipState.create_default(catalog)
	# Niveau 1 terminé : la planète suivante est sélectionnable (LevelSelector).
	profile.completed_levels["1:0"] = true
	_check("carte ouverte", Router.goto("map", {"state": profile, "savePath": path}))
	var screen := Router.current_screen
	_check("écran carte instancié", screen != null)
	if screen == null:
		return
	await get_tree().process_frame
	var overlay: MapOverlay = screen.get("overlay")
	_check("overlay de carte présent", overlay != null)
	if overlay == null:
		return
	var target := {}
	for value in overlay.model.get("nodes", []):
		var node: Dictionary = value
		if bool(node.get("available", false)):
			target = node
			break
	_check("planète disponible sur la carte", not target.is_empty())
	if target.is_empty():
		return
	var focus := overlay.get_global_transform_with_canvas()
	_touch(focus * Vector2(float(target["x"]), float(target["y"])))
	await get_tree().process_frame
	_check("planète sélectionnée par le clic",
		overlay.selected_key == str(target["key"]),
		"%s / %s" % [overlay.selected_key, target["key"]])
	_check("bouton OK visible après sélection",
		bool(overlay.button_visibility()["ok"]))
	_check("la carte n'a pas encore quitté son écran", Router.current_route == "map",
		Router.current_route)
	_touch(focus * MapOverlay.OK_RECT.get_center())
	await get_tree().process_frame
	_check("le clic OK ouvre le hangar, pas la partie",
		Router.current_route == "hangar", Router.current_route)
	var hangar := Router.current_screen
	_check("profil transmis au hangar",
		hangar != null and hangar.get("state") == profile)
	_check("savePath transmis au hangar",
		hangar != null and str(hangar.get("_save_path")) == path,
		str(hangar.get("_save_path")) if hangar != null else "sans écran")
	_check("niveau courant mémorisé",
		profile.current_level == Vector2i(int(target["level"]), int(target["yLevel"])),
		str(profile.current_level))


func _finish() -> void:
	var report := {"checks": checks, "failures": failures, "ok": failures.is_empty()}
	var output := App.absolute_path("docs/renders/progress/map-navigation-report.json")
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("MAP_NAVIGATION_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if failures.is_empty() else 1)
