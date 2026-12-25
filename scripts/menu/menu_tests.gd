class_name MenuTests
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
const UX_KIT := preload("res://scripts/ux/ux_kit.gd")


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


func run() -> Dictionary:
	_test_routes()
	_test_router_transaction()
	_test_cli_release_guard()
	_test_layout()
	_test_loading_screen()
	_test_language_select()
	_test_main_menu()
	_test_main_menu_navigation()
	_test_main_menu_backdrop()
	_test_background_glow()
	_test_trophies()
	_test_winroom()
	_test_craft()
	_test_secondary_screens()
	_test_records_history()
	_test_settings_save_transfer()
	_test_legacy_user_data_migration()
	_test_localization()
	_test_localized_screen_layout()
	_test_space_tint()
	_test_decor_tiles()
	_test_shop_previews()
	_test_shop_module_panel()
	_test_ux_texts()
	_test_ux_guide_model()
	_test_ux_state_and_tutorial_flow()
	_test_ux_screens()
	_test_selection_complete()
	_test_wide_screens()
	_test_ultrawide_screens()
	_test_android_safe_area_screens()
	_test_sharp_ui_corners()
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
	_check("version de l'application alignée sur project.godot",
		App.VERSION == str(ProjectSettings.get_setting("application/config/version", "")))
	for route in ROUTES:
		_check("route déclarée : %s" % route, Router.ROUTES.has(route))
		_check("scène présente : %s" % route,
			ResourceLoader.exists(str(SCENES[route])))
	var pack := load(str(SCENES["main_menu"])) as PackedScene
	_check("menu principal instanciable", pack != null)
	_end()


func _null_scene(_packed: PackedScene) -> Node:
	return null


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


func _test_wide_screens() -> void:
	## Mobile 20:9 : tous les écrans hors partie étendent leur largeur logique
	## sans étirement, et leurs commandes restent dans le cadre.
	_start("écrans 20:9")
	STAGE_LAYOUT.force_fill_width = true
	var state := ShipState.create_default()
	var expected := Vector2(2400.0 / 2.25, 480.0)
	var extra := expected.x - App.STAGE_SIZE.x
	var gutter := extra * 0.5
	for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
			"trophies", "records", "details"]:
		var screen := _instantiate(route, state)
		if screen == null:
			_check("écran 20:9 construit : %s" % route, false)
			continue
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(2400, 1080)
		screen.call("_layout_stage")
		var stage: Control = screen.get("_stage")
		var logical: Vector2 = screen.get("_stage_logical_size")
		var overlay: Control = screen.get("overlay")
		_check("%s 20:9 : stage étendu sans étirement" % route,
			stage != null and is_equal_approx(logical.x, expected.x)
			and is_equal_approx(logical.y, 480.0)
			and stage.scale.is_equal_approx(Vector2.ONE * 2.25)
			and is_equal_approx(stage.size.x, expected.x),
			"%s / %s / %s" % [logical,
				stage.scale if stage != null else Vector2.ZERO,
				stage.size if stage != null else Vector2.ZERO])
		_check("%s 20:9 : overlay à la largeur logique" % route,
			overlay != null and is_equal_approx(overlay.size.x, expected.x)
			and overlay.scale.is_equal_approx(Vector2.ONE),
			"%s / %s" % [overlay.size if overlay != null else Vector2.ZERO,
				overlay.scale if overlay != null else Vector2.ZERO])
		var base_view: Control = screen.get("_base_view")
		if base_view != null:
			var base_stage: Vector2 = base_view.get("stage_size")
			_check("%s 20:9 : décor étendu" % route,
				base_stage.is_equal_approx(logical), str(base_stage))
		match route:
			"main_menu":
				var cont: Rect2 = overlay.call("_rect_for", "continue")
				var records: Rect2 = overlay.call("_rect_for", "records")
				_check("menu 20:9 : commandes regroupées sous le titre",
					cont.end.x < logical.x * 0.45 and cont.position.x >= 48.0
					and is_equal_approx(records.end.x, cont.end.x) and records.position.y > cont.end.y
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", records.get_center())) == "records",
					"%s / %s" % [cont, records])
			"winroom":
				var close: Rect2 = WinRoomOverlay.CLOSE_RECT
				_check("victoire 20:9 : croix au bord droit, textes sur le décor",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
						and is_equal_approx(float(overlay.get("text_x")), extra * 0.5),
					"%s / %s" % [close, overlay.get("text_x")])
			"settings":
				var cont: Rect2 = SettingsOverlay.CONT_RECT
				var lang: Rect2 = SettingsOverlay.LANG_RECT
				var base_lang: Rect2 = overlay.get("_base_lang_rect")
				_check("réglages 20:9 : Continuer à droite, rangée décalée",
					cont.end.x <= logical.x - 4.0 and cont.position.x > 820.0
					and is_equal_approx(lang.position.x, base_lang.position.x + gutter)
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", lang.get_center())) == "lang",
					"%s / %s" % [cont, lang])
			"shop":
				var close: Rect2 = ShopOverlay.CLOSE_RECT
				var view: Rect2 = ShopOverlay.SHOP_VIEW_RECT
				var trash: Rect2 = ShopOverlay.TRASH_RECT
				var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
				var base_view_rect: Rect2 = overlay.get("_base_shop_view_rect")
				var base_trash: Rect2 = overlay.get("_base_trash_rect")
				var item_rect: Rect2 = overlay.call("_item_rect", 0)
				var slot_rect: Rect2 = overlay.call("_inventory_slot_rect", 0)
				var shifts: Dictionary = base_view.get("node_shifts") if base_view != null else {}
				var hidden_names: PackedStringArray = base_view.get("hidden_names") \
					if base_view != null else PackedStringArray()
				var bottom := SHOP_GEOMETRY.bottom_offset(logical.x)
				var wide_inventory := SHOP_GEOMETRY.wide_inventory_rect(logical.x)
				var shop_offset_x := float(overlay.get("shop_offset").x)
				var panel_left := SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + bottom
				var sell_right := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
					+ SHOP_GEOMETRY.SELL_FRAME_WIDTH + bottom
				var card_size: Vector2 = overlay.get("card_size")
				var column_step := float(overlay.get("column_step"))
				var grid_left := float(overlay.get("grid_left"))
				var columns := int(overlay.get("columns"))
				var track: Rect2 = ShopOverlay.SCROLL_TRACK_RECT
				var cards_right := grid_left \
					+ float(columns - 1) * column_step + card_size.x
				var first_premium: Rect2 = overlay.call("_item_rect", 4)
				var sixth_premium: Rect2 = overlay.call("_item_rect", 9)
				var seventh_premium: Rect2 = overlay.call("_item_rect", 10)
				_check("boutique 20:9 : panneau cadré, grille et rangée centrées",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and inventory.is_equal_approx(wide_inventory)
					and is_equal_approx(inventory.position.x, SHOP_GEOMETRY.SAFE_MARGIN)
					and is_equal_approx(inventory.position.y, SHOP_GEOMETRY.SAFE_MARGIN)
					and inventory.end.x > SHOP_GEOMETRY.inventory_rect().end.x
					and inventory.end.y <= logical.y - SHOP_GEOMETRY.SAFE_MARGIN + 0.01
					and hidden_names.has("defaultAcceptor")
					and is_equal_approx(view.position.x, base_view_rect.position.x + shop_offset_x)
					and is_equal_approx(view.position.x, panel_left)
					and is_equal_approx(view.end.x, sell_right)
					and is_equal_approx(view.size.x, sell_right - panel_left)
					and is_equal_approx(view.position.x - inventory.end.x,
						close.position.x - view.end.x)
					and is_equal_approx(trash.position.x, base_trash.position.x + bottom)
					and is_equal_approx(float(shifts.get("trash", 0.0)),
						SHOP_GEOMETRY.SELL_SHIFT + bottom)
					and not shifts.has("defaultAcceptor")
					and is_equal_approx(float(shifts.get("anim:4", 0.0)), extra)
					and is_equal_approx(float(shifts.get("anim:131", 0.0)), extra)
					and is_equal_approx(float(shifts.get("anim:203", 0.0)), extra)
					and is_equal_approx(card_size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
					and is_equal_approx(card_size.y, SHOP_GEOMETRY.card_size().y)
					and is_equal_approx(grid_left, view.position.x)
					and columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
					and is_equal_approx(column_step, (view.size.x
						- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP - card_size.x)
						/ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1))
					and is_equal_approx(cards_right,
						view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP)
					and is_equal_approx(sixth_premium.position.y,
						first_premium.position.y)
					and is_equal_approx(sixth_premium.position.x,
						grid_left + 5.0 * column_step)
					and sixth_premium.end.x <= view.end.x
						- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01
					and seventh_premium.position.y > first_premium.position.y
					and is_equal_approx(track.position.x,
						view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_OFFSET)
					and is_equal_approx(item_rect.position.x, view.position.x)
					and is_equal_approx(item_rect.size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
					and int(overlay.call("_item_at", item_rect.get_center())) == 0
					and is_equal_approx(slot_rect.position.x, 26.0)
					and is_equal_approx(slot_rect.size.x, 54.0)
					and is_equal_approx(float(overlay.get("bottom_offset").x), bottom)
					and SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
						<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
					and is_equal_approx(panel_left - inventory.end.x, close.position.x - sell_right),
					"%s / %s / %s / %s / %s / %d col. / 6e %s / bas %.2f" % [close, view,
						trash, inventory, item_rect, columns, sixth_premium, bottom])
			"map":
				var cancel: Rect2 = MapOverlay.cancel_rect()
				var info: Rect2 = MapOverlay.info_rect()
				var nodes: Array = (overlay.get("model") as Dictionary).get("nodes", [])
				var node_hit := false
				if not nodes.is_empty():
					var node: Dictionary = nodes[0]
					var node_center := (Vector2(float(node["x"]), float(node["y"]))
						+ (overlay.get("view_offset") as Vector2)
						+ (overlay.get("center_offset") as Vector2))
					var hit: Dictionary = overlay.call("_node_at_point", node_center)
					node_hit = not hit.is_empty() \
						and int(hit.get("level", -1)) == int(node.get("level", -2))
				_check("carte 20:9 : Annuler à droite, Info centré",
					cancel.end.x <= logical.x - 4.0 and cancel.position.x > 820.0
					and is_equal_approx(info.get_center().x, logical.x * 0.5)
					and is_equal_approx((overlay.get("center_offset") as Vector2).x, gutter)
					and node_hit,
					"%s / %s" % [cancel, info])
			"craft":
				var back: Rect2 = CraftOverlay.back_rect()
				var preview: Vector2 = CraftOverlay.preview_position()
				var add: Rect2 = (CraftOverlay.add_rects() as Dictionary)["R"]
				var base_preview: Vector2 = overlay.get("_base_preview_position")
				var base_add: Rect2 = (overlay.get("_base_add_rects") as Dictionary)["R"]
				_check("atelier 20:9 : retour à droite, aperçu décalé",
					back.end.x <= logical.x - 4.0 and back.position.x > 820.0
					and is_equal_approx(preview.x, base_preview.x + gutter)
					and is_equal_approx(add.position.x, base_add.position.x + extra)
					and str(overlay.call("_hit_key", add.get_center())) == "add:R"
					and str(overlay.call("_hit_key", back.get_center())) == "back",
					"%s / %s / %s" % [back, preview, add])
			"trophies":
				var close: Rect2 = TrophyOverlay.CLOSE_RECT
				var right: Rect2 = TrophyOverlay.RIGHT_RECT
				var left: Rect2 = TrophyOverlay.LEFT_RECT
				var trophy_geometry := preload("res://scripts/menu/trophy_geometry.gd")
				var row_ok := true
				for entry in trophy_geometry.TROPHIES:
					var center: Vector2 = overlay.call("card_center", entry)
					if center.x - trophy_geometry.FRAME_HALF.x < 0.0 \
							or center.x + trophy_geometry.FRAME_HALF.x > logical.x:
						row_ok = false
				overlay.call("set_scroll", 218.0)
				row_ok = row_ok and is_equal_approx(float(overlay.get("scroll_x")), 0.0)
				var hidden: PackedStringArray = base_view.get("hidden_names") if base_view != null \
					else PackedStringArray()
				_check("trophées 20:9 : cinq cartes centrées, flèches masquées, croix ancrée",
					row_ok and hidden.has("scrollLeft") and hidden.has("scrollRight")
					and close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and right.end.x <= logical.x - 4.0 and right.position.x > 820.0
					and is_equal_approx(left.position.x, (overlay.get("_base_left_rect") as Rect2).position.x)
					and str(overlay.call("_key_at", close.get_center())) == "close"
					and str(overlay.call("_key_at", right.get_center())).is_empty()
					and str(overlay.call("_key_at", left.get_center())).is_empty(),
					"%s / %s / %s / %s" % [close, left, right, hidden])
			"records":
				var back: Rect2 = RecordsOverlay.BACK_RECT
				var close: Rect2 = RecordsOverlay.CLOSE_RECT
				var shifts: Dictionary = base_view.get("node_shifts") if base_view != null else {}
				var hidden_anims: PackedInt32Array = base_view.get("hidden_animations") \
					if base_view != null else PackedInt32Array()
				var records_geometry := preload("res://scripts/menu/records_geometry.gd")
				var recorder := DrawRecorder.new()
				var records_skin := preload("res://scripts/menu/records_skin.gd")
				records_skin.draw(recorder, state, "", logical)
				_check("records 20:9 : retour à gauche, croix décalée, boutons inertes masqués",
					back.position.x < 100.0 and back.end.x < 820.0
					and str(overlay.call("_key_at", back.get_center())) == "back"
					and is_equal_approx(float(shifts.get("close", 0.0)), extra)
					and is_equal_approx(close.position.x,
						records_geometry.close_rect().position.x + extra)
					and str(overlay.call("_key_at", close.get_center())) == "close"
					and hidden_anims.has(records_geometry.GPLAY_ANIMATION)
					and recorder.draws.is_empty(),
					"%s / %s / %s / %s" % [back, close, shifts, hidden_anims])
			"details":
				var icon: Rect2 = overlay.get("icon_rect")
				var back: Rect2 = overlay.get("back_rect")
				_check("détails 20:9 : icône à droite, libellé à gauche",
					icon.end.x <= logical.x - 4.0 and icon.position.x > 820.0
					and back.position.x < 100.0
					and str(overlay.call("_key_at", icon.get_center())) == "back"
					and str(overlay.call("_key_at", back.get_center())) == "back",
					"%s / %s" % [icon, back])
		_release(screen)
	_reset_wide_static_layouts()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_ultrawide_screens() -> void:
	## Mobile 21:9 (2520 x 1080) : même cadrage étendu sans étirement que 20:9,
	## largeur logique 1120, commandes ancrées aux bords réels du stage.
	_start("écrans 21:9")
	STAGE_LAYOUT.force_fill_width = true
	var state := ShipState.create_default()
	var expected := Vector2(2520.0 / 2.25, 480.0)
	var extra := expected.x - App.STAGE_SIZE.x
	var gutter := extra * 0.5
	for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
			"trophies", "records", "details"]:
		var screen := _instantiate(route, state)
		if screen == null:
			_check("écran 21:9 construit : %s" % route, false)
			continue
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(2520, 1080)
		screen.call("_layout_stage")
		var stage: Control = screen.get("_stage")
		var logical: Vector2 = screen.get("_stage_logical_size")
		var overlay: Control = screen.get("overlay")
		_check("%s 21:9 : stage étendu sans étirement" % route,
			stage != null and is_equal_approx(logical.x, expected.x)
			and is_equal_approx(logical.y, 480.0)
			and stage.scale.is_equal_approx(Vector2.ONE * 2.25)
			and is_equal_approx(stage.size.x, expected.x),
			"%s / %s / %s" % [logical,
				stage.scale if stage != null else Vector2.ZERO,
				stage.size if stage != null else Vector2.ZERO])
		_check("%s 21:9 : overlay à la largeur logique" % route,
			overlay != null and is_equal_approx(overlay.size.x, expected.x)
			and overlay.size.y <= 480.0 + 0.01
			and is_equal_approx(overlay.scale.x, overlay.scale.y),
			"%s / %s" % [overlay.size if overlay != null else Vector2.ZERO,
				overlay.scale if overlay != null else Vector2.ZERO])
		var base_view: Control = screen.get("_base_view")
		if base_view != null:
			var base_stage: Vector2 = base_view.get("stage_size")
			_check("%s 21:9 : décor étendu" % route,
				base_stage.is_equal_approx(logical), str(base_stage))
		if overlay == null:
			_release(screen)
			continue
		match route:
			"main_menu":
				var cont: Rect2 = overlay.call("_rect_for", "continue")
				var records: Rect2 = overlay.call("_rect_for", "records")
				_check("menu 21:9 : commandes regroupées sous le titre",
					cont.end.x < logical.x * 0.45 and cont.position.x >= 48.0
					and is_equal_approx(records.end.x, cont.end.x) and records.position.y > cont.end.y
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", records.get_center())) == "records",
					"%s / %s" % [cont, records])
			"settings":
				var cont: Rect2 = SettingsOverlay.CONT_RECT
				var export_rect: Rect2 = SettingsOverlay.EXPORT_RECT
				var import_rect: Rect2 = SettingsOverlay.IMPORT_RECT
				var base_export: Rect2 = overlay.get("_base_export_rect")
				var base_import: Rect2 = overlay.get("_base_import_rect")
				_check("réglages 21:9 : Continuer et échange de sauvegarde accessibles",
					cont.end.x <= logical.x - 4.0 and cont.position.x > 820.0
					and is_equal_approx(export_rect.position.x, base_export.position.x + gutter)
					and is_equal_approx(import_rect.position.x, base_import.position.x + gutter)
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", export_rect.get_center())) == "export"
					and str(overlay.call("_key_at", import_rect.get_center())) == "import",
					"%s / %s / %s" % [cont, export_rect, import_rect])
			"winroom":
				var close: Rect2 = WinRoomOverlay.CLOSE_RECT
				_check("victoire 21:9 : croix au bord droit, textes sur le décor",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
						and is_equal_approx(float(overlay.get("text_x")), extra * 0.5),
					"%s / %s" % [close, overlay.get("text_x")])
			"shop":
				var close: Rect2 = ShopOverlay.CLOSE_RECT
				_check("boutique 21:9 : fermer ancré au bord droit",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0,
					str(close))
			"trophies":
				var close: Rect2 = TrophyOverlay.CLOSE_RECT
				_check("trophées 21:9 : croix ancrée au bord droit",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and str(overlay.call("_key_at", close.get_center())) == "close",
					str(close))
			"records":
				var close: Rect2 = RecordsOverlay.CLOSE_RECT
				_check("records 21:9 : croix décalée et cliquable",
					is_equal_approx(close.position.x,
						preload("res://scripts/menu/records_geometry.gd").close_rect().position.x + extra)
					and str(overlay.call("_key_at", close.get_center())) == "close",
					str(close))
			"details":
				var icon: Rect2 = overlay.get("icon_rect")
				_check("détails 21:9 : icône au bord droit",
					icon.end.x <= logical.x - 4.0 and icon.position.x > 820.0
					and str(overlay.call("_key_at", icon.get_center())) == "back",
					str(icon))
		_release(screen)
	_reset_wide_static_layouts()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_android_safe_area_screens() -> void:
	## Repli Android : la scène de base (boutons, icônes, panneaux) doit suivre
	## exactement la transformation de l'overlay dans la zone sûre, sinon les
	## visuels restent sous l'encoche et ne correspondent plus aux clics.
	## Deux cadrages : 20:9 étendu (overlay à l'échelle 1) et 16:9 avec encoche
	## (overlay réduit et recentré dans la hauteur sûre).
	_start("écrans zone sûre Android")
	var state := ShipState.create_default()
	var configs := [
		{"label": "20:9", "viewport": Vector2(1600, 720),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(1600, 720),
				Vector2(1600, 720), Rect2i(60, 0, 1480, 720), true)},
		{"label": "16:9", "viewport": Vector2(1920, 1080),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(1920, 1080),
				Vector2(1920, 1080), Rect2i(80, 0, 1840, 1080), true)},
		{"label": "21:9", "viewport": Vector2(2520, 1080),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(2520, 1080),
				Vector2(2520, 1080), Rect2i(120, 0, 2280, 1080), true)},
	]
	for config_value in configs:
		var config: Dictionary = config_value
		var format_label := str(config["label"])
		var viewport: Vector2 = config["viewport"]
		var safe: Rect2 = config["safe"]
		for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
				"trophies", "records", "details"]:
			var screen := _instantiate(route, state)
			if screen == null:
				_check("écran zone sûre construit : %s" % route, false)
				continue
			screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
			screen.size = viewport
			screen.set("_forced_safe_local", safe)
			screen.call("_layout_stage")
			var stage: Control = screen.get("_stage")
			var logical: Vector2 = screen.get("_stage_logical_size")
			var overlay: Control = screen.get("overlay")
			var overlay_frame := Rect2(overlay.position,
				overlay.size * overlay.scale)
			var screen_frame := Rect2(
				stage.position + overlay.position * stage.scale,
				overlay.size * overlay.scale * stage.scale)
			var safe_ok: bool = safe.grow(0.5).encloses(screen_frame) \
				and overlay_frame.end.x <= logical.x + 0.01
			var safe_detail := ""
			if route == "shop":
				var base_early: Control = screen.get("_base_view")
				var hidden_early: PackedStringArray = base_early.get("hidden_names") \
					if base_early != null else PackedStringArray()
				var overlay_logical: Vector2 = screen.get("_overlay_logical_size")
				var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
				var wide := SHOP_GEOMETRY.is_wide_layout(overlay_logical.x)
				# Sur mobile, le HUD cadré remplace le panneau du décor dans les
				# deux formats : large en 20:9, compact en 16:9 ou grande encoche.
				var framed_margin := SHOP_GEOMETRY.SAFE_MARGIN \
					if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT.position.x
				var expected_inventory := SHOP_GEOMETRY.wide_inventory_rect(overlay_logical.x) \
					if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT
				safe_ok = safe_ok \
					and inventory.is_equal_approx(expected_inventory) \
					and inventory.position.x >= framed_margin - 0.01 \
					and inventory.position.y >= framed_margin - 0.01 \
					and inventory.end.x <= overlay_logical.x - framed_margin + 0.01 \
					and inventory.end.y <= overlay_logical.y - framed_margin + 0.01 \
					and hidden_early.has("defaultAcceptor")
				safe_detail = " / inventaire %s / large=%s" % [inventory, str(wide)]
			_check("%s %s zone sûre : overlay replié dans la zone sûre" % [route, format_label],
				safe_ok,
				"%s / %s / %s%s" % [safe, screen_frame, overlay_frame, safe_detail])
			if format_label == "16:9":
				var folded_frame := Rect2(
					stage.position + overlay.position * stage.scale,
					overlay.size * overlay.scale * stage.scale)
				var centered := safe.grow(0.5).encloses(folded_frame) \
					and absf((folded_frame.position.x - safe.position.x)
						- (safe.end.x - folded_frame.end.x)) <= 1.0 \
					and absf((folded_frame.position.y - safe.position.y)
						- (safe.end.y - folded_frame.end.y)) <= 1.0
				_check("16:9 encoche : overlay réduit et centré",
					overlay.scale.x < 0.999
						and is_equal_approx(overlay.scale.x, overlay.scale.y)
						and centered,
					"%s / %s / %s" % [overlay.scale, folded_frame, safe])
			var base_view: Control = screen.get("_base_view")
			if base_view != null:
				var base_frame := Rect2(base_view.position,
					(base_view.get("stage_size") as Vector2) * base_view.scale)
				_check("%s %s zone sûre : base et overlay même transformation" % [route, format_label],
					base_frame.is_equal_approx(overlay_frame)
						and base_view.position.is_equal_approx(overlay.position)
						and base_view.scale.is_equal_approx(overlay.scale),
					"%s / %s / %s / %s" % [base_frame, overlay_frame,
						base_view.position, base_view.scale])
				var backdrop: Control = screen.get("_background_view")
				_check("%s %s zone sûre : fond plein stage derrière la base" % [route, format_label],
					backdrop != null and backdrop.position.is_zero_approx()
						and backdrop.scale.is_equal_approx(Vector2.ONE)
						and (backdrop.get("stage_size") as Vector2).is_equal_approx(logical)
						and backdrop.get_index() < base_view.get_index(),
					"%s / %s / %s" % [backdrop.position if backdrop != null else Vector2.INF,
						backdrop.scale if backdrop != null else Vector2.INF,
						backdrop.get("stage_size") if backdrop != null else Vector2.ZERO])
				_check("%s %s zone sûre : fond seul et décalages de remplissage copiés" % [route, format_label],
					backdrop != null and bool(backdrop.get("background_only"))
						and backdrop.get("fill_shifts") == base_view.get("fill_shifts"),
					"%s / %s" % [backdrop.get("background_only") if backdrop != null else false,
						backdrop.get("fill_shifts") if backdrop != null else {}])
				if route == "map" and backdrop != null:
					screen.call("_on_grid_shift_changed", Vector2(0.25, 0.5))
					var base_shifts: Dictionary = base_view.get("fill_shifts")
					var backdrop_shifts: Dictionary = backdrop.get("fill_shifts")
					_check("carte %s zone sûre : grille du fond décalée comme la base" % format_label,
						base_shifts.has(MAP_GEOMETRY.GRID_NODE)
							and backdrop_shifts.has(MAP_GEOMETRY.GRID_NODE)
							and (base_shifts[MAP_GEOMETRY.GRID_NODE] as Vector2).is_equal_approx(
								backdrop_shifts[MAP_GEOMETRY.GRID_NODE]),
						"%s / %s" % [base_shifts, backdrop_shifts])
				if route == "main_menu":
					var cont: Rect2 = overlay.call("_rect_for", "continue")
					var origin := MAIN_MENU_GEOMETRY.continue_rect().get_center()
					origin.x += maxf(0, (overlay.get("stage_size") as Vector2).x - App.STAGE_SIZE.x) * 0.14
					var icon_stage := overlay.position + origin * overlay.scale
					var icon_screen := stage.position + icon_stage * stage.scale
					var click_stage := overlay.position + cont.get_center() * overlay.scale
					var click_screen := stage.position + click_stage * stage.scale
					_check("menu %s zone sûre : icône Continuer alignée sur le clic" % format_label,
						icon_screen.distance_to(click_screen) < 0.05
							and str(overlay.call("_key_at", cont.get_center())) == "continue",
						"%s / %s / %s" % [icon_screen, click_screen, cont])
			else:
				var backdrop: Control = screen.get("_backdrop")
				_check("%s %s zone sûre : décor de fond plein stage" % [route, format_label],
					backdrop != null
						and (backdrop.get("stage_size") as Vector2).is_equal_approx(logical),
					"%s / %s" % [logical,
						backdrop.get("stage_size") if backdrop != null else Vector2.ZERO])
			screen.set("_forced_safe_local", Rect2())
			screen.call("_layout_stage")
			var restored_base := base_view == null or (base_view.position.is_zero_approx()
				and base_view.scale.is_equal_approx(Vector2.ONE)
				and (base_view.get("stage_size") as Vector2).is_equal_approx(logical))
			_check("%s %s sans encoche : base et overlay restaurés" % [route, format_label],
				restored_base and overlay.position.is_zero_approx()
					and overlay.scale.is_equal_approx(Vector2.ONE)
					and overlay.size.is_equal_approx(logical)
					and screen.get("_background_view") == null,
				"%s / %s / %s / %s" % [overlay.position, overlay.scale, overlay.size,
					screen.get("_background_view")])
			_release(screen)
	# Glissement tactile réel dans la boutique avec encoche : le doigt part
	# d'une case du HUD cadré et se pose sur VENDRE, via le routage GUI d'un
	# SubViewport (coordonnées écran, hit-testing compris). En 20:9 le HUD est
	# large ; en 16:9 l'overlay est réduit et centré, donc le HUD est compact.
	for config_value in configs:
		var config: Dictionary = config_value
		var format_label := str(config["label"])
		var touch_result := _touch_drag_inventory_to_sell(
			config["viewport"], config["safe"])
		var touch_label := "boutique %s encoche : glissement tactile inventaire → VENDRE" % format_label
		if format_label == "16:9":
			touch_label += " (HUD compact)"
		_check(touch_label, bool(touch_result.get("ok", false)),
			str(touch_result.get("detail", "")))
	_reset_wide_static_layouts()
	_end()


