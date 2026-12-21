class_name ModuleLabData
extends RefCounted
## Données de l'atelier d'inspection des modules, partagées par la scène
## (`module_lab.gd`), le rendu (`module_lab_renderer.gd`) et les tests
## (`module_lab_tests.gd`) : énumération des 20 types à leurs niveaux réels et
## contrôle de l'art couche par couche.
##
## Le type 50 (artisané) n'a pas de niveaux au sens du catalogue : le jeu le
## fabrique avec `Module.getNew(50, R + G + B - 2)` et son art dépend des
## statistiques. L'atelier montre ses vingt premiers niveaux avec
## `R = niveau, G = B = 1` ; au-delà, l'échelle de base sature (niveau 11) et
## seuls les détails changent avec les statistiques.

const CRAFTED_TYPE := 50
const MAX_LEVEL := 20
const EXPECTED_TYPES := 20
const EXPECTED_MODULES := 347
## 1298 : 20 types, niveaux 1-20 (3 pour 55/57, 1 pour 56), 20 pour 50 ;
## le lance-roquettes fourni garde quatre couches par module, les autres
## modules trois couches (châssis, art, barre de PV). Les grappins de
## niveaux 2 et 3 n'ajoutent aucune couche de flamme : leurs drones sont
## dessinés sans flamme au repos. Les tourelles 60/61/62 sont dessinées par
## les calques du kit visibles à leur niveau (1298 = 1002 + 296 calques de
## kit supplémentaires) : les pièces débloquées progressivement et les
## énergies qui grandissent remplacent le composite unique par palier.
const EXPECTED_LAYERS := 1298


static func build_rows(catalog: ModuleCatalog) -> Array:
	## Une ligne par type, une colonne par niveau 1-20. Les niveaux qui
	## n'existent pas (55 et 57 au-delà de 3, 56 au-delà de 1) laissent la
	## case vide.
	var rows: Array = []
	if catalog == null or not catalog.loaded:
		return rows
	for type_value in catalog.type_order:
		var type_id := int(type_value)
		var slots: Array = []
		slots.resize(MAX_LEVEL)
		var levels: Array = []
		for level in range(1, MAX_LEVEL + 1):
			var crafted: Dictionary = {}
			if type_id == CRAFTED_TYPE:
				crafted = {"R": level, "G": 1, "B": 1}
			var module := catalog.make_module(type_id, level, "store",
				Vector2i(-1, -1), 0, crafted)
			if module == null:
				continue
			slots[level - 1] = {"module": module, "layers": []}
			levels.append(level)
		rows.append({
			"type_id": type_id,
			"name": ProgressRules.module_name(type_id, 0),
			"levels": levels,
			"slots": slots,
			"layer_count": 0,
		})
	return rows


static func fill_row(row: Dictionary, ship_level: int = 1) -> Array:
	## Génère les couches d'une ligne et retourne les problèmes d'art détectés
	## (« type X niveau Y : … »). Le châssis suit le niveau global du vaisseau
	## (`ship_level`), comme dans le hangar et la partie, jamais le niveau du
	## module. Une couche sans texture est un problème : `draw_layers` la
	## sauterait silencieusement.
	var issues: Array = []
	var count := 0
	var slots: Array = row["slots"]
	for value in slots:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		var module: ShipModule = entry["module"]
		var layers := HangarAssets.module_layers(module, ship_level)
		entry["layers"] = layers
		count += layers.size()
		if layers.is_empty():
			issues.append("type %d niveau %d : aucune couche" % [module.type_id,
				module.level])
			continue
		for index in range(layers.size()):
			var layer: Dictionary = layers[index]
			var texture: Texture2D = layer.get("texture", null)
			if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
				issues.append("type %d niveau %d : couche %d sans texture" % [
					module.type_id, module.level, index])
	row["layer_count"] = count
	return issues


static func state_ok(modules: int, layers: int, issues: Array) -> bool:
	## Règle unique du contrôle : les 347 modules, les 1002 couches et aucun
	## problème d'art. Partagée par `audit()` et par `ModuleLab.report()`.
	return modules == EXPECTED_MODULES and layers == EXPECTED_LAYERS \
		and issues.is_empty()


static func audit(catalog: ModuleCatalog) -> Dictionary:
	## Contrôle complet sans interface, utilisé par `--verify-modules`.
	var rows := build_rows(catalog)
	var issues: Array = []
	var modules := 0
	var layers := 0
	var empty_types: Array = []
	for row in rows:
		issues.append_array(fill_row(row))
		layers += int(row["layer_count"])
		var levels: Array = row["levels"]
		modules += levels.size()
		if levels.is_empty():
			empty_types.append(int(row["type_id"]))
	return {
		"ok": catalog != null and catalog.loaded and rows.size() == EXPECTED_TYPES
			and empty_types.is_empty() and state_ok(modules, layers, issues),
		"types": rows.size(),
		"modules": modules,
		"layers": layers,
		"emptyTypes": empty_types,
		"missingArt": issues,
		"detail": detail(rows),
	}


static func detail(rows: Array) -> Array:
	## Détail par type du rapport (types, niveaux, couches générées).
	var result: Array = []
	for row in rows:
		result.append({
			"type": int(row["type_id"]),
			"name": str(row["name"]),
			"levels": (row["levels"] as Array).duplicate(),
			"layers": int(row["layer_count"]),
		})
	return result
