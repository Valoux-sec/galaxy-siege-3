class_name MenuTests
extends RefCounted
## Vérifications des trois écrans restaurés à l'étape 10.
##
## Les scènes sont instanciées avec `renderMode` pour ne jamais toucher au
## profil réel. Les contrôles portent sur le chargement des routes, la
## conservation de l'état, les cinq trophées et la validation de WINNER.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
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
				DetailsOverlay.ICON_RECT.get_center()) == "back"
			var label_hit: bool = overlay.call("_key_at",
				DetailsOverlay.LABEL_RECT.get_center()) == "back"
			overlay.set("_pressed_key", "back")
			overlay.call("_end_press", DetailsOverlay.LABEL_RECT.get_center())
			_check("details : flèche retour cliquable",
				icon_hit and label_hit and bool(fired["value"]))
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
		_check("details : pilotes 1, ingénieurs 0",
			int(data.get("pilots", -1)) == 1 and int(data.get("engineers", -1)) == 0,
			"%d / %d" % [int(data.get("pilots", -1)), int(data.get("engineers", -1))])
		var fiche_overlay = fiche.get("overlay")
		_check("details : fiche transmise au dessin",
			fiche_overlay != null
			and str(fiche_overlay.get("details").get("name", "")) == str(data.get("name", "")))
		_release(fiche)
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
