extends RefCounted
## Vérifications des trois écrans restaurés à l'étape 10.
##
## Les scènes sont instanciées avec `renderMode` pour ne jamais toucher au
## profil réel. Les contrôles portent sur le chargement des routes, la
## conservation de l'état, les cinq trophées et la validation de WINNER.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const ANDROID_SAFE_AREA := preload("res://scripts/ui/android_safe_area.gd")
const DETAILS_SKIN := preload("res://scripts/menu/details_skin.gd")
const DETAILS_GEOMETRY := preload("res://scripts/menu/details_geometry.gd")
const DETAILS_HUD_LAYOUT := preload("res://scripts/menu/details_hud_layout.gd")
const MAIN_MENU_GEOMETRY := preload("res://scripts/menu/main_menu_geometry.gd")
const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const UX_GUIDE := preload("res://scripts/ux/guide_model.gd")
const UX_TOOLTIPS := preload("res://scripts/ux/tooltip_catalog.gd")
const UX_TUTORIAL := preload("res://scripts/ux/tutorial_overlay.gd")


## Enregistre les appels de dessin de `_draw_alien_body` sans rendre d'image :
## le test headless exerce ainsi les branches petit / moyen / grand et les bras.
class DrawRecorder:
	var draws: Array = []
	var circles: Array = []
	var strings: Array = []
	var rects: Array = []
	var _current := {
		"position": Vector2.ZERO, "rotation": 0.0, "scale": Vector2.ONE,
	}

	func draw_set_transform(position: Vector2, rotation: float, scale: Vector2) -> void:
		_current = {"position": position, "rotation": rotation, "scale": scale}

	func draw_texture_rect(texture: Texture2D, rect: Rect2, tile: bool,
			modulate: Color) -> void:
		draws.append({
			"texture": texture, "rect": rect, "tint": modulate,
			"position": _current["position"], "rotation": _current["rotation"],
			"scale": _current["scale"],
		})

	func draw_circle(center: Vector2, radius: float, color: Color) -> void:
		circles.append({"center": center, "radius": radius, "color": color})

	func draw_arc(_center: Vector2, _radius: float, _start_angle: float,
			_end_angle: float, _point_count: int, _color: Color,
			_width: float = 1.0, _antialiased: bool = false) -> void:
		pass

	func draw_rect(rect: Rect2, color: Color, filled: bool = true,
			width: float = -1.0, _antialiased: bool = false) -> void:
		rects.append({"rect": rect, "color": color, "filled": filled,
			"width": width})

	func draw_line(_from: Vector2, _to: Vector2, _color: Color,
			_width: float = -1.0, _antialiased: bool = false) -> void:
		pass

	func draw_colored_polygon(_points: PackedVector2Array, _color: Color) -> void:
		pass

	func draw_string(font: Font, pos: Vector2, text: String, alignment: int,
			width: float, font_size: int, modulate: Color) -> void:
		strings.append({"font": font, "position": pos, "text": text,
			"alignment": alignment, "width": width, "font_size": font_size,
			"color": modulate})
## Toutes les routes d'écran du jeu : une scène qui ne se construit plus
## (comme trophées avant sa réparation) doit faire échouer la suite.
const ROUTES := ["loading", "language_select", "main_menu", "trophies",
	"winroom", "craft", "settings", "shop", "map", "details", "records"]
const SCENES := {
	"loading": "res://scenes/loading.tscn",
	"language_select": "res://scenes/language_select.tscn",
	"main_menu": "res://scenes/main_menu.tscn",
	"trophies": "res://scenes/trophies.tscn",
	"winroom": "res://scenes/winroom.tscn",
	"craft": "res://scenes/craft.tscn",
	"settings": "res://scenes/settings.tscn",
	"shop": "res://scenes/shop.tscn",
	"map": "res://scenes/map.tscn",
	"details": "res://scenes/details.tscn",
	"records": "res://scenes/records.tscn",
	"hangar": "res://scenes/hangar.tscn",
}

var checks: Array = []
var failures: Array = []
var cases: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0
## Sous-contrôle en échec du dernier appel à `_details_big_arms_ok`.
var _big_arms_reason := ""

const LAYOUT_AUDIT := preload("res://scripts/menu/screen_layout_audit.gd")
const SHOP_SKIN := preload("res://scripts/shop/shop_skin.gd")
const SETTINGS_SKIN := preload("res://scripts/settings/settings_skin.gd")
const MAIN_MENU_SKIN := preload("res://scripts/menu/main_menu_skin.gd")
const MAP_GEOMETRY := preload("res://scripts/progression/map_geometry.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")
const SHOP_HUD_LAYOUT := preload("res://scripts/shop/shop_hud_layout.gd")
const FARM_BOSS_ATTACK := preload("res://scripts/game/farm_boss_attack.gd")
const AUDIT_SCREEN_RECT := Rect2(0.0, 0.0, 820.0, 480.0)
const AUDIT_SCREENS := ["boutique", "records", "menu", "trophees", "victoire", "hud",
	"faille_hud", "faille_boss", "faille_fin", "portail", "pause", "langue",
	"atelier", "details", "hangar", "reglages"]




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


func _null_scene(_packed: PackedScene) -> Node:
	return null


func _instantiate(route: String, state: ShipState, extra: Dictionary = {}) -> Node:
	var packed := load(str(SCENES[route])) as PackedScene
	if packed == null:
		return null
	var screen := packed.instantiate()
	# `run()` est appelé pendant le _ready de main.tscn : le root est encore
	# occupé à installer ses enfants. Les écrans sont donc initialisés hors
	# arbre ; leur _ready ne dépend que de DataStore et de leurs enfants.
	screen.call("_ready")
	var params := {
		"renderMode": true,
		"state": state,
		"savePath": "user://step10_menu_test.json",
	}
	for key in extra.keys():
		params[key] = extra[key]
	screen.call("setup", params)
	return screen


func _release(screen: Node) -> void:
	if screen == null:
		return
	screen.free()


func _mount_loading(tree: SceneTree) -> Dictionary:
	## Reproduit la hiérarchie réelle `Main > ScreenHost > LoadingScreen`, avec
	## des parents STOP comme dans `scenes/main.tscn`.
	var host := Control.new()
	host.name = "LoadingTestHost"
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	host.size = Vector2(1280, 720)
	tree.root.add_child(host)
	var packed := load(str(SCENES["loading"])) as PackedScene
	if packed == null:
		host.free()
		return {}
	var screen := packed.instantiate()
	host.add_child(screen)
	screen.call("setup", {"renderMode": true})
	return {"host": host, "screen": screen}


