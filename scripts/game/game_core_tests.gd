extends Node
## Feuilles VFX : chargées par preload, pas par autoload ni class_name
## (un autoload nommé comme la classe est refusé, et un class_name n'est
## pas enregistré dans un export PCK).
const VFX := preload("res://scripts/game/vfx_assets.gd")
## Tests déterministes de l'étape 4, sans fenêtre ni dépendance au rendu.
##
## Lancer :
##   godot --headless --path . -- --verify-game
##
## Les tests couvrent le chargement des 128 niveaux, plusieurs configurations
## de vaisseau, la physique, les différences entre armes, le cycle de vie des
## projectiles, les collisions, les dégâts, les boucliers, les ressources,
## les transitions d'état et les deux fins de partie.

var checks: Array = []
var failures: Array = []
var cases: Array = []
var catalog: ModuleCatalog
var _case := ""
var _case_checks := 0
var _case_failed := 0
var _case_open := false
var _hd_turret_art_hashes: Dictionary = {}
var _controllers: Array[GameController] = []
var _runtime_modules: Array[GameShipModule] = []

const CONTAINER_TEST_SAVE := "user://game_container_persistence_test.json"
const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const GAME_HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
const GAME_HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const GAME_GOLDEN := preload("res://scripts/game/game_render_golden.gd")
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
## Source unique du tirage du tileset de sol (`Galaxy.recreateTextures`).
const TILESETS := preload("res://scripts/generators/palettes.gd")
const GAME_VIEW := preload("res://scripts/game/game_view.gd")
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")
const FARM_ALERTS := preload("res://scripts/game/farm_alerts.gd")
const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const HAPTICS := preload("res://scripts/game/game_haptics.gd")
const PERF_MONITOR := preload("res://scripts/game/perf_monitor.gd")
const BATTLE_REPORT := preload("res://scripts/game/battle_report.gd")
const WIN_MODEL := preload("res://scripts/game/win_panel_model.gd")
## Kit de calques progressifs des tourelles 60/61/62 (même script que le jeu).
const TURRET_KIT := preload("res://scripts/game/turret_kit.gd")


## Enregistre les calques dessinés par `TURRET_KIT.draw` : transformation
## active (position, rotation, échelle) et modulatrice au moment du dessin.
class KitLayerRecorder:
	var placements: Array = []
	var _position := Vector2.ZERO
	var _rotation := 0.0
	var _scale := Vector2.ONE

	func draw_set_transform(position: Vector2, rotation: float = 0.0,
			scale: Vector2 = Vector2.ONE) -> void:
		_position = position
		_rotation = rotation
		_scale = scale

	func draw_texture_rect(texture: Texture2D, _rect: Rect2, _tile: bool,
			modulate: Color = Color.WHITE) -> void:
		placements.append({"texture": texture, "rect": _rect,
			"position": _position, "rotation": _rotation, "scale": _scale,
			"modulate": modulate})

	func reset() -> void:
		placements.clear()


class KitGunProbe:
	var recoil := 0.0


class KitModuleProbe:
	var type_id := 0
	var level := 1
	var cell := Vector2i.ZERO
	var is_shooter := true
	var gun: KitGunProbe = null


## Enregistre les primitives du HUD sans rendre d'image : vérifie que le
## compteur de cristaux, la jauge, le bouton rouge et le panneau de fin sont
## dessinés en rectangles et polygones à coins vifs, sans texture ni cercle.
class HudDrawRecorder:
	var rects: Array = []
	var polygons: Array = []
	var strings: Array = []
	var textures := 0
	## Textures dessinées hors transformation locale : le HUD ne doit en
	## utiliser aucune (les seules textures du panneau de fin sont les modules,
	## dessinés sous `draw_set_transform`).
	var ui_textures := 0
	var circles := 0
	var arcs := 0
	var transforms := 0
	var placements: Array = []
	var _transform_position := Vector2.ZERO
	var _transform_rotation := 0.0
	var _transform_scale := Vector2.ONE
	var _transformed := false

	func draw_rect(rect: Rect2, color: Color, filled: bool = true,
			width: float = -1.0, _antialiased: bool = false) -> void:
		rects.append({"rect": rect, "color": color, "filled": filled,
			"width": width})

	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		polygons.append({"points": points, "color": color})

	func draw_string(font: Font, position: Vector2, text: String,
			alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
			font_size: int = 16, modulate: Color = Color.WHITE) -> void:
		strings.append({"font": font, "position": position, "text": text,
			"alignment": alignment, "width": width, "font_size": font_size,
			"color": modulate})

	func draw_string_outline(_font: Font, _position: Vector2, _text: String,
			_alignment: int = HORIZONTAL_ALIGNMENT_LEFT, _width: float = -1.0,
			_font_size: int = 16, _size: int = 1,
			_modulate: Color = Color.WHITE) -> void:
		pass

	func draw_multiline_string(_font: Font, _position: Vector2, _text: String,
			_alignment: int = HORIZONTAL_ALIGNMENT_LEFT, _width: float = -1.0,
			_font_size: int = 16, _max_lines: int = -1,
			_modulate: Color = Color.WHITE) -> void:
		pass

	func draw_texture_rect(_texture: Texture2D, _rect: Rect2, _tile: bool,
			_modulate: Color = Color.WHITE) -> void:
		textures += 1
		if not _transformed:
			ui_textures += 1
		placements.append({"texture": _texture, "position": _transform_position,
			"rotation": _transform_rotation, "scale": _transform_scale})

	func draw_circle(_position: Vector2, _radius: float, _color: Color,
			_filled: bool = true, _width: float = -1.0,
			_antialiased: bool = false) -> void:
		circles += 1

	func draw_arc(_center: Vector2, _radius: float, _start_angle: float,
			_end_angle: float, _point_count: int, _color: Color,
			_width: float = -1.0, _antialiased: bool = false) -> void:
		arcs += 1

	func draw_set_transform(position: Vector2, rotation: float = 0.0,
			scale: Vector2 = Vector2.ONE) -> void:
		transforms += 1
		_transform_position = position
		_transform_rotation = rotation
		_transform_scale = scale
		_transformed = not (position.is_zero_approx()
			and is_zero_approx(rotation) and scale.is_equal_approx(Vector2.ONE))


## Sonde de dessin des grappins : compte les textures réellement demandées
## par `GameView._draw_grabbers` sans rien rendre à l'écran.
class GrabberDrawProbe:
	extends GameView
	var texture_draws := 0
	var textures: Array = []

	func _draw_texture_centered(texture: Texture2D, _at: Vector2,
			_rotation: float, _scale_value: Vector2, _tint: Color) -> void:
		texture_draws += 1
		textures.append(texture)

	func _draw_flame_glow(_at: Vector2, _radius: float, _color: Color) -> void:
		pass


func _start(name: String) -> void:
	if _case_open:
		# Un cas précédent n'a pas atteint _end (erreur de script) : sans ce
		# garde-fou, il disparaîtrait du rapport et la suite resterait verte.
		failures.append({"case": _case, "label": "cas interrompu", "ok": false})
	_case = name
	_case_checks = 0
	_case_failed = 0
	_case_open = true


func _end() -> void:
	_case_open = false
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


func _controller(state: ShipState, level_x: int = 0, level_y: int = 0,
		autostart: bool = true) -> GameController:
	var controller := GameController.new()
	controller.setup(state, level_x, level_y, autostart)
	_controllers.append(controller)
	return controller


func _runtime_module(source: ShipModule) -> GameShipModule:
	# Les tests de tourelles créent des modules hors contrôleur : les suivre
	# pour couper leur cycle module <-> canon à la fin de la suite.
	var runtime := GameShipModule.new()
	runtime.setup(source)
	_runtime_modules.append(runtime)
	return runtime


func _release_runtime_modules() -> void:
	for runtime in _runtime_modules:
		runtime.release()
	_runtime_modules.clear()


func _release_controllers() -> void:
	# Les contrôleurs de test ne sont montés dans aucun écran : couper leurs
	# cycles de modules et libérer leurs Effects hors de l'arbre, sinon la suite
	# laisse 62 CanvasItems et leurs ressources jusqu'à la sortie du process.
	for controller in _controllers:
		controller.cleanup()
	_controllers.clear()


func _default_state() -> ShipState:
	return ShipState.create_default(catalog)


func _demo_state() -> ShipState:
	return ShipState.create_demo(catalog)


func _catalog_state() -> ShipState:
	return ShipState.create_catalog_demo(catalog)