func _touch_drag_inventory_to_sell(viewport_size: Vector2, safe: Rect2) -> Dictionary:
	## Monte une boutique dans un SubViewport avec encoche simulée, vérifie que
	## son HUD cadré est actif (large en 20:9, compact en 16:9), puis glisse le
	## premier module de l'inventaire vers VENDRE avec de vrais événements
	## tactiles routés par le viewport (hit-testing GUI, transformation repliée
	## de l'overlay).
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return {"ok": false, "detail": "arbre de scène indisponible"}
	var viewport := SubViewport.new()
	viewport.size = Vector2i(int(viewport_size.x), int(viewport_size.y))
	viewport.gui_disable_input = false
	tree.root.add_child(viewport)
	var host := Control.new()
	host.size = viewport_size
	viewport.add_child(host)
	var packed := load(str(SCENES["shop"])) as PackedScene
	var screen := packed.instantiate() as Control
	host.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = viewport_size
	screen.position = Vector2.ZERO
	screen.set("_forced_safe_local", safe)
	screen.call("_layout_stage")
	var state := ShipState.create_default()
	screen.call("setup", {"renderMode": true, "state": state})
	var overlay: Control = screen.get("overlay")
	var stage: Control = screen.get("_stage")
	var base_view: Control = screen.get("_base_view")
	var result := {"ok": false, "detail": "overlay ou scène absent"}
	if overlay != null and stage != null:
		var hidden: PackedStringArray = base_view.get("hidden_names") \
			if base_view != null else PackedStringArray()
		var overlay_logical: Vector2 = screen.get("_overlay_logical_size")
		var panel: Rect2 = overlay.get("inventory_panel_rect")
		var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
		var wide := SHOP_GEOMETRY.is_wide_layout(overlay_logical.x)
		var expected_inventory := SHOP_GEOMETRY.wide_inventory_rect(overlay_logical.x) \
			if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT
		var card_size: Vector2 = overlay.get("card_size")
		var wide_ok: bool = wide \
			and overlay.scale.is_equal_approx(Vector2.ONE) \
			and int(overlay.get("columns")) == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
		var compact_ok: bool = not wide \
			and is_equal_approx(overlay_logical.x, App.STAGE_SIZE.x) \
			and overlay.scale.x < 0.999 \
			and is_equal_approx(overlay.scale.x, overlay.scale.y) \
			and int(overlay.get("columns")) == SHOP_GEOMETRY.COLUMNS \
			and is_equal_approx(float(overlay.get("column_step")),
				SHOP_GEOMETRY.COLUMN_STEP) \
			and is_equal_approx(card_size.x, SHOP_GEOMETRY.card_size().x)
		var overlay_frame := Rect2(
			stage.position + overlay.position * stage.scale,
			overlay.size * overlay.scale * stage.scale)
		var panel_frame := Rect2(
			stage.position + (overlay.position + panel.position * overlay.scale) * stage.scale,
			panel.size * overlay.scale * stage.scale)
		var frame_ok: bool = safe.grow(0.5).encloses(overlay_frame) \
			and safe.grow(0.5).encloses(panel_frame) \
			and absf((overlay_frame.position.x - safe.position.x)
				- (safe.end.x - overlay_frame.end.x)) <= 1.0 \
			and absf((overlay_frame.position.y - safe.position.y)
				- (safe.end.y - overlay_frame.end.y)) <= 1.0
		var framed_ok: bool = overlay.is_inside_tree() and overlay.visible \
			and overlay.mouse_filter == Control.MOUSE_FILTER_STOP \
			and hidden.has("defaultAcceptor") \
			and panel.is_equal_approx(expected_inventory) \
			and inventory.is_equal_approx(expected_inventory) \
			and (wide_ok or compact_ok) and frame_ok
		var visible: Array = overlay.call("_inventory_visible_modules")
		if visible.is_empty():
			result = {"ok": false, "detail": "inventaire vide"}
		else:
			var module: ShipModule = visible[0]
			var refund := ProgressRules.sell_price(module.price)
			var total_before := state.modules.size()
			var crystals_before := state.crystals
			var slot_local: Vector2 = overlay.call("_inventory_slot_center", 0)
			var trash_local: Vector2 = ShopOverlay.TRASH_RECT.get_center()
			var slot_screen := stage.position \
				+ (overlay.position + slot_local * overlay.scale) * stage.scale
			var trash_screen := stage.position \
				+ (overlay.position + trash_local * overlay.scale) * stage.scale
			var down := InputEventScreenTouch.new()
			down.index = 0
			down.pressed = true
			down.position = slot_screen
			viewport.push_input(down, true)
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.position = trash_screen
			drag.relative = trash_screen - slot_screen
			viewport.push_input(drag, true)
			var drag_active := str(overlay.get("_inventory_drag_id")) == module.id
			var up := InputEventScreenTouch.new()
			up.index = 0
			up.pressed = false
			up.position = trash_screen
			viewport.push_input(up, true)
			# La vente valide demande confirmation : le doigt valide YES.
			var confirm_open: bool = bool(overlay.call("confirm_open"))
			var yes_local: Vector2 = (overlay.call("confirm_yes_rect") as Rect2).get_center()
			var yes_screen := stage.position \
				+ (overlay.position + yes_local * overlay.scale) * stage.scale
			var yes_down := InputEventScreenTouch.new()
			yes_down.index = 0
			yes_down.pressed = true
			yes_down.position = yes_screen
			viewport.push_input(yes_down, true)
			var yes_up := InputEventScreenTouch.new()
			yes_up.index = 0
			yes_up.pressed = false
			yes_up.position = yes_screen
			viewport.push_input(yes_up, true)
			var sold_text := str(DataStore.get_text("UI_SHOP_SOLD", "default")) % refund
			var ok: bool = framed_ok and frame_ok \
				and safe.has_point(slot_screen) and safe.has_point(trash_screen) \
				and confirm_open \
				and ShopOverlay.INVENTORY_RECT.has_point(slot_local) \
				and ShopOverlay.TRASH_RECT.has_point(trash_local) \
				and drag_active \
				and state.modules.size() == total_before - 1 \
				and state.crystals == crystals_before + refund \
				and state.get_module(module.id) == null \
				and str(overlay.get("_inventory_drag_id")).is_empty() \
				and not bool(overlay.get("_touch_active")) \
				and str(overlay.get("status")) == sold_text
			result = {"ok": ok, "detail": "HUD cadré=%s (large=%s, compact=%s, cadre=%s, échelle %s) / case %s -> VENDRE %s / écran %s -> %s / glissement=%s / modules %d -> %d / cristaux %d -> %d / statut %s" % [
				str(framed_ok), str(wide_ok), str(compact_ok), str(frame_ok),
				str(overlay.scale), slot_local, trash_local, slot_screen, trash_screen,
				str(drag_active), total_before, state.modules.size(), crystals_before,
				state.crystals, str(overlay.get("status"))]}
	tree.root.remove_child(viewport)
	viewport.free()
	return result



func _reset_wide_static_layouts() -> void:
	## Les overlays réexposent leur géométrie en `static var` : remettre le
	## cadrage 820 après le test 20:9 pour ne pas polluer un test suivant.
	for script in [SettingsOverlay, MapOverlay, TrophyOverlay, ShopOverlay,
			CraftOverlay, WinRoomOverlay, RecordsOverlay]:
		var overlay = script.new()
		overlay.call("apply_stage_layout", Vector2(App.STAGE_SIZE))
		overlay.free()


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


func en_center_for(screen: Node) -> Vector2:
	return ((screen.call("button_rects") as Dictionary)["en"] as Rect2).get_center()


func _signals_ok(screen: Node) -> bool:
	return screen.get("_focus_key") == "fr"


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


func _test_secondary_screens() -> void:
	## Réglages, boutique, carte, détails et records : chacun doit se
	## construire et exposer sa couche interactive. Ces écrans n'étaient pas
	## couverts, ce qui a laissé l'écran trophées disparaître sans alerte.
	_start("écrans secondaires")
	var state := ShipState.create_default()
	for route in ["settings", "shop", "map", "details", "records"]:
		var screen := _instantiate(route, state)
		_check("écran construit : %s" % route, screen != null)
		if screen == null:
			continue
		_check("couche interactive : %s" % route, screen.get("overlay") != null)
		_release(screen)
	# La langue se change dans les réglages (et dans le tutoriel).
	var settings_screen := _instantiate("settings", state)
	if settings_screen != null:
		var settings_overlay = settings_screen.get("overlay")
		if settings_overlay != null:
			var previous_language := Localizer.language
			var lang_center := SettingsOverlay.LANG_RECT.get_center()
			settings_overlay.call("_begin_press", lang_center)
			settings_overlay.call("_end_press", lang_center)
			_check("réglages : le bouton langue change la langue",
				Localizer.language != previous_language,
				"%s -> %s" % [previous_language, Localizer.language])
			Localizer._apply(previous_language, false)
		_release(settings_screen)
	# La flèche de retour a bougé de la scène d'origine vers le dessin HD :
	# vérifier que la flèche et le libellé restent tous deux cliquables.
	var details := _instantiate("details", state)
	if details != null:
		var overlay = details.get("overlay")
		if overlay != null:
			var fired := {"value": false}
			overlay.back_requested.connect(func() -> void: fired["value"] = true)
			var icon_hit: bool = overlay.call("_key_at",
				(overlay.get("icon_rect") as Rect2).get_center()) == "back"
			var label_hit: bool = overlay.call("_key_at",
				(overlay.get("label_rect") as Rect2).get_center()) == "back"
			overlay.set("_pressed_key", "back")
			overlay.call("_end_press",
				(overlay.get("label_rect") as Rect2).get_center())
			_check("details : flèche retour cliquable",
				icon_hit and label_hit and bool(fired["value"]))
			# L'aperçu éditeur doit ignorer la souris APRÈS son _ready : on le
			# construit par le vrai cycle add_child -> _ready -> filtre.
			var tree := Engine.get_main_loop() as SceneTree
			var preview_ignores_mouse := false
			if tree != null:
				var preview_host := Control.new()
				tree.root.add_child(preview_host)
				var preview_layout = DETAILS_HUD_LAYOUT.new()
				preview_host.add_child(preview_layout)
				preview_layout.call("_ensure_preview")
				var preview = preview_layout.get("_preview")
				preview_ignores_mouse = preview != null \
					and preview.mouse_filter == Control.MOUSE_FILTER_IGNORE
				preview_host.free()
			_check("details : aperçu éditeur ignore la souris après _ready",
				preview_ignores_mouse)
			# Le layout est éditable : le libellé doit suivre la flèche quand on
			# la déplace, pas rester à la position du JSON.
			var layout := details.get_node_or_null("detailsLayout")
			var back_node := layout.get_node_or_null("BACK_RECT") if layout != null else null
			var icon_node := layout.get_node_or_null("ICON_RECT") if layout != null else null
			var label_follows := false
			var skin_follows := false
			var reset_ok := false
			if back_node is Control and icon_node is Control:
				var back_control := back_node as Control
				var icon_control := icon_node as Control
				var original_back_position := back_control.position
				var original_icon_position := icon_control.position
				back_control.position += Vector2(40, -20)
				icon_control.position += Vector2(18, 12)
				overlay.call("sync_details_layout", layout)
				var moved_back: Rect2 = overlay.get("back_rect")
				var moved_icon: Rect2 = overlay.get("icon_rect")
				var moved_label: Rect2 = overlay.get("label_rect")
				var back_moved := moved_back != DETAILS_GEOMETRY.back_rect()
				var icon_moved := moved_icon != DETAILS_GEOMETRY.icon_rect()
				label_follows = moved_label \
					== DETAILS_GEOMETRY.back_label_rect(moved_back) \
					and moved_label != DETAILS_GEOMETRY.back_label_rect()
				# Le vrai _draw doit dessiner avec les rectangles synchronisés,
				# pas avec ceux du JSON.
				var recorder := DrawRecorder.new()
				var saved_details: Dictionary = overlay.get("details")
				var saved_hover = overlay.get("_hover_key")
				var saved_target = overlay.get("draw_target")
				overlay.set("details", {})
				overlay.set("_hover_key", "back")
				overlay.set("draw_target", recorder)
				overlay.call("_draw")
				overlay.set("draw_target", saved_target)
				overlay.set("details", saved_details)
				overlay.set("_hover_key", saved_hover)
				var icon_draw: Dictionary = recorder.draws[0] \
					if not recorder.draws.is_empty() else {}
				var halo: Dictionary = recorder.circles[0] \
					if not recorder.circles.is_empty() else {}
				var label_draw: Dictionary = recorder.strings[0] \
					if not recorder.strings.is_empty() else {}
				var single_button := recorder.draws.size() == 1 \
					and recorder.circles.size() == 1 \
					and recorder.strings.size() == 1
				var expected_label := Vector2(
					moved_back.position.x + DETAILS_GEOMETRY.LABEL_MARGIN_X,
					moved_back.position.y + DETAILS_GEOMETRY.LABEL_MARGIN_Y)
				skin_follows = back_moved and icon_moved and label_follows \
					and single_button \
					and icon_draw.get("position", Vector2.ZERO) == moved_icon.get_center() \
					and halo.get("center", Vector2.ZERO) == moved_icon.get_center() \
					and label_draw.get("position", Vector2.ZERO) == expected_label
				back_control.position = original_back_position
				icon_control.position = original_icon_position
				overlay.call("sync_details_layout", layout)
				overlay.call("sync_details_layout", null)
				reset_ok = overlay.get("back_rect") == DETAILS_GEOMETRY.back_rect() \
					and overlay.get("icon_rect") == DETAILS_GEOMETRY.icon_rect() \
					and overlay.get("label_rect") == DETAILS_GEOMETRY.back_label_rect()
				overlay.call("sync_details_layout", layout)
			_check("details : libellé et dessin suivent la flèche",
				label_follows and skin_follows)
			_check("details : zones réinitialisées sans layout", reset_ok)
		_release(details)
	# Fiche de planète : la carte doit ouvrir les données de PlanetDetails.as
	# pour la planète demandée, et non un panneau local.
	var fiche_state := ShipState.create_default()
	var fiche := _instantiate("details", fiche_state, {"levelX": 9, "levelY": 2})
	_check("details : fiche construite", fiche != null)
	if fiche != null:
		var data: Dictionary = fiche.get("details")
		var seed_value := 9 * 17 + 2 * 1825 + 266226
		_check("details : nom généré",
			str(data.get("name", "")) == MapModel.generate_name(seed_value),
			str(data.get("name", "")))
		_check("details : danger = niveau", int(data.get("danger", -1)) == 9)
		_check("details : vidéo du seed",
			str(data.get("video", "")) == "mov_%x.avi" % (seed_value & 0xFFFFFFFF),
			str(data.get("video", "")))
		_check("details : planète générée", int(data.get("planetFrame", -1)) >= 0
			and int(data.get("planetFrame", -1)) <= 7, str(data.get("planetFrame", -1)))
		var map := MapModel.build(fiche_state)
		var map_frame := -1
		for value in map.get("nodes", []):
			var node: Dictionary = value
			if int(node.get("level", -1)) == 9 and int(node.get("yLevel", -1)) == 2:
				map_frame = int(node.get("planetFrame", -1))
				break
		_check("details : frame = carte",
			int(data.get("planetFrame", -1)) == map_frame,
			"%d / %d" % [int(data.get("planetFrame", -1)), map_frame])
		var enemies: Array = data.get("enemies", [])
		var present := 0
		for key in ["small", "middle", "big"]:
			if bool((data.get("presence", {}) as Dictionary).get(key, false)):
				present += 1
		_check("details : un type par alien présent", enemies.size() == present,
			"%d / %d" % [enemies.size(), present])
		for value in enemies:
			var row: Dictionary = value
			_check("details : PV et dégâts de %s" % str(row.get("labelKey", "?")),
				int(row.get("hp", 0)) >= 1 and int(row.get("damage", 0)) >= 1,
				"PV %d, dégâts %d" % [int(row.get("hp", 0)), int(row.get("damage", 0))])
		var bodies_ok := not enemies.is_empty()
		var body_sizes: Array = []
		for value in enemies:
			var row: Dictionary = value
			var appearance: Dictionary = row.get("appearance", {})
			var texture := appearance.get("texture", null) as Texture2D
			if texture == null or texture.get_width() <= 0:
				bodies_ok = false
			else:
				body_sizes.append(int(appearance.get("size", 0)))
		_check("details : corps d'aliens générés", bodies_ok,
			str(body_sizes))
		var pilots_value := int(data.get("pilots", -1))
		var engineers_value := int(data.get("engineers", -1))
		_check("details : équipage réel",
			pilots_value == 1 and engineers_value == 0,
			"%d / %d" % [pilots_value, engineers_value])
		var empty_crew := DrawRecorder.new()
		DETAILS_SKIN._draw_crew(empty_crew, HangarAssets.font(),
			{"pilots": 0, "engineers": 0})
		var one_crew := DrawRecorder.new()
		DETAILS_SKIN._draw_crew(one_crew, HangarAssets.font(),
			{"pilots": 1, "engineers": 0})
		_check("details : équipage à zéro masqué",
			empty_crew.draws.is_empty() and one_crew.draws.size() == 1
			and one_crew.strings.size() == 1)
		var fiche_overlay = fiche.get("overlay")
		_check("details : fiche transmise au dessin",
			fiche_overlay != null
			and str(fiche_overlay.get("details").get("name", "")) == str(data.get("name", "")))
		# PlanetDetails.onShow appelle bg.seed(SEED) : la nébuleuse doit suivre
		# la graine du niveau, et non un numéro d'image fixe. On vérifie la
		# texture réellement chargée, pas seulement un index recalculé : revenir
		# à `nebula_art(8)` dans `_make_nebula_texture` doit faire échouer.
		var backdrop = fiche.get("_backdrop")
		var expected_nebula := HangarAssets.nebula_index(seed_value)
		var got_seed := -1
		var got_nebula := -1
		var first_texture: Texture2D = null
		if backdrop != null:
			got_seed = int(backdrop.get("seed_value"))
			got_nebula = int(backdrop.call("current_nebula_index"))
			first_texture = backdrop.get("_nebula_texture") as Texture2D
		_check("details : nébuleuse liée à la graine",
			got_seed == seed_value and got_nebula == expected_nebula
			and first_texture != null,
			"%d / %d" % [got_seed, got_nebula])
		var same := _instantiate("details", fiche_state, {"levelX": 9, "levelY": 2})
		var same_backdrop = same.get("_backdrop") if same != null else null
		var same_texture: Texture2D = null
		var same_seed := -1
		var same_nebula := -1
		if same_backdrop != null:
			same_texture = same_backdrop.get("_nebula_texture") as Texture2D
			same_seed = int(same_backdrop.get("seed_value"))
			same_nebula = int(same_backdrop.call("current_nebula_index"))
		var same_bytes := first_texture != null and same_texture != null \
			and first_texture.get_image().get_data() == same_texture.get_image().get_data()
		_check("details : même graine, même nébuleuse",
			same_backdrop != null and same_seed == seed_value
			and same_nebula == got_nebula and same_bytes,
			"%d / %d" % [same_seed, same_nebula])
		_release(same)
		_release(fiche)
		var other := _instantiate("details", fiche_state, {"levelX": 0, "levelY": 0})
		var other_nebula := -1
		var other_seed := MapModel.level_seed(0, 0)
		var expected_other := HangarAssets.nebula_index(other_seed)
		var other_backdrop = other.get("_backdrop") if other != null else null
		var other_texture: Texture2D = null
		if other_backdrop != null:
			other_nebula = int(other_backdrop.call("current_nebula_index"))
			other_texture = other_backdrop.get("_nebula_texture") as Texture2D
		var other_bytes := first_texture != null and other_texture != null \
			and first_texture.get_image().get_data() != other_texture.get_image().get_data()
		_check("details : nébuleuse varie avec la graine",
			other_backdrop != null and expected_other != expected_nebula
			and other_nebula == expected_other and other_bytes,
			"%d / %d" % [expected_nebula, other_nebula])
		_release(other)
	# Niveau 30 : les trois tailles, la palette d'archive et toutes les paires
	# de bras du grand alien sont exercées.
	var full := _instantiate("details", fiche_state, {"levelX": 30, "levelY": 0})
	_check("details : fiche niveau 30 construite", full != null)
	if full != null:
		var full_data: Dictionary = full.get("details")
		var full_sizes: Array = []
		var full_archive := true
		var big_arms := 0
		for value in full_data.get("enemies", []):
			var row30: Dictionary = value
			var app30: Dictionary = row30.get("appearance", {})
			full_sizes.append(int(app30.get("size", 0)))
			if not bool(app30.get("archive", false)):
				full_archive = false
			if int(app30.get("size", 0)) == 4:
				big_arms = (app30.get("arms", []) as Array).size()
		_check("details : tailles 2/3/4 au niveau 30", full_sizes == [2, 3, 4],
			str(full_sizes))
		_check("details : archive et bras du grand", full_archive
			and big_arms >= 1 and big_arms <= 4, str(big_arms))
		var archive_textures := {}
		for value in full_data.get("enemies", []):
			var row30: Dictionary = value
			var app30: Dictionary = row30.get("appearance", {})
			archive_textures[str(row30.get("size", ""))] = app30.get("texture", null)
		var levels := LevelManager.new()
		var normal := EnemyLevelConfig.new()
		var normal_ready := normal.configure(levels.load_level(30), EnemyDatabase.new())
		var archive_ok := normal_ready
		for key in ["small", "middle", "big"]:
			var archive_tex := archive_textures.get(key, null) as Texture2D
			var normal_tex := normal.appearance_for(key).get("texture", null) \
				as Texture2D if normal_ready else null
			if archive_tex == null or normal_tex == null \
					or archive_tex.get_image().get_data() \
						== normal_tex.get_image().get_data():
				archive_ok = false
		_check("details : palette d'archive", archive_ok,
			str(archive_textures.keys()))
		# Dessine réellement les trois lignes dans un enregistreur : l'échelle
		# du corps suit la taille de l'apparence (small 2, middle 3, big 4),
		# l'emprise réelle (corps + chaîne complète des bras) tient dans la
		# ligne sans chevaucher la suivante, et chaque pièce des bras reproduit
		# la chaîne enemyHand_* de Data/objects.json avec les transformations
		# AS3 (orbite 20, reflet, pièces 42/40, frame de main, ordre de rendu).
		var scale_expected := {
			"small": 2, "middle": 3, "big": 4,
		}
		var body_scales := {2: 1.0, 3: 0.7, 4: 0.9}
		var scales_ok := true
		var scales_detail: Array = []
		var big_draws := 0
		var big_arms_drawn := false
		var big_arms_detail := ""
		var previous_bottom := -INF
		for index in range((full_data.get("enemies", []) as Array).size()):
			var row30: Dictionary = (full_data.get("enemies", []) as Array)[index]
			var app30: Dictionary = row30.get("appearance", {})
			var size_key := str(row30.get("size", ""))
			var app_size := int(app30.get("size", 0))
			var recorder := DrawRecorder.new()
			DETAILS_SKIN._draw_alien_body(recorder, row30,
				DETAILS_GEOMETRY.ROW_FIRST_Y
				+ float(index) * DETAILS_GEOMETRY.ROW_STEP)
			# Le corps est le seul dessin pour petit/moyen ; pour le grand, il
			# est dessiné en dernier, après les bras (ordre d'alien_B).
			var body_draw: Dictionary = recorder.draws[recorder.draws.size() - 1] \
				if not recorder.draws.is_empty() else {}
			var body_scale := 0.0
			if not body_draw.is_empty():
				body_scale = (body_draw.get("scale", Vector2.ZERO) as Vector2).x
			var texture30 := app30.get("texture", null) as Texture2D
			var base_scale := float(body_scales.get(app_size, -1.0))
			# Emprise réelle de chaque dessin (emprise opaque du corps, pièces
			# des bras tournées) : elle doit tenir dans la ligne, sans empiéter
			# sur la précédente ni sortir de la marge droite du panneau.
			var row_top := INF
			var row_bottom := -INF
			var row_left := INF
			var row_right := -INF
			for draw_value in recorder.draws:
				var bounds := _drawn_bounds(draw_value as Dictionary)
				if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
					continue
				row_top = minf(row_top, bounds.position.y)
				row_bottom = maxf(row_bottom, bounds.end.y)
				row_left = minf(row_left, bounds.position.x)
				row_right = maxf(row_right, bounds.end.x)
			var fits_row := row_top > previous_bottom \
				and row_bottom - row_top \
					<= DETAILS_GEOMETRY.ROW_BODY_MAX_HEIGHT + 0.05 \
				and row_left >= DETAILS_GEOMETRY.PANEL_RECT.position.x \
				and row_right <= DETAILS_GEOMETRY.PANEL_RECT.end.x \
					- DETAILS_GEOMETRY.ROW_BODY_RIGHT_MARGIN + 0.05
			previous_bottom = row_bottom
			if app_size != int(scale_expected.get(size_key, -1)) \
					or body_scale <= 0.0 \
					or body_scale > base_scale + 0.001 \
					or body_draw.get("texture", null) != texture30 or not fits_row:
				scales_ok = false
			scales_detail.append("%s:%d/%.2f" % [size_key, app_size, body_scale])
			if size_key == "big":
				big_draws = recorder.draws.size()
				big_arms_drawn = _details_big_arms_ok(app30, recorder, body_draw)
				big_arms_detail = _big_arms_reason
		_check("details : échelle des corps par ligne", scales_ok,
			str(scales_detail))
		_check("details : bras du grand dessinés", big_arms_drawn,
			"%d dessins%s" % [big_draws,
				"" if big_arms_detail.is_empty() else " (%s)" % big_arms_detail])
		_release(full)
	# Les deux boutons verts du classement Google Play (anim 3) et le lecteur
	# `waiter` sont inertes dans la reconstruction : ils doivent être masqués
	# au lieu de rester cliquables sans effet.
	var records := preload("res://scripts/menu/records_geometry.gd")
	var records_screen := _instantiate("records", state)
	var backdrop: SceneView = null
	if records_screen != null:
		var views := records_screen.find_children("*", "SceneView", true, false)
		if not views.is_empty():
			backdrop = views[0] as SceneView
	var hidden_anims := PackedInt32Array()
	var hidden_names := PackedStringArray()
	if backdrop != null:
		hidden_anims = backdrop.get("hidden_animations")
		hidden_names = backdrop.get("hidden_names")
	_check("records : boutons verts et lecteur inertes masqués",
		hidden_anims.has(records.GPLAY_ANIMATION) and hidden_names.has("waiter"),
		"%s / %s" % [hidden_anims, hidden_names])
	if records_screen != null:
		_release(records_screen)
	_end()