func _loading_finishes_to_menu(tree: SceneTree) -> bool:
	## Routeur réel : l'écran doit ouvrir `main_menu` après 2 s sans action.
	## L'hôte et l'état du routeur sont restaurés pour ne pas perturber les
	## autres cas.
	var host := Control.new()
	host.name = "LoadingRouterHost"
	host.size = Vector2(1280, 720)
	tree.root.add_child(host)
	var saved_host = Router.get("_host")
	var saved_route: String = Router.current_route
	var saved_screen: Node = Router.current_screen
	var saved_history: Array[String] = Router.history.duplicate()
	var saved_transition = Router.get("_transition")
	var saved_transition_tween = Router.get("_transition_tween")
	var saved_token: int = int(Router.get("_transition_token"))
	Router.set_host(host)
	Router.current_route = ""
	Router.current_screen = null
	Router.history.clear()
	var ok := false
	if Router.goto("loading"):
		var screen := Router.current_screen
		if screen != null:
			var duration := float(screen.get_script().get_script_constant_map()
				.get("LOADING_DURATION_SECONDS", 2.0))
			screen.set("_started", true)
			screen.set("_started_msec", Time.get_ticks_msec() - 2000)
			screen.set("_played_seconds", 0.0)
			ok = Router.current_route == "loading"
			screen.call("_process", maxf(0.0, duration - 0.02))
			ok = ok and Router.current_route == "loading"
			screen.call("_process", 0.03)
			ok = ok and Router.current_route == "main_menu" \
				and Router.current_screen != null \
				and Router.current_screen.get_script() \
					== load("res://scripts/menu/main_menu_screen.gd")
	if Router.current_screen != null and Router.current_screen != saved_screen:
		var parent := Router.current_screen.get_parent()
		if parent != null:
			parent.remove_child(Router.current_screen)
		Router.current_screen.queue_free()
	Router.set_host(saved_host)
	Router.current_route = saved_route
	Router.current_screen = saved_screen
	Router.history.clear()
	for route in saved_history:
		Router.history.append(route)
	Router.set("_transition", saved_transition)
	Router.set("_transition_tween", saved_transition_tween)
	Router.set("_transition_token", saved_token)
	host.free()
	return ok


func en_center_for(screen: Node) -> Vector2:
	return ((screen.call("button_rects") as Dictionary)["en"] as Rect2).get_center()


func _signals_ok(screen: Node) -> bool:
	return screen.get("_focus_key") == "fr"