func _place(state: ShipState, type_id: int, cell: Vector2i, level: int = 1) -> ShipModule:
	var module := state.add_module(type_id, level, "ship", cell)
	return module


func _module_of_type(controller: GameController, type_id: int) -> GameShipModule:
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module.type_id == type_id and module.alive:
			return module
	return null


func _shield_arc(controller: GameController, at: Vector2) -> GameEffect:
	## Dernier arc `shield_f` créé au module `at` (le blocage en ajoute un).
	for index in range(controller.projectiles.effects.size() - 1, -1, -1):
		var effect := controller.projectiles.effects[index] as GameEffect
		if effect == null or effect.timeline_kind != "shield_f":
			continue
		if effect.anchor.distance_to(at) < 0.5:
			return effect
	return null


func _first_store(state: ShipState, type_id: int) -> ShipModule:
	for module in state.get_store_modules():
		if module.type_id == type_id:
			return module
	return null


func _report() -> Dictionary:
	if _case_open:
		failures.append({"case": _case, "label": "cas interrompu", "ok": false})
		_case_open = false
	return {
		"ok": failures.is_empty(),
		"checks": checks.size(),
		"failures": failures.size(),
		"cases": cases.size(),
		"failureDetails": failures,
		"caseResults": cases,
		"version": App.VERSION,
	}


func _texture_signature(texture: Texture2D) -> String:
	if texture == null:
		return ""
	var image := texture.get_image()
	if image == null or image.is_empty():
		return ""
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_MD5)
	hash.update(image.get_data())
	return "%dx%d:%s" % [image.get_width(), image.get_height(),
		hash.finish().hex_encode()]


func _test_levels() -> void:
	_start("chargement des 128 niveaux")
	var level := LevelManager.new()
	var loaded := level.load_data()
	_check("levels.json chargé", loaded, level.error)
	_check("128 niveaux déclarés", int(level.data.get("count", 0)) == 128)
	var all_seed_ok := true
	var all_width_ok := true
	var all_height_ok := true
	var all_terrain_ok := true
	var all_reward_ok := true
	var all_container_ok := true
	var max_height := 0
	var min_height := 9999
	for level_x in range(128):
		var info := level.load_level(level_x)
		if info.is_empty():
			all_terrain_ok = false
			continue
		var expected_seed := level_x * 17 + 266226
		if int(info.get("seed", 0)) != expected_seed:
			all_seed_ok = false
		var expected_width := 18 + mini(8, int(level_x / 10))
		if int(info.get("width", 0)) != expected_width:
			all_width_ok = false
		var height := int(info.get("height", 0))
		max_height = maxi(max_height, height)
		min_height = mini(min_height, height)
		if height < 42 or height > 128:
			all_height_ok = false
		if level.terrain.width != expected_width or level.terrain.height != height:
			all_terrain_ok = false
		if int(info.get("rewardCrystals", 0)) <= 0:
			all_reward_ok = false
		if int(info.get("guaranteedContainers", 0)) < 1 \
				or not is_equal_approx(float(info.get("containerChance", 0.0)), 0.28):
			all_container_ok = false
	_check("seed x*17+1825*y+266226", all_seed_ok)
	_check("largeur 18+min(8,niveau/10)", all_width_ok)
	_check("hauteur 42..128", all_height_ok, "min=%d max=%d" % [min_height, max_height])
	_check("terrain dimensionné", all_terrain_ok)
	_check("récompense positive", all_reward_ok)
	_check("une caisse garantie et un bonus possibles", all_container_ok)
	var first := level.load_level(0)
	_check("niveau 0 : 42 lignes", int(first.get("height", 0)) == 42)
	_check("niveau 0 : 18 colonnes", int(first.get("width", 0)) == 18)
	_check("niveau 127 : 26 colonnes", int(level.load_level(127).get("width", 0)) == 26)
	_check("niveau 127 : 128 lignes", int(level.load_level(127).get("height", 0)) == 128)
	level.load_level(0)
	_check("corridor central ouvert", not level.terrain.is_ground_cell(9, 20))
	_check("corridor non dessiné", level.terrain.tile_variant(9, 20) == -1)
	_check("zone de départ ouverte", not level.terrain.is_ground_cell(9, 41))
	_check("sol dessiné", level.terrain.tile_variant(0, 20) >= 0 or
		level.terrain.tile_variant(17, 20) >= 0)
	_check("lair ouvert", not level.terrain.is_ground_cell(9, 16))
	_check("terrain non vide", level.terrain.solid_cells > 0, str(level.terrain.solid_cells))
	_check("autotiles calculés", level.terrain.cleared_isolated >= 0)
	_end()


func _test_level_determinism() -> void:
	_start("déterminisme du terrain")
	var a := LevelManager.new()
	var b := LevelManager.new()
	a.load_level(30)
	b.load_level(30)
	_check("même empreinte pour le niveau 30",
		a.terrain.fingerprint() == b.terrain.fingerprint(),
		"%d / %d" % [a.terrain.fingerprint(), b.terrain.fingerprint()])
	var c := LevelManager.new()
	c.load_level(31)
	_check("empreinte différente au niveau 31",
		c.terrain.fingerprint() != a.terrain.fingerprint())
	_end()


func _terrain_mask_alpha(image: Image, source: Rect2, zoom: float,
		local: Vector2) -> float:
	## Alpha d'un point du cadre dans l'image de l'atlas (coordonnées locales
	## 0..64), ou -1 hors image.
	var px := int(floor(source.position.x + local.x * zoom))
	var py := int(floor(source.position.y + local.y * zoom))
	if px < 0 or py < 0 or px >= image.get_width() or py >= image.get_height():
		return -1.0
	return image.get_pixel(px, py).a


