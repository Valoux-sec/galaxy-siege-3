class_name GameTests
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


func run() -> Dictionary:
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
		return _report()
	_test_levels()
	_test_level_determinism()
	_test_terrain_tilesets()
	_test_ship_configurations()
	_test_ship_movement()
	_test_pointer_control()
	_test_touch_settings_and_synergies()
	_test_boss_ray_and_pause_hud()
	_test_camera_bounds()
	_test_weapon_differences()
	_test_new_weapon_mechanics()
	_test_turret_kit_progression()
	_test_weapon_shot_colors()
	_test_weapon_cadence()
	_test_fire_rate_bonus()
	_test_charged_laser()
	_test_laser_integration()
	_test_projectile_lifecycle()
	_test_collisions_and_damage()
	_test_shields()
	_test_ignored_hit_consumes_projectile()
	_test_hd_shields()
	_test_hd_protoshields()
	_test_special_modules()
	_test_defeat()
	_test_victory()
	_test_battle_report()
	_test_win_panel_validation()
	_test_state_transitions()
	_test_resources()
	_test_resource_borders()
	_test_container_supply()
	_test_container_persistence()
	_test_assets()
	_test_background_variety()
	_test_level_environments()
	await _test_hud_scaling()
	await _test_world_resolution()
	await _test_wide_panels()
	await _test_reward_navigation()
	_test_render_golden_metric()
	_test_hd_turret_l1_model()
	_test_hd_turret_l2_model()
	_test_hd_turret_l3_model()
	_test_hd_turret_l4_model()
	_test_hd_turret_l5_model()
	_test_aliengun_l1_model()
	_test_aliengun_hd_levels()
	_test_rifle_hd_shot()
	_test_rifle_hd_levels()
	_test_multiple_levels_and_configs()
	_release_controllers()
	_release_runtime_modules()
	return _report()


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
		var detached_effects := controller.effects
		controller.cleanup()
		if detached_effects != null and not detached_effects.is_inside_tree():
			detached_effects.free()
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
		# Le PNG HD est rogné (ex. 2010 × 469 pour Tiles_s4) : les cadres
		# restent sur la grille logique 8 × 2 de 64 px × zoom, décalés de la
		# marge rognée pour retomber sur la feuille 512 × 128 d'origine.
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
			atlas != null and atlas.get_width() >= 500 and atlas.get_height() >= 128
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
	var fuel_start := controller.ship.current_fuel
	controller.set_input({"up": true})
	for _index in range(60):
		controller.step()
	_check("poussée vers le haut", controller.ship.position.y < start_y,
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


func _test_weapon_differences() -> void:
	_start("différences entre armes")
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var expected := {
		10: {"damage": 1, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		15: {"damage": 1, "speed": 10.0, "kind": "bullet", "stretch": 4.0},
		30: {"damage": 6, "speed": 2.5, "kind": "rocket", "stretch": 1.0},
		35: {"damage": 2, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		36: {"damage": 10, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		50: {"damage": 3, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		60: {"damage": 8, "speed": 18.0, "kind": "rail", "stretch": 1.0},
		61: {"damage": 3, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		62: {"damage": 4, "speed": 0.0, "kind": "arc", "stretch": 1.0},
	}
	for type_id in expected.keys():
		var module := _module_of_type(controller, int(type_id))
		_check("type %d présent" % type_id, module != null)
		if module == null:
			continue
		controller.projectiles.clear()
		var projectile := controller.projectiles.spawn_weapon_projectile(
			module, module.position, -PI / 2.0, controller.objective)
		_check("type %d projectile créé" % type_id, projectile != null)
		if projectile == null:
			continue
		var rule: Dictionary = expected[type_id]
		_check("type %d dégâts" % type_id, projectile.damage == int(rule["damage"]),
			"%d" % projectile.damage)
		_check("type %d type de projectile" % type_id, projectile.kind == str(rule["kind"]),
			projectile.kind)
		_check("type %d vitesse initiale" % type_id,
			is_equal_approx(projectile.velocity.length(), float(rule["speed"])),
			"%.2f" % projectile.velocity.length())
		_check("type %d étirement" % type_id,
			is_equal_approx(projectile.stretch, float(rule["stretch"])),
			"%.2f" % projectile.stretch)
		if type_id == 30:
			_check("roquette : 4 redirections", projectile.redirects == 4)
			_check("roquette : niveau conservé", projectile.level == module.level)
	_check("neuf armes distinctes", controller.weapons.modules.size() == 9)
	# Gun.updtaeView : `fire.midX = 3` n'est jamais écrasé (l'AS3 n'appelle pas
	# `getMidpointFromTexture`), le feu est donc 3 px devant la sortie de balle.
	var laser_module := _module_of_type(controller, 15)
	var plasma_module := _module_of_type(controller, 36)
	var rocket_module := _module_of_type(controller, 30)
	_check("tourelles laser, plasma et roquette en jeu",
		laser_module != null and plasma_module != null and rocket_module != null)
	if laser_module != null:
		var laser_gun := laser_module.gun
		laser_gun.angle = -PI / 2.0
		var flash_gap := laser_gun.flash_position() - laser_gun.muzzle_position()
		_check("feu de bouche 3 px devant la bouche",
			flash_gap.is_equal_approx(Vector2(0, -GameGun.FLASH_OFFSET)), str(flash_gap))
		# Gun.shoot : `midXspeed = backforce`, le canon recule puis revient.
		laser_gun.recoil = 0.0
		laser_gun.recoil_speed = 0.0
		laser_gun.kick()
		for _index in range(4):
			laser_gun.update_recoil()
		_check("canon reculé après le tir", laser_gun.recoil < -0.5,
			str(laser_gun.recoil))
		for _index in range(40):
			laser_gun.update_recoil()
		_check("canon revenu au repos", absf(laser_gun.recoil) < 0.5,
			str(laser_gun.recoil))
	if plasma_module != null:
		# `backforce = -min(8, sqrt(damage))` : plus l'arme frappe fort, plus
		# elle recule (le plasma, 10 dégâts, donne -sqrt(10)).
		plasma_module.gun.recoil = 0.0
		plasma_module.gun.recoil_speed = 0.0
		plasma_module.gun.kick()
		_check("recul proportionnel aux dégâts (plasma)",
			is_equal_approx(plasma_module.gun.recoil_speed, -sqrt(10.0)),
			str(plasma_module.gun.recoil_speed))
	if rocket_module != null:
		# Gun.as : type 30 → `backforce = -1` ; l'enfant `rocket`, placé en
		# (0,0), ne subit pas `midX` : la roquette ne recule pas à l'écran.
		rocket_module.gun.recoil = 0.0
		rocket_module.gun.recoil_speed = 0.0
		rocket_module.gun.kick()
		_check("recul fixe de la roquette",
			is_equal_approx(rocket_module.gun.recoil_speed, -1.0),
			str(rocket_module.gun.recoil_speed))
		var rocket_layers := HangarAssets.module_layers(catalog.make_module(30, 1), 1)
		var rocket_flagged := 0
		var turret_layers := 0
		var turret_scale := Vector2.ZERO
		var turret_texture: Texture2D = null
		for value in rocket_layers:
			var layer := value as Dictionary
			if bool(layer.get("rocket", false)):
				rocket_flagged += 1
			elif bool(layer.get("weapon", false)):
				turret_layers += 1
				turret_scale = layer.get("scale", Vector2.ONE) as Vector2
				turret_texture = layer.get("texture", null) as Texture2D
		# Le boîtier de roquette fourni sert de sur-module : il tourne avec la
		# roquette et garde la logique de recul des canons.
		_check("seule la roquette est marquée non reculée",
			rocket_flagged == 1 and turret_layers == 1,
			"%d roquette / %d tourelle" % [rocket_flagged, turret_layers])
		_check("boîtier de roquette orienté avec la roquette",
			turret_texture == HangarAssets.rocket_base_art()
			and turret_scale.is_equal_approx(Vector2.ONE),
			"échelle %s" % turret_scale)
		# Repli sans le boîtier fourni : le châssis et la roquette restent, mais
		# aucune tourelle générée ne doit réapparaître.
		var fallback_module := catalog.make_module(30, 1)
		var fallback_key := HangarAssets._generated_key(fallback_module, 1)
		var cached_layers: Variant = HangarAssets._generated.get(fallback_key, null)
		var housing_key := "custom:rocket_base"
		var had_housing := HangarAssets._textures.has(housing_key)
		var cached_housing: Variant = HangarAssets._textures.get(housing_key, null)
		HangarAssets._generated.erase(fallback_key)
		HangarAssets._textures[housing_key] = null
		var fallback_layers := HangarAssets.module_layers(fallback_module, 1)
		var fallback_weapons := 0
		var fallback_rockets := 0
		var fallback_rocket_scale := Vector2.ZERO
		for value in fallback_layers:
			var layer := value as Dictionary
			if bool(layer.get("rocket", false)):
				fallback_rockets += 1
				fallback_rocket_scale = layer.get("scale", Vector2.ONE) as Vector2
			elif bool(layer.get("weapon", false)):
				fallback_weapons += 1
		var fallback_size := HangarAssets.rocket_module_size(1)
		var fallback_housing := Vector2(HangarAssets.ROCKET_BASE_TEXTURE_SIZE)
		_check("repli sans tourelle générée",
			fallback_layers.size() == 3 and fallback_weapons == 0
			and fallback_rockets == 1
			and fallback_rocket_scale.is_equal_approx(
				HangarAssets.rocket_module_draw_scale(1))
			and fallback_size.x <= fallback_housing.x
			and fallback_size.y <= fallback_housing.y,
			"%d couches / %d arme / %d roquette / %s" % [
				fallback_layers.size(), fallback_weapons, fallback_rockets,
				fallback_size])
		if cached_layers != null:
			HangarAssets._generated[fallback_key] = cached_layers
		else:
			HangarAssets._generated.erase(fallback_key)
		if had_housing:
			HangarAssets._textures[housing_key] = cached_housing
		else:
			HangarAssets._textures.erase(housing_key)
	_end()


func _test_new_weapon_mechanics() -> void:
	_start("armes 60/61/62 : art, salve, perforation et chaîne")
	var tier_ok := true
	var metrics_ok := true
	var prefixes := {60: "railgun", 61: "scatter", 62: "tesla"}
	for type_id in prefixes.keys():
		for level in [1, 8, 15]:
			var source := catalog.make_module(int(type_id), level)
			if source == null:
				tier_ok = false
				continue
			var expected_tier := 1 if level <= 7 else (2 if level <= 14 else 3)
			var expected_path := "res://assets/sprites/%s_tier%d.png" % [prefixes[type_id], expected_tier]
			if not HangarAssets.uses_hd_turret_art(source) \
					or HangarAssets.hd_turret_art_path(int(type_id), level) != expected_path:
				tier_ok = false
			var metrics := HangarAssets.hd_turret_art_metrics(int(type_id), level)
			# Hauteur visible : un dessin charnu (22 à 34 px pour 60 px de large),
			# ni une brindille ni un pavé qui écraserait le châssis.
			var visible_height := float(metrics.get("visibleHeight", 0.0))
			if metrics.is_empty() \
					or absf(float(metrics.get("muzzle", 0.0)) - 46.0) > 0.05 \
					or absf(float(metrics.get("visibleWidth", 0.0)) - 60.0) > 0.05 \
					or visible_height < 22.0 or visible_height > 34.0:
				metrics_ok = false
	_check("tourelles 60/61/62 : 9 PNG utilisés", tier_ok)
	_check("tourelles 60/61/62 : bouche 46 px, largeur 60 px, hauteur 22-34 px", metrics_ok)
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var scatter := _module_of_type(controller, 61)
	controller.projectiles.clear()
	var far_target := CombatTarget.new()
	far_target.configure("loin", Vector2(400, 100), 15.0, 50)
	var volley := controller.projectiles.spawn_scatter_volley(
		scatter, Vector2(200, 400), -PI / 2.0, far_target)
	_check("canon 61 : 3 plombs", scatter != null and volley.size() == scatter.pellets
		and volley.size() >= 3, str(volley.size()))
	var spread_ok := volley.size() >= 3 \
		and absf(angle_difference(volley[0].velocity.angle(), volley[volley.size() - 1].velocity.angle())) > 0.2
	_check("canon 61 : éventail de 3 directions", spread_ok)
	var angles_before: Array = []
	for pellet in volley:
		angles_before.append(pellet.velocity.angle())
	controller.projectiles.update([far_target], [])
	var stable := true
	for index in range(volley.size()):
		var pellet: GameProjectile = volley[index]
		if not pellet.finished \
				and absf(angle_difference(pellet.velocity.angle(), float(angles_before[index]))) > 0.001:
			stable = false
	_check("canon 61 : les plombs ne convergent pas", stable)
	var rail := _module_of_type(controller, 60)
	controller.projectiles.clear()
	var first := CombatTarget.new()
	first.configure("rail-a", Vector2(300, 200), 12.0, 30)
	var second := CombatTarget.new()
	second.configure("rail-b", Vector2(360, 200), 12.0, 30)
	var rail_shot := controller.projectiles.spawn_rail_projectile(
		rail, Vector2(240, 200), 0.0, first)
	_check("railgun : projectile créé", rail_shot != null)
	for _index in range(10):
		controller.projectiles.update([first, second], [])
	_check("railgun : deux cibles perforées", first.hp < 30 and second.hp < 30,
		"%d/%d" % [first.hp, second.hp])
	var tesla := _module_of_type(controller, 62)
	controller.projectiles.clear()
	var chain_a := CombatTarget.new()
	chain_a.configure("tesla-a", Vector2(300, 300), 10.0, 30)
	var chain_b := CombatTarget.new()
	chain_b.configure("tesla-b", Vector2(340, 300), 10.0, 30)
	var chain_c := CombatTarget.new()
	chain_c.configure("tesla-c", Vector2(420, 300), 10.0, 30)
	var arc := controller.projectiles.spawn_tesla_arc(
		tesla, Vector2(260, 300), 0.0, chain_a, [chain_a, chain_b, chain_c])
	_check("tesla : éclair créé", arc != null)
	_check("tesla : chaîne sur 2 cibles",
		chain_a.hp < 30 and chain_b.hp < 30 and chain_c.hp == 30,
		"%d/%d/%d" % [chain_a.hp, chain_b.hp, chain_c.hp])
	_end()


func _kit_roles(type_id: int, level: int) -> Array:
	var roles: Array = []
	for value in TURRET_KIT.static_layers(type_id, level):
		roles.append(str((value as Dictionary).get("kit_role", "")))
	return roles


func _count_kit_roles(roles: Array, prefix: String) -> int:
	var count := 0
	for value in roles:
		if str(value).begins_with(prefix):
			count += 1
	return count


func _kit_placements_by_role(recorder: KitLayerRecorder,
		role_by_texture: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for value in recorder.placements:
		var placement := value as Dictionary
		var role: Variant = role_by_texture.get(placement.get("texture"), null)
		if role != null:
			result[str(role)] = placement
	return result


func _test_turret_kit_progression() -> void:
	## Progression très graduelle des tourelles 60/61/62 : paliers de coque
	## 1/8/15, pièces secondaires débloquées à leur niveau (jamais 4 canons
	## avant 19, noyaux railgun 1→2→3 sans régression au palier 3), énergies
	## qui grandissent jusqu'à 1,0
	## au niveau 20, et rendu animé par calques (recul du canon seul, socle et
	## noyaux du socle fixes, pulsation déterministe).
	_start("kit tourelles 60/61/62 : progression et animation")
	_check("kit : manifeste chargé pour 60/61/62 seulement",
		TURRET_KIT.usable() and TURRET_KIT.has_kit(60)
		and TURRET_KIT.has_kit(61) and TURRET_KIT.has_kit(62)
		and not TURRET_KIT.has_kit(15))
	var barrels_ok := true
	var barrel_detail := ""
	for level in range(1, 21):
		var count := _count_kit_roles(_kit_roles(61, level), "cannon_barrel")
		var expected := 2
		if level >= 11 and level <= 18:
			expected = 3
		elif level >= 19:
			expected = 4
		if count != expected:
			barrels_ok = false
			barrel_detail = "niveau %d : %d canons au lieu de %d" % [level, count, expected]
			break
	_check("scatter : 2 canons (1-10), 3 (11-18), 4 seulement aux niveaux 19-20",
		barrels_ok, barrel_detail)
	var cores_ok := true
	var core_detail := ""
	for level in range(1, 21):
		var count := _count_kit_roles(_kit_roles(60, level), "energy_core")
		var expected := 1
		if level >= 11 and level <= 18:
			expected = 2
		elif level >= 19:
			expected = 3
		if count != expected:
			cores_ok = false
			core_detail = "niveau %d : %d noyaux au lieu de %d" % [level, count, expected]
			break
	_check("railgun : noyaux 1 (1-10), 2 (11-18, dont palier 3 dès 15), 3 (19-20)",
		cores_ok, core_detail)
	var gate_ok := true
	var gate_detail := ""
	var gates := [
		[60, 10, "energy_core_rear", false], [60, 11, "energy_core_rear", true],
		[60, 14, "energy_core_front", false], [60, 15, "energy_core_front", true],
		[60, 18, "energy_core_left", false], [60, 19, "energy_core_left", true],
		[61, 10, "cannon_barrel2", false], [61, 11, "cannon_barrel2", true],
		[61, 10, "vent_glow_barrel2", false], [61, 11, "vent_glow_barrel2", true],
		[61, 18, "cannon_barrel4", false], [61, 19, "cannon_barrel4", true],
		[61, 18, "muzzle_glow_barrel4", false], [61, 19, "muzzle_glow_barrel4", true],
	]
	for entry in gates:
		var level := int(entry[1])
		var role := str(entry[2])
		var visible := _kit_roles(int(entry[0]), level).has(role)
		if visible != bool(entry[3]):
			gate_ok = false
			gate_detail = "type %d niveau %d : %s %s" % [int(entry[0]), level, role,
				"présent" if visible else "absent"]
			break
	_check("déblocages : noyaux railgun 11 puis 19 (avant dès le palier 3), canon central 11, 4e canon 19",
		gate_ok, gate_detail)
	var orb_early := Vector2.ZERO
	var orb_late := Vector2.ZERO
	for value in TURRET_KIT.static_layers(62, 1):
		var layer := value as Dictionary
		if str(layer.get("kit_role", "")) == "energy_orb":
			orb_early = layer.get("scale", Vector2.ZERO) as Vector2
	for value in TURRET_KIT.static_layers(62, 20):
		var layer := value as Dictionary
		if str(layer.get("kit_role", "")) == "energy_orb":
			orb_late = layer.get("scale", Vector2.ZERO) as Vector2
	var tesla_geo_one := TURRET_KIT._geometry(TURRET_KIT.entry_for(62, 1))
	var tesla_geo_twenty := TURRET_KIT._geometry(TURRET_KIT.entry_for(62, 20))
	_check("tesla : orbe à 0,82 de l'échelle au niveau 1, 1,0 au niveau 20",
		orb_late.x > 0.0
		and is_equal_approx(orb_early.x, float(tesla_geo_one["scale"]) * 0.82)
		and is_equal_approx(orb_late.x, float(tesla_geo_twenty["scale"])))
	var growth_probe := {"scale_from": 0.82}
	_check("croissance linéaire : 0,82 au niveau 1, 1,0 au niveau 20, calque sans scale_from fixe",
		is_equal_approx(TURRET_KIT.level_scale(growth_probe, 1), 0.82)
		and is_equal_approx(TURRET_KIT.level_scale(growth_probe, 20), 1.0)
		and TURRET_KIT.level_scale(growth_probe, 10) > 0.9
		and is_equal_approx(TURRET_KIT.level_scale({"role": "base"}, 1), 1.0))
	var full_ok := true
	var full_detail := ""
	for type_id in [60, 61, 62]:
		var entry := TURRET_KIT.entry_for(int(type_id), 20)
		var geo := TURRET_KIT._geometry(entry)
		var layers := TURRET_KIT.static_layers(int(type_id), 20)
		var expected_count := (entry.get("layers", []) as Array).size()
		if layers.size() != expected_count:
			full_ok = false
			full_detail = "type %d : %d calques au lieu de %d" % [type_id, layers.size(), expected_count]
			break
		for value in layers:
			var layer := value as Dictionary
			var layer_scale := layer.get("scale", Vector2.ZERO) as Vector2
			var offset := layer.get("offset", Vector2.ZERO) as Vector2
			if not layer_scale.is_equal_approx(Vector2.ONE * float(geo["scale"])) \
					or not offset.is_equal_approx(geo["base_offset"] as Vector2):
				full_ok = false
				full_detail = "type %d : calque %s hors échelle 1,0" % [type_id,
					str(layer.get("kit_role", ""))]
				break
		if not full_ok:
			break
	_check("niveau 20 : tous les calques visibles à l'échelle 1,0 = art source exact",
		full_ok, full_detail)
	var source := catalog.make_module(61, 10)
	var kit_count := 0
	for value in HangarAssets.module_layers(source, 1):
		if bool((value as Dictionary).get("kit", false)):
			kit_count += 1
	_check("hangar : module_layers passe par les calques du kit (niveau 10 : 6 calques)",
		kit_count == 6, str(kit_count))
	# Rendu animé : sonde sans image (transformations et modulateurs seuls).
	var recorder := KitLayerRecorder.new()
	var module_probe := KitModuleProbe.new()
	module_probe.type_id = 61
	module_probe.level = 19
	module_probe.cell = Vector2i(2, 3)
	var gun_probe := KitGunProbe.new()
	module_probe.gun = gun_probe
	var angle := 0.6
	var at := Vector2(120, 80)
	var role_by_texture: Dictionary = {}
	var static_base := Vector2.ZERO
	var static_count := 0
	for value in TURRET_KIT.static_layers(61, 19):
		var layer := value as Dictionary
		static_count += 1
		role_by_texture[layer["texture"]] = str(layer.get("kit_role", ""))
		if str(layer.get("kit_role", "")) == "base":
			static_base = layer["offset"] as Vector2
	var drew := TURRET_KIT.draw(recorder, module_probe, at, angle, 0, Color.WHITE)
	_check("dessin animé : les 10 calques du scatter niveau 19 sont dessinés",
		drew and recorder.placements.size() == static_count and static_count == 10,
		"%d/%d" % [recorder.placements.size(), static_count])
	var base_ok := false
	var rotation_ok := true
	var rest_positions := _kit_placements_by_role(recorder, role_by_texture)
	for value in rest_positions.values():
		var placement := value as Dictionary
		if not is_equal_approx(float(placement.get("rotation", 0.0)), angle):
			rotation_ok = false
	var base_placement: Dictionary = rest_positions.get("base", {})
	if not base_placement.is_empty():
		base_ok = (base_placement["position"] as Vector2).is_equal_approx(
			at + static_base.rotated(angle)) \
			and (base_placement["modulate"] as Color).is_equal_approx(Color.WHITE)
	_check("dessin animé : toutes les couches tournent de l'angle de visée, socle au repos exact",
		rotation_ok and base_ok)
	# Recul : chaque famille a ses rôles mobiles ; socle et noyaux restent fixes.
	var expected_recoil := Vector2(-4.0, 0.0)
	var recoil_ok := true
	var recoil_detail := ""
	for type_value in [60, 61, 62]:
		var type_id := int(type_value)
		var recoil_entry := TURRET_KIT.entry_for(type_id, 19)
		var recoil_geo := TURRET_KIT._geometry(recoil_entry)
		var recoil_center := recoil_geo["center"] as Vector2
		var recoil_roles: Dictionary = {}
		var pivot_by_role: Dictionary = {}
		for value in TURRET_KIT.static_layers(type_id, 19):
			var layer := value as Dictionary
			var role := str(layer.get("kit_role", ""))
			recoil_roles[layer["texture"]] = role
			for layer_value in recoil_entry.get("layers", []):
				var source_layer := layer_value as Dictionary
				if str(source_layer.get("role", "")) == role:
					var pivot := source_layer.get("pivot", [0.0, 0.0]) as Array
					pivot_by_role[role] = Vector2(float(pivot[0]), float(pivot[1]))
					break
		var recoil_probe := KitModuleProbe.new()
		recoil_probe.type_id = type_id
		recoil_probe.level = 19
		recoil_probe.cell = Vector2i(2, 3)
		recoil_probe.gun = KitGunProbe.new()
		recorder.reset()
		TURRET_KIT.draw(recorder, recoil_probe, at, angle, 0, Color.WHITE)
		var rest_by_role := _kit_placements_by_role(recorder, recoil_roles)
		(recoil_probe.gun as KitGunProbe).recoil = -4.0
		recorder.reset()
		TURRET_KIT.draw(recorder, recoil_probe, at, angle, 0, Color.WHITE)
		var kicked_positions := _kit_placements_by_role(recorder, recoil_roles)
		for role_value in rest_by_role.keys():
			var role := str(role_value)
			var rest_placement := rest_by_role[role] as Dictionary
			var kicked_placement := kicked_positions.get(role, {}) as Dictionary
			if kicked_placement.is_empty():
				recoil_ok = false
				recoil_detail = "type %d : %s non dessiné au recul" % [type_id, role]
				break
			# Position du pivot de chaque calque dans le repère de la tourelle :
			# la pulsation du `kick` déplace le centre de la texture autour du
			# pivot, pas le pivot lui-même ; seul le recul déplace canon et effets.
			var pivot := pivot_by_role.get(role, Vector2.ZERO) as Vector2
			var rest_pivot := ((rest_placement["position"] as Vector2) - at).rotated(-angle) \
				+ (rest_placement["scale"] as Vector2) * (pivot - recoil_center)
			var kicked_pivot := ((kicked_placement["position"] as Vector2) - at).rotated(-angle) \
				+ (kicked_placement["scale"] as Vector2) * (pivot - recoil_center)
			var delta := kicked_pivot - rest_pivot
			var should_recoil := role.begins_with("cannon_barrel") or role.begins_with("muzzle_glow_barrel") \
				or role.begins_with("vent_glow_barrel") or role == "cannon" or role == "beam" \
				or role == "muzzle_glow" or role == "energy_orb" or role == "lightning"
			if should_recoil:
				if not delta.is_equal_approx(expected_recoil):
					recoil_ok = false
					recoil_detail = "type %d : %s recule de %s" % [type_id, role, str(delta)]
					break
			elif not delta.is_zero_approx():
				recoil_ok = false
				recoil_detail = "type %d : %s bouge de %s" % [type_id, role, str(delta)]
				break
		if not recoil_ok:
			break
	_check("recul : canons et effets reculent (Railgun, Scatter, Tesla), socle et noyaux fixes",
		recoil_ok, recoil_detail)
	# Ordre de dessin imposé par z : foyer Scatter derrière la grille, canons
	# sous le socle, orbe Tesla puis éclairs au-dessus de la fourche.
	var order_ok := true
	var order_detail := ""
	var order_checks := [
		[61, 19, [["energy_core", "cannon_barrel1"], ["energy_core", "base"],
			["base", "muzzle_glow_barrel1"]]],
		[62, 19, [["cannon", "base"], ["base", "energy_core"],
			["base", "energy_orb"], ["energy_orb", "lightning"]]],
		[60, 19, [["cannon", "base"], ["base", "beam"],
			["beam", "muzzle_glow"], ["base", "energy_core"]]],
	]
	for spec_value in order_checks:
		var spec := spec_value as Array
		var type_id := int(spec[0])
		var level := int(spec[1])
		var order_roles: Dictionary = {}
		for value in TURRET_KIT.static_layers(type_id, level):
			var layer := value as Dictionary
			order_roles[layer["texture"]] = str(layer.get("kit_role", ""))
		var order_probe := KitModuleProbe.new()
		order_probe.type_id = type_id
		order_probe.level = level
		order_probe.cell = Vector2i(1, 1)
		order_probe.gun = KitGunProbe.new()
		recorder.reset()
		TURRET_KIT.draw(recorder, order_probe, at, 0.0, 0, Color.WHITE)
		var drawn_roles: Array = []
		for value in recorder.placements:
			drawn_roles.append(str(order_roles.get((value as Dictionary).get("texture"), "")))
		for pair_value in (spec[2] as Array):
			var pair := pair_value as Array
			var before := drawn_roles.find(str(pair[0]))
			var after := drawn_roles.find(str(pair[1]))
			if before < 0 or after < 0 or before >= after:
				order_ok = false
				order_detail = "type %d : %s (%d) avant %s (%d)" % [type_id,
					str(pair[0]), before, str(pair[1]), after]
				break
		if not order_ok:
			break
	_check("ordre de dessin : foyer Scatter derrière la grille, orbe Tesla puis éclairs",
		order_ok, order_detail)
	# Pulsation Tesla : déterministe, animée, et orbe plus petite au niveau 1.
	var tesla_probe := KitModuleProbe.new()
	tesla_probe.type_id = 62
	tesla_probe.level = 15
	tesla_probe.cell = Vector2i(4, 1)
	tesla_probe.gun = KitGunProbe.new()
	var tesla_roles: Dictionary = {}
	for value in TURRET_KIT.static_layers(62, 15):
		var layer := value as Dictionary
		tesla_roles[layer["texture"]] = str(layer.get("kit_role", ""))
	var orb_frames: Array = []
	for step in [0, 0, 14]:
		recorder.reset()
		TURRET_KIT.draw(recorder, tesla_probe, at, 0.0, int(step), Color.WHITE)
		var orb_placement: Dictionary = _kit_placements_by_role(recorder, tesla_roles).get("energy_orb", {})
		orb_frames.append([orb_placement.get("scale", Vector2.ZERO),
			orb_placement.get("modulate", Color.WHITE),
			orb_placement.get("position", Vector2.ZERO)])
	var same_frames := (orb_frames[0][0] as Vector2).is_equal_approx(orb_frames[1][0] as Vector2) \
		and (orb_frames[0][1] as Color).is_equal_approx(orb_frames[1][1] as Color) \
		and (orb_frames[0][2] as Vector2).is_equal_approx(orb_frames[1][2] as Vector2)
	var animated := not (orb_frames[0][0] as Vector2).is_equal_approx(orb_frames[2][0] as Vector2) \
		or not (orb_frames[0][1] as Color).is_equal_approx(orb_frames[2][1] as Color)
	var tesla_roles_one: Dictionary = {}
	for value in TURRET_KIT.static_layers(62, 1):
		var layer := value as Dictionary
		tesla_roles_one[layer["texture"]] = str(layer.get("kit_role", ""))
	tesla_probe.level = 1
	recorder.reset()
	TURRET_KIT.draw(recorder, tesla_probe, at, 0.0, 0, Color.WHITE)
	var orb_level_one: Dictionary = _kit_placements_by_role(recorder, tesla_roles_one).get("energy_orb", {})
	var orb_scale_one := (orb_level_one.get("scale", Vector2.ZERO) as Vector2).x
	var orb_scale_fifteen := (orb_frames[0][0] as Vector2).x
	var orb_growth_ratio := orb_scale_one / orb_scale_fifteen if orb_scale_fifteen > 0.0 else 0.0
	var tesla_geo_fifteen := TURRET_KIT._geometry(TURRET_KIT.entry_for(62, 15))
	var expected_ratio := (float(tesla_geo_one["scale"]) * 0.82) \
		/ (float(tesla_geo_fifteen["scale"]) * TURRET_KIT.level_scale({"scale_from": 0.82}, 15))
	_check("tesla : pulsation déterministe et orbe animée plus petite au niveau 1",
		same_frames and animated and absf(orb_growth_ratio - expected_ratio) < 0.001,
		"n1/n15=%.3f (attendu %.3f)" % [orb_growth_ratio, expected_ratio])
	# Repli : une texture du kit manquante vide les calques du kit et laisse
	# `HangarAssets._add_gun` poser le composite PNG du palier.
	var missing_file := "scatter/tier1/turret_energy_core.png"
	var cached_texture: Texture2D = TURRET_KIT._textures.get(missing_file, null) as Texture2D
	TURRET_KIT._textures.erase(missing_file)
	TURRET_KIT._failed[missing_file] = true
	var blocked_layers := TURRET_KIT.static_layers(61, 3)
	var fallback_layers: Array = []
	HangarAssets._add_gun(fallback_layers, catalog.make_module(61, 3))
	TURRET_KIT._failed.erase(missing_file)
	if cached_texture != null:
		TURRET_KIT._textures[missing_file] = cached_texture
	var restored_layers := TURRET_KIT.static_layers(61, 3)
	var composite_texture: Texture2D = null
	for value in fallback_layers:
		var layer := value as Dictionary
		if not bool(layer.get("kit", false)) and bool(layer.get("weapon", false)):
			composite_texture = layer.get("texture", null) as Texture2D
	# Manifeste absent (index vide) : même repli, sans toucher au disque.
	var saved_index := TURRET_KIT._index
	TURRET_KIT._index = {}
	var no_manifest_layers := TURRET_KIT.static_layers(61, 3)
	TURRET_KIT._index = saved_index
	_check("repli : texture ou manifeste absent → calques vides et composite PNG du palier",
		blocked_layers.is_empty() and no_manifest_layers.is_empty()
		and fallback_layers.size() == 1 and composite_texture != null
		and restored_layers.size() == 6,
		"%d/%d/%d/%d" % [blocked_layers.size(), fallback_layers.size(),
			restored_layers.size(), no_manifest_layers.size()])
	# Effets partagés du manifeste : flash de bouche et chargement ancrés sur la
	# bouche, projectile et explosion centrés ; largeur dense = `game_width`.
	var effect_keys: Array = []
	var effects_ok := true
	var effects_detail := ""
	for type_id in [60, 61, 62]:
		for spec in [["muzzle_flash", "muzzle"], ["projectile", "center"],
				["charge", "muzzle"]]:
			var key := TURRET_KIT.effect_key(type_id, str(spec[0]))
			var entry := TURRET_KIT.effect_entry(key)
			if key.is_empty() or entry.is_empty() \
					or TURRET_KIT.effect_anchor(key) != str(spec[1]) \
					or TURRET_KIT.effect_texture(key) == null:
				effects_ok = false
				effects_detail = "type %d %s → '%s'" % [type_id, str(spec[0]), key]
				break
			effect_keys.append(key)
		if not effects_ok:
			break
	if effects_ok:
		var explosion_entry := TURRET_KIT.effect_entry("explosion")
		if TURRET_KIT.effect_key(60, "explosion") != "explosion" \
				or TURRET_KIT.effect_key(61, "explosion") != "explosion" \
				or TURRET_KIT.effect_key(62, "explosion") != "explosion" \
				or explosion_entry.is_empty() \
				or TURRET_KIT.effect_anchor("explosion") != "center" \
				or TURRET_KIT.effect_texture("explosion") == null \
				or not TURRET_KIT.effect_key(15, "muzzle_flash").is_empty():
			effects_ok = false
			effects_detail = "explosion ou type hors kit"
		effect_keys.append("explosion")
	_check("effets du kit : 10 clés (flash, projectile, chargement ×3 + explosion), ancres du manifeste",
		effects_ok and effect_keys.size() == 10, effects_detail)
	var geometry_ok := effects_ok
	var geometry_detail := ""
	if geometry_ok:
		for key_value in effect_keys:
			var key := str(key_value)
			var entry := TURRET_KIT.effect_entry(key)
			var dense: Array = entry.get("dense_rect", [])
			var canvas: Array = entry.get("canvas", [])
			var pivot: Array = entry.get("pivot", [])
			if dense.size() < 3 or canvas.size() < 2 or pivot.size() < 2:
				geometry_ok = false
				geometry_detail = "%s : géométrie absente" % key
				break
			var expected_scale := float(entry["game_width"]) / float(dense[2])
			var texture := TURRET_KIT.effect_texture(key)
			if texture == null \
					or absf(TURRET_KIT.effect_scale(key) - expected_scale) > 0.0001 \
					or absf(float(dense[2]) * TURRET_KIT.effect_scale(key) \
						- float(entry["game_width"])) > 0.001 \
					or texture.get_size() != Vector2(float(canvas[0]), float(canvas[1])):
				geometry_ok = false
				geometry_detail = "%s : échelle %.4f / largeur %.1f" % [key,
					TURRET_KIT.effect_scale(key), float(dense[2]) * TURRET_KIT.effect_scale(key)]
				break
			recorder.reset()
			var drawn_effect: bool = TURRET_KIT.draw_effect(recorder, key,
				Vector2(120, 80), 0.6, 1.25, 0.5, Color(1, 1, 1, 1))
			if not drawn_effect or recorder.placements.size() != 1:
				geometry_ok = false
				geometry_detail = "%s : non dessiné" % key
				break
			var placement := recorder.placements[0] as Dictionary
			var pos := placement.get("position", Vector2.ZERO) as Vector2
			var drawn_scale := placement.get("scale", Vector2.ZERO) as Vector2
			var mod := placement.get("modulate", Color.WHITE) as Color
			var rect := placement.get("rect", Rect2()) as Rect2
			var expected_pivot := Vector2(float(pivot[0]), float(pivot[1]))
			if not pos.is_equal_approx(Vector2(120, 80)) \
					or absf(float(placement.get("rotation", 0.0)) - 0.6) > 0.0001 \
					or not drawn_scale.is_equal_approx(Vector2.ONE * expected_scale * 1.25) \
					or absf(mod.a - 0.5) > 0.001 or rect.position != -expected_pivot \
					or rect.size != texture.get_size():
				geometry_ok = false
				geometry_detail = "%s : pose %s %s %s" % [key, str(pos),
					str(drawn_scale), str(mod)]
				break
	_check("effets du kit : échelle = game_width / largeur dense, pivot du canevas sur l'ancre",
		geometry_ok, geometry_detail)
	# Feu de bouche : flash du kit sur la bouche pour 60/61/62, animation 87
	# d'origine pour les autres types (et si la texture du kit manque).
	var muzzle_ok := true
	var muzzle_detail := ""
	var muzzle_keys := {60: "rail_muzzle_flash", 61: "scatter_muzzle_flash",
		62: "tesla_muzzle_flash"}
	for type_id in [60, 61, 62]:
		var flash := GameEffect.create_shot_muzzle(int(type_id),
			Vector2(40, 30), Vector2(43, 31), 0.9, 5, 1)
		if flash == null or flash.kit_effect != str(muzzle_keys[type_id]) \
				or not flash.position.is_equal_approx(Vector2(40, 30)) \
				or flash.texture_id != -1 or not is_equal_approx(flash.rotation, 0.9) \
				or flash.max_life <= 0.0 or flash.kit_grow <= 0.0:
			muzzle_ok = false
			muzzle_detail = "type %d : %s" % [type_id, flash.kit_effect if flash != null else "null"]
			break
	if muzzle_ok:
		var plain := GameEffect.create_shot_muzzle(15, Vector2(40, 30), Vector2(43, 31),
			0.9, 5, 1)
		if plain == null or not plain.kit_effect.is_empty() or plain.texture_id != 87 \
				or not plain.position.is_equal_approx(Vector2(43, 31)):
			muzzle_ok = false
			muzzle_detail = "type 15 non kit"
	if muzzle_ok:
		var flash_file := str(TURRET_KIT.effect_entry("rail_muzzle_flash").get("file", ""))
		var saved_flash: Texture2D = TURRET_KIT._textures.get(flash_file, null) as Texture2D
		TURRET_KIT._textures.erase(flash_file)
		TURRET_KIT._failed[flash_file] = true
		var fallback_flash := GameEffect.create_shot_muzzle(60, Vector2(40, 30),
			Vector2(43, 31), 0.9, 5, 1)
		TURRET_KIT._failed.erase(flash_file)
		if saved_flash != null:
			TURRET_KIT._textures[flash_file] = saved_flash
		if fallback_flash == null or not fallback_flash.kit_effect.is_empty() \
				or fallback_flash.texture_id != 87 \
				or not fallback_flash.position.is_equal_approx(Vector2(43, 31)):
			muzzle_ok = false
			muzzle_detail = "repli flash 60"
	var flash_life := GameEffect.create_shot_muzzle(60, Vector2(40, 30),
		Vector2(43, 31), 0.0, 5, 0)
	for _step in range(20):
		flash_life.update()
	if muzzle_ok and not flash_life.finished:
		muzzle_ok = false
		muzzle_detail = "flash sans fin"
	if muzzle_ok:
		# Tir réel par WeaponSystem : les trois familles émettent leur flash
		# ancré à leur bouche, sans passer par l'écran ni par l'audio.
		var fire_ctrl := _controller(_catalog_state())
		fire_ctrl.debug_activate_objective()
		fire_ctrl.projectiles.clear()
		fire_ctrl.projectiles.effects.clear()
		var fire_modules: Array = []
		for type_id in [60, 61, 62]:
			fire_modules.append(_module_of_type(fire_ctrl, int(type_id)))
		for value in fire_modules:
			var module := value as GameShipModule
			# Une cible proche par tourelle : les trois modules du démo catalogue
			# sont éloignés les uns des autres sur la grille.
			var own_target := CombatTarget.new()
			own_target.configure("kit-fire-%d" % module.type_id,
				module.position + Vector2(80, 0), 20.0, 1000)
			module.gun.target = own_target
			module.gun.angle = (own_target.position - module.position).angle()
			module.current_delay = 0
		fire_ctrl.weapons.update(fire_ctrl.state.time_frames)
		var flashes_found := 0
		for value in fire_ctrl.projectiles.effects:
			var effect := value as GameEffect
			if effect == null or not effect.kit_effect.ends_with("_muzzle_flash"):
				continue
			flashes_found += 1
			var flash_type := 60 if effect.kit_effect.begins_with("rail") else (61 if effect.kit_effect.begins_with("scatter") else 62)
			var flash_module := _module_of_type(fire_ctrl, flash_type)
			if flash_module == null \
					or not effect.position.is_equal_approx(flash_module.gun.muzzle_position()):
				muzzle_ok = false
				muzzle_detail = "%s hors bouche" % effect.kit_effect
		if muzzle_ok and flashes_found != 3:
			muzzle_ok = false
			muzzle_detail = "%d flashs de bouche" % flashes_found
	_check("feu de bouche : flash du kit ancré bouche pour 60/61/62 au tir réel, animation 87 sinon ou sans kit",
		muzzle_ok, muzzle_detail)
	# Explosion : commune aux impacts 60/61/62 (factory + chaîne Tesla réelle) ;
	# les autres tirs gardent les impacts VFX.
	var hit_ok := true
	var hit_detail := ""
	for owner_type in [60, 61, 62]:
		var hit := GameEffect.create_weapon_hit(Vector2(70, 60), 4, Vector2.DOWN,
			int(owner_type))
		if hit == null or hit.kit_effect != "explosion" \
				or not hit.position.is_equal_approx(Vector2(70, 60)) \
				or hit.texture_id != -1 or hit.max_life <= 0.0:
			hit_ok = false
			hit_detail = "type %d : %s" % [owner_type, hit.kit_effect if hit != null else "null"]
			break
	if hit_ok:
		var plain_hit := GameEffect.create_weapon_hit(Vector2(70, 60), 4, Vector2.DOWN, 15)
		if plain_hit == null or not plain_hit.kit_effect.is_empty() \
				or plain_hit.vfx.is_empty():
			hit_ok = false
			hit_detail = "type 15 non kit"
	if hit_ok:
		# Tirs réels des trois familles : chaque impact ajoute l'explosion du kit.
		var hit_ctrl := _controller(_catalog_state())
		hit_ctrl.debug_activate_objective()
		var rail_mod := _module_of_type(hit_ctrl, 60)
		var scatter_mod := _module_of_type(hit_ctrl, 61)
		var coil := _module_of_type(hit_ctrl, 62)
		hit_ctrl.projectiles.clear()
		hit_ctrl.projectiles.effects.clear()
		var rail_target := CombatTarget.new()
		rail_target.configure("kit-rail", rail_mod.position + Vector2(80, 0), 10.0, 500)
		var rail_shot := hit_ctrl.projectiles.spawn_rail_projectile(rail_mod,
			rail_mod.position + Vector2(28, 0), 0.0, rail_target)
		for _step in range(14):
			hit_ctrl.projectiles.update([rail_target], [])
		var rail_kit := 0
		for value in hit_ctrl.projectiles.effects:
			if value is GameEffect and (value as GameEffect).kit_effect == "explosion":
				rail_kit += 1
		if hit_ok and (rail_shot == null or rail_target.hp >= 500 or rail_kit < 1):
			hit_ok = false
			hit_detail = "rail : pv %d / %d explosions kit" % [rail_target.hp, rail_kit]
		hit_ctrl.projectiles.clear()
		hit_ctrl.projectiles.effects.clear()
		var scatter_target := CombatTarget.new()
		scatter_target.configure("kit-scatter", scatter_mod.position + Vector2(70, 0),
			26.0, 500)
		var volley := hit_ctrl.projectiles.spawn_scatter_volley(scatter_mod,
			scatter_mod.position + Vector2(28, 0), 0.0, scatter_target)
		for _step in range(18):
			hit_ctrl.projectiles.update([scatter_target], [])
		var scatter_kit := 0
		for value in hit_ctrl.projectiles.effects:
			if value is GameEffect and (value as GameEffect).kit_effect == "explosion":
				scatter_kit += 1
		if hit_ok and (volley.is_empty() or scatter_target.hp >= 500 or scatter_kit < 1):
			hit_ok = false
			hit_detail = "scatter : pv %d / %d explosions kit" % [scatter_target.hp, scatter_kit]
		hit_ctrl.projectiles.clear()
		hit_ctrl.projectiles.effects.clear()
		var arc_target := CombatTarget.new()
		arc_target.configure("kit-tesla", coil.position + Vector2(60, 0), 10.0, 60)
		var arc_shot := hit_ctrl.projectiles.spawn_tesla_arc(coil,
			coil.position, 0.0, arc_target, [arc_target])
		var arc_kit_count := 0
		for value in hit_ctrl.projectiles.effects:
			var effect := value as GameEffect
			if effect != null and effect.kit_effect == "explosion":
				arc_kit_count += 1
		if hit_ok and (arc_shot == null or arc_kit_count != 1):
			hit_ok = false
			hit_detail = "tesla : %d explosions kit" % arc_kit_count
	_check("explosion : impacts réels 60/61/62 (rail, scatter, Tesla) en explosion du kit, VFX sinon",
		hit_ok, hit_detail)
	_end()


func _test_weapon_shot_colors() -> void:
	_start("couleur des tirs alignée sur la tourelle")
	# Trame de la texture 82 (`Bullet_1`) attendue pour chaque plage de niveaux :
	# Laser 1-5 rouge, Laser 6-20 bleu (faisceau cyan/bleu compris), Riffle
	# rouge-orangé, ALIENGUN rouge, Plasma vert, arme artisanale violette.
	var ranges := [
		[15, 1, 5, 0], [15, 6, 10, 1], [15, 11, 20, 1],
		[10, 1, 20, 0], [35, 1, 10, 0], [36, 1, 10, 5], [50, 1, 38, 2],
	]
	for entry in ranges:
		var type_id := int(entry[0])
		var from_level := int(entry[1])
		var to_level := int(entry[2])
		var frame := int(entry[3])
		var all_ok := true
		var bad_level := 0
		for level in range(from_level, to_level + 1):
			if GameShipModule.shot_frame_for(type_id, level) != frame:
				all_ok = false
				bad_level = level
				break
		_check("type %d niveaux %d-%d : trame %d" % [type_id, from_level,
			to_level, frame], all_ok,
			"niveau %d" % bad_level if not all_ok else "")
	# Données réelles : les trames choisies portent bien ces familles de couleur.
	var frame_families := {0: "rouge", 1: "bleu", 2: "violet", 5: "vert"}
	var frames_ok := true
	var frame_details: Array = []
	for frame_key in frame_families.keys():
		var frame_value := int(frame_key)
		var frame_texture := HangarAssets.texture(82, frame_value)
		var image := frame_texture.get_image() if frame_texture != null else null
		if image == null:
			frames_ok = false
			frame_details.append("%d sans image" % frame_value)
			continue
		var red := 0.0
		var green := 0.0
		var blue := 0.0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var pixel := image.get_pixel(x, y)
				if pixel.a < 0.4:
					continue
				red += pixel.r
				green += pixel.g
				blue += pixel.b
		var family := str(frame_families[frame_key])
		var matches := false
		match family:
			"rouge":
				matches = red > green * 1.3 and red > blue * 1.8
			"bleu":
				matches = blue > red * 1.4 and blue > green * 1.4
			"violet":
				matches = blue > green * 1.8 and red > green * 1.4
			"vert":
				matches = green > red * 1.4 and green >= blue * 0.95
		if not matches:
			frames_ok = false
			frame_details.append("%d %s (%.0f,%.0f,%.0f)" % [
				frame_value, family, red, green, blue])
	_check("trames 82 réelles : rouge 0, bleu 1, violet 2, vert 5",
		frames_ok, ", ".join(frame_details))
	# Modules réels : la trame du module et son feu de bouche suivent la règle.
	var samples := [
		[15, 1, 0], [15, 5, 0], [15, 6, 1], [15, 10, 1],
		[10, 5, 0], [35, 3, 0], [36, 5, 5], [50, 1, 2],
	]
	for sample in samples:
		var type_id := int(sample[0])
		var level := int(sample[1])
		var frame := int(sample[2])
		var crafted := {"R": 2, "G": 3, "B": 4} if type_id == 50 else {}
		var source := catalog.make_module(type_id, level, "store", Vector2i(-1, -1), 0,
			crafted)
		if source == null:
			_check("type %d niveau %d disponible" % [type_id, level], false)
			continue
		var runtime := _runtime_module(source)
		_check("type %d niveau %d : trame de tir %d" % [type_id, level, frame],
			runtime.bullet_frame == frame, "%d" % runtime.bullet_frame)
		_check("type %d niveau %d : feu de bouche %d" % [type_id, level,
			frame % 2], runtime.muzzle_frame() == frame % 2,
			"%d" % runtime.muzzle_frame())
	# Tirs réels : le projectile porte la trame du module sans changer sa
	# mécanique (le Laser 1 garde le type 1, l'étirement x4 et la vitesse 10).
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var expected_projectiles := {15: 0, 10: 0, 35: 0, 36: 5, 50: 2}
	for type_key in expected_projectiles.keys():
		var type_id := int(type_key)
		var expected_frame := int(expected_projectiles[type_key])
		var module := _module_of_type(controller, type_id)
		_check("type %d présent pour le tir réel" % type_id, module != null)
		if module == null:
			continue
		controller.projectiles.clear()
		var projectile := controller.projectiles.spawn_weapon_projectile(
			module, module.gun.muzzle_position(), -PI / 2.0, controller.objective)
		_check("type %d : projectile de trame %d" % [type_id, expected_frame],
			projectile != null and projectile.bullet_frame == expected_frame
			and projectile.bullet_type == module.bullet_type,
			"" if projectile == null else "trame %d / type %d" % [
				projectile.bullet_frame, projectile.bullet_type])
		if projectile != null:
			_check("type %d : vue sur la trame %d" % [type_id, expected_frame],
				GAME_VIEW.projectile_frame(projectile) == expected_frame,
				"%d" % GAME_VIEW.projectile_frame(projectile))
		if type_id == 15 and projectile != null:
			_check("laser 1 : mécanique laser conservée",
				projectile.kind == "bullet" and projectile.bullet_type == 1
				and is_equal_approx(projectile.stretch, 4.0)
				and is_equal_approx(projectile.velocity.length(), 10.0),
				"type %d, étirement %.1f, vitesse %.1f" % [
					projectile.bullet_type, projectile.stretch,
					projectile.velocity.length()])
	_end()


func _test_weapon_cadence() -> void:
	_start("cadence et acquisition")
	var state := _default_state()
	var rifle_source := _first_store(state, 10)
	var placed := state.place_from_store(rifle_source.id, Vector2i(3, 2))
	_check("riffle installé", bool(placed.get("ok", false)), str(placed))
	var controller := _controller(state)
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 100))
	controller.debug_activate_objective()
	for _index in range(90):
		controller.step()
	var shots := int(controller.projectiles.spawns_by_type.get("10", 0))
	_check("riffle tire", shots >= 1, str(shots))
	_check("riffle tire une salve de 2", shots >= 2, str(shots))
	var rifle_module := _module_of_type(controller, 10)
	_check("cible acquise", rifle_module != null and rifle_module.gun.target != null)
	_check("cadence initiale 22", rifle_module != null and rifle_module.delay == 90,
		str(rifle_module.delay) if rifle_module != null else "absent")
	_check("deux balles par salve", rifle_module != null and rifle_module.bullets_per_volley == 2)
	controller.set_input({"up": true})
	for _index in range(10):
		controller.step()
	_check("la cible reste l'objectif",
		controller.weapons.targets.has(controller.objective))
	_end()


func _test_fire_rate_bonus() -> void:
	_start("bonus de cadence CABIN_1")
	var state := _default_state()
	state.add_module(1, 1, "ship", Vector2i(3, 2))
	state.add_module(15, 1, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	_check("bonus détecté", controller.ship.improve_firerate == 1)
	var laser := _module_of_type(controller, 15)
	_check("laser installé", laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -100)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.target = controller.objective
		laser.gun.angle = -PI / 2.0
		controller.weapons._shoot(laser)
		_check("délai laser réduit de 25 %", laser.current_delay == 67,
			str(laser.current_delay))
	var plain := _default_state()
	plain.add_module(15, 1, "ship", Vector2i(5, 2))
	var plain_controller := _controller(plain)
	var plain_laser := _module_of_type(plain_controller, 15)
	if plain_laser != null:
		plain_controller.debug_activate_objective()
		plain_laser.current_delay = 0
		plain_laser.current_bullet = 1
		plain_laser.gun.target = plain_controller.objective
		plain_laser.gun.angle = -PI / 2.0
		plain_controller.weapons._shoot(plain_laser)
		_check("délai laser normal 90", plain_laser.current_delay == 90,
			str(plain_laser.current_delay))
	_end()


func _test_charged_laser() -> void:
	## Le Laser change de comportement au niveau 6 : charge, faisceau continu
	## de durée croissante, puis recharge. Les niveaux 1 à 5 gardent la balle.
	_start("laser chargé à partir du niveau 6")
	var expected_durations := [18, 24, 30, 36, 42]
	var previous_duration := 0
	for level in range(5, 11):
		var source := catalog.make_module(15, level)
		var runtime := _runtime_module(source)
		_check("niveau %d : type de tir" % level,
			runtime.uses_charged_laser() == (level >= 6),
			"chargé=%s" % runtime.uses_charged_laser())
		if level >= 6:
			var duration := runtime.charged_laser_beam_frames()
			_check("niveau %d : durée du faisceau" % level,
				duration == int(expected_durations[level - 6])
				and duration > previous_duration,
				"%d > %d" % [duration, previous_duration])
			previous_duration = duration
			var probe := GameProjectile.new()
			probe.setup_laser_beam(Vector2.ZERO, 0.0, runtime)
			var expected_damage := 1 if level <= 7 else 3
			_check("niveau %d : dégâts du faisceau (moitié arrondie)" % level,
				probe.beam_damage == expected_damage,
				"%d (module %d)" % [probe.beam_damage, runtime.damage])
		else:
			_check("niveau %d : aucun faisceau" % level,
				runtime.charged_laser_beam_frames() == 0)
	# Extension 11-20 : le faisceau continue de gagner 6 images par niveau
	# (42 au niveau 10, 102 au niveau 20) au lieu de plafonner à 42.
	for level in range(11, 21):
		var extended := _runtime_module(catalog.make_module(15, level))
		var expected_duration := 42 + (level - 10) * 6
		_check("niveau %d : faisceau prolongé (%d images)" % [level, expected_duration],
			extended.uses_charged_laser()
			and extended.charged_laser_beam_frames() == expected_duration,
			str(extended.charged_laser_beam_frames()))
	# Parcours réel : un Laser niveau 6 charge 36 frames, puis crée un faisceau.
	var state := _default_state()
	state.add_module(15, 6, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser niveau 6 en jeu", laser != null)
	if laser == null:
		_end()
		return
	controller.debug_activate_objective()
	controller.objective.position = laser.position + Vector2(0, -120)
	controller.objective.active = true
	laser.gun.target = controller.objective
	laser.gun.angle = -PI / 2.0
	laser.current_delay = 0
	controller.projectiles.clear()
	controller.weapons.update(1)
	_check("charge lancée avant le tir", laser.laser_charge_frames
		== laser.charged_laser_charge_frames()
		and controller.projectiles.count_by_kind("laser_beam") == 0,
		str(laser.laser_charge_frames))
	for index in range(laser.laser_charge_total):
		controller.weapons.update(index + 2)
	_check("faisceau créé après la charge",
		controller.projectiles.count_by_kind("laser_beam") == 1)
	var beam: GameProjectile = null
	if not controller.projectiles.projectiles.is_empty():
		beam = controller.projectiles.projectiles.back() as GameProjectile
	_check("faisceau niveau 6 de bonne durée",
		beam != null and beam.kind == "laser_beam"
		and laser.laser_beam_frames == 18 and beam.beam_owner == laser,
		str(laser.laser_beam_frames))
	_check("événement de tir de faisceau",
		not controller.weapons.shot_events.is_empty()
		and bool((controller.weapons.shot_events.back() as Dictionary).get("beam", false)))
	if beam != null:
		var hp_before := controller.objective.hp
		controller.projectiles.update(controller.weapons.targets, [])
		var hp_after_first := controller.objective.hp
		_check("le faisceau blesse la cible alignée",
			hp_after_first < hp_before,
			"%d -> %d" % [hp_before, hp_after_first])
		# Le tick suivante tombe six frames plus tard : aucune usure entre les
		# deux, puis un nouvel impact au sixième pas.
		for _index in range(5):
			controller.projectiles.update(controller.weapons.targets, [])
		_check("pas de dégâts entre deux ticks",
			controller.objective.hp == hp_after_first,
			"%d" % controller.objective.hp)
		controller.projectiles.update(controller.weapons.targets, [])
		_check("dégâts au sixième pas",
			controller.objective.hp < hp_after_first,
			"%d" % controller.objective.hp)
		# Le faisceau est relu sur le canon à chaque frame : position et angle
		# doivent suivre la tourelle, sans rester figés au point de départ.
		var muzzle_before := beam.position
		laser.position += Vector2(3, 5)
		laser.gun.angle = -PI / 3.0
		controller.projectiles.update(controller.weapons.targets, [])
		_check("le faisceau suit la bouche et l'angle",
			beam.position.is_equal_approx(laser.gun.muzzle_position())
			and is_equal_approx(beam.rotation, laser.gun.angle)
			and not beam.position.is_equal_approx(muzzle_before),
			"%s / %s" % [beam.position, laser.gun.muzzle_position()])
		laser.position -= Vector2(3, 5)
		laser.gun.angle = -PI / 2.0
		# Le rayon n'arrête pas au premier disque : deux cibles alignées
		# encaissent le même tick.
		var pierce_start := laser.gun.muzzle_position()
		var near_target := CombatTarget.new()
		near_target.configure("near", pierce_start + Vector2(0, -60), 12.0, 10)
		var far_target := CombatTarget.new()
		far_target.configure("far", pierce_start + Vector2(0, -140), 12.0, 10)
		var out_target := CombatTarget.new()
		out_target.configure("out",
			pierce_start + Vector2(0, -(laser.weapon_range + 40.0)), 12.0, 10)
		beam.beam_tick = 0
		controller.projectiles.update([near_target, far_target, out_target], [])
		_check("le faisceau traverse deux cibles alignées",
			near_target.hp < near_target.max_hp
			and far_target.hp < far_target.max_hp,
			"%d / %d" % [near_target.hp, far_target.hp])
		_check("le faisceau s'arrête à portée",
			out_target.hp == out_target.max_hp, "%d" % out_target.hp)
		# Fait avancer l'unique horloge du module jusqu'à la recharge ; le
		# projectile doit disparaître sans ajouter de hit fantôme.
		for index in range(18):
			controller.weapons.update(200 + index)
			controller.projectiles.update(controller.weapons.targets, [])
		_check("le faisceau disparaît après sa durée",
			controller.projectiles.count_by_kind("laser_beam") == 0)
		_check("recharge après le faisceau",
			laser.laser_beam_frames == 0 and laser.current_delay > 0,
			"beam=%d delay=%d" % [laser.laser_beam_frames, laser.current_delay])
		var phantom := false
		for value in controller.projectiles.hits:
			var hit := value as Dictionary
			if str(hit.get("target", "")) == controller.objective.id \
					and int(hit.get("damage", 0)) > beam.beam_damage:
				phantom = true
		_check("pas de hit fantôme à la fin du faisceau", not phantom)
	# Une cible perdue pendant la charge annule le tir ; aucune charge ne
	# repart tant que le balayage des cibles n'a pas retrouvé une cible.
	var lost_state := _default_state()
	lost_state.add_module(15, 6, "ship", Vector2i(5, 2))
	var lost_controller := _controller(lost_state)
	var lost_laser := _module_of_type(lost_controller, 15)
	lost_controller.debug_activate_objective()
	lost_controller.objective.position = lost_laser.position + Vector2(0, -120)
	lost_controller.objective.active = true
	lost_laser.gun.target = lost_controller.objective
	lost_laser.gun.angle = -PI / 2.0
	lost_laser.current_delay = 0
	lost_controller.weapons.update(1)
	_check("charge active avant perte de cible", lost_laser.laser_charge_frames > 0)
	lost_laser.gun.target = null
	lost_controller.weapons.update(2)
	_check("perte de cible : charge annulée",
		lost_laser.laser_charge_frames == 0 and lost_laser.laser_charge_total == 0
		and lost_controller.projectiles.count_by_kind("laser_beam") == 0)
	_end()


func _test_laser_integration() -> void:
	## Parcours paramétré dans la vraie boucle `GameController.step` : les six
	## niveaux 5 à 10 passent par la charge, le faisceau ou le projectile
	## standard. Le niveau 5 est le contrôle de non-régression.
	_start("boucle intégrée du laser chargé")
	for level in [6, 7, 8, 9, 10, 20, 5]:
		var state := _default_state()
		state.add_module(15, level, "ship", Vector2i(5, 2))
		var controller := _controller(state)
		var laser := _module_of_type(controller, 15)
		_check("niveau %d : module en jeu" % level, laser != null)
		if laser == null:
			continue
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		# Assez de PV pour que le faisceau niveau 20 ne tue pas la cible et
		# que la boucle observe sa fin et la recharge.
		controller.objective.hp = 10000
		controller.objective.max_hp = 10000
		laser.gun.target = controller.objective
		laser.gun.angle = -PI / 2.0
		laser.current_delay = 0
		var expected_duration := laser.charged_laser_beam_frames()
		var charged_seen := false
		var beam_seen := false
		var beam_frames_seen := 0
		var normal_projectile_seen := false
		var beam_duration_ok := true
		var cooldown_ok := true
		var beam_ended := false
		var hp_before := controller.objective.hp
		for _frame in range(170):
			controller.step()
			if laser.laser_charge_frames > 0:
				charged_seen = true
			var beam_count := controller.projectiles.count_by_kind("laser_beam")
			if beam_count > 0:
				if not beam_seen:
					beam_seen = true
					beam_duration_ok = laser.laser_beam_frames == expected_duration
				beam_frames_seen += 1
			elif beam_seen and not beam_ended:
				beam_ended = true
				cooldown_ok = laser.current_delay > 0
				break
			for value in controller.projectiles.projectiles:
				var projectile := value as GameProjectile
				if projectile != null and projectile.owner_type == 15 \
						and projectile.kind != "laser_beam":
					normal_projectile_seen = true
		_check("niveau %d : charge dans la boucle" % level,
			charged_seen == (level >= 6), "%s" % charged_seen)
		_check("niveau %d : faisceau dans la boucle" % level,
			beam_seen == (level >= 6), "%s" % beam_seen)
		if level >= 6:
			_check("niveau %d : durée exacte dans la boucle" % level,
				beam_frames_seen == expected_duration and beam_duration_ok,
				"%d / %d" % [beam_frames_seen, expected_duration])
			_check("niveau %d : aucun projectile standard" % level,
				not normal_projectile_seen)
			_check("niveau %d : recharge après faisceau" % level, cooldown_ok)
			_check("niveau %d : dégâts du faisceau" % level,
				controller.objective.hp < hp_before,
				"%d -> %d" % [hp_before, controller.objective.hp])
		else:
			_check("niveau 5 : projectile standard conservé",
				normal_projectile_seen)
	_end()


func _test_projectile_lifecycle() -> void:
	_start("cycle de vie des projectiles")
	var controller := _controller(_default_state())
	controller.projectiles.clear()
	for _index in range(700):
		controller.projectiles.spawn_test_bullet(
			controller.ship.position + Vector2(0, -100), -PI / 2.0,
			1, 0, null)
	_check("plafond de projectiles", controller.projectiles.projectiles.size() == 512,
		str(controller.projectiles.projectiles.size()))
	for _index in range(15):
		controller.projectiles.update([], [])
	_check("projectiles sans cible supprimés",
		controller.projectiles.projectiles.is_empty(),
		str(controller.projectiles.projectiles.size()))
	_check("compteur de suppression", controller.projectiles.removed_total >= 512)
	controller.projectiles.clear()
	var out := controller.projectiles.spawn_test_bullet(Vector2(-1000, -1000), 0.0, 1, 0, null)
	_check("projectile hors monde créé", out != null)
	controller.projectiles.update([], [])
	_check("projectile hors monde supprimé", controller.projectiles.projectiles.is_empty())
	_check("aucune accumulation d'effets", controller.projectiles.effects.size() < 32)
	_end()


func _test_collisions_and_damage() -> void:
	_start("collisions et dégâts")
	var target := CombatTarget.new()
	target.configure("test", Vector2(200, 200), 17.0, 20, true, false, "test")
	_check("cible active", target.is_targetable())
	var controller := _controller(_default_state())
	controller.objective.position = Vector2(200, 200)
	controller.projectiles.clear()
	var projectile := controller.projectiles.spawn_test_bullet(
		Vector2(170, 200), 0.0, 6, 0, target)
	_check("balle de test créée", projectile != null)
	for _index in range(12):
		controller.projectiles.update([target], [])
	_check("dégâts appliqués", target.hp == 14, str(target.hp))
	_check("projectile retiré après impact", controller.projectiles.projectiles.is_empty())
	_check("effet d'impact créé", controller.projectiles.effects.size() > 0)
	# Les impacts utilisent les deux animations du pack VFX : SmallHit pour les
	# tirs faibles, BigHit à partir de 3 dégâts. Chaque image dure un pas de jeu
	# et l'effet s'arrête à la dernière image de la feuille.
	var small_hit := GameEffect.create_hit(Vector2.ZERO, 2, Vector2.UP)
	var big_hit := GameEffect.create_hit(Vector2.ZERO, 3, Vector2.UP)
	_check("impact faible : SmallHit",
		small_hit.vfx == VFX.SMALL_HIT
		and small_hit.frame_count == 28 and small_hit.max_life > 0.0)
	_check("impact lourd : BigHit",
		big_hit.vfx == VFX.BIG_HIT
		and big_hit.frame_count == 22 and big_hit.max_life > 0.0)
	# Troisième palier : Effect_Impact, la feuille la plus longue du pack.
	var heavy_hit := GameEffect.create_hit(Vector2.ZERO, 8, Vector2.UP)
	_check("impact très lourd : Impact",
		heavy_hit.vfx == VFX.IMPACT
		and heavy_hit.frame_count == 60 and heavy_hit.max_life > 0.0)
	for _step in range(heavy_hit.frame_count):
		heavy_hit.update()
	_check("Impact terminé après sa dernière image", heavy_hit.finished)
	for _step in range(small_hit.frame_count):
		small_hit.update()
	for _step in range(big_hit.frame_count):
		big_hit.update()
	_check("SmallHit et BigHit terminés après leur dernière image",
		small_hit.finished and big_hit.finished)
	# Les explosions du pack remplacent les petites animations d'alien :
	# Explosion2 pour les ennemis faibles, Explosion1 pour les gros et le cœur.
	var small_explosion := GameEffect.create_enemy_explosion(Vector2.ZERO, false)
	var large_explosion := GameEffect.create_enemy_explosion(Vector2.ZERO, true)
	var final_explosion := GameEffect.create_explosion(Vector2.ZERO, 1.15)
	_check("petite explosion : Explosion2",
		small_explosion.vfx == VFX.EXPLOSION_2
		and small_explosion.frame_count == 52)
	_check("grande explosion : Explosion1",
		large_explosion.vfx == VFX.EXPLOSION_1
		and large_explosion.frame_count == 52)
	_check("explosion du cœur : Explosion1",
		final_explosion.vfx == VFX.EXPLOSION_1
		and final_explosion.frame_count == 52)
	for effect in [small_explosion, large_explosion, final_explosion]:
		for _step in range(effect.frame_count):
			effect.update()
	_check("explosions VFX terminées après leur dernière image",
		small_explosion.finished and large_explosion.finished
		and final_explosion.finished)
	var inactive := ObjectiveTarget.new()
	inactive.setup(Vector2(10, 10))
	var ignored := inactive.take_damage(5)
	_check("cœur inactif immune", ignored == 0 and inactive.hp == 25)
	inactive.activated = true
	inactive.active = true
	_check("cœur activé blessable", inactive.take_damage(5) == 5 and inactive.hp == 20)
	_end()


func _test_shields() -> void:
	_start("boucliers et PV des modules")
	var state := _default_state()
	state.add_module(2, 1, "ship", Vector2i(3, 2))
	var shield_source := state.add_module(20, 1, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	_check("cabine 2 améliore le bouclier", controller.ship.improve_shield == 1)
	var shield_module := _module_of_type(controller, 20)
	_check("module bouclier présent", shield_module != null)
	if shield_module != null:
		_check("PV bouclier initiaux", shield_module.hp == 25, str(shield_module.hp))
		var shield_target := controller.enemies.module_targets_by_id.get(
			shield_module.id) as ShipModuleTarget
		_check("rayon de collision du bouclier", shield_target != null
			and is_equal_approx(shield_target.bounds, shield_module.weapon_range)
			and shield_target.bounds > ShipModuleTarget.DEFAULT_BOUNDS,
			"%s px" % (shield_target.bounds if shield_target != null else -1.0))
		var result := controller.health.damage_module(
			controller.ship, shield_module, 4, controller.state)
		_check("dégâts réduits de 25 %", int(result.get("applied", 0)) == 3,
			str(result))
		_check("PV bouclier après dégâts", shield_module.hp == 22, str(shield_module.hp))
		var effects_before := controller.projectiles.effects.size()
		var via_controller := controller.damage_ship_module(shield_module.id, 4)
		_check("impact bouclier via contrôleur",
			int(via_controller.get("applied", 0)) == 3, str(via_controller))
		_check("effet de bouclier créé",
			controller.projectiles.effects.size() > effects_before)
		var shield_arc := GameEffect.create_shield_hit(Vector2(100, 200), 40.0)
		_check("arc de bouclier tourné vers la gauche de 90°",
			is_equal_approx(shield_arc.rotation, GameEffect.SHIELD_ARC_ROTATION)
			and is_equal_approx(shield_arc.rotation, -PI / 2.0))
		_check("arc de bouclier placé sur le rayon",
			shield_arc.position.is_equal_approx(Vector2(100, 160)),
			str(shield_arc.position))
		var aimed_arc := GameEffect.create_shield_hit(
			Vector2(100, 200), 40.0, Vector2.RIGHT)
		_check("arc de bouclier orienté vers l'attaquant",
			is_equal_approx(aimed_arc.rotation, 0.0)
			and aimed_arc.position.is_equal_approx(Vector2(140, 200)),
			"rotation %.2f, %s" % [aimed_arc.rotation, aimed_arc.position])
		var arc_position := shield_arc.position
		shield_arc.update()
		_check("arc de bouclier animé (midX et contraction)",
			not shield_arc.position.is_equal_approx(arc_position)
			and shield_arc.scale_x < 1.0 and shield_arc.scale_y < 1.0,
			"%s -> %s, %.3f x %.3f" % [arc_position, shield_arc.position,
				shield_arc.scale_x, shield_arc.scale_y])
		for _step in range(21):
			shield_arc.update()
		_check("arc de bouclier retiré après 21 frames", shield_arc.finished)
		shield_module.hp = 10
		var heat := controller.health.regen_shields(controller.ship, 30)
		_check("régénération à la frame 30", heat > 0 and shield_module.hp > 10,
			"%d PV" % shield_module.hp)
		var cabin := controller.ship.first_cabin()
		var cabin_hp_before := cabin.hp
		# Le champ de force couvre tout le disque : un tir ennemi qui entre
		# dans le rond est arrêté sur le cercle puis renvoyé vers l'extérieur,
		# et c'est le bouclier qui encaisse, pas le module visé.
		controller.projectiles.clear()
		var enemy_bullet := controller.projectiles.spawn_enemy_projectile(
			shield_module.position + Vector2(0, -120), PI / 2.0, 4, 0, shield_target)
		_check("balle ennemie sur le bouclier créée", enemy_bullet != null)
		if enemy_bullet != null:
			var shield_hp_before := shield_module.hp
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if enemy_bullet.reflected:
					break
			_check("balle ennemie bloquée par le champ", enemy_bullet.reflected)
			_check("blocage attribué au bon bouclier",
				enemy_bullet.deflected_by == shield_module.id,
				enemy_bullet.deflected_by)
			_check("balle renvoyée hors du rond",
				enemy_bullet.velocity.y < 0.0
				and is_equal_approx(enemy_bullet.position.distance_to(
					shield_module.position), shield_target.bounds + 0.5),
				"%s / %s" % [enemy_bullet.position, enemy_bullet.velocity])
			_check("PV du bouclier consommés par le blocage",
				shield_module.hp < shield_hp_before, str(shield_module.hp))
			_check("cabine intacte derrière le champ",
				cabin.hp == cabin_hp_before,
				"%d/%d" % [cabin.hp, cabin_hp_before])
			_check("balle conservée après le blocage",
				not controller.projectiles.projectiles.is_empty())
			var shield_hp_after_block := shield_module.hp
			for _step in range(20):
				controller.projectiles.update([shield_target], [shield_target])
			_check("même tir non bloqué deux fois",
				shield_module.hp == shield_hp_after_block,
				str(shield_module.hp))
		# Un tir qui vise un autre module mais traverse le rond est
		# intercepté : le grappin voisin reste intact.
		var grabbers := controller.ship.grabbers()
		var grabber: GameShipModule = null
		if not grabbers.is_empty():
			grabber = grabbers[0] as GameShipModule
		var grabber_target: ShipModuleTarget = null
		if grabber != null:
			grabber_target = controller.enemies.module_targets_by_id.get(
				grabber.id) as ShipModuleTarget
		_check("cible grappin disponible", grabber_target != null)
		if grabber != null and grabber_target != null:
			controller.projectiles.clear()
			var origin := shield_module.position + Vector2(0, -150)
			var crossing := controller.projectiles.spawn_enemy_projectile(
				origin, (grabber.position - origin).angle(), 4, 0, grabber_target)
			_check("tir vers un autre module créé", crossing != null)
			if crossing != null:
				var grabber_hp := grabber.hp
				var field_hp := shield_module.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if crossing.reflected:
						break
				_check("tir vers un autre module intercepté", crossing.reflected)
				_check("grappin protégé par le rond", grabber.hp == grabber_hp,
					"%d -> %d" % [grabber_hp, grabber.hp])
				_check("bouclier blessé à la place du grappin",
					shield_module.hp < field_hp, str(shield_module.hp))
			# Contrôle : un tir qui passe à côté du rond touche le module.
			controller.projectiles.clear()
			var side := controller.projectiles.spawn_enemy_projectile(
				grabber.position + Vector2(-200, 0), 0.0, 2, 0, grabber_target)
			_check("tir hors du rond créé", side != null)
			if side != null:
				var grabber_hp_before := grabber.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if controller.projectiles.projectiles.is_empty():
						break
				_check("tir hors du rond touche le grappin",
					grabber.hp < grabber_hp_before,
					"%d -> %d" % [grabber_hp_before, grabber.hp])
		# Un tir qui entre de biais dans le rond est bloqué au contact.
		controller.projectiles.clear()
		var oblique_origin := shield_module.position + Vector2(-90, -90)
		var oblique_aim := shield_module.position + Vector2(20, 0)
		var oblique := controller.projectiles.spawn_enemy_projectile(
			oblique_origin, (oblique_aim - oblique_origin).angle(), 3, 0, shield_target)
		_check("tir oblique créé", oblique != null)
		if oblique != null:
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if oblique.reflected:
					break
			_check("tir oblique bloqué par le champ", oblique.reflected)
			_check("contact oblique sur le cercle", is_equal_approx(
				oblique.position.distance_to(shield_module.position),
				shield_target.bounds + 0.5), "%s" % oblique.position)
			var arc := _shield_arc(controller, shield_module.position)
			var contact_normal := (oblique.position - shield_module.position).normalized()
			_check("arc de bouclier au point de contact",
				arc != null
				and arc.anchor.distance_to(shield_module.position) < 0.5
				and arc.direction.dot(contact_normal) > 0.99,
				str(arc.direction) if arc != null else "aucun arc")
		# Un tir du joueur n'est pas intercepté par son propre champ.
		controller.projectiles.clear()
		var friendly := controller.projectiles.spawn_test_bullet(
			shield_module.position + Vector2(0, -120), PI / 2.0, 1, 0, shield_target)
		_check("tir joueur vers le bouclier créé", friendly != null)
		if friendly != null:
			var friendly_shield_hp := shield_module.hp
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if controller.projectiles.projectiles.is_empty():
					break
			_check("tir joueur non bloqué par le champ", not friendly.reflected)
			_check("tir joueur touche le bouclier",
				shield_module.hp < friendly_shield_hp, str(shield_module.hp))
		controller.projectiles.clear()
		var step_bullet := controller.projectiles.spawn_enemy_projectile(
			shield_module.position + Vector2(0, -140), PI / 2.0, 2, 0, shield_target)
		_check("tir du pas de jeu créé", step_bullet != null)
		if step_bullet != null:
			var step_hp := shield_module.hp
			for _index in range(50):
				controller.step()
				if step_bullet.reflected:
					break
			_check("pas de jeu : tir bloqué", step_bullet.reflected)
			_check("pas de jeu : bouclier blessé", shield_module.hp < step_hp)
		# Un bouclier détruit ne bloque plus : le champ disparaît avec lui.
		controller.projectiles.clear()
		controller.damage_ship_module(shield_module.id, 100)
		shield_target.sync()
		_check("bouclier détruit", not shield_target.is_targetable())
		if grabber != null and grabber_target != null:
			var broken_origin := shield_module.position + Vector2(0, -150)
			var through := controller.projectiles.spawn_enemy_projectile(
				broken_origin, (grabber.position - broken_origin).angle(), 1, 0,
				grabber_target)
			_check("tir après destruction créé", through != null)
			if through != null:
				var grabber_hp := grabber.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if controller.projectiles.projectiles.is_empty():
						break
				_check("champ mort ne bloque plus", not through.reflected)
				_check("grappin touché sans champ", grabber.hp < grabber_hp,
					"%d -> %d" % [grabber_hp, grabber.hp])
		var hp_before := cabin.hp
		controller.damage_ship(4)
		_check("cabine blessée", cabin.hp < hp_before, str(cabin.hp))
	_check("barres de PV par module", controller.ship.modules.size() >= 5)
	_end()


func _test_ignored_hit_consumes_projectile() -> void:
	_start("tir ignoré par CABIN_2")
	var state := _default_state()
	state.add_module(2, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var cabin := controller.ship.first_cabin()
	var target := controller.enemies.module_targets_by_id.get(
		cabin.id) as ShipModuleTarget if cabin != null else null
	_check("cible cabine disponible", cabin != null and target != null)
	if cabin == null or target == null:
		_end()
		return
	# Première graine dont le premier tirage déclenche l'ignorance à 1 dégât.
	var ignore_seed := -1
	for seed_value in range(1, 400):
		if AS3Random.new(seed_value).rnd() < 0.25:
			ignore_seed = seed_value
			break
	_check("graine d'ignorance trouvée", ignore_seed >= 0)
	var hp_before := cabin.hp
	controller.projectiles.clear()
	controller.state.rng = AS3Random.new(ignore_seed)
	var bullet := controller.projectiles.spawn_enemy_projectile(
		cabin.position + Vector2(0.0, -80.0), PI / 2.0, 1, 0, target)
	var hit_bullet := false
	for _step in range(40):
		controller.projectiles.update([target], [])
		if bullet.finished:
			hit_bullet = true
			break
	_check("balle ignorée consommée au contact",
		hit_bullet and cabin.hp == hp_before
		and controller.projectiles.projectiles.is_empty()
		and controller.projectiles.hits.is_empty(),
		"%d PV, %d projectiles" % [cabin.hp,
			controller.projectiles.projectiles.size()])
	controller.state.rng = AS3Random.new(ignore_seed)
	var rocket := GameProjectile.new()
	rocket.setup_rocket(cabin.position + Vector2(0.0, -80.0), 0.0, 1, 1, target,
		cabin, controller.level.terrain.world_size())
	var hit_rocket := false
	for _step in range(40):
		rocket.update_logic(controller.level.terrain.world_size(), [target], [])
		if rocket.finished:
			hit_rocket = true
			break
	_check("roquette ignorée consommée au contact",
		hit_rocket and cabin.hp == hp_before, "%d PV" % cabin.hp)
	_end()


func _test_hd_shields() -> void:
	## Les dix PNG fournis remplacent le SHIELD (type 20) ; le PROTOSHIELD
	## (type 40) a son propre art, testé séparément.
	_start("boucliers HD fournis")
	var signatures: Dictionary = {}
	var structure_ok := true
	var scale_ok := true
	var rotation_ok := true
	for level in range(1, 11):
		var module := catalog.make_module(20, level)
		var texture := HangarAssets.shield_art(level)
		_check("bouclier niveau %d chargé" % level,
			module != null and texture != null,
			"module=%s texture=%s" % [module != null, texture != null])
		if texture == null:
			continue
		_check("bouclier niveau %d : image 1024 px" % level,
			texture.get_width() == 1024 and texture.get_height() == 1024,
			str(texture.get_size()))
		_check("bouclier niveau %d : chemin fourni" % level,
			HangarAssets.shield_art_path(level)
				== "res://assets/sprites/shield%d.png" % level)
		var signature := _texture_signature(texture)
		if signature.is_empty() or signatures.has(signature):
			structure_ok = false
		signatures[signature] = level
		var expected_scale := HangarAssets.SHIELD_DRAW_SIZE \
			/ float(texture.get_width())
		var layer_found := false
		for value in HangarAssets.module_layers(module, level):
			var layer := value as Dictionary
			if layer.get("texture", null) != texture:
				continue
			layer_found = true
			var scale_value: Vector2 = layer.get("scale", Vector2.ONE)
			if not is_equal_approx(scale_value.x, expected_scale) \
					or not is_equal_approx(scale_value.y, expected_scale):
				scale_ok = false
			if not is_equal_approx(float(layer.get("rotation", 0.0)),
					HangarAssets.SHIELD_ART_ROTATION):
				rotation_ok = false
		if not layer_found:
			structure_ok = false
	_check("les dix boucliers ont chacun leur image", structure_ok)
	_check("échelle des boucliers fournis", scale_ok)
	_check("rotation droite des boucliers fournis", rotation_ok)
	# Le PROTOSHIELD est le type 40 : il ne doit jamais reprendre ces PNG.
	var proto_uses_shield := false
	for level in [1, 10]:
		var proto := catalog.make_module(40, level)
		var art := HangarAssets.shield_art(level)
		for value in HangarAssets.module_layers(proto, level):
			if (value as Dictionary).get("texture", null) == art:
				proto_uses_shield = true
	_check("le PROTOSHIELD n'emprunte pas l'art du SHIELD", not proto_uses_shield)
	_check("aucun bouclier hors niveaux 1 à 10",
		HangarAssets.shield_art(0) == null and HangarAssets.shield_art(11) == null
		and HangarAssets.shield_art_path(11).is_empty())
	_end()


func _test_hd_protoshields() -> void:
	## Les dix PNG fournis remplacent le PROTOSHIELD (type 40) aux niveaux 1
	## à 10 ; aucun ne reprend l'art généré ni le SHIELD (type 20).
	_start("protoshields HD fournis")
	var signatures: Dictionary = {}
	var proto_textures: Dictionary = {}
	var structure_ok := true
	var scale_ok := true
	var rotation_ok := true
	var base_ok := true
	for level in range(1, 11):
		var module := catalog.make_module(40, level)
		var texture := HangarAssets.protoshield_art(level)
		_check("protoshield niveau %d chargé" % level,
			module != null and texture != null,
			"module=%s texture=%s" % [module != null, texture != null])
		if texture == null:
			continue
		proto_textures[texture] = true
		_check("protoshield niveau %d : image 1024 px" % level,
			texture.get_width() == 1024 and texture.get_height() == 1024,
			str(texture.get_size()))
		_check("protoshield niveau %d : chemin fourni" % level,
			HangarAssets.protoshield_art_path(level)
				== "res://assets/sprites/protoshield%d.png" % level)
		var signature := _texture_signature(texture)
		if signature.is_empty() or signatures.has(signature):
			structure_ok = false
		signatures[signature] = level
		var expected_scale := HangarAssets.PROTOSHIELD_DRAW_SIZE \
			/ float(texture.get_width())
		var layer_found := false
		var layers: Array = HangarAssets.module_layers(module, level)
		# Châssis + art fourni + barre de PV : sans _add_module_base(),
		# il n'en resterait que deux.
		if layers.size() < 3:
			base_ok = false
		for value in layers:
			var layer := value as Dictionary
			if layer.get("texture", null) != texture:
				continue
			layer_found = true
			var scale_value: Vector2 = layer.get("scale", Vector2.ONE)
			if not is_equal_approx(scale_value.x, expected_scale) \
					or not is_equal_approx(scale_value.y, expected_scale):
				scale_ok = false
			if not is_equal_approx(float(layer.get("rotation", 0.0)),
					HangarAssets.PROTOSHIELD_ART_ROTATION):
				rotation_ok = false
		if not layer_found:
			structure_ok = false
	_check("les dix protoshields ont chacun leur image", structure_ok)
	_check("échelle des protoshields fournis", scale_ok)
	_check("rotation droite des protoshields fournis", rotation_ok)
	_check("les protoshields gardent le châssis de base", base_ok)
	var shield_leak := false
	for level in [1, 5]:
		var proto := catalog.make_module(40, level)
		var shield := HangarAssets.shield_art(level)
		if proto == null or shield == null:
			shield_leak = true
			continue
		for value in HangarAssets.module_layers(proto, level):
			if (value as Dictionary).get("texture", null) == shield:
				shield_leak = true
	_check("les protoshields n'empruntent pas l'art du SHIELD", not shield_leak)
	# Symétrique : les couches SHIELD ne doivent jamais recevoir un PNG proto.
	var proto_leak := false
	for level in [1, 10]:
		var shield_module := catalog.make_module(20, level)
		if shield_module == null:
			proto_leak = true
			continue
		for value in HangarAssets.module_layers(shield_module, level):
			if proto_textures.has((value as Dictionary).get("texture", null)):
				proto_leak = true
	_check("le SHIELD n'emprunte pas l'art du PROTOSHIELD", not proto_leak)
	_check("aucun protoshield hors niveaux 1 à 10",
		HangarAssets.protoshield_art(0) == null
		and HangarAssets.protoshield_art(11) == null
		and HangarAssets.protoshield_art_path(11).is_empty())
	_end()


func _test_special_modules() -> void:
	_start("modules à bouton 55/56/57")
	var state := _default_state()
	var nuke_source := _place(state, 55, Vector2i(3, 2))
	var heal_source := _place(state, 56, Vector2i(5, 2))
	var call_source := _place(state, 57, Vector2i(3, 3))
	_check("boutons installés sur le vaisseau", nuke_source != null
		and heal_source != null and call_source != null)
	var controller := _controller(state)
	var nuke := _module_of_type(controller, 55)
	var heal := _module_of_type(controller, 56)
	var call := _module_of_type(controller, 57)
	_check("modules à bouton présents", nuke != null and heal != null and call != null)
	if nuke == null or heal == null or call == null:
		_end()
		return
	_check("types 55/56/57 marqués boutons", nuke.is_button
		and heal.is_button and call.is_button)
	_check("couche de bouton dans l'art", _button_layer_count(nuke) == 1
		and _button_layer_count(heal) == 1 and _button_layer_count(call) == 1)
	# Les PNG HD des boutons font 328 x 328 (et 416 x 400 pour le châssis) :
	# dessinés à la taille du fichier, ils recouvraient tout le module. Le
	# contrôle verrouille la taille logique réellement dessinée.
	_check("boutons 55/56/57 tenus dans la cellule du module",
		_button_layers_fit(nuke) and _button_layers_fit(heal)
		and _button_layers_fit(call),
		"bombe %s · réparation %s · appel %s" % [
			str(_drawn_size(nuke, true)), str(_drawn_size(heal, true)),
			str(_drawn_size(call, true))])
	_check("clic sur le bouton détecté",
		controller.pressed_module_button(nuke.position) == nuke)
	_check("clic hors du bouton ignoré",
		controller.pressed_module_button(nuke.position + Vector2(160, 0)) == null)

	# ATOMIC BOMB : dégâts répétés dans l'onde et recul des ennemis.
	var enemy := controller.enemies.debug_spawn_wave_at(
		"small", nuke.position + Vector2(70, 0))
	_check("ennemi de test créé", enemy != null)
	var enemy_hp := enemy.hp if enemy != null else 0
	var blast_result := controller.activate_module_button(nuke.id)
	_check("bombe atomique activée", bool(blast_result.get("ok", false)))
	_check("son 26 associé", int(blast_result.get("sound", 0)) == 26)
	_check("une onde atomique active", controller.nuclear_blasts.size() == 1)
	_check("bouton bombe consommé", nuke.button_used)
	_check("bouton bombe non réutilisable",
		not bool(controller.activate_module_button(nuke.id).get("ok", true)))
	for _index in range(10):
		controller.step()
	var enemy_hp_after := enemy.hp if enemy != null else -1
	_check("ennemi touché par l'onde",
		enemy != null and (enemy_hp_after < enemy_hp or not enemy.alive()),
		"%d -> %d" % [enemy_hp, enemy_hp_after])
	_check("ennemi repoussé par l'onde",
		enemy != null and enemy.velocity.length() > 0.0001,
		str(enemy.velocity if enemy != null else Vector2.ZERO))
	_check("onde toujours active", controller.nuclear_blasts.size() == 1)
	for _index in range(30):
		controller.step()
	_check("onde atomique terminée", controller.nuclear_blasts.is_empty())

	# REPAIR MODULE : moitié des PV maximaux, plafonnée, pour chaque module.
	var cabin := controller.ship.first_cabin()
	cabin.hp = 1
	var expected_cabin := mini(cabin.max_hp,
		int(floor(1.0 + float(cabin.max_hp) * 0.5)))
	var repair_result := controller.activate_module_button(heal.id)
	_check("vague de réparation activée",
		bool(repair_result.get("ok", false)))
	_check("son 38 associé", int(repair_result.get("sound", 0)) == 38)
	_check("vague de réparation active", controller.repair_waves.size() == 1)
	_check("bouton réparation consommé", heal.button_used)
	for _index in range(40):
		controller.step()
	_check("cabine réparée de la moitié", cabin.hp == expected_cabin,
		"%d / %d" % [cabin.hp, expected_cabin])
	var overhealed := false
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module.alive and module.hp > module.max_hp:
			overhealed = true
	_check("aucun module sursoigné", not overhealed)
	_check("vague de réparation terminée", controller.repair_waves.is_empty())

	# SUPPORT CALL : formation de cinq modules, tirs automatiques, retrait.
	var call_result := controller.activate_module_button(call.id)
	_check("appel support activé", bool(call_result.get("ok", false)))
	_check("son 56 associé", int(call_result.get("sound", 0)) == 56)
	_check("formation de cinq modules", int(call_result.get("units", 0)) == 5)
	_check("bouton appel consommé", call.button_used)
	var wing: SupportWing = null
	if not controller.support_wings.is_empty():
		wing = controller.support_wings[0] as SupportWing
	_check("vaisseau support présent", wing != null and wing.units.size() == 5)
	if wing != null:
		_check("quatre tourelles support", wing.guns.size() == 4)
		var support_target := controller.enemies.debug_spawn_wave_at(
			"small", controller.ship.position + Vector2(0, -250))
		_check("cible du support créée", support_target != null)
		for _index in range(180):
			controller.step()
		_check("le support tire sur les ennemis", wing.shots_fired > 0,
			str(wing.shots_fired))
		wing.exit_frames = SupportWing.EXIT_FRAMES
		controller.step()
		_check("le support repart après son service",
			controller.support_wings.is_empty())

	# Terrain : l'anneau de la bombe creuse bien une case, comme Galaxy.clearTile.
	var terrain := controller.level.terrain
	var crater_cell := Vector2i(-1, -1)
	for cell_x in range(terrain.width):
		for cell_y in range(int(terrain.height / 2.0), terrain.height):
			if terrain.is_ground_cell(cell_x, cell_y):
				crater_cell = Vector2i(cell_x, cell_y)
				break
		if crater_cell.x >= 0:
			break
	_check("cellule de terrain pour le cratère", crater_cell.x >= 0)
	if crater_cell.x >= 0:
		var crater_blast := NuclearBlast.new()
		crater_blast.setup(terrain.cell_center(crater_cell.x, crater_cell.y), 1)
		crater_blast.update([], [], [], terrain)
		_check("la bombe creuse le terrain",
			not terrain.is_ground_cell(crater_cell.x, crater_cell.y))
	_end()


func _button_layer_count(module: GameShipModule) -> int:
	if module == null:
		return 0
	var count := 0
	for value in HangarAssets.module_layers(module.source, module.source.level):
		var layer := value as Dictionary
		if bool(layer.get("button", false)):
			count += 1
	return count


func _drawn_size(module: GameShipModule, button_only: bool) -> Vector2:
	## Taille réellement dessinée d'une couche d'art : `display_size` (la taille
	## logique du sprite) fois l'échelle de la couche. C'est la seule mesure
	## juste pour un PNG HD, dont la taille de fichier ne veut rien dire.
	if module == null:
		return Vector2.ZERO
	for value in HangarAssets.module_layers(module.source, module.source.level):
		var layer := value as Dictionary
		if button_only != bool(layer.get("button", false)):
			continue
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		return HangarAssets.display_size(texture) \
			* (layer.get("scale", Vector2.ONE) as Vector2)
	return Vector2.ZERO


func _button_layers_fit(module: GameShipModule) -> bool:
	## Le bouton et son châssis sont des PNG HD (328 x 328 et 416 x 400). Une
	## fois ramenés à leur empreinte d'origine ils tiennent dans la cellule du
	## module (52 x 50) ; affichés à la taille du fichier, ils le recouvraient.
	var button := _drawn_size(module, true)
	var chassis := _drawn_size(module, false)
	return button.x > 8.0 and button.y > 8.0 \
		and button.x <= 52.0 and button.y <= 52.0 \
		and chassis.x <= 52.0 and chassis.y <= 50.0


func _test_defeat() -> void:
	_start("défaite et dernière cabine")
	var controller := _controller(_default_state())
	var cabin := controller.ship.first_cabin()
	_check("cabine initiale", cabin != null)
	controller.set_input({"up": true})
	controller.step()
	var result := controller.damage_ship(25)
	_check("cabine détruite", bool(result.get("destroyed", false)), str(result))
	_check("phase perdue", controller.state.phase == GameState.Phase.LOST
		and not GameView.engine_flame_visible(controller.ship),
		controller.state.phase_name())
	_check("raison de défaite", controller.state.reason == "ship_destroyed")
	_check("plus de cabine", controller.ship.total_cabins <= 0)
	var time_after := controller.state.time_frames
	controller.step()
	_check("temps figé après défaite", controller.state.time_frames == time_after)
	_check("pas de victoire après défaite", controller.state.phase == GameState.Phase.LOST)
	_end()


func _test_victory() -> void:
	_start("victoire par le cœur alien")
	var controller := _controller(_demo_state())
	var base_reward := controller.state.reward_crystals
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 160))
	controller.debug_activate_objective()
	_check("objectif activé", controller.objective.activated)
	var hp_before := controller.objective.hp
	controller.projectiles.clear()
	var projectile := controller.projectiles.spawn_test_bullet(
		controller.objective.position + Vector2(-40, 0), 0.0, 6, 0,
		controller.objective)
	_check("projectile vers le cœur", projectile != null)
	for _index in range(20):
		controller.step()
	_check("cœur endommagé", controller.objective.hp < hp_before,
		"%d -> %d" % [hp_before, controller.objective.hp])
	controller.set_input({"up": true})
	controller.step()
	controller.objective.take_damage(controller.objective.max_hp)
	controller.step()
	_check("phase gagnée", controller.state.phase == GameState.Phase.WON
		and not GameView.engine_flame_visible(controller.ship),
		controller.state.phase_name())
	_check("objectif détruit", controller.state.objective_destroyed)
	_check("récompense positive", controller.state.reward_crystals > 0,
		str(controller.state.reward_crystals))
	_check("récompense de boss adaptée créditée",
		controller.state.boss_reward_bonus > 0
			and controller.state.boss_stage_reached == 1
			and controller.state.boss_reward_base == controller.state.boss_reward_bonus
			and controller.state.boss_stage_bonus == 0
			and controller.state.reward_crystals == base_reward + controller.state.boss_reward_bonus,
		"base %d + bonus %d -> %d" % [base_reward,
			controller.state.boss_reward_bonus, controller.state.reward_crystals])
	_check("instantané : récompense de boss exposée",
		int(controller.state.snapshot().get("bossRewardBonus", 0))
			== controller.state.boss_reward_bonus
			and int(controller.state.snapshot().get("bossStageReached", 0)) == 1)
	var time_after := controller.state.time_frames
	controller.step()
	_check("temps figé après victoire", controller.state.time_frames == time_after)
	_check("résultat transmis", controller.state.snapshot().has("rewardCrystals"))
	_end()


func _test_battle_report() -> void:
	_start("rapport de combat et records personnels")
	var profile := _default_state()
	var combat := GameState.new()
	combat.configure({"x": 0, "y": 0, "number": 3}, 123, 20)
	combat.begin()
	combat.record_player_shots(12)
	combat.record_player_hit(15, 30, 1)
	combat.record_player_hit(15, 20, 1)
	combat.record_player_hit(10, 40, 2)
	combat.record_player_hit(10, 10, 3)
	combat.enemies_destroyed = 2
	combat.record_kill("alien")
	combat.record_kill("shooter")
	combat.record_damage_received(7)
	combat.time_frames = 300
	combat.modules_lost = 0
	_check("télémétrie : dégâts par arme et par rôle",
		combat.damage_dealt == 100 and combat.damage_received == 7
		and combat.shots_fired == 12 and combat.shots_hit == 3
		and int((combat.damage_by_weapon["10"] as Dictionary)["damage"]) == 50
		and int((combat.damage_by_weapon["15"] as Dictionary)["damage"]) == 50
		and int(combat.kills_by_role.get("alien", 0)) == 1
		and int(combat.kills_by_role.get("shooter", 0)) == 1,
		"dégâts %d / tirs touchés %d" % [combat.damage_dealt, combat.shots_hit])
	# Un même projectile (faisceau, rail, éclair) ne compte qu'une fois touché.
	combat.record_player_hit(15, 1, 4)
	combat.record_player_hit(15, 1, 5)
	combat.record_player_hit(15, 1, 6)
	_check("télémétrie : précision 50 % pour 6 tirs touchés sur 12",
		BATTLE_REPORT.accuracy_percent(combat) == 50
		and BATTLE_REPORT.objective_keys(combat).size() == 3,
		str(BATTLE_REPORT.objective_keys(combat)))
	var report: Dictionary = BATTLE_REPORT.build(combat, profile, true)
	_check("rapport : objectifs, bonus et meilleure arme",
		int(report["bonus"]) == 7 and (report["objectives"] as Array).has("no_loss")
		and (report["objectives"] as Array).has("swift")
		and (report["objectives"] as Array).has("accurate")
		and int(report["bestWeaponType"]) == 15 and int(report["bestWeaponDamage"]) == 53
		and int(report["rating"]) == 113 and bool(report["newRecord"])
		and int(report.get("bossBonus", -1)) == 0
		and int(report.get("bossStages", -1)) == 0,
		str(report))
	profile.record_battle(0, 0, report)
	var record: Dictionary = profile.level_record(0, 0)
	_check("record personnel : premier combat enregistré",
		int(record.get("bestRating", 0)) == 113 and int(record.get("clears", 0)) == 1
		and int(record.get("levelNumber", 0)) == 3 and int(record.get("bestTime", 0)) == 300
		and int(record.get("bestBonus", 0)) == 7
		and profile.career_wins == 1 and profile.career_battles == 1
		and profile.career_damage_dealt == 103 and profile.career_kills == 2
		and profile.career_bonus_crystals == 7, str(record))
	var weaker := GameState.new()
	weaker.configure({"x": 0, "y": 0, "number": 3}, 123, 20)
	weaker.begin()
	weaker.record_player_shots(4)
	weaker.record_player_hit(10, 10, 1)
	weaker.time_frames = 5000
	weaker.modules_lost = 1
	var second: Dictionary = BATTLE_REPORT.build(weaker, profile, true)
	_check("record personnel : comparaison au meilleur résultat",
		not bool(second["newRecord"]) and int(second["bestRating"]) == 113
		and int(second["previousBest"]) == 113 and int(second["bonus"]) == 0,
		str(second))
	profile.record_battle(0, 0, second)
	record = profile.level_record(0, 0)
	_check("record personnel : record conservé après un combat plus faible",
		int(record.get("bestRating", 0)) == 113 and int(record.get("clears", 0)) == 2
		and profile.career_wins == 2 and profile.career_damage_dealt == 113, str(record))
	var lost: Dictionary = BATTLE_REPORT.build(weaker, profile, false)
	profile.record_battle(0, 0, lost)
	_check("défaite : comptée en carrière sans bonus ni record",
		profile.career_losses == 1 and profile.career_battles == 3
		and int(lost["bonus"]) == 0 and int(profile.level_record(0, 0).get("bestRating", 0)) == 113)
	# Sauvegarde : records, carrière et rapport en attente de récompense.
	profile.pending_reward = {
		"levelX": 0, "levelY": 0, "crystals": 27, "baseCrystals": 20,
		"performanceBonus": 7, "report": report.duplicate(true),
		"options": [], "returnRoute": "hangar", "stored": 0, "grabber": 0,
	}
	var reloaded := ShipState.new(catalog)
	var restored := reloaded.from_dict(profile.to_dict())
	var saved_report: Dictionary = reloaded.pending_reward.get("report", {})
	_check("sauvegarde : records, carrière et rapport relus",
		restored and int(reloaded.level_record(0, 0).get("bestRating", 0)) == 113
		and reloaded.career_battles == 3 and reloaded.career_losses == 1
		and reloaded.career_damage_dealt == 123
		and int(reloaded.pending_reward.get("crystals", 0)) == 27
		and int(reloaded.pending_reward.get("performanceBonus", 0)) == 7
		and int(saved_report.get("bonus", 0)) == 7
		and (saved_report.get("objectives", []) as Array).size() == 3,
		reloaded.error)
	# Télémétrie réelle : les armes du vaisseau tirent sur une cible immobile.
	var live := _controller(_demo_state())
	var dummy := CombatTarget.new()
	dummy.configure("dummy_report", live.ship.position + Vector2(0, -70),
		24.0, 400, true, false, "alien")
	live.weapons.register_target(dummy)
	var shots_before := live.state.shots_fired
	for _index in range(90):
		live.step()
	_check("télémétrie réelle : tirs et dégâts du vaisseau comptés",
		live.state.shots_fired > shots_before and live.state.damage_dealt > 0
		and live.state.shots_hit > 0 and dummy.hp < dummy.max_hp,
		"tirs %d → %d / dégâts %d / touchés %d / PV cible %d" % [shots_before,
			live.state.shots_fired, live.state.damage_dealt, live.state.shots_hit, dummy.hp])
	var cabin := live.ship.first_cabin()
	var taken_before := live.state.damage_received
	if cabin != null:
		live.damage_ship_module(cabin.id, 2)
	_check("télémétrie réelle : dégâts reçus comptés",
		cabin != null and live.state.damage_received > taken_before,
		"%d → %d" % [taken_before, live.state.damage_received])
	# Panneau de fin : le rapport détaillé est réellement dessiné.
	live.state.level_number = 3
	live.state.time_frames = 300
	live.state.phase = GameState.Phase.WON
	live.state.reward_crystals = 27
	live.state.battle_report = BATTLE_REPORT.build(live.state, live.ship.source_state, true)
	var panel := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(panel, panel, live, Vector2(8, 8), 0.0, [], "", null)
	var panel_texts: Array = []
	for entry in panel.strings:
		panel_texts.append(str((entry as Dictionary).get("text", "")))
	var joined := " | ".join(panel_texts)
	var report_live := BATTLE_REPORT.build(live.state, live.ship.source_state, true)
	var weapon_live := BATTLE_REPORT.weapon_name(int(report_live.get("bestWeaponType", 0)))
	_check("panneau de fin : rapport de combat détaillé dessiné",
		joined.contains(DataStore.get_text("UI_WIN_STAT_DURATION", "default"))
		and joined.contains(str(WIN_MODEL.format_duration(int(report_live["frames"]))))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_DEALT", "default"))
		and joined.contains(str(live.state.damage_dealt))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_TAKEN", "default"))
		and joined.contains(str(live.state.damage_received))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_KILLS", "default"))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_SHOTS", "default"))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_ACCURACY", "default"))
		and joined.contains("%d%%" % BATTLE_REPORT.accuracy_percent(live.state))
		and joined.contains(DataStore.get_text("UI_WIN_BEST", "default"))
		and joined.contains(weapon_live)
		and joined.contains(DataStore.get_text("UI_WIN_BEST_DAMAGE", "default")
			% int(report_live.get("bestWeaponDamage", 0)))
		and joined.contains(DataStore.get_text("UI_WIN_RECORD", "default")
			% BATTLE_REPORT.rating_for(live.state))
		and joined.contains(DataStore.get_text("UI_WIN_SECTION_OBJECTIVES", "default")),
		joined)
	var panel_geom_report = WIN_PANEL.defaults()
	var stats_rect: Rect2 = panel_geom_report.lines
	var pick_rect_report: Rect2 = panel_geom_report.pick
	var cards_ok: bool = panel_geom_report.slots.size() >= 2 \
		and panel_geom_report.panel.encloses(panel_geom_report.slots[0]["button"] as Rect2) \
		and panel_geom_report.panel.encloses(panel_geom_report.slots[1]["button"] as Rect2) \
		and not (panel_geom_report.slots[0]["button"] as Rect2).intersects(
			panel_geom_report.slots[1]["button"] as Rect2) \
		and panel_geom_report.panel.encloses(panel_geom_report.ok) \
		and panel_geom_report.panel.encloses(panel_geom_report.error)
	_check("panneau de fin : colonne statistiques et cartes séparées",
		stats_rect.end.x < pick_rect_report.position.x
		and stats_rect.end.y <= 190.0
		and pick_rect_report.position.y + 8.0 <= (panel_geom_report.slots[0]["button"] as Rect2).position.y
		and cards_ok,
		"stats %s / choix %s" % [stats_rect, pick_rect_report])
	live.state.phase = GameState.Phase.LOST
	var lost_panel := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(lost_panel, lost_panel, live, Vector2(8, 8), 0.0, [], "", null)
	var lost_joined := ""
	for entry in lost_panel.strings:
		lost_joined += str((entry as Dictionary).get("text", "")) + " | "
	_check("panneau de défaite : rapport de combat dessiné",
		lost_joined.contains(DataStore.get_text("UI_WIN_TITLE_LOST", "default"))
		and lost_joined.contains(DataStore.get_text("UI_WIN_DEFEAT_INFO", "default"))
		and lost_joined.contains(DataStore.get_text("UI_WIN_STAT_DEALT", "default"))
		and lost_joined.contains(str(live.state.damage_dealt))
		and lost_joined.contains(DataStore.get_text("UI_WIN_STAT_TAKEN", "default"))
		and lost_joined.contains(str(live.state.damage_received))
		and lost_joined.contains(DataStore.get_text("UI_WIN_BACK_HANGAR", "default")),
		lost_joined)
	# Récompense migrée sans rapport : aucun objectif ni bonus inventés.
	var legacy := BATTLE_REPORT.from_saved({}, combat, profile, true)
	_check("rapport hérité sans données : ni objectif ni bonus ni record",
		bool(legacy.get("legacy", false)) and (legacy["objectives"] as Array).is_empty()
		and int(legacy["bonus"]) == 0 and int(legacy["bestRating"]) == 0
		and int(legacy["levelNumber"]) == 3 and bool(legacy["won"]), str(legacy))
	var renamed := report.duplicate(true)
	renamed["bestWeaponType"] = 10
	renamed["bestWeaponName"] = "ANCIEN NOM"
	var renamed_report := BATTLE_REPORT.from_saved(renamed, combat, profile, true)
	_check("rapport relu : nom d'arme dans la langue courante",
		str(renamed_report["bestWeaponName"]) == BATTLE_REPORT.weapon_name(10)
		and str(renamed_report["bestWeaponName"]) != "ANCIEN NOM",
		str(renamed_report["bestWeaponName"]))
	# Canon à plomb : des plombs qui dépassent leur portée sans toucher
	# n'émettent aucun impact (pas de dégâts ni de tirs touchés fantômes).
	var weapon_ctrl := _controller(_catalog_state())
	weapon_ctrl.debug_activate_objective()
	var scatter := _module_of_type(weapon_ctrl, 61)
	weapon_ctrl.projectiles.clear()
	var miss_target := CombatTarget.new()
	miss_target.configure("loin_report", Vector2(720, 700), 15.0, 500)
	var volley := weapon_ctrl.projectiles.spawn_scatter_volley(
		scatter, Vector2(200, 400), -PI / 2.0, miss_target)
	for _miss_step in range(120):
		weapon_ctrl.projectiles.update([miss_target], [])
	_check("plombs manqués : aucun impact fantôme", not volley.is_empty()
		and weapon_ctrl.projectiles.hits.is_empty()
		and miss_target.hp == 500,
		"impacts %d / PV %d" % [weapon_ctrl.projectiles.hits.size(), miss_target.hp])
	# Bobine Tesla : chaque événement de chaîne porte le numéro du tir.
	var tesla := _module_of_type(weapon_ctrl, 62)
	weapon_ctrl.projectiles.clear()
	var tesla_a := CombatTarget.new()
	tesla_a.configure("rapport-tesla-a", Vector2(300, 300), 10.0, 60)
	var tesla_b := CombatTarget.new()
	tesla_b.configure("rapport-tesla-b", Vector2(340, 300), 10.0, 60)
	var arc := weapon_ctrl.projectiles.spawn_tesla_arc(
		tesla, Vector2(260, 300), 0.0, tesla_a, [tesla_a, tesla_b])
	var arc_ids_ok := arc != null and arc.shot_id > 0 and arc.arc_hit_events.size() == 2
	if arc_ids_ok:
		for entry in arc.arc_hit_events:
			if int((entry as Dictionary).get("shotId", 0)) != arc.shot_id:
				arc_ids_ok = false
	_check("tesla : tirs de chaîne numérotés pour un seul tir touché", arc_ids_ok,
		"shot %d / événements %s" % [arc.shot_id if arc != null else -1,
			str(arc.arc_hit_events) if arc != null else "—"])
	# Victoire par projectile : les tirs créés dans la frame du coup fatal
	# sont enregistrés avant la phase WON (donc dans le rapport).
	var timing := _controller(_demo_state())
	timing.start()
	timing.debug_activate_objective()
	timing.objective.hp = 0
	var timing_dummy := CombatTarget.new()
	timing_dummy.configure("timing_dummy", timing.ship.position + Vector2(0, -70),
		24.0, 100000, true, false, "alien")
	timing.weapons.register_target(timing_dummy)
	var shots_before_win := timing.state.shots_fired
	for step_index in range(240):
		timing.weapons.update(timing.state.time_frames + step_index)
		if timing.projectiles.player_shots_total > 0:
			break
	var won_shots := [-1]
	timing.state.phase_changed.connect(func(phase: int) -> void:
		if phase == GameState.Phase.WON:
			won_shots[0] = timing.state.shots_fired)
	timing.step()
	_check("victoire par projectile : tirs de la frame comptés avant WON",
		timing.state.phase == GameState.Phase.WON
		and won_shots[0] == timing.state.shots_fired
		and won_shots[0] > shots_before_win,
		"capturés %d / finaux %d / avant %d" % [won_shots[0],
			timing.state.shots_fired, shots_before_win])
	_end()


func _win_text(key: String) -> String:
	return DataStore.get_text(key, "default")


func _win_recorder(controller, options: Array = [], selected: int = -1,
		win_time: float = 1.5) -> HudDrawRecorder:
	var recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN.draw(recorder, controller, Vector2(-200, -200), 0.0, 0.0,
		win_time, options, "", false, null, Vector2(App.STAGE_SIZE), selected)
	return recorder


func _win_strings(recorder: HudDrawRecorder) -> Array:
	var result: Array = []
	for entry in recorder.strings:
		result.append(str((entry as Dictionary).get("text", "")))
	return result


func _win_has(recorder: HudDrawRecorder, text: String) -> bool:
	return _win_strings(recorder).has(text)


func _win_joined(recorder: HudDrawRecorder) -> String:
	return " | ".join(_win_strings(recorder))


func _test_win_panel_validation() -> void:
	## Validation des neuf cas de la refonte de l'écran de fin : télémétrie
	## réelle, ventilation exacte des ressources, états des cartes, héritage,
	## reprise en attente, HUD masqué et cadrage mobile.
	_start("refonte de l'écran de fin : validation")
	var ctl := _controller(_demo_state(), 0, 0, false)
	var profile: ShipState = ctl.ship.source_state
	ctl.state.level_number = 3
	ctl.state.phase = GameState.Phase.WON
	profile.pending_reward = {}
	profile.crystals = 0
	profile.unlocked_modules = []
	ProgressRules.unlock_module(profile, 10, 1)
	# Mission avec 20 tirs, 11 touchés, 87 éliminations, 52 s, sans dégâts.
	var run_state := GameState.new()
	run_state.configure({"x": 0, "y": 0, "number": 3}, 123, 20)
	run_state.begin()
	run_state.record_player_shots(20)
	for shot in range(1, 12):
		run_state.record_player_hit(10, 15, shot)
	run_state.enemies_destroyed = 87
	run_state.time_frames = 3120
	run_state.modules_lost = 0
	var clean_report: Dictionary = BATTLE_REPORT.build(run_state, profile, true)
	var clean_metrics := WIN_MODEL.metrics(ctl, clean_report)
	_check("mission gagnée sans dégâts : statistiques réelles exactes",
		str(clean_metrics.duration) == "00:52"
		and str(clean_metrics.damage_dealt) == "165"
		and str(clean_metrics.damage_taken) == "0"
		and str(clean_metrics.kills) == "87"
		and str(clean_metrics.shots) == "20"
		and int(clean_metrics.accuracy) == 55
		and bool(clean_metrics.has_weapon) and int(clean_metrics.best_damage) == 165
		and str(clean_metrics.best_weapon) != "—", str(clean_metrics))
	var objectives := WIN_MODEL.objectives(clean_report)
	var no_loss_earned := false
	for item_value in objectives.get("items", []):
		var item: Dictionary = item_value
		if str(item.get("key", "")) == BATTLE_REPORT.OBJ_NO_LOSS:
			no_loss_earned = bool(item.get("earned", false))
	_check("objectifs réels dessinés",
		not bool(objectives.legacy) and no_loss_earned
		and int(objectives.bonus) == int(clean_report.get("bonus", 0)), str(objectives))
	profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 10,
		"baseCrystals": 10, "performanceBonus": 0, "bossBonus": 0,
		"options": [], "returnRoute": "hangar", "grabber": 0}
	ctl.state.battle_report = clean_report
	ctl.state.reward_crystals = 10
	var clean_rec := _win_recorder(ctl, [], -1, 1.5)
	_check("nombreuses éliminations et dégâts nuls : tuiles réelles dessinées",
		_win_has(clean_rec, "00:52") and _win_has(clean_rec, "165")
		and _win_has(clean_rec, "87") and _win_has(clean_rec, "55%")
		and _win_has(clean_rec, "0")
		and _win_has(clean_rec, _win_text("UI_WIN_STAT_TAKEN")),
		_win_joined(clean_rec))
	run_state.record_damage_received(27)
	var damaged_report: Dictionary = BATTLE_REPORT.build(run_state, profile, true)
	var damaged_metrics := WIN_MODEL.metrics(ctl, damaged_report)
	_check("mission gagnée avec dégâts : 27 dégâts reçus",
		str(damaged_metrics.damage_taken) == "27"
		and str(damaged_metrics.damage_dealt) == "165"
		and str(damaged_metrics.kills) == "87", str(damaged_metrics))
	# Mission sans tir : précision non applicable, aucune arme inventée.
	var no_shot_state := GameState.new()
	no_shot_state.configure({"x": 0, "y": 0, "number": 3}, 124, 20)
	no_shot_state.begin()
	no_shot_state.enemies_destroyed = 3
	no_shot_state.record_damage_received(4)
	no_shot_state.time_frames = 600
	var no_shot_report: Dictionary = BATTLE_REPORT.build(no_shot_state, profile, true)
	var no_shot_metrics := WIN_MODEL.metrics(ctl, no_shot_report)
	_check("mission sans tir : 0 tir, précision non applicable, arme absente",
		str(no_shot_metrics.shots) == "0" and int(no_shot_metrics.shots_value) == 0
		and not bool(no_shot_metrics.has_weapon)
		and str(no_shot_metrics.best_weapon) == "—", str(no_shot_metrics))
	profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 10,
		"baseCrystals": 10, "performanceBonus": 0, "bossBonus": 0,
		"options": [], "returnRoute": "hangar", "grabber": 0}
	ctl.state.battle_report = no_shot_report
	ctl.state.reward_crystals = 10
	var no_shot_strings := _win_strings(_win_recorder(ctl, [], -1, 1.5))
	_check("panneau sans tir : N/A dessiné à la place de 0 %",
		no_shot_strings.has(_win_text("UI_WIN_NA"))
		and not no_shot_strings.has("0%"), str(no_shot_strings))
	# Grosse récompense : ventilation complète et animation d'attribution.
	profile.crystals = 265
	ctl.state.reward_crystals = 500000
	ctl.state.boss_reward_bonus = 5000
	ctl.state.battle_report = damaged_report
	profile.pending_reward = {
		"levelX": 0, "levelY": 0, "crystals": 500000,
		"baseCrystals": 494000, "performanceBonus": 1000, "bossBonus": 5000,
		"crystalsBefore": 250, "lootCrystals": 15,
		"modulesAlive": 7, "modulesTotal": 9, "stored": 12,
		"report": damaged_report.duplicate(true), "options": [],
		"returnRoute": "hangar", "grabber": 0,
	}
	var breakdown := WIN_MODEL.rewards(ctl, damaged_report)
	_check("ventilation exacte des récompenses",
		bool(breakdown.known_before) and int(breakdown.before) == 250
		and int(breakdown.loot) == 15 and int(breakdown.base) == 494000
		and int(breakdown.bonus) == 1000 and int(breakdown.boss) == 5000
		and int(breakdown.total) == 500000 and int(breakdown.final) == 500265,
		str(breakdown))
	var ship := WIN_MODEL.ship_info(ctl, damaged_report)
	_check("modules et ressources récupérées exacts",
		bool(ship.known_modules) and int(ship.alive) == 7 and int(ship.total) == 9
		and int(ship.stored) == 12, str(ship))
	var gain_format := _win_text("UI_WIN_REWARD_GAIN")
	var big_rec := _win_recorder(ctl, [], -1, 1.5)
	_check("panneau grosse récompense : montants et ventilation dessinés",
		_win_has(big_rec, "250") and _win_has(big_rec, gain_format % 15)
		and _win_has(big_rec, gain_format % 494000)
		and _win_has(big_rec, gain_format % 1000)
		and _win_has(big_rec, gain_format % 5000)
		and _win_has(big_rec, "500265")
		and _win_has(big_rec, "7 / 9") and _win_has(big_rec, "12")
		and _win_has(big_rec, _win_text("UI_WIN_STAT_TAKEN")), _win_joined(big_rec))
	var early_rec := _win_recorder(ctl, [], -1, 0.12)
	_check("attribution des récompenses animée",
		_win_has(early_rec, "250") and not _win_has(early_rec, "500265")
		and not _win_has(early_rec, gain_format % 494000)
		and _win_has(big_rec, "500265"), _win_joined(early_rec))
	# Cartes : disponible, trop chère, déjà possédée, indisponible, unique,
	# aucune option et liste mixte.
	var card_ctl := _controller(_default_state(), 0, 0, false)
	var card_profile: ShipState = card_ctl.ship.source_state
	card_ctl.state.level_number = 3
	card_ctl.state.phase = GameState.Phase.WON
	card_ctl.state.battle_report = damaged_report
	card_profile.pending_reward = {}
	card_profile.crystals = 10000
	card_profile.unlocked_modules = []
	ProgressRules.unlock_module(card_profile, 10, 1)
	var rifle_option := {"type": 10, "level": 2}
	var fuel_option := {"type": 5, "level": 2}
	var available_card := WIN_MODEL.card(card_ctl, rifle_option, 0, 10000)
	var stat_changed := false
	for row_value in available_card.get("stats", []):
		var row: Dictionary = row_value
		if not str(row.get("before", "")).is_empty() \
				and str(row.get("after", "")) != str(row.get("before", "")):
			stat_changed = true
	_check("carte disponible : nom, niveaux avant/après, stats et coût",
		str(available_card.state) == "available" and bool(available_card.selectable)
		and int(available_card.current_level) == 1 and int(available_card.level) == 2
		and int(available_card.price) > 0 and stat_changed
		and not (available_card.stats_before as Dictionary).is_empty()
		and not (available_card.stats_after as Dictionary).is_empty()
		and str(available_card.name) == ProgressRules.module_name(10, 2),
		str(available_card))
	_check("carte disponible : sélectionnable seule",
		WIN_MODEL.selectable_indices(card_ctl, [rifle_option]) == [0])
	_check("cartes : zone tactile égale à la carte dessinée",
		WIN_PANEL.card_rect(0) == WIN_PANEL.defaults().slots[0]["button"]
		and WIN_PANEL.card_rect(1) == WIN_PANEL.defaults().slots[1]["button"]
		and GameUI.reward_card_rect(0, 2) == WIN_PANEL.card_rect(0)
		and GameUI.reward_card_rect(1, 2) == WIN_PANEL.card_rect(1)
		and WIN_PANEL.card_rect(0).size.y >= 44.0
		and GameUI.WIN_OK_RECT.size.y >= 44.0)
	var two_options := [rifle_option, fuel_option]
	var two_rec := _win_recorder(card_ctl, two_options, 0, 1.5)
	var two_joined := _win_joined(two_rec)
	_check("cartes réelles : titre et noms alignés sur les options",
		WIN_MODEL.selectable_indices(card_ctl, two_options) == [0, 1]
		and _win_has(two_rec, _win_text("UI_WIN_PICK"))
		and two_joined.contains(ProgressRules.module_name(10, 2))
		and two_joined.contains(ProgressRules.module_name(5, 2))
		and _win_has(two_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(two_rec, _win_text("UI_WIN_CARD_STATE_AVAILABLE"))
		and _win_has(two_rec, _win_text("UI_WIN_CARD_HINT_UNLOCK"))
		and _win_has(two_rec, _win_text("UI_WIN_CONFIRM")), two_joined)
	var one_rec := _win_recorder(card_ctl, [rifle_option], 0, 1.5)
	_check("une seule option : titre singulier et une carte sélectionnée",
		WIN_MODEL.selectable_indices(card_ctl, [rifle_option]) == [0]
		and _win_has(one_rec, _win_text("UI_WIN_PICK_ONE"))
		and _win_has(one_rec, _win_text("UI_WIN_CARD_STATE_SELECTED")))
	card_profile.crystals = 0
	card_ctl.state.reward_crystals = 0
	var expensive_card := WIN_MODEL.card(card_ctl, rifle_option, 0, 0)
	_check("carte trop chère : sélectionnable avec état et hint distincts",
		str(expensive_card.state) == "expensive"
		and bool(expensive_card.selectable) and int(expensive_card.price) > 0
		and WIN_MODEL.selectable_indices(card_ctl, [rifle_option]) == [0],
		str(expensive_card))
	var expensive_rec := _win_recorder(card_ctl, [rifle_option], -1, 1.5)
	_check("carte trop chère : badge, hint et confirmation dessinés",
		_win_has(expensive_rec, _win_text("UI_WIN_CARD_STATE_EXPENSIVE"))
		and _win_has(expensive_rec, _win_text("UI_WIN_CARD_HINT_EXPENSIVE"))
		and _win_has(expensive_rec, _win_text("UI_WIN_CONFIRM")))
	var expensive_selected_rec := _win_recorder(card_ctl, [rifle_option], 0, 1.5)
	_check("carte trop chère sélectionnée : badge sélection distinct",
		_win_has(expensive_selected_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(expensive_selected_rec, _win_text("UI_WIN_CARD_HINT_EXPENSIVE")))
	ProgressRules.unlock_module(card_profile, 10, 2)
	var owned_card := WIN_MODEL.card(card_ctl, rifle_option, 0, 0)
	var owned_after: Dictionary = card_profile.catalog.stats_for(10, 2)
	var owned_price := int(owned_after.get("price", -1))
	var owned_rows: Array = owned_card.get("stats", []) \
		if typeof(owned_card.get("stats", [])) == TYPE_ARRAY else []
	var owned_stats_ok := not owned_rows.is_empty() and owned_price > 0 \
		and int(owned_card.price) == owned_price \
		and not (owned_card.stats_before as Dictionary).is_empty() \
		and not (owned_card.stats_after as Dictionary).is_empty()
	var owned_damage := ""
	for row_value in owned_rows:
		var row: Dictionary = row_value
		if bool(row.get("changed", true)) \
				or str(row.get("before", "")) != str(row.get("after", "")) \
				or str(row.get("after", "")).is_empty():
			owned_stats_ok = false
		if str(row.get("key", "")) == "damage":
			owned_damage = str(row.get("after", ""))
	if not owned_after.has("damage") \
			or owned_damage != str(int(owned_after.get("damage", 0))):
		owned_stats_ok = false
	_check("carte déjà possédée : non sélectionnable, prix et statistiques réels",
		str(owned_card.state) == "owned" and not bool(owned_card.selectable)
		and WIN_MODEL.selectable_indices(card_ctl, [rifle_option]).is_empty()
		and owned_stats_ok, str(owned_card))
	var owned_rec := _win_recorder(card_ctl, [rifle_option], 0, 1.5)
	_check("carte possédée : état, hint, titre aucun, prix et stats réels dessinés",
		_win_has(owned_rec, _win_text("UI_WIN_CARD_STATE_OWNED"))
		and _win_has(owned_rec, _win_text("UI_WIN_CARD_HINT_OWNED"))
		and _win_has(owned_rec, _win_text("UI_WIN_PICK_NONE"))
		and _win_has(owned_rec, _win_text("UI_WIN_CONTINUE"))
		and _win_has(owned_rec, _win_text("UI_WIN_CARD_COST") % owned_price)
		and not _win_strings(owned_rec).has("No stat change")
		and not _win_strings(owned_rec).has("Aucune statistique modifiée")
		and _win_joined(owned_rec).contains(_win_text("UI_SHOP_STAT_HP"))
		and not _win_has(owned_rec, _win_text("UI_WIN_CARD_STATE_SELECTED")),
		_win_joined(owned_rec))
	ProgressRules.unlock_module(card_profile, 10, 3)
	var stale_owned := WIN_MODEL.card(card_ctl, {"type": 10, "level": 1}, 0, 0)
	var stale_expected: Dictionary = card_profile.catalog.stats_for(10, 3)
	var stale_damage_ok := false
	for row_value in stale_owned.get("stats", []):
		var row: Dictionary = row_value
		if str(row.get("key", "")) == "damage":
			stale_damage_ok = str(row.get("after", "")) \
				== str(int(stale_expected.get("damage", 0)))
	_check("carte possédée obsolète : niveau affiché, prix et stats alignés",
		str(stale_owned.state) == "owned" and int(stale_owned.level) == 3
		and int(stale_owned.current_level) == 3
		and int(stale_owned.price) == int(stale_expected.get("price", -1))
		and int(stale_owned.price) > 0 and stale_damage_ok, str(stale_owned))
	var missing_option := {"type": 99999, "level": 1}
	var missing_card := WIN_MODEL.card(card_ctl, missing_option, 0, 10000)
	_check("carte absente du catalogue : aucun prix, niveau ni statistique inventés",
		str(missing_card.state) == "missing" and not bool(missing_card.selectable)
		and int(missing_card.price) < 0 and int(missing_card.level) == 0
		and int(missing_card.current_level) == 0
		and (missing_card.stats as Array).is_empty()
		and (missing_card.stats_before as Dictionary).is_empty()
		and (missing_card.stats_after as Dictionary).is_empty()
		and WIN_MODEL.selectable_indices(card_ctl, [missing_option]).is_empty(),
		str(missing_card))
	var missing_rec := _win_recorder(card_ctl, [missing_option], 0, 1.5)
	var missing_strings := _win_strings(missing_rec)
	_check("carte indisponible : badge, hint et tirets dessinés sans prix ni niveau",
		_win_has(missing_rec, _win_text("UI_WIN_CARD_STATE_MISSING"))
		and _win_has(missing_rec, _win_text("UI_WIN_CARD_HINT_MISSING"))
		and missing_strings.has("—")
		and not _win_has(missing_rec, _win_text("UI_WIN_CARD_COST") % 0)
		and not _win_has(missing_rec, _win_text("UI_WIN_CARD_LEVEL_FIRST") % 1)
		and not _win_strings(missing_rec).has("No stat change")
		and not _win_strings(missing_rec).has("Aucune statistique modifiée")
		and not _win_has(missing_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(missing_rec, _win_text("UI_WIN_CONTINUE")), _win_joined(missing_rec))
	var out_option := {"type": 10, "level": 99}
	var out_card := WIN_MODEL.card(card_ctl, out_option, 0, 10000)
	var missing_dashes := 0
	for shown in missing_strings:
		if shown == "—":
			missing_dashes += 1
	_check("carte indisponible hors catalogue : trois tirets, aucun prix ni niveau",
		str(out_card.state) == "missing" and not bool(out_card.selectable)
		and int(out_card.price) < 0 and int(out_card.level) == 0
		and (out_card.stats as Array).is_empty()
		and WIN_MODEL.selectable_indices(card_ctl, [out_option]).is_empty()
		and GAME_HUD_SKIN.WIN_SKIN._card_level_text(missing_card, "missing") == "—"
		and GAME_HUD_SKIN.WIN_SKIN._card_cost_text(missing_card) == "—"
		and GAME_HUD_SKIN.WIN_SKIN._card_stats_text(missing_card) == "—"
		and missing_dashes >= 3, str(out_card))
	var empty_rec := _win_recorder(card_ctl, [], -1, 1.5)
	_check("aucune amélioration : message dédié et bouton continuer",
		WIN_MODEL.selectable_indices(card_ctl, []).is_empty()
		and _win_has(empty_rec, _win_text("UI_WIN_NO_UPGRADE_BODY"))
		and _win_has(empty_rec, _win_text("UI_WIN_PICK_NONE"))
		and _win_has(empty_rec, _win_text("UI_WIN_CONTINUE")))
	card_profile.unlocked_modules = []
	ProgressRules.unlock_module(card_profile, 10, 1)
	card_profile.crystals = 10000
	var mixed_options := [{"type": 10, "level": 1}, fuel_option]
	_check("liste mixte : seule la carte déblocable est sélectionnable",
		WIN_MODEL.selectable_indices(card_ctl, mixed_options) == [1])
	var mixed_rec := _win_recorder(card_ctl, mixed_options, 1, 1.5)
	_check("liste mixte : titre singulier pour une seule carte sélectionnable",
		_win_has(mixed_rec, _win_text("UI_WIN_PICK_ONE"))
		and not _win_has(mixed_rec, _win_text("UI_WIN_PICK"))
		and _win_has(mixed_rec, _win_text("UI_WIN_CARD_STATE_OWNED"))
		and _win_has(mixed_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(mixed_rec, _win_text("UI_WIN_CARD_HINT_UNLOCK")),
		_win_joined(mixed_rec))
	var hint_locales_ok := true
	var parsed_hints: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://Data/ui_texts.json"))
	var hint_locales: Dictionary = parsed_hints as Dictionary \
		if typeof(parsed_hints) == TYPE_DICTIONARY else {}
	var forbidden_hints := ["unlocked now", "unlock now", "débloquée maintenant",
		"débloquée, achat", "открыто сейчас", "откроется, покупка"]
	var confirm_words := {"default": "confirm", "fr": "confirmer", "ru": "подтвер"}
	var hint_detail: Array = []
	for lang in ["default", "fr", "ru"]:
		var locale: Dictionary = hint_locales.get(lang, {}) \
			if typeof(hint_locales.get(lang, {})) == TYPE_DICTIONARY else {}
		var unlock_hint := str(locale.get("UI_WIN_CARD_HINT_UNLOCK", "")).to_lower()
		var expensive_hint := str(locale.get("UI_WIN_CARD_HINT_EXPENSIVE", "")).to_lower()
		if unlock_hint.is_empty() or expensive_hint.is_empty() \
				or not unlock_hint.contains(str(confirm_words[lang])) \
				or not expensive_hint.contains(str(confirm_words[lang])):
			hint_locales_ok = false
		for forbidden in forbidden_hints:
			if unlock_hint.contains(forbidden) or expensive_hint.contains(forbidden):
				hint_locales_ok = false
		hint_detail.append("%s: %s / %s" % [lang, unlock_hint, expensive_hint])
	_check("hints de déblocage : formulation avant confirmation en trois langues",
		hint_locales_ok, " | ".join(hint_detail))
	# Ancien rapport migré : aucun zéro ni durée inventés.
	var legacy_ctl := _controller(_default_state(), 0, 0, false)
	var legacy_profile: ShipState = legacy_ctl.ship.source_state
	legacy_ctl.state.level_number = 3
	legacy_ctl.state.phase = GameState.Phase.WON
	legacy_ctl.state.time_frames = 0
	legacy_ctl.state.reward_crystals = 27
	legacy_profile.crystals = 11
	legacy_profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 27,
		"options": [], "returnRoute": "hangar", "grabber": 0}
	var legacy_report: Dictionary = BATTLE_REPORT.from_saved({},
		legacy_ctl.state, legacy_profile, true)
	legacy_ctl.state.battle_report = legacy_report
	var legacy_metrics := WIN_MODEL.metrics(legacy_ctl, legacy_report)
	var legacy_objectives := WIN_MODEL.objectives(legacy_report)
	var legacy_rewards := WIN_MODEL.rewards(legacy_ctl, legacy_report)
	_check("rapport hérité : tirets, aucun zéro ni bonus inventé",
		bool(legacy_metrics.legacy) and str(legacy_metrics.duration) == "—"
		and str(legacy_metrics.damage_dealt) == "—"
		and str(legacy_metrics.damage_taken) == "—"
		and str(legacy_metrics.kills) == "—" and str(legacy_metrics.shots) == "—"
		and not bool(legacy_metrics.has_weapon)
		and str(legacy_metrics.best_weapon) == "—"
		and bool(legacy_objectives.legacy) and not bool(legacy_rewards.known_before)
		and int(legacy_rewards.before) == 0 and int(legacy_rewards.loot) == 0
		and int(legacy_rewards.base) == 27 and int(legacy_rewards.total) == 27
		and int(legacy_rewards.final) == 38, str(legacy_rewards))
	var legacy_strings := _win_strings(_win_recorder(legacy_ctl, [], -1, 1.5))
	_check("panneau hérité : tirets dessinés, pas de 00:00",
		legacy_strings.has("—") and not legacy_strings.has("00:00"),
		str(legacy_strings))
	# Reprise d'une récompense en attente : durée lue dans le rapport.
	var restored_ctl := _controller(_default_state(), 0, 0, false)
	var restored_profile: ShipState = restored_ctl.ship.source_state
	restored_profile.crystals = 105
	restored_ctl.state.level_number = 3
	restored_ctl.state.phase = GameState.Phase.WON
	restored_ctl.state.time_frames = 0
	restored_ctl.state.reward_crystals = 27
	restored_profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 27,
		"baseCrystals": 20, "performanceBonus": 7, "bossBonus": 0,
		"crystalsBefore": 100, "lootCrystals": 5, "modulesAlive": 4,
		"modulesTotal": 6, "stored": 3, "report": damaged_report.duplicate(true),
		"options": [], "returnRoute": "hangar", "grabber": 0}
	var pending_report: Dictionary = restored_profile.pending_reward.report
	var restored_report: Dictionary = BATTLE_REPORT.from_saved(pending_report,
		restored_ctl.state, restored_profile, true)
	restored_ctl.state.battle_report = restored_report
	var restored_metrics := WIN_MODEL.metrics(restored_ctl,
		WIN_MODEL.report_for(restored_ctl))
	var restored_ship := WIN_MODEL.ship_info(restored_ctl, restored_report)
	_check("reprise en attente : durée et télémétrie relues du rapport",
		int(restored_report.get("frames", 0)) == 3120
		and str(restored_metrics.duration) == "00:52"
		and str(restored_metrics.damage_taken) == "27"
		and str(restored_metrics.kills) == "87"
		and int(restored_ship.alive) == 4 and int(restored_ship.total) == 6
		and int(restored_ship.stored) == 3, str(restored_metrics))
	# HUD de combat entièrement masqué derrière la fenêtre de fin.
	var finished_rec := _win_recorder(ctl, [], -1, 1.5)
	var direct_rec := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(direct_rec, direct_rec, ctl,
		Vector2(-200, -200), 1.5, [], "", null, Vector2(App.STAGE_SIZE), -1)
	_check("HUD de combat masqué derrière la fenêtre de fin",
		finished_rec.strings.size() == direct_rec.strings.size()
		and finished_rec.rects.size() == direct_rec.rects.size()
		and finished_rec.textures == direct_rec.textures,
		"%d/%d textes, %d/%d rects" % [finished_rec.strings.size(),
			direct_rec.strings.size(), finished_rec.rects.size(),
			direct_rec.rects.size()])
	# Plusieurs ratios : panneau, cartes et bouton contenus et assez grands.
	var geom = WIN_PANEL.defaults()
	var ratio_specs := [Vector2(1024, 768), Vector2(1280, 720),
		Vector2(1920, 1200), Vector2(720, 1280), Vector2(2400, 1080),
		Vector2(2520, 1080)]
	STAGE_LAYOUT.force_fill_width = true
	for size_value in ratio_specs:
		var screen_size: Vector2 = size_value
		var stage := Control.new()
		STAGE_LAYOUT.fit_extended(stage, Rect2(Vector2.ZERO, screen_size))
		var extra := maxf(0.0, stage.size.x - 820.0) * 0.5
		var shift := Vector2(extra, 0.0)
		var panel_local := Rect2(geom.panel.position + shift, geom.panel.size)
		var ok_local := Rect2(geom.ok.position + shift, geom.ok.size)
		var card0_local := Rect2((geom.slots[0]["button"] as Rect2).position + shift,
			(geom.slots[0]["button"] as Rect2).size)
		var card1_local := Rect2((geom.slots[1]["button"] as Rect2).position + shift,
			(geom.slots[1]["button"] as Rect2).size)
		var panel_phys := Rect2(stage.position + panel_local.position * stage.scale,
			panel_local.size * stage.scale)
		var ok_phys := Rect2(stage.position + ok_local.position * stage.scale,
			ok_local.size * stage.scale)
		var card0_phys := Rect2(stage.position + card0_local.position * stage.scale,
			card0_local.size * stage.scale)
		var card1_phys := Rect2(stage.position + card1_local.position * stage.scale,
			card1_local.size * stage.scale)
		var screen_rect := Rect2(Vector2.ZERO, screen_size)
		var inside := screen_rect.grow(0.5).encloses(panel_phys) \
			and panel_phys.encloses(ok_phys) and panel_phys.encloses(card0_phys) \
			and panel_phys.encloses(card1_phys) \
			and not ok_phys.intersects(card0_phys) \
			and not ok_phys.intersects(card1_phys)
		_check("panneau de fin contenu et tactile à %dx%d" % [int(screen_size.x),
				int(screen_size.y)],
			inside and ok_phys.size.y >= 40.0 and ok_phys.size.x >= 120.0
			and card0_phys.size.y >= 40.0 and card0_phys.size.x >= 180.0
			and minf(stage.scale.x, stage.scale.y) >= 0.85,
			"panneau %s / OK %s / carte %s / échelle %s" % [panel_phys,
				ok_phys, card0_phys, str(stage.scale)])
		stage.free()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_state_transitions() -> void:
	_start("transitions d'état")
	var controller := _controller(_default_state(), 0, 0, false)
	_check("état initial READY", controller.state.phase == GameState.Phase.READY)
	_check("pas de simulation en READY", not controller.state.is_playing())
	var time_before := controller.state.time_frames
	controller.step()
	_check("step ignoré en READY", controller.state.time_frames == time_before)
	controller.start()
	_check("état PLAYING", controller.state.phase == GameState.Phase.PLAYING)
	_check("begin idempotent", not controller.state.begin())
	controller.state.win(true)
	_check("victoire unique", not controller.state.win(true))
	_check("défaite refusée après victoire", not controller.state.lose("x"))
	_check("phase finale WON", controller.state.phase == GameState.Phase.WON)
	check_state_phase_name()
	_end()


func check_state_phase_name() -> void:
	_check("nom de phase", GameState.Phase.WON == 2)


func _container_nodes(environment: EnvironmentController) -> Array:
	var result: Array = []
	for value in environment.resources:
		var node := value as ResourceNode
		if node != null and node.kind == "res_cont":
			result.append(node)
	return result


func _remove_container_test_save() -> void:
	for suffix in ["", ".tmp", ".prev", ".bak"]:
		var absolute := App.absolute_path(CONTAINER_TEST_SAVE + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _test_container_persistence() -> void:
	## Une planète forcée à deux caisses : on ramasse chacune à son tour, on
	## sauvegarde le profil et on recharge. L’autre caisse doit rester au même
	## endroit, sans régénération, quel que soit l’ordre de ramassage.
	_start("caisses garanties et aléatoires après sauvegarde")
	var base := _controller(_default_state(), 2)
	var level_data := base.environment.level.duplicate(true)
	level_data["containerChance"] = 1.0
	var terrain := base.environment.terrain
	var grabber := _module_of_type(base, 25)
	_check("grappin disponible pour le test des caisses", grabber != null)
	if grabber == null:
		_end()
		return
	for pick_index in range(2):
		var profile := _default_state()
		grabber.loaded_items.clear()
		grabber.current_loading = 0
		var environment := EnvironmentController.new()
		environment.setup(level_data, terrain, profile)
		var crates := _container_nodes(environment)
		_check("niveau 2 forcé : deux caisses", crates.size() == 2, str(crates.size()))
		if crates.size() != 2:
			continue
		var picked := crates[pick_index] as ResourceNode
		var survivor := crates[1 - pick_index] as ResourceNode
		var picked_label := "première" if pick_index == 0 else "seconde"
		var survivor_label := "seconde" if pick_index == 0 else "première"
		var expected_position := survivor.position
		picked.state = "tractor"
		picked.module_id = grabber.id
		picked.position = grabber.position
		environment.update(base.ship, base.state)
		_check("%s prise : une seule caisse restante" % picked_label,
			environment.resource_count("res_cont") == 1,
			str(environment.resource_count("res_cont")))
		_check("%s chargée dans le grappin" % picked_label,
			grabber.loaded_items.has("res_cont"))
		var expected_snapshot := environment.snapshot_resources()
		_remove_container_test_save()
		_check("profil sauvegardé après la prise %s" % picked_label,
			profile.save_to_file(CONTAINER_TEST_SAVE), profile.error)
		var loaded := ShipState.new(catalog)
		_check("profil rechargé après la prise %s" % picked_label,
			loaded.load_from_file(CONTAINER_TEST_SAVE), loaded.error)
		_check("ressources restantes sauvegardées avec la prise %s" % picked_label,
			loaded.has_level_resources(2, 0))
		_check("instantané complet sauvegardé après la prise %s" % picked_label,
			JSON.stringify(loaded.saved_level_resources(2, 0))
				== JSON.stringify(expected_snapshot))
		var reloaded_environment := EnvironmentController.new()
		reloaded_environment.setup(level_data, terrain, loaded)
		var remaining := _container_nodes(reloaded_environment)
		_check("%s restante disponible après rechargement" % survivor_label,
			remaining.size() == 1, str(remaining.size()))
		if remaining.size() == 1:
			_check("%s restante au même endroit" % survivor_label,
				(remaining[0] as ResourceNode).position.is_equal_approx(expected_position),
				"%s != %s" % [str((remaining[0] as ResourceNode).position),
					str(expected_position)])
		_check("instantané complet restauré après la prise %s" % picked_label,
			JSON.stringify(reloaded_environment.snapshot_resources())
				== JSON.stringify(expected_snapshot))
		_check("aucune caisse régénérée après la prise %s" % picked_label,
			reloaded_environment.resource_count("res_cont") == 1,
			str(reloaded_environment.resource_count("res_cont")))
	_remove_container_test_save()
	_end()


func _test_container_supply() -> void:
	_start("conteneurs par niveau")
	var profile := _default_state()
	var controller := _controller(profile)
	var container_count := controller.environment.resource_count("res_cont")
	_check("au moins un conteneur garanti par niveau", container_count >= 1,
		str(container_count))
	var level_two := _controller(_default_state(), 2)
	var level_two_count := level_two.environment.resource_count("res_cont")
	_check("niveau 2 : caisse garantie et second tirage",
		level_two_count >= 1 and level_two_count <= 2, str(level_two_count))
	var sample_ok := true
	for level_x in [0, 1, 2, 4, 42, 127]:
		var sample := _controller(_default_state(), level_x)
		if sample.environment.resource_count("res_cont") < 1:
			sample_ok = false
	_check("caisse garantie sur un échantillon de niveaux", sample_ok)
	var forced_level := level_two.environment.level.duplicate(true)
	forced_level["containerChance"] = 1.0
	var forced_env := EnvironmentController.new()
	forced_env.setup(forced_level, level_two.environment.terrain, _default_state())
	_check("second tirage garanti à 100 %",
		forced_env.resource_count("res_cont") == 2,
		str(forced_env.resource_count("res_cont")))
	var without_bonus := level_two.environment.level.duplicate(true)
	without_bonus["containerChance"] = 0.0
	var without_bonus_env := EnvironmentController.new()
	without_bonus_env.setup(without_bonus, level_two.environment.terrain, _default_state())
	_check("pas de second tirage à 0 %",
		without_bonus_env.resource_count("res_cont") == 1,
		str(without_bonus_env.resource_count("res_cont")))
	var snapshot := controller.environment.snapshot_resources()
	profile.store_level_resources(0, 0, snapshot)
	var restored := _controller(profile)
	_check("conteneur restauré exactement",
		restored.environment.resource_count("res_cont") == container_count,
		"%d != %d" % [restored.environment.resource_count("res_cont"), container_count])
	_check("ressources restaurées sans régénération",
		JSON.stringify(restored.environment.snapshot_resources())
			== JSON.stringify(snapshot))
	var node: ResourceNode = null
	for value in restored.environment.resources:
		if (value as ResourceNode).kind == "res_cont":
			node = value
			break
	var grabber := _module_of_type(restored, 25)
	if node != null and grabber != null:
		restored.environment._collect(node, grabber, restored.ship, restored.state)
	var remaining_kinds: Array = []
	var restored_snapshot: Variant = profile.saved_level_resources(0, 0)
	if restored_snapshot is Array:
		for entry in restored_snapshot:
			remaining_kinds.append(str((entry as Dictionary).get("kind", "")))
	_check("caisse retirée de l'instantané au ramassage",
		profile.has_level_resources(0, 0) and not remaining_kinds.has("res_cont"),
		str(remaining_kinds))
	var paused := _controller(profile)
	_check("niveau 0 : reprise sans caisse régénérée",
		paused.environment.resource_count("res_cont") == 0,
		str(paused.environment.resource_count("res_cont")))
	profile.complete_level(0, 0)
	var replay := _controller(profile)
	_check("caisse garantie non rejouable après victoire",
		replay.environment.resource_count("res_cont") == 0,
		str(replay.environment.resource_count("res_cont")))
	var legacy := _default_state()
	legacy.store_level_resources(0, 0, [{"kind": "res_C", "x": 120.0, "y": 120.0}])
	var resumed := _controller(legacy)
	_check("ancienne sauvegarde : aucun rattrapage de caisse",
		resumed.environment.resource_count("res_cont") == 0,
		str(resumed.environment.resource_count("res_cont")))
	_end()


func _square_clear(terrain: TerrainGenerator, center: Vector2, half: Vector2) -> bool:
	if terrain == null:
		return true
	var size := terrain.world_size()
	if center.x - half.x < 0.0 or center.y - half.y < 0.0 \
			or center.x + half.x > size.x or center.y + half.y > size.y:
		return false
	for gx in [-1.0, 0.0, 1.0]:
		for gy in [-1.0, 0.0, 1.0]:
			var sample := center + Vector2(half.x * float(gx), half.y * float(gy))
			if terrain.is_ground_world(sample):
				return false
	return true


func _point_footprint_clear(terrain: TerrainGenerator, center: Vector2,
		kind: String = "res_C") -> bool:
	## Emprise réellement dessinée de l'objet (échelle et oscillation comprises).
	return _square_clear(terrain, center, ResourceNode.draw_half_extent(kind))


func _resource_footprint_clear(environment: EnvironmentController,
		node: ResourceNode) -> bool:
	if node == null or environment == null:
		return false
	return _point_footprint_clear(environment.terrain, node.position, node.kind)


func _test_resource_borders() -> void:
	_start("objets hors des bordures")
	var level_manager := LevelManager.new()
	var initial_ok := true
	var initial_total := 0
	for level_x in range(128):
		var data: Dictionary = level_manager.load_level(level_x, 0)
		var env := EnvironmentController.new()
		env.setup(data, level_manager.terrain, _default_state())
		for value in env.resources:
			var node := value as ResourceNode
			if node == null:
				continue
			initial_total += 1
			if not _resource_footprint_clear(env, node):
				initial_ok = false
		env.resources.clear()
	_check("génération : aucun objet dans les bordures",
		initial_ok and initial_total > 0, str(initial_total))
	var controller := _controller(_default_state(), 0)
	var environment := controller.environment
	var terrain := environment.terrain
	environment.resources.clear()
	var wall := terrain.cell_center(0, 0)
	var enemy_drop := environment.spawn_enemy_drop("res_C", wall,
		Vector2(2.0, 0.0))
	_check("butin d'ennemi tué dans une bordure : replacé dans l'espace libre",
		enemy_drop != null and _resource_footprint_clear(environment, enemy_drop),
		str(enemy_drop.position) if enemy_drop != null else "absent")
	environment.resources.clear()
	var dropped_items := environment.drop_items(["res_C", "res_R", "res_G", "res_B",
		"res_f", "res_cont", "res_aust", "res_enginer"], wall)
	var items_ok := dropped_items.size() == 8
	for value in dropped_items:
		var node := value as ResourceNode
		if node == null or not _resource_footprint_clear(environment, node):
			items_ok = false
	_check("grappin détruit près d'une bordure : objets replacés hors bordures",
		items_ok, str(dropped_items.size()))
	environment.resources.clear()
	var moving_start := Vector2(-1, -1)
	var clearance := ResourceNode.clearance_half("res_C")
	for cell_y in range(terrain.height):
		for cell_x in range(2, terrain.width):
			if terrain.is_ground_cell(cell_x, cell_y) \
					or not terrain.is_ground_cell(cell_x - 2, cell_y):
				continue
			var center := terrain.cell_center(cell_x, cell_y)
			if _square_clear(terrain, center, clearance):
				moving_start = center
				break
		if moving_start.x >= 0.0:
			break
	var moving_node: ResourceNode = null
	var fast_enough := false
	if moving_start.x >= 0.0:
		moving_node = environment.spawn_enemy_drop("res_C", moving_start,
			Vector2(-8.0, 0.0))
		fast_enough = moving_node.position.is_equal_approx(moving_start) \
			and moving_node.velocity.x < -7.9
	var stayed_clear := moving_node != null and fast_enough
	if moving_node != null:
		for _step in range(240):
			environment.update(controller.ship, controller.state)
			if not _resource_footprint_clear(environment, moving_node):
				stayed_clear = false
				break
	_check("butin lancé vers une bordure : jamais dans le terrain",
		stayed_clear, str(moving_node.position) if moving_node != null else "absent")
	_check("butin lancé vers une bordure : s'arrête dans l'espace libre",
		moving_node != null and moving_node.state == "idle" \
			and _resource_footprint_clear(environment, moving_node),
		str(moving_node.state) if moving_node != null else "absent")
	environment.resources.clear()
	var pulled := ResourceNode.new()
	pulled.setup("res_C", moving_start)
	environment.resources.append(pulled)
	for _step in range(160):
		environment._step_resource(pulled, Vector2(-4.2, 0.0))
	var held := ResourceNode.new()
	held.setup("res_C", moving_start)
	environment.resources.append(held)
	environment._place_resource_safely(held, wall)
	_check("objet tracté ou tenu vers une bordure : reste hors du terrain",
		_resource_footprint_clear(environment, pulled)
			and _resource_footprint_clear(environment, held),
		"%s / %s" % [str(pulled.position), str(held.position)])
	var profile := _default_state()
	profile.store_level_resources(0, 0, [
		{"kind": "res_C", "x": wall.x, "y": wall.y},
		{"kind": "res_cont", "x": wall.x + 50.0, "y": wall.y},
	])
	var restored := EnvironmentController.new()
	restored.setup(level_manager.load_level(0, 0), level_manager.terrain, profile)
	var restored_kinds := {}
	var restored_ok := restored.resources.size() == 2
	for value in restored.resources:
		var node := value as ResourceNode
		if node == null:
			continue
		restored_kinds[node.kind] = true
		if not _resource_footprint_clear(restored, node):
			restored_ok = false
	restored_ok = restored_ok \
		and restored_kinds.has("res_C") and restored_kinds.has("res_cont")
	_check("sauvegarde : butin dans une bordure replacé dans l'espace libre",
		restored_ok, str(restored.resources.size()))
	var cleaned_value: Variant = profile.saved_level_resources(0, 0)
	var cleaned_ok := cleaned_value is Array and (cleaned_value as Array).size() == 2
	if cleaned_ok:
		for entry_value in (cleaned_value as Array):
			if not (entry_value is Dictionary):
				cleaned_ok = false
				continue
			var entry := entry_value as Dictionary
			var point := Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))
			if not _point_footprint_clear(restored.terrain, point,
					str(entry.get("kind", "res_C"))):
				cleaned_ok = false
	_check("sauvegarde : instantané nettoyé hors bordures", cleaned_ok)
	_end()


func _test_resources() -> void:
	_start("ressources et grappin")
	var controller := _controller(_default_state())
	_check("ressources générées", controller.environment.resources.size() > 0,
		str(controller.environment.resources.size()))
	if controller.environment.resources.is_empty():
		_end()
		return
	var first_position := (controller.environment.resources[0] as ResourceNode).position
	var second := _controller(_default_state())
	_check("positions déterministes", not second.environment.resources.is_empty()
		and (second.environment.resources[0] as ResourceNode).position.is_equal_approx(first_position))
	controller.environment.resources.clear()
	var grabber := _module_of_type(controller, 25)
	_check("grappin présent", grabber != null)
	if grabber == null:
		_end()
		return
	var fuel_before := controller.ship.current_fuel
	var fuel_node := ResourceNode.new()
	fuel_node.setup("res_f", grabber.position + Vector2(30, 0))
	controller.environment.resources.append(fuel_node)
	for _index in range(80):
		controller.step()
	_check("carburant ramassé", controller.environment.fuel_collected == 1,
		"%.2f -> %.2f" % [fuel_before, controller.ship.current_fuel])
	_check("carburant maintenu", controller.ship.current_fuel > fuel_before - 0.5,
		"%.2f -> %.2f" % [fuel_before, controller.ship.current_fuel])
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	for _index in range(10):
		var crystal := ResourceNode.new()
		crystal.setup("res_C", grabber.position + Vector2(24 + _index * 2, 0))
		controller.environment.resources.append(crystal)
	for _index in range(180):
		controller.step()
	_check("capacité du grappin respectée", grabber.current_loading <= grabber.capacity,
		"%d / %d" % [grabber.current_loading, grabber.capacity])
	_check("au moins une ressource stockée", grabber.current_loading > 0,
		str(grabber.current_loading))
	_check("cristaux comptés", controller.environment.crystals_collected >= 0)
	# La pince est un enfant du module : elle doit suivre le vaisseau, sinon
	# le fil s'allonge démesurément et la collecte ne se termine jamais.
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var carried := ResourceNode.new()
	carried.setup("res_C", grabber.position + Vector2(40, 0))
	controller.environment.resources.append(carried)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	for _index in range(6):
		controller.environment.update(controller.ship, controller.state)
	var entries := controller.environment.taker_entries(grabber.id)
	var claw_before := grabber.position
	if not entries.is_empty():
		claw_before = (entries[0] as Dictionary).get("pos", grabber.position)
	var module_before := grabber.position
	controller.ship.position += Vector2(0, -30)
	controller.ship.update_module_positions()
	controller.environment.update(controller.ship, controller.state)
	var claw_after := grabber.position
	if not entries.is_empty():
		claw_after = (entries[0] as Dictionary).get("pos", grabber.position)
	var ship_step := grabber.position - module_before
	_check("grappin solidaire du vaisseau en vol",
		not entries.is_empty()
		and (claw_after - claw_before).distance_to(ship_step) <= 2.0,
		str((claw_after - claw_before) - ship_step))
	# `r` oriente la pince vers sa cible depuis sa position courante.
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var oriented := ResourceNode.new()
	oriented.setup("res_C", grabber.position + Vector2(60, 0))
	controller.environment.resources.append(oriented)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	for _index in range(4):
		controller.environment.update(controller.ship, controller.state)
	entries = controller.environment.taker_entries(grabber.id)
	var art_rotation := controller.ship.rotation + HangarAssets.MODULE_ART_ROTATION
	var claw_world := grabber.position
	if not entries.is_empty():
		claw_world = (entries[0] as Dictionary).get("pos", grabber.position)
	var expected_heading := (oriented.position - claw_world).rotated(
		-art_rotation).angle()
	_check("pince orientée vers sa cible", not entries.is_empty()
		and absf(wrapf(float((entries[0] as Dictionary).get("heading", 0.0))
			- expected_heading, -PI, PI)) < 0.1,
		str((entries[0] as Dictionary).get("heading", 0.0) if not entries.is_empty() else 0.0))
	# Taker.update garde la ressource 15 frames dans la pince fermée avant
	# d'entamer le retour.
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var held := ResourceNode.new()
	held.setup("res_C", grabber.position + Vector2(-30, 0))
	controller.environment.resources.append(held)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	var grabbed := false
	for _index in range(30):
		controller.environment.update(controller.ship, controller.state)
		if str((entries[0] as Dictionary).get("phase", "")) == "retract":
			grabbed = true
			break
	var still := 0
	for _index in range(15):
		var before_hold: Vector2 = (entries[0] as Dictionary).get("pos", grabber.position)
		controller.environment.update(controller.ship, controller.state)
		if (entries[0] as Dictionary).get("pos", grabber.position).distance_to(
				before_hold) < 0.01:
			still += 1
	_check("pince immobile 15 frames", grabbed and still == 15
		and str((entries[0] as Dictionary).get("phase", "")) == "retract", str(still))
	var hold_position: Vector2 = (entries[0] as Dictionary).get("pos", grabber.position)
	controller.environment.update(controller.ship, controller.state)
	_check("pince repart après la pause", str((entries[0] as Dictionary).get(
		"phase", "")) == "retract" and (entries[0] as Dictionary).get("pos",
		grabber.position).distance_to(hold_position) > 0.5)
	# Taker2 (niveaux 2-3) : inertie (soustraction de la vitesse vaisseau)
	# puis collecte, même en vol.
	grabber.level = 2
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var swept := ResourceNode.new()
	swept.setup("res_C", grabber.position + Vector2(30, 0))
	controller.environment.resources.append(swept)
	for value in controller.environment.taker_entries(grabber.id):
		(value as Dictionary)["delay"] = 0
	controller.ship.velocity = Vector2(1, 0)
	var max_speed := 0.0
	for _index in range(8):
		controller.ship.position += Vector2(1, 0)
		controller.ship.update_module_positions()
		controller.environment.update(controller.ship, controller.state)
		max_speed = maxf(max_speed, ((entries[0] as Dictionary).get(
			"speed", Vector2.ZERO) as Vector2).length())
	_check("Taker2 inertiel", max_speed > 0.2, "%.2f" % max_speed)
	for _index in range(160):
		controller.environment.update(controller.ship, controller.state)
		if not controller.environment.resources.has(swept):
			break
	var taker2_ok := not controller.environment.resources.has(swept) \
		and grabber.current_loading > 0
	# TakerMagnet (niveau 4+) : aucune entrée de pince n'est créée et aucune
	# tige n'est dessinée ; l'aimant fixe sur le vaisseau attire quand même.
	grabber.level = 4
	controller.environment.takers.clear()
	controller.environment.resources.clear()
	grabber.current_loading = 0
	grabber.loaded_items.clear()
	var magnet_crystal := ResourceNode.new()
	magnet_crystal.setup("res_C", grabber.position + Vector2(0, -30))
	controller.environment.resources.append(magnet_crystal)
	for _index in range(40):
		controller.environment.update(controller.ship, controller.state)
		if not controller.environment.resources.has(magnet_crystal):
			break
	var probe_crystal := ResourceNode.new()
	probe_crystal.setup("res_C", grabber.position + Vector2(0, -40))
	controller.environment.resources.append(probe_crystal)
	controller.environment.update(controller.ship, controller.state)
	var draw_probe := GrabberDrawProbe.new()
	draw_probe.controller = controller
	draw_probe.call("_draw_grabbers")
	var extension_draws := draw_probe.texture_draws
	draw_probe.free()
	var magnet_ok := not controller.environment.resources.has(magnet_crystal) \
		and grabber.current_loading > 0 \
		and controller.environment.taker_entries(grabber.id).is_empty() \
		and extension_draws == 0
	_check("Taker2 et aimant niveau 4 : collecte sans tige ni copie",
		taker2_ok and magnet_ok, "dessins=%d" % extension_draws)
	# Drones 2-3 : aucun dessin au repos (ni drone, ni flamme) ; la flamme
	# n'apparaît qu'en vol, derrière chaque drone, quand la phase n'est plus
	# idle. Le niveau 3 a deux drones, donc deux flammes.
	var drones_rest_ok := true
	var drones_flight_ok := true
	var drones_detail := ""
	for drone_level in [2, 3]:
		var expected_drones := 2 if drone_level == 3 else 1
		grabber.level = drone_level
		controller.environment.takers.clear()
		controller.environment.resources.clear()
		grabber.current_loading = 0
		grabber.loaded_items.clear()
		controller.environment.update(controller.ship, controller.state)
		var rest_probe := GrabberDrawProbe.new()
		rest_probe.controller = controller
		rest_probe.call("_draw_grabbers")
		var rest_draws := rest_probe.texture_draws
		rest_probe.free()
		var flight_probe := GrabberDrawProbe.new()
		flight_probe.controller = controller
		var drone_entries := controller.environment.taker_entries(grabber.id)
		for value in drone_entries:
			(value as Dictionary)["phase"] = "extend"
		flight_probe.call("_draw_grabbers")
		var flight_flame := HangarAssets.grabber_flame_art()
		var flight_flames := flight_probe.textures.count(flight_flame) \
			if flight_flame != null else 0
		var flight_bodies := flight_probe.textures.count(
			HangarAssets.grabber_drone_art(drone_level))
		var flight_draws := flight_probe.texture_draws
		flight_probe.free()
		drones_rest_ok = drones_rest_ok and rest_draws == 0 \
			and drone_entries.size() == expected_drones
		drones_flight_ok = drones_flight_ok \
			and flight_draws == expected_drones * 2 \
			and flight_flames == expected_drones \
			and flight_bodies == expected_drones
		drones_detail += "N%d repos=%d vol=%d flammes=%d drones=%d " % [
			drone_level, rest_draws, flight_draws, flight_flames, flight_bodies]
	_check("drones 2-3 : aucune flamme au repos, flamme en vol",
		drones_rest_ok and drones_flight_ok, drones_detail.strip_edges())
	_end()


func _test_background_variety() -> void:
	_start("variété des fonds et du terrain")
	_check("huit ambiances de secteur", TILESETS.ZONE_PALETTES.size() == 8,
		str(TILESETS.ZONE_PALETTES.size()))
	var accents: Dictionary = {}
	var terrains: Dictionary = {}
	for palette_value in TILESETS.ZONE_PALETTES:
		var palette := palette_value as Dictionary
		var accent := palette.get("accent", Color.BLACK) as Color
		accents[accent.to_html()] = true
		var terrain_color := palette.get("terrain", Color.BLACK) as Color
		terrains[terrain_color.to_html()] = true
	_check("ambiances de couleurs distinctes",
		accents.size() == 8 and terrains.size() == 8,
		"%d accents" % accents.size())
	_check("ambiance par tranche de 16 niveaux",
		TILESETS.zone_index(0) == 0 and TILESETS.zone_index(15) == 0
		and TILESETS.zone_index(16) == 1 and TILESETS.zone_index(127) == 7
		and (TILESETS.zone_palette(0)["accent"] as Color)
			!= (TILESETS.zone_palette(16)["accent"] as Color))
	var second_ok := true
	for level_value in range(128):
		if HangarAssets.nebula_index(GAME_VIEW.accent_nebula_key(level_value)) \
				== HangarAssets.nebula_index(level_value):
			second_ok = false
	_check("nébuleuse secondaire différente de la principale", second_ok)
	var deterministic := true
	var uniform_ok := true
	for level_value in [0, 15, 16, 47, 48, 95, 112, 127]:
		var expected := TILESETS.zone_palette(level_value)["terrain"] as Color
		var first: Color = GAME_VIEW.terrain_tint(level_value)
		var again: Color = GAME_VIEW.terrain_tint(level_value)
		if first != expected or first != again:
			deterministic = false
		if first.r > 0.999 and first.g > 0.999 and first.b > 0.999:
			uniform_ok = false
	_check("terrain : teinte stable et unie par secteur",
		deterministic and uniform_ok)
	var single_ok := true
	for zone_index in range(TILESETS.ZONE_PALETTES.size()):
		var zone_tint := GAME_VIEW.terrain_tint(zone_index * TILESETS.ZONE_LEVELS)
		for offset in range(TILESETS.ZONE_LEVELS):
			if GAME_VIEW.terrain_tint(
					zone_index * TILESETS.ZONE_LEVELS + offset) != zone_tint:
				single_ok = false
	_check("terrain : une seule couleur pour tout le secteur", single_ok)
	var zone_a: Color = GAME_VIEW.terrain_tint(0)
	var zone_b: Color = GAME_VIEW.terrain_tint(16)
	_check("terrain : couleur différente selon le secteur", zone_a != zone_b)
	var readable_ok := true
	for palette_value in TILESETS.ZONE_PALETTES:
		var tint := (palette_value as Dictionary).get("terrain", Color.BLACK) as Color
		if tint.get_luminance() < 0.35 or tint.get_luminance() > 0.92:
			readable_ok = false
	_check("terrain : teintes lisibles et bornées", readable_ok)
	var pure_tint: Color = GAME_VIEW.terrain_tint(32)
	_check("terrain : couleur pleine sans contour ajouté",
		pure_tint.a == 1.0 and pure_tint != Color.WHITE
		and pure_tint != Color.BLACK)
	var probe_image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	probe_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	probe_image.set_pixel(0, 0, Color(1.0, 0.0, 0.0, 1.0))
	probe_image.set_pixel(1, 0, Color(0.35, 0.08, 0.08, 1.0))
	probe_image.set_pixel(0, 1, Color(0.0, 1.0, 0.0, 0.0))
	var probe_texture := ImageTexture.create_from_image(probe_image)
	var view := GAME_VIEW.new()
	var varied := view._variation_atlas(probe_texture)
	var varied_again := view._variation_atlas(probe_texture)
	var neutral_atlas := false
	var alpha_atlas := false
	if varied != null:
		var result := varied.get_image()
		if result != null and not result.is_empty():
			var bright := result.get_pixel(0, 0)
			var dark := result.get_pixel(1, 0)
			var clear := result.get_pixel(0, 1)
			neutral_atlas = is_equal_approx(bright.r, bright.g) \
				and is_equal_approx(bright.g, bright.b) \
				and bright.r > dark.r and bright.r > 0.6 and dark.r > 0.05
			alpha_atlas = clear.a < 0.01 and bright.a > 0.99 \
				and is_equal_approx(clear.r, clear.g) \
				and is_equal_approx(clear.g, clear.b)
	_check("atlas de variation : luminance neutre", neutral_atlas)
	_check("atlas de variation : alpha gardé et cache",
		alpha_atlas and varied != null and varied == varied_again)
	view.free()
	var pulse_values: Dictionary = {}
	var pulse_ok := true
	for frame_value in range(0, 240, 15):
		var pulse_value := GAME_VIEW.sparkle_alpha(frame_value, 0.7, 0.09)
		if pulse_value < 0.0 or pulse_value > 1.0:
			pulse_ok = false
		pulse_values[snappedf(pulse_value, 0.001)] = true
	_check("animations : pulsation bornée et variée",
		pulse_ok and pulse_values.size() >= 6
		and GAME_VIEW.sparkle_alpha(42, 0.7, 0.09)
			== GAME_VIEW.sparkle_alpha(42, 0.7, 0.09),
		"%d valeurs" % pulse_values.size())
	_check("animations : alerte coque et carburant",
		GAME_VIEW.danger_strength(1.0, 1.0) == 0.0
		and GAME_VIEW.danger_strength(0.5, 1.0) > 0.0
		and GAME_VIEW.danger_strength(1.0, 0.1) > 0.0
		and GAME_VIEW.danger_strength(0.0, 1.0) == 1.0
		and GAME_VIEW.danger_strength(1.0, 0.0)
			< GAME_VIEW.danger_strength(0.0, 1.0))
	_end()


func _test_level_environments() -> void:
	## Environnements de niveau : attribution distincte, télégraphes lisibles,
	## effets de jeu réels et budget visuel mobile borné.
	_start("environnements de niveau")
	var levels := LevelManager.new()
	_check("environnements : 128 niveaux chargés",
		levels.load_data() and int(levels.data.get("count", 0)) == 128,
		levels.error)
	var tutorial_clear := true
	for level_x in range(LevelEnvironment.TUTORIAL_LEVELS):
		if LevelEnvironment.kind_for_level(level_x) != LevelEnvironment.Kind.NONE:
			tutorial_clear = false
	_check("environnements : niveaux 0 à 2 neutres", tutorial_clear)
	var kind_counts := {"asteroids": 0, "turbulence": 0, "gravity": 0}
	var triples_distinct := true
	for level_x in range(LevelEnvironment.TUTORIAL_LEVELS, 128):
		var kind := LevelEnvironment.kind_for_level(level_x)
		var kind_name := LevelEnvironment.kind_name_for(kind)
		kind_counts[kind_name] = int(kind_counts.get(kind_name, 0)) + 1
		if level_x >= LevelEnvironment.TUTORIAL_LEVELS + 2:
			var first := LevelEnvironment.kind_for_level(level_x - 2)
			var second := LevelEnvironment.kind_for_level(level_x - 1)
			if first == second or second == kind or first == kind:
				triples_distinct = false
	_check("environnements : trois types répartis sur 125 niveaux",
		int(kind_counts["asteroids"]) >= 30 and int(kind_counts["turbulence"]) >= 30
		and int(kind_counts["gravity"]) >= 30
		and int(kind_counts["asteroids"]) + int(kind_counts["turbulence"])
			+ int(kind_counts["gravity"]) == 125,
		str(kind_counts))
	_check("environnements : trois niveaux consécutifs distincts",
		triples_distinct)
	var det_a := LevelEnvironment.new()
	det_a.setup(levels.load_level(42))
	var det_b := LevelEnvironment.new()
	det_b.setup(levels.load_level(42))
	_check("environnements : attribution déterministe",
		det_a.kind == det_b.kind
		and det_a.kind == LevelEnvironment.kind_for_level(42)
		and LevelEnvironment.kind_for_level(3) == LevelEnvironment.Kind.ASTEROIDS
		and LevelEnvironment.kind_for_level(4) == LevelEnvironment.Kind.TURBULENCE
		and LevelEnvironment.kind_for_level(5) == LevelEnvironment.Kind.GRAVITY
		and LevelEnvironment.kind_for_level(6) == LevelEnvironment.Kind.ASTEROIDS)

	# Isolation : Faille et tests de boss gardent l'environnement neutre.
	var farm_controller := GameController.new()
	_controllers.append(farm_controller)
	_check("environnements : Faille chargée",
		farm_controller.setup_farm(_default_state(), 999))
	_check("environnements : Faille neutre",
		farm_controller.level_environment.kind == LevelEnvironment.Kind.NONE
		and farm_controller.level_environment.kind_name == "none")
	var disabled_controller := GameController.new()
	disabled_controller.environments_enabled = false
	_controllers.append(disabled_controller)
	_check("environnements : désactivation pour les tests de boss",
		disabled_controller.setup(_default_state(), 5)
		and disabled_controller.level_environment.kind == LevelEnvironment.Kind.NONE)
	var far_environment := LevelEnvironment.new()
	far_environment.setup(levels.load_level(127))
	var near_environment := LevelEnvironment.new()
	near_environment.setup(levels.load_level(3))
	_check("environnements : intensité bornée et croissante",
		near_environment.intensity >= LevelEnvironment.INTENSITY_MIN
		and near_environment.intensity <= LevelEnvironment.INTENSITY_MAX
		and far_environment.intensity > near_environment.intensity
		and far_environment.intensity <= LevelEnvironment.INTENSITY_MAX,
		"%.2f -> %.2f" % [near_environment.intensity,
			far_environment.intensity])

	# Astéroïdes : annonce, entrée, plafond, impact, tir et tir ennemi.
	var rock_controller := _controller(_default_state(), 3)
	var rocks := rock_controller.level_environment
	var env_camera := Vector2(40.0, 400.0)
	_check("astéroïdes : niveau 3 configuré",
		rocks.kind == LevelEnvironment.Kind.ASTEROIDS
		and rocks.kind_name == "asteroids"
		and rocks.asteroid_phase == "wait")
	var telegraph_steps := 0
	var rock_callback := Callable(rock_controller, "damage_ship_module")
	while rocks.asteroid_phase == "wait" and telegraph_steps < 1000:
		rocks.update(rock_controller.ship, env_camera, rock_callback)
		telegraph_steps += 1
	var telegraph_lane := float(rocks.asteroid_telegraph.get("lane_y", 0.0))
	var telegraph_direction := float(rocks.asteroid_telegraph.get("direction", 0.0))
	var expected_wave := int(rocks.asteroid_telegraph.get("count", 0))
	_check("astéroïdes : vague annoncée avant l'entrée",
		rocks.asteroid_phase == "telegraph"
		and telegraph_steps == LevelEnvironment.ASTEROID_FIRST_DELAY
		and expected_wave >= 1
		and telegraph_lane > env_camera.y and telegraph_lane < env_camera.y + 480.0,
		"%d pas, couloir %.0f" % [telegraph_steps, telegraph_lane])
	var entry_steps := 0
	while rocks.asteroids.is_empty() and entry_steps < 300:
		rocks.update(rock_controller.ship, env_camera, rock_callback)
		entry_steps += 1
	var entry_ok := rocks.asteroids.size() == expected_wave and not rocks.asteroids.is_empty()
	for value in rocks.asteroids:
		var rock := value as Dictionary
		if absf((rock["position"] as Vector2).y - telegraph_lane) > 60.0:
			entry_ok = false
		if signf((rock["velocity"] as Vector2).x) != signf(telegraph_direction):
			entry_ok = false
	_check("astéroïdes : entrée par le bord annoncé",
		entry_ok and entry_steps == LevelEnvironment.ASTEROID_TELEGRAPH,
		"%d pas, %d rochers" % [entry_steps, rocks.asteroids.size()])
	_check("astéroïdes : télégraphe retiré après l'entrée",
		rocks.asteroid_telegraph.is_empty()
		and rocks.asteroid_phase == "wait"
		and rocks.asteroid_wave == 1)
	var snapshot := rock_controller.snapshot()
	var snapshot_env: Dictionary = snapshot.get("levelEnvironment", {}) as Dictionary
	_check("environnements : résumé sérialisable",
		str(snapshot_env.get("kind", "")) == "asteroids"
		and int(snapshot_env.get("asteroidSpawned", 0)) == expected_wave)
	var margin_env := LevelEnvironment.new()
	margin_env.setup(levels.load_level(3))
	margin_env.view_margin = 123.0
	margin_env._begin_asteroid_telegraph(env_camera)
	margin_env._spawn_asteroid_wave(env_camera)
	var margin_ok := not margin_env.asteroids.is_empty()
	for value in margin_env.asteroids:
		var margin_rock := value as Dictionary
		var screen_x := (margin_rock["position"] as Vector2).x - env_camera.x
		var margin_radius := float(margin_rock["radius"])
		if signf((margin_rock["velocity"] as Vector2).x) > 0.0:
			margin_ok = margin_ok and screen_x <= -123.0 - margin_radius \
				- LevelEnvironment.ASTEROID_EDGE_MARGIN + 0.01
		else:
			margin_ok = margin_ok and screen_x >= 820.0 + 123.0 + margin_radius \
				+ LevelEnvironment.ASTEROID_EDGE_MARGIN - 0.01
	_check("astéroïdes : départ hors du cadre visible 20:9", margin_ok)
	var cap_env := LevelEnvironment.new()
	cap_env.setup(levels.load_level(3))
	for _index in range(12):
		cap_env._begin_asteroid_telegraph(env_camera)
		cap_env._spawn_asteroid_wave(env_camera)
	_check("astéroïdes : plafond mobile de 8 rochers",
		cap_env.asteroids.size() == LevelEnvironment.MAX_ASTEROIDS
		and LevelEnvironment.MAX_ASTEROIDS <= 8,
		str(cap_env.asteroids.size()))
	var impact_env := LevelEnvironment.new()
	impact_env.setup(levels.load_level(3))
	impact_env._begin_asteroid_telegraph(env_camera)
	impact_env._spawn_asteroid_wave(env_camera)
	impact_env.asteroids.resize(1)
	var impact_ship := _controller(_default_state(), 0).ship
	var impact_module: GameShipModule = null
	for value in impact_ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive:
			impact_module = module
			break
	var impact_ok := false
	var module_hp_before := 0
	if impact_module != null:
		module_hp_before = impact_module.hp
		var impact_rock := impact_env.asteroids[0] as Dictionary
		impact_rock["position"] = impact_module.position
		impact_rock["velocity"] = Vector2.ZERO
		impact_env.update(impact_ship, env_camera,
			Callable(_controllers[_controllers.size() - 1], "damage_ship_module"))
		impact_ok = impact_module.hp < module_hp_before \
			and impact_env.asteroid_hits == 1 \
			and impact_env.asteroids.is_empty() \
			and impact_env.events.size() == 1
	_check("astéroïdes : impact retire des PV au module", impact_ok,
		"%d -> %d" % [module_hp_before,
			impact_module.hp if impact_module != null else 0])
	var shot_env := LevelEnvironment.new()
	shot_env.setup(levels.load_level(3))
	shot_env._begin_asteroid_telegraph(env_camera)
	shot_env._spawn_asteroid_wave(env_camera)
	shot_env.asteroids.resize(1)
	var shot_rock := shot_env.asteroids[0] as Dictionary
	shot_rock["hp"] = 1
	var shot_position := shot_rock["position"] as Vector2
	var shot_system := ProjectileSystem.new()
	var shot_bullet := shot_system.spawn_test_bullet(shot_position - Vector2(10, 0),
		0.0, 4, 0, null)
	shot_bullet.previous_position = shot_position - Vector2(8, 0)
	shot_bullet.position = shot_position
	var shot_effects: Array = []
	shot_env.resolve_projectile_hits(shot_system, shot_effects)
	_check("astéroïdes : un tir allié détruit le rocher",
		shot_env.asteroid_shots == 1 and shot_env.asteroid_destroyed == 1
		and shot_env.asteroids.is_empty() and shot_bullet.finished
		and shot_effects.size() == 1)
	var shot_env_enemy := LevelEnvironment.new()
	shot_env_enemy.setup(levels.load_level(3))
	shot_env_enemy._begin_asteroid_telegraph(env_camera)
	shot_env_enemy._spawn_asteroid_wave(env_camera)
	shot_env_enemy.asteroids.resize(1)
	var enemy_rock := shot_env_enemy.asteroids[0] as Dictionary
	var enemy_rock_position := enemy_rock["position"] as Vector2
	var enemy_system := ProjectileSystem.new()
	var enemy_bullet := enemy_system.spawn_enemy_projectile(enemy_rock_position,
		0.0, 1, 0, null)
	enemy_bullet.previous_position = enemy_rock_position - Vector2(6, 0)
	enemy_bullet.position = enemy_rock_position
	shot_env_enemy.resolve_projectile_hits(enemy_system, [])
	_check("astéroïdes : les tirs ennemis traversent",
		shot_env_enemy.asteroids.size() == 1 and not enemy_bullet.finished
		and shot_env_enemy.asteroid_destroyed == 0)

	# Turbulence : calme, annonce sans poussée, rafale le long du vent.
	var wind_controller := _controller(_default_state(), 4)
	var wind := wind_controller.level_environment
	_check("turbulence : niveau 4 configuré",
		wind.kind == LevelEnvironment.Kind.TURBULENCE
		and wind.kind_name == "turbulence"
		and wind.turbulence_phase == "calm")
	var wind_ship := wind_controller.ship
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	_check("turbulence : calme sans force",
		wind_ship.velocity == Vector2.ZERO and not wind.turbulence_forced)
	var wind_steps := 0
	var wind_callback := Callable(wind_controller, "damage_ship_module")
	while wind.turbulence_phase == "calm" and wind_steps < 600:
		wind.update(wind_ship, env_camera, wind_callback)
		wind_steps += 1
	var warned_direction := wind.turbulence_direction
	_check("turbulence : rafale annoncée avant de pousser",
		wind.turbulence_phase == "warning"
		and wind_steps == LevelEnvironment.TURBULENCE_FIRST_CALM
		and warned_direction.length() > 0.99)
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	_check("turbulence : annonce sans poussée",
		wind_ship.velocity == Vector2.ZERO and not wind.turbulence_forced)
	var warning_steps := 0
	while wind.turbulence_phase == "warning" and warning_steps < 300:
		wind.update(wind_ship, env_camera, wind_callback)
		warning_steps += 1
	_check("turbulence : rafale trois secondes après l'annonce",
		wind.turbulence_phase == "gust"
		and warning_steps == LevelEnvironment.TURBULENCE_TELEGRAPH
		and wind.turbulence_direction.is_equal_approx(warned_direction)
		and wind.turbulence_cycles == 1)
	wind_ship.velocity = Vector2.ZERO
	wind.apply_forces(wind_ship)
	var expected_push := warned_direction * (LevelEnvironment.TURBULENCE_FORCE
		* wind.intensity)
	_check("turbulence : poussée lisible le long du vent",
		wind.turbulence_forced and wind_ship.velocity.is_equal_approx(expected_push),
		str(wind_ship.velocity))
	var gust_steps := 0
	while wind.turbulence_phase == "gust" and gust_steps < 300:
		wind.update(wind_ship, env_camera, wind_callback)
		gust_steps += 1
	_check("turbulence : retour au calme",
		wind.turbulence_phase == "calm"
		and gust_steps == LevelEnvironment.TURBULENCE_GUST
		and wind.turbulence_cycles == 1)
	var wind_step_controller := _controller(_default_state(), 4)
	wind_step_controller.set_input({})
	_check("turbulence : compteur initial à zéro",
		wind_step_controller.level_environment.frames == 0)
	wind_step_controller.step()
	_check("turbulence : le pas de jeu avance l'environnement",
		wind_step_controller.level_environment.frames == 1)

	# Gravité : deux puits alignés, attraction dans le rayon, nulle dehors.
	var grav_controller := _controller(_default_state(), 5)
	var grav := grav_controller.level_environment
	_check("gravité : niveau 5 configuré",
		grav.kind == LevelEnvironment.Kind.GRAVITY
		and grav.kind_name == "gravity")
	var wells_ok := grav.gravity_wells.size() == LevelEnvironment.GRAVITY_WELL_COUNT
	for value in grav.gravity_wells:
		var well := value as Dictionary
		var well_position := well["position"] as Vector2
		if absf(well_position.x - grav.world_center_x) > 0.1:
			wells_ok = false
		if float(well["radius"]) != LevelEnvironment.GRAVITY_RADIUS:
			wells_ok = false
		if well_position.y <= 0.0 or well_position.y >= grav.world_size.y:
			wells_ok = false
	_check("gravité : deux puits alignés dans le couloir central", wells_ok)
	var first_well := grav.gravity_wells[0] as Dictionary
	var well_center := first_well["position"] as Vector2
	var grav_ship := grav_controller.ship
	grav_ship.position = well_center + Vector2(LevelEnvironment.GRAVITY_RADIUS * 0.5, 0.0)
	grav_ship.update_module_positions()
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	var expected_pull := (well_center - grav_ship.position).normalized() \
		* (LevelEnvironment.GRAVITY_FORCE * grav.intensity)
	_check("gravité : attraction constante vers le puits",
		grav.gravity_in_field and grav.gravity_field_index == 0
		and grav_ship.velocity.is_equal_approx(expected_pull),
		str(grav_ship.velocity))
	grav_ship.position = well_center \
		+ Vector2(LevelEnvironment.GRAVITY_RADIUS + 30.0, 0.0)
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	_check("gravité : nulle hors du rayon",
		not grav.gravity_in_field and grav_ship.velocity == Vector2.ZERO)
	grav_ship.position = well_center
	grav_ship.velocity = Vector2.ZERO
	grav.apply_forces(grav_ship)
	_check("gravité : centre du puits actif sans force nulle",
		grav.gravity_in_field and grav.gravity_field_index == 0
		and grav_ship.velocity == Vector2.ZERO)
	grav_ship.position = well_center + Vector2(LevelEnvironment.GRAVITY_RADIUS * 0.5, 0.0)
	grav_ship.update_module_positions()
	grav_ship.velocity = Vector2.ZERO
	grav_controller.set_input({})
	var toward_well := (well_center - grav_ship.position).normalized()
	grav_controller.step()
	_check("gravité : le pas de jeu attire le vaisseau",
		grav_controller.ship.velocity.dot(toward_well) > 0.0)

	# Budget visuel mobile, HUD et libellés EN/FR/RU.
	_check("environnements : repères visibles dans tous les profils",
		GAME_VIEW.environment_cue_visible("low")
		and GAME_VIEW.environment_cue_visible("medium")
		and GAME_VIEW.environment_cue_visible("high"))
	_check("environnements : traînées de rafale bornées",
		GAME_VIEW.environment_streak_count("low")
			<= GAME_VIEW.environment_streak_count("medium")
		and GAME_VIEW.environment_streak_count("medium")
			<= GAME_VIEW.environment_streak_count("high")
		and GAME_VIEW.environment_streak_count("low") >= 4
		and GAME_VIEW.environment_streak_count("low")
			< GAME_VIEW.environment_streak_count("high")
		and GAME_VIEW.environment_streak_count("high") <= 12)
	var hud_env := LevelEnvironment.new()
	hud_env.setup(levels.load_level(4))
	var hud_keys_ok := hud_env.hud_visible() \
		and hud_env.name_key() == "UI_ENV_TURBULENCE" \
		and hud_env.intro_key() == "UI_ENV_INTRO_TURBULENCE" \
		and hud_env.intro_visible() \
		and hud_env.hud_status_key() == "UI_ENV_STATUS_CLEAR" \
		and not hud_env.hud_alert()
	hud_env.turbulence_phase = "warning"
	hud_keys_ok = hud_keys_ok and hud_env.hud_alert() \
		and hud_env.hud_status_key() == "UI_ENV_STATUS_GUST_INCOMING"
	hud_env.turbulence_phase = "gust"
	hud_keys_ok = hud_keys_ok and hud_env.hud_status_key() == "UI_ENV_STATUS_GUST_ACTIVE"
	hud_env.frames = LevelEnvironment.INTRO_FRAMES
	hud_keys_ok = hud_keys_ok and not hud_env.intro_visible()
	var hud_rocks := LevelEnvironment.new()
	hud_rocks.setup(levels.load_level(3))
	hud_rocks.asteroid_phase = "wait"
	hud_rocks.asteroids.append({"position": Vector2.ZERO})
	hud_keys_ok = hud_keys_ok and hud_rocks.hud_alert() \
		and hud_rocks.hud_status_key() == "UI_ENV_STATUS_ASTEROIDS_ACTIVE"
	_check("environnements : états du bandeau HUD", hud_keys_ok)
	var localized_keys := [
		"UI_ENV_ASTEROIDS", "UI_ENV_TURBULENCE", "UI_ENV_GRAVITY",
		"UI_ENV_STATUS_CLEAR", "UI_ENV_STATUS_ASTEROIDS_INCOMING",
		"UI_ENV_STATUS_ASTEROIDS_ACTIVE",
		"UI_ENV_STATUS_GUST_INCOMING", "UI_ENV_STATUS_GUST_ACTIVE",
		"UI_ENV_STATUS_PULL", "UI_ENV_INTRO_ASTEROIDS",
		"UI_ENV_INTRO_TURBULENCE", "UI_ENV_INTRO_GRAVITY",
	]
	var font := HangarAssets.font()
	var labels_complete := true
	var labels_bounded := true
	for language in ["default", "fr", "ru"]:
		for key_value in localized_keys:
			var key := str(key_value)
			var text := DataStore.get_text(key, language)
			if text.is_empty():
				labels_complete = false
			var max_width := GAME_HUD_GEOMETRY.ENV_BADGE_TEXT_WIDTH
			var font_size: int = GAME_HUD_GEOMETRY.ENV_BADGE_STATUS_SIZE
			if key in ["UI_ENV_ASTEROIDS", "UI_ENV_TURBULENCE", "UI_ENV_GRAVITY"]:
				font_size = GAME_HUD_GEOMETRY.ENV_BADGE_NAME_SIZE
			elif key.begins_with("UI_ENV_INTRO_"):
				max_width = GAME_HUD_GEOMETRY.ENV_INTRO_WIDTH
				font_size = GAME_HUD_GEOMETRY.ENV_INTRO_MIN_SIZE
			if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
					font_size).x > max_width + 0.01:
				labels_bounded = false
	_check("environnements : libellés EN/FR/RU complets", labels_complete)
	_check("environnements : libellés bornés dans le HUD (3 langues)",
		labels_bounded)
	_end()


func _test_assets() -> void:
	_start("nebuleuses de fond")
	_check("dix nebuleuses fournies", HangarAssets.NEBULA_PATHS.size() == 10,
		str(HangarAssets.NEBULA_PATHS.size()))
	var unique_paths: Dictionary = {}
	var paths_unique := true
	for neb_path in HangarAssets.NEBULA_PATHS:
		if unique_paths.has(neb_path):
			paths_unique = false
		unique_paths[neb_path] = true
	_check("chaque nebula a son propre fichier", paths_unique)
	var stable := true
	var covered: Dictionary = {}
	for level_value in range(128):
		var index_value := HangarAssets.nebula_index(level_value)
		if index_value < 0 or index_value >= HangarAssets.NEBULA_PATHS.size():
			stable = false
			continue
		covered[index_value] = true
		# Le même niveau doit toujours désigner la même nébuleuse.
		if HangarAssets.nebula_index(level_value) != level_value % HangarAssets.NEBULA_PATHS.size():
			stable = false
	_check("une nebula par niveau sur toute la campagne", stable,
		"%d des dix images utilisées sur 128 niveaux" % covered.size())
	_check("tuile seamless carree", HangarAssets.NEBULA_TILE_SIZE == 512.0,
		str(HangarAssets.NEBULA_TILE_SIZE))
	_end()

	_start("ressources graphiques de partie")
	var required := [26, 32, 50, 82, 84, 100, 117, 118]
	for texture_id in required:
		var texture := HangarAssets.texture(int(texture_id))
		_check("texture %d" % texture_id, texture != null)
	# Les quatre éléments du HUD passent par leurs vraies fonctions de dessin
	# (contrôleur réel), enregistrées sans rendu : rectangles et polygones à
	# coins vifs, aucune texture de HUD, aucun cercle ni arc.
	var hud_controller := _controller(ShipState.create_demo(catalog))
	var crystal_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_crystals(crystal_recorder, hud_controller)
	var crystal_rect := HUD_GEOMETRY.CRYSTAL_PANEL_RECT
	_check("compteur de cristaux à coins vifs",
		crystal_recorder.textures == 0 and crystal_recorder.circles == 0
		and crystal_recorder.arcs == 0 and crystal_recorder.polygons.size() >= 4
		and crystal_recorder.rects.size() >= 5
		and (crystal_recorder.rects[0]["rect"] as Rect2) == crystal_rect,
		"rects %d / polygones %d / textures %d" % [crystal_recorder.rects.size(),
			crystal_recorder.polygons.size(), crystal_recorder.textures])
	var crystal_expected := str(hud_controller.crystals_display())
	_check("compteur de cristaux : texte inchangé",
		crystal_recorder.strings.size() == 1
		and str(crystal_recorder.strings[0]["text"]) == crystal_expected
		and (crystal_recorder.strings[0]["position"] as Vector2).is_equal_approx(
			HUD_GEOMETRY.CRYSTAL_TEXT_POSITION)
		and is_equal_approx(float(crystal_recorder.strings[0]["width"]),
			HUD_GEOMETRY.CRYSTAL_TEXT_WIDTH)
		and int(crystal_recorder.strings[0]["alignment"]) == HORIZONTAL_ALIGNMENT_RIGHT
		and int(crystal_recorder.strings[0]["font_size"]) == HUD_GEOMETRY.CRYSTAL_TEXT_SIZE
		and (crystal_recorder.strings[0]["color"] as Color) == HUD_GEOMETRY.CRYSTAL_TEXT_COLOR,
		str(crystal_recorder.strings))
	_check("compteur de cristaux dans le coin droit",
		crystal_rect.position.x > 600.0 and crystal_rect.end.x <= App.STAGE_SIZE.x
		and crystal_rect.position.y >= 0.0 and crystal_rect.end.y <= 48.0
		and crystal_rect.has_point(HUD_GEOMETRY.CRYSTAL_ICON_POSITION)
		and crystal_rect.has_point(HUD_GEOMETRY.CRYSTAL_TEXT_POSITION),
		"%s" % crystal_rect)
	# La jauge de carburant passe aussi par `_draw_fuel` (ratio du vaisseau).
	var fuel_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_fuel(fuel_recorder, hud_controller, 0.0)
	_check("jauge de carburant à coins vifs",
		fuel_recorder.textures == 0 and fuel_recorder.circles == 0
		and fuel_recorder.arcs == 0 and fuel_recorder.rects.size() >= 12
		and fuel_recorder.polygons.is_empty(),
		"rects %d / textures %d" % [fuel_recorder.rects.size(), fuel_recorder.textures])
	var fuel_letters := ""
	for entry in fuel_recorder.strings:
		fuel_letters += str(entry["text"])
	_check("jauge de carburant : repères F et E en campagne",
		fuel_recorder.strings.size() == 2 and fuel_letters == "FE"
		and GAME_HUD_SKIN.shows_fuel_gauge(hud_controller),
		fuel_letters)
	var fuel_rect := HUD_GEOMETRY.fuel_reserve_rect()
	var fuel_visible := HUD_GEOMETRY.fuel_reserve_visible_rect()
	var fuel_window := HUD_GEOMETRY.fuel_reserve_window()
	var fuel_half := HUD_GEOMETRY.fuel_reserve_fill_rect(0.5)
	var fuel_full := HUD_GEOMETRY.fuel_reserve_fill_rect(1.0)
	var fuel_window_inset := HUD_GEOMETRY.fuel_reserve_inner_window()
	_check("jauge de carburant à droite, grande et dans l'écran",
		fuel_rect.position.x > 600.0 and fuel_rect.end.x <= App.STAGE_SIZE.x
		and fuel_rect.position.y >= 0.0 and fuel_rect.end.y <= App.STAGE_SIZE.y
		and fuel_visible.size.x >= 120.0 and fuel_visible.size.y >= 200.0
		and fuel_rect.encloses(fuel_visible),
		"image %s / visible %s" % [fuel_rect, fuel_visible])
	_check("fenêtre de carburant dans le cadre visible",
		fuel_visible.encloses(fuel_window),
		"%s / %s" % [fuel_window, fuel_visible])
	_check("remplissage global à mi-jauge",
		is_equal_approx(fuel_half.size.y, fuel_window_inset.size.y * 0.5)
		and is_equal_approx(fuel_half.end.y, fuel_window_inset.end.y)
		and is_equal_approx(fuel_full.size.y, fuel_window_inset.size.y),
		str(fuel_half))
	var fuel_low_color := GAME_HUD_SKIN.fuel_reserve_fill_color(0.1, 0.0)
	var fuel_normal_color := GAME_HUD_SKIN.fuel_reserve_fill_color(0.5, 0.0)
	_check("carburant bas rouge, carburant normal ambre",
		fuel_low_color.r > 0.9 and fuel_low_color.g < 0.4
		and fuel_normal_color == HUD_GEOMETRY.FUEL_RESERVE_FILL_COLOR,
		"%s / %s" % [fuel_low_color, fuel_normal_color])
	# Bouton rouge d'extraction : icône de sortie vectorielle, sans cercle.
	var back_rect := HUD_GEOMETRY.back_rect()
	var back_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(back_recorder, Vector2(8, 8), false)
	var hover_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(hover_recorder, back_rect.get_center(), false)
	var press_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(press_recorder, back_rect.get_center(), true)
	var press_rect := GAME_HUD_SKIN.back_button_rect(back_rect, true)
	var back_icon := GAME_HUD_SKIN.back_icon_rect(back_rect)
	_check("bouton retour à coins vifs",
		back_recorder.textures == 0 and back_recorder.circles == 0
		and back_recorder.arcs == 0 and back_recorder.rects.size() >= 6
		and back_recorder.polygons.size() >= 1 and back_recorder.strings.is_empty()
		and hover_recorder.textures == 0 and hover_recorder.circles == 0
		and hover_recorder.rects.size() > back_recorder.rects.size()
		and press_recorder.textures == 0 and press_recorder.circles == 0
		and press_recorder.polygons.size() >= 1
		and back_rect.encloses(back_icon)
		and back_icon.get_center().is_equal_approx(back_rect.get_center())
		and back_rect.encloses(press_rect) and press_rect.encloses(back_icon)
		and press_rect.size.x < back_rect.size.x and press_rect.size.y < back_rect.size.y
		and press_rect.get_center().is_equal_approx(back_rect.get_center()),
		"rects %d / appui %s / icône %s" % [back_recorder.rects.size(),
			press_rect, back_icon])
	# Panneau de fin sans récompense : cadre, titre, stats et bouton OK réels.
	var win_controller := _controller(ShipState.create_demo(catalog))
	win_controller.state.level_number = 3
	win_controller.state.time_frames = 7540
	win_controller.state.reward_crystals = 25
	if not win_controller.state.win():
		win_controller.state.phase = GameState.Phase.WON
	if win_controller.ship.source_state != null:
		win_controller.ship.source_state.pending_reward = {"grabber": 2}
	var panel_geom = WIN_PANEL.defaults()
	var panel_frame: Rect2 = GAME_HUD_SKIN.end_panel_frame_rect(panel_geom)
	var end_ok_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(end_ok_recorder, end_ok_recorder, win_controller,
		Vector2(8, 8), 0.0, [], "", null)
	var panel_border_ok := false
	for entry in end_ok_recorder.rects:
		if (entry["rect"] as Rect2) == panel_frame and not bool(entry["filled"]):
			panel_border_ok = true
	var cards_inside_frame: bool = panel_geom.slots.size() >= 2 \
		and panel_frame.encloses(panel_geom.slots[0]["button"] as Rect2) \
		and panel_frame.encloses(panel_geom.slots[1]["button"] as Rect2) \
		and panel_frame.encloses(panel_geom.ok) \
		and panel_frame == panel_geom.panel
	_check("bouton OK et panneau de fin à coins vifs",
		end_ok_recorder.textures == 0 and end_ok_recorder.circles == 0
		and end_ok_recorder.arcs == 0 and end_ok_recorder.polygons.size() >= 1
		and end_ok_recorder.strings.size() >= 5
		and end_ok_recorder.rects.size() >= 12
		and panel_border_ok and cards_inside_frame
		and HUD_GEOMETRY.WIN_END_FOOTER_HEIGHT <= panel_frame.size.y,
		"rects %d / polygones %d / cadre %s" % [end_ok_recorder.rects.size(),
			end_ok_recorder.polygons.size(), panel_frame])
	# Deux cartes d'amélioration : coches et icônes restent vectorielles, les
	# seules textures sont les aperçus de modules, dessinés sous transformation.
	var end_rewards_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(end_rewards_recorder, end_rewards_recorder,
		win_controller, Vector2(8, 8), 0.0,
		[{"type": 10, "level": 2}, {"type": 30, "level": 1}], "", null,
		Vector2.ZERO, 0)
	_check("panneau de fin à deux récompenses à coins vifs",
		end_rewards_recorder.ui_textures == 0
		and end_rewards_recorder.circles == 0 and end_rewards_recorder.arcs == 0
		and end_rewards_recorder.polygons.size() >= 2
		and end_rewards_recorder.strings.size() >= 8
		and end_rewards_recorder.textures > 0,
		"rects %d / polygones %d / textures UI %d / modules %d" % [
			end_rewards_recorder.rects.size(), end_rewards_recorder.polygons.size(),
			end_rewards_recorder.ui_textures, end_rewards_recorder.textures])
	var layers := HangarAssets.module_layers(_catalog_state().get_ship_modules()[0], _catalog_state().get_ship_modules()[0].level)
	_check("couches de module", not layers.is_empty())
	# `base.png` est la base personnalisée du dépôt ; elle doit remplacer le
	# sprite FFDec 52 x 50 sans changer la géométrie des modules.
	var base_texture := HangarAssets.texture(44)
	var base_image := base_texture.get_image() if base_texture != null else null
	var base_size := base_texture.get_size() if base_texture != null else Vector2.ZERO
	var original_base := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_439_Module_base/1.png"))
	_check("base de module personnalisée", base_image != null
		and base_size.x > 52.0 and base_size.y > 50.0 and original_base != null
		and base_image.get_data() != original_base.get_data())
	_check("base dessinée à l'échelle du module",
		(base_size * HangarAssets.base_draw_scale()).is_equal_approx(Vector2(52, 50)),
		"%s × %s" % [base_size, HangarAssets.base_draw_scale()])
	# Le réservoir fourni garde son PNG source 1024 et une échelle de dessin ;
	# le SHIELD fourni est un PNG 1024 réduit à 50 px visibles ; le
	# PROTOSHIELD niveau 10 est généré et découpé à 52 x 50. Tous restent
	# cadrés sur la base, sans décalage.
	for kind in [VFX.SMALL_HIT, VFX.BIG_HIT,
			VFX.EXPLOSION_1, VFX.EXPLOSION_2]:
		var sheet := VFX.sheet(kind)
		var cell := VFX.cell_size(kind)
		_check("feuille VFX %s" % kind, sheet != null)
		_check("feuille VFX %s résidente" % kind,
			sheet != null and sheet == VFX.sheet(kind))
		if sheet != null:
			var rows := ceili(float(VFX.frame_count(kind))
				/ float(VFX.COLUMNS))
			_check("taille de la feuille VFX %s" % kind,
				sheet.get_size().is_equal_approx(
					Vector2(VFX.COLUMNS * cell.x, rows * cell.y)),
				"%s" % sheet.get_size())
			# Une cellule utile doit contenir des pixels opaques : une feuille
			# blanche ou vide ferait passer les contrôles de taille seuls.
			var image := sheet.get_image()
			var cell_image := image.get_region(
				Rect2i(VFX.frame_region(kind, 8)))
			_check("cellule VFX %s dessinée" % kind,
				cell_image.get_used_rect().size.x > 0
				and cell_image.get_used_rect().size.y > 0)
	for type_id in [5, 20, 40]:
		var high_module := catalog.make_module(type_id, 10)
		var high_layers := HangarAssets.module_layers(high_module, high_module.level)
		var content: Texture2D = null
		var content_offset := Vector2.ZERO
		var content_scale := Vector2.ONE
		var base: Texture2D = null
		var base_scale := Vector2.ONE
		if not high_layers.is_empty():
			base = (high_layers[0] as Dictionary).get("texture", null)
			base_scale = (high_layers[0] as Dictionary).get("scale", Vector2.ONE)
		if type_id == 5 and high_layers.size() > 3:
			# base, fond, liquide, art du réservoir, PV : l'art est la 4e couche.
			var fuel_layer := high_layers[3] as Dictionary
			content = fuel_layer.get("texture", null)
			content_offset = fuel_layer.get("offset", Vector2.ZERO)
			content_scale = fuel_layer.get("scale", Vector2.ONE)
		elif high_layers.size() > 1:
			var content_layer := high_layers[1] as Dictionary
			content = content_layer.get("texture", null)
			content_offset = content_layer.get("offset", Vector2.ZERO)
			content_scale = content_layer.get("scale", Vector2.ONE)
		var content_framed := false
		if content != null:
			if type_id == 5:
				var drawn := content.get_size() * content_scale
				# Échelle uniforme : l'art garde ses proportions et tient dans la
				# case, sans être étiré (les PNG fournis sont hauts et étroits).
				content_framed = maxi(content.get_width(), content.get_height()) > 256 \
					and drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
					and drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01 \
					and is_equal_approx(content_scale.x, content_scale.y) \
					and content_scale.is_equal_approx(
						HangarAssets.fuel_tank_draw_scale(10))
			elif type_id == 20:
				content_framed = (content.get_size() * content_scale).is_equal_approx(
					Vector2.ONE * HangarAssets.SHIELD_DRAW_SIZE)
			else:
				# Type 40 : les PNG fournis sont en haute résolution, comme le
				# bouclier ; c'est la taille DESSINÉE qui doit faire 50 px.
				content_framed = (content.get_size() * content_scale).is_equal_approx(
					Vector2.ONE * HangarAssets.PROTOSHIELD_DRAW_SIZE)
		_check("module %d niveau 10 cadré dans la base" % type_id,
			content_framed and content_offset == Vector2.ZERO
			and base != null
			and base.get_size().is_equal_approx(Vector2(156, 150))
			and (base.get_size() * base_scale).is_equal_approx(Vector2(52, 50)),
			"%s @ %s / base %s × %s" % [
				content.get_size() if content != null else "aucune",
				content_offset, base.get_size() if base != null else "aucune",
				base_scale])
	# Le PNG source reste en haute résolution ; l'échelle de dessin et les
	# masques 256 doivent produire le même cadrage à tous les niveaux.
	var fuel_hd_ok := true
	var fuel_hd_detail := ""
	for level in range(1, HangarAssets.FUEL_TANK_LEVEL_MAX + 1):
		var fuel := HangarAssets.fuel_tank_art(level)
		var fuel_art: Texture2D = fuel.get("art", null)
		var fuel_fill: Texture2D = fuel.get("fill", null)
		var fuel_backdrop: Texture2D = fuel.get("backdrop", null)
		var fuel_scale: Vector2 = fuel.get("scale", Vector2.ONE)
		var fuel_mask_scale: Vector2 = fuel.get("mask_scale", fuel_scale)
		var fuel_drawn := fuel_art.get_size() * fuel_scale \
			if fuel_art != null else Vector2.ZERO
		var fuel_mask_drawn := fuel_fill.get_size() * fuel_mask_scale \
			if fuel_fill != null else Vector2.ZERO
		var level_ok := fuel_art != null and fuel_fill != null \
			and fuel_backdrop != null \
			and maxi(fuel_art.get_width(), fuel_art.get_height()) > 256 \
			and fuel_fill.get_size() == fuel_backdrop.get_size() \
			and maxi(fuel_fill.get_width(), fuel_fill.get_height()) \
				<= HangarAssets.FUEL_TANK_MASK_MAX_SIZE \
			and absf(fuel_mask_drawn.x - fuel_drawn.x) <= 0.05 \
			and absf(fuel_mask_drawn.y - fuel_drawn.y) <= 0.05 \
			and fuel_scale.x > 0.0 and fuel_scale.x < 1.0 \
			and is_equal_approx(fuel_scale.x, fuel_scale.y) \
			and fuel_drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
			and fuel_drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01
		var fuel_module := catalog.make_module(5, level)
		var fuel_layers := HangarAssets.module_layers(fuel_module, level)
		var layers_ok := fuel_layers.size() == 5
		if layers_ok:
			layers_ok = ((fuel_layers[1] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_mask_scale) \
				and ((fuel_layers[2] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_mask_scale) \
				and ((fuel_layers[3] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_scale)
		level_ok = level_ok and layers_ok
		if level == HangarAssets.FUEL_TANK_LEVEL_MAX and fuel_fill != null:
			var fill_used := fuel_fill.get_image().get_used_rect()
			level_ok = level_ok and int(fuel.get("top", 0)) > 0 \
				and int(fuel.get("bottom", 0)) <= fuel_fill.get_height() \
				and fill_used.size.y > 0 \
				and fill_used.position.y >= int(fuel.get("top", 0)) \
				and fill_used.end.y <= int(fuel.get("bottom", 0))
		if not level_ok:
			fuel_hd_ok = false
			if fuel_hd_detail.is_empty():
				fuel_hd_detail = "niveau %d : %s × %s" % [level,
					fuel_art.get_size() if fuel_art != null else "aucun",
					fuel_scale]
	_check("réservoirs fournis : art HD et échelle de dessin", fuel_hd_ok,
		fuel_hd_detail)
	# Pince fournie du GRABBER : le PNG 886 x 1152 reste en haute résolution,
	# la couche de dessin le réduit à 50 px de haut et le câble suit.
	var grabber_closed := HangarAssets.grabber_art(true)
	var grabber_open := HangarAssets.grabber_art(false)
	var grabber_wire := HangarAssets.grabber_wire()
	var grabber_scale := HangarAssets.grabber_draw_scale()
	var grabber_drawn := Vector2.ZERO
	if grabber_closed != null:
		grabber_drawn = grabber_closed.get_size() * grabber_scale
	var grabber_ok := grabber_closed != null and grabber_open != null \
		and grabber_wire != null \
		and maxi(grabber_closed.get_width(), grabber_closed.get_height()) > 256 \
		and maxi(grabber_open.get_width(), grabber_open.get_height()) > 256 \
		and maxi(grabber_wire.get_width(), grabber_wire.get_height()) > 256 \
		and grabber_scale.x > 0.0 and grabber_scale.x < 1.0 \
		and grabber_drawn.x <= 52.0 and grabber_drawn.y <= 52.0 \
		and grabber_drawn.y >= 48.0
	if grabber_ok:
		var grabber_drone2 := HangarAssets.grabber_drone_art(2)
		var grabber_drone3 := HangarAssets.grabber_drone_art(3)
		var grabber_flame := HangarAssets.grabber_flame_art()
		var grabber_layers_ok := grabber_drone2 != null and grabber_drone3 != null \
			and grabber_flame != null \
			and grabber_drone2 != grabber_drone3 \
			and maxi(grabber_drone2.get_width(), grabber_drone2.get_height()) >= 256 \
			and maxi(grabber_drone3.get_width(), grabber_drone3.get_height()) >= 256 \
			and maxi(grabber_flame.get_width(), grabber_flame.get_height()) >= 256 \
			and HangarAssets.display_size(grabber_drone2).is_equal_approx(
				Vector2(HangarAssets.GRABBER_DRONE_TEXTURE_SIZE)) \
			and HangarAssets.display_size(grabber_drone3).is_equal_approx(
				Vector2(HangarAssets.GRABBER_DRONE_TEXTURE_SIZE)) \
			and HangarAssets.grabber_claw_scale(2).is_equal_approx(Vector2.ONE) \
			and HangarAssets.grabber_claw_scale(3).is_equal_approx(Vector2.ONE) \
			and HangarAssets.grabber_claw_scale(1).is_equal_approx(grabber_scale * 0.5) \
			and HangarAssets.display_size(grabber_drone2).x \
				* HangarAssets.grabber_claw_scale(2).x >= 30.0 \
			and not is_equal_approx(HangarAssets.grabber_flame_scale_x(0.0),
				HangarAssets.grabber_flame_scale_x(4.0)) \
			and not is_equal_approx(HangarAssets.grabber_flame_scale_x(0.0, 0.0),
				HangarAssets.grabber_flame_scale_x(0.0, 0.37))
		for level in range(1, 11):
			var grabber_layers := HangarAssets.module_layers(
				catalog.make_module(25, level), level)
			var expected_grabbers := 2 if level == 3 else 1
			var grabber_count := 0
			var flame_count := 0
			var offsets := HangarAssets.grabber_claw_offsets(level)
			for layer_index in range(grabber_layers.size()):
				var value: Variant = grabber_layers[layer_index]
				if typeof(value) != TYPE_DICTIONARY:
					continue
				var layer := value as Dictionary
				if bool(layer.get("grabber_flame", false)) \
						or (layer.get("texture", null) as Texture2D) == grabber_flame:
					# Aucune flamme statique : un drone au repos n'a pas de
					# flamme dans le hangar, la boutique, l'atelier ni le lab.
					flame_count += 1
					continue
				if not bool(layer.get("grabber", false)):
					continue
				grabber_count += 1
				# Seul le niveau 1 porte la pince fournie, réduite de moitié.
				# Les niveaux 2-3 portent leurs drones HD (un au niveau 2, deux
				# au niveau 3), les niveaux 4-10 leur aimant fourni.
				var level_art: Texture2D = grabber_closed
				var level_scale: Vector2 = grabber_scale
				var level_rotation := 0.0
				if level == 1:
					level_scale = grabber_scale * 0.5
				elif level == 2 or level == 3:
					level_art = HangarAssets.grabber_drone_art(level)
					level_scale = Vector2.ONE
					level_rotation = 0.0
				else:
					level_art = HangarAssets.magnet_art(level)
					level_scale = HangarAssets.magnet_draw_scale(level)
					level_rotation = 0.0
				var slot_offset := Vector2.ZERO
				var slot_value := int(layer.get("grabber_slot", -1))
				if slot_value >= 0 and slot_value < offsets.size():
					slot_offset = offsets[slot_value] as Vector2
				grabber_layers_ok = grabber_layers_ok \
					and (layer.get("texture", null) as Texture2D) == level_art \
					and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
						level_scale) \
					and (layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(
						slot_offset) \
					and is_equal_approx(float(layer.get("rotation", 0.0)),
						level_rotation)
			grabber_layers_ok = grabber_layers_ok \
				and grabber_count == expected_grabbers \
				and flame_count == 0 \
				and offsets.size() == expected_grabbers \
				and HangarAssets.grabber_uses_wire(level) == (level == 1) \
				and HangarAssets.grabber_extends(level) == (level <= 3) \
				and HangarAssets.grabber_uses_drone(level) == (level == 2 or level == 3)
			# Hangar, boutique, atelier et lab : `draw_layers` ne dessine
			# aucune flamme, même pour les drones 2-3 au repos.
			var rest_recorder := HudDrawRecorder.new()
			HangarAssets.draw_layers(rest_recorder, Vector2.ZERO, grabber_layers)
			var rest_flames := 0
			for placement in rest_recorder.placements:
				if (placement["texture"] as Texture2D) == grabber_flame:
					rest_flames += 1
			grabber_layers_ok = grabber_layers_ok and rest_flames == 0
		grabber_ok = grabber_ok and grabber_layers_ok
		var grabber_view: GameView = GameView.new()
		var closed_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			1, true)
		var open_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			1, false)
		var level2_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			2, false)
		var level3_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			3, true)
		var magnet_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			4, true)
		# La pince fournie n'appartient qu'au niveau 1 ; les niveaux 2-3 volent
		# avec leurs drones HD, et l'aimant (niveau 4+) reste fixe sur le
		# vaisseau : une seule couche statique, jamais redessinée au bout d'une tige.
		var grabber_mapping_ok := closed_choice == grabber_closed \
			and open_choice == grabber_open \
			and level2_choice == grabber_drone2 \
			and level3_choice == grabber_drone3 \
			and level2_choice != level3_choice \
			and magnet_choice == null \
			and HangarAssets.uses_magnet(4) \
			and HangarAssets.uses_magnet(20) \
			and not HangarAssets.grabber_extends(4)
		grabber_view.free()
		_check("grappins fournis : sélection ouverte/fermée en jeu",
			grabber_mapping_ok, "")
		grabber_ok = grabber_ok and grabber_mapping_ok
	var grabber_detail := ""
	if not grabber_ok:
		grabber_detail = "closed=%s open=%s wire=%s scale=%s" % [
			grabber_closed.get_size() if grabber_closed != null else "aucun",
			grabber_open.get_size() if grabber_open != null else "aucun",
			grabber_wire.get_size() if grabber_wire != null else "aucun",
			grabber_scale]
	_check("grappins fournis : pince HD, fil et rotation", grabber_ok,
		grabber_detail)
	# La ressource tenue est posée à la pointe visible des mâchoires : le PNG
	# fourni du niveau 1 place ses pointes à 9,08 px de son centre, alors que
	# Taker.as visait 15 px devant la pince. À 15 px le cristal restait devant
	# les mâchoires ; la capture `grabber-hold` mesure l'alignement au pixel.
	var hold_offset: float = HangarAssets.grabber_hold_offset(1)
	_check("grappin niveau 1 : le cristal tenu reste entre les mâchoires",
		absf(hold_offset - 9.08) < 0.05,
		"décalage de tenue %.2f px" % hold_offset)
	# Chaque châssis 1 à 10 doit être la source de son niveau, réduite à 3×
	# l'empreinte FFDec avec mipmaps ; le niveau 1 garde base.png.
	var chassis_ok := (HangarAssets.BASE_LEVEL_MIN == 2
		and HangarAssets.BASE_LEVEL_MAX == 10
		and HangarAssets.BASE_LEVEL_MAX - HangarAssets.BASE_LEVEL_MIN + 1 == 9
		and HangarAssets.BASE_LEVEL_TEXTURE_SIZE == HangarAssets.BASE_TEXTURE_SIZE * 3
		and HangarAssets._level_base_texture(1) == HangarAssets.texture(44))
	var chassis_detail := ""
	var level1_texture := HangarAssets._base_override_texture()
	var level1_expected := Image.load_from_file(App.absolute_path(
		HangarAssets.BASE_OVERRIDE_PATH))
	if level1_expected != null:
		level1_expected.resize(156, 150, Image.INTERPOLATE_LANCZOS)
	var level1_loaded := level1_texture.get_image() if level1_texture != null else null
	if not (level1_texture != null and level1_expected != null
			and level1_texture.get_size().is_equal_approx(Vector2(156, 150))
			and level1_loaded != null and level1_loaded.has_mipmaps()
			and _image_pixels(level1_loaded, HangarAssets.BASE_LEVEL_TEXTURE_SIZE) == _image_pixels(level1_expected, HangarAssets.BASE_LEVEL_TEXTURE_SIZE)):
		chassis_ok = false
		chassis_detail = "niveau 1"
	for level in range(HangarAssets.BASE_LEVEL_MIN, HangarAssets.BASE_LEVEL_MAX + 1):
		var chassis_path := HangarAssets.BASE_LEVEL_PATH % level
		var chassis := HangarAssets._level_base_texture(level)
		var expected := Image.load_from_file(App.absolute_path(chassis_path))
		if expected != null:
			expected.resize(156, 150, Image.INTERPOLATE_LANCZOS)
		var loaded := chassis.get_image() if chassis != null else null
		var matches := (chassis != null and expected != null
			and chassis.get_size().is_equal_approx(Vector2(156, 150))
			and loaded != null and loaded.has_mipmaps()
			and _image_pixels(loaded, HangarAssets.BASE_LEVEL_TEXTURE_SIZE) == _image_pixels(expected, HangarAssets.BASE_LEVEL_TEXTURE_SIZE))
		if not matches and chassis_detail.is_empty():
			chassis_detail = "niveau %d" % level
		chassis_ok = chassis_ok and matches
	_check("châssis niveaux 1 à 10 conformes à leur source (156×150)",
		chassis_ok, chassis_detail)
	var crafted := catalog.make_module(50, 37, "store", Vector2i(-1, -1), 0,
		{"damage": 1, "range": 1, "bulletsCount": 1})
	var crafted_layers := HangarAssets.module_layers(crafted, crafted.level)
	var crafted_base: Dictionary = (crafted_layers[0] as Dictionary) if not crafted_layers.is_empty() else {}
	var crafted_texture: Texture2D = crafted_base.get("texture", null)
	var crafted_scale: Vector2 = crafted_base.get("scale", Vector2.ONE)
	_check("module type 50 niveau 37 : châssis du niveau 10",
		crafted_texture != null and crafted_texture == HangarAssets._level_base_texture(10)
		and (crafted_texture.get_size() * crafted_scale).is_equal_approx(Vector2(52, 50)))
	# `cockpit.png` remplace la cabine 182 : PNG droit (la rotation du sprite
	# APK est compensée), réduit à la zone utile 54 x 53 du sprite.
	var cabin_texture := HangarAssets.texture(182)
	var cabin_size := cabin_texture.get_size() if cabin_texture != null else Vector2.ZERO
	var original_cabin := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_1090_Ship_cab1/1.png"))
	_check("cabine personnalisée", cabin_texture != null
		and cabin_size.x > 63.0 and cabin_size.y > 61.0 and original_cabin != null)
	_check("cabine dessinée à l'échelle du sprite",
		(cabin_size * HangarAssets.cabin_draw_scale()).is_equal_approx(Vector2(54, 53)),
		"%s × %s" % [cabin_size, HangarAssets.cabin_draw_scale()])
	var cabin_layers := HangarAssets.module_layers(catalog.make_module(0, 1), 1)
	var cabin_layer: Dictionary = cabin_layers[0] as Dictionary if not cabin_layers.is_empty() else {}
	_check("cabine droite dans le hangar", not cabin_layer.is_empty()
		and cabin_layer.get("texture", null) == cabin_texture
		and is_zero_approx(HangarAssets.MODULE_ART_ROTATION
			+ float(cabin_layer.get("rotation", 0.0))))
	# `dead.png` remplace de la même façon le sprite du module détruit ; il est
	# appliqué à toutes les images de la séquence Module_dead.
	var dead_texture := HangarAssets.texture(81)
	var dead_source := Image.load_from_file(App.absolute_path(
		HangarAssets.DEAD_OVERRIDE_PATH))
	var dead_size := dead_texture.get_size() if dead_texture != null else Vector2.ZERO
	var original_dead := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_486_Module_dead/1.png"))
	_check("module détruit chargé depuis dead.png", dead_texture != null
		and dead_source != null
		and dead_size == Vector2(dead_source.get_size()))
	_check("module détruit personnalisé", dead_texture != null
		and dead_size.x > 53.0 and dead_size.y > 50.0 and original_dead != null
		and dead_texture.get_image().get_data() != original_dead.get_data())
	_check("module détruit dessiné à l'échelle du sprite",
		(dead_size * HangarAssets.dead_draw_scale()).is_equal_approx(Vector2(53, 50)),
		"%s × %s" % [dead_size, HangarAssets.dead_draw_scale()])
	var dead_frames_ok := true
	for frame in range(4):
		if HangarAssets.texture(81, frame) != dead_texture:
			dead_frames_ok = false
	_check("module détruit sur les quatre frames", dead_frames_ok)
	# La tourelle est une couche distincte : le châssis ne vise pas avec elle.
	var shooter_layers := HangarAssets.module_layers(catalog.make_module(10, 1), 1)
	var base_layer_scale: Vector2 = (shooter_layers[0] as Dictionary).get("scale", Vector2.ONE)
	_check("échelle de base dans les couches",
		base_layer_scale.is_equal_approx(HangarAssets.base_draw_scale()))
	var weapon_layers := 0
	var chassis_layers := 0
	for value in shooter_layers:
		if bool((value as Dictionary).get("weapon", false)):
			weapon_layers += 1
		else:
			chassis_layers += 1
	_check("tourelle séparée du châssis", weapon_layers == 1 and chassis_layers >= 2,
		"%d arme / %d châssis" % [weapon_layers, chassis_layers])
	var horizontal_gun := false
	for value in shooter_layers:
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			horizontal_gun = is_zero_approx(float(layer.get("rotation", 0.0)))
	_check("canon horizontal dans le hangar", horizontal_gun)
	# Gun.update centre la texture sur `module + midX` : un canon généré doit
	# conserver ce pivot au lieu d'être dessiné exactement au centre du module.
	# Le niveau 6 du Riffle garde l'art généré ; les niveaux 1 à 5 passent par
	# les PNG HD et leur propre `layerOffset`.
	var generated_rifle := catalog.make_module(10, 6)
	var weapon_offset := Vector2.ZERO
	for value in HangarAssets.module_layers(generated_rifle, generated_rifle.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			weapon_offset = layer.get("offset", Vector2.ZERO)
	var rifle_metrics := HangarAssets.gun_metrics(generated_rifle)
	var rifle_mid := float(rifle_metrics.get("midPoint", 0.0))
	_check("pivot du canon", rifle_mid > 0.0
		and weapon_offset.is_equal_approx(Vector2(rifle_mid, 0.0)),
		"%s / %s" % [weapon_offset, rifle_metrics])
	# Module.getNew tourne chaque module de -90° : le hangar applique la même
	# rotation que la vue en vol.
	_check("rotation des modules du hangar",
		is_equal_approx(HangarAssets.MODULE_ART_ROTATION, -PI / 2.0)
		and is_equal_approx(HangarAssets.MODULE_ART_ROTATION, GameView.MODULE_ART_ROTATION))
	var pose := HangarAssets.layer_pose(Vector2(0, 10), 0.5)
	_check("couche tournée avec le module",
		(pose["offset"] as Vector2).is_equal_approx(Vector2(10, 0))
		and is_equal_approx(float(pose["rotation"]), -PI / 2.0 + 0.5))
	# Réacteurs : Ship.addEngine pose la plaque 79 à midX -27 et la flamme
	# 119 à midX -43, enfants du module ; le port remonte les deux de 3 px.
	var plate_texture := HangarAssets.texture(79)
	_check("plaque de réacteur", plate_texture != null
		and is_equal_approx(HangarAssets.display_size(plate_texture).x / 2.0,
			HangarAssets.FLAME_PLATE_HALF))
	# La flamme 119 est dessinée centrée sur sa texture : son bord visible côté
	# buse tombe à 11,5 px de son centre, et la plaque fait 4 px le long de
	# l'axe. Le port cale ce bord sur celui de la plaque, ce que l'original
	# compensait avec `midX` (-43 -> -38).
	_check("offsets du réacteur",
		HangarAssets.ENGINE_PLATE_OFFSET.is_equal_approx(Vector2(-24, 0))
		and is_equal_approx(HangarAssets.flame_center_x(0.99), -39.385)
		and is_equal_approx(HangarAssets.flame_center_x(0.58), -34.67),
		"%s / %.3f / %.3f" % [HangarAssets.ENGINE_PLATE_OFFSET,
			HangarAssets.flame_center_x(0.99),
			HangarAssets.flame_center_x(0.58)])
	# Vérifie la mesure de l'art plutôt que de répéter la constante : la
	# texture 25 x 29 a une dernière colonne presque transparente (alpha 2/255).
	# Avec le seuil 0,05, le bord visible est le bord droit de la colonne 23,
	# soit 11,5 px du centre (25 / 2 - 1).
	var flame_texture := HangarAssets.texture(119)
	var flame_image: Image = null
	if flame_texture != null:
		flame_image = flame_texture.get_image()
	var flame_edge := -1
	var measured_half := 0.0
	if flame_image != null and flame_image.get_width() > 0:
		for x in range(flame_image.get_width()):
			for y in range(flame_image.get_height()):
				if flame_image.get_pixel(x, y).a > 0.05:
					flame_edge = x
		# La texture 119 est en HD : on ramène la mesure à l'empreinte
		# logique (25 px) avant de la comparer à la constante de dessin.
		var logical_width := HangarAssets.display_size(flame_texture).x
		measured_half = (float(flame_edge + 1) - flame_image.get_width() / 2.0) \
			* logical_width / float(flame_image.get_width())
	_check("demi-largeur visible de la flamme",
		flame_image != null and flame_edge >= 0 \
			and absf(measured_half - HangarAssets.FLAME_ART_HALF) <= 1.0,
		"bord %d / %.3f px / constante %.3f" % [flame_edge, measured_half,
			HangarAssets.FLAME_ART_HALF])
	# Timeline `engine.f.tl` : pulsation asymétrique (creux à 0,8 puis 0,58).
	_check("flamme au repos", is_equal_approx(HangarAssets.flame_scale_x(0.0), 0.99))
	_check("flamme à mi-pulsation",
		is_equal_approx(HangarAssets.flame_scale_x(10.0), 0.8)
		and is_equal_approx(HangarAssets.flame_scale_x(5.0), 0.895))
	_check("flamme rétractée", is_equal_approx(HangarAssets.flame_scale_x(29.0), 0.58))
	_check("flamme bouclée",
		is_equal_approx(HangarAssets.flame_scale_x(59.0), HangarAssets.flame_scale_x(0.0))
		and is_equal_approx(HangarAssets.flame_scale_x(118.0), HangarAssets.flame_scale_x(0.0)))
	_check("pulsation asymétrique", HangarAssets.flame_scale_x(20.0) > 0.9
		and HangarAssets.flame_scale_x(38.0) > 0.95)
	# Tous les modules sans voisin en dessous reçoivent un réacteur : la
	# configuration complète ne doit pas se limiter aux deux extrémités.
	var engine_controller := _controller(_catalog_state())
	var expected_engine_ids: Array = []
	for value in engine_controller.ship.modules:
		var engine_module := value as GameShipModule
		var has_below := false
		for other in engine_controller.ship.modules:
			var candidate := other as GameShipModule
			if candidate.cell == engine_module.cell + Vector2i.DOWN:
				has_below = true
				break
		if not has_below:
			expected_engine_ids.append(engine_module.id)
	var engine_ids: Array = []
	for value in GameView.engine_modules(engine_controller.ship.modules):
		engine_ids.append((value as GameShipModule).id)
	engine_ids.sort()
	expected_engine_ids.sort()
	_check("réacteurs sur tous les modules du bas en vol",
		engine_ids == expected_engine_ids and expected_engine_ids.size() > 2,
		"%s / %s" % [engine_ids, expected_engine_ids])
	# Module.updateView : le type 35 utilise la coque 55, pas la base 44.
	var alien_gun := catalog.make_module(35, 1)
	var alien_layers := HangarAssets.module_layers(alien_gun, alien_gun.level)
	var alien_base: Texture2D = null
	var alien_base_scale := Vector2.ZERO
	for value in alien_layers:
		var layer := value as Dictionary
		if not bool(layer.get("weapon", false)) and not bool(layer.get("grabber", false)):
			alien_base = layer.get("texture", null)
			alien_base_scale = layer.get("scale", Vector2.ONE)
			break
	var hull_texture := HangarAssets.texture(55)
	# Même chargeur que le rendu : dans un export, il retombe sur la texture
	# importée du PCK au lieu de chercher le PNG sur le disque.
	var alien_source := HangarAssets._override_image(
		HangarAssets.ALIEN_BASE_OVERRIDE_PATH, false, false)
	var alien_source_size := alien_source.get_size() if alien_source != null else Vector2i.ZERO
	if alien_source != null:
		alien_source.resize(HangarAssets.ALIEN_BASE_CACHE_SIZE.x,
			HangarAssets.ALIEN_BASE_CACHE_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var alien_image := hull_texture.get_image() if hull_texture != null else null
	_check("coque ALIENGUN 55 fournie par basealien.png",
		alien_base != null and hull_texture != null and alien_image != null
		and alien_base.get_image().get_data() == alien_image.get_data()
		and hull_texture.get_size().is_equal_approx(
			Vector2(HangarAssets.ALIEN_BASE_CACHE_SIZE))
		and HangarAssets.ALIEN_BASE_TEXTURE_SIZE == Vector2i(53, 53)
		and HangarAssets.ALIEN_BASE_CACHE_SIZE == Vector2i(159, 159)
		and alien_source_size == Vector2i(1024, 1024)
		and alien_image.has_mipmaps()
		and _image_pixels(alien_image, HangarAssets.ALIEN_BASE_CACHE_SIZE)
			== _image_pixels(alien_source, HangarAssets.ALIEN_BASE_CACHE_SIZE),
		"%s × %s / source %s" % [
			hull_texture.get_size() if hull_texture != null else "aucune",
			alien_base_scale, alien_source_size])
	_check("coque ALIENGUN dessinée à 53×53",
		alien_base != null
		and (alien_base.get_size() * alien_base_scale).is_equal_approx(
			Vector2(HangarAssets.ALIEN_BASE_TEXTURE_SIZE)))
	# Type 30 : le module porte la roquette chargée à l'échelle du module ; le
	# projectile garde l'image HD complète du niveau (20 roquettes distinctes).
	var rocket_module := catalog.make_module(30, 2)
	var rocket_layers := HangarAssets.module_layers(rocket_module, rocket_module.level)
	var rocket_module_texture := HangarAssets.rocket_module_art(2)
	var rocket_module_size := HangarAssets.rocket_module_size(2)
	var rocket_projectile_texture := HangarAssets.rocket_art(2, false)
	var rocket_base_texture := HangarAssets.rocket_base_art(2)
	var rocket_layer_found := false
	for value in rocket_layers:
		var layer := value as Dictionary
		var layer_texture := layer.get("texture", null) as Texture2D
		if (rocket_module_texture != null and layer_texture != null
				and layer_texture.get_image().get_data() == rocket_module_texture.get_image().get_data()):
			rocket_layer_found = true
	_check("roquette chargée sur le module", rocket_layer_found)
	var rocket_source := HangarAssets.rocket_module_source_size(2)
	var rocket_drawn := Vector2(HangarAssets.rocket_module_size(2))
	_check("roquette du module en haute résolution",
		rocket_source.x > float(HangarAssets.rocket_module_width())
		and rocket_module_texture.get_size() == rocket_source
		and is_equal_approx(
			rocket_source.x * HangarAssets.rocket_module_draw_scale(2).x,
			rocket_drawn.x),
		"source %s / dessiné %s" % [rocket_source, rocket_drawn])
	var turret_layer := rocket_layers[1] as Dictionary if rocket_layers.size() > 1 else {}
	var rocket_child_layer := rocket_layers[2] as Dictionary if rocket_layers.size() > 2 else {}
	var rocket_base_under: bool = rocket_layers.size() == 4 \
		and rocket_base_texture != null \
		and (rocket_layers[0] as Dictionary).get("texture", null) != rocket_base_texture \
		and (rocket_layers[1] as Dictionary).get("texture", null) == rocket_base_texture \
		and bool(turret_layer.get("weapon", false)) \
		and not bool(turret_layer.get("rocket", false)) \
		and bool(rocket_child_layer.get("rocket", false))
	_check("base, boîtier-tourelle sous la roquette", rocket_base_under,
		"%d couches" % rocket_layers.size())
	var housing_size := Vector2(HangarAssets.ROCKET_BASE_TEXTURE_SIZE)
	_check("boîtier de roquette contenu dans la base",
		rocket_base_texture != null
		and rocket_base_texture.get_size() == housing_size
		and housing_size == Vector2(32, 30)
		and HangarAssets.rocket_module_width() == 30,
		"%s / attendu %s" % [
			rocket_base_texture.get_size() if rocket_base_texture != null else "aucun",
			housing_size])
	# La texture est haute résolution : la taille à l'écran vient de
	# rocket_module_draw_scale, pas d'un resize au chargement.
	var rocket_expected_height := 0
	if rocket_projectile_texture != null and rocket_projectile_texture.get_size().x > 0.0:
		rocket_expected_height = int(round(
			float(HangarAssets.rocket_module_width())
			* rocket_projectile_texture.get_size().y
			/ rocket_projectile_texture.get_size().x))
	_check("roquette chargée dans le boîtier à l'échelle du module",
		rocket_module_texture != null and rocket_projectile_texture != null
		and rocket_module_texture.get_size() == HangarAssets.rocket_module_source_size(2)
		and rocket_module_size == Vector2(HangarAssets.rocket_module_width(),
			rocket_expected_height)
		and rocket_module_size.x <= housing_size.x
		and rocket_module_size.y <= housing_size.y
		and rocket_module_size.x >= housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO
		and rocket_child_layer.has("offset")
		and rocket_child_layer.get("offset") == Vector2.ZERO
		and is_equal_approx(
			rocket_module_texture.get_size().x * HangarAssets.rocket_module_draw_scale(2).x,
			rocket_module_size.x)
		and rocket_projectile_texture.get_width() > 64.0
		and rocket_projectile_texture.get_size().x == rocket_module_texture.get_size().x,
		"%s / %s / boîtier %s" % [
			rocket_module_texture.get_size() if rocket_module_texture != null else "aucune",
			rocket_projectile_texture.get_size() if rocket_projectile_texture != null else "aucune",
			housing_size])
	var supplied_module_texture := HangarAssets.rocket_module_art(1)
	var supplied_module_size := HangarAssets.rocket_module_size(1)
	var supplied_projectile_texture := HangarAssets.rocket_art(1, false)
	_check("roquette chargée niveau 1 dans le boîtier",
		supplied_module_texture != null and supplied_projectile_texture != null
		and supplied_module_texture.get_size() == HangarAssets.rocket_module_source_size(1)
		and supplied_module_size == Vector2(HangarAssets.rocket_module_width(), 7)
		and supplied_module_size.x <= housing_size.x
		and supplied_module_size.y <= housing_size.y
		and supplied_module_size.x >= housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO
		and is_equal_approx(
			supplied_module_texture.get_size().x * HangarAssets.rocket_module_draw_scale(1).x,
			supplied_module_size.x)
		and supplied_projectile_texture.get_width() > 64.0,
		"%s / %s" % [
			supplied_module_texture.get_size() if supplied_module_texture != null else "aucune",
			supplied_projectile_texture.get_size() if supplied_projectile_texture != null else "aucune"])
	var rocket_levels_ok := true
	var rocket_levels_report := ""
	var rocket_composition_ok := true
	for level in range(1, 21):
		var module_texture := HangarAssets.rocket_module_art(level)
		var module_size := HangarAssets.rocket_module_size(level)
		var full_texture := HangarAssets.rocket_art(level, false)
		var expected_height := 0
		if full_texture != null and full_texture.get_size().x > 0.0:
			expected_height = int(round(
				float(HangarAssets.rocket_module_width())
				* full_texture.get_size().y / full_texture.get_size().x))
		if module_texture == null or full_texture == null \
				or module_texture.get_size() != HangarAssets.rocket_module_source_size(level) \
				or not is_equal_approx(module_size.x,
					float(HangarAssets.rocket_module_width())) \
				or int(module_size.y) != expected_height \
				or module_size.x > housing_size.x \
				or module_size.y > housing_size.y \
				or module_size.x < housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO:
			rocket_levels_ok = false
			rocket_levels_report += "%d:%s/%s " % [level,
				module_texture.get_size() if module_texture != null else "aucune",
				full_texture.get_size() if full_texture != null else "aucune"]
		var level_module := catalog.make_module(30, level)
		var level_layers := HangarAssets.module_layers(level_module, level)
		var level_weapons := 0
		var level_rockets := 0
		for layer_value in level_layers:
			var layer := layer_value as Dictionary
			if bool(layer.get("rocket", false)):
				level_rockets += 1
			elif bool(layer.get("weapon", false)):
				level_weapons += 1
		if level_layers.size() != 4 or level_weapons != 1 or level_rockets != 1:
			rocket_composition_ok = false
			rocket_levels_report += "composition %d:%d (%d arme, %d roquette) " % [
				level, level_layers.size(), level_weapons, level_rockets]
	_check("roquettes de module tenues dans le boîtier aux niveaux 1 à 20",
		rocket_levels_ok, rocket_levels_report)
	_check("base + boîtier-tourelle + roquette + PV aux niveaux 1 à 20",
		rocket_composition_ok, rocket_levels_report)
	var rocket_hd_ok := true
	var rocket_hd_report := ""
	var rocket_hd_hashes: Dictionary = {}
	for level in range(1, 21):
		var hd_texture := HangarAssets.rocket_module_art(level)
		if hd_texture == null or hd_texture.get_width() <= 64:
			rocket_hd_ok = false
			rocket_hd_report += "%d:%s " % [level,
				hd_texture.get_size() if hd_texture != null else "aucune"]
			continue
		var image_hash := hash(hd_texture.get_image().get_data())
		if rocket_hd_hashes.has(image_hash):
			rocket_hd_ok = false
			rocket_hd_report += "%d=identique(%d) " % [level, rocket_hd_hashes[image_hash]]
		rocket_hd_hashes[image_hash] = level
	_check("roquettes HD fournies pour les niveaux 1 à 20", rocket_hd_ok,
		rocket_hd_report)
	var rocket_base_hd_ok := true
	var rocket_base_hd_report := ""
	var rocket_base_hashes: Dictionary = {}
	for level in range(1, 21):
		var rocket_base_tex := HangarAssets.rocket_base_art(level)
		if rocket_base_tex == null or rocket_base_tex.get_size() != housing_size:
			rocket_base_hd_ok = false
			rocket_base_hd_report += "%d:%s " % [level,
				rocket_base_tex.get_size() if rocket_base_tex != null else "aucune"]
			continue
		var rocket_base_hash := hash(rocket_base_tex.get_image().get_data())
		if rocket_base_hashes.has(rocket_base_hash):
			rocket_base_hd_ok = false
			rocket_base_hd_report += "%d=identique(%d) " % [level, rocket_base_hashes[rocket_base_hash]]
		rocket_base_hashes[rocket_base_hash] = level
	_check("boîtiers de roquette HD distincts aux niveaux 1 à 20", rocket_base_hd_ok,
		rocket_base_hd_report)
	var base_clamped := HangarAssets.rocket_base_art(21)
	var base_level20 := HangarAssets.rocket_base_art(20)
	_check("boîtier de roquette au-delà du niveau 20 : niveau 20 réutilisé",
		base_clamped != null and base_level20 != null
		and base_clamped.get_image().get_data() == base_level20.get_image().get_data())
	var rocket_clamped := HangarAssets.rocket_art(21, false)
	var rocket_level20 := HangarAssets.rocket_art(20, false)
	_check("roquette HD au-delà du niveau 20 : niveau 20 réutilisé",
		rocket_clamped != null and rocket_level20 != null
		and rocket_clamped.get_image().get_data() == rocket_level20.get_image().get_data())
	var rocket_flame := HangarAssets.rocket_flame_art()
	_check("flamme HD des roquettes niveaux 2 à 20",
		rocket_flame != null and rocket_flame.get_size() == Vector2(512, 256)
		and not HangarAssets.rocket_has_flame(1)
		and HangarAssets.rocket_has_flame(2)
		and HangarAssets.rocket_has_flame(10)
		and HangarAssets.rocket_has_flame(20),
		"%s" % (rocket_flame.get_size() if rocket_flame != null else "aucune"))
	var flame_visual_ok := false
	var flame_visual_report := "aucune"
	if rocket_flame != null:
		var rocket_flame_image := rocket_flame.get_image()
		var flame_width := rocket_flame_image.get_width()
		var flame_height := rocket_flame_image.get_height()
		var flame_opaque := 0
		var flame_blue := 0
		var flame_white := 0
		for y in range(0, flame_height, 3):
			for x in range(0, flame_width, 3):
				var flame_color := rocket_flame_image.get_pixel(x, y)
				if flame_color.a <= 0.5:
					continue
				flame_opaque += 1
				if flame_color.b > flame_color.r + 0.157 and flame_color.b > flame_color.g + 0.04:
					flame_blue += 1
				if flame_color.r > 0.78 and flame_color.g > 0.78 and flame_color.b > 0.78:
					flame_white += 1
		flame_visual_ok = flame_opaque > 0 \
			and float(flame_blue) / float(flame_opaque) > 0.4 and flame_white > 0
		flame_visual_report = "opaque=%d bleu=%d blanc=%d" % [
			flame_opaque, flame_blue, flame_white]
	_check("flamme HD bleue avec cœur clair", flame_visual_ok, flame_visual_report)
	var rocket_visual_ok := true
	var rocket_visual_report := ""
	for level in range(1, 21):
		var rocket_visual_texture := HangarAssets.rocket_module_art(level)
		if rocket_visual_texture == null:
			rocket_visual_ok = false
			rocket_visual_report += "%d:nulle " % level
			continue
		var rocket_visual_image := rocket_visual_texture.get_image()
		var rocket_visual_width := rocket_visual_image.get_width()
		var rocket_visual_height := rocket_visual_image.get_height()
		if rocket_visual_width <= 0 or rocket_visual_height <= 0:
			rocket_visual_ok = false
			rocket_visual_report += "%d:vide " % level
			continue
		var corners_clear: bool = rocket_visual_image.get_pixel(0, 0).a == 0.0 \
			and rocket_visual_image.get_pixel(rocket_visual_width - 1, 0).a == 0.0 \
			and rocket_visual_image.get_pixel(0, rocket_visual_height - 1).a == 0.0 \
			and rocket_visual_image.get_pixel(rocket_visual_width - 1, rocket_visual_height - 1).a == 0.0
		var silhouette_ok: bool = rocket_visual_width >= 860 and rocket_visual_width <= 990 \
			and rocket_visual_height >= 180 and rocket_visual_height <= 340
		var center_opaque := 0
		var center_red := 0
		var nose_opaque := 0
		var nose_red := 0
		for y in range(0, rocket_visual_height, 2):
			for x in range(0, rocket_visual_width, 2):
				var c := rocket_visual_image.get_pixel(x, y)
				if c.a <= 0.5:
					continue
				var fx := float(x) / float(rocket_visual_width)
				var fy := absf(float(y) - float(rocket_visual_height) * 0.5)
				var is_red: bool = c.r > c.g + 0.12 and c.r > c.b + 0.12 and c.r > 0.35
				if fx >= 0.30 and fx <= 0.68 and fy <= float(rocket_visual_height) * 0.22:
					center_opaque += 1
					if is_red:
						center_red += 1
				if fx >= 0.58 and fx <= 0.82 and fy <= float(rocket_visual_height) * 0.30:
					nose_opaque += 1
					if is_red:
						nose_red += 1
		var rocket_palette := _rocket_hd_palette_counts(rocket_visual_image,
			Rect2i(0, 0, rocket_visual_width, rocket_visual_height), 2)
		var safe_total := float(maxi(1, int(rocket_palette["total"])))
		var red_center_ratio := float(center_red) / float(maxi(1, center_opaque))
		var red_nose_ratio := float(nose_red) / float(maxi(1, nose_opaque))
		var orange_ratio := float(rocket_palette["orange"]) / safe_total
		var cyan_ratio := float(rocket_palette["cyan"]) / safe_total
		var gold_ratio := float(rocket_palette["gold"]) / safe_total
		var steel_ratio := float(rocket_palette["steel"]) / safe_total
		var palette_ok := false
		if level <= 7:
			palette_ok = orange_ratio >= 0.08 and cyan_ratio <= 0.01 and gold_ratio <= 0.02
		elif level <= 14:
			palette_ok = cyan_ratio >= 0.045 and gold_ratio <= 0.03 and orange_ratio <= 0.07
		else:
			palette_ok = gold_ratio >= 0.045 and cyan_ratio >= 0.025 \
				and orange_ratio <= 0.06 and steel_ratio >= 0.22
		if not corners_clear or not silhouette_ok or not palette_ok \
				or red_center_ratio < 0.24 or red_nose_ratio < 0.30 or steel_ratio < 0.14:
			rocket_visual_ok = false
			rocket_visual_report += "%d:coins=%s taille=%dx%d rouge=%.2f/%.2f orange=%.3f cyan=%.3f or=%.3f acier=%.3f " % [
				level, corners_clear, rocket_visual_width, rocket_visual_height,
				red_center_ratio, red_nose_ratio, orange_ratio, cyan_ratio,
				gold_ratio, steel_ratio]
	_check("roquettes HD 1 à 20 : ogive rouge, paliers orange/cyan/or, contours bleu nuit, coins vides",
		rocket_visual_ok, rocket_visual_report)
	var rocket_source_ok := true
	var rocket_source_report := ""
	var rocket_raw_hashes: Dictionary = {}
	for level in range(1, 21):
		var raw_rocket := HangarAssets._override_image(
			HangarAssets.ROCKET_LEVEL_PATH % level, false, false)
		if raw_rocket == null or raw_rocket.get_size() != Vector2i(1024, 1024):
			rocket_source_ok = false
			rocket_source_report += "%d:source " % level
			continue
		var raw_used := raw_rocket.get_used_rect()
		var raw_clear: bool = raw_rocket.get_pixel(0, 0).a == 0.0 \
			and raw_rocket.get_pixel(1023, 0).a == 0.0 \
			and raw_rocket.get_pixel(0, 1023).a == 0.0 \
			and raw_rocket.get_pixel(1023, 1023).a == 0.0
		var raw_margin: bool = raw_used.position.x >= 20 and raw_used.position.y >= 20 \
			and raw_used.end.x <= 1004 and raw_used.end.y <= 1004
		var raw_hash := hash(raw_rocket.get_data())
		if not raw_clear or not raw_margin or rocket_raw_hashes.has(raw_hash):
			rocket_source_ok = false
			rocket_source_report += "%d:coins=%s marge=%s doublon=%s " % [
				level, raw_clear, raw_margin, rocket_raw_hashes.has(raw_hash)]
		rocket_raw_hashes[raw_hash] = level
	_check("sources roquettes 1024 × 1024 : 20 images uniques, coins vides, aucune coupe",
		rocket_source_ok, rocket_source_report)
	var base_visual_ok := true
	var base_visual_report := ""
	for level in range(1, 21):
		var visual_base_tex := HangarAssets.rocket_base_art(level)
		if visual_base_tex == null or visual_base_tex.get_size() != housing_size:
			base_visual_ok = false
			base_visual_report += "%d:taille " % level
			continue
		var base_visual_image := visual_base_tex.get_image()
		base_visual_image.convert(Image.FORMAT_RGBA8)
		var bw := base_visual_image.get_width()
		var bh := base_visual_image.get_height()
		var corners_clear: bool = base_visual_image.get_pixel(0, 0).a <= 0.1 \
			and base_visual_image.get_pixel(bw - 1, 0).a <= 0.1 \
			and base_visual_image.get_pixel(0, bh - 1).a <= 0.1 \
			and base_visual_image.get_pixel(bw - 1, bh - 1).a <= 0.1
		var bed := base_visual_image.get_pixel(16, 15)
		var bed_ok: bool = bed.a > 0.9 and bed.r < 0.20 and bed.g < 0.30 \
			and bed.b < 0.40 and bed.b > bed.r
		var rail := base_visual_image.get_pixel(16, 2)
		var rail_ok: bool = rail.a > 0.9 and rail.b > rail.r + 0.03 \
			and rail.b > rail.g and rail.r + rail.g + rail.b > 0.6
		var raw_base := HangarAssets._override_image(
			HangarAssets.ROCKET_BASE_OVERRIDE_PATH if level == 1 \
			else HangarAssets.ROCKET_BASE_LEVEL_PATH % level, false, false)
		var raw_ok := raw_base != null and raw_base.get_size() == Vector2i(1024, 1024)
		var raw_clear := false
		var raw_ratio_ok := false
		var palette_ok := false
		if raw_ok:
			var raw_used := raw_base.get_used_rect()
			raw_clear = raw_base.get_pixel(0, 0).a == 0.0 \
				and raw_base.get_pixel(1023, 0).a == 0.0 \
				and raw_base.get_pixel(0, 1023).a == 0.0 \
				and raw_base.get_pixel(1023, 1023).a == 0.0 \
				and raw_used.position.x >= 20 and raw_used.position.y >= 20 \
				and raw_used.end.x <= 1004 and raw_used.end.y <= 1004
			var raw_ratio := float(raw_used.size.y) / float(maxi(1, raw_used.size.x))
			raw_ratio_ok = raw_ratio >= 0.90 and raw_ratio <= 0.96
			var base_palette := _rocket_hd_palette_counts(raw_base, raw_used, 4)
			var total := float(maxi(1, int(base_palette["total"])))
			var orange_ratio := float(base_palette["orange"]) / total
			var cyan_ratio := float(base_palette["cyan"]) / total
			var gold_ratio := float(base_palette["gold"]) / total
			var steel_ratio := float(base_palette["steel"]) / total
			if level <= 7:
				palette_ok = orange_ratio >= 0.04 and cyan_ratio <= 0.001 \
					and gold_ratio <= 0.005 and steel_ratio >= 0.50
			elif level <= 14:
				palette_ok = cyan_ratio >= 0.04 and orange_ratio <= 0.001 \
					and gold_ratio <= 0.005 and steel_ratio >= 0.50
			else:
				palette_ok = gold_ratio >= 0.025 and cyan_ratio >= 0.005 \
					and orange_ratio <= 0.01 and steel_ratio >= 0.50
			if not palette_ok:
				base_visual_report += "%d:orange=%.3f cyan=%.3f or=%.3f acier=%.3f " % [
					level, orange_ratio, cyan_ratio, gold_ratio, steel_ratio]
		if not corners_clear or not bed_ok or not rail_ok or not raw_ok \
				or not raw_clear or not raw_ratio_ok or not palette_ok:
			base_visual_ok = false
			base_visual_report += "%d:coins=%s lit=%s rail=%s brut=%s marge=%s ratio=%s " % [
				level, corners_clear, bed_ok, rail_ok, raw_ok, raw_clear, raw_ratio_ok]
	_check("boîtiers HD 1 à 20 : berceau à rails, canal sombre, paliers orange/cyan/or, sources 1024 × 1024",
		base_visual_ok, base_visual_report)
	# Chaque ancre de la table est confrontée au PNG source : première colonne
	# contenant un pixel opaque (alpha > 0,5) dans la boîte recadrée. La table
	# reste fixe au premier tir, mais un écart avec l'image fait échouer le test.
	var tail_anchor_ok := HangarAssets.ROCKET_TAIL_ANCHORS.size() == 20
	var tail_anchor_report := ""
	for level in range(1, 21):
		var tail_anchor := HangarAssets.rocket_tail_anchor(level)
		var anchor_source := HangarAssets._override_image(
			HangarAssets.ROCKET_LEVEL_PATH % level, false, false)
		var measured_anchor := -1
		if anchor_source != null:
			var anchor_used := anchor_source.get_used_rect()
			for x in range(anchor_used.position.x, anchor_used.end.x):
				var column_opaque := false
				for y in range(anchor_used.position.y, anchor_used.end.y):
					if anchor_source.get_pixel(x, y).a > 0.5:
						column_opaque = true
						break
				if column_opaque:
					measured_anchor = x - anchor_used.position.x
					break
		if measured_anchor < 0 or not is_equal_approx(tail_anchor, float(measured_anchor)) \
				or not is_equal_approx(tail_anchor, 3.0):
			tail_anchor_ok = false
			tail_anchor_report += "%d:table=%.1f mesure=%d " % [level, tail_anchor, measured_anchor]
	_check("ancrage de flamme sur la tuyère réelle (20 niveaux)", tail_anchor_ok,
		tail_anchor_report)
	_check("ancrage de flamme borné au niveau 20",
		is_equal_approx(HangarAssets.rocket_tail_anchor(21),
			HangarAssets.rocket_tail_anchor(20)))
	var static_rocket := HangarAssets.texture(50, (2 - 1) * 2)
	_check("roquette détachée de la texture fixe", static_rocket != null
		and rocket_module_texture != null
		and static_rocket.get_image().get_data() != rocket_module_texture.get_image().get_data())
	# Au repos, la pince reste fixe au module ; le câble n'est dessiné que
	# lorsqu'une ressource est tractée (couche `grabber` + texture 109).
	var grabber := catalog.make_module(25, 1)
	var grabber_layers := HangarAssets.module_layers(grabber, grabber.level)
	var claw_texture: Texture2D = null
	for value in grabber_layers:
		var layer := value as Dictionary
		if bool(layer.get("grabber", false)):
			claw_texture = layer.get("texture", null)
	_check("pince du grappin au repos", claw_texture != null)
	_check("fil du grappin disponible", HangarAssets.grabber_wire() != null)
	# Rocket.frame = (niveau - 1) * 2 + 1 : le projectile utilise le PNG HD du
	# niveau ; la flamme des niveaux 2 à 10 est un calque séparé.
	var rocket_art := HangarAssets.rocket_art(3, true)
	var rocket_body := HangarAssets.rocket_art(3, false)
	_check("roquette HD avec flamme séparée", rocket_art != null and rocket_body != null
		and rocket_flame != null
		and rocket_art.get_image().get_data() == rocket_body.get_image().get_data()
		and HangarAssets.rocket_has_flame(3)
		and not HangarAssets.rocket_has_flame(1))
	var rocket_controller := _controller(_catalog_state())
	var rocket_owner := _module_of_type(rocket_controller, 30)
	_check("module roquette en jeu", rocket_owner != null)
	if rocket_owner != null:
		_check("roquette chargée visible au repos", rocket_owner.loaded_rocket_visible())
		rocket_controller.debug_activate_objective()
		rocket_owner.gun.target = rocket_controller.objective
		rocket_owner.gun.angle = -PI / 2.0
		rocket_owner.current_delay = 0
		rocket_owner.current_bullet = 1
		rocket_controller.weapons._shoot(rocket_owner)
		_check("roquette chargée cachée au tir", not rocket_owner.loaded_rocket_visible(),
			"délai %d" % rocket_owner.current_delay)
		rocket_owner.current_delay = int(rocket_owner.delay / 2.0)
		_check("roquette chargée cachée à mi-recharge",
			not rocket_owner.loaded_rocket_visible())
		rocket_owner.current_delay = int(rocket_owner.delay / 2.0) - 1
		_check("roquette chargée réaffichée après mi-recharge",
			rocket_owner.loaded_rocket_visible())
		rocket_owner.current_delay = 0
		var rocket_projectile := GameProjectile.new()
		rocket_projectile.setup_rocket(Vector2.ZERO, 0.0, 6, 3, null, rocket_owner,
			Vector2(800, 600))
		_check("roquette non redimensionnée", is_equal_approx(rocket_projectile.scale, 1.0))
	# Gun.fire : `fire.frame = module.bulletType` sur les deux images de 87.
	_check("feu de bouche pair", is_zero_approx(GameEffect.create_muzzle(
		Vector2.ZERO, 0.0, 5, 2).frame))
	_check("feu de bouche impair", is_equal_approx(GameEffect.create_muzzle(
		Vector2.ZERO, 0.0, 5, 3).frame, 1.0))
	# generateGun met l'enfant `body` à l'échelle autour de son point
	# d'enregistrement (32,32) : l'art du canon reste centré dans la texture à
	# tous les niveaux. Sinon le canon dérive de 9,6 px au niveau 5 et le point
	# de sortie tombe à côté : le feu de bouche flotte devant la tourelle.
	# `shootPoint = right - width / 2` sur le canon dessiné ; avant le correctif
	# d'ancrage, le niveau 5 donnait 31 px (bord de la texture), hors de l'art.
	var laser_gun_l5: Dictionary = {}
	for level in [1, 5, 11]:
		var gun := TextureGenerator.generate_gun(39, 7960, level)
		var gun_image: Image = gun.get("image", null)
		_check("canon laser niveau %d généré" % level, gun_image != null)
		if gun_image == null:
			continue
		_check("point de sortie du canon laser niveau %d" % level,
			is_equal_approx(float(gun.get("shootPoint", -1.0)),
				{1: 13.0, 5: 16.0, 11: 21.0}[level]),
			str(gun.get("shootPoint", "aucun")))
		if level > 1:
			# À faible échelle l'art dissymétrique ne distingue pas les deux
			# ancrages (centre de bbox 30,0 après correctif contre 31,9 avant) ;
			# les niveaux élevés, eux, sont sans ambiguïté (37,5 avant au 5).
			var bounds := _opaque_bounds(gun_image)
			var centre := bounds.get_center()
			var target := Vector2(gun_image.get_width(), gun_image.get_height()) / 2.0
			_check("canon laser niveau %d centré" % level,
				absf(centre.x - target.x) <= 3.0 and absf(centre.y - target.y) <= 3.0,
				"%s vs %s" % [centre, target])
		if level == 5:
			laser_gun_l5 = gun
	if not laser_gun_l5.is_empty():
		var laser_image: Image = laser_gun_l5.get("image")
		var laser_bounds := _opaque_bounds(laser_image)
		# Le feu de bouche doit rester posé sur l'art dessiné, pas au-delà du
		# bord de la texture.
		var muzzle_x := float(laser_image.get_width()) / 2.0 \
			+ float(laser_gun_l5.get("shootPoint", 0.0))
		_check("feu de bouche sur le canon (niveau 5)",
			muzzle_x <= laser_bounds.end.x - 2.0 and muzzle_x >= laser_bounds.get_center().x,
			"feu %.1f, art %.1f..%.1f" % [muzzle_x, laser_bounds.position.x,
				laser_bounds.end.x])
	# La roquette suit la même règle de mise à l'échelle (`body` en 31,16).
	var rockets := 0
	for level in [1, 5, 11, 20]:
		var rocket_texture := HangarAssets.rocket_art(level, false)
		if rocket_texture != null and rocket_texture.get_width() > 64:
			rockets += 1
	_check("roquettes HD aux niveaux 1/5/11/20", rockets == 4, str(rockets))
	var game_font := HangarAssets.font()
	## `HangarAssets.font()` retombe sur la police système si l'import manque :
	## vérifier la ressource réelle, sinon le test des accents passerait à tort.
	_check("police Days One importée", game_font is FontFile
		and str(game_font.resource_path).ends_with("DaysOne-Regular.ttf"),
		str(game_font.resource_path) if game_font != null else "absente")
	var missing := ""
	if game_font != null:
		for c in ["é", "È", "ç", "œ", "à", "ô", "î", "ù", "«", "»", "…", "–", "’"]:
			if not game_font.has_char(c.unicode_at(0)):
				missing += c
	_check("police avec accents français", game_font != null and missing.is_empty(),
		"manquants : %s" % missing)
	var atlas := HangarAssets.texture(26)
	if atlas != null:
		_check("atlas de terrain 8 x 2", atlas.get_width() >= 500 and atlas.get_height() >= 128,
			"%dx%d" % [atlas.get_width(), atlas.get_height()])
	_end()


func _test_hud_scaling() -> void:
	_start("HUD à l'échelle")
	var back_rect := HUD_GEOMETRY.back_rect()
	var image := GAME_HUD_SKIN.back_button_rect(back_rect, false)
	var sizes := [
		{"name": "1280x720", "size": Vector2(1280, 720)},
		{"name": "1920x1080", "size": Vector2(1920, 1080)},
		{"name": "mobile 720x1280", "size": Vector2(720, 1280)},
	]
	for spec in sizes:
		var size: Vector2 = spec["size"]
		var stage := Control.new()
		STAGE_LAYOUT.apply(stage, size)
		var frame := Rect2(stage.position + back_rect.position * stage.scale,
			back_rect.size * stage.scale)
		var drawn := Rect2(stage.position + image.position * stage.scale,
			image.size * stage.scale)
		var screen_rect := Rect2(Vector2.ZERO, size)
		_check("bouton retour dans son cadre à %s" % spec["name"],
			frame.grow(0.01).encloses(drawn)
			and drawn.position.is_equal_approx(frame.position)
			and drawn.size.is_equal_approx(frame.size),
			"image %s / cadre %s" % [drawn, frame])
		_check("cadre retour dans l'écran à %s" % spec["name"],
			screen_rect.grow(0.01).encloses(frame),
			"cadre %s / écran %s" % [frame, screen_rect])
		_check("bouton retour centré à %s" % spec["name"],
			drawn.get_center().is_equal_approx(frame.get_center()),
			"%s / %s" % [drawn.get_center(), frame.get_center()])
		var press_frame := GAME_HUD_SKIN.back_button_rect(back_rect, true)
		var press_image := press_frame
		var pressed := Rect2(stage.position + press_image.position * stage.scale,
			press_image.size * stage.scale)
		_check("image appuyée dans son cadre à %s" % spec["name"],
			frame.grow(0.01).encloses(pressed),
			"image appuyée %s / cadre %s" % [pressed, frame])
		_check("appui plus petit que le survol à %s" % spec["name"],
			pressed.size.x < drawn.size.x and pressed.size.y < drawn.size.y,
			"%s / %s" % [pressed.size, drawn.size])
		stage.free()
		# Même contrôle sur un vrai GameScreen : si `_layout_stage()` cessait
		# d'appliquer StageLayout, le test pur resterait vert.
		var host := Control.new()
		host.size = size
		add_child(host)
		var screen := GameScreen.new()
		host.add_child(screen)
		screen.setup({"state": ShipState.create_default(catalog), "renderMode": true})
		screen.set_process(false)
		await get_tree().process_frame
		await get_tree().process_frame
		var real_stage := screen._stage
		if real_stage == null:
			_check("écran HUD réel à %s" % spec["name"], false, "stage absent")
			host.queue_free()
			await get_tree().process_frame
			continue
		var real_frame := Rect2(real_stage.position + back_rect.position * real_stage.scale,
			back_rect.size * real_stage.scale)
		var real_drawn := Rect2(real_stage.position + image.position * real_stage.scale,
			image.size * real_stage.scale)
		_check("bouton retour réel dans son cadre à %s" % spec["name"],
			real_frame.grow(0.01).encloses(real_drawn),
			"image %s / cadre %s" % [real_drawn, real_frame])
		var real_press_frame := GAME_HUD_SKIN.back_button_rect(back_rect, true)
		var real_press_image := real_press_frame
		var real_pressed := Rect2(
			real_stage.position + real_press_image.position * real_stage.scale,
			real_press_image.size * real_stage.scale)
		_check("image appuyée réelle dans son cadre à %s" % spec["name"],
			real_frame.grow(0.01).encloses(real_pressed),
			"image appuyée %s / cadre %s" % [real_pressed, real_frame])
		var motion := InputEventMouseMotion.new()
		motion.position = real_frame.get_center()
		screen._gui_input(motion)
		_check("survol retour réel à %s" % spec["name"],
			screen._ui_hover == "back", screen._ui_hover)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = real_frame.get_center()
		screen._gui_input(click)
		_check("clic retour réel à %s" % spec["name"],
			screen._leaving and not screen._paused,
			"leaving=%s paused=%s" % [screen._leaving, screen._paused])
		host.queue_free()
		await get_tree().process_frame
	# Mobile 20:9 : largeur logique étendue, échelle uniforme, HUD ancré aux
	# bords réels du stage et bouton retour cliquable à sa position dessinée.
	STAGE_LAYOUT.force_fill_width = true
	var wide_host := Control.new()
	wide_host.size = Vector2(2400, 1080)
	add_child(wide_host)
	var wide_screen := GameScreen.new()
	wide_host.add_child(wide_screen)
	wide_screen.setup({"state": ShipState.create_default(catalog), "renderMode": true})
	wide_screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var wide_stage := wide_screen._stage
	var wide_info := wide_screen.debug_render_info()
	var wide_logical: Array = wide_info["stageLogical"]
	var wide_scale: Array = wide_info["stageScale"]
	_check("mobile 20:9 : stage étendu sans étirement",
		wide_stage != null
		and is_equal_approx(float(wide_logical[0]), 2400.0 / 2.25)
		and is_equal_approx(float(wide_logical[1]), 480.0)
		and is_equal_approx(float(wide_scale[0]), float(wide_scale[1]))
		and is_equal_approx(float(wide_scale[0]), 2.25),
		"%s / %s" % [str(wide_logical), str(wide_scale)])
	if wide_stage != null:
		var wide_back: Rect2 = wide_screen.ui.back_rect()
		var wide_frame := Rect2(wide_stage.position + wide_back.position * wide_stage.scale,
			wide_back.size * wide_stage.scale)
		var wide_screen_rect := Rect2(Vector2.ZERO, Vector2(2400, 1080))
		_check("mobile 20:9 : bouton retour ancré au bord droit",
			wide_screen_rect.grow(0.01).encloses(wide_frame)
			and wide_back.end.x <= float(wide_logical[0]) - 4.0
			and wide_back.position.x > 820.0,
			"%s / %s" % [wide_back, str(wide_logical)])
		var wide_ok: Rect2 = wide_screen.ui.win_ok_rect()
		var wide_gutter := (float(wide_logical[0]) - 820.0) * 0.5
		_check("mobile 20:9 : bouton OK centré sur le panneau",
			is_equal_approx(wide_ok.get_center().x,
				GameUI.WIN_OK_RECT.get_center().x + wide_gutter),
			str(wide_ok))
		var wide_motion := InputEventMouseMotion.new()
		wide_motion.position = wide_frame.get_center()
		wide_screen._gui_input(wide_motion)
		_check("mobile 20:9 : survol retour réel",
			wide_screen._ui_hover == "back", wide_screen._ui_hover)
		var wide_click := InputEventMouseButton.new()
		wide_click.button_index = MOUSE_BUTTON_LEFT
		wide_click.pressed = true
		wide_click.position = wide_frame.get_center()
		wide_screen._gui_input(wide_click)
		_check("mobile 20:9 : clic retour réel",
			wide_screen._leaving and not wide_screen._paused,
			"leaving=%s paused=%s" % [wide_screen._leaving, wide_screen._paused])
	wide_host.queue_free()
	await get_tree().process_frame
	# Mobile 21:9 : largeur logique 1120, HUD ancré aux bords réels.
	var ultra_host := Control.new()
	ultra_host.size = Vector2(2520, 1080)
	add_child(ultra_host)
	var ultra_screen := GameScreen.new()
	ultra_host.add_child(ultra_screen)
	ultra_screen.setup({"state": ShipState.create_default(catalog), "renderMode": true})
	ultra_screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var ultra_stage := ultra_screen._stage
	var ultra_info := ultra_screen.debug_render_info()
	var ultra_logical: Array = ultra_info["stageLogical"]
	var ultra_scale: Array = ultra_info["stageScale"]
	_check("mobile 21:9 : stage étendu sans étirement",
		ultra_stage != null
		and is_equal_approx(float(ultra_logical[0]), 2520.0 / 2.25)
		and is_equal_approx(float(ultra_logical[1]), 480.0)
		and is_equal_approx(float(ultra_scale[0]), float(ultra_scale[1]))
		and is_equal_approx(float(ultra_scale[0]), 2.25),
		"%s / %s" % [str(ultra_logical), str(ultra_scale)])
	if ultra_stage != null:
		var ultra_back: Rect2 = ultra_screen.ui.back_rect()
		var ultra_frame := Rect2(ultra_stage.position + ultra_back.position * ultra_stage.scale,
			ultra_back.size * ultra_stage.scale)
		var ultra_screen_rect := Rect2(Vector2.ZERO, Vector2(2520, 1080))
		_check("mobile 21:9 : bouton retour ancré au bord droit",
			ultra_screen_rect.grow(0.01).encloses(ultra_frame)
			and ultra_back.end.x <= float(ultra_logical[0]) - 4.0
			and ultra_back.position.x > 820.0,
			"%s / %s" % [ultra_back, str(ultra_logical)])
		var ultra_ok: Rect2 = ultra_screen.ui.win_ok_rect()
		var ultra_gutter := (float(ultra_logical[0]) - 820.0) * 0.5
		_check("mobile 21:9 : bouton OK centré sur le panneau",
			is_equal_approx(ultra_ok.get_center().x,
				GameUI.WIN_OK_RECT.get_center().x + ultra_gutter),
			str(ultra_ok))
		var ultra_click := InputEventMouseButton.new()
		ultra_click.button_index = MOUSE_BUTTON_LEFT
		ultra_click.pressed = true
		ultra_click.position = ultra_frame.get_center()
		ultra_screen._gui_input(ultra_click)
		_check("mobile 21:9 : clic retour réel",
			ultra_screen._leaving and not ultra_screen._paused,
			"leaving=%s paused=%s" % [ultra_screen._leaving, ultra_screen._paused])
	ultra_host.queue_free()
	await get_tree().process_frame
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_world_resolution() -> void:
	## Le monde doit suivre l'échelle réelle du stage, sans agrandissement : natif
	## en 1080p, 1440p et 4K pour la campagne comme pour la Faille. Le test monte
	## un vrai GameScreen, car `setup()` doit recalculer la taille après avoir
	## appris le mode et la configuration d'affichage.
	_start("résolution du monde")
	var catalog := ModuleCatalog.new()
	var specs := [
		{"name": "campagne 1920 x 1080", "size": Vector2(1920, 1080),
			"farm": false, "world": Vector2i(1920, 1080), "cap": 5.0},
		{"name": "Faille 1920 x 1080", "size": Vector2(1920, 1080),
			"farm": true, "world": Vector2i(1920, 1080), "cap": 5.0},
		{"name": "campagne 2560 x 1440", "size": Vector2(2560, 1440),
			"farm": false, "world": Vector2i(2560, 1440), "cap": 5.0},
		{"name": "Faille 2560 x 1440", "size": Vector2(2560, 1440),
			"farm": true, "world": Vector2i(2560, 1440), "cap": 5.0},
		{"name": "campagne 3840 x 2160", "size": Vector2(3840, 2160),
			"farm": false, "world": Vector2i(3840, 2160), "cap": 5.0},
		{"name": "Faille 3840 x 2160", "size": Vector2(3840, 2160),
			"farm": true, "world": Vector2i(3840, 2160), "cap": 5.0},
		{"name": "campagne mobile 20:9", "size": Vector2(2400, 1080),
			"farm": false, "world": Vector2i(2400, 1080), "cap": 5.0,
			"fill": true, "logical": 2400.0 / 2.25},
		{"name": "Faille mobile 20:9", "size": Vector2(2400, 1080),
			"farm": true, "world": Vector2i(2400, 1080), "cap": 5.0,
			"fill": true, "logical": 2400.0 / 2.25},
		{"name": "campagne mobile 21:9", "size": Vector2(2520, 1080),
			"farm": false, "world": Vector2i(2520, 1080), "cap": 5.0,
			"fill": true, "logical": 2520.0 / 2.25},
		{"name": "Faille mobile 21:9", "size": Vector2(2520, 1080),
			"farm": true, "world": Vector2i(2520, 1080), "cap": 5.0,
			"fill": true, "logical": 2520.0 / 2.25},
	]
	for spec in specs:
		STAGE_LAYOUT.force_fill_width = bool(spec.get("fill", false))
		var host := Control.new()
		host.size = spec["size"]
		add_child(host)
		var screen := GameScreen.new()
		host.add_child(screen)
		var params := {"state": ShipState.create_demo(catalog), "renderMode": true}
		if bool(spec["farm"]):
			params["farm"] = true
			params["farmSeed"] = 12345
		screen.setup(params)
		screen.set_process(false)
		await get_tree().process_frame
		await get_tree().process_frame
		var info := screen.debug_render_info()
		var world: Array = info["worldSize"]
		var world_size := Vector2i(int(world[0]), int(world[1]))
		_check("%s : monde %s" % [spec["name"], spec["world"]],
			world_size == spec["world"], str(world_size))
		_check("%s : plafond %.1f" % [spec["name"], spec["cap"]],
			is_equal_approx(float(info["worldScaleCap"]), float(spec["cap"])),
			str(info["worldScaleCap"]))
		var logical: Array = info["stageLogical"]
		var expected_logical := float(spec.get("logical", 820.0))
		var gutter := maxf(0.0, (expected_logical - 820.0) * 0.5)
		_check("%s : largeur logique %.2f" % [spec["name"], expected_logical],
			is_equal_approx(float(logical[0]), expected_logical)
			and is_equal_approx(float(logical[1]), 480.0)
			and is_equal_approx(float(info["worldGutter"]), gutter)
			and screen.view != null
			and is_equal_approx(screen.view.backdrop_margin, gutter)
			and is_equal_approx(screen.view.position.x, gutter),
			"%s / %s" % [str(logical), str(info["worldGutter"])])
		host.queue_free()
		await get_tree().process_frame
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_wide_panels() -> void:
	## Mobile 20:9 : panneaux de fin, cartes de récompense, extraction Faille et
	## alertes de bord dans le stage étendu (repère décalé du cadre 820).
	_start("panneaux étendus 20:9")
	STAGE_LAYOUT.force_fill_width = true
	var logical := Vector2(2400.0 / 2.25, 480.0)
	var gutter := (logical.x - 820.0) * 0.5
	var wide_save := "user://game_wide_panels_test.json"
	# Campagne : deux cartes de récompense centrées sur le panneau.
	var host := Control.new()
	host.size = Vector2(2400, 1080)
	add_child(host)
	var screen := GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": _default_state(), "renderMode": true, "savePath": wide_save})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller == null:
		_check("écran campagne 20:9 prêt", false, "contrôleur absent")
	else:
		# Joystick fixe dessiné et touché dans le même repère, même avec
		# gouttière 20:9 et repli du HUD dans une zone sûre à encoche.
		screen.controller.apply_touch_settings({"touchMode": "fixed", "leftHanded": false,
			"anchorSlot": 0, "scale": 0.8, "opacity": 1.0, "sensitivity": 1.0})
		screen.set("_forced_safe_local", Rect2(96, 12, 2400 - 192, 1080 - 24))
		screen.call("_layout_stage")
		var drawn_base: Vector2 = screen.call("joystick_base_overlay_position") as Vector2
		var base_stage: Vector2 = screen.call("_to_stage", drawn_base) as Vector2
		var base_playfield: Vector2 = screen.call("_playfield_position", base_stage) as Vector2
		var expected_base := screen.controller.stick_center()
		_check("joystick fixe 20:9 zone sûre : base dessinée sur la zone tactile",
			base_playfield.is_equal_approx(expected_base)
			and screen.controller.inside_fixed_stick_zone(base_playfield),
			"%s / attendu %s" % [base_playfield, expected_base])
		var engaged: bool = screen.call("_begin_pointer", base_stage, true, true)
		_check("joystick fixe 20:9 zone sûre : toucher la base dessinée l'engage",
			engaged and screen.controller.joystick_active
			and screen.controller.joystick_origin.is_equal_approx(expected_base),
			str(screen.controller.joystick_origin))
		screen.call("_end_pointer", base_stage, true)
		screen.set("_forced_safe_local", Rect2())
		screen.call("_layout_stage")
		screen.controller.apply_touch_settings({})
		screen.controller.environment.resources.clear()
		screen.controller.state.win()
		var options: Array = screen.get("_reward_options")
		_check("campagne 20:9 : deux cartes proposées", options.size() == 2, str(options.size()))
		if options.size() == 2:
			var card_left: Rect2 = screen.ui.reward_card_screen_rect(0, 2)
			var card_right: Rect2 = screen.ui.reward_card_screen_rect(1, 2)
			var base_left := GameUI.reward_card_rect(0, 2)
			var base_right := GameUI.reward_card_rect(1, 2)
			_check("campagne 20:9 : cartes décalées avec le panneau",
				is_equal_approx(card_left.position.x, base_left.position.x + gutter)
				and is_equal_approx(card_right.position.x, base_right.position.x + gutter)
				and card_left.position.x >= 0.0 and card_right.end.x <= logical.x,
				"%s / %s" % [card_left, card_right])
			screen._update_ui_hover(card_right.get_center())
			_check("campagne 20:9 : survol carte droite",
				str(screen.get("_ui_hover")) == "reward:1", str(screen.get("_ui_hover")))
			screen._update_ui_hover(card_left.get_center())
			_check("campagne 20:9 : survol carte gauche",
				str(screen.get("_ui_hover")) == "reward:0", str(screen.get("_ui_hover")))
			screen._begin_pointer(card_right.get_center())
			_check("campagne 20:9 : clic carte droite sélectionne sans dépenser",
				not bool(screen.get("_outcome_claimed"))
				and int(screen.ui.reward_selected) == 1
				and screen.controller.ship.source_state.pending_reward.has("crystals"),
				"sélection %d / réclamé %s" % [int(screen.ui.reward_selected),
					str(screen.get("_outcome_claimed"))])
			screen._begin_pointer(screen._win_ok_rect().get_center())
			_check("campagne 20:9 : confirmation réclame la récompense",
				bool(screen.get("_outcome_claimed")), "récompense non réclamée")
	host.queue_free()
	await get_tree().process_frame
	# Faille : extraction, légende, bouton de fin et alertes de bord.
	host = Control.new()
	host.size = Vector2(2400, 1080)
	add_child(host)
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": ShipState.create_demo(catalog), "renderMode": true,
		"savePath": wide_save, "farm": true, "farmSeed": 12345})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller == null or screen.controller.enemies == null \
			or screen.controller.enemies.farm == null:
		_check("écran Faille 20:9 prêt", false, "Faille absente")
	else:
		var farm = screen.controller.enemies.farm
		farm.phase = "active"
		farm.wave = 1
		farm.timer = 60.0
		var back: Rect2 = screen.ui.back_rect()
		var caption: Rect2 = screen.ui.farm_extract_caption_screen_rect()
		_check("Faille 20:9 : légende d'extraction près du bouton",
			caption.position.x >= 0.0 and caption.end.x <= back.position.x
			and not caption.intersects(back) and back.end.x <= logical.x,
			"%s / %s" % [caption, back])
		screen._update_ui_hover(back.get_center())
		_check("Faille 20:9 : survol extraction",
			str(screen.get("_ui_hover")) == "farm_extract", str(screen.get("_ui_hover")))
		screen._begin_pointer(back.get_center())
		_check("Faille 20:9 : premier clic demande confirmation",
			int(screen.get("_farm_confirm_frames")) > 0 and screen.ui.farm_confirm)
		screen._begin_pointer(back.get_center())
		_check("Faille 20:9 : second clic extrait",
			screen.controller.state.is_finished()
			and not screen.controller.farm_result.is_empty(),
			str(screen.controller.farm_result))
		var ok_rect: Rect2 = screen.ui.win_ok_rect()
		var farm_ok := GameUI.farm_ok_rect()
		_check("Faille : bouton OK centré dans le panneau 820x480",
			is_equal_approx(farm_ok.get_center().x,
				GameUI.WIN_PANEL_RECT.get_center().x)
			and GameUI.WIN_PANEL_RECT.encloses(farm_ok),
			"%s / %s" % [farm_ok, GameUI.WIN_PANEL_RECT])
		_check("Faille 20:9 : bouton OK centré dans le panneau",
			is_equal_approx(ok_rect.get_center().x,
				GameUI.WIN_PANEL_RECT.get_center().x + gutter)
			and ok_rect.size.is_equal_approx(farm_ok.size)
			and is_equal_approx(ok_rect.position.x, farm_ok.position.x + gutter),
			"%s / %s" % [ok_rect, GameUI.WIN_PANEL_RECT])
		var farm_canvas := HudDrawRecorder.new()
		screen.ui.set("draw_target", farm_canvas)
		screen.ui.call("_draw")
		screen.ui.set("draw_target", null)
		var drawn_ok := false
		for entry in farm_canvas.rects:
			if (entry["rect"] as Rect2).is_equal_approx(ok_rect):
				drawn_ok = true
				break
		_check("Faille 20:9 : bouton OK dessiné à sa zone cliquable",
			drawn_ok, "%s absent de %d rectangles" % [ok_rect, farm_canvas.rects.size()])
		screen._update_ui_hover(ok_rect.get_center())
		_check("Faille 20:9 : survol bouton de fin",
			str(screen.get("_ui_hover")) == "end", str(screen.get("_ui_hover")))
		screen._begin_pointer(ok_rect.get_center())
		_check("Faille 20:9 : clic bouton de fin quitte",
			bool(screen.get("_leaving")), "sortie non déclenchée")
		# Alertes de bord : fenêtre visible centrée dans le stage étendu.
		var camera: Vector2 = screen.controller.camera
		var profile := {"id": "audit_wide", "bounds": 12.0, "hpBase": 1,
			"role": "alien", "size": 1}
		var above := EnemyAlien.new()
		above.setup_from_profile(profile, camera + Vector2(410, -40), 1)
		screen.controller.enemies.enemies.append(above)
		var alerts := FARM_ALERTS.collect(screen.controller, logical, Vector2(gutter, 0.0))
		var top_entry: Dictionary = alerts["top"]
		var anchor := FARM_ALERTS.alert_anchor("top", top_entry, logical, 120.0)
		var bottom_anchor := FARM_ALERTS.alert_anchor("bottom", top_entry, logical, 120.0, back)
		_check("Faille 20:9 : alerte haute centrée sur le stage",
			int(top_entry["enemies"]) == 1
			and absf(anchor.x - logical.x * 0.5) <= 80.0
			and is_equal_approx(anchor.y, 112.0),
			"%s / %s" % [str(top_entry), str(anchor)])
		_check("Faille 20:9 : alerte basse avant le bouton retour",
			bottom_anchor.x + 60.0 < back.position.x
			and bottom_anchor.x >= logical.x * 0.5 - 180.0,
			"%s / %s" % [str(bottom_anchor), str(back)])
	host.queue_free()
	await get_tree().process_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(wide_save + suffix))
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_reward_navigation() -> void:
	## Panneaux de fin : flèches/stick/croix choisissent une carte, Entrée ou A
	## valident ; la souris garde le survol et ne laisse pas un focus clavier.
	_start("navigation des récompenses")
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	var state := _default_state()
	var screen := GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("écran de récompense prêt", screen.controller != null)
	if screen.controller == null:
		host.queue_free()
		await get_tree().process_frame
		_end()
		return
	# B reprend la pause même quand le bouton Continuer a le focus.
	screen.handle_app_pause()
	_check("pause ouverte avec focus sur Continuer",
		bool(screen.get("_paused"))
		and get_viewport().gui_get_focus_owner() == screen.get("_pause_resume"))
	get_viewport().push_input(_nav_joy_button(JOY_BUTTON_B))
	await get_tree().process_frame
	_check("B reprend la pause", not bool(screen.get("_paused"))
		and get_viewport().gui_get_focus_owner() == screen)
	screen.controller.environment.resources.clear()
	screen.controller.state.win()
	var options: Array = screen.get("_reward_options")
	_check("deux cartes proposées", options.size() == 2, str(options.size()))
	if options.size() != 2:
		host.queue_free()
		await get_tree().process_frame
		_end()
		return
	_check("aucun focus clavier avant la saisie",
		str(screen.get("_ui_hover")) == "" and int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_key(KEY_RIGHT, true))
	_check("écho clavier ignoré", int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_key(KEY_RIGHT))
	_check("flèche droite sélectionne la seconde carte",
		int(screen.get("_reward_focus")) == 1 and str(screen.get("_ui_hover")) == "reward:1")
	var second_center := screen.ui.reward_button_center(1, 2)
	var second_button: Rect2 = WIN_PANEL.defaults().slots[1]["button"]
	_check("surbrillance sur le bouton de la seconde carte",
		screen.ui.mouse_position.is_equal_approx(second_center)
		and second_center.is_equal_approx(second_button.get_center())
		and GameUI.reward_button_rect(1, 2) == second_button
		and second_button.has_point(screen.ui.mouse_position)
		and str(screen.get("_ui_hover")) == "reward:1",
		"%s / %s" % [screen.ui.mouse_position, second_center])
	screen._gui_input(_nav_key(KEY_LEFT))
	_check("flèche gauche revient à la première carte", int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 1.0))
	_check("stick droit sélectionne la seconde carte", int(screen.get("_reward_focus")) == 1)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 0.9))
	_check("stick maintenu ne répète pas", int(screen.get("_reward_focus")) == 1)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 0.0))
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, -1.0))
	_check("stick gauche revient à la première carte", int(screen.get("_reward_focus")) == 0)
	screen._gui_input(_nav_joy_axis(JOY_AXIS_LEFT_X, 0.0))
	var chosen: Dictionary = options[1]
	screen._gui_input(_nav_joy_button(JOY_BUTTON_DPAD_RIGHT))
	_check("croix droite sélectionne la seconde carte", int(screen.get("_reward_focus")) == 1)
	screen._gui_input(_nav_joy_button(JOY_BUTTON_A, false))
	_check("relâchement A sans validation", not bool(screen.get("_outcome_claimed")))
	screen._gui_input(_nav_joy_button(JOY_BUTTON_A))
	_check("A sélectionne la seconde carte et déplace le focus sur CONFIRMER",
		not bool(screen.get("_outcome_claimed"))
		and bool(screen.get("_confirm_focused"))
		and int(screen.ui.reward_selected) == 1
		and str(screen.get("_ui_hover")) == "confirm",
		"focus %s / sélection %d" % [str(screen.get("_ui_hover")),
			int(screen.ui.reward_selected)])
	screen._gui_input(_nav_joy_button(JOY_BUTTON_A))
	_check("A confirme la carte sélectionnée", bool(screen.get("_outcome_claimed")))
	_check("récompense de la seconde carte créditée",
		ProgressRules.is_unlocked(screen.controller.ship.source_state,
			int(chosen["type"]), int(chosen["level"])))
	host.queue_free()
	await get_tree().process_frame
	# Deuxième écran : la souris ne laisse pas de focus clavier et Entrée valide
	# la première carte par défaut.
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	state = _default_state()
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller != null:
		screen.controller.environment.resources.clear()
		screen.controller.state.win()
		var options_default: Array = screen.get("_reward_options")
		if options_default.size() == 2:
			var motion := InputEventMouseMotion.new()
			motion.position = GameUI.reward_card_rect(1, 2).get_center()
			screen._gui_input(motion)
			_check("souris seule : pas de focus clavier",
				int(screen.get("_reward_focus")) == 0
				and str(screen.get("_ui_hover")) == "reward:1")
			var touch := InputEventScreenTouch.new()
			touch.pressed = true
			touch.position = Vector2(20, 20)
			screen._gui_input(touch)
			_check("toucher hors bouton efface la surbrillance",
				int(screen.get("_reward_focus")) == 0
				and str(screen.get("_ui_hover")) == ""
				and screen.ui.mouse_position.is_equal_approx(
					screen._to_stage(Vector2(20, 20))))
			screen._gui_input(_nav_key(KEY_ENTER, true))
			_check("Entrée en écho ignorée", not bool(screen.get("_outcome_claimed")))
			screen._gui_input(_nav_key(KEY_ENTER))
			_check("Entrée sélectionne la première carte et prépare la confirmation",
				not bool(screen.get("_outcome_claimed"))
				and bool(screen.get("_confirm_focused"))
				and int(screen.ui.reward_selected) == 0
				and str(screen.get("_ui_hover")) == "confirm",
				"focus %s" % str(screen.get("_ui_hover")))
			screen._gui_input(_nav_key(KEY_ENTER))
			var first: Dictionary = options_default[0]
			_check("Entrée confirme la première carte par défaut",
				bool(screen.get("_outcome_claimed"))
				and ProgressRules.is_unlocked(screen.controller.ship.source_state,
					int(first["type"]), int(first["level"])))
		else:
			_check("second écran à deux cartes", false, str(options_default.size()))
	else:
		_check("second écran prêt", false)
	host.queue_free()
	await get_tree().process_frame
	# Défaite : le bouton OK unique se valide aussi au joypad.
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	state = _default_state()
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller != null:
		var nav_save := "user://game_nav_focus_test.json"
		screen.set("_save_path", nav_save)
		screen.set("_render_mode", false)
		screen.controller.state.lose("test_navigation")
		await get_tree().process_frame
		_check("défaite : focus rendu au panneau de fin",
			get_viewport().gui_get_focus_owner() == screen)
		screen.set("_render_mode", true)
		screen._gui_input(_nav_joy_button(JOY_BUTTON_A))
		_check("défaite : A valide le bouton OK",
			bool(screen.get("_leaving"))
			and screen.ui.mouse_position.is_equal_approx(GameUI.WIN_OK_RECT.get_center())
			and str(screen.get("_ui_hover")) == "end")
		for suffix in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(nav_save + suffix))
	else:
		_check("écran de défaite prêt", false)
	host.queue_free()
	await get_tree().process_frame
	# B en vol fait la même action qu'Échap.
	host = Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	add_child(host)
	state = _default_state()
	screen = GameScreen.new()
	host.add_child(screen)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if screen.controller != null:
		screen.grab_focus()
		get_viewport().push_input(_nav_joy_button(JOY_BUTTON_B))
		_check("B en vol quitte la partie", bool(screen.get("_leaving")))
	else:
		_check("écran de vol prêt", false)
	host.queue_free()
	await get_tree().process_frame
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


func _test_render_golden_metric() -> void:
	## La métrique de la comparaison pixel est le seul endroit où un zéro
	## constant désactiverait la protection sans bruit : on la contrôle ici.
	_start("comparaison pixel des captures")
	var base := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	base.fill(Color8(51, 102, 153, 255))
	var same := base.duplicate() as Image
	_check("images identiques sans écart",
		GAME_GOLDEN._changed_pixels(base, same) == 0)
	var over := base.duplicate() as Image
	over.set_pixel(1, 0, Color8(68, 102, 153, 255))
	_check("écart de 17 détecté",
		GAME_GOLDEN._changed_pixels(base, over) == 1)
	var edge := base.duplicate() as Image
	edge.set_pixel(1, 0, Color8(67, 102, 153, 255))
	_check("écart de 16 ignoré",
		GAME_GOLDEN._changed_pixels(base, edge) == 0)
	var alpha := base.duplicate() as Image
	alpha.set_pixel(0, 0, Color8(51, 102, 153, 128))
	_check("alpha ignoré", GAME_GOLDEN._changed_pixels(base, alpha) == 0)
	_end()


func _test_hd_turret_l1_model() -> void:
	_start("tourelle laser niveau 1 HD")
	var texture := HangarAssets.hd_turret_art_texture(15, 1)
	_check("modèle HD chargé", texture != null)
	if texture == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_art_metrics(15, 1)
	var used: Rect2 = metrics.get("used", Rect2())
	var scale_value := float(metrics.get("scale", 0.0))
	var layer_offset: Vector2 = metrics.get("layerOffset", Vector2.ZERO)
	var visible_width := float(used.size.x) * scale_value
	_check("largeur du modèle calée sur la cellule",
		visible_width >= 59.5 and visible_width <= 60.5, "%.2f px" % visible_width)
	var pivot: Vector2 = metrics.get("pivot", Vector2.ZERO)
	_check("pivot au centre du carter HD",
		absf(pivot.x - 196.0) <= 1.0 and absf(layer_offset.y) < 0.5,
		"pivot %s / offset %s" % [pivot, layer_offset])
	_check("dépassement avant et arrière du canon HD",
		float(metrics.get("muzzle", 0.0)) >= 45.5
		and float(metrics.get("muzzle", 0.0)) <= 46.5
		and float(metrics.get("rear", 0.0)) >= -14.5
		and float(metrics.get("rear", 0.0)) <= -13.5,
		"bouche %.2f / arrière %.2f" % [metrics.get("muzzle", 0.0),
			metrics.get("rear", 0.0)])
	var level1 := catalog.make_module(15, 1)
	var hd_layer: Dictionary = {}
	for value in HangarAssets.module_layers(level1, level1.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			hd_layer = layer
	_check("tourelle HD dans les couches", not hd_layer.is_empty())
	_check("texture HD utilisée par le niveau 1",
		hd_layer.get("texture", null) == texture)
	_check("position de la tourelle HD",
		(hd_layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(layer_offset)
		and (hd_layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
			Vector2.ONE * scale_value),
		"%s / %s" % [hd_layer.get("offset", Vector2.ZERO),
			hd_layer.get("scale", Vector2.ONE)])
	# Le bout du canon est le bord droit des pixels opaques, projeté depuis le
	# pivot. C'est ce point que le feu de bouche et le projectile doivent viser.
	var art_muzzle := layer_offset.x \
		+ (used.end.x - float(texture.get_width()) / 2.0) * scale_value
	var metric_muzzle := float(metrics.get("muzzle", -1.0))
	_check("bouche mesurée sur l'art",
		is_equal_approx(art_muzzle, metric_muzzle),
		"%.2f / %.2f" % [art_muzzle, metric_muzzle])
	# Mesure indépendante : bord droit des pixels réellement visibles, sans
	# réutiliser le rectangle `used` ni l'algorithme des métriques.
	var image := texture.get_image()
	var right_edge := -1
	if image != null:
		for x in range(image.get_width() - 1, -1, -1):
			for y in range(image.get_height()):
				if image.get_pixel(x, y).a > 0.05:
					right_edge = x
					break
			if right_edge >= 0:
				break
	var measured_edge := layer_offset.x \
		+ (float(right_edge) + 0.5 - float(texture.get_width()) / 2.0) * scale_value
	_check("bouche au bord visible indépendant",
		right_edge > 0 and absf(measured_edge - metric_muzzle) <= 0.6,
		"bord %d, %.2f / %.2f" % [right_edge, measured_edge, metric_muzzle])
	var runtime := _runtime_module(level1)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	_check("point de sortie du canon HD",
		is_equal_approx(runtime.gun.shoot_point, metric_muzzle),
		"%.2f" % runtime.gun.shoot_point)
	var muzzle := runtime.gun.muzzle_position()
	_check("bouche au bout du canon HD",
		muzzle.is_equal_approx(Vector2(120, 200 - metric_muzzle)), str(muzzle))
	_check("feu de bouche devant le canon HD",
		runtime.gun.flash_position().is_equal_approx(
			muzzle + Vector2(0, -GameGun.FLASH_OFFSET)),
		str(runtime.gun.flash_position()))
	# Le Laser fournit désormais ses dix niveaux : les cinq PNG 1344 x 756
	# remplacent les canons générés aux niveaux 6 à 10.
	for level in [6, 7, 8, 9, 10]:
		var other := catalog.make_module(15, level)
		var other_texture: Texture2D = null
		for value in HangarAssets.module_layers(other, other.level):
			var layer := value as Dictionary
			if bool(layer.get("weapon", false)):
				other_texture = layer.get("texture", null)
		var hd_texture := HangarAssets.hd_turret_art_texture(15, level)
		var other_metrics := HangarAssets.hd_turret_art_metrics(15, level)
		_check("laser niveau %d HD chargé" % level,
			other_texture != null and other_texture == hd_texture
			and hd_texture != texture,
			"niveau %d / module %s" % [level, "absent" if other == null else "ok"])
		_check("laser niveau %d : chemin fourni" % level,
			HangarAssets.hd_turret_art_path(15, level) \
				== "res://assets/sprites/laser%d.png" % level)
		_check("laser niveau %d : gabarit 60 px et bouche 46 px" % level,
			not other_metrics.is_empty()
			and is_equal_approx(float(other_metrics.get("visibleWidth", 0.0)), 60.0)
			and is_equal_approx(float(other_metrics.get("muzzle", 0.0)), 46.0)
			and float(other_metrics.get("rear", 0.0)) >= -14.5
			and float(other_metrics.get("rear", 0.0)) <= -13.5,
			str(other_metrics))
	var rifle_texture: Texture2D = null
	for value in HangarAssets.module_layers(catalog.make_module(10, 1), 1):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			rifle_texture = layer.get("texture", null)
	var rifle_art := HangarAssets.hd_turret_art_texture(10, 1)
	_check("riffle a son propre art HD",
		rifle_texture != null and rifle_texture != texture and rifle_texture == rifle_art
		and HangarAssets.hd_turret_art_path(10, 1) == "res://assets/sprites/riffle1.png")
	# Les autres armes gardent leur canon généré : la roquette n'utilise pas
	# les PNG fournis au Riffle et au Laser.
	var rocket_texture: Texture2D = null
	for value in HangarAssets.module_layers(catalog.make_module(30, 1), 1):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			rocket_texture = layer.get("texture", null)
	_check("autres armes inchangées",
		rocket_texture != null and rocket_texture != texture)
	# Tir réel : le LASER HD ne reprend pas le pré-roulement de trois pas de
	# Bullet.as. Après le premier pas de simulation, la queue du trait doit
	# tomber sur la bouche du canon ; on la mesure depuis la position et la
	# demi-longueur réelles du projectile, pas depuis une constante de test.
	var state := _default_state()
	state.add_module(15, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser niveau 1 en jeu", laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.angle = -PI / 2.0
		laser.gun.target = controller.objective
		var origin := laser.gun.muzzle_position()
		controller.weapons._shoot(laser)
		_check("tir HD émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile HD créé", projectile != null)
		if projectile != null:
			_check("orientation du tir HD",
				projectile.velocity.is_equal_approx(Vector2(0, -10.0)),
				str(projectile.velocity))
			var half_length := GameProjectile.laser_beam_half_length(
				projectile.scale, projectile.stretch)
			var direction := projectile.velocity.normalized()
			var spawn_tail := projectile.position - direction * half_length
			# La création compense le premier pas : à cet instant la queue est
			# encore un pas en arrière, puis le pas suivant la pose sur la bouche.
			var expected_spawn_tail := origin - direction * projectile.velocity.length()
			_check("pré-avance du trait pour le premier pas",
				spawn_tail.distance_to(expected_spawn_tail) <= 0.1,
				"queue %s / attendu %s" % [spawn_tail, expected_spawn_tail])
			# Le contrôleur simule un pas juste après la création : c'est cet
			# état qui est dessiné à l'écran.
			controller.projectiles.update([], [])
			var tail := projectile.position - direction * half_length
			_check("queue du laser sur la bouche HD",
				tail.distance_to(origin) <= 0.1,
				"queue %s / bouche %s" % [tail, origin])
	# Les niveaux 6 à 10 ne passent plus par ce tir de balle : ils chargent
	# leur canon puis créent un faisceau continu.
	for other_level in [6, 10]:
		var other_module := catalog.make_module(15, other_level)
		var other_laser := _runtime_module(other_module)
		_check("laser niveau %d passe au faisceau chargé" % other_level,
			other_laser.uses_charged_laser()
			and other_laser.charged_laser_beam_frames() > 0)
	_end()


func _test_aliengun_l1_model() -> void:
	## Complète la boucle des cinq niveaux : géométrie de la texture importée
	## (chemin d'export) et tir réel du niveau 1, dont la balle naît sur la
	## bouche du PNG.
	_start("tourelle ALIENGUN niveau 1 HD")
	var module := catalog.make_module(35, 1)
	_check("ALIENGUN niveau 1 : art HD",
		module != null and HangarAssets.uses_hd_turret_art(module))
	if module == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_override_metrics(module)
	var muzzle := float(metrics.get("muzzle", 0.0))
	var runtime := _runtime_module(module)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	var muzzle_position := runtime.gun.muzzle_position()
	_check("ALIENGUN niveau 1 : bouche au bout du canon",
		muzzle_position.is_equal_approx(runtime.position + Vector2(0, -muzzle)),
		str(muzzle_position))
	# Tir réel : l'ALIENGUN tire des balles, pas des traits, et la balle naît
	# sur la bouche mesurée (aucune pré-avance comme pour le Laser HD).
	var state := _default_state()
	state.add_module(35, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var alien := _module_of_type(controller, 35)
	_check("ALIENGUN niveau 1 en jeu", alien != null)
	if alien != null:
		controller.debug_activate_objective()
		controller.objective.position = alien.position + Vector2(0, -120)
		controller.objective.active = true
		alien.current_delay = 0
		alien.current_bullet = 1
		alien.gun.angle = -PI / 2.0
		alien.gun.target = controller.objective
		var origin := alien.gun.muzzle_position()
		controller.weapons._shoot(alien)
		_check("tir ALIENGUN émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile ALIENGUN créé", projectile != null)
		if projectile != null:
			_check("balle ALIENGUN née sur la bouche",
				projectile.position.distance_to(origin) <= 0.6,
				"%s / %s" % [projectile.position, origin])
	_end()


func _test_hd_turret_l2_model() -> void:
	_check_hd_turret_model(2, 378.0, Rect2(66, 22, 1312, 638), 1374.0)


func _test_hd_turret_l3_model() -> void:
	_check_hd_turret_model(3, 397.0, Rect2(97, 25, 1263, 615), 1356.0)


func _test_hd_turret_l4_model() -> void:
	_check_hd_turret_model(4, 365.0, Rect2(65, 26, 1263, 638), 1324.0)


func _test_hd_turret_l5_model() -> void:
	_check_hd_turret_model(5, 366.0, Rect2(65, 49, 1263, 615), 1324.0)


func _test_aliengun_hd_levels() -> void:
	## Les cinq niveaux de l'ALIENGUN ont chacun leur PNG, avec l'empreinte
	## de la famille et un dessin distinct ; les niveaux 6 à 10 gardent le
	## canon généré. Le cas du niveau 1 ajoute l'import et le tir réel.
	_start("ALIENGUN : tourelles HD niveaux 1 à 5")
	var signatures: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		var module := catalog.make_module(35, level)
		var path := "res://assets/sprites/aliengun%d.png" % level
		var art := HangarAssets.hd_turret_art_texture(35, level)
		var metrics := HangarAssets.hd_turret_override_metrics(module)
		var muzzle := float(metrics.get("muzzle", 0.0))
		var rear := float(metrics.get("rear", 0.0))
		var signature := _hd_turret_art_signature(35, level)
		_check("ALIENGUN niveau %d : son PNG" % level,
			module != null and HangarAssets.uses_hd_turret_art(module)
			and art != null and art.get_size() == Vector2(1024, 1024)
			and HangarAssets.hd_turret_art_path(35, level) == path
			and not signature.is_empty() and not signatures.has(signature),
			path)
		signatures.append(signature)
		_check("ALIENGUN niveau %d : bouche et arrière mesurés" % level,
			absf(muzzle - 46.0) <= 0.6 and absf(rear + 14.0) <= 0.6,
			"bouche %.2f / arrière %.2f" % [muzzle, rear])
		_check("ALIENGUN niveau %d : hauteur visible plausible" % level,
			float(metrics.get("visibleHeight", 0.0)) >= 20.0
			and float(metrics.get("visibleHeight", 0.0)) <= 32.0,
			"%.2f px" % metrics.get("visibleHeight", 0.0))
		var layer: Dictionary = {}
		for value in HangarAssets.module_layers(module, module.level):
			if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
				layer = value
				break
		_check("ALIENGUN niveau %d : couche canon" % level,
			layer.get("texture", null) == art
			and (layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(
				metrics.get("layerOffset", Vector2.ZERO))
			and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
				Vector2.ONE * float(metrics.get("scale", 0.0))))
		# Le chemin d'export charge la texture importée (.ctex) : sa géométrie
		# doit rester identique au PNG source, sinon la bouche bouge du build.
		var imported := load(path) as Texture2D
		_check("ALIENGUN niveau %d : texture importée" % level, imported != null)
		if imported != null:
			var imported_metrics := HangarAssets._hd_turret_metrics(
				imported, 60.0, -1.0, false)
			_check("ALIENGUN niveau %d : géométrie de l'import" % level,
				imported_metrics.get("used") == metrics.get("used")
				and absf(float(imported_metrics.get("muzzle", 0.0)) - muzzle) <= 0.05,
				"%s / bouche %s" % [imported_metrics.get("used"),
					imported_metrics.get("muzzle")])
		var runtime := _runtime_module(module)
		runtime.gun.angle = -PI / 2.0
		_check("ALIENGUN niveau %d : point de sortie sur la bouche" % level,
			is_equal_approx(runtime.gun.shoot_point, muzzle),
			"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle])
	for other_level in [6, 10]:
		var other := catalog.make_module(35, other_level)
		_check("ALIENGUN niveau %d conserve le canon généré" % other_level,
			other != null and not HangarAssets.uses_hd_turret_art(other))
	_end()


func _test_rifle_hd_shot() -> void:
	## Le Riffle a ses cinq tourelles HD (riffle1..5.png) et tire des balles :
	## sa bouche doit être celle du PNG et le projectile doit partir de ce
	## point, sans le pré-roulement de trait du Laser.
	_start("riffle : bouche HD en jeu")
	var rifle := catalog.make_module(10, 1)
	_check("riffle niveau 1 HD",
		rifle != null and HangarAssets.uses_hd_turret_art(rifle))
	var metrics := HangarAssets.hd_turret_override_metrics(rifle)
	var expected_muzzle := float(metrics.get("muzzle", 0.0))
	_check("bouche HD mesurée pour le riffle",
		expected_muzzle >= 45.0 and expected_muzzle <= 46.5)
	var state := _default_state()
	state.add_module(10, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var in_game := _module_of_type(controller, 10)
	_check("riffle niveau 1 en jeu", in_game != null)
	if in_game != null:
		_check("point de sortie du riffle sur la bouche HD",
			is_equal_approx(in_game.gun.shoot_point, expected_muzzle),
			"%.2f / %.2f" % [in_game.gun.shoot_point, expected_muzzle])
		controller.debug_activate_objective()
		controller.objective.position = in_game.position + Vector2(0, -120)
		controller.objective.active = true
		in_game.current_delay = 0
		in_game.gun.angle = -PI / 2.0
		in_game.gun.target = controller.objective
		var origin := in_game.gun.muzzle_position()
		controller.weapons._shoot(in_game)
		_check("tir du riffle HD émis", controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile du riffle HD créé", projectile != null)
		if projectile != null:
			_check("projectile du riffle au bout du canon HD",
				projectile.position.distance_to(origin) <= 0.1,
				"%s / %s" % [projectile.position, origin])
			_check("orientation du tir du riffle HD",
				projectile.velocity.is_equal_approx(Vector2(0, -5.0)),
				str(projectile.velocity))
	_end()


func _test_rifle_hd_levels() -> void:
	## Les niveaux 1 à 5 ont chacun leur PNG Riffle ; chaque tourelle doit
	## garder la même empreinte que celle du Laser (bouche et arrière), avec
	## son propre art.
	_start("riffle : tourelles HD niveaux 1 à 5")
	var rifle_signatures: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		var rifle := catalog.make_module(10, level)
		var metrics := HangarAssets.hd_turret_override_metrics(rifle)
		var muzzle := float(metrics.get("muzzle", 0.0))
		var rear := float(metrics.get("rear", 0.0))
		var rifle_art := HangarAssets.hd_turret_art_texture(10, level)
		var rifle_signature := _hd_turret_art_signature(10, level)
		var laser_art := HangarAssets.hd_turret_art_texture(15, level)
		var rifle_size := rifle_art.get_size() if rifle_art != null else Vector2.ZERO
		var rifle_layer_texture: Texture2D = null
		for value in HangarAssets.module_layers(rifle, rifle.level):
			if typeof(value) == TYPE_DICTIONARY and bool((value as Dictionary).get("weapon", false)):
				rifle_layer_texture = (value as Dictionary).get("texture", null)
		_check("riffle niveau %d : son PNG riffle%d.png" % [level, level],
			rifle != null and HangarAssets.uses_hd_turret_art(rifle)
			and rifle_size == Vector2(1024, 1024) and rifle_art != laser_art
			and rifle_layer_texture == rifle_art
			and HangarAssets.hd_turret_art_path(10, level)
				== "res://assets/sprites/riffle%d.png" % level
			and not rifle_signature.is_empty()
			and not rifle_signatures.has(rifle_signature))
		rifle_signatures.append(rifle_signature)
		_check("riffle niveau %d : bouche et arrière mesurés" % level,
			muzzle >= 45.0 and muzzle <= 46.5
			and rear >= -14.5 and rear <= -13.5,
			"bouche %.2f / arrière %.2f" % [muzzle, rear])
		var runtime := _runtime_module(rifle)
		runtime.gun.angle = -PI / 2.0
		_check("riffle niveau %d : point de sortie sur la bouche" % level,
			is_equal_approx(runtime.gun.shoot_point, muzzle),
			"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle])
	_end()


func _rocket_hd_palette_counts(image: Image, region: Rect2i, step: int) -> Dictionary:
	## Compte les pixels des palettes du kit lance-roquettes dans une région.
	## Orange et or sont disjoints (écart rouge-vert < 0,25 pour l'or) : l'or
	## n'est jamais compté comme orange, et inversement.
	var counts := {"total": 0, "orange": 0, "cyan": 0, "gold": 0, "steel": 0}
	for y in range(region.position.y, region.end.y, step):
		for x in range(region.position.x, region.end.x, step):
			var c := image.get_pixel(x, y)
			if c.a <= 0.5:
				continue
			counts["total"] = int(counts["total"]) + 1
			if c.r > 0.70 and c.g > 0.30 and c.g < 0.78 and c.b < 0.45 and c.r - c.g >= 0.25:
				counts["orange"] = int(counts["orange"]) + 1
			if c.g > c.r + 0.22 and c.b > c.r + 0.25 and c.b > 0.55:
				counts["cyan"] = int(counts["cyan"]) + 1
			if c.r > 0.55 and c.g > 0.38 and c.b < 0.58 and c.r - c.g >= 0.08 and c.r - c.g < 0.25:
				counts["gold"] = int(counts["gold"]) + 1
			if c.b > c.r + 0.08 and c.b > c.g + 0.02 and c.b > 0.15 and c.b < 0.80:
				counts["steel"] = int(counts["steel"]) + 1
	return counts


func _check_hd_turret_model(level: int, pivot_x: float, expected_used: Rect2,
		solid_min_x: float) -> void:
	## Contrôles communs aux tourelles HD du Laser (niveaux 2 à 5) : art,
	## géométrie, couche, bouche indépendante, texture importée, tir réel et
	## non-régression des autres niveaux. Le niveau 1 a son propre cas, plus
	## détaillé (pivot et pré-avance historiques).
	var label := "niveau %d" % level
	_start("tourelle laser %s" % label)
	var texture := HangarAssets.hd_turret_art_texture(15, level)
	_check("modèle du %s chargé" % label, texture != null)
	if texture == null:
		_end()
		return
	var metrics := HangarAssets.hd_turret_art_metrics(15, level)
	var used: Rect2 = metrics.get("used", Rect2())
	var scale_value := float(metrics.get("scale", 0.0))
	var layer_offset: Vector2 = metrics.get("layerOffset", Vector2.ZERO)
	var visible_height := float(used.size.y) * scale_value
	_check("hauteur visible du modèle du %s" % label,
		visible_height >= 29.0 and visible_height <= 31.0,
		"%.2f px" % visible_height)
	_check("bornes de l'art du %s" % label,
		absf(used.position.x - expected_used.position.x) <= 0.5
		and absf(used.position.y - expected_used.position.y) <= 0.5
		and absf(used.size.x - expected_used.size.x) <= 0.5
		and absf(used.size.y - expected_used.size.y) <= 0.5,
		"%s / attendu %s" % [used, expected_used])
	var pivot: Vector2 = metrics.get("pivot", Vector2.ZERO)
	_check("pivot au centre du carter du %s" % label,
		absf(pivot.x - pivot_x) <= 1.0 and absf(layer_offset.y) < 2.0,
		"pivot %s / offset %s" % [pivot, layer_offset])
	var muzzle_metric := float(metrics.get("muzzle", 0.0))
	_check("empreinte du canon du %s" % label,
		muzzle_metric >= 45.0 and muzzle_metric <= 46.5
		and float(metrics.get("rear", 0.0)) >= -15.0
		and float(metrics.get("rear", 0.0)) <= -13.5,
		"bouche %.2f / arrière %.2f" % [muzzle_metric,
			metrics.get("rear", 0.0)])
	var level_module := catalog.make_module(15, level)
	var weapon_layer: Dictionary = {}
	for value in HangarAssets.module_layers(level_module, level_module.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			weapon_layer = layer
	_check("tourelle du %s dans les couches" % label, not weapon_layer.is_empty())
	_check("texture du %s utilisée dans la couche" % label,
		weapon_layer.get("texture", null) == texture)
	_check("position de la tourelle du %s" % label,
		(weapon_layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(layer_offset)
		and (weapon_layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
			Vector2.ONE * scale_value),
		"%s / %s" % [weapon_layer.get("offset", Vector2.ZERO),
			weapon_layer.get("scale", Vector2.ONE)])
	# Mesure indépendante de la bouche : dernier bord droit portant au moins
	# 8 pixels franchement opaques, sans réutiliser `_dense_used_rect`.
	var image := texture.get_image()
	var solid_right := -1
	if image != null:
		for x in range(image.get_width() - 1, -1, -1):
			var opaque := 0
			for y in range(image.get_height()):
				if image.get_pixel(x, y).a > 0.5:
					opaque += 1
			if opaque >= 8:
				solid_right = x
				break
	var measured_edge := layer_offset.x \
		+ (float(solid_right) + 0.5 - float(texture.get_width()) / 2.0) * scale_value
	_check("bouche au bord visible indépendant du %s" % label,
		solid_right >= solid_min_x and absf(measured_edge - muzzle_metric) <= 0.6,
		"bord %d, %.2f / %.2f" % [solid_right, measured_edge, muzzle_metric])
	# Chemin export : `load()` renvoie la texture importée, pas le PNG source.
	var imported := load("res://assets/sprites/laserniveau%d.png" % level) as Texture2D
	_check("texture importée du %s chargée" % label, imported != null)
	if imported != null:
		var imported_metrics := HangarAssets._hd_turret_metrics(
			imported, 60.0, pivot_x, true)
		var expected: Rect2i = metrics["used"]
		_check("bornes identiques via la texture importée du %s" % label,
			imported_metrics.get("used") == expected,
			"%s / %s" % [imported_metrics.get("used"), expected])
	var runtime := _runtime_module(level_module)
	runtime.position = Vector2(120, 200)
	runtime.gun.angle = -PI / 2.0
	_check("point de sortie du canon du %s" % label,
		is_equal_approx(runtime.gun.shoot_point, muzzle_metric),
		"%.2f / %.2f" % [runtime.gun.shoot_point, muzzle_metric])
	var muzzle := runtime.gun.muzzle_position()
	_check("bouche au bout du canon du %s" % label,
		muzzle.is_equal_approx(Vector2(120, 200 - muzzle_metric)), str(muzzle))
	# Tir réel : la queue du trait tombe sur la bouche après le premier pas.
	var state := _default_state()
	state.add_module(15, level, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser %s en jeu" % label, laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.angle = -PI / 2.0
		laser.gun.target = controller.objective
		var origin := laser.gun.muzzle_position()
		controller.weapons._shoot(laser)
		_check("tir du %s émis" % label, controller.weapons.shot_events.size() == 1)
		var projectile: GameProjectile = null
		if not controller.projectiles.projectiles.is_empty():
			projectile = controller.projectiles.projectiles.back() as GameProjectile
		_check("projectile du %s créé" % label, projectile != null)
		if projectile != null:
			var half_length := GameProjectile.laser_beam_half_length(
				projectile.scale, projectile.stretch)
			var direction := projectile.velocity.normalized()
			controller.projectiles.update([], [])
			var tail := projectile.position - direction * half_length
			_check("queue du laser du %s sur la bouche" % label,
				tail.distance_to(origin) <= 0.1,
				"queue %s / bouche %s" % [tail, origin])
	# Les cinq niveaux fournis ont chacun leur image (comparaison de contenu,
	# pas d'identité d'objet), et le niveau 6 garde le canon généré.
	var signatures: Array[String] = []
	var arts_ok := true
	for other in [1, 2, 3, 4, 5]:
		var signature := _hd_turret_art_signature(15, other)
		if signature.is_empty() or signatures.has(signature):
			arts_ok = false
		signatures.append(signature)
	_check("les cinq tourelles ont chacune leur image", arts_ok)
	var generated_texture := _hd_turret_weapon_texture(6)
	_check("niveau 6 garde son canon généré",
		generated_texture != null
		and not signatures.has(_texture_signature(generated_texture)))
	_end()


func _hd_turret_weapon_texture(level: int) -> Texture2D:
	for value in HangarAssets.module_layers(catalog.make_module(15, level), level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			return layer.get("texture", null)
	return null


func _hd_turret_art_signature(type_id: int, level: int) -> String:
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_art_hashes.has(key):
		return _hd_turret_art_hashes[key] as String
	var signature := _texture_signature(
		HangarAssets.hd_turret_art_texture(type_id, level))
	_hd_turret_art_hashes[key] = signature
	return signature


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


func _test_multiple_levels_and_configs() -> void:
	_start("plusieurs niveaux et configurations")
	var states := [_default_state(), _demo_state(), _catalog_state()]
	var levels := [0, 30, 127]
	var expected_weapons := [0, 5, 9]
	var index := 0
	for state in states:
		for level_x in levels:
			var controller := _controller(state, int(level_x))
			_check("niveau %d config %d chargé" % [level_x, index],
				controller.state.is_playing())
			_check("dimensions niveau %d" % level_x,
				controller.level.terrain.width > 0 and controller.level.terrain.height > 0)
			_check("armes config %d" % index,
				controller.weapons.modules.size() == expected_weapons[index],
				str(controller.weapons.modules.size()))
			_check("objectif positionné",
				controller.objective.position == controller.level.lair_position())
			_check("vaisseau dans le monde",
				controller.ship.position.x > 0 and controller.ship.position.y > 0)
		index += 1
	_end()


func _opaque_bounds(image: Image) -> Rect2:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for x in range(image.get_width()):
		for y in range(image.get_height()):
			if image.get_pixel(x, y).a > 0.0:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2()
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x + 1, max_y - min_y + 1))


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


func _image_pixels(image: Image, size: Vector2i) -> PackedByteArray:
	## Pixels du niveau 0 d'une texture RGBA8, sans ses mipmaps.
	if image == null:
		return PackedByteArray()
	var byte_count := size.x * size.y * 4
	var data := image.get_data()
	return data.slice(0, mini(byte_count, data.size()))