func _nav_key(code: int, echo: bool = false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	return event


func _nav_joy_button(button: int, pressed: bool = true) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	return event


func _nav_joy_axis(axis: int, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _cover_size(source: Vector2, target: Vector2) -> Vector2:
	## Taille affichée par STRETCH_KEEP_ASPECT_COVERED : le plus grand facteur
	## qui remplit la cible, sans changer le rapport de l'image.
	if source.x <= 0.0 or source.y <= 0.0:
		return Vector2.ZERO
	return source * maxf(target.x / source.x, target.y / source.y)


func _find_animation_by_texture(node: Dictionary, texture_name: String) -> int:
	var attrs: Dictionary = node.get("attrs", {})
	if attrs.has("animation"):
		var texture := DataStore.get_texture(int(attrs["animation"]))
		if str(texture.get("name", "")) == texture_name:
			return int(attrs["animation"])
	for child in node.get("children", []):
		var found := _find_animation_by_texture(child as Dictionary, texture_name)
		if found >= 0:
			return found
	return -1


func _find_moregames_animation(node: Dictionary) -> int:
	## Animation du bouton d'origine dont l'action appelle `MainMenu.moreGames`.
	var attrs: Dictionary = node.get("attrs", {})
	if str(attrs.get("action", "")) == "more_games":
		return int(attrs.get("animation", -1))
	for child in node.get("children", []):
		var found := _find_moregames_animation(child as Dictionary)
		if found >= 0:
			return found
	return -1


func _main_menu_button_animations(node: Dictionary) -> Array:
	## Animations des MButton d'origine de `mainMenu` (boutons rouges et Plus de jeux).
	var found: Array = []
	var attrs: Dictionary = node.get("attrs", {})
	if str(node.get("class", "")) == "reborn.core.m_button" and attrs.has("animation"):
		found.append(int(attrs["animation"]))
	for child in node.get("children", []):
		found.append_array(_main_menu_button_animations(child as Dictionary))
	return found


func _overlay_rects(overlay) -> bool:
	var rects: Array = overlay.call("button_rects")
	if rects.size() != 4:
		return false
	for rect in rects:
		if rect == null or not (rect is Rect2) or (rect as Rect2).size.x <= 0.0:
			return false
	return true


func _test_routes() -> void:
	_start("routes")
	_check("version de l'application alignée sur project.godot",
		App.VERSION == str(ProjectSettings.get_setting("application/config/version", "")))
	for route in ROUTES:
		_check("route déclarée : %s" % route, Router.ROUTES.has(route))
		_check("scène présente : %s" % route,
			ResourceLoader.exists(str(SCENES[route])))
	var pack := load(str(SCENES["main_menu"])) as PackedScene
	_check("menu principal instanciable", pack != null)
	_end()


func _test_router_transaction() -> void:
	## Le routeur ne libère l'ancien écran qu'après avoir instancié, ajouté et
	## configuré le nouveau. Un échec d'instanciation laisse l'état intact.
	_start("routeur transactionnel")
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_check("arbre disponible", false)
		_end()
		return
	var host := Control.new()
	host.name = "RouterTransactionHost"
	host.size = Vector2(1280, 720)
	tree.root.add_child(host)
	var saved_host = Router.get("_host")
	var saved_route: String = Router.current_route
	var saved_screen: Node = Router.current_screen
	var saved_history: Array[String] = Router.history.duplicate()
	var saved_transition = Router.get("_transition")
	var saved_transition_tween = Router.get("_transition_tween")
	var saved_token: int = int(Router.get("_transition_token"))
	var saved_override: Callable = Router.get("_instantiate_override")
	Router.set_host(host)
	Router.current_route = ""
	Router.current_screen = null
	Router.history.clear()
	Router.set("_instantiate_override", Callable())
	var first_ok := Router.goto("language_select", {"renderMode": true})
	var first_screen := Router.current_screen
	_check("première route ouverte dans l'hôte",
		first_ok and first_screen != null and first_screen.get_parent() == host
		and Router.current_route == "language_select" and Router.history.size() == 1,
		"route=%s" % Router.current_route)
	Router.set("_instantiate_override", Callable(self, "_null_scene"))
	var failed := Router.goto("loading", {"renderMode": true})
	_check("instanciation nulle refusée", not failed)
	_check("échec : ancien écran conservé dans l'hôte",
		Router.current_screen == first_screen and first_screen != null
		and first_screen.get_parent() == host and first_screen.is_inside_tree()
		and not first_screen.is_queued_for_deletion())
	_check("échec : route et historique inchangés",
		Router.current_route == "language_select" and Router.history.size() == 1
		and Router.history[0] == "language_select")
	Router.set("_instantiate_override", Callable())
	var second_ok := Router.goto("loading", {"renderMode": true})
	var second_screen := Router.current_screen
	_check("bascule réussie : nouvel écran dans l'hôte",
		second_ok and second_screen != null and second_screen != first_screen
		and second_screen.get_parent() == host and Router.current_route == "loading"
		and Router.history.size() == 2 and Router.history[1] == "loading")
	_check("bascule réussie : ancien écran retiré et libéré",
		first_screen != null and first_screen.get_parent() == null
		and not first_screen.is_inside_tree() and first_screen.is_queued_for_deletion())
	if Router.current_screen != null and Router.current_screen != saved_screen:
		var parent := Router.current_screen.get_parent()
		if parent != null:
			parent.remove_child(Router.current_screen)
		Router.current_screen.queue_free()
	Router.set_host(saved_host)
	Router.current_route = saved_route
	Router.current_screen = saved_screen
	Router.history.clear()
	for route in saved_history:
		Router.history.append(route)
	Router.set("_transition", saved_transition)
	Router.set("_transition_tween", saved_transition_tween)
	Router.set("_transition_token", saved_token)
	Router.set("_instantiate_override", saved_override)
	host.free()
	_end()


func _test_cli_release_guard() -> void:
	## Hors build debug, les drapeaux de test/rendu/capture sont refusés avant
	## tout parsing ; les options de jeu normales restent disponibles.
	_start("drapeaux CLI de développement")
	var dev_flags := ["--verify-ship", "--render-screens", "--capture-ui=x.png",
		"--capture-delay=1", "--audit-levels", "--balance-sim",
		"--generator-lab", "--module-lab", "--bench-farm",
		"--report-dir=build/x", "--fill-width", "--no-game-compare",
		"--game-compare-threshold=0.5", "--hangar-demo", "--game-demo"]
	var refused_release := true
	for flag in dev_flags:
		if App.development_flag_message(str(flag), false).is_empty():
			refused_release = false
	_check("release : drapeaux de développement refusés", refused_release)
	var game_flags := ["--main-menu", "--loading", "--hangar", "--map",
		"--shop", "--craft", "--settings", "--game", "--game-level=2",
		"--farm", "--farm-run", "--viewer", "--scene=hangar"]
	var allowed_release := true
	for flag in game_flags:
		if not App.development_flag_message(str(flag), false).is_empty():
			allowed_release = false
	_check("release : options de jeu normales acceptées", allowed_release)
	var accepted_debug := true
	for flag in dev_flags:
		if not App.development_flag_message(str(flag), true).is_empty():
			accepted_debug = false
	_check("debug : drapeaux de développement acceptés", accepted_debug)
	var probe_script = App.get_script()
	var release_probe = probe_script.new()
	release_probe.call("_parse_args_for_build",
		PackedStringArray(["--verify-ship", "--main-menu"]), false)
	_check("release : parsing refusé sans activer le mode test",
		str(release_probe.get("development_flag_refused")) == "--verify-ship"
		and not bool(release_probe.get("verify_ship"))
		and not bool(release_probe.get("main_menu"))
		and not bool(release_probe.get("test_mode")))
	release_probe.free()
	var debug_probe = probe_script.new()
	debug_probe.call("_parse_args_for_build", PackedStringArray(["--verify-ship"]), true)
	_check("debug : parsing active le mode vérification",
		str(debug_probe.get("development_flag_refused")).is_empty()
		and bool(debug_probe.get("verify_ship"))
		and bool(debug_probe.get("test_mode")))
	debug_probe.free()
	_end()


func _test_layout() -> void:
	## Le stage doit remplir la largeur sur les formats proches et sur mobile,
	## sans rogner le contenu ; les formats très différents conservent leurs
	## proportions sur bureau.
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
	STAGE_LAYOUT.force_fill_width = true
	STAGE_LAYOUT.apply(stage, Vector2(2400, 1080))
	_check("mobile 20:9 remplit toute la largeur", stage.position.is_zero_approx()
		and is_equal_approx(stage.size.x * stage.scale.x, 2400.0)
		and is_equal_approx(stage.size.y * stage.scale.y, 1080.0)
		and stage.scale.x > stage.scale.y,
		"%s / %s" % [stage.position, stage.scale])
	STAGE_LAYOUT.force_fill_width = false
	stage.free()
	# Largeur logique étendue (hangar, partie, portail Faille) : au-delà de
	# 16:9 + 8 %, l'échelle reste uniforme et le stage s'élargit.
	var wide := Control.new()
	wide.size = Vector2(App.STAGE_SIZE)
	var logical := STAGE_LAYOUT.fit_extended(wide, Rect2(Vector2.ZERO, Vector2(1280, 720)))
	_check("16:9 garde le cadrage commun",
		logical.is_equal_approx(Vector2(App.STAGE_SIZE))
		and is_equal_approx(wide.size.x * wide.scale.x, 1280.0)
		and is_equal_approx(wide.size.y * wide.scale.y, 720.0),
		"%s / %s" % [logical, wide.scale])
	logical = STAGE_LAYOUT.fit_extended(wide, Rect2(Vector2.ZERO, Vector2(1536, 960)))
	_check("16:10 étendu garde les proportions",
		logical.is_equal_approx(Vector2(App.STAGE_SIZE))
		and wide.scale.is_equal_approx(Vector2.ONE * wide.scale.x)
		and is_equal_approx(wide.size.x * wide.scale.x, 1536.0),
		"%s / %s" % [logical, wide.scale])
	STAGE_LAYOUT.force_fill_width = true
	logical = STAGE_LAYOUT.fit_extended(wide, Rect2(Vector2.ZERO, Vector2(2400, 1080)))
	_check("mobile 20:9 étend la largeur logique sans étirer",
		is_equal_approx(logical.x, 2400.0 / (1080.0 / 480.0))
		and is_equal_approx(logical.y, 480.0)
		and wide.scale.is_equal_approx(Vector2.ONE * 2.25)
		and wide.position.is_zero_approx()
		and is_equal_approx(wide.size.x * wide.scale.x, 2400.0)
		and is_equal_approx(wide.size.y * wide.scale.y, 1080.0),
		"%s / %s / %s" % [logical, wide.scale, wide.position])
	STAGE_LAYOUT.force_fill_width = false
	logical = STAGE_LAYOUT.fit_extended(wide, Rect2(Vector2.ZERO, Vector2(3440, 1440)))
	_check("ultra-large étendu sans étirement",
		wide.scale.is_equal_approx(Vector2.ONE * 3.0)
		and is_equal_approx(logical.x, 3440.0 / 3.0)
		and is_equal_approx(wide.size.x * wide.scale.x, 3440.0),
		"%s / %s" % [logical, wide.scale])
	wide.free()
	_end()


func _test_loading_screen() -> void:
	## Écran de chargement sans code vidéo : nom du jeu en fondu pendant 2 s,
	## pas de lecture dans les suites, saut clavier/souris après le délai,
	## Retour Android géré et passage automatique au menu au bout de 2 s.
	_start("loading")
	var state := ShipState.create_default()
	var screen := _instantiate("loading", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	var constants: Dictionary = screen.get_script().get_script_constant_map()
	var has_player_property := false
	for prop in screen.get_script().get_script_property_list():
		if str(prop.get("name", "")) == "_player":
			has_player_property = true
	var dead_video_nodes := screen.find_children("*", "VideoStreamPlayer", true, false)
	_check("aucun code vidéo résiduel (lecteur, flux, fondu audio)",
		dead_video_nodes.is_empty() and not has_player_property
		and not constants.has("VIDEO_PATH") and not constants.has("VIDEO_SIZE")
		and not constants.has("AUDIO_FADE_SECONDS")
		and not screen.has_method("_layout_video")
		and not screen.has_method("_audio_gain_at")
		and not screen.has_method("_on_video_finished")
		and not ResourceLoader.exists("res://assets/video/loading.ogv"))
	_check("durée de l'écran de chargement : 2 s",
		is_equal_approx(float(constants.get("LOADING_DURATION_SECONDS", 0.0)), 2.0),
		str(constants.get("LOADING_DURATION_SECONDS")))
	var title := screen.get("_title") as Label
	_check("nom du jeu présent au centre de l'écran de chargement",
		title != null and title.text == MAIN_MENU_GEOMETRY.LOGO_TEXT
		and title.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
		and title.vertical_alignment == VERTICAL_ALIGNMENT_CENTER
		and title.anchor_left == 0.0 and title.anchor_top == 0.0
		and title.anchor_right == 1.0 and title.anchor_bottom == 1.0
		and is_zero_approx(title.offset_right) and is_zero_approx(title.offset_bottom)
		and title.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and is_zero_approx(title.modulate.a),
		str(title.text) if title != null else "absent")
	_check("pas de lecture ni de préchargement en mode rendu",
		not bool(screen.get("_auto_play")) and not bool(screen.get("_started"))
		and not Router.route_preload_pending())
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(1920, 1080)
	screen.call("_layout_title")
	_check("nom du jeu dimensionné en 1080p",
		title != null and int(title.get_theme_font_size("font_size")) >= 60,
		str(title.get_theme_font_size("font_size")) if title != null else "absent")
	screen.size = Vector2(2400, 1080)
	screen.call("_layout_title")
	var wide_font_size := int(title.get_theme_font_size("font_size")) if title != null else 0
	_check("nom du jeu dimensionné en 20:9 dans les bornes",
		title != null and wide_font_size >= 60
		and wide_font_size <= int(constants.get("TITLE_MAX_FONT_SIZE", 0))
		and wide_font_size <= roundi(1080.0
			* float(constants.get("TITLE_FONT_RATIO", 0.0))) + 1,
		str(wide_font_size))
	## Fondu du nom puis passage automatique au menu à 2 s, sans action.
	screen.set("_started", true)
	screen.set("_played_seconds", 0.0)
	screen.call("_process", 0.15)
	_check("nom encore transparent avant le fondu",
		title != null and is_zero_approx(title.modulate.a),
		"%.2f" % (title.modulate.a if title != null else -1.0))
	screen.call("_process", 0.3)
	var mid_alpha := title.modulate.a if title != null else -1.0
	_check("nom en fondu au milieu du délai", mid_alpha > 0.1 and mid_alpha < 0.9,
		"%.2f" % mid_alpha)
	screen.call("_process", 0.5)
	_check("nom pleinement visible après le fondu",
		title != null and is_equal_approx(title.modulate.a, 1.0),
		"%.2f" % (title.modulate.a if title != null else -1.0))
	screen.call("_process", 1.04)
	_check("écran de chargement encore affiché avant 2 s",
		not bool(screen.get("_finished")))
	screen.call("_process", 0.02)
	_check("écran de chargement terminé à 2 s sans action",
		bool(screen.get("_finished")))
	_check("nom du jeu maintenu visible jusqu'à la fin",
		title != null and is_equal_approx(title.modulate.a, 1.0),
		"%.2f" % (title.modulate.a if title != null else -1.0))
	_release(screen)
	## Saut : la saisie passe par l'arbre réel (Main et ScreenHost gardent leur
	## filtre STOP), donc un `_unhandled_input` serait avalé par le parent.
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_check("arbre de test disponible", false)
		_end()
		return
	var key_mount := _mount_loading(tree)
	var key_screen := key_mount.get("screen") as Node
	var key_host := key_mount.get("host") as Control
	if key_screen != null and key_host != null:
		key_screen.set("_started", true)
		key_screen.set("_started_msec", Time.get_ticks_msec())
		var key := InputEventKey.new()
		key.keycode = KEY_SPACE
		key.physical_keycode = KEY_SPACE
		key.pressed = true
		tree.root.push_input(key)
		_check("saut ignoré pendant le délai",
			not bool(key_screen.get("_finished")))
		key_screen.set("_started_msec", Time.get_ticks_msec() - 2000)
		tree.root.push_input(key)
		_check("saut clavier après le délai",
			bool(key_screen.get("_finished")))
		key_host.free()
	var pointer_mount := _mount_loading(tree)
	var pointer_screen := pointer_mount.get("screen") as Node
	var pointer_host := pointer_mount.get("host") as Control
	if pointer_screen != null and pointer_host != null:
		pointer_screen.set("_started", true)
		pointer_screen.set("_started_msec", Time.get_ticks_msec() - 2000)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2(640, 360)
		click.global_position = Vector2(640, 360)
		tree.root.push_input(click)
		_check("saut souris dans la hiérarchie réelle",
			bool(pointer_screen.get("_finished")))
		_check("Retour Android géré", bool(pointer_screen.call("handle_back")))
		pointer_host.free()
	var back_mount := _mount_loading(tree)
	var back_screen := back_mount.get("screen") as Node
	var back_host := back_mount.get("host") as Control
	if back_screen != null and back_host != null:
		_check("Retour Android géré avant le démarrage",
			bool(back_screen.call("handle_back")))
		_check("Retour Android ignoré avant le démarrage",
			not bool(back_screen.get("_finished")))
		back_screen.set("_started", true)
		back_screen.set("_started_msec", Time.get_ticks_msec())
		_check("Retour Android géré pendant le délai",
			bool(back_screen.call("handle_back")))
		_check("Retour Android ignoré pendant le délai",
			not bool(back_screen.get("_finished")))
		back_screen.set("_started_msec", Time.get_ticks_msec() - 2000)
		_check("Retour Android géré après le délai",
			bool(back_screen.call("handle_back")))
		_check("Retour Android passe l'écran de chargement après le délai",
			bool(back_screen.get("_finished")))
		_check("Retour Android géré après fermeture",
			bool(back_screen.call("handle_back")))
		back_host.free()
	var touch_mount := _mount_loading(tree)
	var touch_screen := touch_mount.get("screen") as Node
	var touch_host := touch_mount.get("host") as Control
	if touch_screen != null and touch_host != null:
		touch_screen.set("_started", true)
		touch_screen.set("_started_msec", Time.get_ticks_msec() - 2000)
		var tap := InputEventScreenTouch.new()
		tap.index = 0
		tap.pressed = true
		tap.position = Vector2(640, 360)
		tree.root.push_input(tap)
		_check("saut tactile dans la hiérarchie réelle",
			bool(touch_screen.get("_finished")))
		touch_host.free()
	## Passage automatique : la durée de 2 s route vers le menu principal sans
	## aucune saisie.
	var auto_ok := _loading_finishes_to_menu(tree)
	_check("passage automatique vers le menu principal", auto_ok)
	_end()


func _test_language_select() -> void:
	## Premier lancement : écran de choix avant le chargement et le tutoriel.
	## Vérifie la détection d'absence de préférence, les trois boutons, la
	## sélection souris/tactile/clavier/joypad, le focus visible peint, la
	## persistance du choix et la navigation réelle vers l'écran de chargement.
	_start("choix de langue")
	var previous_language := Localizer.language
	var previous_path := Localizer.settings_path
	var previous_test_mode := App.test_mode
	var temp_path := "user://language_select_test.json"
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(temp_path)
	Localizer._apply("default", false)
	Localizer.settings_path = temp_path
	_check("premier lancement : choix de langue demandé",
		Localizer.needs_language_prompt(false, temp_path)
		and not Localizer.has_stored_language(temp_path))
	_check("mode test/rendu : pas de choix de langue",
		not Localizer.needs_language_prompt(true, temp_path)
		and not Localizer.needs_language_prompt(true, ""))
	var bad_file := FileAccess.open(temp_path, FileAccess.WRITE)
	if bad_file != null:
		bad_file.store_string("{illisible")
		bad_file.close()
	_check("preference illisible : choix redemandé",
		Localizer.needs_language_prompt(false, temp_path))
	var unknown_file := FileAccess.open(temp_path, FileAccess.WRITE)
	if unknown_file != null:
		unknown_file.store_string("{\"language\":\"de\"}\n")
		unknown_file.close()
	_check("langue inconnue : choix redemandé",
		Localizer.needs_language_prompt(false, temp_path))
	App.test_mode = false
	var stored := Localizer.select_language("fr", true)
	App.test_mode = previous_test_mode
	_check("choix persisté : langue enregistrée",
		stored and FileAccess.file_exists(temp_path)
		and Localizer.read_stored_language(temp_path) == "fr"
		and Localizer.has_stored_language(temp_path)
		and not Localizer.needs_language_prompt(false, temp_path))
	_check("choix persisté : écriture atomique, ancien fichier en .bak",
		FileAccess.file_exists(temp_path)
		and not FileAccess.file_exists(temp_path + ".tmp")
		and FileAccess.file_exists(temp_path + ".bak")
		and Localizer.read_stored_language(temp_path + ".bak") == "de")
	var state := ShipState.create_default()
	var screen := _instantiate("language_select", state)
	if screen == null:
		_check("écran de langue construit", false)
		Localizer.settings_path = previous_path
		Localizer._apply(previous_language, false)
		for suffix in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(temp_path + suffix):
				DirAccess.remove_absolute(App.absolute_path(temp_path + suffix))
		_end()
		return
	var rects: Dictionary = screen.call("button_rects")
	var rects_ok: bool = rects.size() == 3 and rects.has("en") and rects.has("fr") \
		and rects.has("ru")
	if rects_ok:
		var en_rect: Rect2 = rects["en"]
		var fr_rect: Rect2 = rects["fr"]
		var ru_rect: Rect2 = rects["ru"]
		var stage := Vector2(App.STAGE_SIZE)
		rects_ok = en_rect.size.x > 40.0 and en_rect.size.y > 30.0 \
			and not en_rect.intersects(fr_rect) and not fr_rect.intersects(ru_rect) \
			and Rect2(Vector2.ZERO, stage).encloses(en_rect) \
			and Rect2(Vector2.ZERO, stage).encloses(fr_rect) \
			and Rect2(Vector2.ZERO, stage).encloses(ru_rect) \
			and str(screen.call("_key_at", en_rect.get_center())) == "en" \
			and str(screen.call("_key_at", fr_rect.get_center())) == "fr" \
			and str(screen.call("_key_at", ru_rect.get_center())) == "ru"
		_check("trois boutons de langue cliquables et bornés", rects_ok, str(rects))
	else:
		_check("trois boutons de langue cliquables et bornés", false, str(rects))
	_check("libellés natifs des trois langues",
		DataStore.get_text("UI_LANG_EN") == "English"
		and DataStore.get_text("UI_LANG_FR") == "Français"
		and DataStore.get_text("UI_LANG_RU") == "Русский"
		and not str(DataStore.get_text("UI_LANG_TITLE")).is_empty()
		and not str(DataStore.get_text("UI_LANG_SUBTITLE")).is_empty()
		and not str(DataStore.get_text("UI_LANG_HINT")).is_empty())
	_check("focus initial sur la langue active", str(screen.get("_focus_key")) == "fr")
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(2400, 1080)
	screen.call("_refresh_layout")
	var wide_stage: Vector2 = screen.get("stage_size")
	var wide_rects: Dictionary = screen.call("button_rects")
	var wide_ok := is_equal_approx(wide_stage.x, 2400.0 / 2.25) \
		and is_equal_approx(wide_stage.y, 480.0) \
		and Rect2(Vector2.ZERO, wide_stage).encloses(wide_rects["en"] as Rect2) \
		and Rect2(Vector2.ZERO, wide_stage).encloses(wide_rects["ru"] as Rect2)
	_check("mobile 20:9 : panneau et boutons dans le cadre étendu", wide_ok,
		"%s / %s" % [wide_stage, wide_rects])
	screen.size = Vector2(App.STAGE_SIZE)
	screen.call("_refresh_layout")
	var chosen: Array = []
	screen.connect("language_chosen", func(value: String) -> void: chosen.append(value))
	Localizer._apply("default", false)
	var fr_center: Vector2 = (screen.call("button_rects") as Dictionary)["fr"].get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = fr_center
	screen.call("_gui_input", press)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	screen.call("_gui_input", release)
	_check("sélection souris : français appliqué",
		Localizer.language == "fr" and chosen == ["fr"] and _signals_ok(screen),
		"%s / %s" % [Localizer.language, str(chosen)])
	_check("sélection souris : tutoriel et accueil en français",
		DataStore.get_text("UI_LANG_TITLE") == "CHOISISSEZ VOTRE LANGUE"
		and DataStore.get_text("UI_SHOP_TITLE") == "BOUTIQUE")
	Localizer._apply("default", false)
	var ru_center: Vector2 = (screen.call("button_rects") as Dictionary)["ru"].get_center()
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = ru_center
	screen.call("_gui_input", touch_down)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = ru_center
	screen.call("_gui_input", touch_up)
	_check("sélection tactile : russe appliqué",
		Localizer.language == "ru" and chosen == ["fr", "ru"],
		"%s / %s" % [Localizer.language, str(chosen)])
	screen.set("_touch_active", false)
	Localizer._apply("default", false)
	screen.set("_focus_key", "en")
	var key_right := InputEventKey.new()
	key_right.keycode = KEY_RIGHT
	key_right.pressed = true
	screen.call("_gui_input", key_right)
	var key_enter := InputEventKey.new()
	key_enter.keycode = KEY_ENTER
	key_enter.pressed = true
	screen.call("_gui_input", key_enter)
	_check("sélection clavier : flèche puis Entrée applique français",
		Localizer.language == "fr" and str(screen.get("_focus_key")) == "fr")
	Localizer._apply("default", false)
	screen.set("_focus_key", "en")
	var key_tab := InputEventKey.new()
	key_tab.keycode = KEY_TAB
	key_tab.shift_pressed = true
	key_tab.pressed = true
	screen.call("_gui_input", key_tab)
	_check("clavier : Maj+Tab boucle le focus", str(screen.get("_focus_key")) == "ru")
	var key_space := InputEventKey.new()
	key_space.keycode = KEY_SPACE
	key_space.pressed = true
	screen.call("_gui_input", key_space)
	_check("clavier : Espace valide le focus",
		Localizer.language == "ru" and str(screen.get("_focus_key")) == "ru")
	Localizer._apply("default", false)
	screen.set("_focus_key", "en")
	var pad_right := InputEventJoypadButton.new()
	pad_right.button_index = JOY_BUTTON_DPAD_RIGHT
	pad_right.pressed = true
	screen.call("_gui_input", pad_right)
	_check("joypad : croix droite déplace le focus",
		str(screen.get("_focus_key")) == "fr")
	var pad_a := InputEventJoypadButton.new()
	pad_a.button_index = JOY_BUTTON_A
	pad_a.pressed = true
	screen.call("_gui_input", pad_a)
	_check("joypad : A valide le focus",
		Localizer.language == "fr" and str(screen.get("_focus_key")) == "fr")
	Localizer._apply("default", false)
	screen.set("_focus_key", "en")
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = 1.0
	screen.call("_gui_input", motion)
	_check("joypad : stick gauche déplace le focus",
		str(screen.get("_focus_key")) == "fr")
	var motion_release := InputEventJoypadMotion.new()
	motion_release.axis = JOY_AXIS_LEFT_X
	motion_release.axis_value = 0.0
	screen.call("_gui_input", motion_release)
	var mouse_move := InputEventMouseMotion.new()
	mouse_move.position = en_center_for(screen)
	screen.call("_gui_input", mouse_move)
	_check("souris : survol met à jour focus et survol",
		str(screen.get("_hover_key")) == "en" \
		and str(screen.get("_focus_key")) == "en")
	_check("choix invalide refusé", not bool(screen.call("choose_language", "de")) \
		and Localizer.language == "default")
	_check("Retour laisse quitter le premier écran",
		not bool(screen.call("handle_back")))
	_check("mode rendu : choix sans navigation",
		bool(screen.call("choose_language", "fr"))
		and Localizer.language == "fr")
	_release(screen)
	# Navigation réelle : le choix ouvre l'écran de chargement (avant le menu
	# et le tutoriel), avec la langue choisie déjà active.
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		Localizer._apply("default", false)
		var host := Control.new()
		host.name = "LanguageRouterHost"
		host.size = Vector2(1280, 720)
		tree.root.add_child(host)
		var saved_host = Router.get("_host")
		var saved_route: String = Router.current_route
		var saved_screen: Node = Router.current_screen
		var saved_history: Array[String] = Router.history.duplicate()
		var saved_transition = Router.get("_transition")
		var saved_transition_tween = Router.get("_transition_tween")
		var saved_token: int = int(Router.get("_transition_token"))
		Router.set_host(host)
		Router.current_route = ""
		Router.current_screen = null
		Router.history.clear()
		var routed := Router.goto("language_select")
		var routed_screen := Router.current_screen
		var nav_ok: bool = routed and routed_screen != null
		if nav_ok:
						nav_ok = (bool(routed_screen.call("choose_language", "fr"))
				and Router.current_route == "loading"
				and Localizer.language == "fr"
				and UX_TEXTS.t("UX_TUT_NEXT") == "SUIVANT")
		_check("premier lancement : choix puis chargement en français", nav_ok,
			"route=%s langue=%s" % [Router.current_route, Localizer.language])
		if Router.current_screen != null and Router.current_screen != saved_screen:
			var parent := Router.current_screen.get_parent()
			if parent != null:
				parent.remove_child(Router.current_screen)
			Router.current_screen.queue_free()
		Router.set_host(saved_host)
		Router.current_route = saved_route
		Router.current_screen = saved_screen
		Router.history.clear()
		for route in saved_history:
			Router.history.append(route)
		Router.set("_transition", saved_transition)
		Router.set("_transition_tween", saved_transition_tween)
		Router.set("_transition_token", saved_token)
		host.free()
	Localizer.settings_path = previous_path
	Localizer._apply(previous_language, false)
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(temp_path + suffix):
			DirAccess.remove_absolute(App.absolute_path(temp_path + suffix))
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
	var overlay = screen.get("overlay")
	if overlay != null:
		var records_rect: Rect2 = overlay.call("_rect_for", "records")
		var screen_rect := Rect2(Vector2.ZERO, Vector2(App.STAGE_SIZE))
		_check("rectangles du menu : scène = JSON",
			records_rect == MAIN_MENU_GEOMETRY.records_rect()
			and (overlay.call("_all_rects") as Dictionary).size() == 4,
			"%s / %s" % [records_rect, MAIN_MENU_GEOMETRY.records_rect()])
		# Le vrai _draw doit dessiner le panneau et le libellé au même endroit
		# que la zone cliquable.
		var recorder := DrawRecorder.new()
		var saved_target = overlay.get("draw_target")
		var saved_hover = overlay.get("_hover_key")
		overlay.set("draw_target", recorder)
		overlay.set("_hover_key", "")
		overlay.call("_draw")
		overlay.set("draw_target", saved_target)
		overlay.set("_hover_key", saved_hover)
		var fill_ok := false
		var border_ok := false
		for entry in recorder.rects:
			if (entry as Dictionary).get("rect", Rect2()) != records_rect:
				continue
			if bool((entry as Dictionary).get("filled", false)):
				fill_ok = true
			else:
				border_ok = true
		var label_draw: Dictionary = {}
		for entry in recorder.strings:
			if str((entry as Dictionary).get("text", "")) \
					== MAIN_MENU_GEOMETRY.label_of("text:RECORDS"):
				label_draw = entry
				break
		var label_ok := false
		var label_aligned := false
		var label_rect := Rect2()
		var label_font := label_draw.get("font") as Font
		if label_font != null:
			var label_size := int(label_draw.get("font_size", 0))
			var baseline: Vector2 = label_draw.get("position", Vector2.ZERO)
			var ascent := label_font.get_ascent(label_size)
			var descent := label_font.get_descent(label_size)
			label_rect = Rect2(baseline.x, baseline.y - ascent,
				float(label_draw.get("width", 0.0)), ascent + descent)
			label_ok = label_size == MAIN_MENU_GEOMETRY.RECORDS_LABEL_SIZE \
				and label_rect.position.y >= records_rect.position.y \
				and label_rect.end.y <= records_rect.end.y \
				and screen_rect.encloses(label_rect)
			label_aligned = int(label_draw.get("alignment", -1)) \
				== HORIZONTAL_ALIGNMENT_CENTER
		# Le survol/focus dessine un cadre carré coloré, sans disque rond.
		overlay.set("_hover_key", "continue")
		var hovered_recorder := DrawRecorder.new()
		overlay.set("draw_target", hovered_recorder)
		overlay.call("_draw")
		overlay.set("draw_target", saved_target)
		overlay.set("_hover_key", saved_hover)
		var focus_ok := false
		var focus_rect: Rect2 = MAIN_MENU_GEOMETRY.continue_rect().grow(MAIN_MENU_GEOMETRY.FOCUS_MARGIN)
		for entry in hovered_recorder.rects:
			if not bool((entry as Dictionary).get("filled", true)) \
					and ((entry as Dictionary).get("rect", Rect2()) as Rect2).is_equal_approx(focus_rect):
				focus_ok = true
		_check("bouton records visible et survol en cadre carré sans disque",
			screen_rect.encloses(records_rect) and fill_ok and border_ok
			and label_ok and label_aligned and focus_ok
			and hovered_recorder.circles.is_empty(),
			"%s / %s / %s / %s" % [records_rect, label_rect, label_draw.get("text", ""),
				focus_rect if focus_ok else hovered_recorder.rects])
		var fired := {"records": 0}
		overlay.records_requested.connect(func() -> void: fired["records"] += 1)
		var center := records_rect.get_center()
		overlay.call("_begin_press", center)
		overlay.call("_end_press", center)
		_check("clic sur Records demande l'écran records",
			int(fired["records"]) == 1
			and str(overlay.call("_key_at", center)) == "records")
		_check("pas de sélecteur de langue sur l'accueil",
			str(overlay.call("_key_at", Vector2(760, 50))) == "")
		_check("bouton Plus de jeux retiré",
			not (overlay.call("_all_rects") as Dictionary).has("info")
			and str(overlay.call("_key_at", Vector2(671, 430))) == "")
	_release(screen)
	_end()


func _test_main_menu_navigation() -> void:
	## Menu principal : flèches, Entrée/Espace et joypad (croix, stick gauche, A)
	## déplacent le cadre de sélection et activent les mêmes boutons que la souris.
	_start("main-menu navigation")
	var state := ShipState.create_default()
	var screen := _instantiate("main_menu", state)
	if screen == null or screen.get("overlay") == null:
		_check("overlay du menu présent", false)
		_end()
		return
	var overlay = screen.get("overlay")
	var fired := {"continue": 0, "settings": 0, "records": 0}
	overlay.continue_requested.connect(func() -> void: fired["continue"] = int(fired["continue"]) + 1)
	overlay.settings_requested.connect(func() -> void: fired["settings"] = int(fired["settings"]) + 1)
	overlay.records_requested.connect(func() -> void: fired["records"] = int(fired["records"]) + 1)
	overlay.set("_hover_key", "")
	overlay._gui_input(_nav_key(KEY_ENTER))
	_check("Entrée initiale active Continuer", str(overlay.get("_hover_key")) == "continue"
		and int(fired["continue"]) == 1, str(fired))
	overlay.set("_hover_key", "")
	overlay._gui_input(_nav_key(KEY_LEFT))
	_check("première flèche sélectionne Continuer", str(overlay.get("_hover_key")) == "continue")
	overlay._gui_input(_nav_key(KEY_LEFT))
	_check("gauche : Trophées", str(overlay.get("_hover_key")) == "trophies")
	overlay._gui_input(_nav_key(KEY_RIGHT))
	_check("droite : Réglages", str(overlay.get("_hover_key")) == "settings")
	overlay._gui_input(_nav_key(KEY_RIGHT))
	_check("droite : Records", str(overlay.get("_hover_key")) == "records")
	overlay._gui_input(_nav_key(KEY_UP))
	_check("haut : Continuer", str(overlay.get("_hover_key")) == "continue")
	overlay._gui_input(_nav_key(KEY_DOWN))
	_check("bas : Réglages", str(overlay.get("_hover_key")) == "settings")
	overlay._gui_input(_nav_key(KEY_LEFT))
	_check("gauche : Trophées", str(overlay.get("_hover_key")) == "trophies")
	overlay._gui_input(_nav_key(KEY_RIGHT))
	overlay._gui_input(_nav_key(KEY_ENTER, true))
	_check("écho d'Entrée ignoré", int(fired["settings"]) == 0)
	overlay._gui_input(_nav_key(KEY_ENTER))
	_check("Entrée active Réglages", int(fired["settings"]) == 1)
	overlay._gui_input(_nav_key(KEY_SPACE))
	_check("Espace active Réglages", int(fired["settings"]) == 2)
	var alt_enter := _nav_key(KEY_ENTER)
	alt_enter.alt_pressed = true
	overlay._gui_input(alt_enter)
	_check("Alt+Entrée non consommé", int(fired["settings"]) == 2
		and str(overlay.get("_hover_key")) == "settings")
	overlay._gui_input(_nav_key(KEY_F11))
	_check("F11 laisse le focus en place", str(overlay.get("_hover_key")) == "settings")
	overlay.set("_hover_key", "continue")
	overlay._gui_input(_nav_joy_button(JOY_BUTTON_DPAD_DOWN))
	_check("croix bas : Réglages", str(overlay.get("_hover_key")) == "settings")
	overlay._gui_input(_nav_joy_button(JOY_BUTTON_A, false))
	_check("relâchement A sans activation", int(fired["settings"]) == 2)
	overlay._gui_input(_nav_joy_button(JOY_BUTTON_A))
	_check("A active Réglages", int(fired["settings"]) == 3)
	overlay.set("_hover_key", "continue")
	overlay.set("_stick_axes", Vector2.ZERO)
	overlay.set("_stick_direction", Vector2i.ZERO)
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_Y, 1.0))
	_check("stick bas : Réglages", str(overlay.get("_hover_key")) == "settings")
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_Y, 0.9))
	_check("stick maintenu ne répète pas", str(overlay.get("_hover_key")) == "settings")
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_Y, 0.0))
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_Y, -1.0))
	_check("stick haut : retour à Continuer", str(overlay.get("_hover_key")) == "continue")
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_Y, 0.0))
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 1.0))
	_check("stick droit : Records", str(overlay.get("_hover_key")) == "records")
	overlay._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_Y, 0.0))
	overlay._gui_input(_nav_key(KEY_ENTER))
	_check("Entrée active Records", int(fired["records"]) == 1, str(fired))
	_release(screen)
	_end()