func _test_terrain_tilesets() -> void:
	## `Galaxy.recreateTextures` tire l'atlas de sol parmi Tiles_s1..s4 ; le
	## port le codait en dur sur s1. Le test verrouille le tirage, sa plage,
	## son déterminisme et l'usage réel des quatre atlas.
	_start("tilesets de terrain")
	var ids: Array = []
	var atlas_mismatch := 0
	var atlas_first := -1
	var sample_level := 0
	var sample_id := -1
	var module := LevelManager.new()
	for level_x in range(LevelManager.MAX_LEVEL + 1):
		var info := module.load_level(level_x)
		if info.is_empty():
			continue
		var terrain_tileset := int((info.get("terrain", {}) as Dictionary).get(
			"tilesetIndex", -1))
		ids.append(terrain_tileset)
		var from_object := module.terrain.tileset_index
		var from_formula := TILESETS.tileset_index(int(info.get("seed", 0)))
		# Le cache puis la régénération depuis le résumé doivent redonner le
		# même index : `_terrain_from_summary` repasse par `generate()`.
		if terrain_tileset != from_object:
			_check("index du tileset cohérent au niveau %d" % level_x, false,
				"résumé=%d terrain=%d" % [terrain_tileset, from_object])
		if from_object != from_formula:
			_check("index recalculé identique au niveau %d" % level_x, false,
				"terrain=%d formule=%d" % [from_object, from_formula])
		if terrain_tileset >= 0:
			var expected_atlas: int = int(
				TILESETS.TILESET_TEXTURE_IDS[terrain_tileset])
			if GAME_VIEW.terrain_atlas_texture_id(module.terrain) != expected_atlas:
				atlas_mismatch += 1
				if atlas_mismatch == 1:
					atlas_first = level_x
			if sample_id < 0 and expected_atlas != int(TILESETS.TILESET_TEXTURE_IDS[0]):
				sample_level = level_x
				sample_id = expected_atlas
	_check("un index de tileset par niveau", ids.size() == 128, str(ids.size()))
	_check("atlas de GameView pour les 128 niveaux",
		atlas_mismatch == 0
		and GAME_VIEW.TERRAIN_ATLAS_CROPS.size() == TILESETS.TILESET_TEXTURE_IDS.size(),
		"%d écart(s), premier niveau %d, %d décalage(s) pour %d atlas" % [
			atlas_mismatch, atlas_first, GAME_VIEW.TERRAIN_ATLAS_CROPS.size(),
			TILESETS.TILESET_TEXTURE_IDS.size()])
	var in_range := true
	var used: Dictionary = {}
	for value in ids:
		if value < 0 or value >= TILESETS.TILESET_TEXTURE_IDS.size():
			in_range = false
		else:
			used[int(value)] = true
	_check("index dans 0..3", in_range, str(ids))
	_check("les quatre tilesets sont utilisés", used.size() == 4,
		"indices rencontrés : %s" % [str(used.keys())])
	# La répartition ne doit pas être dégénérée : un seul atlas sur 128
	# niveaux voudrait dire que le tirage ne varie pas.
	var spread := ""
	for key in used.keys():
		spread += "%d:%d " % [int(key), ids.count(int(key))]
	_check("tilesets répartis sur les 128 niveaux",
		ids.count(0) < 128 and used.size() == 4, spread)
	# Même seed, même index ; seed différente, index recalculé (pas de hasard).
	var again := LevelManager.new()
	again.load_level(30)
	var current := LevelManager.new()
	current.load_level(30)
	_check("même tileset pour deux chargements du niveau 30",
		again.terrain.tileset_index == current.terrain.tileset_index,
		"%d / %d" % [again.terrain.tileset_index, current.terrain.tileset_index])
	var other := LevelManager.new()
	other.load_level(31)
	_check("le tirage ne dépend pas du hasard",
		other.terrain.tileset_index == TILESETS.tileset_index(31 * 17 + 266226),
		str(other.terrain.tileset_index))
	# Les quatre atlas existent, gardent la grille 8 x 2 et sont recalés sur
	# les cases de 50 px malgré le rognage de l'export FFDec.
	for texture_index in range(TILESETS.TILESET_TEXTURE_IDS.size()):
		var texture_id: int = int(TILESETS.TILESET_TEXTURE_IDS[texture_index])
		var atlas: Texture2D = HangarAssets.texture(texture_id)
		# Les six régions de chaque feuille partagent les mêmes 16 masques.
		var crop: Vector2 = GAME_VIEW.terrain_atlas_crop(texture_index)
		var zoom := GAME_VIEW.terrain_atlas_zoom(atlas)
		var frame_size := Vector2.ONE * (64.0 * zoom)
		var first_frame := GAME_VIEW.terrain_source_rect(0, frame_size, crop)
		var last_frame := GAME_VIEW.terrain_source_rect(15, frame_size, crop)
		var bounds := Rect2(Vector2.ZERO, atlas.get_size()) \
			if atlas != null else Rect2()
		var first_visible := first_frame.intersection(bounds)
		var visible_last := last_frame.intersection(bounds)
		# Le PNG rogné coupe les débords transparents : chaque partie visible
		# reste dans son cadre et l'intersection garde le bon côté rogné.
		var clipped_ok := first_visible.size.x > 0.0 and first_visible.size.y > 0.0 \
			and first_visible.size.x <= frame_size.x + 0.001 \
			and first_visible.size.y <= frame_size.y + 0.001 \
			and visible_last.size.x > 0.0 and visible_last.size.y > 0.0 \
			and visible_last.size.x <= frame_size.x + 0.001 \
			and visible_last.size.y <= frame_size.y + 0.001 \
			and first_visible.position.is_equal_approx(Vector2(
				maxf(first_frame.position.x, 0.0),
				maxf(first_frame.position.y, 0.0))) \
			and first_visible.end.is_equal_approx(Vector2(
				minf(first_frame.end.x, bounds.size.x),
				minf(first_frame.end.y, bounds.size.y)))
		# Contenu opaque des variantes pleines 0 et 15 (dont Tiles_s4, les
		# tuiles à bosses), lu dans le vrai cadre source rogné : une fois le
		# décalage remis, son centre tombe sur celui de la case de 50 px
		# (cadre dessiné de -7 à +57 autour de la case).
		var align_ok := atlas != null and zoom >= 1.0
		var centers := ""
		if align_ok:
			var image := atlas.get_image()
			align_ok = image != null and not image.is_empty()
			if align_ok:
				var image_rect := Rect2i(Vector2i.ZERO, image.get_size())
				for sample_value in [0, 15]:
					var sample_frame := int(sample_value)
					var source := GAME_VIEW.terrain_source_rect(
						sample_frame, frame_size, crop)
					var visible := source.intersection(bounds)
					if visible.size.x <= 0.0 or visible.size.y <= 0.0:
						align_ok = false
						break
					var region_start := Vector2i(floori(visible.position.x),
						floori(visible.position.y))
					var region_end := Vector2i(ceili(visible.end.x),
						ceili(visible.end.y))
					var region := Rect2i(region_start,
						region_end - region_start).intersection(image_rect)
					if region.size.x <= 0 or region.size.y <= 0:
						align_ok = false
						break
					var used_rect := image.get_region(region).get_used_rect()
					if used_rect.size.x <= 0 or used_rect.size.y <= 0:
						align_ok = false
						break
					var center_px := Vector2(region.position) \
						+ Vector2(used_rect.position) \
						+ Vector2(used_rect.size) * 0.5
					var local_center := (center_px - source.position) / zoom
					var offset := local_center - Vector2(32.0, 32.0)
					centers += "f%d=(%.1f,%.1f) " % [sample_frame, offset.x, offset.y]
					if absf(offset.x) > 1.5 or absf(offset.y) > 1.5:
						align_ok = false
				# Masques réels : coins ouverts arrondis (3, 6, 9, 12), lobes
				# fondus (7, 11, 13, 14) et bords ondulés (1, 2, 4, 8), pour
				# qu'aucun contour carré ne revienne dans un des quatre atlas.
				var mask_ok := true
				var mask_report := ""
				var open_corners: Array = [
					[3, Vector2(55.5, 8.5)], [6, Vector2(8.5, 8.5)],
					[9, Vector2(55.5, 55.5)], [12, Vector2(8.5, 55.5)],
				]
				for entry in open_corners:
					var frame := int(entry[0])
					var point := entry[1] as Vector2
					var source := GAME_VIEW.terrain_source_rect(
						frame, frame_size, crop)
					if _terrain_mask_alpha(image, source, zoom, point) > 0.5:
						mask_ok = false
						mask_report += "f%d:coin " % frame
				var lobes: Array = [
					[7, Vector2(8.5, 8.5)], [11, Vector2(55.5, 8.5)],
					[13, Vector2(8.5, 55.5)], [14, Vector2(8.5, 8.5)],
				]
				for entry in lobes:
					var frame := int(entry[0])
					var empty_point := entry[1] as Vector2
					var source := GAME_VIEW.terrain_source_rect(
						frame, frame_size, crop)
					if _terrain_mask_alpha(image, source, zoom,
							Vector2(32.0, 32.0)) < 0.5 \
							or _terrain_mask_alpha(image, source, zoom,
								empty_point) > 0.5:
						mask_ok = false
						mask_report += "f%d:lobe " % frame
				var waves: Array = [
					[1, Vector2(57.5, 32.0), Vector2(57.5, 8.5)],
					[2, Vector2(32.0, 6.5), Vector2(8.5, 6.5)],
					[4, Vector2(6.5, 32.0), Vector2(6.5, 8.5)],
					[8, Vector2(32.0, 57.5), Vector2(8.5, 57.5)],
				]
				for entry in waves:
					var frame := int(entry[0])
					var source := GAME_VIEW.terrain_source_rect(
						frame, frame_size, crop)
					var solid := _terrain_mask_alpha(image, source, zoom,
						entry[1] as Vector2)
					var empty := _terrain_mask_alpha(image, source, zoom,
						entry[2] as Vector2)
					if solid < 0.5 or empty > 0.5:
						mask_ok = false
						mask_report += "f%d:bord " % frame
				if not mask_ok:
					align_ok = false
					centers += "masque %s " % mask_report
			_check("atlas %d présent, 8 x 2 et recalé sur les cases" % texture_id,
			atlas != null and atlas.get_width() == 1024 and atlas.get_height() == 1536
			and int(atlas.get_meta("terrain_banks",0)) == 6
			and align_ok
			and first_frame.position.is_equal_approx(-crop * zoom)
			and first_frame.size.is_equal_approx(frame_size)
			and last_frame.position.is_equal_approx(
				(Vector2(7.0 * 64.0, 64.0) - crop) * zoom)
			and last_frame.size.is_equal_approx(frame_size)
			and clipped_ok,
			"" if atlas == null else "%dx%d zoom=%s crop=%s %s" % [
				atlas.get_width(), atlas.get_height(), str(zoom), str(crop), centers])
	# Les 128 niveaux sont comparés dans la boucle ci-dessus ; on charge un
	# seul niveau ici pour la texture réellement demandée par `GameView`.
	var viewer := LevelManager.new()
	if sample_id >= 0:
		viewer.load_level(sample_level)
		_check("texture de GameView, niveau %d" % sample_level,
			GAME_VIEW.terrain_atlas(viewer.terrain) == HangarAssets.texture(sample_id),
			"attendu atlas %d" % sample_id)
	viewer.load_level(12)
	viewer.terrain.tileset_index = 9
	var high := GAME_VIEW.terrain_atlas_texture_id(viewer.terrain)
	viewer.terrain.tileset_index = -3
	var low := GAME_VIEW.terrain_atlas_texture_id(viewer.terrain)
	_check("atlas de GameView borné à la table",
		high == int(TILESETS.TILESET_TEXTURE_IDS[3])
		and low == int(TILESETS.TILESET_TEXTURE_IDS[0]),
		"%d / %d" % [high, low])
	# Aucune suite ne dessine le sol en headless : on vérifie donc que
	# `_draw_terrain` passe par `terrain_atlas` et ne refait pas sa propre
	# recherche de texture. Un revert en dur retomberait ici.
	var view_source := FileAccess.get_file_as_string(
		"res://scripts/game/game_view.gd").replace("\r\n", "\n")
	var draw_start := view_source.find("func _draw_terrain() -> void:")
	var draw_body := ""
	if draw_start >= 0:
		var draw_end := view_source.find("\nfunc ", draw_start + 6)
		if draw_end < 0:
			draw_end = view_source.length()
		draw_body = view_source.substr(draw_start, draw_end - draw_start)
	# Les commentaires ne dessinent rien : un rappel de l'ancien code
	# mis en commentaire ne doit pas déclencher la garde.
	var draw_code := ""
	for line in draw_body.split("\n"):
		if not line.strip_edges().begins_with("#"):
			draw_code += line + "\n"
	_check("le sol dessiné vient de terrain_atlas",
		"terrain_atlas(" in draw_code
		and "terrain_atlas_index(" in draw_code
		and "terrain_atlas_crop(atlas_index)" in draw_code
		and "terrain_source_rect(frame, frame_size, crop)" in draw_code
		and ".intersection(" in draw_code
		and "_draw_border_accent" not in draw_code
		and "draw_line" not in draw_code
		and "draw_rect" not in draw_code
		and "draw_polyline" not in draw_code
		and "draw_multiline" not in draw_code
		and "draw_polygon" not in draw_code
		and "HangarAssets.texture" not in draw_code,
		"appel absent ou texture cherchée dans _draw_terrain")

	# Le terrain lui-même n'a pas bougé : le tirage est sur un autre flux, donc
	# l'empreinte (utilisée par les rapports de rendu) ne doit pas en dépendre.
	var probe := LevelManager.new()
	probe.load_level(12)
	var before := probe.terrain.fingerprint()
	probe.terrain.tileset_index = (probe.terrain.tileset_index + 1) \
		% TILESETS.TILESET_TEXTURE_IDS.size()
	_check("tileset sans effet sur l'empreinte du terrain",
		probe.terrain.fingerprint() == before,
		"%d / %d" % [before, probe.terrain.fingerprint()])
	_end()