func _test_records_history() -> void:
	_start("records : historique économique")
	var state := _audit_history_state()
	var screen := _instantiate("records", state)
	_check("records historique : écran construit", screen != null)
	if screen == null:
		_end()
		return
	var overlay = screen.get("overlay")
	var skin := preload("res://scripts/menu/records_skin.gd")
	var geometry := preload("res://scripts/menu/records_geometry.gd")
	var back_count := {"count": 0}
	overlay.back_requested.connect(func() -> void:
		back_count["count"] = int(back_count["count"]) + 1)
	var button_rect: Rect2 = overlay.call("_rect_for", "history")
	_check("records historique : bouton présent sans chevaucher Retour",
		button_rect.size == Vector2(144, 52)
		and not button_rect.intersects(RecordsOverlay.BACK_RECT)
		and str(overlay.call("_key_at", button_rect.get_center())) == "history")
	var history_label := DataStore.get_text("UI_HISTORY_BUTTON")
	_check("records historique : bouton encadré dessiné avec historique",
		_records_has_text(skin, state, history_label))
	var empty_screen := _instantiate("records", ShipState.create_default())
	var empty_overlay = empty_screen.get("overlay") if empty_screen != null else null
	_check("records historique : bouton masqué sans historique",
		empty_overlay != null
		and not _records_has_text(skin, ShipState.create_default(), history_label)
		and str(empty_overlay.call("_key_at",
			(empty_overlay.call("_rect_for", "history") as Rect2).get_center())).is_empty())
	_release(empty_screen)
	var totals: Dictionary = skin.history_crystal_totals(state)
	var page_zero: Array = skin.history_page_entries(state, 0)
	_check("records historique : résumé des gains et dépenses",
		int(totals.get("gained", 0)) == 55 and int(totals.get("spent", 0)) == 90
		and int(skin.history_page_count(state)) == 2 and page_zero.size() == 7
		and int((page_zero[0] as Dictionary).get("seq", 0)) == 11
		and str((page_zero[0] as Dictionary).get("kind", "")) == "loot",
		"%s / %d" % [str(totals), page_zero.size()])
	_check("records historique : libellés et montants formatés",
		skin.history_entry_text({"kind": "buy", "detail": {"type": 10, "level": 1}})
			== DataStore.get_text("UI_HISTORY_KIND_BUY") % ProgressRules.module_name(10, 1)
		and skin.history_entry_text({"kind": "gather", "detail": {}})
			== DataStore.get_text("UI_HISTORY_KIND_GATHER")
		and skin.history_amount_text({"currency": "crystal", "amount": -5}) == "-5"
		and skin.history_amount_text({"currency": "G", "amount": 2}) == "+2 G"
		and skin.history_balance_text({"currency": "B", "balance": 7})
			== DataStore.get_text("UI_HISTORY_COLOR_BALANCE") % ["B", 7])
	overlay.call("_begin_press", button_rect.get_center())
	overlay.call("_end_press", button_rect.get_center())
	_check("records historique : clic sur le bouton ouvre le panneau",
		bool(overlay.get("_history_open")) and int(overlay.get("_history_page")) == 0
		and int(back_count["count"]) == 0)
	var panel_rect: Rect2 = overlay.call("_rect_for", "history_panel")
	var history_close_rect: Rect2 = overlay.call("_rect_for", "history_close")
	var totals_top := panel_rect.position.y + geometry.HISTORY_TOTALS_OFFSET \
		- HangarAssets.font().get_ascent(geometry.HISTORY_ROW_SIZE)
	_check("records historique : panneau centré et solde sous CLOSE",
		panel_rect.size == Vector2(600, 344)
		and is_equal_approx(panel_rect.get_center().x, 410.0)
		and Rect2(0, 0, 820, 480).encloses(panel_rect)
		and totals_top >= history_close_rect.end.y + 4.0,
		"panneau %s, CLOSE %s, solde haut %.1f" % [panel_rect, history_close_rect, totals_top])
	var prev_rect: Rect2 = overlay.call("_rect_for", "history_prev")
	var next_rect: Rect2 = overlay.call("_rect_for", "history_next")
	_check("records historique : précédent inactif en première page",
		str(overlay.call("_key_at", prev_rect.get_center())).is_empty()
		and str(overlay.call("_key_at", next_rect.get_center())) == "history_next")
	overlay.call("_begin_press", next_rect.get_center())
	overlay.call("_end_press", next_rect.get_center())
	_check("records historique : clic suivant passe à la page 2",
		int(overlay.get("_history_page")) == 1
		and str(overlay.call("_key_at", next_rect.get_center())).is_empty()
		and str(overlay.call("_key_at", prev_rect.get_center())) == "history_prev")
	overlay.call("_begin_press", prev_rect.get_center())
	overlay.call("_end_press", prev_rect.get_center())
	_check("records historique : clic précédent revient en page 1",
		int(overlay.get("_history_page")) == 0)
	# Tactile : toucher Suivant puis fermer.
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = next_rect.get_center()
	touch.pressed = true
	overlay.call("_gui_input", touch)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.position = next_rect.get_center()
	touch_up.pressed = false
	overlay.call("_gui_input", touch_up)
	_check("records historique : tactile suivant passe en page 2",
		int(overlay.get("_history_page")) == 1)
	var close_rect: Rect2 = overlay.call("_rect_for", "history_close")
	overlay.call("_begin_press", close_rect.get_center())
	overlay.call("_end_press", close_rect.get_center())
	_check("records historique : fermeture par le bouton sans quitter records",
		not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0
		and str(overlay.get("_focus_key")) == "history")
	# Clavier : Tab vers Historique, Entrée ouvre, flèches et Entrée tournent.
	overlay.set("_focus_key", "back")
	overlay.set("_focus_visible", false)
	_check("records historique : Tab atteint le bouton Historique",
		overlay.call("_handle_key", _nav_key(KEY_TAB))
		and str(overlay.get("_focus_key")) == "history")
	_check("records historique : Entrée ouvre le panneau",
		overlay.call("_handle_key", _nav_key(KEY_ENTER))
		and bool(overlay.get("_history_open"))
		and str(overlay.get("_focus_key")) == "history_close")
	overlay.call("_handle_key", _nav_key(KEY_RIGHT))
	_check("records historique : flèche droite atteint Suivant",
		str(overlay.get("_focus_key")) == "history_next")
	overlay.call("_handle_key", _nav_key(KEY_ENTER))
	_check("records historique : Entrée sur Suivant change de page",
		int(overlay.get("_history_page")) == 1
		and str(overlay.get("_focus_key")) == "history_prev")
	overlay.call("_handle_key", _nav_key(KEY_PAGEUP))
	_check("records historique : Page précédente revient en page 1",
		int(overlay.get("_history_page")) == 0)
	_check("records historique : Échap ferme le panneau sans quitter",
		overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
		and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Manette : A ouvre, A sur Suivant tourne, B ferme le panneau.
	overlay.set("_focus_key", "history")
	overlay.set("_focus_visible", false)
	_check("records historique : manette A ouvre le panneau",
		overlay.call("_handle_joypad_button", JOY_BUTTON_A)
		and bool(overlay.get("_history_open")))
	overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_RIGHT)
	overlay.call("_handle_joypad_button", JOY_BUTTON_A)
	_check("records historique : manette A sur Suivant tourne la page",
		int(overlay.get("_history_page")) == 1)
	_check("records historique : manette B ferme le panneau",
		overlay.call("_handle_joypad_button", JOY_BUTTON_B)
		and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Retour système : ferme d'abord le panneau, reste sur records.
	overlay.set("_focus_key", "history")
	overlay.call("_handle_key", _nav_key(KEY_ENTER))
	# Le mode rendu désactive handle_back : on repasse en mode jeu le temps
	# de vérifier que le retour système consomme d'abord le panneau.
	screen.set("_render_mode", false)
	var dismissed := bool(screen.call("handle_back"))
	screen.set("_render_mode", true)
	_check("records historique : retour système ferme le panneau d'abord",
		dismissed and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Grand écran : panneau centré, bouton ancré à droite.
	var logical := Vector2(1120.0, 480.0)
	overlay.apply_stage_layout(logical)
	var wide_button: Rect2 = overlay.call("_rect_for", "history")
	var wide_panel: Rect2 = overlay.call("_rect_for", "history_panel")
	_check("records historique 21:9 : bouton à droite et panneau centré",
		is_equal_approx(wide_button.end.x, logical.x - 40.0)
		and is_equal_approx(wide_panel.get_center().x, logical.x * 0.5)
		and Rect2(Vector2.ZERO, logical).encloses(wide_panel))
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	# Rendu du panneau : aucun texte hors cadre ni collision.
	overlay.call("_open_history")
	var canvas = _audit_new("records/historique-test")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	canvas.finalize()
	_check("records historique : panneau dessiné sans erreur de cadre",
		canvas.errors.is_empty() and not canvas.texts.is_empty(),
		_audit_detail(canvas.errors))
	_check("records historique : géométrie du panneau cohérente",
		geometry.history_button_rect() == geometry.history_button_rect(Vector2(820, 480))
		and geometry.history_panel_rect() == geometry.history_panel_rect(Vector2(820, 480)))
	_release(screen)
	_end()


func _records_has_text(skin, state: ShipState, expected: String) -> bool:
	var recorder := DrawRecorder.new()
	skin.draw(recorder, state, "", Vector2(820, 480))
	for entry in recorder.strings:
		if str((entry as Dictionary).get("text", "")) == expected:
			return true
	return false


func _test_legacy_user_data_migration() -> void:
	## Le renommage du projet change `user://` : les fichiers de l'ancien
	## dossier « Galaxy Siege 3 » doivent être copiés sans écraser l'existant.
	_start("migration du dossier utilisateur")
	var legacy_dir := ProjectSettings.globalize_path("user://reborn_migration_legacy_test")
	var target_dir := ProjectSettings.globalize_path("user://reborn_migration_target_test")
	for directory in [legacy_dir, target_dir]:
		_clear_test_directory(directory)
	DirAccess.make_dir_recursive_absolute(legacy_dir)
	DirAccess.make_dir_recursive_absolute(target_dir)
	var ship_text := "{\"saveVersion\":6,\"crystals\":42}\n"
	for file_name in ["galaxy_siege_ship.json", "galaxy_siege_ship.json.bak"]:
		var handle := FileAccess.open(legacy_dir.path_join(file_name), FileAccess.WRITE)
		if handle != null:
			handle.store_string(ship_text if file_name.ends_with(".json") else "ancien backup")
			handle.close()
	var locale_handle := FileAccess.open(target_dir.path_join("galaxy_siege_locale.json"),
		FileAccess.WRITE)
	if locale_handle != null:
		locale_handle.store_string("{\"language\":\"fr\"}\n")
		locale_handle.close()
	var summary: Dictionary = App.migrate_legacy_user_data(legacy_dir, target_dir)
	var ship_copy := target_dir.path_join("galaxy_siege_ship.json")
	var backup_copy := ship_copy + ".bak"
	var copied_ok := int(summary.get("copied", 0)) == 2 \
		and int(summary.get("skipped", 0)) == 0 and int(summary.get("failed", 0)) == 0 \
		and FileAccess.file_exists(ship_copy) \
		and FileAccess.get_file_as_string(ship_copy) == ship_text \
		and FileAccess.file_exists(backup_copy)
	var kept_ok := FileAccess.file_exists(target_dir.path_join("galaxy_siege_locale.json")) \
		and FileAccess.get_file_as_string(target_dir.path_join("galaxy_siege_locale.json")) \
			== "{\"language\":\"fr\"}\n"
	_check("migration : sauvegardes et .bak copiés sans écraser la langue existante",
		copied_ok and kept_ok, str(summary))
	var second: Dictionary = App.migrate_legacy_user_data(legacy_dir, target_dir)
	_check("migration : second lancement sans nouvelle copie",
		int(second.get("copied", 0)) == 0 and int(second.get("skipped", 0)) == 2
		and int(second.get("failed", 0)) == 0, str(second))
	var missing: Dictionary = App.migrate_legacy_user_data("", target_dir)
	_check("migration : dossier hérité absent sans erreur",
		int(missing.get("copied", 0)) == 0 and int(missing.get("failed", 0)) == 0,
		str(missing))
	_clear_test_directory(legacy_dir)
	_clear_test_directory(target_dir)
	_end()


func _clear_test_directory(directory: String) -> void:
	if not DirAccess.dir_exists_absolute(directory):
		return
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir():
			DirAccess.remove_absolute(directory.path_join(entry))
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(directory)


func _test_settings_save_transfer() -> void:
	_start("réglages : export et import de sauvegarde")
	var dir := OS.get_temp_dir().path_join("gs3_settings_transfer_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var save_path := dir.path_join("profile.json")
	var state := ShipState.create_default()
	state.crystals = 456
	state.crystals_g = 9
	var screen := _instantiate("settings", state,
		{"renderMode": false, "savePath": save_path})
	_check("réglages : écran d'échange créé",
		screen != null and screen.get("overlay") != null)
	if screen != null and screen.get("overlay") != null:
		var overlay = screen.get("overlay")
		var export_center: Vector2 = SettingsOverlay.EXPORT_RECT.get_center()
		overlay.call("_begin_press", export_center)
		overlay.call("_end_press", export_center)
		var exported_code := str(screen.get("last_export_code"))
		_check("réglages : Exporter produit un code avec empreinte SHA-256 et un message",
			exported_code.begins_with(ShipState.EXPORT_PREFIX)
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_EXPORT_OK")
			and bool(overlay.get("status_ok")))
		state.crystals = 1
		var imported: Dictionary = screen.call("_apply_import_code", exported_code)
		_check("réglages : import restaure le profil et affiche le succès",
			bool(imported.get("ok", false)) and state.crystals == 456
			and state.crystals_g == 9
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_OK")
			and bool(overlay.get("status_ok")))
		var file_state := ShipState.new(ModuleCatalog.new())
		_check("réglages : import écrit la sauvegarde cible",
			file_state.load_from_file(save_path) and file_state.crystals == 456)
		var refused: Dictionary = screen.call("_apply_import_code", "code-invalide")
		_check("réglages : import invalide affiche l'erreur sans mutation",
			not bool(refused.get("ok", true)) and state.crystals == 456
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_ERR")
			and not bool(overlay.get("status_ok")))
		overlay.call("clear_status")
		_check("réglages : message d'état effaçable",
			str(overlay.get("status_message")).is_empty())
		# Un import valide demande d'abord confirmation : la progression
		# courante reste intacte tant que l'utilisateur n'a pas répondu oui.
		state.crystals = 7
		screen.call("_offer_import_code", exported_code)
		_check("réglages : import valide demande confirmation sans mutation",
			state.crystals == 7 and bool(overlay.get("show_confirm"))
			and str(overlay.get("confirm_mode")) == "import")
		var no_center: Vector2 = SettingsOverlay.CONFIRM_NO_RECT.get_center()
		overlay.call("_begin_press", no_center)
		overlay.call("_end_press", no_center)
		_check("réglages : refus de confirmation laisse la progression",
			state.crystals == 7 and not bool(overlay.get("show_confirm")))
		screen.call("_offer_import_code", exported_code)
		var yes_center: Vector2 = SettingsOverlay.CONFIRM_YES_RECT.get_center()
		overlay.call("_begin_press", yes_center)
		overlay.call("_end_press", yes_center)
		_check("réglages : confirmation applique l'import",
			state.crystals == 456 and state.crystals_g == 9
			and not bool(overlay.get("show_confirm"))
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_OK"))
		var import_clicks := [0]
		var export_clicks := [0]
		overlay.import_requested.connect(func() -> void:
			import_clicks[0] = int(import_clicks[0]) + 1)
		overlay.export_requested.connect(func() -> void:
			export_clicks[0] = int(export_clicks[0]) + 1)
		var import_center: Vector2 = SettingsOverlay.IMPORT_RECT.get_center()
		overlay.call("_begin_press", import_center)
		overlay.call("_end_press", import_center)
		_check("réglages : presse-papiers vide refusé sans mutation",
			state.crystals == 456 and not bool(overlay.get("status_ok"))
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_ERR"))
		overlay.call("_begin_press", export_center)
		overlay.call("_end_press", export_center)
		_check("réglages : boutons tactiles Exporter/Importer actifs",
			int(import_clicks[0]) == 1 and int(export_clicks[0]) == 1)
		_check("réglages : zones tactiles Exporter/Importer distinctes",
			str(overlay.call("_key_at", export_center)) == "export"
			and str(overlay.call("_key_at", import_center)) == "import")
		_release(screen)
	var dir_access := DirAccess.open(dir)
	if dir_access != null:
		for file_name in dir_access.get_files():
			dir_access.remove(file_name)
	DirAccess.remove_absolute(dir)
	_end()


func _test_localization() -> void:
	## Les libellés codés en dur de la boutique, des records, du panneau de
	## victoire et de la Faille vivent dans Data/ui_texts.json. Le test vérifie
	## que l'overlay est aligné sur DataStore, que les marqueurs de format sont
	## identiques dans les trois langues, que chaque clé déclarée est utilisée
	## et que la bascule EN/FR/RU change réellement le texte affiché.
	_start("localisation")
	var previous_language := Localizer.language
	Localizer._apply("default", false)
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://Data/ui_texts.json"))
	var overlay: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		overlay = parsed as Dictionary
	var entries := {"default": {}, "fr": {}, "ru": {}}
	for language in ["default", "fr", "ru"]:
		var value: Variant = overlay.get(language, null)
		if typeof(value) == TYPE_DICTIONARY:
			entries[language] = value as Dictionary
	var keys := DataStore.ui_text_keys()
	var key_set := {}
	for key in keys:
		key_set[str(key)] = true
	var keys_aligned := DataStore.loaded and not keys.is_empty()
	for language in ["default", "fr", "ru"]:
		var language_entries: Dictionary = entries[language]
		if language_entries.size() != key_set.size():
			keys_aligned = false
		for key in language_entries.keys():
			if not key_set.has(str(key)):
				keys_aligned = false
		for key in key_set.keys():
			if not language_entries.has(key):
				keys_aligned = false
	var sizes: Array = []
	for language in ["default", "fr", "ru"]:
		var language_entries: Dictionary = entries[language]
		sizes.append(language_entries.size())
	_check("textes UI : clés alignées sur l'overlay", keys_aligned,
		"%d clés DataStore, overlay %s" % [keys.size(), str(sizes)])
	var complete := true
	var markers_ok := true
	var details: Array = []
	var default_entries: Dictionary = entries["default"]
	for key in key_set.keys():
		var expected_markers := _format_placeholders(str(default_entries.get(key, "")))
		for language in ["default", "fr", "ru"]:
			var language_entries: Dictionary = entries[language]
			var value: Variant = language_entries.get(key, null)
			if typeof(value) != TYPE_STRING or str(value).is_empty():
				complete = false
				details.append("%s:%s vide" % [language, key])
				continue
			if _format_placeholders(str(value)) != expected_markers:
				markers_ok = false
				details.append("%s:%s marqueurs" % [language, key])
	_check("textes UI : traductions complètes et marqueurs alignés",
		complete and markers_ok, ", ".join(details.slice(0, 5)))
	var sources := [
		"res://scripts/autoload/data_store.gd",
		"res://scripts/menu/language_select_screen.gd",
		"res://scripts/menu/main_menu_screen.gd",
		"res://scripts/menu/details_skin.gd",
		"res://scripts/game/game_win_panel_layout.gd",
		"res://scripts/hangar/hangar_overlay.gd",
		"res://scripts/ship/ship_stats.gd",
		"res://scripts/craft/craft_overlay.gd",
		"res://scripts/craft/craft_skin.gd",
		"res://scripts/shop/shop_overlay.gd",
		"res://scripts/shop/shop_skin.gd",
		"res://scripts/menu/records_geometry.gd",
		"res://scripts/menu/records_skin.gd",
		"res://scripts/settings/settings_geometry.gd",
		"res://scripts/settings/settings_overlay.gd",
		"res://scripts/settings/settings_skin.gd",
		"res://scripts/settings/settings_screen.gd",
		"res://scripts/menu/main_menu_geometry.gd",
		"res://scripts/menu/trophy_geometry.gd",
		"res://scripts/game/game_ui.gd",
		"res://scripts/game/game_hud_skin.gd",
		"res://scripts/game/game_win_skin.gd",
		"res://scripts/game/win_panel_model.gd",
		"res://scripts/game/game_screen.gd",
		"res://scripts/game/farm_alerts.gd",
		"res://scripts/game/farm_run.gd",
		"res://scripts/game/game_view.gd",
		"res://scripts/game/level_environment.gd",
		"res://scripts/game/wave_manager.gd",
		"res://scripts/game/farm_boss_attack.gd",
		"res://scripts/farm/farm_screen.gd",
	]
	var regex := RegEx.new()
	regex.compile("\"UI_[A-Z0-9_]+\"")
	var referenced := {}
	for path in sources:
		var source := FileAccess.get_file_as_string(path)
		for result in regex.search_all(source):
			var found := result.get_string()
			referenced[found.substr(1, found.length() - 2)] = true
	var unknown: Array = []
	var unreferenced: Array = []
	for key in referenced.keys():
		if not key_set.has(str(key)):
			unknown.append(str(key))
	for key in key_set.keys():
		if not referenced.has(key):
			unreferenced.append(str(key))
	_check("textes UI : toutes les clés appelées existent",
		unknown.is_empty() and unreferenced.is_empty(),
		"%d clés, inconnues : %s, non référencées : %s" % [
			referenced.size(), str(unknown), str(unreferenced)])
	var default_ok := DataStore.get_text("UI_SHOP_TITLE") == "SHOP" \
		and DataStore.get_text("UI_WIN_PICK") == "Choose an upgrade:" \
		and DataStore.get_text("UI_FARM_EXTRACT") == "EXTRACT" \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "HISTORY" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "CONFIRM AGAIN" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply("fr", false)
	var fr_ok := DataStore.get_text("UI_SHOP_TITLE") == "BOUTIQUE" \
		and DataStore.get_text("UI_WIN_PICK") == "Choisissez une amélioration :" \
		and DataStore.get_text("UI_FARM_EXTRACT") == "EXTRAIRE" \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "HISTORIQUE" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "CONFIRMER À NOUVEAU" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply("ru", false)
	var ru_title := DataStore.get_text("UI_SHOP_TITLE")
	var ru_ok := ru_title != "SHOP" and ru_title != "" \
		and DataStore.get_text("UI_WIN_PICK") != "Choose an upgrade:" \
		and DataStore.get_text("UI_RECORDS_SCORE").contains("%d") \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "ИСТОРИЯ" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "ПОДТВЕРДИТЬ ЕЩЁ РАЗ" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply(previous_language, false)
	_check("localisation : textes par défaut en anglais", default_ok)
	_check("localisation : textes en français", fr_ok)
	_check("localisation : textes en russe", ru_ok)
	var restored_title := DataStore.get_text("UI_SHOP_TITLE")
	var expected_restored := DataStore.get_text("UI_SHOP_TITLE", previous_language) \
		if previous_language != "default" else "SHOP"
	_check("localisation : langue restaurée",
		Localizer.language == previous_language
		and restored_title == expected_restored)
	_end()


const LAYOUT_AUDIT := preload("res://scripts/menu/screen_layout_audit.gd")
const SHOP_SKIN := preload("res://scripts/shop/shop_skin.gd")
const SETTINGS_SKIN := preload("res://scripts/settings/settings_skin.gd")
const MAIN_MENU_SKIN := preload("res://scripts/menu/main_menu_skin.gd")
const MAP_GEOMETRY := preload("res://scripts/progression/map_geometry.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")
const SHOP_HUD_LAYOUT := preload("res://scripts/shop/shop_hud_layout.gd")
const GAME_HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
const FARM_BOSS_ATTACK := preload("res://scripts/game/farm_boss_attack.gd")
const AUDIT_SCREEN_RECT := Rect2(0.0, 0.0, 820.0, 480.0)
const AUDIT_SCREENS := ["boutique", "records", "menu", "trophees", "victoire", "hud",
	"faille_hud", "faille_boss", "faille_fin", "portail", "pause", "langue",
	"atelier", "details", "hangar", "reglages"]


func _test_localized_screen_layout() -> void:
	## Chaque écran localisé est dessiné par son vrai `_draw()` dans les trois
	## langues, sur un cadre d'audit strict : toute largeur non bornée, tout
	## texte hors cadre, toute troncature et toute collision entre glyphes fait
	## échouer le contrôle. FR et RU doivent aussi différer réellement du
	## `default`, pour prouver que la locale active alimente l'écran.
	_start("mise en page multilingue")
	var previous_language := Localizer.language
	var per_language := {}
	var missing_by_language := {}
	for language in ["default", "fr", "ru"]:
		Localizer._apply(language, false)
		var result := _audit_localized_screens()
		per_language[language] = result
		missing_by_language[language] = _audit_missing_keys(result)
		for screen_name in AUDIT_SCREENS:
			var entry: Dictionary = result.get(screen_name,
				{"errors": ["scénario absent"], "texts": []})
			var screen_errors: Array = entry.get("errors", [])
			var screen_texts: Array = entry.get("texts", [])
			var count := screen_texts.size()
			var ok := screen_errors.is_empty() and count > 0
			var detail := ""
			if not screen_errors.is_empty():
				detail = "%d erreur(s) : %s" % [
					screen_errors.size(), _audit_detail(screen_errors)]
			elif count <= 0:
				detail = "aucun texte dessiné"
			_check("%s [%s] : textes bornés, dans le cadre, sans collision (%d textes)"
				% [screen_name, language, count], ok, detail)
	for language in ["fr", "ru"]:
		var identical: Array = []
		for screen_name in AUDIT_SCREENS:
			var base_entry: Dictionary = per_language["default"].get(screen_name, {})
			var lang_entry: Dictionary = per_language[language].get(screen_name, {})
			var base_sig := ""
			for item in base_entry.get("texts", []):
				base_sig += str(item) + "\n"
			var lang_sig := ""
			for item in lang_entry.get("texts", []):
				lang_sig += str(item) + "\n"
			if lang_sig == base_sig or lang_sig.is_empty():
				identical.append(screen_name)
		_check("textes réels %s : chaque écran diffère de l'anglais" % language,
			identical.is_empty(), "identiques : %s" % str(identical))
	var ui_key_count := DataStore.ui_text_keys().size()
	for language in ["default", "fr", "ru"]:
		var missing: Array = missing_by_language[language]
		_check("libellés UI [%s] : les %d clés sont couvertes et auditées"
			% [language, ui_key_count], missing.is_empty(),
			"absentes : %s" % str(missing))
	Localizer._apply(previous_language, false)
	_end()


func _localization_pattern(value: String) -> String:
	var out := "(?s)"
	var index := 0
	var length := value.length()
	while index < length:
		var ch := value[index]
		if ch == "%":
			if index + 1 < length and value[index + 1] == "%":
				out += "%"
				index += 2
				continue
			var probe := index + 1
			while probe < length and ((value[probe] >= "0" and value[probe] <= "9") or value[probe] == "."):
				probe += 1
			if probe < length and (value[probe] == "d" or value[probe] == "s" or value[probe] == "f"):
				out += ".+"
				index = probe + 1
				continue
		if (String.chr(92) + "^$.|?*+()[]{}").contains(ch):
			out += String.chr(92) + ch
		else:
			out += ch
		index += 1
	return out


func _is_word_char(ch: String) -> bool:
	if ch.is_empty():
		return false
	var code := ch.unicode_at(0)
	if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
		return true
	if code >= 0xC0 and code <= 0x24F and code != 0xD7 and code != 0xF7:
		return true
	return code >= 0x400 and code <= 0x4FF


func _text_boundaries_ok(item: String, start: int, end: int) -> bool:
	if start < 0 or end <= start or end > item.length():
		return false
	if start > 0 and _is_word_char(item[start - 1]) and _is_word_char(item[start]):
		return false
	if end < item.length() and _is_word_char(item[end - 1]) and _is_word_char(item[end]):
		return false
	return true


func _contains_bounded_text(item: String, value: String) -> bool:
	if value.is_empty():
		return true
	var start := item.find(value)
	while start >= 0:
		if _text_boundaries_ok(item, start, start + value.length()):
			return true
		start = item.find(value, start + 1)
	return false


func _regex_match_bounded(item: String, regex: RegEx) -> bool:
	var offset := 0
	while offset <= item.length():
		var match := regex.search(item, offset)
		if match == null:
			return false
		var start := match.get_start()
		var end := match.get_end()
		if _text_boundaries_ok(item, start, end):
			return true
		offset = maxi(start + 1, offset + 1)
	return false


func _audit_missing_keys(result: Dictionary) -> Array:
	var unique := {}
	for screen_name in AUDIT_SCREENS:
		var entry: Dictionary = result.get(screen_name, {})
		for item in entry.get("texts", []):
			unique[str(item)] = true
	var missing: Array = []
	for key_value in DataStore.ui_text_keys():
		var key := str(key_value)
		var value := DataStore.get_text(key, "default")
		if value.is_empty():
			continue
		var found := false
		if not value.contains("%"):
			for item in unique.keys():
				if _contains_bounded_text(str(item), value):
					found = true
					break
		else:
			var regex := RegEx.new()
			regex.compile(_localization_pattern(value))
			for item in unique.keys():
				if _regex_match_bounded(str(item), regex):
					found = true
					break
		if not found:
			missing.append(key)
	return missing


func _audit_detail(errors: Array) -> String:
	var parts: Array = []
	for index in range(mini(errors.size(), 6)):
		parts.append(str(errors[index]))
	if errors.size() > 6:
		parts.append("… (+%d)" % (errors.size() - 6))
	return " | ".join(parts)


func _audit_new(label: String, clip_rect: Rect2 = AUDIT_SCREEN_RECT,
		check_bounds: bool = true):
	var canvas = LAYOUT_AUDIT.new(label)
	canvas.clip_rect = clip_rect
	canvas.check_bounds = check_bounds
	return canvas


func _audit_record(result: Dictionary, screen_name: String, canvas) -> void:
	var entry: Dictionary = result.get(screen_name, {"errors": [], "texts": []})
	canvas.finalize()
	for error in canvas.errors:
		entry["errors"].append(str(error))
	for text in canvas.texts:
		entry["texts"].append(str(text))
	result[screen_name] = entry


func _audit_fail(result: Dictionary, screen_name: String, message: String) -> void:
	var entry: Dictionary = result.get(screen_name, {"errors": [], "texts": []})
	entry["errors"].append(message)
	result[screen_name] = entry


func _audit_history_state() -> ShipState:
	## État d'audit des records avec un historique couvrant les neuf types
	## d'opérations et les quatre devises (deux pages de sept entrées).
	var state := _audit_state()
	state.crystals = 55
	state.crystals_r = 4
	state.crystals_g = 1
	state.crystals_b = 3
	state.economy_seq = 11
	state.economy_history = [
		{"seq": 1, "kind": "buy", "currency": "crystal", "amount": -10,
			"balance": 80, "detail": {"type": 10, "level": 1}},
		{"seq": 2, "kind": "sell", "currency": "crystal", "amount": 4,
			"balance": 84, "detail": {"type": 10, "level": 1}},
		{"seq": 3, "kind": "upgrade", "currency": "crystal", "amount": -80,
			"balance": 4, "detail": {"level": 2}},
		{"seq": 4, "kind": "craft", "currency": "R", "amount": -1,
			"balance": 2, "detail": {"level": 2}},
		{"seq": 5, "kind": "craft", "currency": "G", "amount": -2,
			"balance": 1, "detail": {"level": 2}},
		{"seq": 6, "kind": "craft", "currency": "B", "amount": -1,
			"balance": 3, "detail": {"level": 2}},
		{"seq": 7, "kind": "reward", "currency": "crystal", "amount": 25,
			"balance": 29, "detail": {"level": 3}},
		{"seq": 8, "kind": "farm", "currency": "crystal", "amount": 14,
			"balance": 43, "detail": {"wave": 4}},
		{"seq": 9, "kind": "daily", "currency": "crystal", "amount": 10,
			"balance": 53, "detail": {"wave": 2}},
		{"seq": 10, "kind": "gather", "currency": "R", "amount": 2,
			"balance": 4, "detail": {}},
		{"seq": 11, "kind": "loot", "currency": "crystal", "amount": 2,
			"balance": 55, "detail": {}},
	]
	return state


func _audit_state() -> ShipState:
	var state := ShipState.create_default()
	state.crystals = 1234
	state.score = 123456
	state.max_completed_level = 12
	state.tries = 345
	state.ship_level = 12
	state.farm_runs = 12
	state.farm_best_wave = 34
	state.farm_best_combo = 9
	state.farm_total_crystals = 56789
	return state


func _audit_localized_screens() -> Dictionary:
	var result := {}
	_audit_shop(result)
	_audit_records(result)
	_audit_menu(result)
	_audit_trophies(result)
	_audit_hud(result)
	_audit_victory(result)
	_audit_faille_hud(result)
	_audit_faille_boss(result)
	_audit_faille_end(result)
	_audit_farm_portal(result)
	_audit_pause(result)
	_audit_language_select(result)
	_audit_craft_overlay(result)
	_audit_details_error(result)
	_audit_hangar(result)
	_audit_settings(result)
	return result


func _audit_language_select(result: Dictionary) -> void:
	var state := ShipState.create_default()
	var screen := _instantiate("language_select", state)
	if screen == null:
		_audit_fail(result, "langue", "scène de langue absente")
		return
	var canvas = _audit_new("langue")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	screen.set("draw_target", null)
	_audit_record(result, "langue", canvas)
	_release(screen)


func _audit_craft_overlay(result: Dictionary) -> void:
	var state := _audit_state()
	state.engineers = 4
	state.crystals_r = 2
	state.crystals_g = 2
	state.crystals_b = 2
	var overlay = CraftOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	overlay.set_state(state)
	overlay.add("R")
	overlay.add("G")
	overlay.add("B")
	var skin := preload("res://scripts/craft/craft_skin.gd")
	var craft_geom := preload("res://scripts/craft/craft_geometry.gd")
	var shadow_alphas: Array = [0.95, craft_geom.COUNTER_ALPHA_ALERT,
		craft_geom.COUNTER_ALPHA_IDLE]
	var canvas = _audit_new("atelier/description")
	_audit_ignore_craft_shadows(canvas, craft_geom, shadow_alphas)
	skin.draw(canvas, state, overlay.preview_module(),
		overlay.call("_remaining_values"), overlay.call("_allocated_values"),
		overlay.total(), 0.0, overlay.call("_error_text"),
		overlay.get("_fly_texts"), "", Vector2.ZERO, Vector2.ZERO, Rect2())
	_audit_record(result, "atelier", canvas)
	var craft_result: Dictionary = overlay.craft()
	var success = _audit_new("atelier/succes")
	_audit_ignore_craft_shadows(success, craft_geom, shadow_alphas)
	skin.draw(success, overlay.state, overlay.preview_module(),
		overlay.call("_remaining_values"), overlay.call("_allocated_values"),
		overlay.total(), 0.0, overlay.call("_error_text"),
		overlay.get("_fly_texts"), "", Vector2.ZERO, Vector2.ZERO, Rect2())
	_audit_record(result, "atelier", success)
	if not bool(craft_result.get("ok", false)):
		_audit_fail(result, "atelier", "fabrication d'audit refusée")
	overlay.get("_fly_texts").clear()
	overlay.call("_activate", "shop:G")
	var unavailable = _audit_new("atelier/boutique")
	_audit_ignore_craft_shadows(unavailable, craft_geom, shadow_alphas)
	skin.draw(unavailable, overlay.state, overlay.preview_module(),
		overlay.call("_remaining_values"), overlay.call("_allocated_values"),
		overlay.total(), 0.0, overlay.call("_error_text"),
		overlay.get("_fly_texts"), "", Vector2.ZERO, Vector2.ZERO, Rect2())
	_audit_record(result, "atelier", unavailable)
	overlay.free()
	# Confirmation avant fabrication et comparaison avec un module fabriqué
	# possédé : dessinées par le vrai skin dans la langue courante.
	var confirm_state := _audit_state()
	confirm_state.engineers = 8
	confirm_state.crystals_r = 2
	confirm_state.crystals_g = 2
	confirm_state.crystals_b = 2
	confirm_state.craft_module(2, 2, 2)
	confirm_state.engineers = 4
	confirm_state.crystals_r = 2
	confirm_state.crystals_g = 2
	confirm_state.crystals_b = 2
	var confirm_overlay = CraftOverlay.new()
	confirm_overlay.size = Vector2(App.STAGE_SIZE)
	confirm_overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	confirm_overlay.set_state(confirm_state)
	confirm_overlay.add("R")
	confirm_overlay.add("G")
	confirm_overlay.add("B")
	confirm_overlay.call("_request_craft")
	var dialog = _audit_new("atelier/confirmation")
	_audit_ignore_craft_shadows(dialog, craft_geom, shadow_alphas)
	skin.draw(dialog, confirm_state, confirm_overlay.preview_module(),
		confirm_overlay.call("_remaining_values"), confirm_overlay.call("_allocated_values"),
		confirm_overlay.total(), 0.0, confirm_overlay.call("_error_text"),
		confirm_overlay.get("_fly_texts"), "",
		confirm_overlay.get("layout_offset"), confirm_overlay.get("right_offset"),
		Rect2(), "", Rect2(), false, confirm_overlay.preview_comparison(),
		confirm_overlay.confirm_open(), "yes", "",
		confirm_overlay.confirm_title_text(), confirm_overlay.confirm_text_value(),
		confirm_overlay.get("_craft_fx_timer"), confirm_overlay.get("stage_size"))
	_audit_record(result, "atelier", dialog)
	var craft_fx = _audit_new("atelier/eclats")
	_audit_ignore_craft_shadows(craft_fx, craft_geom, shadow_alphas)
	skin.draw(craft_fx, confirm_state, confirm_overlay.preview_module(),
		confirm_overlay.call("_remaining_values"), confirm_overlay.call("_allocated_values"),
		confirm_overlay.total(), 0.0, confirm_overlay.call("_error_text"),
		confirm_overlay.get("_fly_texts"), "",
		confirm_overlay.get("layout_offset"), confirm_overlay.get("right_offset"),
		Rect2(), "", Rect2(), false, {}, false, "", "", "", "", 0.3,
		confirm_overlay.get("stage_size"))
	_audit_record(result, "atelier", craft_fx)
	confirm_overlay.free()


func _audit_ignore_craft_shadows(canvas, craft_geom, alphas: Array) -> void:
	for alpha in alphas:
		canvas.ignore_color(Color(craft_geom.COUNTER_SHADOW.r, craft_geom.COUNTER_SHADOW.g,
			craft_geom.COUNTER_SHADOW.b, craft_geom.COUNTER_SHADOW.a * float(alpha)))
	canvas.ignore_color(craft_geom.FLY_SHADOW)


func _audit_details_error(result: Dictionary) -> void:
	var skin := preload("res://scripts/menu/details_skin.gd")
	var canvas = _audit_new("details")
	skin.draw(canvas, {
		"ok": false,
		"error": "base d'ennemis indisponible",
		"name": "Kepler",
		"danger": 2,
		"video": "vid_01",
		"pilots": 0,
		"engineers": 0,
	}, "", DETAILS_GEOMETRY.back_rect(), DETAILS_GEOMETRY.icon_rect())
	_audit_record(result, "details", canvas)
	# Aperçu éditeur du panneau de victoire (mêmes textes que le jeu).
	var preview_script := preload("res://scripts/game/game_win_panel_layout.gd")
	var preview = preview_script.new()
	preview.size = Vector2(App.STAGE_SIZE)
	var win_canvas = _audit_new("victoire_editeur")
	preview.draw_target = win_canvas
	preview.call("_draw")
	preview.draw_target = null
	preview.free()
	_audit_record(result, "victoire", win_canvas)


func _audit_settings(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("settings", state)
	if screen == null:
		_audit_fail(result, "reglages", "scène réglages absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "reglages", "overlay réglages absent")
		_release(screen)
		return
	var layout: Dictionary = overlay.call("_layout_dict")
	var canvas = _audit_new("reglages")
	SETTINGS_SKIN.draw(canvas, "", "", 0.0, false, Localizer.label(), layout)
	_audit_record(result, "reglages", canvas)
	for entry in [["UI_SETTINGS_EXPORT_OK", true], ["UI_SETTINGS_IMPORT_OK", true],
			["UI_SETTINGS_IMPORT_ERR", false]]:
		var status_canvas = _audit_new("reglages/etat")
		SETTINGS_SKIN.draw(status_canvas, "", "", 0.0, false, Localizer.label(),
			layout, DataStore.get_text(str(entry[0]), "default"), bool(entry[1]))
		_audit_record(result, "reglages", status_canvas)
	var confirm_canvas = _audit_new("reglages/import-confirmation")
	SETTINGS_SKIN.draw(confirm_canvas, "", "", 0.0, true, Localizer.label(),
		layout, "", true, true)
	_audit_record(result, "reglages", confirm_canvas)
	_release(screen)


func _audit_hangar(result: Dictionary) -> void:
	## HUD du hangar : dessine les textes par les vrais peintres (`_hud_text`,
	## `_draw_panel`) dans le canevas strict, dans les trois langues. Chaque
	## catégorie a son canevas pour isoler les collisions utiles.
	var overlay = HangarOverlay.new()
	overlay.size = Vector2(App.STAGE_SIZE)
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var state := _audit_state()
	state.engineers = 4
	state.crystals = 100
	state.containers.append(0)
	overlay.set_state(state, "")
	var canvas = _audit_new("hangar/hud")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_top_bar")
	overlay.call("_draw_controls")
	overlay.call("_draw_containers")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Résumé du vaisseau sans sélection : DPS, puissance, résistance, bouclier,
	# vitesse et autonomie doivent tenir dans la fiche dans les trois langues.
	overlay.set_state(state, "")
	canvas = _audit_new("hangar/resume")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_description")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Bouton et pastille au niveau maximal.
	var max_state := _audit_state()
	max_state.engineers = 4
	max_state.ship_level = ShipState.MAX_SHIP_LEVEL
	overlay.set_state(max_state, "")
	canvas = _audit_new("hangar/max")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_top_bar")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Stock vide et stock rempli.
	var empty_overlay = HangarOverlay.new()
	empty_overlay.size = Vector2(App.STAGE_SIZE)
	empty_overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	empty_overlay.set_state(ShipState.new(ModuleCatalog.new()), "")
	canvas = _audit_new("hangar/stock-vide")
	empty_overlay.call("_draw_stock_panel", canvas)
	_audit_record(result, "hangar", canvas)
	empty_overlay.free()
	canvas = _audit_new("hangar/stock")
	overlay.call("_draw_stock_panel", canvas)
	_audit_record(result, "hangar", canvas)
	# Sans état : consigne de retrait et vente de base.
	overlay.set_state(null, "")
	canvas = _audit_new("hangar/sans-etat")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_description")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	# Fiches des modules : stats, badges, revente et blocage.
	var select_state := _audit_state()
	select_state.engineers = 4
	select_state.crystals = 100
	for value in select_state.get_store_modules():
		if (value as ShipModule).type_id == 10:
			select_state.place_from_store((value as ShipModule).id, Vector2i(3, 2))
			break
	var crafted := select_state.add_module(50, 2, "store", Vector2i(-1, -1), 0,
		{"R": 1, "G": 1, "B": 1})
	var special := select_state.add_module(55, 2, "store")
	var candidates: Array = []
	for value in select_state.get_ship_modules():
		candidates.append(value)
	for value in select_state.get_store_modules():
		candidates.append(value)
	if crafted != null:
		candidates.append(crafted)
	if special != null:
		candidates.append(special)
	var seen_types := {}
	for value in candidates:
		var module := value as ShipModule
		if module == null or seen_types.has(module.type_id):
			continue
		seen_types[module.type_id] = true
		overlay.set_state(select_state, module.id)
		canvas = _audit_new("hangar/module")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description")
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
	# Module du stock sélectionné : la ligne d'aide affiche l'écart réel de
	# statistiques avant installation (borné à la largeur de la fiche).
	for value in select_state.get_store_modules():
		var stock_module := value as ShipModule
		if stock_module == null or stock_module.type_id in [50, 55]:
			continue
		overlay.set_state(select_state, stock_module.id)
		canvas = _audit_new("hangar/apercu-installation")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description")
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
		break
	# Revente autorisée et glissement vers VENDRE.
	var sellable: ShipModule = null
	for value in select_state.get_ship_modules():
		var module := value as ShipModule
		if module != null and bool(select_state.sell_preview(module.id).get("ok", false)):
			sellable = module
			break
	if sellable != null:
		overlay.set_state(select_state, sellable.id)
		overlay.set("drag_id", sellable.id)
		overlay.set("drag_position", HangarOverlay.SELL_RECT.get_center())
		canvas = _audit_new("hangar/revente")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_sell_target", sellable, select_state.sell_preview(sellable.id))
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
		overlay.set_state(select_state, "")
	# Statuts, aides et erreurs : chaque message passe par la vraie ligne basse.
	var status_cases: Array = [
		"UI_HANGAR_INSTALLED", "UI_HANGAR_MOVED", "UI_HANGAR_MOVED_TO_STORE",
		"UI_HANGAR_SWAPPED", "UI_HANGAR_REMOVED", "UI_HANGAR_SELL_IMPOSSIBLE",
		"UI_HANGAR_REMOVE_IMPOSSIBLE", "UI_HANGAR_PLACEMENT_IMPOSSIBLE",
		"UI_HANGAR_OPEN_IMPOSSIBLE", "UI_HANGAR_UPGRADE_IMPOSSIBLE",
		"UI_HANGAR_CONTAINER_EMPTY", "UI_HANGAR_PORT_FULL",
		"UI_HANGAR_NO_UPGRADE", "UI_HANGAR_ERR_NOT_FOUND",
		"UI_HANGAR_ERR_ALREADY_ON_SHIP", "UI_HANGAR_ALREADY_IN_STOCK",
		"UI_HANGAR_ERR_SAME", "UI_HANGAR_ERR_BOTH_IN_STORE",
		"UI_HANGAR_ERR_INVALID_SLOT", "UI_HANGAR_ERR_INVALID_SHIP",
		"UI_HANGAR_ERR_ROTATION", "UI_HANGAR_ERR_ORIENTATION",
		"UI_HANGAR_ERR_FOOTPRINT", "UI_HANGAR_ERR_OUTSIDE",
		"UI_HANGAR_ERR_OCCUPIED", "UI_HANGAR_ERR_EMPTY_ID",
		"UI_HANGAR_ERR_NOT_ON_GRID", "UI_HANGAR_ERR_MODULE_IMPOSSIBLE",
		"UI_HANGAR_ERR_UPGRADE_MAX",
	]
	for key in status_cases:
		_audit_hangar_status(result, overlay, key,
			DataStore.get_text(key, "default"))
	var formatted_cases: Array = [
		["UI_HANGAR_SOLD", [12]],
		["UI_HANGAR_LAB_UNLOCKED", [4]],
		["UI_HANGAR_UPGRADE_DONE", [2, 80]],
		["UI_HANGAR_CONTAINER_MODULE", [12, 2]],
		["UI_HANGAR_CONTAINER_PORT", [24]],
		["UI_HANGAR_CONTAINER_ENGINEER", [5]],
		["UI_HANGAR_CONTAINER_OPENED", ["module"]],
		["UI_HANGAR_ERR_LOCKED", [24]],
		["UI_HANGAR_ERR_UPGRADE_CRYSTALS", [80]],
		["UI_HANGAR_UPGRADE_HINT", [1, 80]],
		["UI_HANGAR_UPGRADE_NO_CRYSTALS", [80]],
		["UI_HANGAR_LEVEL_RULE_HINT", [1, 80]],
		["UI_HANGAR_UPGRADE_MAX_HINT", [10]],
		["UI_HANGAR_LEVEL_MAX_HINT", [10]],
		["UI_HANGAR_UPGRADE_CTA_HINT", [80]],
		["UI_HANGAR_HINT_DRAG_SELL", [12]],
	]
	# Conseils de construction : les cinq messages passent par la vraie ligne basse.
	for advice_key in ["UI_ADVICE_NO_WEAPON", "UI_ADVICE_LOW_DPS", "UI_ADVICE_NO_SHIELD",
			"UI_ADVICE_LOW_FUEL", "UI_ADVICE_SYNERGY"]:
		_audit_hangar_status(result, overlay, advice_key,
			DataStore.get_text(advice_key, "default"))
	for entry in formatted_cases:
		var item: Array = entry
		_audit_hangar_status(result, overlay, str(item[0]),
			DataStore.get_text(str(item[0]), "default") % item[1])
	# Synergies de placement : les trois couples nom + description passent par
	# la vraie ligne basse, avec le format localisé à deux marqueurs.
	var synergy_keys: Array = [
		["UI_SYNERGY_FOCUSED_FIRE", "UI_SYNERGY_FOCUSED_FIRE_DESC"],
		["UI_SYNERGY_REACTOR_LINK", "UI_SYNERGY_REACTOR_LINK_DESC"],
		["UI_SYNERGY_SHIELD_NET", "UI_SYNERGY_SHIELD_NET_DESC"],
	]
	for pair in synergy_keys:
		var names: Array = pair
		var name_text := DataStore.get_text(str(names[0]), "default")
		var desc_text := DataStore.get_text(str(names[1]), "default")
		_audit_hangar_status(result, overlay, str(names[0]),
			DataStore.get_text("UI_HANGAR_SYNERGY_STATUS", "default") % [name_text, desc_text])
	# Configuration réelle avec synergies : le résumé et la fiche doivent tenir.
	var synergy_state := _audit_state()
	var extra_fuel := synergy_state.add_module(5, 1, "store")
	var rifle_a := synergy_state.add_module(10, 1, "store")
	var rifle_b := synergy_state.add_module(10, 1, "store")
	var shield_a := synergy_state.add_module(20, 1, "store")
	var shield_b := synergy_state.add_module(20, 1, "store")
	if extra_fuel != null:
		synergy_state.place_from_store(extra_fuel.id, Vector2i(2, 3), 0)
	if rifle_a != null:
		synergy_state.place_from_store(rifle_a.id, Vector2i(3, 3), 0)
	if rifle_b != null:
		synergy_state.place_from_store(rifle_b.id, Vector2i(3, 2), 0)
	if shield_a != null:
		synergy_state.place_from_store(shield_a.id, Vector2i(5, 2), 0)
	if shield_b != null:
		synergy_state.place_from_store(shield_b.id, Vector2i(5, 3), 0)
	overlay.set_state(synergy_state, "")
	canvas = _audit_new("hangar/synergies")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_ship_summary", canvas)
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	if rifle_a != null:
		overlay.set_state(synergy_state, rifle_a.id)
		canvas = _audit_new("hangar/synergie-module")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description")
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
	# Emplacement interdit pendant un glissement réel vers une case verrouillée.
	var forbidden_module: ShipModule = null
	for value in synergy_state.get_store_modules():
		forbidden_module = value as ShipModule
		if forbidden_module != null:
			break
	if forbidden_module != null:
		overlay.set_state(synergy_state, "")
		overlay.set("drag_id", forbidden_module.id)
		overlay.set("drag_position", overlay.call("cell_center", Vector2i(0, 0)))
		canvas = _audit_new("hangar/apercu-interdit")
		overlay.set("draw_target", canvas)
		overlay.call("_draw_description_hint", forbidden_module)
		overlay.set("draw_target", null)
		_audit_record(result, "hangar", canvas)
		overlay.set("drag_id", "")
	# Configurations : trois emplacements, comparaison A/B et statuts réels.
	overlay.set_state(_audit_state(), "")
	overlay.call("_toggle_configs")
	canvas = _audit_new("hangar/configs-vides")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_config_save", 0)
	var config_state: ShipState = overlay.get("state")
	var config_rifle: ShipModule = null
	for value in config_state.get_store_modules():
		var stored := value as ShipModule
		if stored != null and stored.type_id == 10:
			config_rifle = stored
			break
	if config_rifle != null:
		config_state.place_from_store(config_rifle.id, Vector2i(3, 2))
	overlay.call("_config_save", 1)
	canvas = _audit_new("hangar/configs-remplies")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_config_load", 0)
	canvas = _audit_new("hangar/configs-chargees")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_config_load", 2)
	canvas = _audit_new("hangar/configs-vide-erreur")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	var missing_modules: Array = (config_state.ship_configs[1] as Dictionary).get("modules", [])
	if not missing_modules.is_empty():
		(missing_modules[0] as Dictionary)["id"] = "module-disparu"
	overlay.call("_config_load", 1)
	canvas = _audit_new("hangar/configs-module-manquant")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	var invalid_config: Dictionary = (config_state.ship_configs[0] as Dictionary).duplicate(true)
	var invalid_modules: Array = invalid_config.get("modules", [])
	if not invalid_modules.is_empty():
		(invalid_modules[0] as Dictionary)["cell"] = [0, 0]
	config_state.ship_configs[2] = invalid_config
	overlay.call("_config_load", 2)
	canvas = _audit_new("hangar/configs-invalide")
	overlay.set("draw_target", canvas)
	overlay.call("_draw_configs_panel")
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)
	overlay.call("_close_configs")
	overlay.free()


func _audit_hangar_status(result: Dictionary, overlay, key: String,
		text: String) -> void:
	overlay.set("_status_message", text)
	overlay.set("_status_error", true)
	var canvas = _audit_new("hangar/%s" % key)
	overlay.set("draw_target", canvas)
	overlay.call("_draw_description_hint", null)
	overlay.set("draw_target", null)
	_audit_record(result, "hangar", canvas)


func _audit_shop(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("shop", state)
	if screen == null:
		_audit_fail(result, "boutique", "scène boutique absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "boutique", "overlay boutique absent")
		_release(screen)
		return
	var canvas = _audit_new("boutique")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "boutique", canvas)

	var view = _audit_new("boutique/cartes", ShopOverlay.SHOP_VIEW_RECT, false)
	overlay.call("_paint_shop", view)
	_audit_record(result, "boutique", view)

	var items: Array = overlay.get("items")
	for index in range(items.size()):
		if bool((items[index] as Dictionary).get("premium", false)):
			overlay.set("selected_index", index)
			canvas = _audit_new("boutique/premium")
			overlay.set("draw_target", canvas)
			overlay.call("_draw")
			overlay.set("draw_target", null)
			_audit_record(result, "boutique", canvas)
			break

	var inventory: Array = overlay.call("_inventory_modules")
	if not inventory.is_empty():
		overlay.set("selected_index", -1)
		overlay.set("_inventory_selected_id", (inventory[0] as ShipModule).id)
		canvas = _audit_new("boutique/inventaire")
		overlay.set("draw_target", canvas)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "boutique", canvas)
		overlay.set("_inventory_selected_id", "")

	for index in range(items.size()):
		overlay.set("selected_index", index)
		overlay.set("_inventory_selected_id", "")
		canvas = _audit_new("boutique/description")
		overlay.call("_draw_description", canvas)
		_audit_record(result, "boutique", canvas)
		canvas = _audit_new("boutique/carte")
		SHOP_SKIN.paint_card(canvas, items[index],
			Rect2(ShopOverlay.SHOP_VIEW_RECT.position + Vector2(2, 2),
			ShopOverlay.CARD_SIZE), false, false, ShopOverlay.SHOP_VIEW_RECT,
			ShopOverlay.CARD_SIZE, Vector2.ZERO, 1.0,
			Callable(overlay, "_draw_module_art_on"))
		_audit_record(result, "boutique", canvas)
	for module_value in inventory:
		var module := module_value as ShipModule
		overlay.set("selected_index", -1)
		overlay.set("_inventory_selected_id", module.id)
		canvas = _audit_new("boutique/module")
		overlay.call("_draw_inventory", canvas)
		overlay.call("_draw_description", canvas)
		overlay.call("_draw_trash", canvas)
		_audit_record(result, "boutique", canvas)
	overlay.set("selected_index", -1)
	overlay.set("_inventory_selected_id", "")
	canvas = _audit_new("boutique/description-vide")
	overlay.call("_draw_description", canvas)
	_audit_record(result, "boutique", canvas)
	for group in ["WEAPONS", "SERVICES", "PREMIUM"]:
		canvas = _audit_new("boutique/groupe")
		SHOP_SKIN.paint_group_header(canvas, group, 8.0, ShopOverlay.SHOP_VIEW_RECT,
			SHOP_GEOMETRY.COLUMNS)
		_audit_record(result, "boutique", canvas)
	if not items.is_empty():
		overlay.set("selected_index", 0)
		overlay.set("_drag_active", true)
		overlay.set("drag_index", 0)
		overlay.set("mouse_position", Vector2(520, 220))
		canvas = _audit_new("boutique/glisser-ecran")
		overlay.set("draw_target", canvas)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "boutique", canvas)
		overlay.set("_drag_active", false)
		overlay.set("drag_index", -1)
	state.crystals = 0
	overlay.call("set_state", state)
	canvas = _audit_new("boutique/sans-cristaux")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "boutique", canvas)
	state.crystals = 1234
	overlay.call("set_state", state)

	var toast_cases: Array = [
		[DataStore.get_text("UI_SHOP_BUY_IMPOSSIBLE", "default"), true],
		[DataStore.get_text("UI_SHOP_SELL_IMPOSSIBLE", "default"), true],
		[DataStore.get_text("UI_SHOP_PREMIUM_NO_IAP", "default"), true],
		[DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS", "default") % 9999, true],
		[DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS_SHORT", "default"), true],
		[DataStore.get_text("UI_SHOP_SOLD", "default") % 9999, false],
		[DataStore.get_text("UI_SHOP_DROP_IN_INVENTORY", "default"), true],
		[DataStore.get_text("UI_SHOP_DROP_IN_SELL", "default"), true],
	]
	if not items.is_empty():
		toast_cases.append([DataStore.get_text("UI_SHOP_BOUGHT", "default")
			% str((items[0] as Dictionary).get("shortName", "")), false])
	for toast_case in toast_cases:
		overlay.set("status", str(toast_case[0]))
		overlay.set("status_error", bool(toast_case[1]))
		overlay.set("_status_timer", 1.0)
		canvas = _audit_new("boutique/toast")
		overlay.call("_paint_toast", canvas)
		_audit_record(result, "boutique", canvas)
	overlay.set("status", "")
	overlay.set("status_error", false)
	overlay.set("_status_timer", 0.0)

	if not items.is_empty():
		overlay.set("_drag_active", true)
		overlay.set("drag_index", 0)
		overlay.set("mouse_position", Vector2(520, 220))
		canvas = _audit_new("boutique/glisser")
		overlay.call("_paint_drag", canvas)
		_audit_record(result, "boutique", canvas)
		overlay.set("_drag_active", false)
		overlay.set("drag_index", -1)
	if not inventory.is_empty():
		overlay.set("_inventory_drag_id", (inventory[0] as ShipModule).id)
		overlay.set("mouse_position", Vector2(520, 220))
		canvas = _audit_new("boutique/glisser-inventaire")
		overlay.call("_paint_drag", canvas)
		_audit_record(result, "boutique", canvas)
		overlay.set("_inventory_drag_id", "")
	# Aides de l'inventaire et du dépôt : leurs libellés restent dessinés par
	# les helpers réels, sur le même canevas strict, pour ne laisser aucune
	# clé EN/FR/RU hors contrôle.
	overlay.set("selected_index", -1)
	overlay.set("_inventory_selected_id", "")
	overlay.set("_inventory_drag_id", "")
	canvas = _audit_new("boutique/aide-inventaire")
	SHOP_SKIN.draw_inventory_hint(canvas, null, "", "", null)
	_audit_record(result, "boutique", canvas)
	canvas = _audit_new("boutique/aide-inventaire")
	SHOP_SKIN.draw_inventory_hint(canvas, null, "", "m1", null)
	_audit_record(result, "boutique", canvas)
	var panel_rect := Rect2(SHOP_GEOMETRY.MODULE_PANEL_RECT.position,
		SHOP_GEOMETRY.MODULE_PANEL_RECT.size)
	for item_value in items:
		var hint_item: Dictionary = item_value
		var hint := str(overlay.call("_drop_hint", int(hint_item.get("index", -1))))
		canvas = _audit_new("boutique/aide-depot")
		SHOP_SKIN.draw_module_hint(canvas, hint, panel_rect)
		_audit_record(result, "boutique", canvas)
	var repli := DataStore.validation_reason({"code": "autre"})
	canvas = _audit_new("boutique/aide-repli")
	SHOP_SKIN.draw_module_hint(canvas, repli, panel_rect)
	_audit_record(result, "boutique", canvas)
	# Module premium possédé : description et zone VENDRE refusent la revente.
	var premium_module := state.add_module(36, 1, "store")
	if premium_module != null:
		overlay.call("set_state", state)
		overlay.set("selected_index", -1)
		overlay.set("_inventory_selected_id", premium_module.id)
		overlay.set("_inventory_drag_id", "")
		canvas = _audit_new("boutique/premium-inventaire")
		overlay.set("draw_target", canvas)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "boutique", canvas)
		overlay.set("_inventory_selected_id", "")
	# Glissement d'un module vendable : la zone VENDRE invite à relâcher.
	var refreshed_inventory: Array = overlay.call("_inventory_modules")
	for module_value in refreshed_inventory:
		var sellable := module_value as ShipModule
		if sellable != null and bool(state.sell_preview(sellable.id).get("ok", false)):
			overlay.set("_inventory_selected_id", "")
			overlay.set("_inventory_drag_id", sellable.id)
			canvas = _audit_new("boutique/relacher-vente")
			overlay.set("draw_target", canvas)
			overlay.call("_draw")
			overlay.set("draw_target", null)
			_audit_record(result, "boutique", canvas)
			break
	overlay.set("_inventory_drag_id", "")
	overlay.set("_inventory_selected_id", "")
	# Revente d'un identifiant absent : le message d'erreur réel est dessiné.
	overlay.call("_sell_module", "absent-audit")
	canvas = _audit_new("boutique/toast-introuvable")
	overlay.call("_paint_toast", canvas)
	_audit_record(result, "boutique", canvas)
	overlay.set("status", "")
	overlay.set("status_error", false)
	overlay.set("_status_timer", 0.0)
	# Fiche avec comparaison : module de niveau supérieur déjà possédé.
	var compare_state := _audit_state()
	var compare_high := compare_state.add_module(10, 2, "store")
	if compare_high != null:
		overlay.call("set_state", compare_state)
		var compare_items: Array = overlay.get("items")
		for index in range(compare_items.size()):
			var candidate: Dictionary = compare_items[index]
			if int(candidate.get("type", -1)) == 10 and int(candidate.get("level", 1)) == 1:
				overlay.set("selected_index", index)
				overlay.set("_inventory_selected_id", "")
				canvas = _audit_new("boutique/comparaison")
				overlay.set("draw_target", canvas)
				overlay.call("_draw")
				overlay.set("draw_target", null)
				_audit_record(result, "boutique", canvas)
				break
		# Confirmations d'achat et de vente : voile, panneau et boutons YES/NO.
		# Chaque article achetable et chaque module vendable est dessiné pour
		# vérifier que la question tient (deux lignes au besoin).
		for index in range(compare_items.size()):
			var buy_candidate: Dictionary = compare_items[index]
			if bool(buy_candidate.get("premium", false)) \
					or compare_state.crystals < int(buy_candidate.get("price", 0)):
				continue
			overlay.call("_request_purchase", index)
			canvas = _audit_new("boutique/confirmation-achat")
			overlay.call("_paint_overlay", canvas)
			_audit_record(result, "boutique", canvas)
			overlay.call("_cancel_confirm")
		var confirm_inventory: Array = overlay.call("_inventory_modules")
		for module_value in confirm_inventory:
			var sell_candidate := module_value as ShipModule
			if sell_candidate != null and bool(compare_state.sell_preview(sell_candidate.id).get("ok", false)):
				overlay.call("_request_sell", sell_candidate.id)
				canvas = _audit_new("boutique/confirmation-vente")
				overlay.call("_paint_overlay", canvas)
				_audit_record(result, "boutique", canvas)
				overlay.call("_cancel_confirm")
		# Éclats actifs (achat et vente) : les primitives réelles passent aussi
		# par le canevas strict.
		overlay.set("_success_index", 0)
		overlay.set("_success_timer", 0.35)
		overlay.set("_sell_fx_timer", 0.3)
		canvas = _audit_new("boutique/eclats")
		overlay.call("_paint_overlay", canvas)
		_audit_record(result, "boutique", canvas)
		overlay.set("_success_timer", 0.0)
		overlay.set("_success_index", -1)
		overlay.set("_sell_fx_timer", 0.0)
		overlay.call("set_state", state)
	_release(screen)


func _audit_records(result: Dictionary) -> void:
	var state := _audit_history_state()
	var screen := _instantiate("records", state)
	if screen == null:
		_audit_fail(result, "records", "scène records absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "records", "overlay records absent")
		_release(screen)
		return
	var canvas = _audit_new("records")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "records", canvas)
	# Panneau d'historique ouvert : page 1 puis page 2, pour couvrir tous les
	# libellés d'opération et les trois devises colorées dans chaque langue.
	overlay.call("_open_history")
	var page_one = _audit_new("records/historique")
	overlay.set("draw_target", page_one)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "records", page_one)
	if bool(overlay.call("_turn_history_page", 1)):
		var page_two = _audit_new("records/historique-page-2")
		overlay.set("draw_target", page_two)
		overlay.call("_draw")
		overlay.set("draw_target", null)
		_audit_record(result, "records", page_two)
	_release(screen)


func _audit_menu(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("main_menu", state)
	if screen == null:
		_audit_fail(result, "menu", "scène menu absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "menu", "overlay menu absent")
		_release(screen)
		return
	# Le menu est dessiné par le vrai skin et contrôlé comme les autres textes.
	# L'ombre du logo (copie décalée du même texte) est ignorée par sa couleur.
	var canvas = _audit_new("menu")
	canvas.ignore_color(MAIN_MENU_GEOMETRY.LOGO_SHADOW_COLOR)
	MAIN_MENU_SKIN.draw(canvas, state, "", "",
		overlay.call("_all_rects"), overlay.get("stage_size"))
	_audit_record(result, "menu", canvas)
	var notice = _audit_new("menu/notice")
	notice.ignore_color(MAIN_MENU_GEOMETRY.LOGO_SHADOW_COLOR)
	MAIN_MENU_SKIN.draw(notice, state, "",
		DataStore.get_text("UI_MENU_SAVE_CORRUPT", "default"),
		overlay.call("_all_rects"), overlay.get("stage_size"))
	_audit_record(result, "menu", notice)
	_release(screen)


func _audit_trophies(result: Dictionary) -> void:
	var state := _audit_state()
	var screen := _instantiate("trophies", state)
	if screen == null:
		_audit_fail(result, "trophees", "scène trophées absente")
		return
	var overlay = screen.get("overlay")
	if overlay == null:
		_audit_fail(result, "trophees", "overlay trophées absent")
		_release(screen)
		return
	# Sans trophée obtenu : le texte d'invite est dessiné. Défilement au
	# maximum pour que les cinq cartes restent dans le cadre 820 x 480.
	overlay.call("set_scroll", 218.0)
	var canvas = _audit_new("trophees")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "trophees", canvas)
	# Avec un trophée sélectionné : titre et description du panneau.
	state.give_achievement("WINNER")
	overlay.call("set_state", state)
	overlay.call("set_scroll", 218.0)
	canvas = _audit_new("trophees/description")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	_audit_record(result, "trophees", canvas)
	_release(screen)


func _audit_hud(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup(_audit_state(), 0, 0, true):
		_audit_fail(result, "hud", "setup campagne échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	controller.state.time_frames = 300
	controller.enemies.wave_banner = DataStore.get_text("UI_HUD_WAVE", "default") % 12
	controller.enemies.wave_banner_frames = 120
	ui.set("_fuel_alert_timer", 1.5)
	var canvas = _audit_new("hud")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "hud", canvas)
	var wave_centered := false
	for record_value in canvas.records:
		var record: Dictionary = record_value
		if str(record.get("text", "")) == str(controller.enemies.wave_banner):
			var raw: Rect2 = record.get("raw", Rect2())
			wave_centered = absf(raw.get_center().x - App.STAGE_SIZE.x * 0.5) <= 2.0
	if not wave_centered:
		_audit_fail(result, "hud", "bandeau de vague non centré (centre attendu 410)")
	ui.free()
	controller.cleanup()
	# Variantes d'environnement : bandeau, annonce et états des trois
	# environnements, dessinés par le vrai `GameUI._draw()` dans les trois
	# langues. Chaque variante a son canevas strict ; les textes sont
	# regroupés sous « hud » pour la couverture des clés.
	_audit_hud_environment(result, 3, "hud/asteroides", 30,
		func(env: LevelEnvironment, camera: Vector2) -> void:
			env.asteroid_phase = "telegraph"
			env.asteroid_telegraph = {"lane_y": camera.y + 240.0,
				"direction": 1.0, "count": 2})
	_audit_hud_environment(result, 3, "hud/asteroides_actifs", 300,
		func(env: LevelEnvironment, camera: Vector2) -> void:
			env.asteroid_phase = "wait"
			env.asteroids = [{"position": Vector2(410.0, camera.y + 240.0)}])
	_audit_hud_environment(result, 4, "hud/turbulence_annonce", 30,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "warning"
			env.turbulence_direction = Vector2.RIGHT)
	_audit_hud_environment(result, 4, "hud/turbulence_rafale", 60,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "gust"
			env.turbulence_direction = Vector2.RIGHT)
	_audit_hud_environment(result, 4, "hud/turbulence_calme", 300,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.turbulence_phase = "calm")
	_audit_hud_environment(result, 5, "hud/gravite", 30,
		func(env: LevelEnvironment, _camera: Vector2) -> void:
			env.gravity_in_field = true
			env.gravity_field_index = 0)


func _audit_hud_environment(result: Dictionary, level_x: int, label: String,
		frames: int, configure: Callable) -> void:
	var controller := GameController.new()
	if not controller.setup(_audit_state(), level_x, 0, true):
		_audit_fail(result, "hud",
			"%s : setup campagne échoué : %s" % [label, controller.level.error])
		controller.cleanup()
		return
	var env := controller.level_environment
	env.frames = frames
	configure.call(env, controller.camera)
	controller.state.time_frames = frames
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	var canvas = _audit_new(label)
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "hud", canvas)
	ui.free()
	controller.cleanup()


func _audit_draw_victory(result: Dictionary, ui: GameUI, label: String) -> void:
	var canvas = _audit_new(label)
	ui.set("draw_target", canvas)
	ui.call("_draw")
	ui.set("draw_target", null)
	_audit_record(result, "victoire", canvas)


func _audit_base_pending(options: Array, include_grabber: bool = true) -> Dictionary:
	var pending := {
		"levelX": 0, "levelY": 0, "returnRoute": "hangar",
		"crystals": 25, "baseCrystals": 18, "performanceBonus": 5,
		"bossBonus": 2, "bossStages": 3, "crystalsBefore": 1200,
		"lootCrystals": 4, "modulesAlive": 4, "modulesTotal": 5,
		"stored": 12, "options": options.duplicate(true),
	}
	pending["grabber"] = 2 if include_grabber else 0
	return pending


func _audit_restore_report_telemetry(state: GameState) -> void:
	state.time_frames = 3000
	state.damage_dealt = 86
	state.damage_received = 14
	state.shots_fired = 12
	state.shots_hit = 8
	state.enemies_destroyed = 4
	state.damage_by_weapon = {
		"10": {"damage": 54, "hits": 6}, "15": {"damage": 32, "hits": 2},
	}
	state.battle_report = {}


func _audit_victory(result: Dictionary) -> void:
	var state := _audit_state()
	state.crystals = 1204
	var options := [{"type": 10, "level": 2}, {"type": 30, "level": 1}]
	state.pending_reward = _audit_base_pending(options)
	var controller := GameController.new()
	if not controller.setup(state, 0, 0, true):
		_audit_fail(result, "victoire", "setup campagne échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	controller.state.level_number = 3
	controller.state.reward_crystals = 25
	controller.state.boss_reward_bonus = 2
	controller.environment.resources_stored = 12
	_audit_restore_report_telemetry(controller.state)
	if not controller.state.win():
		controller.state.phase = GameState.Phase.WON
	## Le panneau de victoire passe par le vrai `GameUI._draw()` : HUD, animation
	## et panneau de fin sont ainsi mesurés ensemble sur le canevas strict.
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	ui.set_render_mode(true)
	ui.set_win_preview_time(1.5)
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire")
	## Cartes : deux options disponibles, l'une sélectionnée, l'autre normale.
	ui.set_reward_selection(1)
	_audit_draw_victory(result, ui, "victoire/selection-seconde")
	var error_text := DataStore.get_text("UI_WIN_REWARD_FAILED", "default") % DataStore.get_text("UI_WIN_ERR_MISSING_CATALOG", "default")
	ui.set_reward_selection(0)
	ui.set_reward_error(error_text)
	_audit_draw_victory(result, ui, "victoire/erreur")
	## Une seule option : une seule carte sélectionnable, en haut.
	ui.set_reward_options([options[0]])
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/unique")
	ui.set_reward_error(DataStore.get_text("UI_WIN_SAVE_FAILED", "default"))
	_audit_draw_victory(result, ui, "victoire/sauvegarde")
	## Statistiques avant/après avec projectiles (Riffle niveau 1 -> 4).
	ui.set_reward_options([{"type": 10, "level": 4}])
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/projectiles")
	ui.set_reward_error(DataStore.get_text("UI_WIN_REWARD_FAILED", "default") % DataStore.get_text("UI_WIN_ERR_INVALID_AWARD", "default"))
	_audit_draw_victory(result, ui, "victoire/erreur-invalide")
	ui.set_reward_error(DataStore.get_text("UI_WIN_REWARD_REQUIRED", "default"))
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/recompense-requise")
	## Mission gagnée sans dégâts et sans tir : précision « N/A ».
	state.crystals = 1204
	state.pending_reward = _audit_base_pending(options, false)
	controller.state.reward_crystals = 25
	controller.state.boss_reward_bonus = 0
	controller.state.time_frames = 1800
	controller.state.damage_dealt = 0
	controller.state.damage_received = 0
	controller.state.shots_fired = 0
	controller.state.shots_hit = 0
	controller.state.enemies_destroyed = 0
	controller.state.damage_by_weapon = {}
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/sans-tir")
	## Grosse récompense et nombreuses éliminations : les grands nombres
	## restent dans leurs tuiles et leurs lignes.
	state.crystals = 4999
	state.pending_reward = {
		"levelX": 0, "levelY": 0, "returnRoute": "hangar",
		"crystals": 2500, "baseCrystals": 2400, "performanceBonus": 60,
		"bossBonus": 40, "bossStages": 3, "crystalsBefore": 4999,
		"lootCrystals": 1, "modulesAlive": 5, "modulesTotal": 5,
		"stored": 1234, "grabber": 0, "options": options.duplicate(true),
	}
	controller.state.reward_crystals = 2500
	controller.state.boss_reward_bonus = 40
	controller.state.time_frames = 360000
	controller.state.damage_dealt = 987654
	controller.state.damage_received = 12345
	controller.state.shots_fired = 9999
	controller.state.shots_hit = 9999
	controller.state.enemies_destroyed = 9999
	controller.state.damage_by_weapon = {"10": {"damage": 987654, "hits": 9999}}
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/grosse-recompense")
	## Amélioration trop chère : sélectionnable (déblocage gratuit), solde
	## insuffisant pour l'achat ensuite.
	state.crystals = 0
	state.pending_reward = {}
	controller.state.reward_crystals = 0
	controller.state.boss_reward_bonus = 0
	controller.state.battle_report = {}
	ui.set_reward_options(options)
	ui.set_reward_selection(0)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/trop-chere")
	## Déjà possédée (Riffle niveau 1) : carte non sélectionnable, bouton
	## CONTINUER, récompense conservée.
	ui.set_reward_options([{"type": 10, "level": 1}])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/proprietaire")
	## Absente du catalogue : état indisponible distinct.
	ui.set_reward_options([{"type": 9999, "level": 1}])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/indisponible")
	## Aucune amélioration proposée : encart dédié et continuation.
	ui.set_reward_options([])
	ui.set_reward_selection(-1)
	_audit_draw_victory(result, ui, "victoire/aucune")
	## Défaite : rapport, message et bouton de retour au hangar.
	controller.state.phase = GameState.Phase.LOST
	controller.state.battle_report = {}
	ui.set_reward_options([])
	ui.set_reward_selection(-1)
	ui.set_reward_error("")
	_audit_draw_victory(result, ui, "victoire/défaite")
	ui.free()
	controller.cleanup()


func _audit_faille_hud(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 4242):
		_audit_fail(result, "faille_hud", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var farm: FarmRun = controller.enemies.farm
	if farm == null:
		_audit_fail(result, "faille_hud", "directeur de Faille absent")
		controller.cleanup()
		return
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	farm.phase = "prep"
	farm.wave = 0
	farm.timer = 300.0
	farm.combo = 0
	farm.pending_crystals = 0
	farm.risk_bonus = 0
	controller.enemies.wave_banner = ""
	controller.enemies.wave_banner_frames = 0
	var canvas = _audit_new("faille_hud/prep")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	farm.phase = "intermission"
	farm.wave = 5
	farm.combo = 3
	farm.pending_crystals = 8
	farm.risk_bonus = 0
	ui.set_farm_confirm(false)
	canvas = _audit_new("faille_hud/intermission")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	farm.phase = "active"
	farm.wave = 12
	farm.combo = 13
	farm.pending_crystals = 345
	farm.risk_bonus = 12
	controller.environment.crystals_collected = 67
	ui.set_farm_confirm(false)
	controller.projectiles.clear()
	controller.enemies.enemies.clear()
	controller.enemies.spies.clear()
	var camera := controller.camera
	var profile := {"id": "audit_alert", "bounds": 12.0, "hpBase": 1,
		"role": "alien", "size": 1}
	var above := EnemyAlien.new()
	above.setup_from_profile(profile, camera + Vector2(410, -30), 1)
	controller.enemies.enemies.append(above)
	var above_two := EnemyAlien.new()
	above_two.setup_from_profile(profile, camera + Vector2(500, -40), 1)
	controller.enemies.enemies.append(above_two)
	var right := EnemyAlien.new()
	right.setup_from_profile(profile, camera + Vector2(870, 120), 1)
	controller.enemies.enemies.append(right)
	var clipped := EnemyAlien.new()
	clipped.setup_from_profile(profile, camera + Vector2(-5, 250), 1)
	controller.enemies.enemies.append(clipped)
	var visible := EnemyAlien.new()
	visible.setup_from_profile(profile, camera + Vector2(410, 240), 1)
	controller.enemies.enemies.append(visible)
	var spy := EnemySpy.new()
	spy.setup_spy(profile, camera + Vector2(410, 520), 1, AS3Random.new(7))
	controller.enemies.spies.append(spy)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(-40, 270), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(860, 240), 0.0, 1, 0, null)
	controller.projectiles.spawn_test_bullet(
		camera + Vector2(-40, 200), 0.0, 1, 0, null)
	controller.projectiles.spawn_enemy_projectile(
		camera + Vector2(410, 530), -PI / 2.0, 1, 0, null)
	controller.enemies.wave_banner = DataStore.get_text(
		"UI_FARM_BANNER_BOSS_CLEARED", "default") % [120, 12, 45]
	controller.enemies.wave_banner_frames = 120
	canvas = _audit_new("faille_hud/active")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	ui.set_farm_confirm(true)
	canvas = _audit_new("faille_hud/confirmation")
	ui.set("draw_target", canvas)
	ui.call("_draw")
	_audit_record(result, "faille_hud", canvas)
	var banners: Array = [
		DataStore.get_text("UI_FARM_BANNER_READY", "default"),
		DataStore.get_text("UI_FARM_BANNER_WAVE", "default") % 12,
		DataStore.get_text("UI_FARM_BANNER_BOSS_WAVE", "default") % 15,
		DataStore.get_text("UI_FARM_BANNER_BOSS_CLEARED", "default") % [120, 15, 45],
		DataStore.get_text("UI_FARM_BANNER_WAVE_CLEARED", "default") % [12, 45],
		DataStore.get_text("UI_FARM_BANNER_RISK_LOST", "default"),
		DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") \
			% DataStore.get_text("UI_FARM_ATTACK_NOVA", "default"),
		DataStore.get_text("UI_FARM_BANNER_BOSS_DEFEATED", "default") % 30,
		DataStore.get_text("UI_FARM_BOSS_BAR", "default") % 15,
		DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") 			% DataStore.get_text("UI_FARM_ATTACK_BARRAGE", "default"),
	]
	for banner_text in banners:
		controller.enemies.wave_banner = str(banner_text)
		controller.enemies.wave_banner_frames = 120
		canvas = _audit_new("faille_hud/bannière")
		ui.set("draw_target", canvas)
		ui.call("_draw")
		_audit_record(result, "faille_hud", canvas)
	ui.set("draw_target", null)
	ui.free()
	controller.cleanup()


func _audit_faille_boss(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 8181):
		_audit_fail(result, "faille_boss", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	var farm: FarmRun = controller.enemies.farm
	if farm == null:
		_audit_fail(result, "faille_boss", "directeur de Faille absent")
		controller.cleanup()
		return
	var boss := farm.debug_start_boss(10, 10)
	if boss == null:
		_audit_fail(result, "faille_boss", "boss de palier absent")
		controller.cleanup()
		return
	boss.max_hp = 5000
	boss.hp = 3200
	farm.wave = 10
	var specs := [["nova", Vector2(300, 200), 70.0],
		["barrage", Vector2(560, 330), 48.0]]
	for spec in specs:
		var attack = FARM_BOSS_ATTACK.new()
		var center: Vector2 = controller.camera + (spec[1] as Vector2)
		attack.setup(str(spec[0]), center, float(spec[2]), 120, 10,
			center - Vector2(0, 40), 0)
		farm.boss_attacks.append(attack)
	var view := GameView.new()
	view.controller = controller
	var canvas = _audit_new("faille_boss")
	view.call("_draw_farm_boss_hazards", canvas)
	view.call("_draw_farm_boss_bar", canvas)
	_audit_record(result, "faille_boss", canvas)
	view.free()
	controller.cleanup()


func _audit_faille_end(result: Dictionary) -> void:
	var controller := GameController.new()
	if not controller.setup_farm(_audit_state(), 2024):
		_audit_fail(result, "faille_fin", "setup Faille échoué : %s" % controller.level.error)
		controller.cleanup()
		return
	controller.state.extract()
	var ui := GameUI.new()
	ui.size = Vector2(App.STAGE_SIZE)
	ui.call("_ready")
	ui.set_controller(controller)
	var variants: Array = [
		{"extracted": true, "abandoned": false, "wave": 12, "crystals": 345,
			"salvage": 100, "maxCombo": 14, "riskBonus": 12,
			"riskBonusSecured": 12, "riskBonusLost": 0, "saveFailed": true,
			"dailyReward": 20},
		{"extracted": false, "abandoned": false, "wave": 12, "crystals": 345,
			"salvage": 50, "maxCombo": 14, "riskBonus": 12,
			"riskBonusSecured": 0, "riskBonusLost": 12, "saveFailed": false},
		{"extracted": false, "abandoned": true, "wave": 9, "crystals": 100,
			"salvage": 50, "maxCombo": 3, "riskBonus": 0,
			"riskBonusSecured": 0, "riskBonusLost": 0, "saveFailed": false},
	]
	for variant in variants:
		controller.farm_result = (variant as Dictionary).duplicate(true)
		var canvas = _audit_new("faille_fin")
		ui.set("draw_target", canvas)
		ui.call("_draw")
		_audit_record(result, "faille_fin", canvas)
	ui.set("draw_target", null)
	ui.free()
	controller.cleanup()


func _audit_farm_portal(result: Dictionary) -> void:
	var packed := load("res://scenes/farm.tscn") as PackedScene
	if packed == null:
		_audit_fail(result, "portail", "scène farm.tscn absente")
		return
	var screen := packed.instantiate()
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(App.STAGE_SIZE)
	screen.call("_ready")
	screen.call("setup", {"renderMode": true, "state": _audit_state(), "dailyDate": "2026-12-19"})
	var state: ShipState = screen.get("state")
	if state == null:
		_audit_fail(result, "portail", "état du portail absent")
		screen.free()
		return
	var canvas = _audit_new("portail")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	state.pending_reward = {"grabber": 1}
	canvas = _audit_new("portail/attente")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	state.pending_reward = {}
	screen.set("state", null)
	canvas = _audit_new("portail/sans-profil")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	screen.set("state", state)
	var invalid := _audit_state()
	invalid.modules.clear()
	screen.set("state", invalid)
	canvas = _audit_new("portail/vaisseau-invalide")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	screen.set("state", state)
	state.record_daily_attempt("2026-12-19", 3, 5, true)
	canvas = _audit_new("portail/defi-termine")
	screen.set("draw_target", canvas)
	screen.call("_draw")
	_audit_record(result, "portail", canvas)
	for key in ["UI_FARM_PORTAL_SAVE_FAILED", "UI_FARM_LAUNCH_PENDING", "UI_DAILY_ALREADY"]:
		screen.set("notice", DataStore.get_text(key, "default"))
		canvas = _audit_new("portail/notice")
		screen.set("draw_target", canvas)
		screen.call("_draw")
		_audit_record(result, "portail", canvas)
	screen.set("notice", "")
	screen.free()


func _audit_pause(result: Dictionary) -> void:
	var entry: Dictionary = result.get("pause", {"errors": [], "texts": []})
	for farm_mode in [false, true]:
		var screen := GameScreen.new()
		var stage := Control.new()
		stage.size = Vector2(App.STAGE_SIZE)
		screen.add_child(stage)
		screen.set("_stage", stage)
		screen.set("_farm_mode", farm_mode)
		screen.call("_build_pause_layer")
		var title: Label = screen.get("_pause_title")
		var resume: Button = screen.get("_pause_resume")
		var quit: Button = screen.get("_pause_quit")
		if title == null or resume == null or quit == null:
			entry["errors"].append("pause : contrôles absents (mode %s)" % str(farm_mode))
			screen.free()
			continue
		entry["texts"].append(title.text)
		entry["texts"].append(resume.text)
		entry["texts"].append(quit.text)
		var section: Label = screen.get("_pause_touch_section")
		var touch_buttons: Dictionary = screen.get("_pause_touch_buttons")
		if section == null or touch_buttons.size() != 9:
			entry["errors"].append("pause : réglages tactiles incomplets (mode %s)" % str(farm_mode))
			screen.free()
			continue
		entry["texts"].append(section.text)
		var extra_controls: Array = [section]
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var touch_button := touch_buttons.get(setting) as Button
			if touch_button == null:
				entry["errors"].append("pause : bouton tactile « %s » absent (mode %s)" % [
					str(setting), str(farm_mode)])
				continue
			entry["texts"].append(touch_button.text)
			extra_controls.append(touch_button)
		# Variante opposée : couvre les libellés FIXE, GAUCHER, MILIEU,
		# EFFETS RÉDUITS et les valeurs formatées dans les trois langues.
		var controller := GameController.new()
		screen.set("controller", controller)
		controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": true,
			"anchorSlot": 1, "scale": 1.2, "opacity": 0.4, "sensitivity": 0.7,
			"effectsQuality": "low", "fpsCap": 30, "haptics": false})
		screen.call("_refresh_pause_text")
		entry["texts"].append(section.text)
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var variant_button := touch_buttons.get(setting) as Button
			if variant_button != null:
				entry["texts"].append(variant_button.text)
		# Variante graphismes moyens : couvre le libellé intermédiaire.
		controller.apply_touch_settings({"effectsQuality": "medium", "fpsCap": 60})
		screen.call("_refresh_pause_text")
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var medium_button := touch_buttons.get(setting) as Button
			if medium_button != null:
				entry["texts"].append(medium_button.text)
		# Variante dynamique : couvre le troisième libellé de mode.
		controller.apply_touch_settings({"touchMode": "dynamic"})
		screen.call("_refresh_pause_text")
		for setting in screen.PAUSE_TOUCH_SETTINGS:
			var dynamic_button := touch_buttons.get(setting) as Button
			if dynamic_button != null:
				entry["texts"].append(dynamic_button.text)
		screen.set("controller", null)
		controller.cleanup()
		var box := title.get_parent() as VBoxContainer
		var panel := box.get_parent() as PanelContainer if box != null else null
		if panel == null or box == null:
			entry["errors"].append("pause : panneau ou boîte absents (mode %s)" % str(farm_mode))
			screen.free()
			continue
		## Godot calcule lui-même la taille minimale réelle du panneau et de
		## chaque contrôle (police, StyleBox, marges, séparation du VBox) :
		## aucune largeur ni hauteur n'est recopiée ici.
		var panel_min := panel.get_combined_minimum_size()
		if panel_min.x > panel.size.x + 0.01 or panel_min.y > panel.size.y + 0.01:
			entry["errors"].append(
				"pause : panneau requis %.2f × %.2f > %.2f × %.2f (mode %s)" % [
					panel_min.x, panel_min.y, panel.size.x, panel.size.y, str(farm_mode)])
		var box_min := box.get_combined_minimum_size()
		if box_min.x > panel_min.x + 0.01 and box_min.x > panel.size.x + 0.01:
			entry["errors"].append("pause : boîte %.2f > panneau %.2f (mode %s)" % [
				box_min.x, panel.size.x, str(farm_mode)])
		for control_value in [title, resume, quit] + extra_controls:
			var control := control_value as Control
			var control_min := control.get_combined_minimum_size()
			if control_min.x > panel.size.x + 0.01:
				entry["errors"].append("pause : contrôle « %s » requis %.2f > %.2f (mode %s)" % [
					str(control_value.get("text")), control_min.x, panel.size.x, str(farm_mode)])
		screen.free()
	result["pause"] = entry


func _format_placeholders(value: String) -> String:
	var regex := RegEx.new()
	regex.compile("%(%|0?[0-9]*[dsf])")
	var parts: Array = []
	for result in regex.search_all(value):
		parts.append(result.get_string())
	return "|".join(parts)


func _test_space_tint() -> void:
	## Les textures HD portent déjà le bleu d'origine. La teinte assombrit le
	## fond bleu (l1) et la nébuleuse (l2) pour retrouver le bleu sombre de la
	## référence ; les cœurs blancs des étoiles et l'alpha ne bougent pas. La
	## ColorMatrix AS3, appliquée à ce bleu, le rendait violet. Le test charge
	## la vraie texture HD de l1, puis rejoue les deux échelles sur une petite
	## texture et vérifie le choix de couche.
	_start("teinte l1/l2")
	var hd := Image.load_from_file(ProjectSettings.globalize_path(
		"res://assets/sprites/hd/DefineSprite_626_Space_StarB_pic/1.png"))
	var hd_ok := hd != null and not hd.is_empty()
	var hd_blue := Color8(0, 0, 0, 0)
	if hd_ok:
		var hd_tinted: Image = SceneView._space_tinted_texture(
			ImageTexture.create_from_image(hd), SceneView.SPACE_BLUE_SCALE).get_image()
		hd_blue = hd_tinted.get_pixel(0, 0)
	_check("l1 HD : fond bleu conservé",
		hd_ok and hd_blue.r < 0.01 and hd_blue.g < 0.01 and hd_blue.b > 0.5)
	var source_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	source_image.set_pixel(0, 0, Color(0.0, 0.0, 1.0, 1.0))
	source_image.set_pixel(1, 0, Color(1.0, 0.0, 0.0, 128.0 / 255.0))
	source_image.set_pixel(0, 1, Color(0.0, 1.0, 0.0, 64.0 / 255.0))
	source_image.set_pixel(1, 1, Color(0.0, 0.0, 0.0, 0.0))
	var source := ImageTexture.create_from_image(source_image)
	var blue_l1 := float(int(round(255.0 * SceneView.SPACE_BLUE_SCALE))) / 255.0
	var blue_l2 := float(int(round(255.0 * SceneView.SPACE_NEBULA_SCALE))) / 255.0
	var l1: Image = SceneView._space_tinted_texture(
		source, SceneView.SPACE_BLUE_SCALE).get_image()
	_check("l1 : fond bleu assombri",
		l1.get_pixel(0, 0).is_equal_approx(Color(0.0, 0.0, blue_l1, 1.0)),
		"%s attendu %s" % [l1.get_pixel(0, 0), blue_l1])
	_check("l1 : pixels colorés inchangés",
		l1.get_pixel(1, 0).is_equal_approx(Color(1.0, 0.0, 0.0, 128.0 / 255.0))
		and l1.get_pixel(0, 1).is_equal_approx(Color(0.0, 1.0, 0.0, 64.0 / 255.0)),
		"%s / %s" % [l1.get_pixel(1, 0), l1.get_pixel(0, 1)])
	_check("l1 : transparents inchangés",
		l1.get_pixel(1, 1).is_equal_approx(Color(0.0, 0.0, 0.0, 0.0)))
	var l2: Image = SceneView._space_tinted_texture(
		source, SceneView.SPACE_NEBULA_SCALE).get_image()
	_check("l2 : nébuleuse assombrie davantage",
		l2.get_pixel(0, 0).is_equal_approx(Color(0.0, 0.0, blue_l2, 1.0))
		and l2.get_pixel(0, 0).b < l1.get_pixel(0, 0).b,
		"%s attendu %s" % [l2.get_pixel(0, 0), blue_l2])
	_check("l1 et l2 teintées différemment",
		SceneView._space_layer_texture(SceneView.SPACE_STAR_B, source)
			!= SceneView._space_layer_texture(SceneView.SPACE_STAR_F, source))
	_check("couche inconnue laissée telle quelle",
		SceneView._space_layer_texture(999, source) == source)
	## Couche `l2` réelle : nébuleuse assombrie, étoiles blanches et alpha
	## intacts. Source dédiée pour retrouver les valeurs attendues en octets.
	var flat_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	flat_image.set_pixel(0, 0, Color8(0, 0, 255, 255))
	flat_image.set_pixel(1, 0, Color8(255, 255, 255, 128))
	flat_image.set_pixel(0, 1, Color8(0, 0, 255, 64))
	flat_image.set_pixel(1, 1, Color8(0, 0, 0, 0))
	var flat := ImageTexture.create_from_image(flat_image)
	var layer_l2: Image = SceneView._space_layer_texture(
		SceneView.SPACE_STAR_F, flat).get_image()
	var l2_byte := int(round(255.0 * SceneView.SPACE_NEBULA_SCALE))
	_check("l2 : couche nébuleuse, alpha conservé",
		layer_l2.get_pixel(0, 0).is_equal_approx(Color8(0, 0, l2_byte, 255))
		and layer_l2.get_pixel(0, 1).is_equal_approx(Color8(0, 0, l2_byte, 64)))
	_check("l2 : étoiles et alpha intacts",
		layer_l2.get_pixel(1, 0).is_equal_approx(Color8(255, 255, 255, 128)))
	_check("l2 : transparents inchangés",
		layer_l2.get_pixel(1, 1).is_equal_approx(Color8(0, 0, 0, 0)))
	_end()


func _test_decor_tiles() -> void:
	## Bordures de décor répétées : Space_StarF (l2) doit se raccorder sans
	## couture, et les tuiles MFillSprite (l1, l2, grille) doivent être coupées
	## au cadre au lieu de déborder d'une tuile entière.
	_start("tiles de décor")
	var l2 := Image.load_from_file(ProjectSettings.globalize_path(
		"res://assets/sprites/hd/DefineSprite_628_Space_StarF_pic/1.png"))
	var l2_ok := l2 != null and not l2.is_empty()
	_check("Space_StarF HD chargé", l2_ok)
	if l2_ok:
		if l2.is_compressed():
			l2.decompress()
		l2.convert(Image.FORMAT_RGBA8)
		var seam := _image_wrap_means(l2)
		var inner := _image_inner_means(l2)
		var lr_inner := float(inner["lr"])
		var tb_inner := float(inner["tb"])
		_check("Space_StarF : bords gauche/droite raccordés",
			float(seam["lr"]) <= lr_inner and float(seam["lr_center"]) <= lr_inner
			and float(seam["lr"]) < 2.0,
			"raccord %.2f (centre %.2f), intérieur %.2f" % [
				seam["lr"], seam["lr_center"], lr_inner])
		_check("Space_StarF : bords haut/bas raccordés",
			float(seam["tb"]) <= tb_inner and float(seam["tb_center"]) <= tb_inner
			and float(seam["tb"]) < 2.0,
			"raccord %.2f (centre %.2f), intérieur %.2f" % [
				seam["tb"], seam["tb_center"], tb_inner])
	var frame := Rect2(0, 0, 256, 256)
	var l1_tex := Vector2(1548, 1548)
	var l1_regions := SceneView._tile_regions(frame, 3.203125, 2.198,
		Vector2.ZERO, l1_tex)
	var l1_area := _tile_regions_area(l1_regions)
	_check("l1 : 12 tuiles visibles, aucune hors cadre",
		l1_regions.size() == 12 and _tile_regions_inside(l1_regions, frame, l1_tex)
		and absf(l1_area - frame.get_area()) < 0.05,
		"%d tuiles, aire %.2f" % [l1_regions.size(), l1_area])
	var l1_tile := Vector2(frame.size.x / 3.203125, frame.size.y / 2.198)
	var partial_ok := false
	for region_value in l1_regions:
		var region := region_value as Dictionary
		var dest: Rect2 = region["dest"]
		var src: Rect2 = region["src"]
		if is_equal_approx(dest.end.x, frame.end.x) and dest.size.x < l1_tile.x - 0.01:
			partial_ok = is_equal_approx(src.size.x / l1_tex.x, dest.size.x / l1_tile.x) \
				and src.size.x < l1_tex.x
	_check("l1 : dernière colonne coupée au cadre et dans la source", partial_ok)
	var grid_frame := Rect2(0, 0, 64, 64)
	var grid_tex := Vector2(536, 536)
	var grid_regions := SceneView._tile_regions(grid_frame, 11.34, 5.25,
		Vector2.ZERO, grid_tex)
	var grid_area := _tile_regions_area(grid_regions)
	_check("grille : 72 tuiles coupées au cadre",
		grid_regions.size() == 72 and _tile_regions_inside(grid_regions, grid_frame, grid_tex)
		and absf(grid_area - grid_frame.get_area()) < 0.05,
		"%d tuiles, aire %.2f" % [grid_regions.size(), grid_area])
	var l2_tex := Vector2(1745, 1721)
	if l2_ok:
		l2_tex = Vector2(l2.get_size())
	var shifted := SceneView._tile_regions(frame, 3.203125, 1.88,
		Vector2(0.35, 0.6), l2_tex)
	var shifted_area := _tile_regions_area(shifted)
	_check("l2 décalé : couverture complète sans débordement",
		not shifted.is_empty() and _tile_regions_inside(shifted, frame, l2_tex)
		and absf(shifted_area - frame.get_area()) < 0.05,
		"%d tuiles, aire %.2f" % [shifted.size(), shifted_area])
	_end()


func _premultiplied_delta(data: PackedByteArray, a: int, b: int) -> float:
	var alpha_a := float(data[a + 3])
	var alpha_b := float(data[b + 3])
	var total := absf(alpha_a - alpha_b)
	for channel in range(3):
		total += absf(float(data[a + channel]) * alpha_a
			- float(data[b + channel]) * alpha_b) / 255.0
	return total


func _image_wrap_means(image: Image) -> Dictionary:
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var band := maxi(1, int(round(height * 0.06)))
	var lr_total := 0.0
	var lr_center_total := 0.0
	var lr_center_count := 0
	for y in range(height):
		var lr_delta := _premultiplied_delta(data, y * width * 4,
			(y * width + width - 1) * 4)
		lr_total += lr_delta
		if absi(y - (height >> 1)) <= band:
			lr_center_total += lr_delta
			lr_center_count += 1
	band = maxi(1, int(round(width * 0.06)))
	var tb_total := 0.0
	var tb_center_total := 0.0
	var tb_center_count := 0
	for x in range(width):
		var tb_delta := _premultiplied_delta(data, x * 4,
			((height - 1) * width + x) * 4)
		tb_total += tb_delta
		if absi(x - (width >> 1)) <= band:
			tb_center_total += tb_delta
			tb_center_count += 1
	return {
		"lr": lr_total / float(height * 4),
		"tb": tb_total / float(width * 4),
		"lr_center": lr_center_total / float(maxi(1, lr_center_count) * 4),
		"tb_center": tb_center_total / float(maxi(1, tb_center_count) * 4),
	}


func _image_inner_means(image: Image) -> Dictionary:
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var lr_total := 0.0
	var lr_count := 0
	for y in range(0, height, 16):
		for x in range(0, width - 1, 16):
			var offset := (y * width + x) * 4
			lr_total += _premultiplied_delta(data, offset, offset + 4)
			lr_count += 1
	var tb_total := 0.0
	var tb_count := 0
	for y in range(0, height - 1, 16):
		for x in range(0, width, 16):
			var offset := (y * width + x) * 4
			tb_total += _premultiplied_delta(data, offset, offset + width * 4)
			tb_count += 1
	return {
		"lr": lr_total / float(maxi(1, lr_count) * 4),
		"tb": tb_total / float(maxi(1, tb_count) * 4),
	}


func _tile_regions_area(regions: Array) -> float:
	var total := 0.0
	for region_value in regions:
		var region := region_value as Dictionary
		total += (region["dest"] as Rect2).get_area()
	return total


func _tile_regions_inside(regions: Array, frame: Rect2, texture_size: Vector2) -> bool:
	for region_value in regions:
		var region := region_value as Dictionary
		var dest: Rect2 = region["dest"]
		var src: Rect2 = region["src"]
		if dest.size.x <= 0.0 or dest.size.y <= 0.0:
			return false
		if dest.position.x < frame.position.x - 0.01 \
				or dest.position.y < frame.position.y - 0.01 \
				or dest.end.x > frame.end.x + 0.01 \
				or dest.end.y > frame.end.y + 0.01:
			return false
		if src.position.x < -0.01 or src.position.y < -0.01 \
				or src.end.x > texture_size.x + 0.01 \
				or src.end.y > texture_size.y + 0.01:
			return false
	return true


func _test_shop_previews() -> void:
	## Les cartes de la boutique doivent dessiner l'aperçu du module dans leur
	## vignette, comme les cartes glissées et l'inventaire.
	_start("aperçus boutique")
	var state := ShipState.create_default()
	state.crystals = 1234
	var overlay := ShopOverlay.new()
	overlay.set_state(state)
	var recorder := DrawRecorder.new()
	overlay.call("_paint_shop", recorder)
	var visible_cards := 0
	var cards_with_art := 0
	var cards_inside_tile := 0
	var first_card_art := false
	for item_value in overlay.items:
		var item := item_value as Dictionary
		var index := int(item.get("index", -1))
		if index < 0 or not overlay._item_visible(item):
			continue
		visible_cards += 1
		var local_rect := overlay._item_rect(index)
		local_rect.position -= ShopOverlay.SHOP_VIEW_RECT.position
		var tile_rect := Rect2(local_rect.position,
			Vector2(local_rect.size.x, SHOP_GEOMETRY.TILE_HEIGHT))
		var art_draws := 0
		var art_inside := true
		for draw_value in recorder.draws:
			var draw := draw_value as Dictionary
			if not local_rect.has_point(draw["position"] as Vector2):
				continue
			art_draws += 1
			if not tile_rect.grow(0.5).encloses(_draw_record_bounds(draw)):
				art_inside = false
		if art_draws > 0:
			cards_with_art += 1
			if art_inside:
				cards_inside_tile += 1
		if index == 0:
			first_card_art = art_draws > 0
	_check("boutique : chaque carte visible a son aperçu",
		visible_cards > 0 and cards_with_art == visible_cards,
		"%d/%d cartes avec art" % [cards_with_art, visible_cards])
	_check("boutique : aperçu de la première carte dans sa vignette",
		first_card_art)
	_check("boutique : aperçus contenus dans les vignettes",
		cards_inside_tile == visible_cards,
		"%d/%d aperçus dans la vignette" % [cards_inside_tile, visible_cards])
	overlay.set("_drag_active", true)
	overlay.set("drag_index", 0)
	overlay.set("mouse_position", Vector2(520, 220))
	var drag_recorder := DrawRecorder.new()
	overlay.call("_paint_drag", drag_recorder)
	_check("boutique : carte glissée avec aperçu",
		drag_recorder.draws.size() >= 1)
	# Tous les types et niveaux extrêmes : l'aperçu tient dans la vignette.
	var catalog := ModuleCatalog.new()
	var card_rect := Rect2(Vector2.ZERO, ShopOverlay.CARD_SIZE)
	var card_tile := Rect2(Vector2.ZERO,
		Vector2(ShopOverlay.CARD_SIZE.x, SHOP_GEOMETRY.TILE_HEIGHT))
	var all_types_ok := true
	var all_types_missing := 0
	for type_value in catalog.type_order:
		var type_id := int(type_value)
		var crafted := {"R": 2, "G": 3, "B": 4} if type_id == 50 else {}
		var max_level := 1
		for candidate in range(1, catalog.max_level_for(type_id) + 1):
			if not catalog.stats_for(type_id, candidate, crafted).is_empty():
				max_level = candidate
		for level_value in [1, max_level]:
			var module := catalog.make_module(type_id, int(level_value), "store",
				Vector2i(-1, -1), 0, crafted)
			if module == null:
				all_types_missing += 1
				continue
			var item := {"art": module, "level": int(level_value),
				"price": module.price, "premium": module.premium,
				"shortName": module.name_key, "index": -1}
			var card_recorder := DrawRecorder.new()
			SHOP_SKIN.paint_card(card_recorder, item, card_rect, false, false,
				ShopOverlay.SHOP_VIEW_RECT, ShopOverlay.CARD_SIZE, Vector2(-1, -1),
				1.0, Callable(overlay, "_draw_module_art_on"))
			var drawn := 0
			for draw_value in card_recorder.draws:
				var draw := draw_value as Dictionary
				if not card_rect.has_point(draw["position"] as Vector2):
					continue
				drawn += 1
				if not card_tile.grow(0.5).encloses(_draw_record_bounds(draw)):
					all_types_ok = false
			if drawn == 0:
				all_types_ok = false
	_check("boutique : aperçus de tous les types contenus dans la vignette",
		all_types_missing == 0 and all_types_ok,
		"%d type(s) sans module, art %s" % [all_types_missing,
			"OK" if all_types_ok else "hors vignette"])
	overlay.set("_drag_active", false)
	overlay.set("drag_index", -1)
	overlay.free()
	_end()


func _test_shop_module_panel() -> void:
	## La boutique remplace l'ancien HUD portrait + description par un panneau
	## d'information du module, sans photo de personne, avec les mêmes textes.
	_start("panneau module boutique")
	var state := ShipState.create_default()
	state.crystals = 1234
	var screen := _instantiate("shop", state)
	if screen == null:
		_check("écran boutique construit", false)
		_end()
		return
	var base_view = screen.get("_base_view")
	var hidden_names: PackedStringArray = base_view.get("hidden_names") \
		if base_view != null else PackedStringArray()
	var portrait_animation := _find_animation_by_texture(
		DataStore.get_scene("shop"), "texture_166")
	_check("boutique : ancien HUD portrait + description masqué",
		hidden_names.has("descFrame") and portrait_animation == 166,
		"%s / portrait=%d" % [hidden_names, portrait_animation])
	_check("boutique : bouton restaurer les achats masqué",
		hidden_names.has("restoreBtn") and hidden_names.has("defaultAcceptor")
		and hidden_names.has("trash") and hidden_names.has("crystallsCounter"),
		str(hidden_names))
	var base_shifts: Dictionary = base_view.get("node_shifts") \
		if base_view != null else {}
	var hidden_self: PackedInt32Array = base_view.get("hidden_self_animations") \
		if base_view != null else PackedInt32Array()
	_check("boutique : icône VENDRE du décor masquée",
		hidden_self.has(SHOP_GEOMETRY.TRASH_ICON_ANIMATION), str(hidden_self))
	_check("boutique : panneau d'information ne masque pas VENDRE",
		SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
			<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0 <= ShopOverlay.TRASH_RECT.position.x
		and is_equal_approx(float(base_shifts.get("trash", 0.0)), SHOP_GEOMETRY.SELL_SHIFT)
		and not base_shifts.has("defaultAcceptor"),
		"%s / cadre %.1f / %s / %s" % [SHOP_GEOMETRY.MODULE_PANEL_RECT,
			SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT,
			ShopOverlay.TRASH_RECT, base_shifts])
	var layout = SHOP_HUD_LAYOUT.new()
	layout.call("_ensure_backdrop")
	var backdrop = layout.get("_backdrop")
	var preview_hidden: PackedStringArray = backdrop.get("hidden_names") \
		if backdrop != null else PackedStringArray()
	var preview_hidden_self: PackedInt32Array = backdrop.get("hidden_self_animations") \
		if backdrop != null else PackedInt32Array()
	var preview_shifts: Dictionary = backdrop.get("node_shifts") \
		if backdrop != null else {}
	layout.free()
	_check("boutique : aperçu éditeur masque aussi highlight et descFrame",
		preview_hidden.has("highlight") and preview_hidden.has("descFrame")
		and preview_hidden_self.has(SHOP_GEOMETRY.TRASH_ICON_ANIMATION)
		and is_equal_approx(float(preview_shifts.get("trash", 0.0)), SHOP_GEOMETRY.SELL_SHIFT),
		"%s / %s / %s" % [preview_hidden, preview_hidden_self, preview_shifts])
	var overlay = screen.get("overlay")
	if overlay == null:
		_check("overlay boutique présent", false)
		_release(screen)
		_end()
		return
	var items: Array = overlay.get("items")
	if items.is_empty():
		_check("boutique : cartes présentes", false)
		_release(screen)
		_end()
		return
	overlay.set("selected_index", 0)
	overlay.set("_inventory_selected_id", "")
	var recorder := DrawRecorder.new()
	overlay.call("_draw_description", recorder)
	var panel_rect: Rect2 = SHOP_GEOMETRY.MODULE_PANEL_RECT
	var panel_drawn := false
	for rect_value in recorder.rects:
		var entry := rect_value as Dictionary
		if bool(entry.get("filled", false)) \
				and (entry.get("rect", Rect2()) as Rect2) == panel_rect:
			panel_drawn = true
			break
	_check("boutique : nouveau panneau dessiné à la place de l'ancien HUD",
		panel_drawn, str(panel_rect))
	var item: Dictionary = items[0]
	var short_name := str(item.get("shortName", ""))
	var expected_hint := str(overlay.call("_shop_hint", item))
	var price_label := DataStore.get_text("UI_SHOP_STAT_PRICE", "default")
	var price_value := str(int(item.get("price", 0)))
	var title_found := false
	var hint_found := false
	var price_found := false
	var price_value_found := false
	for string_value in recorder.strings:
		var entry := string_value as Dictionary
		var value := str(entry.get("text", ""))
		if not short_name.is_empty() and value.contains(short_name):
			title_found = true
		if value == expected_hint:
			hint_found = true
		if value == price_label:
			price_found = true
		if value == price_value:
			price_value_found = true
	_check("boutique : titre, statistiques et aide du module conservés",
		title_found and hint_found and price_found and price_value_found,
		"%s / %s / %s / %s" % [title_found, hint_found, price_found,
			price_value_found])
	var art_drawn := false
	for draw_value in recorder.draws:
		var draw := draw_value as Dictionary
		var position: Vector2 = draw.get("position", Vector2.ZERO)
		if SHOP_GEOMETRY.MODULE_ART_RECT.grow(0.5).has_point(position):
			art_drawn = true
			break
	_check("boutique : art du module dans la vignette du panneau", art_drawn)
	overlay.set("selected_index", -1)
	overlay.set("_inventory_selected_id", "")
	var empty_recorder := DrawRecorder.new()
	overlay.call("_draw_description", empty_recorder)
	var empty_texts: Array = []
	for string_value in empty_recorder.strings:
		empty_texts.append(str((string_value as Dictionary).get("text", "")))
	_check("boutique : panneau vide garde les deux textes d'aide",
		empty_texts.has(DataStore.get_text("UI_SHOP_SELECT_MODULE", "default"))
		and empty_texts.has(DataStore.get_text("UI_SHOP_BUY_OR_DRAG", "default")),
		str(empty_texts))
	_release(screen)
	_end()


func _draw_record_bounds(draw: Dictionary) -> Rect2:
	var rect: Rect2 = draw["rect"]
	var scale_value: Vector2 = draw["scale"]
	var rotation := float(draw["rotation"])
	var center: Vector2 = draw["position"]
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)]:
		var point: Vector2 = center + ((corner as Vector2) * scale_value).rotated(rotation)
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	return Rect2(minimum, maximum - minimum)


func _drawn_bounds(draw: Dictionary) -> Rect2:
	## Emprise réellement peinte par un dessin de `_draw_alien_body` : pour le
	## corps, `opaque_rect` dans le canevas logique (décalé, pas centré) ; pour
	## les pièces 42/40 sans méta opaque, leur canevas logique entier, tourné
	## et mis à l'échelle signée.
	var texture := draw.get("texture", null) as Texture2D
	if texture == null:
		return Rect2()
	var natural := HangarAssets.display_size(texture)
	if natural.x <= 0.0 or natural.y <= 0.0:
		return Rect2()
	var opaque_rect := Rect2(Vector2.ZERO, natural)
	if texture.has_meta("opaque_rect"):
		opaque_rect = texture.get_meta("opaque_rect")
	elif texture.has_meta("opaque_size"):
		var opaque: Vector2 = texture.get_meta("opaque_size")
		if opaque.x > 0.0 and opaque.y > 0.0:
			opaque_rect = Rect2((natural - opaque) * 0.5, opaque)
	var draw_scale: Vector2 = draw.get("scale", Vector2.ONE)
	var rotation := float(draw.get("rotation", 0.0))
	var position_value: Vector2 = draw.get("position", Vector2.ZERO)
	var cos_r := cos(rotation)
	var sin_r := sin(rotation)
	var min_point := Vector2(INF, INF)
	var max_point := Vector2(-INF, -INF)
	var corners := [
		opaque_rect.position,
		Vector2(opaque_rect.end.x, opaque_rect.position.y),
		opaque_rect.end,
		Vector2(opaque_rect.position.x, opaque_rect.end.y),
	]
	for corner_value in corners:
		var local: Vector2 = (corner_value - natural * 0.5) * draw_scale
		var point := position_value + Vector2(
			cos_r * local.x - sin_r * local.y,
			sin_r * local.x + cos_r * local.y)
		min_point = Vector2(minf(min_point.x, point.x), minf(min_point.y, point.y))
		max_point = Vector2(maxf(max_point.x, point.x), maxf(max_point.y, point.y))
	return Rect2(min_point, max_point - min_point)


func _arm_draws_match(appearance: Dictionary, recorder: DrawRecorder,
		body_draw: Dictionary) -> bool:
	## Confronte les dessins de `_draw_alien_body` au gabarit brut : chaque
	## bras porte sa chaîne complète Data/objects.json (racine orbitale 20,
	## reflet, pièces 42/40, frame de main), les paires sont dessinées en ordre
	## inverse (reflet puis original) et le corps, dernier enfant d'alien_B,
	## arrive en dernier.
	var arms: Array = appearance.get("arms", [])
	if arms.is_empty() or recorder.draws.is_empty():
		return false
	var body_texture: Variant = appearance.get("texture", null)
	if body_draw.is_empty() or body_draw.get("texture", null) != body_texture:
		return false
	if recorder.draws[recorder.draws.size() - 1].get("texture", null) != body_texture:
		return false
	var templates: Array = []
	for arm_value in arms:
		var arm: Dictionary = arm_value
		var variant := str(arm.get("variant", ""))
		var template := DataStore.get_object(variant)
		if template.is_empty() or not _chain_matches_object(
				arm.get("chain", {}) as Dictionary, template, true, arm):
			return false
		var hand_frame := int(arm.get("handFrame", -1))
		if hand_frame < 0 or hand_frame > 1:
			return false
		templates.append(template)
	var expected: Array = []
	var expected_frame := -1
	for arm_index in range(arms.size() - 1, -1, -1):
		var arm: Dictionary = arms[arm_index]
		var template: Dictionary = templates[arm_index]
		var hand_frame := int(arm.get("handFrame", 0))
		if expected_frame < 0:
			expected_frame = hand_frame
		elif expected_frame != hand_frame:
			return false
		for mirrored in [true, false]:
			_expected_arm_draws(template, mirrored, Vector2.ZERO, 0.0, 1.0,
				true, arm, hand_frame, expected)
	if expected.is_empty() or recorder.draws.size() - 1 != expected.size():
		return false
	# Les dessins attendus sont dans le repère local du clip corps (origine
	# au centre de son canevas logique, comme MDisplayObject) : les ramener à
	# l'écran avec l'échelle de la ligne et le centre du dessin du corps.
	var body_scale_vec: Vector2 = body_draw.get("scale", Vector2.ZERO)
	if body_scale_vec.x <= 0.0 \
			or not is_equal_approx(body_scale_vec.x, body_scale_vec.y) \
			or not is_equal_approx(float(body_draw.get("rotation", 0.0)), 0.0):
		return false
	var body_scale := body_scale_vec.x
	var arm_origin: Vector2 = body_draw.get("position", Vector2.ZERO) as Vector2
	var seen_animations := {}
	for draw_index in range(expected.size()):
		var actual: Dictionary = recorder.draws[draw_index]
		var wanted: Dictionary = expected[draw_index]
		seen_animations[int(wanted.get("animation", 0))] = true
		if actual.get("texture", null) != wanted.get("texture", null):
			return false
		var wanted_position: Vector2 = arm_origin \
			+ (wanted.get("position", Vector2.ZERO) as Vector2) * body_scale
		if (actual.get("position", Vector2.ZERO) as Vector2).distance_to(
				wanted_position) > 0.02:
			return false
		if absf(float(actual.get("rotation", 0.0))
				- float(wanted.get("rotation", 0.0))) > 0.001:
			return false
		var wanted_scale: Vector2 = (wanted.get("scale", Vector2.ZERO) as Vector2) \
			* body_scale
		if ((actual.get("scale", Vector2.ZERO) as Vector2) - wanted_scale).length() > 0.002:
			return false
	# Les pièces réellement dessinées couvrent le cou 42 et la main 40.
	return seen_animations.size() == 2 \
		and seen_animations.has(DETAILS_GEOMETRY.ROW_ARM_HAND_TEXTURE)


func _details_big_arms_ok(appearance: Dictionary, recorder: DrawRecorder,
		body_draw: Dictionary) -> bool:
	## Vérifie la chaîne complète du grand alien : dessins du niveau 30, tirage
	## RNG de _build_big_arms, puis un rendu synthétique des quatre variantes
	## (plusieurs paires, profondeur 3 d'enemyHand_1, ordre reflet/original) et
	## de son emprise dans la ligne.
	_big_arms_reason = "niveau 30 : chaîne, gabarit ou ordre"
	if not _arm_draws_match(appearance, recorder, body_draw):
		return false
	_big_arms_reason = "tirage RNG AS3"
	# Tirage AS3 de _build_big_arms : frame de main, variante rndElement dans
	# l'ordre de Data/objects.json, 1 à 4 paires, échelles et angles.
	var names := DataStore.object_names("alien_arm_")
	if names != ["alien_arm_3", "alien_arm_4", "alien_arm_1", "alien_arm_2"]:
		return false
	var probe := AS3Random.new(1234567)
	var build_rng := AS3Random.new(1234567)
	var expected_hand_frame := probe.g() % 2
	var expected_variant := str(names[int(float(probe.g()) / 117.0) % names.size()])
	var roll := probe.g() % 30
	var expected_count := int(1.4 + float(roll * roll) / 290.0)
	var expected_scale := 0.7 + (float(probe.g() % 200) / 199.0) * 0.3
	var expected_angle := -2.741592653589793 \
		+ (float(probe.g() % 200) / 199.0) * 1.9
	var expected_step := -expected_angle * (0.3 + (float(probe.g() % 200) / 199.0) * 0.5) \
		/ float(expected_count)
	probe.g()  # AlienPart.phaseShift
	var built: Array = EnemyLevelConfig._build_big_arms(build_rng)
	if built.size() != expected_count:
		return false
	for arm_value in built:
		var arm: Dictionary = arm_value
		if str(arm.get("variant", "")) != expected_variant \
				or int(arm.get("handFrame", -1)) != expected_hand_frame \
				or not is_equal_approx(float(arm.get("angle", 0.0)), expected_angle) \
				or not is_equal_approx(float(arm.get("scale", 0.0)), expected_scale):
			return false
		expected_scale *= 0.79
		expected_angle += expected_step
	# Rendu synthétique : les quatre gabarits réels, quatre paires, profondeur 3.
	_big_arms_reason = "rendu synthétique 4 variantes (dont enemyHand_1)"
	var synthetic: Dictionary = appearance.duplicate()
	var synthetic_arms: Array = []
	var variants := ["alien_arm_1", "alien_arm_3", "alien_arm_4", "alien_arm_2"]
	var synthetic_angle := -2.6
	var synthetic_scale := 0.95
	for variant_value in variants:
		var variant := str(variant_value)
		var chain: Dictionary = EnemyLevelConfig._hand_chain(DataStore.get_object(variant))
		if chain.is_empty():
			return false
		chain["x"] = cos(synthetic_angle) * 20.0
		chain["y"] = sin(synthetic_angle) * 20.0
		chain["r"] = synthetic_angle
		chain["scale"] = synthetic_scale
		synthetic_arms.append({"angle": synthetic_angle, "scale": synthetic_scale,
			"variant": variant, "handFrame": 0, "chain": chain})
		synthetic_scale *= 0.79
		synthetic_angle += 0.25
	synthetic["arms"] = synthetic_arms
	var synthetic_recorder := DrawRecorder.new()
	var row_y := DETAILS_GEOMETRY.ROW_FIRST_Y + 2.0 * DETAILS_GEOMETRY.ROW_STEP
	DETAILS_SKIN._draw_alien_body(synthetic_recorder, {"appearance": synthetic}, row_y)
	if synthetic_recorder.draws.is_empty():
		return false
	var synthetic_body: Dictionary = synthetic_recorder.draws[
		synthetic_recorder.draws.size() - 1]
	if not _arm_draws_match(synthetic, synthetic_recorder, synthetic_body):
		return false
	_big_arms_reason = "emprise du rendu synthétique"
	var top := INF
	var bottom := -INF
	var left := INF
	var right := -INF
	for draw_value in synthetic_recorder.draws:
		var bounds := _drawn_bounds(draw_value as Dictionary)
		if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
			continue
		top = minf(top, bounds.position.y)
		bottom = maxf(bottom, bounds.end.y)
		left = minf(left, bounds.position.x)
		right = maxf(right, bounds.end.x)
	if bottom - top > DETAILS_GEOMETRY.ROW_BODY_MAX_HEIGHT + 0.05 \
			or left < DETAILS_GEOMETRY.PANEL_RECT.position.x \
			or right > DETAILS_GEOMETRY.PANEL_RECT.end.x \
				- DETAILS_GEOMETRY.ROW_BODY_RIGHT_MARGIN + 0.05:
		return false
	_big_arms_reason = ""
	return true


func _chain_matches_object(node: Dictionary, template: Dictionary,
		is_root: bool, arm: Dictionary) -> bool:
	## La chaîne normalisée de l'apparence doit être le gabarit Data/objects.json
	## aux attributs par défaut près, seule la racine recevant l'orbite (rayon
	## 20), l'angle et l'échelle de la paire comme dans Galaxy.recreateTextures.
	var attrs: Dictionary = template.get("attrs", {})
	if int(node.get("animation", -1)) != int(attrs.get("animation", -2)):
		return false
	if is_root:
		var angle := float(arm.get("angle", 0.0))
		if not is_equal_approx(float(node.get("x", 0.0)), cos(angle) * 20.0) \
				or not is_equal_approx(float(node.get("y", 0.0)), sin(angle) * 20.0) \
				or not is_equal_approx(float(node.get("r", 0.0)), angle) \
				or not is_equal_approx(float(node.get("scale", 0.0)),
					float(arm.get("scale", 0.0))):
			return false
	else:
		for key in ["x", "y", "r"]:
			if not is_equal_approx(float(node.get(key, 0.0)),
					float(attrs.get(key, 0.0))):
				return false
		if not is_equal_approx(float(node.get("scale", 0.0)),
				float(attrs.get("scale", 1.0))):
			return false
	for key in ["scaleX", "scaleY"]:
		if not is_equal_approx(float(node.get(key, 0.0)),
				float(attrs.get(key, 1.0))):
			return false
	for key in ["midX", "midY"]:
		if not is_equal_approx(float(node.get(key, 0.0)),
				float(attrs.get(key, 0.0))):
			return false
	var node_children: Array = node.get("children", [])
	var template_children: Array = template.get("children", [])
	if node_children.size() != template_children.size():
		return false
	for index in range(template_children.size()):
		if not _chain_matches_object(node_children[index] as Dictionary,
				template_children[index] as Dictionary, false, arm):
			return false
	return true


func _expected_arm_draws(template: Dictionary, mirrored: bool, parent_pos: Vector2,
		parent_rot: float, parent_scale: float, is_root: bool, arm: Dictionary,
		hand_frame: int, out: Array) -> void:
	## Calcul de référence des dessins d'un bras depuis le gabarit brut :
	## MDisplayObject.recalcGlobals, AlienPart.reflect et texture 40 remplacée
	## par la frame de main tirée (42 n'a qu'une frame).
	var attrs: Dictionary = template.get("attrs", {})
	var x := float(attrs.get("x", 0.0))
	var y := float(attrs.get("y", 0.0))
	var r := float(attrs.get("r", 0.0))
	var scale_value := float(attrs.get("scale", 1.0))
	var sx := float(attrs.get("scaleX", 1.0))
	var sy := float(attrs.get("scaleY", 1.0))
	var mx := float(attrs.get("midX", 0.0))
	var my := float(attrs.get("midY", 0.0))
	if is_root:
		var angle := float(arm.get("angle", 0.0))
		x = cos(angle) * 20.0
		y = sin(angle) * 20.0
		r = angle
		scale_value = float(arm.get("scale", 1.0))
	if mirrored:
		y = -y
		r = -r
		sy = -sy
		my = -my
	var parent_cos := cos(parent_rot)
	var parent_sin := sin(parent_rot)
	var g_pos := parent_pos + Vector2(
		parent_cos * x - parent_sin * y,
		parent_sin * x + parent_cos * y) * parent_scale
	var g_rot := parent_rot + r
	var g_scale := parent_scale * scale_value
	var anim := int(attrs.get("animation", 0))
	var frame := hand_frame if anim == 40 else 0
	var piece := HangarAssets.texture(anim, frame)
	if piece != null:
		var natural := HangarAssets.display_size(piece)
		if natural.x > 0.0 and natural.y > 0.0:
			# MDisplayObject : canevas power-of-two centré à (midX, midY), PNG
			# HD calé en haut à gauche dedans (rect de Data/textures.json) ;
			# scaleX/scaleY n'étirent que la texture, pas les enfants.
			var canvas_rect: Dictionary = DataStore.get_texture(anim).get("rect", {})
			var canvas := Vector2(float(canvas_rect.get("w", 0.0)),
				float(canvas_rect.get("h", 0.0)))
			if canvas.x <= 0.0 or canvas.y <= 0.0:
				canvas = natural
			var local_center := Vector2(
				mx + sx * (natural.x - canvas.x) * 0.5,
				my + sy * (natural.y - canvas.y) * 0.5)
			var cos_r := cos(g_rot)
			var sin_r := sin(g_rot)
			out.append({
				"texture": piece,
				"animation": anim,
				"position": g_pos + Vector2(
					cos_r * local_center.x - sin_r * local_center.y,
					sin_r * local_center.x + cos_r * local_center.y) * g_scale,
				"rotation": g_rot,
				"scale": Vector2(g_scale * sx, g_scale * sy),
			})
	for child in template.get("children", []):
		if typeof(child) == TYPE_DICTIONARY:
			_expected_arm_draws(child as Dictionary, mirrored, g_pos, g_rot,
				g_scale, false, arm, hand_frame, out)


func _ux_placeholders(regex: RegEx, text: String) -> Array:
	var result: Array = []
	for found in regex.search_all(text):
		result.append(found.get_string())
	result.sort()
	return result


func _test_ux_texts() -> void:
	_start("textes UX")
	var keys := UX_TEXTS.keys()
	_check("textes UX : 101 clés exactement", keys.size() == 101, str(keys.size()))
	var aligned := true
	var non_empty := true
	var placeholders_ok := true
	var regex := RegEx.new()
	regex.compile("%[dsf]")
	for language in ["default", "fr", "ru"]:
		var table := UX_TEXTS.entries_for(language)
		if table.size() != keys.size():
			aligned = false
		for key_value in keys:
			var key := str(key_value)
			var value := str(table.get(key, ""))
			if value.is_empty():
				non_empty = false
			if _ux_placeholders(regex, value) != _ux_placeholders(regex, UX_TEXTS.t(key, "default")):
				placeholders_ok = false
	_check("textes UX : trois langues alignées", aligned)
	_check("textes UX : traductions non vides", non_empty)
	_check("textes UX : marqueurs de format alignés", placeholders_ok)
	_check("textes UX : FR et RU diffèrent de l'anglais",
		UX_TEXTS.t("UX_TUT_NEXT", "fr") != UX_TEXTS.t("UX_TUT_NEXT", "default")
		and UX_TEXTS.t("UX_TUT_NEXT", "ru") != UX_TEXTS.t("UX_TUT_NEXT", "default"))
	# Infobulles : 4 champs non vides dans les trois langues.
	var previous_language := Localizer.language
	var tips_ok := true
	var tip_keys := UX_TOOLTIPS.keys()
	for language in ["default", "fr", "ru"]:
		Localizer._apply(language, false)
		for key_value in tip_keys:
			var tip: Dictionary = UX_TOOLTIPS.get_tip(str(key_value))
			for field in ["title", "use", "when", "gain"]:
				if str(tip.get(field, "")).is_empty():
					tips_ok = false
	Localizer._apply(previous_language, false)
	_check("infobulles : 17 clés complètes en EN/FR/RU", tip_keys.size() == 17 and tips_ok, str(tip_keys.size()))
	# Chaque clé déclarée est référencée par un script UX (ou générée par
	# les boucles d'infobulles).
	var sources := [
		"res://scripts/ux/ux_texts.gd", "res://scripts/ux/ux_state.gd",
		"res://scripts/ux/guide_model.gd", "res://scripts/ux/tooltip_catalog.gd",
		"res://scripts/ux/ux_kit.gd", "res://scripts/ux/ux_theme.gd",
		"res://scripts/ux/tutorial_overlay.gd",
		"res://scripts/hangar/container_popup.gd",
	]
	var key_regex := RegEx.new()
	key_regex.compile("\"UX_[A-Z0-9_]+\"")
	var referenced := {}
	for path in sources:
		var source := FileAccess.get_file_as_string(path)
		for result in key_regex.search_all(source):
			var found := result.get_string()
			referenced[found.substr(1, found.length() - 2)] = true
	for key_value in tip_keys:
		var upper := str(key_value).to_upper()
		for suffix in ["TITLE", "USE", "WHEN", "GAIN"]:
			referenced["UX_TIP_%s_%s" % [upper, suffix]] = true
	var key_set := {}
	for key_value in keys:
		key_set[str(key_value)] = true
	var unknown: Array = []
	var unreferenced: Array = []
	for key in referenced.keys():
		if not key_set.has(str(key)):
			unknown.append(str(key))
	for key in key_set.keys():
		if not referenced.has(key):
			unreferenced.append(str(key))
	_check("textes UX : toutes les clés appelées existent",
		unknown.is_empty() and unreferenced.is_empty(),
		"inconnues : %s, non référencées : %s" % [str(unknown), str(unreferenced)])
	_end()


func _test_ux_guide_model() -> void:
	_start("modèle UX")
	var state := ShipState.create_default()
	var badges: Dictionary = UX_GUIDE.hangar_badges(state)
	_check("badges : faille à découvrir au départ", badges.has("farm")
		and not badges.has("ship_upgrade") and not badges.has("shop") and not badges.has("craft"))
	state.crystals = 100
	badges = UX_GUIDE.hangar_badges(state)
	var seen_all: Array = []
	for pair_value in state.unlocked_modules:
		if typeof(pair_value) == TYPE_ARRAY and (pair_value as Array).size() >= 2:
			seen_all.append("%d-%d" % [int(pair_value[0]), int(pair_value[1])])
	var seen_badges: Dictionary = UX_GUIDE.hangar_badges(state, seen_all)
	ProgressRules.unlock_module(state, 10, 2)
	var new_badges: Dictionary = UX_GUIDE.hangar_badges(state, seen_all)
	var overlay := HangarOverlay.new()
	overlay.state = state
	UxState.reset_memory()
	UxState.shop_seen = seen_all.duplicate()
	var overlay_new: Dictionary = overlay.hangar_badges()
	UxState.mark_shop_seen_up_to(10, 2)
	var overlay_seen: Dictionary = overlay.hangar_badges()
	overlay.free()
	_check("100 cristaux : amélioration et boutique signalées",
		badges.has("ship_upgrade") and badges.has("shop")
		and not seen_badges.has("shop") and new_badges.has("shop")
		and overlay_new.has("shop") and not overlay_seen.has("shop"))
	state.engineers = 4
	state.crystals_r = 1
	state.crystals_g = 1
	state.crystals_b = 1
	badges = UX_GUIDE.hangar_badges(state)
	_check("atelier prêt : badge atelier", badges.has("craft"))
	state.farm_runs = 1
	badges = UX_GUIDE.hangar_badges(state)
	_check("faille jouée : badge retiré", not badges.has("farm"))
	_check("badges sans état", UX_GUIDE.hangar_badges(null).is_empty())
	_check("tutoriel : 7 ou 8 étapes hangar",
		UX_GUIDE.tutorial_steps("hangar", false).size() == 7
		and UX_GUIDE.tutorial_steps("hangar", true).size() == 8
		and UX_GUIDE.tutorial_steps("inconnu", false).is_empty())
	_check("infobulles : 17 clés", UX_GUIDE.tooltip_keys().size() == 17)
	_end()


func _test_ux_state_and_tutorial_flow() -> void:
	_start("état UX et tutoriel")
	UxState.reset_memory()
	UxState.mark_shop_seen([[10, 1]])
	UxState.mark_shop_seen_up_to(15, 2)
	_check("départ : tutoriel du hangar à voir", UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_HANGAR
		and UxState.tutorial_step == 0
		and UxState.is_shop_seen(10, 1) and UxState.is_shop_seen(15, 2)
		and not UxState.is_shop_seen(15, 3))
	UxState.set_tutorial_step(2)
	_check("étape de tutoriel enregistrée", UxState.tutorial_step == 2)
	UxState.set_tutorial_step(6)
	var stage_after_hangar := UxState.advance_tutorial(7)
	_check("fin du hangar : tutoriel terminé", stage_after_hangar == UxState.STAGE_DONE
		and UxState.tutorial_done and not UxState.tutorial_active())
	UxState.reset_memory()
	UxState.skip_tutorial()
	_check("passer le tutoriel : inactif", not UxState.tutorial_active()
		and UxState.tutorial_skipped and not UxState.tutorial_done
		and not UxState.is_shop_seen(10, 1))
	UxState.reset_memory()
	_check("réinitialisation : tutoriel du hangar à revoir", UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_HANGAR and UxState.tutorial_step == 0)
	# Persistance dans un fichier de test dédié (jamais le fichier réel).
	var path := "user://ux_state_test.json"
	UxState.tutorial_done = true
	UxState.tutorial_skipped = false
	UxState.tutorial_stage = UxState.STAGE_DONE
	UxState.tutorial_step = 0
	UxState.shop_seen = ["10-1", "15-2"]
	var saved := UxState.save_to(path)
	UxState.reset_memory()
	var loaded := UxState.load_from(path)
	_check("état UX : sauvegarde et relecture", saved and loaded and UxState.tutorial_done
		and UxState.tutorial_stage == UxState.STAGE_DONE
		and UxState.is_shop_seen(10, 1) and UxState.is_shop_seen(15, 2))
	_check("état UX : écriture atomique sans .tmp restant",
		FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".tmp"))
	UxState.tutorial_step = 3
	var resaved := UxState.save_to(path)
	var backup_data: Variant = null
	if FileAccess.file_exists(path + ".bak"):
		backup_data = JSON.parse_string(FileAccess.get_file_as_string(path + ".bak"))
	var current_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check("état UX : ancien état conservé en .bak",
		resaved and typeof(backup_data) == TYPE_DICTIONARY
		and int((backup_data as Dictionary).get("tutorialStep", -1)) == 0
		and bool((backup_data as Dictionary).get("tutorialDone", false))
		and typeof(current_data) == TYPE_DICTIONARY
		and int((current_data as Dictionary).get("tutorialStep", -1)) == 3
		and not FileAccess.file_exists(path + ".tmp"))
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(App.absolute_path(path + suffix))
	# Branche d'échec : si le remplacement échoue, la cible reste intacte.
	var fail_path := "user://ux_atomic_fail_test.json"
	var fail_backup := fail_path + ".bak"
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(fail_path + suffix) \
				or DirAccess.dir_exists_absolute(App.absolute_path(fail_path + suffix)):
			DirAccess.remove_absolute(App.absolute_path(fail_path + suffix))
	var fail_file := FileAccess.open(fail_path, FileAccess.WRITE)
	if fail_file != null:
		fail_file.store_string("{\"keep\":true}\n")
		fail_file.close()
	var backup_blocked := DirAccess.make_dir_absolute(
		App.absolute_path(fail_backup)) == OK
	var failed_write := App.write_text_atomic(fail_path, "{\"keep\":false}\n")
	var kept_text := ""
	if FileAccess.file_exists(fail_path):
		kept_text = FileAccess.get_file_as_string(fail_path)
	_check("écriture atomique : échec de renommage sans perte de la cible",
		backup_blocked and not failed_write and kept_text == "{\"keep\":true}\n"
		and not FileAccess.file_exists(fail_path + ".tmp"))
	if DirAccess.dir_exists_absolute(App.absolute_path(fail_backup)):
		DirAccess.remove_absolute(App.absolute_path(fail_backup))
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(fail_path + suffix):
			DirAccess.remove_absolute(App.absolute_path(fail_path + suffix))
	# Migration : un ancien état bloqué sur le tableau de bord repart au hangar.
	var legacy_path := "user://ux_state_legacy_test.json"
	var legacy_file := FileAccess.open(legacy_path, FileAccess.WRITE)
	if legacy_file != null:
		legacy_file.store_string(JSON.stringify({
			"schema": "gs3.ux/1",
			"welcomeSeen": true,
			"tutorialDone": false,
			"tutorialSkipped": false,
			"tutorialStage": "dashboard",
			"tutorialStep": 2,
		}))
		legacy_file.close()
	UxState.reset_memory()
	var legacy_loaded := UxState.load_from(legacy_path)
	_check("état UX : ancien tableau de bord migré vers le hangar",
		legacy_loaded and UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_HANGAR and UxState.tutorial_step == 0
		and not UxState.is_shop_seen(10, 1))
	if FileAccess.file_exists(legacy_path):
		DirAccess.remove_absolute(App.absolute_path(legacy_path))
	# Cohérence : une étape terminée sans drapeau done reste terminée.
	var done_path := "user://ux_state_done_test.json"
	var done_file := FileAccess.open(done_path, FileAccess.WRITE)
	if done_file != null:
		done_file.store_string(JSON.stringify({
			"schema": "gs3.ux/2",
			"tutorialDone": false,
			"tutorialSkipped": true,
			"tutorialStage": "done",
			"tutorialStep": 3,
		}))
		done_file.close()
	UxState.reset_memory()
	var done_loaded := UxState.load_from(done_path)
	_check("état UX : étape done normalisée", done_loaded and UxState.tutorial_done
		and not UxState.tutorial_skipped and not UxState.tutorial_active()
		and UxState.tutorial_stage == UxState.STAGE_DONE and UxState.tutorial_step == 0)
	if FileAccess.file_exists(done_path):
		DirAccess.remove_absolute(App.absolute_path(done_path))
	_check("état UX : fichier réel protégé en mode test", not UxState.save_state())
	var reloaded := UxState.load_state()
	_check("état UX : load_state test remet à zéro", not reloaded
		and UxState.tutorial_active() and UxState.tutorial_stage == UxState.STAGE_HANGAR)
	UxState.reset_memory()
	_end()


func _test_ux_screens() -> void:
	_start("écrans UX")
	UxState.reset_memory()
	var state := ShipState.create_default()
	# Surcouche de tutoriel : étapes, cible, clavier, boutons.
	var tutorial := UX_TUTORIAL.new()
	var steps := UX_GUIDE.tutorial_steps("hangar", false)
	var rects := {"grid": Rect2(16, 96, 300, 280), "store": Rect2(0, 18, 180, 347),
		"ship_upgrade": Rect2(330, 360, 140, 40),
		"launch": Rect2(650, 400, 150, 50)}
	tutorial.call("setup", steps, rects, 0, true)
	var tut_signals := {"step": -1, "finished": false, "skipped": false, "target": ""}
	tutorial.step_changed.connect(func(index: int) -> void: tut_signals["step"] = index)
	tutorial.finished.connect(func() -> void: tut_signals["finished"] = true)
	tutorial.skipped.connect(func() -> void: tut_signals["skipped"] = true)
	tutorial.target_clicked.connect(func(id: String) -> void: tut_signals["target"] = id)
	_check("tutoriel : première étape et cible", str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_module"
		and (tutorial.call("button_rects") as Dictionary)["target"] == rects["store"])
	var tut_next := tutorial.call("next_button") as Button
	var tut_skip := tutorial.call("skip_button") as Button
	var tut_lang := tutorial.call("language_button") as Button
	_check("tutoriel : boutons natifs Suivant / Passer / Langue", tut_next != null and tut_skip != null
		and tut_lang != null and tut_next.text == UX_TEXTS.t("UX_TUT_NEXT")
		and tut_skip.text == UX_TEXTS.t("UX_TUT_SKIP")
		and tut_lang.text == UX_TEXTS.format("UX_TUT_LANGUAGE", [Localizer.label()]))
	if tut_next != null:
		tut_next.pressed.emit()
	_check("tutoriel : Suivant avance d'une étape", int(tut_signals["step"]) == 1)
	tutorial.call("handle_key", KEY_ENTER)
	_check("tutoriel : Entrée avance",
		str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_map")
	tutorial.call("_on_target")
	_check("tutoriel : clic sur la cible signalé et étape suivante",
		str(tut_signals["target"]) == "hangar_map"
		and str((tutorial.call("current_step") as Dictionary).get("id", "")) == "hangar_shop")
	tutorial.call("setup", steps, rects, steps.size() - 1, true)
	_check("tutoriel : dernière étape, bouton Ouvrir la carte", tut_next != null
		and tut_next.text == UX_TEXTS.t("UX_TUT_OPEN_MAP"))
	if tut_next != null:
		tut_next.pressed.emit()
	_check("tutoriel : fin signalée", bool(tut_signals["finished"]))
	tutorial.call("handle_key", KEY_ESCAPE)
	_check("tutoriel : Échap passe", bool(tut_signals["skipped"]))
	tutorial.call("setup", steps, rects, 0, true)
	var hidden_step := str((tutorial.call("current_step") as Dictionary).get("id", ""))
	var hidden_key := InputEventKey.new()
	hidden_key.keycode = KEY_ENTER
	hidden_key.pressed = true
	tutorial.call("_unhandled_key_input", hidden_key)
	_check("tutoriel hors de l'arbre : touche ignorée",
		str((tutorial.call("current_step") as Dictionary).get("id", "")) == hidden_step)
	tutorial.free()
	# Tutoriel actif : surcouche présente sur le hangar.
	UxState.reset_memory()
	var hangar_tutorial := _instantiate("hangar", state, {"renderMode": false})
	if hangar_tutorial != null:
		var hangar_tut = hangar_tutorial.call("get_tutorial_overlay")
		_check("hangar : tutoriel superposé au premier lancement", hangar_tut != null
			and int(hangar_tut.call("step_count")) == 7)
		var hangar_rects: Dictionary = hangar_tutorial.call("_tutorial_rects")
		_check("hangar : cibles du tutoriel présentes", hangar_rects.has("store")
			and hangar_rects.has("ship_upgrade") and hangar_rects.has("launch"))
		var hangar_overlay = hangar_tutorial.get("overlay")
		if hangar_overlay != null:
			hangar_overlay.call("_tutorial_select_module")
			_check("hangar : cible stock sélectionne un vrai module",
				hangar_overlay.call("selected_module") != null)
		UxState.skip_tutorial()
		hangar_tutorial.call("_sync_tutorial")
		_check("hangar : Passer retire la surcouche", hangar_tutorial.call("get_tutorial_overlay") == null)
		_release(hangar_tutorial)
	UxState.reset_memory()
	_end()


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


func _test_selection_complete() -> void:
	## Chaque écran jouable doit se piloter au clavier, à la manette et au
	## tactile (ou à la souris), avec un focus visible et un retour B/Échap.
	_start("sélection complète")

	# Tutoriel : tactile, clavier/manette, focus.
	var tutorial := UX_TUTORIAL.new()
	var steps := UX_GUIDE.tutorial_steps("hangar", false)
	var rects := {"grid": Rect2(16, 96, 300, 280),
		"ship_upgrade": Rect2(330, 360, 140, 40), "launch": Rect2(650, 400, 150, 50)}
	tutorial.call("setup", steps, rects, 0, false)
	var tut_events := {"step": 0, "skipped": 0}
	tutorial.step_changed.connect(func(index: int) -> void: tut_events["step"] = index)
	tutorial.skipped.connect(func() -> void: tut_events["skipped"] = int(tut_events["skipped"]) + 1)
	var tut_rects: Dictionary = tutorial.call("button_rects")
	var next_rect: Rect2 = tut_rects["next"]
	_check("tutoriel : toucher Suivant avance",
		tutorial.call("handle_touch", next_rect.get_center()) and int(tut_events["step"]) == 1)
	_check("tutoriel : manette A valide le focus",
		tutorial.call("handle_pad_button", JOY_BUTTON_A) and int(tut_events["step"]) == 2)
	var tut_focus_before: String = str(tutorial.call("_current_focus_key"))
	_check("tutoriel : croix change le focus",
		tutorial.call("handle_pad_button", JOY_BUTTON_DPAD_RIGHT)
		and str(tutorial.call("_current_focus_key")) != tut_focus_before)
	_check("tutoriel : manette B passe",
		tutorial.call("handle_pad_button", JOY_BUTTON_B) and int(tut_events["skipped"]) == 1)
	var skip_rect: Rect2 = (tutorial.call("button_rects") as Dictionary)["skip"]
	_check("tutoriel : toucher Passer",
		tutorial.call("handle_touch", skip_rect.get_center()) and int(tut_events["skipped"]) == 2)
	tutorial.free()

	# Pause : flèches et manette A/B.
	var game_screen := GameScreen.new()
	var pause_stage := Control.new()
	pause_stage.size = Vector2(App.STAGE_SIZE)
	game_screen.add_child(pause_stage)
	game_screen.set("_stage", pause_stage)
	game_screen.call("_build_pause_layer")
	game_screen.set("_paused", true)
	_check("pause : flèche bas change le focus",
		game_screen.call("_handle_pause_key", _nav_key(KEY_DOWN)))
	_check("pause : manette B reprend",
		game_screen.call("_handle_pause_joy_button", JOY_BUTTON_B)
		and not bool(game_screen.get("_paused")))
	game_screen.set("_paused", true)
	_check("pause : manette A valide Reprendre",
		game_screen.call("_handle_pause_joy_button", JOY_BUTTON_A)
		and not bool(game_screen.get("_paused")))
	game_screen.free()

	# Accueil : Tab parcourt le focus.
	var menu_screen := _instantiate("main_menu", ShipState.create_default())
	var menu_overlay = menu_screen.get("overlay") if menu_screen != null else null
	_check("accueil : overlay présent", menu_overlay != null)
	if menu_overlay != null:
		menu_overlay.set("_hover_key", "")
		menu_overlay.call("_gui_input", _nav_key(KEY_TAB))
		_check("accueil : Tab sélectionne un bouton",
			not str(menu_overlay.get("_hover_key")).is_empty())
	_release(menu_screen)

	# Boutique : clavier, manette, focus visible, fermeture, langue.
	var shop_screen := _instantiate("shop", ShipState.create_default())
	var shop_overlay = shop_screen.get("overlay") if shop_screen != null else null
	_check("boutique : overlay présent", shop_overlay != null)
	if shop_overlay != null:
		var shop_back := {"count": 0}
		shop_overlay.back_requested.connect(func() -> void:
			shop_back["count"] = int(shop_back["count"]) + 1)
		_check("boutique : clavier navigue",
			shop_overlay.call("_handle_key", _nav_key(KEY_TAB)))
		_check("boutique : manette navigue",
			shop_overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_RIGHT))
		_check("boutique : focus visible", bool(shop_overlay.get("_focus_visible")))
		var shop_inventory: Array = shop_overlay.call("_inventory_modules")
		if not shop_inventory.is_empty():
			shop_overlay.set("mouse_position", shop_overlay.call("_inventory_slot_center", 0))
			shop_overlay.call("_set_focus", "inv:" + (shop_inventory[0] as ShipModule).id)
			shop_overlay.set("_focus_visible", true)
			var focus_recorder := DrawRecorder.new()
			shop_overlay.call("_paint_focus", focus_recorder)
			var focused_inventory := str(shop_overlay.get("_inventory_selected_id"))
			shop_overlay.set("_focus_key", "trash")
			var trash_recorder := DrawRecorder.new()
			shop_overlay.call("_paint_focus", trash_recorder)
			_check("boutique : survol souris ignoré et aucun anneau décalé pendant le focus inventaire",
				shop_overlay.call("_inventory_hover_module") == null
				and focused_inventory == (shop_inventory[0] as ShipModule).id
				and focus_recorder.rects.is_empty()
				and trash_recorder.rects.is_empty())
		_check("boutique : Échap ferme",
			shop_overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
			and int(shop_back["count"]) == 1)
		_check("boutique : B ferme",
			shop_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(shop_back["count"]) == 2)
	var live_shop := ShopOverlay.new()
	live_shop.call("_ready")
	_check("boutique : langue connectée",
		Localizer.language_changed.is_connected(
			Callable(live_shop, "_on_language_changed")))
	live_shop.free()
	_release(shop_screen)

	# Atelier : focus initial, navigation, B retour, langue.
	var craft_state := ShipState.create_default()
	craft_state.engineers = 4
	craft_state.crystals_r = 2
	craft_state.crystals_g = 2
	craft_state.crystals_b = 2
	var craft_screen := _instantiate("craft", craft_state)
	var craft_overlay = craft_screen.get("overlay") if craft_screen != null else null
	_check("atelier : overlay présent", craft_overlay != null)
	if craft_overlay != null:
		var craft_focus_before: String = str(craft_overlay.call("focus_key"))
		_check("atelier : focus initial",
			not craft_focus_before.is_empty()
			and (craft_overlay.call("focus_rect") as Rect2).size.x > 0.0)
		_check("atelier : Tab change le focus",
			craft_overlay.call("_handle_key", _nav_key(KEY_TAB))
			and str(craft_overlay.call("focus_key")) != craft_focus_before)
		_check("atelier : manette navigue",
			craft_overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_DOWN))
		var craft_back := {"count": 0}
		craft_overlay.back_requested.connect(func() -> void:
			craft_back["count"] = int(craft_back["count"]) + 1)
		_check("atelier : B retour",
			craft_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(craft_back["count"]) == 1)
	var live_craft := CraftOverlay.new()
	live_craft.call("_ready")
	_check("atelier : langue connectée",
		Localizer.language_changed.is_connected(
			Callable(live_craft, "_on_language_changed")))
	live_craft.free()
	_release(craft_screen)

	# Réglages : navigation, confirmation OUI/NON, retour.
	var settings_screen := _instantiate("settings", ShipState.create_default())
	var settings_overlay = settings_screen.get("overlay") if settings_screen != null else null
	_check("réglages : overlay présent", settings_overlay != null)
	if settings_overlay != null:
		settings_overlay.call("_move_focus", 1)
		_check("réglages : focus visible", bool(settings_overlay.get("_focus_visible")))
		settings_overlay.set("_focus_key", "reset")
		settings_overlay.call("_confirm_focus")
		_check("réglages : confirmation OUI/NON ouverte",
			bool(settings_overlay.get("show_confirm"))
			and str(settings_overlay.get("_focus_key")) == "yes")
		settings_overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
		_check("réglages : Échap ferme la confirmation",
			not bool(settings_overlay.get("show_confirm"))
			and str(settings_overlay.get("_focus_key")) == "reset")
		var settings_back := {"count": 0}
		settings_overlay.back_requested.connect(func() -> void:
			settings_back["count"] = int(settings_back["count"]) + 1)
		_check("réglages : manette B retour",
			settings_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(settings_back["count"]) == 1)
	_release(settings_screen)

	# Détails, records, winroom : Entrée/Espace/A/B et focus visible.
	var details_screen := _instantiate("details", ShipState.create_default())
	var details_overlay = details_screen.get("overlay") if details_screen != null else null
	_check("détails : overlay présent", details_overlay != null)
	if details_overlay != null:
		var details_back := {"count": 0}
		details_overlay.back_requested.connect(func() -> void:
			details_back["count"] = int(details_back["count"]) + 1)
		_check("détails : Entrée valide le retour",
			details_overlay.call("_handle_key", _nav_key(KEY_ENTER))
			and bool(details_overlay.get("_focus_visible"))
			and int(details_back["count"]) == 1)
		_check("détails : manette B retour",
			details_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(details_back["count"]) == 2)
		_check("détails : manette A retour",
			details_overlay.call("_handle_joypad_button", JOY_BUTTON_A)
			and int(details_back["count"]) == 3)
	_release(details_screen)

	var records_screen := _instantiate("records", ShipState.create_default())
	var records_overlay = records_screen.get("overlay") if records_screen != null else null
	_check("records : overlay présent", records_overlay != null)
	if records_overlay != null:
		var records_back := {"count": 0}
		records_overlay.back_requested.connect(func() -> void:
			records_back["count"] = int(records_back["count"]) + 1)
		_check("records : Tab change le focus",
			records_overlay.call("_handle_key", _nav_key(KEY_TAB))
			and bool(records_overlay.get("_focus_visible")))
		_check("records : Entrée valide",
			records_overlay.call("_handle_key", _nav_key(KEY_ENTER))
			and int(records_back["count"]) == 1)
		_check("records : manette A valide",
			records_overlay.call("_handle_joypad_button", JOY_BUTTON_A)
			and int(records_back["count"]) == 2)
		_check("records : manette B retour",
			records_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(records_back["count"]) == 3)
	_release(records_screen)

	var winroom_screen := _instantiate("winroom", ShipState.create_default())
	var winroom_overlay = winroom_screen.get("overlay") if winroom_screen != null else null
	_check("winroom : overlay présent", winroom_overlay != null)
	if winroom_overlay != null:
		var winroom_close := {"count": 0}
		winroom_overlay.close_requested.connect(func() -> void:
			winroom_close["count"] = int(winroom_close["count"]) + 1)
		_check("winroom : flèche affiche le focus",
			winroom_overlay.call("_handle_key", _nav_key(KEY_LEFT))
			and bool(winroom_overlay.get("_focus_visible")))
		_check("winroom : Entrée ferme",
			winroom_overlay.call("_handle_key", _nav_key(KEY_ENTER))
			and int(winroom_close["count"]) == 1)
		_check("winroom : manette A ferme",
			winroom_overlay.call("_handle_joypad_button", JOY_BUTTON_A)
			and int(winroom_close["count"]) == 2)
		_check("winroom : manette B ferme",
			winroom_overlay.call("_handle_joypad_button", JOY_BUTTON_B)
			and int(winroom_close["count"]) == 3)
	_release(winroom_screen)

	# Carte : multi-colonnes clavier, boutons Tab/Entrée, manette.
	var map_screen := _instantiate("map", ShipState.create_default())
	var map_overlay = map_screen.get("overlay") if map_screen != null else null
	_check("carte : overlay présent", map_overlay != null)
	if map_overlay != null:
		var level_before: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		map_overlay.call("_gui_input", _nav_key(KEY_RIGHT))
		var level_after: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		_check("carte : flèche droite change de colonne",
			level_after == level_before + 1,
			"%d -> %d" % [level_before, level_after])
		map_overlay.call("_gui_input", _nav_key(KEY_TAB))
		_check("carte : Tab cible un bouton",
			not str(map_overlay.get("_button_focus")).is_empty())
		var map_details := {"count": 0}
		map_overlay.details_requested.connect(func(_x: int, _y: int) -> void:
			map_details["count"] = int(map_details["count"]) + 1)
		map_overlay.set("_button_focus", "info")
		map_overlay.call("_gui_input", _nav_key(KEY_ENTER))
		_check("carte : Entrée active INFOS",
			int(map_details["count"]) == 1)
		map_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_Y))
		_check("carte : manette Y active INFOS",
			int(map_details["count"]) == 2)
		var level_before_pad: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		map_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_DPAD_RIGHT))
		var level_after_pad: int = int((map_overlay.call("selected_node") as Dictionary)
			.get("level", -1))
		_check("carte : croix droite change de colonne",
			level_after_pad == level_before_pad + 1)
	_release(map_screen)

	# Trophées : focus clavier, manette, tactile, retour souris après toucher.
	var trophy_screen := _instantiate("trophies", ShipState.create_default())
	var trophy_overlay = trophy_screen.get("overlay") if trophy_screen != null else null
	_check("trophées : overlay présent", trophy_overlay != null)
	if trophy_overlay != null:
		var trophy_close := {"count": 0}
		trophy_overlay.close_requested.connect(func() -> void:
			trophy_close["count"] = int(trophy_close["count"]) + 1)
		var trophy_focus_before: String = str(trophy_overlay.get("_focus_key"))
		trophy_overlay.call("_gui_input", _nav_key(KEY_TAB))
		_check("trophées : Tab change le focus",
			str(trophy_overlay.get("_focus_key")) != trophy_focus_before)
		trophy_overlay.set("_focus_key", "close")
		trophy_overlay.call("_gui_input", _nav_key(KEY_ENTER))
		_check("trophées : Entrée ferme",
			int(trophy_close["count"]) == 1)
		trophy_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_DPAD_LEFT))
		trophy_overlay.call("_gui_input", _nav_joy_button(JOY_BUTTON_B))
		_check("trophées : manette B ferme",
			int(trophy_close["count"]) == 2)
		var close_center: Vector2 = TrophyOverlay.CLOSE_RECT.get_center()
		var press := InputEventScreenTouch.new()
		press.position = close_center
		press.pressed = true
		trophy_overlay.call("_gui_input", press)
		_check("trophées : toucher actif", bool(trophy_overlay.get("_touch_active")))
		var release_touch := InputEventScreenTouch.new()
		release_touch.position = close_center
		release_touch.pressed = false
		trophy_overlay.call("_gui_input", release_touch)
		_check("trophées : toucher Fermer ferme",
			int(trophy_close["count"]) == 3)
		var motion := InputEventMouseMotion.new()
		motion.position = Vector2(10, 10)
		trophy_overlay.call("_gui_input", motion)
		_check("trophées : souris active après toucher",
			not bool(trophy_overlay.get("_touch_active")))
	_release(trophy_screen)

	# Faille : clavier et manette entre Retour et Lancer.
	var farm = (load("res://scripts/farm/farm_screen.gd") as GDScript).new()
	farm.call("_handle_key", _nav_key(KEY_LEFT))
	_check("faille : flèche gauche sélectionne Retour",
		str(farm.get("_focus")) == "back" and bool(farm.get("_focus_visible")))
	farm.call("_handle_key", _nav_key(KEY_RIGHT))
	_check("faille : flèche droite sélectionne Lancer",
		str(farm.get("_focus")) == "launch")
	farm.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_DPAD_LEFT))
	_check("faille : manette sélectionne Retour", str(farm.get("_focus")) == "back")
	farm.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_DPAD_RIGHT))
	_check("faille : manette sélectionne Lancer", str(farm.get("_focus")) == "launch")
	farm.free()

	# Hangar : focus clavier/manette, module sélectionnable, B annule.
	var hangar_state := ShipState.create_default()
	var hangar := HangarOverlay.new()
	hangar.size = Vector2(App.STAGE_SIZE)
	hangar.apply_stage_layout(Vector2(App.STAGE_SIZE))
	hangar.set_state(hangar_state, "")
	_check("hangar : focus initial",
		not (hangar.call("_focus_keys") as Array).is_empty())
	hangar.set("_focus_key", "ship_upgrade")
	hangar.set("_focus_visible", true)
	var hangar_before: String = str(hangar.get("_focus_key"))
	_check("hangar : Tab change le focus",
		hangar.call("_handle_key", _nav_key(KEY_TAB))
		and str(hangar.get("_focus_key")) != hangar_before)
	_check("hangar : manette navigue",
		hangar.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_DPAD_RIGHT)))
	var ship_module: ShipModule = hangar_state.get_ship_modules()[0]
	hangar.set("_focus_key", "module:" + ship_module.id)
	hangar.call("_activate_focus")
	_check("hangar : A sélectionne un module",
		str(hangar.get("_key_move_id")) == ship_module.id
		and str(hangar.get("selected_id")) == ship_module.id)
	hangar.call("_handle_joy_button", _nav_joy_button(JOY_BUTTON_B))
	_check("hangar : B annule le déplacement",
		str(hangar.get("_key_move_id")).is_empty()
		and bool(hangar.get("_focus_visible")))
	hangar.free()
	_end()