func _test_main_menu_backdrop() -> void:
	## Le fond fourni est obligatoire : il est chargé, couvre l'écran sans
	## déformation et masque toujours le décor BG_mainMenu d'origine.
	_start("main-menu backdrop")
	var path := MAIN_MENU_GEOMETRY.ORBIT_PATH
	_check("fond d'accueil présent",
		ResourceLoader.exists(path) or FileAccess.file_exists(path), path)
	var state := ShipState.create_default()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_check("écran construit", false)
		_end()
		return
	var background := screen.get("_background") as ColorRect
	var frame := screen.get("_frame") as ColorRect
	var base_view = screen.get("_base_view")
	var backdrop := screen.get("_backdrop") as TextureRect
	var texture: Texture2D = backdrop.texture if backdrop != null else null
	_check("fond chargé", texture != null)
	if texture != null:
		var source := Vector2(texture.get_width(), texture.get_height())
		_check("fond non vide", source.x > 0.0 and source.y > 0.0, str(source))
		_check("fond plein écran", backdrop != null
			and backdrop.anchor_left == 0.0 and backdrop.anchor_top == 0.0
			and backdrop.anchor_right == 1.0 and backdrop.anchor_bottom == 1.0
			and is_zero_approx(backdrop.offset_right)
			and is_zero_approx(backdrop.offset_bottom))
		## Ces deux propriétés sont la garantie de cadrage : l'image remplit la
		## fenêtre en conservant son rapport, quitte à rogner les bords.
		_check("couverture sans déformation", backdrop != null
			and backdrop.expand_mode == TextureRect.EXPAND_IGNORE_SIZE
			and backdrop.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		var stage := screen.get("_stage") as Control
		_check("fond derrière le logo et les boutons",
			stage != null and background != null
			and backdrop.get_index() > background.get_index()
			and backdrop.get_index() < stage.get_index())
		var cover := _cover_size(source, Vector2(1280, 720))
		_check("couverture 16:9 sans déformation",
			is_equal_approx(cover.x / source.x, cover.y / source.y)
			and cover.x >= 1280.0 and cover.y >= 720.0,
			str(cover))
	_check("ancien décor masqué", frame != null and not frame.visible
		and base_view != null and not bool(base_view.get("draw_background_color")))
	var hidden_main: PackedInt32Array = base_view.get("hidden_animations") \
		if base_view != null else PackedInt32Array()
	_check("fond, logo, vaisseau, boutons rouges d'origine et bouton Plus de jeux masqués",
		base_view != null and hidden_main.has(168) and hidden_main.has(169)
		and hidden_main.has(170) and hidden_main.has(173)
		and hidden_main.has(18) and hidden_main.has(171) and hidden_main.has(172),
		str(hidden_main))
	## L'identifiant masqué doit bien être l'animation du fond BG_mainMenu, du
	## vaisseau UI_titlePic (déjà dans le fond fourni), des trois boutons rouges
	## d'origine et du bouton Plus de jeux, pas un autre nœud de la scène qui
	## changerait avec les données.
	var menu_scene := DataStore.get_scene("mainMenu")
	var bg_animation := _find_animation_by_texture(menu_scene, "texture_168")
	var ship_animation := _find_animation_by_texture(menu_scene, "texture_170")
	var button_animations := _main_menu_button_animations(menu_scene)
	_check("animations du fond BG_mainMenu, du vaisseau, des boutons et du bouton Plus de jeux identifiées",
		bg_animation == 168 and ship_animation == 170
		and _find_moregames_animation(menu_scene) == 173
		and button_animations.has(18) and button_animations.has(171)
		and button_animations.has(172) and button_animations.has(173)
		and hidden_main.has(bg_animation) and hidden_main.has(ship_animation)
		and hidden_main.has(18) and hidden_main.has(171)
		and hidden_main.has(172) and hidden_main.has(173))
	# Les illustrations sont chargées une fois, mipmaps incluses.
	var menu_hd_path := MAIN_MENU_GEOMETRY.ORBIT_PATH
	var hangar_hd_path := "res://assets/sprites/reborn_dock.png"
	var menu_hd := App.load_mipmapped_texture(menu_hd_path)
	var hangar_hd := App.load_mipmapped_texture(hangar_hd_path)
	var hd_pair_cached := App.mipmapped_cache_limit() < 2 \
		or (App.load_mipmapped_texture(menu_hd_path) == menu_hd \
			and App.load_mipmapped_texture(hangar_hd_path) == hangar_hd)
	_check("illustration orbitale native avec mipmaps", menu_hd != null
		and menu_hd.get_width() >= 1600 and menu_hd.get_height() >= 900
		and menu_hd.get_image().has_mipmaps())
	_check("illustration du dock native avec mipmaps", hangar_hd != null
		and hangar_hd.get_width() >= 1600 and hangar_hd.get_height() >= 900
		and hangar_hd.get_image().has_mipmaps() and hd_pair_cached)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(820, 480)
	screen.call("_layout_stage")
	_check("fond filtré en 820 x 480", backdrop != null and texture != null
		and backdrop.texture == texture
		and backdrop.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	screen.size = Vector2(1920, 1080)
	screen.call("_layout_stage")
	var hd_stage := screen.get("_stage") as Control
	_check("fond conservé au redimensionnement 1080p", backdrop != null
		and backdrop.texture == texture and texture != null
		and backdrop.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		and hd_stage != null and hd_stage.scale.x >= 1.5)
	_release(screen)
	_end()


func _test_background_glow() -> void:
	## Lueurs d'ambiance très légères : respiration nulle à l'instant 0 (les
	## rendus figés restent identiques au fond seul), palier permanent ensuite,
	## et horloge gelée par `set_render_mode(true)`.
	_start("lueurs d'ambiance")
	var glow_script := load("res://scripts/menu/background_glow.gd")
	var glow = glow_script.new()
	_check("lueur : respiration nulle à l'instant 0",
		is_zero_approx(float(glow_script.pulse_value(0.0, 0.42))))
	var mid := float(glow_script.pulse_value(10.0, 0.42))
	var other := float(glow_script.pulse_value(15.0, 0.42))
	_check("lueur : palier permanent entre 55 % et 100 %",
		mid >= glow_script.BREATH_FLOOR * 0.99 and mid <= 1.0
		and other >= glow_script.BREATH_FLOOR * 0.99 and other <= 1.0
		and not is_equal_approx(mid, other),
		"%.3f / %.3f" % [mid, other])
	glow.set("_time", 4.0)
	glow.call("set_render_mode", true)
	_check("lueur : mode rendu gèle l'horloge et arrête le processus",
		is_zero_approx(float(glow.get("_time"))) and not glow.is_processing())
	glow.call("set_render_mode", false)
	_check("lueur : hors rendu, horloge remise à zéro et processus actif",
		glow.is_processing() and is_zero_approx(float(glow.get("_time"))))
	glow.free()
	var state := ShipState.create_default()
	var menu := _instantiate("main_menu", state)
	var menu_glow = menu.get("_glow") if menu != null else null
	var menu_backdrop = menu.get("_backdrop") if menu != null else null
	var menu_stage = menu.get("_stage") if menu != null else null
	_check("accueil : lueur entre le fond et le menu, sans entrée, gelée au rendu",
		menu_glow != null and menu_backdrop != null and menu_stage != null
		and menu_glow.get_index() == menu_backdrop.get_index() + 1
		and menu_glow.get_index() < menu_stage.get_index()
		and (menu_glow as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE
		and not (menu_glow as Node).is_processing()
		and is_zero_approx(float(menu_glow.get("_time"))))
	if menu != null:
		_release(menu)
	var fiche := _instantiate("details", state, {"levelX": 0, "levelY": 0})
	var fiche_glow = fiche.get("_glow") if fiche != null else null
	var fiche_backdrop = fiche.get("_backdrop") if fiche != null else null
	var specs: Array = fiche.call("_glow_specs", Vector2(1066.67, 480.0)) if fiche != null else []
	var center := Vector2.ZERO
	if not specs.is_empty():
		center = (specs[0] as Dictionary).get("center", Vector2.ZERO) as Vector2
	_check("fiche : lueur séparée du décor statique, alignée sur la planète en 20:9",
		fiche_glow != null and fiche_backdrop != null
		and fiche_backdrop.get("_time") == null
		and not (fiche_glow as Node).is_processing()
		and absf(center.x * 1066.67 - 713.33) < 1.0
		and absf(center.y * 480.0 - 250.0) < 0.01,
		"%s" % [center])
	if fiche != null:
		_release(fiche)
	for entry in [["shop", "_base_view"], ["settings", "_base_view"],
			["records", "_base_view"], ["winroom", "_base_view"],
			["craft", "_base_view"], ["hangar", "_background_shade"]]:
		var route := str(entry[0])
		var screen := _instantiate(route, state)
		var glow_node = null
		if screen != null:
			glow_node = screen.get("_glow")
			if glow_node == null:
				glow_node = screen.get("_backdrop_glow")
		var base_node = screen.get(str(entry[1])) if screen != null else null
		var overlay_node = screen.get("overlay") if screen != null else null
		var ok := glow_node != null and base_node != null and overlay_node != null
		if ok:
			ok = glow_node.get_index() > base_node.get_index() \
				and glow_node.get_index() < overlay_node.get_index() \
				and (glow_node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE \
				and not (glow_node as Node).is_processing() \
				and is_zero_approx(float(glow_node.get("_time")))
		_check("fond statique %s : lueur entre le décor et l'interface, gelée au rendu" % route, ok)
		if screen != null:
			_release(screen)
	## Mobile 20:9 : les halos suivent le décor (scène 820 px calée à gauche,
	## ou décor étiré sur winroom), pas la largeur logique bloquée à 820.
	STAGE_LAYOUT.force_fill_width = true
	var wide := Vector2(2400.0 / 2.25, 480.0)
	for wide_entry in [["shop", 0.53, 0.36, 0.0], ["winroom", 0.55, 0.10, 0.0],
			["craft", 0.17, 0.28, 0.0]]:
		var wide_route := str(wide_entry[0])
		var wide_screen := _instantiate(wide_route, state)
		if wide_screen == null:
			_check("%s 20:9 : lueur alignée sur le décor" % wide_route, false)
			continue
		wide_screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		wide_screen.size = Vector2(2400, 1080)
		wide_screen.call("_layout_stage")
		var wide_glow = wide_screen.get("_backdrop_glow")
		var wide_specs: Array = wide_glow.get("_glows") if wide_glow != null else []
		var wide_center := Vector2.ZERO
		if not wide_specs.is_empty():
			wide_center = (wide_specs[0] as Dictionary).get("center", Vector2.ZERO) as Vector2
		var expected_x := float(wide_entry[1]) * App.STAGE_SIZE.x + float(wide_entry[3])
		if wide_route == "winroom":
			expected_x = float(wide_entry[1]) * wide.x
		_check("%s 20:9 : lueur alignée sur le décor" % wide_route,
			wide_glow != null and not wide_specs.is_empty()
			and is_equal_approx((wide_glow as Control).size.x, wide.x)
			and is_equal_approx((wide_glow as Control).size.y, 480.0)
			and absf(wide_center.x * wide.x - expected_x) < 1.0
			and absf(wide_center.y * 480.0 - float(wide_entry[2]) * 480.0) < 0.5,
			"%s / %.2f" % [wide_center, expected_x])
		_release(wide_screen)
	STAGE_LAYOUT.force_fill_width = false
	var preview := _instantiate("shop", state)
	var preview_glow = preview.get("_backdrop_glow") if preview != null else null
	if preview_glow != null:
		preview_glow.set("_time", 3.0)
		preview_glow.call("set_process", true)
	if preview != null:
		preview.call("set_preview_state", state)
	_check("aperçu : set_preview_state regèle la lueur",
		preview_glow != null and not (preview_glow as Node).is_processing()
		and is_zero_approx(float(preview_glow.get("_time"))))
	if preview != null:
		_release(preview)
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
			and description.has(DataStore.get_text("UI_CRAFT_DESC_RELOAD") % 1.5),
			str(description))
		var count := state.get_store_modules().size()
		var result: Dictionary = overlay.call("craft")
		_check("fabrication acceptée", bool(result.get("ok", false)))
		_check("module ajouté au stock", state.get_store_modules().size() == count + 1)
		_check("cristaux débités", state.crystals_r == 1 and state.crystals_g == 1
			and state.crystals_b == 1)
	_release(screen)
	_end()