func _test_ship_configurations() -> void:
	_start("configurations de vaisseau")
	var default_state := _default_state()
	var controller := _controller(default_state)
	_check("défaut : 3 modules", controller.ship.modules.size() == 3)
	_check("défaut : 1 cabine", controller.ship.total_cabins == 1)
	_check("défaut : 5 carburant", controller.ship.total_fuel == 5)
	_check("défaut : aucune arme installée", controller.weapons.modules.size() == 0,
		str(controller.weapons.modules.size()))
	_check("défaut : grappin", controller.ship.grabbers().size() == 1)
	_check("dimensions non nulles", controller.ship.width > 0 and controller.ship.height > 0,
		"%.1f x %.1f" % [controller.ship.width, controller.ship.height])
	var leveled_state := _default_state()
	leveled_state.crystals = 1000
	var high_module := leveled_state.add_module(15, 5, "ship", Vector2i(3, 3))
	_check("niveau 1 : module niveau 5 installé",
		high_module != null and high_module.level == 5 and high_module.location == "ship")
	var pre_upgrade_levels := {}
	for value in leveled_state.get_ship_modules():
		var source := value as ShipModule
		pre_upgrade_levels[int(source.type_id)] = int(source.level)
	var leveled_upgrade := leveled_state.upgrade_ship()
	_check("niveau 2 : vaisseau amélioré indépendamment",
		bool(leveled_upgrade.get("ok", false)) and leveled_state.ship_level == 2,
		str(leveled_upgrade))
	var leveled_rifle := leveled_state.add_module(10, 2, "store")
	var leveled_place := leveled_state.place_from_store(leveled_rifle.id, Vector2i(3, 2))
	_check("niveau 2 : module installé", bool(leveled_place.get("ok", false)),
		str(leveled_place))
	var leveled_controller := _controller(leveled_state)
	var base_cabin := _module_of_type(controller, 0)
	var leveled_cabin := _module_of_type(leveled_controller, 0)
	_check("niveau 2 : cabine inchangée", base_cabin != null and leveled_cabin != null
		and leveled_cabin.max_hp == base_cabin.max_hp,
		str(leveled_cabin.max_hp) if leveled_cabin != null else "absente")
	var expected_levels := pre_upgrade_levels.duplicate()
	expected_levels[10] = 2
	var pre_levels_kept := true
	for value in leveled_state.get_ship_modules():
		var source := value as ShipModule
		if pre_upgrade_levels.has(int(source.type_id)) \
				and int(source.level) != int(pre_upgrade_levels[int(source.type_id)]):
			pre_levels_kept = false
	_check("niveau 2 : niveaux d'origine conservés", pre_levels_kept)
	var all_leveled := true
	for value in leveled_controller.ship.modules:
		var runtime := value as GameShipModule
		if int(runtime.level) != int(expected_levels.get(int(runtime.type_id), -1)):
			all_leveled = false
	_check("niveau 2 : niveaux de modules en jeu inchangés", all_leveled)
	_check("niveau 2 : module niveau 5 conservé",
		high_module != null and high_module.level == 5)
	var all_hp_two := true
	for value in leveled_controller.ship.modules:
		var runtime := value as GameShipModule
		var base_hp := int(catalog.stats_for(runtime.type_id, int(runtime.level)).get("HP", 0))
		if runtime.max_hp != base_hp:
			all_hp_two = false
	_check("niveau 2 : PV de tous les modules en jeu", all_hp_two)
	var state_cabin: ShipModule = null
	for value in leveled_state.get_ship_modules():
		var installed := value as ShipModule
		if installed.type_id == 0:
			state_cabin = installed
	_check("fiche niveau 2 : PV du module inchangés",
		state_cabin != null and int(state_cabin.stat("HP", 0))
		== int(catalog.stats_for(0, 1).get("HP", 0)),
		str(state_cabin.stat("HP", 0)) if state_cabin != null else "cabine absente")
	var level_three := leveled_state.upgrade_ship()
	_check("niveau 3 : montée indépendante",
		bool(level_three.get("ok", false)) and leveled_state.ship_level == 3
		and leveled_state.crystals == 780, str(level_three))
	_check("niveau 3 : module haut non rétrogradé",
		high_module != null and high_module.level == 5
		and high_module.location == "ship")
	var level_three_controller := _controller(leveled_state)
	var cabin_three := _module_of_type(level_three_controller, 0)
	_check("niveau 3 : cabine à 25 PV en jeu",
		cabin_three != null and cabin_three.max_hp == int(catalog.stats_for(0, 1).get("HP", 0)),
		str(cabin_three.max_hp) if cabin_three != null else "absente")
	var all_game_hp := true
	for value in level_three_controller.ship.modules:
		var runtime := value as GameShipModule
		var base_hp := int(catalog.stats_for(runtime.type_id, int(runtime.level)).get("HP", 0))
		if runtime.max_hp != base_hp:
			all_game_hp = false
	_check("niveau 3 : PV de tous les modules en jeu", all_game_hp)
	var high_base := int(catalog.stats_for(15, 5).get("HP", 0))
	var high_runtime := _module_of_type(level_three_controller, 15)
	_check("niveau 3 : module haut inchangé",
		high_runtime != null and high_runtime.level == 5
		and high_runtime.max_hp == high_base,
		str(high_runtime.max_hp) if high_runtime != null else "absent")
	_check("fiche niveau 3 : module haut sans bonus",
		high_module != null and int(high_module.stat("HP", 0)) == high_base,
		str(high_module.stat("HP", 0)) if high_module != null else "module absent")
	for _index in range(5):
		level_three_controller.step()
	_check("partie niveau 3 lancée", level_three_controller.ship.modules.size() > 0
		and level_three_controller.state.phase == GameState.Phase.PLAYING
		and level_three_controller.state.time_frames > 0,
		"phase=%d frames=%d" % [level_three_controller.state.phase,
			level_three_controller.state.time_frames])
	var levels_three := true
	for value in level_three_controller.ship.modules:
		var runtime := value as GameShipModule
		if int(runtime.level) != int(expected_levels.get(int(runtime.type_id), -1)):
			levels_three = false
	_check("niveau 3 : niveaux de modules inchangés", levels_three)
	var level_three_path := "user://game_ship_level3_test.json"
	for suffix in ["", ".bak", ".tmp"]:
		var stale := App.absolute_path(level_three_path + suffix)
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(stale)
	_check("niveau 3 : sauvegarde écrite", leveled_state.save_to_file(level_three_path),
		leveled_state.error)
	var restored_level := ShipState.new(catalog)
	_check("niveau 3 : sauvegarde relue", restored_level.load_from_file(level_three_path),
		restored_level.error)
	_check("niveau 3 : niveau et solde persistés",
		restored_level.ship_level == 3 and restored_level.crystals == 780,
		"%d/%d" % [restored_level.ship_level, restored_level.crystals])
	var restored_cabin := restored_level.get_module(state_cabin.id) if state_cabin != null else null
	var restored_high := restored_level.get_module(high_module.id) if high_module != null else null
	_check("niveau 3 : PV et niveau haut persistés",
		restored_cabin != null and int(restored_cabin.stat("HP", 0))
		== int(catalog.stats_for(0, 1).get("HP", 0))
		and restored_high != null and restored_high.level == 5
		and int(restored_high.stat("HP", 0)) == high_base)
	var restored_controller := _controller(restored_level)
	var restored_runtime := _module_of_type(restored_controller, 0)
	_check("niveau 3 : partie relancée depuis la sauvegarde",
		restored_runtime != null
		and restored_runtime.max_hp == int(catalog.stats_for(0, 1).get("HP", 0)))
	var restored_high_runtime := _module_of_type(restored_controller, 15)
	_check("niveau 3 : laser haut conservé dans la partie relancée",
		restored_high_runtime != null and restored_high_runtime.level == 5
		and restored_high_runtime.max_hp == high_base,
		str(restored_high_runtime.max_hp) if restored_high_runtime != null else "absent")
	for suffix in ["", ".bak", ".tmp"]:
		var saved := App.absolute_path(level_three_path + suffix)
		if FileAccess.file_exists(saved):
			DirAccess.remove_absolute(saved)
	var demo := _demo_state()
	var demo_controller := _controller(demo)
	_check("démo : 10 modules", demo_controller.ship.modules.size() == 10,
		str(demo_controller.ship.modules.size()))
	_check("démo : 5 armes", demo_controller.weapons.modules.size() == 5,
		str(demo_controller.weapons.modules.size()))
	_check("démo : bouclier amélioré", demo_controller.ship.improve_shield == 0)
	var catalog_state := _catalog_state()
	_check("catalogue : 20 modules", catalog_state.get_ship_modules().size() == 20)
	var catalog_controller := _controller(catalog_state)
	_check("catalogue : 9 armes", catalog_controller.weapons.modules.size() == 9,
		str(catalog_controller.weapons.modules.size()))
	_check("catalogue : 4 cabines", catalog_controller.ship.total_cabins == 4,
		str(catalog_controller.ship.total_cabins))
	_check("catalogue : capacité", catalog_controller.ship.total_capacity == 6)
	_check("aucune arme sans type", _all_weapons_typed(catalog_controller))
	_end()


