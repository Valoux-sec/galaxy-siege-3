class_name MenuTests
extends RefCounted
## Vérifications des trois écrans restaurés à l'étape 10.
##
## Les scènes sont instanciées avec `renderMode` pour ne jamais toucher au
## profil réel. Les contrôles portent sur le chargement des routes, la
## conservation de l'état, les cinq trophées et la validation de WINNER.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const DETAILS_SKIN := preload("res://scripts/menu/details_skin.gd")
const DETAILS_GEOMETRY := preload("res://scripts/menu/details_geometry.gd")
const DETAILS_HUD_LAYOUT := preload("res://scripts/menu/details_hud_layout.gd")


## Enregistre les appels de dessin de `_draw_alien_body` sans rendre d'image :
## le test headless exerce ainsi les branches petit / moyen / grand et les bras.
class DrawRecorder:
	var draws: Array = []
	var circles: Array = []
	var strings: Array = []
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

	func draw_string(font: Font, pos: Vector2, text: String, alignment: int,
			width: float, font_size: int, modulate: Color) -> void:
		strings.append({"font": font, "position": pos, "text": text,
			"alignment": alignment, "width": width, "font_size": font_size,
			"color": modulate})
## Toutes les routes d'écran du jeu : une scène qui ne se construit plus
## (comme trophées avant sa réparation) doit faire échouer la suite.
const ROUTES := ["main_menu", "trophies", "winroom", "craft",
	"settings", "shop", "map", "details", "records"]
const SCENES := {
	"main_menu": "res://scenes/main_menu.tscn",
	"trophies": "res://scenes/trophies.tscn",
	"winroom": "res://scenes/winroom.tscn",
	"craft": "res://scenes/craft.tscn",
	"settings": "res://scenes/settings.tscn",
	"shop": "res://scenes/shop.tscn",
	"map": "res://scenes/map.tscn",
	"details": "res://scenes/details.tscn",
	"records": "res://scenes/records.tscn",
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
	_test_layout()
	_test_main_menu()
	_test_main_menu_backdrop()
	_test_trophies()
	_test_winroom()
	_test_craft()
	_test_secondary_screens()
	_test_space_tint()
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


func _test_main_menu_backdrop() -> void:
	## Le fond fourni est obligatoire : il est chargé, couvre l'écran sans
	## déformation et masque toujours le décor BG_mainMenu d'origine.
	_start("main-menu backdrop")
	var path := "res://assets/sprites/fonddujeu.png"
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
	_check("animation de fond d'origine masquée", base_view != null
		and (base_view.get("hidden_animations") as PackedInt32Array).has(168))
	## L'identifiant masqué doit bien être l'animation du fond BG_mainMenu,
	## pas un autre nœud de la scène qui changerait avec les données.
	var menu_scene := DataStore.get_scene("mainMenu")
	var bg_animation := _find_animation_by_texture(menu_scene, "BG_mainMenu")
	_check("animation du fond BG_mainMenu identifiée", bg_animation == 168)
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
	# Les trois lignes de records restent au-dessus des deux boutons verts
	# d'origine (classement Google Play) : « Niveau max » chevauchait leur
	# bord haut. Le test mesure ce bord sur le décor de l'écran, il ne le
	# recopie pas dans une constante : déplacer un bouton ou une ligne change
	# la mesure et fait échouer le contrôle. Le bas réel d'une ligne est la
	# ligne de base plus la descente de la police, pas la taille nominale.
	var records := preload("res://scripts/menu/records_geometry.gd")
	var records_screen := _instantiate("records", state)
	var backdrop: SceneView = null
	if records_screen != null:
		var views := records_screen.find_children("*", "SceneView", true, false)
		if not views.is_empty():
			backdrop = views[0] as SceneView
	var button_tops := PackedFloat32Array()
	if backdrop != null:
		button_tops = backdrop.animation_tops(records.GPLAY_ANIMATION)
	if records_screen != null:
		_release(records_screen)
	_check("records : deux boutons verts mesurés", button_tops.size() == 2,
		str(button_tops))
	var button_top := INF
	for top in button_tops:
		button_top = minf(button_top, top)
	var descent := HangarAssets.font().get_descent(records.ROW_SIZE)
	for row in records.ROWS:
		var bottom := records.ROW_FIRST_Y + float(row["offset"]) + descent
		_check("records : ligne %s au-dessus des boutons" % str(row["value"]),
			button_top != INF and bottom < button_top,
			"bas %.1f, bord mesuré %.1f" % [bottom, button_top])
	_end()


func _test_space_tint() -> void:
	## Les textures HD portent déjà le bleu d'origine. La teinte assombrit le
	## fond bleu (l1) et la nébuleuse (l2) pour retrouver le bleu sombre de la
	## référence ; les cœurs blancs des étoiles et l'alpha ne bougent pas. La
	## ColorMatrix AS3, appliquée à ce bleu, le rendait violet. Le test charge
	## la vraie texture HD de l1, puis rejoue les deux échelles sur une petite
	## texture et vérifie le choix de couche.
	_start("teinte l1/l2")
	var hd := Image.load_from_file(
		"res://assets/sprites/hd/DefineSprite_626_Space_StarB_pic/1.png")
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
	var names := DataStore.object_names("enemyHand_")
	if names != ["enemyHand_3", "enemyHand_4", "enemyHand_1", "enemyHand_2"]:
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
	var variants := ["enemyHand_1", "enemyHand_3", "enemyHand_4", "enemyHand_2"]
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