func _test_sharp_ui_corners() -> void:
	## Panneaux des écrans boutique, atelier, records, trophées, winroom, carte et
	## détails : coins opaques (coins vifs), y compris le remplissage intérieur.
	## Boutons HD (originaux depuis le 23 décembre 2026,
	## tools/build_original_buttons.py) : coins du panneau opaques dans une marge
	## transparente, bordure d'accent conservée.
	_start("coins vifs")
	var specs := [
		{"id": 2, "frames": [0], "label": "bouton lecture carré",
			"points": [Vector2i(23, 23), Vector2i(472, 23),
				Vector2i(23, 472), Vector2i(472, 472)]},
		{"id": 3, "frames": [0, 1], "label": "bouton vert large",
			"points": [Vector2i(13, 13), Vector2i(1006, 13),
				Vector2i(13, 238), Vector2i(1006, 238)]},
		{"id": 4, "frames": [0, 1], "label": "bouton fermer",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 10, "frames": [0], "label": "panneau Pic_panel",
			"points": [Vector2i(0, 0), Vector2i(495, 0),
				Vector2i(0, 479), Vector2i(495, 479)]},
		{"id": 21, "frames": [0, 1], "label": "carte trophée verrouillée",
			"points": [Vector2i(0, 2), Vector2i(1024, 2),
				Vector2i(0, 1001), Vector2i(1024, 1001)]},
		{"id": 68, "frames": [0], "label": "panneau de stock",
			"points": [Vector2i(3, 46), Vector2i(1462, 48),
				Vector2i(114, 1740), Vector2i(130, 1734)]},
		{"id": 77, "frames": [0], "label": "panneau de description",
			"points": [Vector2i(10, 2), Vector2i(400, 2),
				Vector2i(10, 505), Vector2i(1740, 100)]},
		{"id": 78, "frames": [0], "full_corners": true, "label": "portrait carte"},
		{"id": 100, "frames": [0, 1], "label": "bouton retour",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 105, "frames": [0, 1], "label": "bouton info",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 129, "frames": [0], "label": "cadre vendre",
			"points": [Vector2i(0, 0), Vector2i(447, 0),
				Vector2i(0, 447), Vector2i(447, 447)]},
		{"id": 131, "frames": [0], "label": "compteur cristaux",
			"points": [Vector2i(0, 0), Vector2i(982, 0),
				Vector2i(0, 206), Vector2i(982, 206)]},
		{"id": 144, "frames": [0, 1], "label": "bouton valider",
			"points": [Vector2i(22, 22), Vector2i(537, 22),
				Vector2i(22, 457), Vector2i(537, 457)]},
		{"id": 156, "frames": [0], "full_corners": true, "label": "portrait ingénieur"},
		{"id": 166, "frames": [0], "full_corners": true, "label": "portrait boutique"},
	]
	for spec_value in specs:
		var spec: Dictionary = spec_value
		var ok := true
		var detail := ""
		for frame_value in spec["frames"]:
			var frame := int(frame_value)
			var texture := HangarAssets.texture(int(spec["id"]), frame)
			if texture == null:
				ok = false
				detail = "texture absente"
				break
			var image := texture.get_image()
			if image == null or image.is_empty():
				ok = false
				detail = "image absente"
				break
			var points: Array = spec.get("points", [])
			if bool(spec.get("full_corners", false)):
				points = [Vector2i(0, 0),
					Vector2i(image.get_width() - 1, 0),
					Vector2i(0, image.get_height() - 1),
					Vector2i(image.get_width() - 1, image.get_height() - 1)]
			for point_value in points:
				var color := image.get_pixelv(point_value)
				if color.a < 0.8:
					ok = false
					detail = "frame %d pixel %s alpha %.2f" % [frame,
						str(point_value), color.a]
					break
			if not ok:
				break
		_check("coins vifs : %s" % str(spec["label"]), ok, detail)
	var panel := HangarAssets.texture(10, 0)
	var panel_ok := false
	var panel_shadow_ok := false
	if panel != null:
		var panel_image := panel.get_image()
		if panel_image != null and not panel_image.is_empty():
			var fill := panel_image.get_pixel(20, 20)
			panel_ok = fill.r > 0.15 and fill.g > 0.25 and fill.b > 0.2
			panel_shadow_ok = true
			for point_value in [Vector2i(0, 480), Vector2i(495, 480),
					Vector2i(0, 503), Vector2i(495, 503)]:
				var shadow := panel_image.get_pixelv(point_value)
				if shadow.a < 0.3 or shadow.a > 0.5 \
						or maxf(shadow.r, maxf(shadow.g, shadow.b)) > 0.1:
					panel_shadow_ok = false
					break
	_check("panneau Pic_panel : remplissage intérieur à coins vifs", panel_ok)
	_check("panneau Pic_panel : ombre basse à coins vifs", panel_shadow_ok)
	# Coins intérieurs : la bordure et le remplissage doivent être carrés, pas
	# seulement le coin extérieur opaque.
	var inner_specs := [
		{"id": 4, "frames": [0, 1], "label": "bouton fermer",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 100, "frames": [0, 1], "label": "bouton retour",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 105, "frames": [0, 1], "label": "bouton info",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 144, "frames": [0, 1], "label": "bouton valider",
			"points": [[Vector2i(24, 24), "accent"]]},
		{"id": 3, "frames": [0, 1], "label": "bouton vert large",
			"points": [[Vector2i(13, 13), "accent"]]},
		{"id": 21, "frames": [0, 1], "label": "carte trophée verrouillée",
			"points": [[Vector2i(20, 20), "opaque"], [Vector2i(40, 40), "bright"]]},
		{"id": 131, "frames": [0], "label": "compteur cristaux",
			"points": [[Vector2i(8, 8), "light_olive"],
				[Vector2i(974, 8), "light_olive"],
				[Vector2i(8, 198), "light_olive"],
				[Vector2i(974, 198), "light_olive"],
				[Vector2i(20, 20), "dark_olive"],
				[Vector2i(962, 20), "dark_olive"],
				[Vector2i(20, 186), "dark_olive"],
				[Vector2i(962, 186), "dark_olive"]]},
		{"id": 68, "frames": [0], "label": "panneau de stock",
			"points": [[Vector2i(1462, 46), "dark"],
				[Vector2i(1440, 1740), "bar_gray"]]},
		# Le hublot circulaire du cadre gauche (380,480) reste intact.
		{"id": 77, "frames": [0], "label": "panneau de description",
			"points": [[Vector2i(10, 2), "dark"], [Vector2i(400, 2), "dark"],
				[Vector2i(10, 505), "dark"], [Vector2i(1745, 100), "opaque"],
				[Vector2i(380, 480), "opaque"]]},
	]
	for spec_value in inner_specs:
		var spec: Dictionary = spec_value
		var ok := true
		var detail := ""
		for frame_value in spec["frames"]:
			var frame := int(frame_value)
			var texture := HangarAssets.texture(int(spec["id"]), frame)
			if texture == null:
				ok = false
				detail = "texture absente"
				break
			var image := texture.get_image()
			if image == null or image.is_empty():
				ok = false
				detail = "image absente"
				break
			for point_value in spec["points"]:
				var point: Vector2i = point_value[0]
				var kind := str(point_value[1])
				if not _sharp_pixel_ok(image, point, kind):
					ok = false
					detail = "frame %d pixel %s (%s)" % [frame, str(point), kind]
					break
			if not ok:
				break
		_check("coins vifs intérieurs : %s" % str(spec["label"]), ok, detail)
	# Les joints des panneaux à contour noir gardent le gris de la bordure,
	# les arcs jaunes et la fenêtre de portrait (pas de bloc noir ajouté).
	var joint_checks := [
		{"id": 77, "label": "description", "points": [
			[Vector2i(30, 30), 0.15], [Vector2i(70, 10), 0.25],
			[Vector2i(1740, 100), 0.25]]},
		{"id": 68, "label": "stock", "points": [
			[Vector2i(10, 50), 0.30], [Vector2i(30, 70), 0.18],
			[Vector2i(130, 1740), 0.30]]},
	]
	for joint_value in joint_checks:
		var joint: Dictionary = joint_value
		var texture := HangarAssets.texture(int(joint["id"]), 0)
		var colors_ok := texture != null
		var image: Image = texture.get_image() if texture != null else null
		if image == null or image.is_empty():
			colors_ok = false
		else:
			for point_value in joint["points"]:
				var pixel: Vector2i = point_value[0]
				var color := image.get_pixelv(pixel)
				if color.a < 0.8 or maxf(color.r, maxf(color.g, color.b)) < float(point_value[1]):
					colors_ok = false
					break
		_check("coins vifs : joint gris sans bloc noir (%s)" % str(joint["label"]),
			colors_ok)
	var desc_texture := HangarAssets.texture(77, 0)
	var desc_image: Image = desc_texture.get_image() if desc_texture != null else null
	var desc_ok := desc_image != null and not desc_image.is_empty()
	if desc_ok:
		var arc_a := desc_image.get_pixel(50, 442)
		var arc_b := desc_image.get_pixel(1700, 111)
		desc_ok = arc_a.r > 0.6 and arc_a.g > 0.5 and arc_a.b < 0.1 \
			and arc_b.r > 0.6 and arc_b.g > 0.5 and arc_b.b < 0.1
	_check("panneau description : arcs jaunes conservés", desc_ok)
	var window_ok := desc_image != null and not desc_image.is_empty() \
		and desc_image.get_pixel(100, 100).a < 0.05 \
		and desc_image.get_pixel(80, 80).a < 0.05
	_check("panneau description : fenêtre de portrait restée transparente", window_ok)
	var stock_texture := HangarAssets.texture(68, 0)
	var stock_image: Image = stock_texture.get_image() if stock_texture != null else null
	var stock_ok := stock_image != null and not stock_image.is_empty() \
		and stock_image.get_pixel(1448, 1740).a < 0.05
	_check("panneau stock : extrémité biseautée droite non remplie", stock_ok)
	var state := ShipState.create_default()
	var screen := _instantiate("records", state)
	if screen == null:
		_check("records : écran construit", false)
	else:
		var base_view = screen.get("_base_view")
		var hidden_names: PackedStringArray = base_view.get("hidden_names") \
			if base_view != null else PackedStringArray()
		_check("records : empilement tourné waiter masqué", hidden_names.has("waiter"))
		var recorder := DrawRecorder.new()
		var records_skin := preload("res://scripts/menu/records_skin.gd")
		records_skin.draw(recorder, state, "", Vector2(820, 480))
		var back_rect: Rect2 = RecordsOverlay.BACK_RECT
		var back_framed := false
		for rect_value in recorder.rects:
			var entry: Dictionary = rect_value
			if (entry.get("rect", Rect2()) as Rect2) == back_rect:
				back_framed = true
				break
		_check("records : bouton retour encadré, aucun bouton lecture inerte",
			recorder.draws.is_empty() and back_framed,
			"%d dessins / cadre=%s" % [recorder.draws.size(), str(back_framed)])
		var career_state := ShipState.create_default()
		career_state.completed_levels = {0: true, 1: true, 2: true}
		career_state.unlocked_modules = [[10, 1], [15, 1], [50, 1]]
		career_state.achievements = {"first": true, "boss": true}
		career_state.ship_level = 4
		career_state.farm_best_wave = 7
		career_state.farm_runs = 3
		career_state.farm_total_crystals = 123
		var catalog_types := 20
		if career_state.catalog != null and not career_state.catalog.type_order.is_empty():
			catalog_types = career_state.catalog.type_order.size()
		var career: Array = records_skin.career_lines(career_state)
		var career_ok := career.size() == 5 \
			and str(career[0]) == DataStore.get_text("UI_RECORDS_CAREER_LEVELS", "default") % 3 \
			and str(career[1]) == DataStore.get_text("UI_RECORDS_CAREER_MODULES", "default") % [3, catalog_types] \
			and str(career[2]) == DataStore.get_text("UI_RECORDS_CAREER_TROPHIES", "default") % 2 \
			and str(career[3]) == DataStore.get_text("UI_RECORDS_CAREER_FLEET", "default") \
				% [4, ShipState.MAX_SHIP_LEVEL, career_state.get_ship_modules().size()] \
			and str(career[4]) == DataStore.get_text("UI_RECORDS_CAREER_RIFT", "default") % [7, 3, 123]
		_check("records : objectifs de carrière calculés depuis la progression",
			career_ok, str(career))
		_check("records : objectifs de carrière vides sans état",
			records_skin.career_lines(null).is_empty())
		career_state.record_battle(0, 0, {
			"won": true, "levelNumber": 4, "frames": 1800, "damageDealt": 210,
			"damageTaken": 35, "kills": 9, "shots": 40, "hits": 24,
			"accuracy": 60, "bonus": 7, "rating": 255, "bestRating": 255,
		})
		var battle_lines: Array = records_skin.battle_lines(career_state)
		_check("records : lignes de combat et record personnel",
			battle_lines.size() == 2 \
			and str(battle_lines[0]) == DataStore.get_text("UI_RECORDS_BATTLES", "default") \
				% [210, 35, 9] \
			and str(battle_lines[1]) == DataStore.get_text("UI_RECORDS_BEST", "default") \
				% [255, 4, "00:30"], str(battle_lines))
		_check("records : lignes de combat vides sans état",
			records_skin.battle_lines(null).is_empty())
		_release(screen)
	_end()