func _all_weapons_typed(controller: GameController) -> bool:
	for value in controller.weapons.modules:
		var module := value as GameShipModule
		if module.type_id not in GameShipModule.SHOOTER_TYPES:
			return false
	return true


func _test_ship_movement() -> void:
	_start("déplacement du vaisseau")
	var controller := _controller(_default_state())
	var start_y := controller.ship.position.y
	var bottom := controller.screen_ship_position().y + controller.ship.height
	var fuel_start := controller.ship.current_fuel
	controller.set_input({"up": true})
	for _index in range(60):
		controller.step()
	_check("départ visible puis poussée vers le haut", bottom <= App.STAGE_SIZE.y - 24.0 and controller.ship.position.y < start_y,
		"%.2f -> %.2f" % [start_y, controller.ship.position.y])
	_check("vitesse verticale négative", controller.ship.velocity.y < 0.0,
		str(controller.ship.velocity.y))
	_check("carburant consommé", controller.ship.current_fuel < fuel_start,
		"%.3f" % controller.ship.current_fuel)
	_check("poussée et flamme allumée",
		controller.input["up"] == true and GameView.engine_flame_visible(controller.ship))
	var speed_before := controller.ship.velocity.length()
	controller.set_input({})
	for _index in range(30):
		controller.step()
	_check("arrêt sans commande : flamme masquée",
		controller.ship.velocity.length() < speed_before
		and not GameView.engine_flame_visible(controller.ship))
	controller.set_input({"left": true})
	for _index in range(30):
		controller.step()
	_check("rotation à gauche", controller.ship.rotation != 0.0, str(controller.ship.rotation))
	controller.set_input({"right": true})
	var rotation_before := controller.ship.rotation
	for _index in range(30):
		controller.step()
	_check("rotation à droite", controller.ship.rotation != rotation_before)
	var zero_fuel := _controller(_default_state())
	zero_fuel.ship.current_fuel = 0.0
	var pos_before := zero_fuel.ship.position
	zero_fuel.set_input({"down": true})
	for _index in range(30):
		zero_fuel.step()
	_check("carburant vide : poussée coupée", zero_fuel.ship.position.distance_to(pos_before) < 20.0,
		"%.2f" % zero_fuel.ship.position.distance_to(pos_before))
	_check("carburant vide : moteur éteint",
		not zero_fuel.ship.engine_on and not GameView.engine_flame_visible(zero_fuel.ship))
	# lockScreenCounter : la poussée ne consomme rien et la caméra ne se recadre
	# plus sur le vaisseau ; Ship.as applique en plus un frottement de 0.98.
	var locked := _controller(_default_state())
	locked.set_input({"up": true})
	locked.enemies.waves.camera_lock_frames = 35
	var locked_fuel := locked.ship.current_fuel
	locked.step()
	var locked_use := locked_fuel - locked.ship.current_fuel
	var unlocked := _controller(_default_state())
	unlocked.set_input({"up": true})
	var unlocked_fuel := unlocked.ship.current_fuel
	unlocked.step()
	var unlocked_use := unlocked_fuel - unlocked.ship.current_fuel
	_check("verrou : poussée sans consommation", locked_use < unlocked_use,
		"%.4f < %.4f" % [locked_use, unlocked_use])
	var boss_locked := _controller(_default_state())
	boss_locked.enemies.boss.activate(1)
	boss_locked.set_input({"up": true})
	var boss_fuel := boss_locked.ship.current_fuel
	boss_locked.step()
	_check("verrou boss : poussée sans consommation",
		boss_fuel - boss_locked.ship.current_fuel < unlocked_use,
		"%.4f < %.4f" % [boss_fuel - boss_locked.ship.current_fuel, unlocked_use])
	var friction_locked := _controller(_default_state())
	friction_locked.ship.velocity = Vector2(1.0, 0.0)
	friction_locked.ship.step(friction_locked.state, friction_locked.level,
		friction_locked.camera, {}, true)
	var friction_unlocked := _controller(_default_state())
	friction_unlocked.ship.velocity = Vector2(1.0, 0.0)
	friction_unlocked.ship.step(friction_unlocked.state, friction_unlocked.level,
		friction_unlocked.camera, {}, false)
	_check("verrou : frottement 0.98 en plus",
		friction_locked.ship.velocity.x < friction_unlocked.ship.velocity.x,
		"%.4f < %.4f" % [friction_locked.ship.velocity.x, friction_unlocked.ship.velocity.x])
	var camera_lock := _controller(_default_state())
	# La caméra de départ est déjà à la borne droite : on repart vers la gauche.
	camera_lock.camera = Vector2(30.0, 100.0)
	camera_lock.camera_speed = Vector2(-10.0, 0.0)
	camera_lock.enemies.waves.camera_lock_frames = 35
	var camera_before := camera_lock.camera
	camera_lock.step()
	_check("verrou : caméra non recadrée sur le vaisseau",
		camera_lock.camera.is_equal_approx(camera_before + Vector2(-9.8, 0.0)),
		str(camera_lock.camera - camera_before))
	_end()


