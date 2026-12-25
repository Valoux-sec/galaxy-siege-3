class_name ModuleLabTests
extends RefCounted
## Vérifications de l'atelier d'inspection des modules (`--verify-modules`),
## sans interface : catalogue complet, niveaux réels par type, art présent
## couche par couche, rapport de l'écran et câblage de la route.
##
## Le contrôle est celui que l'utilisateur veut pouvoir constater : si un type
## perd tout son art (ou une seule couche sa texture), la suite échoue.

const SCENE := "res://scenes/module_lab.tscn"
const ROUTE := "modules"
## Types dont `priceByLevel` ne définit que trois niveaux, et type 56 à un
## seul niveau.
const THREE_LEVEL_TYPES := [55, 57]
const ONE_LEVEL_TYPES := [56]

var checks: Array = []
var failures: Array = []
var cases: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0
var _screen: Control = null


func run() -> Dictionary:
	_test_catalog()
	_test_levels()
	_test_screen()
	_test_interaction()
	_test_full_view()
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


func _preview_base_texture(screen: Control) -> Texture2D:
	## Texture de la couche marquée `base` (le châssis) dans l'aperçu.
	var entry: Dictionary = screen.call("_preview_entry")
	var layers: Array = entry.get("layers", [])
	for value in layers:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		if bool(layer.get("base", false)):
			var texture: Texture2D = layer.get("texture", null)
			return texture
	return null


func _test_catalog() -> void:
	_start("catalogue")
	var catalog := ModuleCatalog.new()
	_check("catalogue chargé", catalog.loaded)
	var report := ModuleLabData.audit(catalog)
	var empty_types: Array = report["emptyTypes"]
	var empty_text: Array = []
	for value in empty_types:
		empty_text.append(str(value))
	_check("20 types", int(report["types"]) == ModuleLabData.EXPECTED_TYPES,
		"%d" % int(report["types"]))
	_check("chaque type a des modules", empty_types.is_empty(),
		", ".join(empty_text))
	_check("%d modules" % ModuleLabData.EXPECTED_MODULES,
		int(report["modules"]) == ModuleLabData.EXPECTED_MODULES,
		"%d" % int(report["modules"]))
	_check("%d couches" % ModuleLabData.EXPECTED_LAYERS,
		int(report["layers"]) == ModuleLabData.EXPECTED_LAYERS,
		"%d" % int(report["layers"]))
	var missing: Array = report["missingArt"]
	_check("aucun art manquant", missing.is_empty(),
		"; ".join(missing.slice(0, 5)))
	_end()


func _test_levels() -> void:
	## Chaque type doit être présent à tous ses niveaux réels : 1-3 pour les
	## types à `priceByLevel`, 1 pour le type 56, 1-20 sinon.
	_start("niveaux")
	var rows := ModuleLabData.build_rows(ModuleCatalog.new())
	for row in rows:
		var type_id := int(row["type_id"])
		var levels: Array = row["levels"]
		var expected: Array = []
		var last_level := ModuleLabData.MAX_LEVEL
		if THREE_LEVEL_TYPES.has(type_id):
			last_level = 3
		elif ONE_LEVEL_TYPES.has(type_id):
			last_level = 1
		for level in range(1, last_level + 1):
			expected.append(level)
		_check("niveaux du type %d" % type_id, levels == expected,
			"attendu %s, obtenu %s" % [str(expected), str(levels)])
	_check("20 types énumérés", rows.size() == ModuleLabData.EXPECTED_TYPES)
	_end()


