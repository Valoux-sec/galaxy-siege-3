class_name MenuTests
extends RefCounted
## Vérifications des trois écrans restaurés à l'étape 10.
##
## Les scènes sont instanciées avec `renderMode` pour ne jamais toucher au
## profil réel. Les contrôles portent sur le chargement des routes, la
## conservation de l'état, les cinq trophées et la validation de WINNER.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const ROUTES := ["main_menu", "trophies", "winroom", "craft"]
const SCENES := {
	"main_menu": "res://scenes/main_menu.tscn",
	"trophies": "res://scenes/trophies.tscn",
	"winroom": "res://scenes/winroom.tscn",
	"craft": "res://scenes/craft.tscn",
}

var checks: Array = []
var failures: Array = []
var cases: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0


func run() -> Dictionary:
	_test_routes()
	_test_layout()
	_test_main_menu()
	_test_trophies()
	_test_winroom()
	_test_craft()
	return {
		"ok": failures.is_empty(),
		"version": App.VERSION,
		"checks": checks.size(),
		"failures": failures,
		"cases": cases,
	}


func _start(name: String) -> void:
	_case = name
	_case_checks = 0
	_case_failed = 0


func _end() -> void:
	cases.append({"case": _case, "checks": _case_checks, "ok": _case_failed == 0})


func _check(label: String, condition: bool, detail: String = "") -> void:
	_case_checks += 1
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		_case_failed += 1
		failures.append(entry)


func _test_routes() -> void:
	_start("routes")
	for route in ROUTES:
		_check("route déclarée : %s" % route, Router.ROUTES.has(route))
		_check("scène présente : %s" % route,
			ResourceLoader.exists(str(SCENES[route])))
	var pack := load(str(SCENES["main_menu"])) as PackedScene
	_check("menu principal instanciable", pack != null)
	_end()


func _test_layout() -> void:
	## Le stage doit remplir la largeur sur les formats proches, sans rogner le
	## contenu ; les formats très différents conservent leurs proportions.
	_start("layout")
	var stage := Control.new()
	stage.size = Vector2(App.STAGE_SIZE)
	STAGE_LAYOUT.apply(stage, Vector2(1280, 720))
	_check("16:9 remplit toute la fenêtre", stage.position.is_zero_approx()
		and is_equal_approx(stage.size.x * stage.scale.x, 1280.0)
		and is_equal_approx(stage.size.y * stage.scale.y, 720.0))
	STAGE_LAYOUT.apply(stage, Vector2(1920, 1111))
	_check("fenêtre maximisée réelle remplie", stage.position.is_zero_approx()
		and stage.scale.x > stage.scale.y
		and is_equal_approx(stage.size.x * stage.scale.x, 1920.0)
		and is_equal_approx(stage.size.y * stage.scale.y, 1111.0))
	STAGE_LAYOUT.apply(stage, Vector2(1536, 960))
	_check("16:10 remplit la largeur sans étirer", is_zero_approx(stage.position.x)
		and stage.scale.is_equal_approx(Vector2.ONE * stage.scale.x)
		and is_equal_approx(stage.size.x * stage.scale.x, 1536.0),
		"%s / %s / %.2f" % [stage.position, stage.scale, stage.size.x * stage.scale.x])
	STAGE_LAYOUT.apply(stage, Vector2(3440, 1440))
	_check("ultra-large conserve les proportions",
		stage.scale.is_equal_approx(Vector2.ONE * stage.scale.x))
	stage.free()
	_end()


func _test_main_menu() -> void:
	_start("main-menu")
	var state := ShipState.create_default()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check("état conservé", screen.call("get_state") == state)
	_check("continuer vers le hangar", str(screen.call("continue_route")) == "hangar")
	_check("overlay présent", screen.get("overlay") != null)
	_check("quatre boutons", screen.get("overlay") != null
		and _overlay_rects(screen.get("overlay")))
	_release(screen)
	_end()


func _test_trophies() -> void:
	_start("trophies")
	var state := ShipState.create_default()
	state.give_achievement("WINNER")
	var screen := _instantiate("trophies", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	var overlay = screen.get("overlay")
	_check("cinq trophées", overlay != null and overlay.call("trophy_names").size() == 5)
	_check("état conservé", screen.call("get_state") == state)
	_check("gagnant sélectionné", overlay != null and str(overlay.get("selected_name")) == "WINNER")
	if overlay != null:
		overlay.call("set_scroll", 218.0)
		_check("défilement borné", is_equal_approx(float(overlay.get("scroll_x")), 218.0))
		overlay.call("set_scroll", -50.0)
		_check("défilement négatif borné", is_equal_approx(float(overlay.get("scroll_x")), 0.0))
	_release(screen)
	_end()


func _test_winroom() -> void:
	_start("winroom")
	var state := ShipState.create_default()
	var screen := _instantiate("winroom", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check("WINNER validé", bool(state.achievements.get("WINNER", false)))
	_check("overlay présent", screen.get("overlay") != null)
	_release(screen)
	_end()


func _test_craft() -> void:
	_start("craft")
	var state := ShipState.create_default()
	state.engineers = 4
	state.crystals_r = 2
	state.crystals_g = 2
	state.crystals_b = 2
	var screen := _instantiate("craft", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	_check("état conservé", screen.call("get_state") == state)
	var base_view = screen.get("_base_view")
	var hidden_names: PackedStringArray = base_view.get("hidden_names") \
		if base_view != null else PackedStringArray()
	_check("panneau de stock coupé masqué", hidden_names.has("defaultAcceptor"))
	var overlay = screen.get("overlay")
	_check("couche atelier présente", overlay != null)
	if overlay != null:
		overlay.call("add", "R")
		overlay.call("add", "G")
		overlay.call("add", "B")
		var preview = overlay.call("preview_module")
		_check("aperçu du type 50", preview != null and preview.type_id == 50
			and preview.level == 1)
		var description: Array = overlay.call("description_lines")
		_check("recharge dans la description", description.size() == 5
			and description.has("Recharge : 1.50 s"), str(description))
		var count := state.get_store_modules().size()
		var result: Dictionary = overlay.call("craft")
		_check("fabrication acceptée", bool(result.get("ok", false)))
		_check("module ajouté au stock", state.get_store_modules().size() == count + 1)
		_check("cristaux débités", state.crystals_r == 1 and state.crystals_g == 1
			and state.crystals_b == 1)
	_release(screen)
	_end()


func _instantiate(route: String, state: ShipState) -> Node:
	var packed := load(str(SCENES[route])) as PackedScene
	if packed == null:
		return null
	var screen := packed.instantiate()
	# `run()` est appelé pendant le _ready de main.tscn : le root est encore
	# occupé à installer ses enfants. Les écrans sont donc initialisés hors
	# arbre ; leur _ready ne dépend que de DataStore et de leurs enfants.
	screen.call("_ready")
	screen.call("setup", {
		"renderMode": true,
		"state": state,
		"savePath": "user://step10_menu_test.json",
	})
	return screen


func _overlay_rects(overlay) -> bool:
	var rects: Array = overlay.call("button_rects")
	if rects.size() != 4:
		return false
	for rect in rects:
		if rect == null or not (rect is Rect2) or (rect as Rect2).size.x <= 0.0:
			return false
	return true


func _release(screen: Node) -> void:
	if screen == null:
		return
	screen.free()