func _test_pointer_control() -> void:
	_start("souris et tactile")
	var controller := _controller(_default_state())
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 450))
	var screen := controller.screen_ship_position()
	controller.set_pointer(screen + Vector2(0, -90), true)
	controller.set_input({})
	for _index in range(20):
		controller.step()
	_check("pointer au-dessus pousse vers le haut", controller.ship.velocity.y < 0.0
		and GameView.engine_flame_visible(controller.ship),
		str(controller.ship.velocity.y))
	controller.set_pointer(controller.screen_ship_position() + Vector2(0, 90), true)
	controller.ship.velocity = Vector2.ZERO
	for _index in range(20):
		controller.step()
	_check("pointer en dessous pousse vers le bas", controller.ship.velocity.y > 0.0,
		str(controller.ship.velocity.y))
	controller.set_pointer(Vector2(20, 412), true)
	controller.ship.velocity = Vector2.ZERO
	for _index in range(20):
		controller.step()
	_check("joystick tactile gauche", controller.ship.velocity.x < 0.0,
		str(controller.ship.velocity.x))
	controller.set_pointer(Vector2.ZERO, false)
	controller.ship.velocity = Vector2(2, 2)
	controller.set_input({})
	controller.step()
	_check("relâchement arrête la direction", absf(controller.ship.velocity.x) < 2.0
		and not GameView.engine_flame_visible(controller.ship))
	_end()