func _test_screen() -> void:
	## La scène elle-même : route déclarée, instantiable, et son rapport doit
	## être vert avec les mêmes chiffres que l'audit des données.
	_start("écran")
	_check("scène présente", ResourceLoader.exists(SCENE))
	_check("route déclarée", Router.ROUTES.has(ROUTE))
	var pack := load(SCENE) as PackedScene
	_check("scène instanciable", pack != null)
	if pack == null:
		_end()
		return
	var screen := pack.instantiate() as Control
	_check("écran construit", screen != null)
	if screen == null:
		_end()
		return
	# `prepare()` fait ce que `_ready` fait, sans avoir besoin de l'arbre (la
	# suite tourne pendant le `_ready` de main, où `add_child` est refusé).
	screen.call("prepare")
	screen.call("generate_now")
	var report: Dictionary = screen.call("report")
	_check("rapport ok", bool(report.get("ok", false)),
		JSON.stringify(report.get("missingArt", [])))
	_check("rapport : %d modules" % ModuleLabData.EXPECTED_MODULES,
		int(report.get("modules", 0)) == ModuleLabData.EXPECTED_MODULES,
		"%d" % int(report.get("modules", 0)))
	_check("rapport : %d couches" % ModuleLabData.EXPECTED_LAYERS,
		int(report.get("layers", 0)) == ModuleLabData.EXPECTED_LAYERS,
		"%d" % int(report.get("layers", 0)))
	_check("rapport : 20 types", int(report.get("types", 0)) == 20)
	# Le châssis suit le niveau du vaisseau, pas celui du module : au niveau 1
	# par défaut, le LASER niveau 10 (ligne 6) garde le châssis du niveau 1.
	screen.set("_selected", Vector2i(6, 9))
	_check("châssis du niveau du vaisseau (NIV. 1 par défaut)",
		int(report.get("shipLevel", 0)) == 1
		and _preview_base_texture(screen) == HangarAssets._level_base_texture(1),
		"shipLevel=%s" % str(report.get("shipLevel", "absent")))
	screen.set("_selected", Vector2i(0, 0))
	_screen = screen
	_end()