func _sharp_pixel_ok(image: Image, point: Vector2i, kind: String) -> bool:
	var color := image.get_pixelv(point)
	if color.a < 0.8:
		return false
	match kind:
		"opaque":
			return true
		"dark":
			return maxf(color.r, maxf(color.g, color.b)) < 0.25
		"bright":
			return minf(color.r, minf(color.g, color.b)) > 0.75
		"accent":
			var high := maxf(color.r, maxf(color.g, color.b))
			var low := minf(color.r, minf(color.g, color.b))
			return high > 0.75 and high - low > 0.25
		"gray":
			return minf(color.r, minf(color.g, color.b)) > 0.5
		"green_yellow":
			return (color.g > 0.7 and color.r < 0.3 and color.b < 0.3) \
				or (color.r > 0.8 and color.g > 0.7 and color.b < 0.4)
		"light_olive":
			return color.r > 0.4 and color.g > 0.4 and color.b > 0.3
		"dark_olive":
			return color.r < 0.3 and color.g < 0.3 and color.b < 0.3
		"bar_gray":
			return maxf(color.r, maxf(color.g, color.b)) \
				- minf(color.r, minf(color.g, color.b)) < 0.05 and color.r > 0.25
	return false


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


func _cover_size(source: Vector2, target: Vector2) -> Vector2:
	## Taille affichée par STRETCH_KEEP_ASPECT_COVERED : le plus grand facteur
	## qui remplit la cible, sans changer le rapport de l'image.
	if source.x <= 0.0 or source.y <= 0.0:
		return Vector2.ZERO
	return source * maxf(target.x / source.x, target.y / source.y)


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