func _test_touch_settings_and_synergies() -> void:
	_start("pilotage tactile et synergies")
	## --- Joystick libre, fixe, gaucher, taille, sensibilité -----------------
	var controller := _controller(_default_state(), 0, 0, false)
	controller.state.time_frames = 0
	_check("joystick : réglages par défaut historiques",
		controller.touch_mode == "float" and not controller.touch_left_handed
		and controller.touch_anchor_slot == 0 and is_equal_approx(controller.touch_scale, 1.0)
		and is_equal_approx(controller.touch_opacity, 1.0)
		and is_equal_approx(controller.touch_sensitivity, 1.0)
		and controller.effects_quality == "high" and controller.fps_cap == 60
		and controller.stick_center().is_equal_approx(HUD_GEOMETRY.JOYSTICK_CENTER)
		and is_equal_approx(controller.stick_limit(), HUD_GEOMETRY.JOYSTICK_LIMIT)
		and is_equal_approx(controller.stick_deadzone(), HUD_GEOMETRY.JOYSTICK_DEADZONE))
	controller.begin_joystick(Vector2(300, 200))
	controller.move_joystick(Vector2(200, 200))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	_check("joystick libre : origine sous le doigt, course bornée",
		controller.joystick_origin.is_equal_approx(Vector2(300, 200))
		and controller.joystick_offset.is_equal_approx(Vector2(-46, 0))
		and bool(controller.input.get("left", false))
		and not bool(controller.input.get("right", false)))
	controller.end_joystick()
	controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": false,
		"anchorSlot": 0, "scale": 1.0, "opacity": 1.0, "sensitivity": 1.0})
	controller.begin_joystick(Vector2(120, 400))
	_check("joystick fixe : origine ancrée à la base",
		controller.joystick_active
		and controller.joystick_origin.is_equal_approx(Vector2(70, 412)))
	controller.move_joystick(Vector2(70, 365))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	_check("joystick fixe : glissement vers le haut",
		bool(controller.input.get("up", false))
		and not bool(controller.input.get("down", false))
		and not bool(controller.input.get("left", false))
		and not bool(controller.input.get("right", false)))
	_check("joystick fixe : zone tactile large",
		controller.inside_fixed_stick_zone(Vector2(170, 412))
		and not controller.inside_fixed_stick_zone(Vector2(230, 412)))
	controller.end_joystick()
	controller.apply_touch_settings({"touchMode": "dynamic", "scale": 1.0,
		"sensitivity": 1.0, "haptics": false})
	controller.begin_joystick(Vector2(300, 200))
	controller.move_joystick(Vector2(200, 200))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	_check("joystick dynamique : la base suit le pouce en butée",
		controller.touch_mode == "dynamic"
		and controller.joystick_origin.is_equal_approx(Vector2(246, 200))
		and controller.joystick_offset.is_equal_approx(Vector2(-46, 0))
		and bool(controller.input.get("left", false)) and not controller.haptics_enabled)
	controller.move_joystick(Vector2(250, 200))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	var dynamic_neutral := not bool(controller.input.get("left", false)) \
		and not bool(controller.input.get("right", false))
	controller.move_joystick(Vector2(330, 200))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	_check("joystick dynamique : inversion immédiate sans lever le doigt",
		dynamic_neutral and controller.joystick_origin.is_equal_approx(Vector2(284, 200))
		and controller.joystick_offset.is_equal_approx(Vector2(46, 0))
		and bool(controller.input.get("right", false)))
	controller.end_joystick()
	controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": true,
		"anchorSlot": 1, "scale": 1.2, "opacity": 0.4, "sensitivity": 1.0})
	_check("joystick : gaucher, position milieu, taille et opacité",
		controller.stick_center().is_equal_approx(Vector2(750, 240))
		and is_equal_approx(controller.stick_limit(), HUD_GEOMETRY.JOYSTICK_LIMIT * 1.2)
		and is_equal_approx(controller.touch_opacity, 0.4))
	controller.apply_touch_settings({"touchMode": "fixed", "sensitivity": 0.7})
	controller.begin_joystick(Vector2(70, 412))
	controller.move_joystick(Vector2(85, 412))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	_check("joystick : sensibilité basse exige un geste plus long",
		not bool(controller.input.get("left", false))
		and is_equal_approx(controller.stick_deadzone(), 12.0 / 0.7))
	controller.apply_touch_settings({"touchMode": "fixed", "sensitivity": 1.3})
	controller.begin_joystick(Vector2(70, 412))
	controller.move_joystick(Vector2(85, 412))
	controller.input = {"up": false, "down": false, "left": false, "right": false}
	controller.call("_apply_pointer_input")
	_check("joystick : sensibilité haute réagit plus tôt",
		bool(controller.input.get("right", false))
		and not bool(controller.input.get("left", false)),
		"%s / %.2f" % [str(controller.input), controller.stick_deadzone()])
	controller.end_joystick()
	controller.apply_touch_settings({"reducedEffects": true})
	var ambient_off := not GameView.ambient_layers_enabled(controller) \
		and GameView.ambient_detail_level(controller) == 0
	controller.apply_touch_settings({"effectsQuality": "medium"})
	var medium_detail := GameView.ambient_layers_enabled(controller) \
		and GameView.ambient_detail_level(controller) == 1 \
		and controller.effects_quality == "medium" and not controller.reduced_effects
	controller.apply_touch_settings({"effectsQuality": "high", "fpsCap": 30})
	_check("profils graphiques : faible, moyen, élevé et limite FPS",
		ambient_off and medium_detail and GameView.ambient_detail_level(controller) == 2
		and not controller.reduced_effects and controller.fps_cap == 30)
	## --- Persistance des préférences dans ShipState --------------------------
	var persistent := _default_state()
	persistent.apply_touch_settings({"touchMode": "fixed", "leftHanded": true,
		"anchorSlot": 1, "scale": 1.2, "opacity": 0.6, "sensitivity": 1.3,
		"effectsQuality": "medium", "fpsCap": 30, "haptics": false})
	var loaded := ShipState.new(catalog)
	var parsed: Variant = JSON.parse_string(persistent.to_json())
	var parsed_ok := typeof(parsed) == TYPE_DICTIONARY and loaded.from_dict(parsed)
	_check("réglages tactiles : sauvegarde et relecture", parsed_ok
		and loaded.touch_settings() == persistent.touch_settings(), str(loaded.touch_settings()))
	var legacy_data: Dictionary = persistent.to_dict()
	legacy_data.erase("accessibility")
	var legacy := ShipState.new(catalog)
	var legacy_ok := legacy.from_dict(legacy_data)
	_check("réglages tactiles : ancienne sauvegarde sans champ = défauts",
		legacy_ok and legacy.touch_mode == "float" and not legacy.touch_left_handed
		and not legacy.reduced_effects and legacy.touch_haptics_enabled
		and legacy.effects_quality == "high" and legacy.fps_cap == 60
		and is_equal_approx(legacy.touch_scale, 1.0))
	var sanitized := ShipState.new(catalog)
	sanitized.apply_touch_settings({"touchMode": "turbo", "anchorSlot": 9,
		"scale": 50.0, "opacity": -3.0, "sensitivity": 99.0,
		"effectsQuality": "ultra", "fpsCap": 99})
	_check("réglages tactiles : valeurs invalides bornées",
		sanitized.touch_mode == "float" and sanitized.touch_anchor_slot == 1
		and is_equal_approx(sanitized.touch_scale, 1.35)
		and is_equal_approx(sanitized.touch_opacity, 0.25)
		and sanitized.effects_quality == "high" and sanitized.fps_cap == 60
		and is_equal_approx(sanitized.touch_sensitivity, 2.0))
	var cycled := _default_state()
	cycled.cycle_touch_setting("mode")
	var mode_fixed := cycled.touch_mode == "fixed"
	cycled.cycle_touch_setting("mode")
	var mode_dynamic := cycled.touch_mode == "dynamic"
	cycled.cycle_touch_setting("mode")
	var mode_wraps := cycled.touch_mode == "float"
	cycled.cycle_touch_setting("anchor")
	cycled.cycle_touch_setting("scale")
	var scale_up := is_equal_approx(cycled.touch_scale, 1.2)
	cycled.cycle_touch_setting("scale")
	var scale_low := is_equal_approx(cycled.touch_scale, 0.8)
	cycled.cycle_touch_setting("opacity")
	cycled.cycle_touch_setting("sensitivity")
	cycled.cycle_touch_setting("handed")
	cycled.cycle_touch_setting("effects")
	var quality_medium := cycled.effects_quality == "medium" and not cycled.reduced_effects
	cycled.cycle_touch_setting("effects")
	cycled.cycle_touch_setting("fps")
	cycled.cycle_touch_setting("haptics")
	_check("réglages tactiles : trois modes, paliers, graphismes et FPS", mode_fixed
		and mode_dynamic and mode_wraps and scale_up and scale_low and quality_medium
		and cycled.touch_anchor_slot == 1 and is_equal_approx(cycled.touch_opacity, 0.4)
		and is_equal_approx(cycled.touch_sensitivity, 1.15)
		and cycled.effects_quality == "low" and cycled.reduced_effects
		and cycled.fps_cap == 30 and not cycled.touch_haptics_enabled)
	var preserved := persistent.touch_settings()
	persistent.reset_after_win()
	_check("réglages tactiles : conservés après réinitialisation finale",
		persistent.touch_settings() == preserved)
	## --- Vibrations facultatives --------------------------------------------
	HAPTICS.reset()
	var haptic_first := HAPTICS.pulse(true, "medium", 1000)
	var haptic_short := HAPTICS.pulse(true, "medium", 1050)
	var haptic_later := HAPTICS.pulse(true, "medium", 1120)
	var haptic_disabled := HAPTICS.pulse(false, "strong", 2000)
	var haptic_unknown := HAPTICS.pulse(true, "warp", 3000)
	_check("vibrations : délai minimal, option coupée et type inconnu",
		haptic_first and not haptic_short and haptic_later
		and not haptic_disabled and not haptic_unknown)
	HAPTICS.reset()
	## --- Monitoring de performance (développement uniquement) ----------------
	var sample := PERF_MONITOR.lines({"fps": 60.0, "frameMs": 16.67,
		"cpuMs": 4.5, "gpuMs": -1.0, "memoryMb": 128.0, "particles": 7,
		"enemies": 3, "projectiles": 12})
	_check("monitoring : lignes FPS, CPU, mémoire et entités",
		sample.size() == 4 and sample[0].contains("FPS 60")
		and sample[1].contains("GPU n/a") and sample[2].contains("FX 7")
		and sample[3].contains("ENEMIES 3") and sample[3].contains("PROJECTILES 12"),
		" ".join(sample))
	_check("monitoring : masqué dans une version distribuée",
		not PERF_MONITOR.should_show(false, true)
		and PERF_MONITOR.should_show(true, true)
		and not PERF_MONITOR.should_show(true, false))
	var collected := PERF_MONITOR.collect(controller, 60.0)
	_check("monitoring : mesures réelles collectées",
		is_equal_approx(float(collected.get("fps", 0.0)), 60.0)
		and is_equal_approx(float(collected.get("frameMs", 0.0)), 1000.0 / 60.0)
		and float(collected.get("memoryMb", 0.0)) > 0.0
		and int(collected.get("enemies", -1)) >= 0)
	## Déclencheur réel : profil sans vibrations puis profil actif + délai.
	HAPTICS.reset()
	var haptic_profile := _default_state()
	haptic_profile.apply_touch_settings({"haptics": false})
	var haptic_screen := GameScreen.new()
	haptic_screen.set("_profile", haptic_profile)
	var haptic_blocked := not haptic_screen.haptic_feedback("medium")
	haptic_profile.apply_touch_settings({"haptics": true})
	var haptic_triggered := haptic_screen.haptic_feedback("medium")
	var haptic_repeated := haptic_screen.haptic_feedback("medium")
	haptic_screen.free()
	HAPTICS.reset()
	_check("vibrations : déclencheur de jeu filtré par le réglage et le délai",
		haptic_blocked and haptic_triggered and not haptic_repeated)
	var perf_screen := GameScreen.new()
	perf_screen.call("_set_perf_visible", true)
	var perf_shown := bool(perf_screen.get("_perf_visible"))
	var perf_toggle := perf_screen.toggle_perf_overlay()
	var perf_hidden := not bool(perf_screen.get("_perf_visible"))
	var perf_state_ok := perf_shown == OS.is_debug_build() \
		and perf_toggle == OS.is_debug_build() and perf_hidden
	perf_screen.free()
	_check("monitoring : overlay réservé aux builds de développement", perf_state_ok)
	## --- Synergies réelles en combat ------------------------------------------
	var synergy_state := _default_state()
	var extra_fuel := synergy_state.add_module(5, 1, "ship", Vector2i(2, 3))
	var rifle_a := synergy_state.add_module(10, 1, "ship", Vector2i(3, 3))
	var rifle_b := synergy_state.add_module(10, 1, "ship", Vector2i(3, 2))
	var shield_a := synergy_state.add_module(20, 1, "ship", Vector2i(5, 2))
	var shield_b := synergy_state.add_module(20, 1, "ship", Vector2i(5, 3))
	_check("modules de synergie placés", extra_fuel != null and rifle_a != null
		and rifle_b != null and shield_a != null and shield_b != null)
	var syn_ctrl := _controller(synergy_state, 0, 0, true)
	var runtime_a := syn_ctrl.ship.module_by_id(rifle_a.id)
	var runtime_b := syn_ctrl.ship.module_by_id(rifle_b.id)
	var runtime_sa := syn_ctrl.ship.module_by_id(shield_a.id)
	var runtime_sb := syn_ctrl.ship.module_by_id(shield_b.id)
	_check("synergie feu concentré + liaison réacteur appliquées",
		runtime_a != null and runtime_b != null
		and runtime_a.delay == 81 and runtime_b.delay == 81
		and is_equal_approx(runtime_a.weapon_range, 135.0 * 1.15)
		and is_equal_approx(runtime_b.weapon_range, 135.0),
		"%s %s" % [str(runtime_a.delay) if runtime_a != null else "?",
			str(runtime_a.weapon_range) if runtime_a != null else "?"])
	_check("synergie bouclier en réseau : +15 % PV",
		runtime_sa != null and runtime_sb != null and runtime_sa.max_hp == 29
		and runtime_sb.max_hp == 29 and runtime_sa.base_max_hp == 25,
		"%d / %d" % [runtime_sa.max_hp if runtime_sa != null else 0,
			runtime_sb.max_hp if runtime_sb != null else 0])
	# Arme rapide (RIFFLE niv. 10, délai 8) : la remise Feu concentré doit
	# s'appliquer APRÈS le plancher de 10 images, sinon elle serait nulle.
	var fast_state := _default_state()
	var fast_a := fast_state.add_module(10, 10, "ship", Vector2i(3, 2))
	var fast_b := fast_state.add_module(10, 10, "ship", Vector2i(3, 3))
	var fast_ctrl := _controller(fast_state, 0, 0, true)
	var fast_runtime := fast_ctrl.ship.module_by_id(fast_a.id) if fast_a != null else null
	_check("feu concentré : arme rapide, recharge effective 9 images",
		fast_a != null and fast_b != null and fast_runtime != null
		and fast_runtime.delay == 7 and fast_runtime.effective_cooldown_frames() == 9,
		str(fast_runtime.effective_cooldown_frames()) if fast_runtime != null else "absent")
	if fast_runtime != null:
		fast_ctrl.debug_activate_objective()
		fast_ctrl.objective.position = fast_runtime.position + Vector2(0, -80)
		fast_ctrl.objective.active = true
		fast_runtime.gun.target = fast_ctrl.objective
		fast_runtime.gun.angle = -PI / 2.0
		fast_ctrl.weapons._shoot(fast_runtime)
		var salvo_ok := fast_runtime.current_delay == 9 \
			and fast_runtime.damage == int(round(3.0 * 1.1))
		for _shot in range(1, fast_runtime.bullets_per_volley):
			fast_ctrl.weapons._shoot(fast_runtime)
			salvo_ok = salvo_ok and fast_runtime.current_delay == 9
		_check("feu concentré : toute la salve espacée à 9 images",
			salvo_ok, "delay=%d damage=%d" % [fast_runtime.current_delay, fast_runtime.damage])
	if runtime_sa != null and runtime_sb != null:
		runtime_sa.take_raw_damage(4)
		runtime_sb.take_raw_damage(100)
		syn_ctrl.ship.recalc_stats()
		_check("synergie bouclier retirée à la destruction du partenaire",
			not runtime_sb.alive and runtime_sa.max_hp == 25 and runtime_sa.hp == 21,
			"max=%d hp=%d" % [runtime_sa.max_hp, runtime_sa.hp])
	var default_eval := SHIP_STATS.evaluate(
		SHIP_STATS.entries_for_ship(_default_state()), catalog)
	var demo_eval := SHIP_STATS.evaluate(
		SHIP_STATS.entries_for_ship(_demo_state()), catalog)
	_check("configurations par défaut et démo sans synergie",
		(default_eval.get("synergies", []) as Array).is_empty()
		and (demo_eval.get("synergies", []) as Array).is_empty())
	var preview_state := _default_state()
	var store_rifle: ShipModule = null
	for value in preview_state.get_store_modules():
		if (value as ShipModule).type_id == 10:
			store_rifle = value as ShipModule
			break
	var before_eval := SHIP_STATS.evaluate(SHIP_STATS.entries_for_ship(preview_state), catalog)
	var after_eval := SHIP_STATS.evaluate(SHIP_STATS.preview_placement(
		preview_state, store_rifle.id, Vector2i(3, 2)), catalog)
	var delta_text := SHIP_STATS.format_delta(before_eval, after_eval)
	_check("aperçu d'installation : DPS global et comparaison avant/après",
		store_rifle != null and float(after_eval.get("dps", 0.0)) > float(before_eval.get("dps", 0.0))
		and delta_text.contains("→") and delta_text.contains("DPS")
		and SHIP_STATS.format_delta(before_eval, before_eval).is_empty(), delta_text)
	_check("analyse vaisseau : résistance, puissance et autonomie",
		int(before_eval.get("resistance", 0)) > 0 and int(demo_eval.get("power", 0)) > 0
		and float(before_eval.get("fuelEndurance", 0.0)) > 0.0
		and int(before_eval.get("speedPercent", 0)) == 100,
		"res=%d power=%d endurance=%.1f" % [int(before_eval.get("resistance", 0)),
			int(demo_eval.get("power", 0)), float(before_eval.get("fuelEndurance", 0.0))])
	var no_weapon_advice := SHIP_STATS.recommendation(before_eval)
	var low_advice := SHIP_STATS.recommendations({"weapons": 1, "dps": 2.0,
		"shieldCount": 0, "fuelEndurance": 20.0, "synergies": []})
	var complete_advice := SHIP_STATS.recommendation({"weapons": 1, "dps": 12.0,
		"shieldCount": 1, "fuelEndurance": 90.0, "synergies": [{"id": "focused_fire"}]})
	_check("conseils de construction : ciblés depuis les statistiques réelles",
		str(no_weapon_advice.get("key", "")) == "UI_ADVICE_NO_WEAPON"
		and low_advice.size() == 4 and str((low_advice[0] as Dictionary).get("key", "")) == "UI_ADVICE_LOW_DPS"
		and complete_advice.is_empty(), str(low_advice))
	_end()