func _test_interaction() -> void:
	## Survol, clic et sortie de la grille, sans souris système : les mêmes
	## gestionnaires que l'interface (`_on_grid_input` / `_on_grid_exit`).
	_start("interaction")
	if _screen == null:
		_check("écran disponible", false)
		_end()
		return
	# Le vrai widget est câblé : signal branché, grille sensible à la souris.
	var grid: Control = _screen.get("_grid")
	_check("grille câblée", grid != null
		and not grid.get_signal_connection_list("gui_input").is_empty())
	_check("grille sensible à la souris", grid != null
		and grid.mouse_filter == Control.MOUSE_FILTER_PASS)
	# Aller-retour géométrie : le centre d'une case retombe sur cette case.
	var key := Vector2i(6, 4)   # LASER (type 15), niveau 5
	var center: Vector2 = _screen.call("_tile_center", key)
	_check("centre → case", Vector2i(_screen.call("_tile_at", center)) == key,
		str(center))
	_check("hors grille ignoré",
		Vector2i(_screen.call("_tile_at", center - Vector2(900, 0))) == Vector2i(-1, -1))
	# Clic gauche sur A : la sélection est épinglée (avant tout survol, pour
	# que le repli de l'aperçu soit discriminant).
	var click := InputEventMouseButton.new()
	click.position = center
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	grid.emit_signal("gui_input", click)
	var selected: Vector2i = _screen.get("_selected")
	_check("clic sélectionne A", selected == key, str(selected))
	# Survol de B (type 20, niveau 3) : l'aperçu suit le survol.
	var other := Vector2i(7, 2)
	var other_center: Vector2 = _screen.call("_tile_center", other)
	var motion := InputEventMouseMotion.new()
	motion.position = other_center
	grid.emit_signal("gui_input", motion)
	var hover: Vector2i = _screen.get("_hover")
	_check("survol enregistré", hover == other, str(hover))
	var entry: Dictionary = _screen.call("_preview_entry")
	var hovered: ShipModule = entry.get("module", null)
	_check("aperçu du module survolé (B)", hovered != null
		and hovered.type_id == 20 and hovered.level == 3)
	# Une case sans module (55/57 au-delà de leur dernier niveau) ne prend pas
	# le clic et ne change pas la sélection.
	var empty_key := Vector2i(-1, -1)
	var rows: Array = _screen.get("rows")
	for row_index in range(rows.size()):
		var levels: Array = rows[row_index]["levels"]
		if levels.size() < ModuleLabData.MAX_LEVEL:
			empty_key = Vector2i(row_index, int(levels[levels.size() - 1]) + 2)
			break
	var empty_center: Vector2 = _screen.call("_tile_center", empty_key)
	_check("case vide sans module",
		Vector2i(_screen.call("_tile_at", empty_center)) == Vector2i(-1, -1))
	var before: Vector2i = _screen.get("_selected")
	var click_empty := click.duplicate() as InputEventMouseButton
	click_empty.position = empty_center
	grid.emit_signal("gui_input", click_empty)
	var after: Vector2i = _screen.get("_selected")
	_check("clic dans le vide sans effet", before == after)
	# Sortie de la grille : l'aperçu quitte le survol B et revient à la
	# sélection A (départage les deux cases).
	_screen.call("_on_grid_exit")
	var exited: Vector2i = _screen.get("_hover")
	_check("sortie : plus de survol", exited == Vector2i(-1, -1))
	var pinned: Dictionary = _screen.call("_preview_entry")
	var pinned_module: ShipModule = pinned.get("module", null)
	_check("sortie : aperçu de A, pas de B", pinned_module != null
		and pinned_module.type_id == 15 and pinned_module.level == 5)
	# Le libellé décrit l'art dessiné, pas le châssis : le fuel garde son PNG
	# 1024 ajusté à FUEL_TANK_DRAW_SIZE, et les types sans châssis gardent
	# leur art.
	_screen.set("_hover", Vector2i(-1, -1))
	_screen.set("_selected", Vector2i(4, 0))
	_screen.call("_refresh")
	var fuel_info: Label = _screen.get("_info")
	# L'art du réservoir garde ses proportions (échelle uniforme) : la
	# taille dessinée dépend du PNG, on la calcule comme le fait module_lab
	# (même règle : la plus grande couche, châssis ignoré).
	var fuel_module_type := 5
	# Le catalogue est celui de l'écran : les mêmes modules que dans l'aperçu.
	var fuel_catalog: ModuleCatalog = _screen.get("catalog")
	var fuel_module := fuel_catalog.make_module(fuel_module_type, 1) \
		if fuel_catalog != null else null
	var fuel_art := Vector2.ZERO
	if fuel_module != null:
		for layer_value in HangarAssets.mounted_layers(fuel_module, 1):
			var layer_map: Dictionary = layer_value as Dictionary
			var layer_tex: Texture2D = layer_map.get("texture", null)
			# Le châssis est la plus grande couche, mais ce n'est pas l'art.
			if layer_tex == null or bool(layer_map.get("base", false)):
				continue
			var drawn_fuel := HangarAssets.display_size(layer_tex) \
				* (layer_map.get("scale", Vector2.ONE) as Vector2)
			if drawn_fuel.x * drawn_fuel.y > fuel_art.x * fuel_art.y:
				fuel_art = drawn_fuel
	var fuel_art_text := "art %d × %d px" % [int(roundf(fuel_art.x)),
		int(roundf(fuel_art.y))]
	_check("aperçu FUEL : taille de l'art dessiné",
		fuel_info != null and fuel_info.text.contains(fuel_art_text),
		fuel_info.text if fuel_info != null else "aucun libellé")
	_screen.set("_selected", Vector2i(0, 0))
	_screen.call("_refresh")
	var cabin_info: Label = _screen.get("_info")
	_check("aperçu sans châssis : art conservé",
		cabin_info != null and cabin_info.text.contains("art ")
		and not cabin_info.text.contains("Aucun module"),
		cabin_info.text if cabin_info != null else "aucun libellé")
	# Alignement sur le niveau du vaisseau : un `state` au niveau 10 applique le
	# châssis 10 à tous les modules, fiche et sous-titre le disent ; `renderMode`
	# ramène le châssis au niveau 1.
	var ship10 := ShipState.create_default(ModuleCatalog.new())
	ship10.ship_level = 10
	_screen.call("setup", {"state": ship10})
	_screen.set("_selected", Vector2i(4, 9))
	_screen.call("_refresh")
	var ship10_info: Label = _screen.get("_info")
	var ship10_subtitle: Label = _screen.get("_subtitle")
	var applied_10: bool = _preview_base_texture(_screen) == HangarAssets._level_base_texture(10) \
		and ship10_info != null \
		and ship10_info.text.contains("niveau du vaisseau (NIV. 10)") \
		and ship10_subtitle != null \
		and ship10_subtitle.text.contains("niveau du vaisseau (NIV. 10)")
	_screen.call("setup", {"renderMode": true})
	var rendered_1: bool = _preview_base_texture(_screen) == HangarAssets._level_base_texture(1) \
		and ship10_subtitle != null \
		and ship10_subtitle.text.contains("niveau du vaisseau (NIV. 1)")
	_check("état NIV. 10 puis rendu figé NIV. 1", applied_10 and rendered_1,
		ship10_info.text if ship10_info != null else "aucun libellé")
	# Profil sauvegardé : `_load_ship_level(path)` relit le niveau 10, met à
	# jour le sous-titre et les couches ; un profil absent laisse le niveau 1.
	var save_state := ShipState.create_default(ModuleCatalog.new())
	save_state.ship_level = 10
	var save_path := "user://module_lab_ship_level_test.json"
	var saved := save_state.save_to_file(save_path, true)
	_screen.call("_load_ship_level", save_path)
	_screen.call("_fill_all")
	var loaded_level: int = int(_screen.get("ship_level"))
	var loaded_ok: bool = loaded_level == 10 \
		and _preview_base_texture(_screen) == HangarAssets._level_base_texture(10) \
		and ship10_subtitle != null \
		and ship10_subtitle.text.contains("niveau du vaisseau (NIV. 10)")
	var absent_level := int(_screen.call("_ship_level_from_file",
		"user://module_lab_absent_profile_test.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	_check("profil : NIV. 10 relu, NIV. 1 si absent",
		saved and loaded_ok and absent_level == 1,
		"niveau=%d absent=%d" % [loaded_level, absent_level])
	_screen.free()
	_screen = null
	_end()


func _test_full_view() -> void:
	## Vue complète : les 20 niveaux (colonnes) et les 20 types (lignes)
	## tiennent ensemble dans la fenêtre ; le rendu 2000 × 1700 les montre à
	## l'échelle 1:1, sans défilement (anomalie ANO-R41).
	_start("vue complète")
	var pack := load(SCENE) as PackedScene
	if pack == null:
		_check("scène disponible", false)
		_end()
		return
	var screen := pack.instantiate() as Control
	screen.call("prepare")
	screen.call("generate_now")
	var rows: Array = screen.get("rows")
	var base: Vector2 = screen.call("grid_base_size")
	_check("grille 20 colonnes × %d lignes" % rows.size(),
		int(rows.size()) == 20 and is_equal_approx(base.x,
			158.0 + ModuleLabData.MAX_LEVEL * 70.0 + 10.0)
		and is_equal_approx(base.y, 26.0 + rows.size() * 70.0 + 10.0),
		str(base))
	var render_scale: float = screen.call("grid_scale_for", Vector2(2000, 1700))
	_check("rendu 2000 × 1700 à l'échelle 1:1",
		is_equal_approx(render_scale, 1.0), "%.4f" % render_scale)
	_check("rendu : les 20 colonnes tiennent",
		bool(screen.call("grid_fits", Vector2(2000, 1700))))
	for viewport in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(820, 480)]:
		var scale_value: float = screen.call("grid_scale_for", viewport)
		var fits: bool = screen.call("grid_fits", viewport)
		_check("fenêtre %d × %d : tous les modules visibles" % [
			int(viewport.x), int(viewport.y)],
			fits and scale_value > 0.0 and scale_value < 1.0,
			"échelle=%.3f" % scale_value)
	# Hors arbre, des ancres pleine fenêtre écraseraient la taille imposée.
	screen.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(1920, 1080)
	screen.call("_layout")
	var wrap: Control = screen.get("_grid_wrap")
	var grid: Control = screen.get("_grid")
	var applied: float = float(screen.get("_grid_scale"))
	_check("mise à l'échelle appliquée à la grille",
		wrap != null and grid != null and applied < 1.0
		and wrap.custom_minimum_size.is_equal_approx(base * applied)
		and grid.scale.is_equal_approx(Vector2(applied, applied))
		and is_equal_approx(grid.size.x, base.x)
		and is_equal_approx(grid.size.y, base.y),
		"échelle=%.3f" % applied)
	screen.size = Vector2(2000, 1700)
	screen.call("_layout")
	var report: Dictionary = screen.call("report")
	_check("rapport : 20 colonnes, grille visible, échelle 1 au rendu",
		int(report.get("gridColumns", 0)) == 20
		and int(report.get("gridRows", 0)) == rows.size()
		and is_equal_approx(float(report.get("gridScale", 0.0)), 1.0)
		and bool(report.get("gridVisible", false))
		and bool(report.get("ok", false)),
		"gridScale=%s" % str(report.get("gridScale", "absent")))
	screen.free()
	_end()