func _test_boss_ray_and_pause_hud() -> void:
	_start("télégraphes des rayons et bouton pause")
	## --- Bouton pause du HUD ------------------------------------------------
	var pause_rect := HUD_GEOMETRY.pause_rect()
	var back_rect := HUD_GEOMETRY.back_rect()
	var stage_rect := Rect2(Vector2.ZERO, App.STAGE_SIZE)
	var caption := GameUI.farm_extract_caption_rect()
	_check("pause HUD : rectangle dans le stage, sans chevauchement",
		stage_rect.encloses(pause_rect) and not pause_rect.intersects(back_rect)
		and pause_rect.end.x <= back_rect.position.x
		and not pause_rect.intersects(caption) and caption.end.x <= pause_rect.position.x,
		"pause %s / retour %s / légende %s" % [pause_rect, back_rect, caption])
	var pause_idle := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_pause_button(pause_idle, Vector2(8, 8), false)
	var pause_hover := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_pause_button(pause_hover, pause_rect.get_center(), false)
	var pause_pressed := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_pause_button(pause_pressed, pause_rect.get_center(), true)
	_check("pause HUD : panneau à coins vifs et deux barres, halo au survol",
		pause_idle.textures == 0 and pause_idle.circles == 0 and pause_idle.arcs == 0
		and pause_idle.rects.size() >= 6 and pause_idle.polygons.is_empty()
		and pause_hover.rects.size() > pause_idle.rects.size()
		and pause_pressed.rects.size() >= pause_idle.rects.size(),
		"%d / %d / %d" % [pause_idle.rects.size(), pause_hover.rects.size(),
			pause_pressed.rects.size()])
	## --- Télégraphes des rayons du boss ------------------------------------
	var controller := _controller(_default_state(), 0, 0, false)
	controller.state.time_frames = 45
	var view := GameView.new()
	view.controller = controller
	var boss := controller.enemies.boss
	boss.rays.clear()
	var start := Vector2(320, 140)
	boss.rays.append({"delay": 12, "firing": false, "start": start,
		"angle": 0.0, "length": 440.0})
	var aiming := view.boss_ray_telegraphs()
	var aiming_ok := aiming.size() == 1
	if aiming_ok:
		var entry := aiming[0] as Dictionary
		aiming_ok = (is_equal_approx(float(entry.get("urgency", -1.0)), 0.6)
			and (entry.get("start", Vector2.ZERO) as Vector2).is_equal_approx(start - controller.camera)
			and (entry.get("direction", Vector2.ZERO) as Vector2).is_equal_approx(Vector2.RIGHT))
	boss.rays[0]["delay"] = 120
	var cooldown := view.boss_ray_telegraphs()
	boss.rays[0]["delay"] = 30
	boss.rays[0]["firing"] = true
	var firing := view.boss_ray_telegraphs()
	boss.rays[0]["delay"] = 0
	boss.rays[0]["firing"] = false
	var idle := view.boss_ray_telegraphs()
	_check("télégraphe rayon : compte à rebours 30 pas seulement",
		aiming_ok and cooldown.is_empty() and firing.is_empty() and idle.is_empty(),
		"aiming=%d cooldown=%d firing=%d idle=%d" % [aiming.size(), cooldown.size(),
			firing.size(), idle.size()])
	boss.rays.clear()
	view.free()
	_end()


func _test_camera_bounds() -> void:
	_start("caméra et limites")
	var controller := _controller(_default_state())
	var bounds := controller.level.current.get("bounds", {}) as Dictionary
	controller.debug_place_ship(Vector2(25, 60))
	controller.set_input({"left": true, "up": true})
	for _index in range(240):
		controller.step()
	_check("caméra X dans les bornes", controller.camera.x >= float(bounds.get("left", 12)) - 0.1,
		"%.2f" % controller.camera.x)
	_check("caméra Y dans les bornes", controller.camera.y >= float(bounds.get("up", 12)) - 0.1,
		"%.2f" % controller.camera.y)
	var max_x := float(bounds.get("right", 900)) - 820.0 - 10.0
	_check("caméra X sous la borne haute", controller.camera.x <= max_x + 0.1,
		"%.2f <= %.2f" % [controller.camera.x, max_x])
	var screen := controller.screen_ship_position()
	_check("vaisseau maintenu dans l'écran", screen.x > -40.0 and screen.x < 860.0,
		str(screen))
	_end()
