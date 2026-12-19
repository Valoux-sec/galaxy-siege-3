class_name ShipState
extends RefCounted
## État sérialisable du vaisseau et de son stock.
##
## Règles reprises de Hangar.shipIsWrong() : le vaisseau doit conserver au moins
## une cabine, du carburant et de la capacité. La connexité est calculée pour
## l'affichage, mais n'est PAS une condition de validation dans le code AS3.

signal achievement_earned(name: String)

const SCHEMA := "gs3.ship/1"
## Version du format de sauvegarde. Les versions antérieures restent lisibles
## via `migrate_save` ; une version future est refusée proprement.
const SAVE_VERSION := 3
## Le catalogue normal s'arrête au niveau 10 ; un module fabriqué (type 50) est
## hors de cette échelle et garde ses propres statistiques R/G/B.
const MAX_SHIP_LEVEL := 10
## Progression cosmétique du vaisseau : chaque palier coûte des cristaux, y
## compris le niveau 2. Le coût ne dépend jamais des modules installés : il ne
## peut donc pas être détourné en vidant le port. La montée ne change que le
## châssis de base affiché, jamais le niveau, les PV ou le prix des modules.
## Index = niveau atteint. Total des niveaux 2 à 10 : 5 250 cristaux.
const SHIP_UPGRADE_COSTS := [0, 0, 80, 140, 230, 340, 480, 650, 850, 1080, 1400]
## Les modules fabriqués (50) et les modules à bouton (55/56/57) ont leurs
## propres statistiques ou une échelle de niveaux limitée : leur niveau propre
## ne suit jamais celui du vaisseau.
const SPECIAL_MODULE_TYPES := [50, 55, 56, 57]
const ACHIEVEMENT_TARGETS := {
	"KILL3BOSS": 3,
	"SAVE20": 10,
	"BUILD45": 1,
	"UPGRADE20": 1,
	"WINNER": 1,
}
const PORT_ORDER := [
	[44, 42, 40, 38, 37, 39, 41, 43, 45],
	[35, 28, 26, 24, 22, 23, 25, 27, 36],
	[33, 20, 14, 8, 3, 9, 15, 21, 34],
	[31, 18, 12, 6, 2, 7, 13, 19, 32],
	[29, 16, 10, 4, 1, 5, 11, 17, 30],
]

const PROFILE_PATH := "user://galaxy_siege_ship.json"
## Chemins dont la sauvegarde principale et le secours sont illisibles : toute
## écriture est refusée pour ne pas remplacer des fichiers encore récupérables.
static var _protected_saves: Dictionary = {}

var catalog: ModuleCatalog
var grid := ShipGrid.new()
var modules: Dictionary = {}
## Niveau propre du vaisseau, indépendant du niveau des modules installés. Il
## ne diminue jamais et choisit le châssis de base affiché sous chaque module,
## sans modifier leur niveau ni leurs statistiques.
var ship_level := 1
var port_size := 13
var crystals := 0
var next_id := 1
var error := ""

# --- Profil de progression (étape 6) ---------------------------------------
# Les clés reprennent Data/levels.json (`saveSchema`) et Hangar.as.
var crystals_r := 1
var crystals_g := 1
var crystals_b := 1
var engineers := 3
var current_level := Vector2i.ZERO
var completed_level := Vector2i(-1, 0)
var max_completed_level := 0
var completed_levels: Dictionary = {}
var _level_resources: Dictionary = {}
var unlocked_modules: Array = []
var containers: Array = []
var achievements: Dictionary = {}
var achievement_counts: Dictionary = {}
var tries := 0
var score := 0
## Statistiques de la Faille, séparées de la campagne : elles ne débloquent
## aucun niveau et ne comptent pas dans `max_completed_level`.
var farm_best_wave := 0
var farm_runs := 0
var farm_best_combo := 0
var farm_total_crystals := 0
var pending_reward: Dictionary = {}
var award_rng: AS3Random = AS3Random.new(0)

# --- Confort de pilotage et accessibilité ----------------------------------
# Préférences du joueur, persistées avec la sauvegarde sans toucher aux
# sauvegardes antérieures (champs absents = valeurs par défaut historiques).
const TOUCH_SCALE_STEPS := [0.8, 1.0, 1.2]
const TOUCH_OPACITY_STEPS := [0.4, 0.6, 0.8, 1.0]
const TOUCH_SENSITIVITY_STEPS := [0.7, 0.85, 1.0, 1.15, 1.3]
var touch_mode := "float"
var touch_left_handed := false
var touch_anchor_slot := 0
var touch_scale := 1.0
var touch_opacity := 1.0
var touch_sensitivity := 1.0
var reduced_effects := false
var effects_quality := "high"
var fps_cap := 60
var touch_haptics_enabled := true


func _init(catalog_ref: ModuleCatalog = null) -> void:
	catalog = catalog_ref if catalog_ref != null else ModuleCatalog.new()
	_reset_progress()


static func create_default(catalog_ref: ModuleCatalog = null) -> ShipState:
	## État de départ `Hangar.initModules()` : deux modules au stock, puis une
	## cabine, un grappin et un réservoir empilés au centre du port.
	var state := ShipState.new(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.add_module(10, 1, "store")
	state.add_module(25, 1, "store")
	state.add_module(0, 1, "ship", Vector2i(4, 2))
	state.add_module(25, 1, "ship", Vector2i(4, 3))
	state.add_module(5, 1, "ship", Vector2i(4, 4))
	return state


static func create_demo(catalog_ref: ModuleCatalog = null) -> ShipState:
	## Configuration de démonstration, explicitement hors sauvegarde de jeu.
	var state := create_default(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.add_module(15, 1, "ship", Vector2i(3, 2))
	state.add_module(20, 1, "ship", Vector2i(5, 2))
	state.add_module(30, 1, "ship", Vector2i(2, 3))
	state.add_module(35, 1, "ship", Vector2i(3, 3))
	state.add_module(36, 1, "ship", Vector2i(5, 3))
	state.add_module(40, 1, "ship", Vector2i(6, 3))
	state.add_module(10, 1, "ship", Vector2i(2, 4))
	state.add_module(55, 1, "store")
	state.add_module(56, 1, "store")
	return state


static func create_catalog_demo(catalog_ref: ModuleCatalog = null) -> ShipState:
	## Les 20 types sur un port entièrement débloqué. Sert aux tests et à la
	## planche de comparaison, jamais de configuration initiale.
	var state := ShipState.new(catalog_ref)
	if state.catalog == null or not state.catalog.loaded:
		return state
	state.port_size = 45
	var cells := [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
		Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0),
		Vector2i(8, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1),
		Vector2i(7, 1), Vector2i(8, 1), Vector2i(0, 2), Vector2i(1, 2),
	]
	var crafted := {"R": 2, "G": 3, "B": 4}
	for index in range(state.catalog.type_order.size()):
		var type_id := int(state.catalog.type_order[index])
		var module = state.add_module(type_id, 1, "ship", cells[index], 0, crafted)
		if module == null:
			state.error = "démonstration : type %d non instanciable" % type_id
			return state
	if not state.is_valid():
		state.error = "démonstration invalide : " + str(state.validate_ship())
	return state


func add_module(type_id: int, level: int, location: String = "store",
		cell: Vector2i = Vector2i(-1, -1), rotation: int = 0,
		crafted: Dictionary = {}) -> ShipModule:
	## Ajout bas niveau, utilisé pour le chargement et les fixtures de test.
	## L'interface passe ensuite par place_from_store()/move_module().
	var module := catalog.make_module(type_id, level, location, cell, rotation, crafted)
	if module == null:
		return null
	module.id = "m%d" % next_id
	next_id += 1
	if location == "ship":
		module.footprint = Vector2i.ONE
		var placed := grid.place(module.id, cell, module.footprint, rotation,
			module.allowed_rotations)
		if not bool(placed.get("ok", false)):
			error = str(placed.get("reason", "placement impossible"))
			return null
		module.rotation = int(placed.get("rotation", rotation))
	modules[module.id] = module
	error = ""
	return module


func get_module(id: String) -> ShipModule:
	return modules.get(id, null) as ShipModule


func get_store_modules() -> Array:
	var result: Array = []
	for module in modules.values():
		if module.location == "store":
			result.append(module)
	result.sort_custom(func(a: ShipModule, b: ShipModule) -> bool: return _id_number(a.id) < _id_number(b.id))
	return result


func get_ship_modules() -> Array:
	var result: Array = []
	for module in modules.values():
		if module.location == "ship":
			result.append(module)
	result.sort_custom(func(a: ShipModule, b: ShipModule) -> bool:
		if a.cell.y == b.cell.y:
			return a.cell.x < b.cell.x
		return a.cell.y < b.cell.y)
	return result


func find_ship_module_at(cell: Vector2i) -> ShipModule:
	var id := grid.module_at(cell)
	return get_module(id) if not id.is_empty() else null


func cell_is_unlocked(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= ShipGrid.WIDTH or cell.y >= ShipGrid.HEIGHT:
		return false
	return PORT_ORDER[cell.y][cell.x] <= port_size




func place_from_store(id: String, cell: Vector2i, rotation: int = 0) -> Dictionary:
	var module := get_module(id)
	if module == null:
		return _failure("missing", "Module introuvable.")
	if module.location != "store":
		return _failure("not_in_store", "Ce module est déjà sur le vaisseau.")
	return _relocate(module, cell, rotation, true)


func move_module(id: String, cell: Vector2i, rotation: int = 0) -> Dictionary:
	var module := get_module(id)
	if module == null:
		return _failure("missing", "Module introuvable.")
	if module.location != "ship":
		return place_from_store(id, cell, rotation)
	if module.cell == cell and module.rotation == rotation:
		return {"ok": true, "cells": grid.cells_of(id), "message": ""}
	return _relocate(module, cell, rotation, false)


func can_swap_modules(first_id: String, second_id: String) -> Dictionary:
	## Aperçu d'un échange : soit deux modules déjà placés échangent leurs
	## cases, soit un module du stock prend la case d'un module installé qui
	## repart au stock. Le vaisseau doit rester valide après l'opération.
	if first_id == second_id:
		return _failure("same", "Modules identiques.")
	var first := get_module(first_id)
	var second := get_module(second_id)
	if first == null or second == null:
		return _failure("missing", "Module introuvable.")
	if first.location == "ship" and second.location == "ship":
		var geometry := grid.can_swap(first.id, second.id)
		if not bool(geometry.get("ok", false)):
			return geometry
		for value in geometry.get("firstCells", []) + geometry.get("secondCells", []):
			var cell: Vector2i = value
			if not cell_is_unlocked(cell):
				return _failure("locked", "Cette case n'est pas encore débloquée (port %d)." % port_size)
		var valid := validate_ship()
		if not bool(valid.get("ok", false)):
			return valid
		return {"ok": true, "cells": geometry.get("firstCells", [])
			+ geometry.get("secondCells", [])}
	if first.location == "store" and second.location == "store":
		return _failure("both_in_store", "Les deux modules sont déjà dans le stock.")
	if first.location != "ship" and first.location != "store":
		return _failure("invalid", "Emplacement de module inconnu.")
	if second.location != "ship" and second.location != "store":
		return _failure("invalid", "Emplacement de module inconnu.")
	var store_module: ShipModule = first if first.location == "store" else second
	var ship_module: ShipModule = first if first.location == "ship" else second
	var check := _validate_placement(store_module, ship_module.cell,
		store_module.rotation, ship_module.id)
	if not bool(check.get("ok", false)):
		return check
	var current := totals()
	var adjusted := {
		"cabins": int(current["cabins"]) - int(ship_module.stat("control", 0)) \
			+ int(store_module.stat("control", 0)),
		"fuel": int(current["fuel"]) - int(ship_module.stat("fuel", 0)) \
			+ int(store_module.stat("fuel", 0)),
		"capacity": int(current["capacity"]) - int(ship_module.stat("capacity", 0)) \
			+ int(store_module.stat("capacity", 0)),
	}
	var valid := _validate_vital_totals(adjusted)
	if not bool(valid.get("ok", false)):
		return valid
	return {"ok": true, "cells": check.get("cells", [])}


func swap_modules(first_id: String, second_id: String) -> Dictionary:
	## Échange transactionnel : en cas d'échec, les deux modules et la grille
	## retrouvent exactement leur état précédent.
	var preview := can_swap_modules(first_id, second_id)
	if not bool(preview.get("ok", false)):
		return preview
	var first := get_module(first_id)
	var second := get_module(second_id)
	if first == null or second == null:
		return _failure("missing", "Module introuvable.")
	if first.location == "ship" and second.location == "ship":
		return _swap_ship_modules(first, second)
	var store_module: ShipModule = first if first.location == "store" else second
	var ship_module: ShipModule = first if first.location == "ship" else second
	return _swap_store_module(store_module, ship_module)


func _swap_ship_modules(first: ShipModule, second: ShipModule) -> Dictionary:
	var first_cell := first.cell
	var second_cell := second.cell
	var swapped := grid.swap(first.id, second.id)
	if not bool(swapped.get("ok", false)):
		return swapped
	first.cell = second_cell
	second.cell = first_cell
	var valid := validate_ship()
	if not bool(valid.get("ok", false)):
		first.cell = first_cell
		second.cell = second_cell
		grid.swap(first.id, second.id)
		return valid
	return {"ok": true, "cells": swapped.get("firstCells", [])
		+ swapped.get("secondCells", []), "message": "Modules échangés."}


func _swap_store_module(store_module: ShipModule, ship_module: ShipModule) -> Dictionary:
	var ship_cell := ship_module.cell
	var ship_rotation := ship_module.rotation
	var store_cell := store_module.cell
	var store_rotation := store_module.rotation
	grid.remove(ship_module.id)
	var placed := grid.place(store_module.id, ship_cell, store_module.footprint,
		store_rotation, store_module.allowed_rotations)
	if not bool(placed.get("ok", false)):
		grid.place(ship_module.id, ship_cell, ship_module.footprint,
			ship_rotation, ship_module.allowed_rotations)
		return placed
	store_module.location = "ship"
	store_module.cell = ship_cell
	store_module.rotation = int(placed.get("rotation", store_rotation))
	ship_module.location = "store"
	ship_module.cell = Vector2i(-1, -1)
	ship_module.rotation = 0
	var valid := validate_ship()
	if not bool(valid.get("ok", false)):
		grid.remove(store_module.id)
		store_module.location = "store"
		store_module.cell = store_cell
		store_module.rotation = store_rotation
		ship_module.location = "ship"
		ship_module.cell = ship_cell
		ship_module.rotation = ship_rotation
		grid.place(ship_module.id, ship_cell, ship_module.footprint,
			ship_rotation, ship_module.allowed_rotations)
		return valid
	return {"ok": true, "cells": placed.get("cells", []), "message": "Modules échangés."}


func remove_to_store(id: String) -> Dictionary:
	var module := get_module(id)
	if module == null:
		return _failure("missing", "Module introuvable.")
	if module.location != "ship":
		return _failure("not_on_ship", "Ce module est déjà au stock.")
	var old_cell := module.cell
	var old_rotation := module.rotation
	grid.remove(id)
	module.location = "store"
	module.cell = Vector2i(-1, -1)
	module.rotation = 0
	var valid := validate_ship()
	if not bool(valid.get("ok", false)):
		module.location = "ship"
		module.cell = old_cell
		module.rotation = old_rotation
		grid.place(id, old_cell, module.footprint, old_rotation, module.allowed_rotations)
		return _failure(str(valid.get("code", "invalid")), str(valid.get("reason", "Vaisseau invalide.")))
	return {"ok": true, "cells": [], "message": "Module déplacé vers le stock."}


func _validate_placement(module: ShipModule, cell: Vector2i, rotation: int,
		ignore_id: String = "") -> Dictionary:
	var check := grid.can_place(cell, module.footprint, rotation, ignore_id,
		module.allowed_rotations)
	if not bool(check.get("ok", false)):
		return check
	for value in check.get("cells", []):
		if not cell_is_unlocked(value):
			return _failure("locked", "Cette case n'est pas encore débloquée (port %d)." % port_size)
	return check


func _relocate(module: ShipModule, cell: Vector2i, rotation: int, from_store: bool) -> Dictionary:
	var old_location := module.location
	var old_cell := module.cell
	var old_rotation := module.rotation
	var check := _validate_placement(module, cell, rotation, module.id)
	if not bool(check.get("ok", false)):
		return check
	var placed := grid.place(module.id, cell, module.footprint, rotation,
		module.allowed_rotations)
	if not bool(placed.get("ok", false)):
		return _failure(str(placed.get("code", "invalid")), str(placed.get("reason", "Placement impossible.")))
	module.location = "ship"
	module.cell = cell
	module.rotation = rotation
	var valid := validate_ship()
	if not bool(valid.get("ok", false)):
		if old_location == "ship":
			grid.place(module.id, old_cell, module.footprint, old_rotation, module.allowed_rotations)
		else:
			grid.remove(module.id)
		module.location = old_location
		module.cell = old_cell
		module.rotation = old_rotation
		var detail := str(valid.get("reason", "Vaisseau invalide."))
		return _failure(str(valid.get("code", "invalid")), detail)
	return {
		"ok": true,
		"cells": placed.get("cells", []),
		"message": "Module installé." if from_store else "Module déplacé.",
	}


func validate_ship() -> Dictionary:
	return _validate_vital_totals(totals())


func _validate_vital_totals(totals_data: Dictionary) -> Dictionary:
	if int(totals_data.get("cabins", 0)) <= 0:
		return {"ok": false, "code": "no_cabin", "reason": "Le vaisseau doit garder une cabine."}
	if int(totals_data.get("fuel", 0)) <= 0:
		return {"ok": false, "code": "no_fuel", "reason": "Le vaisseau doit garder du carburant."}
	if int(totals_data.get("capacity", 0)) <= 0:
		return {"ok": false, "code": "no_capacity", "reason": "Le vaisseau doit garder de la capacité."}
	return {"ok": true, "code": "", "reason": ""}


func is_valid() -> bool:
	return bool(validate_ship().get("ok", false))


func totals() -> Dictionary:
	var result := {
		"modules": 0,
		"cabins": 0,
		"fuel": 0,
		"capacity": 0,
		"control": 0,
		"fireRateBonus": 0,
		"shieldBonus": 0,
		"speedMultiplier": 1.0,
	}
	for module in get_ship_modules():
		result["modules"] = int(result["modules"]) + 1
		var control := int(module.stat("control", 0))
		var fuel := int(module.stat("fuel", 0))
		var capacity := int(module.stat("capacity", 0))
		result["control"] = int(result["control"]) + control
		result["cabins"] = int(result["cabins"]) + control
		result["fuel"] = int(result["fuel"]) + fuel
		result["capacity"] = int(result["capacity"]) + capacity
		if module.type_id == 1:
			result["fireRateBonus"] = int(result["fireRateBonus"]) + 1
		elif module.type_id == 2:
			result["shieldBonus"] = int(result["shieldBonus"]) + 1
		elif module.type_id == 3:
			result["speedMultiplier"] = float(result["speedMultiplier"]) * 1.3
	return result


func ship_upgrade_preview() -> Dictionary:
	var target := ship_level + 1
	if target > MAX_SHIP_LEVEL:
		return {"ok": false, "code": "max_level", "reason": "Niveau maximal atteint.", "level": ship_level}
	var cost := ship_upgrade_cost(target)
	if crystals < cost:
		return {"ok": false, "code": "no_crystals",
			"reason": "Cristaux insuffisants : %d cristaux requis" % cost,
			"cost": cost, "level": target}
	return {"ok": true, "cost": cost, "level": target,
		"modules": get_ship_modules().size()}


func ship_upgrade_cost(target_level: int = -1) -> int:
	## Coût fixe du palier visé, sans lien avec les modules installés. Chaque
	## niveau, du 2 au 10, est payant.
	var target := target_level if target_level > 0 else ship_level + 1
	if target <= 1 or target > MAX_SHIP_LEVEL:
		return 0
	return int(SHIP_UPGRADE_COSTS[clampi(target, 0, SHIP_UPGRADE_COSTS.size() - 1)])


func upgrade_ship() -> Dictionary:
	## Amélioration explicite du vaisseau, indépendante des modules installés.
	## Seul le châssis de base affiché sous les modules suit le niveau du
	## vaisseau : aucun module ne change de niveau ni de statistiques. Chaque
	## palier est débité en cristaux ; la montée reste purement cosmétique.
	var preview := ship_upgrade_preview()
	if not bool(preview.get("ok", false)):
		return preview
	var target := int(preview["level"])
	var cost := int(preview.get("cost", 0))
	ship_level = target
	if cost > 0:
		crystals = maxi(0, crystals - cost)
	return {"ok": true, "level": ship_level, "cost": cost,
		"modules": get_ship_modules().size(), "crystals": crystals}


func get_configuration() -> Dictionary:
	var entries: Array = []
	for module in get_ship_modules():
		entries.append({
			"id": module.id,
			"type": module.type_id,
			"level": module.level,
			"cell": [module.cell.x, module.cell.y],
			"rotation": module.rotation,
			"stats": module.stats.duplicate(true),
		})
	return {"grid": [ShipGrid.WIDTH, ShipGrid.HEIGHT], "portSize": port_size,
		"shipLevel": ship_level,
		"totals": totals(), "modules": entries}


func touch_settings() -> Dictionary:
	return {
		"touchMode": touch_mode,
		"leftHanded": touch_left_handed,
		"anchorSlot": touch_anchor_slot,
		"scale": touch_scale,
		"opacity": touch_opacity,
		"sensitivity": touch_sensitivity,
		"reducedEffects": reduced_effects,
		"effectsQuality": effects_quality,
		"fpsCap": fps_cap,
		"haptics": touch_haptics_enabled,
	}


func apply_touch_settings(settings: Dictionary) -> void:
	## Assainit les valeurs relues d'une sauvegarde ou d'un test : une entrée
	## invalide retombe sur le réglage par défaut sans jamais bloquer le jeu.
	var mode := str(settings.get("touchMode", "float"))
	touch_mode = mode if mode in ["fixed", "dynamic"] else "float"
	touch_left_handed = bool(settings.get("leftHanded", false))
	touch_anchor_slot = clampi(int(settings.get("anchorSlot", 0)), 0, 1)
	touch_scale = clampf(float(settings.get("scale", 1.0)), 0.75, 1.35)
	touch_opacity = clampf(float(settings.get("opacity", 1.0)), 0.25, 1.0)
	touch_sensitivity = clampf(float(settings.get("sensitivity", 1.0)), 0.5, 2.0)
	var quality := str(settings.get("effectsQuality", ""))
	if quality not in ["low", "medium", "high"]:
		# Anciennes sauvegardes : le booléen effets réduits donne faible/élevé.
		quality = "low" if bool(settings.get("reducedEffects", false)) else "high"
	effects_quality = quality
	reduced_effects = quality == "low"
	fps_cap = 30 if int(settings.get("fpsCap", 60)) == 30 else 60
	touch_haptics_enabled = bool(settings.get("haptics", true))


func cycle_touch_setting(setting: String) -> void:
	## Fait tourner un réglage tactile parmi ses paliers préréglés. Les paliers
	## sont volontairement discrets pour rester faciles à doser au doigt.
	apply_touch_settings(cycled_touch_settings(touch_settings(), setting))


static func cycled_touch_settings(settings: Dictionary, setting: String) -> Dictionary:
	## Version sans état d'un cycle de réglage : partagée par le menu de pause
	## et les tests, elle ne dépend d'aucun catalogue chargé.
	var out := settings.duplicate(true)
	match setting:
		"mode":
			# Trois comportements : libre (base sous le doigt), fixe (base
			# ancrée) et dynamique (la base suit le pouce en butée).
			match str(out.get("touchMode", "float")):
				"float":
					out["touchMode"] = "fixed"
				"fixed":
					out["touchMode"] = "dynamic"
				_:
					out["touchMode"] = "float"
		"handed":
			out["leftHanded"] = not bool(out.get("leftHanded", false))
		"anchor":
			out["anchorSlot"] = 1 - clampi(int(out.get("anchorSlot", 0)), 0, 1)
		"scale":
			out["scale"] = _next_step(TOUCH_SCALE_STEPS,
				clampf(float(out.get("scale", 1.0)), 0.75, 1.35))
		"opacity":
			out["opacity"] = _next_step(TOUCH_OPACITY_STEPS,
				clampf(float(out.get("opacity", 1.0)), 0.25, 1.0))
		"sensitivity":
			out["sensitivity"] = _next_step(TOUCH_SENSITIVITY_STEPS,
				clampf(float(out.get("sensitivity", 1.0)), 0.5, 2.0))
		"effects":
			# Profils graphiques : élevé → moyen → faible → élevé.
			var quality := str(out.get("effectsQuality",
				"low" if bool(out.get("reducedEffects", false)) else "high"))
			var next_quality := "high"
			if quality == "high":
				next_quality = "medium"
			elif quality == "medium":
				next_quality = "low"
			out["effectsQuality"] = next_quality
			out["reducedEffects"] = next_quality == "low"
		"fps":
			out["fpsCap"] = 30 if int(out.get("fpsCap", 60)) == 60 else 60
		"haptics":
			out["haptics"] = not bool(out.get("haptics", true))
	return out


static func _next_step(steps: Array, current: float) -> float:
	for index in range(steps.size()):
		if is_equal_approx(float(steps[index]), current):
			return float(steps[(index + 1) % steps.size()])
	for step in steps:
		if float(step) > current + 0.001:
			return float(step)
	return float(steps[0])


func to_dict() -> Dictionary:
	var entries: Array = []
	for module in modules.values():
		entries.append(module.to_dict())
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _id_number(str(a["id"])) < _id_number(str(b["id"])))
	return {
		"schema": SCHEMA,
		"saveVersion": SAVE_VERSION,
		"portSize": port_size,
		"shipLevel": ship_level,
		"crystals": crystals,
		"crystalsR": crystals_r,
		"crystalsG": crystals_g,
		"crystalsB": crystals_b,
		"engineers": engineers,
		"level": {"x": current_level.x, "y": current_level.y},
		"completed": {"x": completed_level.x, "y": completed_level.y},
		"maxCompleted": max_completed_level,
		"levels": completed_levels.duplicate(true),
		"levelResources": _level_resources.duplicate(true),
		"unlockedModules": unlocked_modules.duplicate(true),
		"containers": containers.duplicate(),
		"achievements": achievements.duplicate(true),
		"achievementCounts": achievement_counts.duplicate(true),
		"tries": tries,
		"score": score,
		"farmBestWave": farm_best_wave,
		"farmRuns": farm_runs,
		"farmBestCombo": farm_best_combo,
		"farmTotalCrystals": farm_total_crystals,
		"pendingReward": pending_reward.duplicate(true),
		"accessibility": touch_settings(),
		"nextId": next_id,
		"modules": entries,
	}


func to_json(indent: String = "  ") -> String:
	return JSON.stringify(to_dict(), indent, false)


static func migrate_save(data: Dictionary) -> Dictionary:
	## Migration explicite des sauvegardes antérieures vers `SAVE_VERSION`.
	## Version 1 → 2 : ajout des retours haptiques (actifs par défaut) et des
	## trois modes de joystick. Les champs absents gardent leur valeur par défaut,
	## aucune progression existante n'est modifiée.
	var out := data.duplicate(true)
	var version := int(out.get("saveVersion", 1))
	if version < 1:
		version = 1
	var raw_accessibility: Variant = out.get("accessibility", {})
	var accessibility: Dictionary = raw_accessibility \
		if typeof(raw_accessibility) == TYPE_DICTIONARY else {}
	if version <= 1:
		if not accessibility.has("haptics"):
			accessibility["haptics"] = true
	if version <= 2:
		# Version 3 : trois profils graphiques et limite 30/60 FPS.
		if not accessibility.has("effectsQuality"):
			accessibility["effectsQuality"] = "low" \
				if bool(accessibility.get("reducedEffects", false)) else "high"
		if not accessibility.has("fpsCap"):
			accessibility["fpsCap"] = 60
	if version <= 2:
		out["accessibility"] = accessibility
	out["saveVersion"] = SAVE_VERSION
	return out


func from_dict(data: Dictionary) -> bool:
	if str(data.get("schema", SCHEMA)) != SCHEMA:
		error = "schéma de sauvegarde inconnu"
		return false
	var raw_version: Variant = data.get("saveVersion", 1)
	if typeof(raw_version) != TYPE_INT and typeof(raw_version) != TYPE_FLOAT:
		error = "version de sauvegarde invalide"
		return false
	if typeof(raw_version) == TYPE_FLOAT and not is_equal_approx(raw_version, floor(raw_version)):
		error = "version de sauvegarde invalide"
		return false
	var version := int(raw_version)
	if version < 1:
		error = "version de sauvegarde invalide"
		return false
	if version > SAVE_VERSION:
		error = "sauvegarde trop récente (version %d)" % version
		return false
	var migrated := migrate_save(data)
	# La lecture est transactionnelle : une sauvegarde corrompue ne doit pas
	# laisser un profil partiellement chargé (modules déjà ajoutés, progression
	# déjà remplacée). Le candidat n'est adopté qu'après validation complète.
	var candidate := ShipState.new(catalog)
	if not candidate._from_dict_in_place(migrated):
		error = candidate.error
		return false
	_adopt(candidate)
	error = ""
	return true


func _from_dict_in_place(data: Dictionary) -> bool:
	clear()
	port_size = clampi(int(data.get("portSize", 13)), 1, 45)
	crystals = maxi(0, int(data.get("crystals", 0)))
	_load_progress(data)
	if not _load_pending_reward(data.get("pendingReward", {})):
		return false
	if not _load_level_resources(data.get("levelResources", {})):
		return false
	var raw_entries: Variant = data.get("modules", [])
	if typeof(raw_entries) != TYPE_ARRAY:
		error = "liste de modules invalide"
		return false
	var entries: Array = raw_entries
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			error = "entrée de module invalide"
			return false
		var entry: Dictionary = value
		var type_id := int(entry.get("type", -1))
		var level := int(entry.get("level", 1))
		var raw_crafted: Variant = entry.get("crafted", {})
		if typeof(raw_crafted) != TYPE_DICTIONARY:
			error = "statistiques de module invalides"
			return false
		var crafted: Dictionary = raw_crafted
		var location := str(entry.get("location", "store"))
		if location != "ship" and location != "store":
			error = "emplacement de module inconnu : %s" % location
			return false
		var raw_cell: Variant = entry.get("cell", [-1, -1])
		if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2:
			error = "coordonnées de module invalides"
			return false
		var cell_array: Array = raw_cell
		var module := catalog.make_module(type_id, level, location,
			Vector2i(-1, -1), int(entry.get("rotation", 0)), crafted)
		if module == null:
			error = "module impossible à reconstruire : type %d niveau %d" % [type_id, level]
			return false
		module.paid_price = int(entry.get("paidPrice", module.price))
		module.id = str(entry.get("id", "m%d" % next_id))
		if module.id.is_empty() or modules.has(module.id):
			error = "identifiant de module dupliqué : %s" % module.id
			return false
		module.cell = Vector2i(int(cell_array[0]), int(cell_array[1]))
		module.location = location
		module.rotation = int(entry.get("rotation", 0))
		if module.location == "ship":
			var placed := grid.place(module.id, module.cell, module.footprint,
				module.rotation, module.allowed_rotations)
			if not bool(placed.get("ok", false)):
				error = "sauvegarde incohérente : " + str(placed.get("reason", "collision"))
				return false
		modules[module.id] = module
		next_id = maxi(next_id, _id_number(module.id) + 1)
	next_id = maxi(next_id, int(data.get("nextId", 1)))
	# Les sauvegardes antérieures n'ont pas `shipLevel` : le vaisseau repart au
	# niveau 1. Le niveau du vaisseau ne touche jamais aux modules chargés :
	# chacun garde son propre niveau et ses statistiques de catalogue.
	ship_level = clampi(int(data.get("shipLevel", 1)), 1, MAX_SHIP_LEVEL)
	if not is_valid():
		var valid := validate_ship()
		error = str(valid.get("reason", "vaisseau invalide"))
		return false
	return true


func _adopt(candidate: ShipState) -> void:
	catalog = candidate.catalog
	grid = candidate.grid
	modules = candidate.modules
	port_size = candidate.port_size
	ship_level = candidate.ship_level
	crystals = candidate.crystals
	crystals_r = candidate.crystals_r
	crystals_g = candidate.crystals_g
	crystals_b = candidate.crystals_b
	engineers = candidate.engineers
	current_level = candidate.current_level
	completed_level = candidate.completed_level
	max_completed_level = candidate.max_completed_level
	completed_levels = candidate.completed_levels
	_level_resources = candidate._level_resources.duplicate(true)
	unlocked_modules = candidate.unlocked_modules
	containers = candidate.containers
	achievements = candidate.achievements
	achievement_counts = candidate.achievement_counts
	tries = candidate.tries
	score = candidate.score
	farm_best_wave = candidate.farm_best_wave
	farm_runs = candidate.farm_runs
	farm_best_combo = candidate.farm_best_combo
	farm_total_crystals = candidate.farm_total_crystals
	pending_reward = candidate.pending_reward.duplicate(true)
	award_rng = candidate.award_rng
	touch_mode = candidate.touch_mode
	touch_left_handed = candidate.touch_left_handed
	touch_anchor_slot = candidate.touch_anchor_slot
	touch_scale = candidate.touch_scale
	touch_opacity = candidate.touch_opacity
	touch_sensitivity = candidate.touch_sensitivity
	reduced_effects = candidate.reduced_effects
	effects_quality = candidate.effects_quality
	fps_cap = candidate.fps_cap
	touch_haptics_enabled = candidate.touch_haptics_enabled
	next_id = candidate.next_id


func load_from_file(path: String) -> bool:
	## Après une coupure entre le renommage de l'ancienne sauvegarde et celui
	## du fichier temporaire, le fichier principal peut manquer ou être
	## incomplet. `.bak` est alors le dernier profil complet connu.
	## Un `.tmp` complet est une sauvegarde qui n'a pas pu être renommée
	## (kill pendant l'écriture). Il est plus récent que le principal : le
	## lire en premier évite de ressusciter l'ancien profil après un reset.
	var candidates: Array = []
	var reset_marker := path + ".reset"
	var stale_reset_marker := ""
	if FileAccess.file_exists(reset_marker):
		# Un marqueur plus ancien que le profil principal ne doit pas écraser
		# une progression plus récente, mais reste un secours si ce profil
		# devient illisible.
		if _reset_marker_is_fresh(path, reset_marker):
			candidates.append(reset_marker)
		else:
			stale_reset_marker = reset_marker
	if FileAccess.file_exists(path + ".tmp"):
		candidates.append(path + ".tmp")
	candidates.append(path)
	# Les secours les plus récents d'abord : un `.bak` postérieur au marqueur
	# doit gagner, sinon une vieille photo de reset écraserait une progression
	# plus récente. Égalité : marqueur, puis `.prev`, puis `.bak`.
	var fallbacks: Array[String] = []
	if not stale_reset_marker.is_empty():
		fallbacks.append(stale_reset_marker)
	for suffix in [".prev", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			fallbacks.append(path + suffix)
	fallbacks.sort_custom(_newer_candidate)
	candidates.append_array(fallbacks)
	var had_candidate := false
	for candidate_value in candidates:
		var candidate := str(candidate_value)
		if not FileAccess.file_exists(candidate):
			continue
		had_candidate = true
		var file := FileAccess.open(candidate, FileAccess.READ)
		if file == null:
			continue
		var json_text := file.get_as_text()
		var parsed: Variant = JSON.parse_string(json_text)
		file.close()
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		if from_dict(parsed):
			var repaired := true
			if candidate != path:
				push_warning("[ShipState] sauvegarde principale restaurée depuis %s"
					% candidate.get_file())
				repaired = _persist_recovered_profile(path)
			if repaired and candidate != path:
				# Le marqueur a servi, ou un secours plus récent l'a rendu
				# obsolète : dans les deux cas il ne doit pas resservir.
				if FileAccess.file_exists(reset_marker):
					if not _clear_reset_marker(path):
						push_warning("[ShipState] marqueur de reset non supprimé")
			_protected_saves.erase(_save_key(path))
			error = ""
			return true
	if not had_candidate:
		error = "sauvegarde absente"
		return false
	# Les deux copies existent mais aucune n'est exploitable : les protéger
	# plutôt que laisser un profil neuf les remplacer au prochain passage.
	_protected_saves[_save_key(path)] = true
	if error.is_empty():
		error = "sauvegarde illisible : fichiers conservés"
	else:
		error = "sauvegarde illisible (%s) : fichiers conservés" % error
	return false


static func _newer_candidate(a: String, b: String) -> bool:
	var a_time := FileAccess.get_modified_time(App.absolute_path(a))
	var b_time := FileAccess.get_modified_time(App.absolute_path(b))
	if a_time == b_time:
		return a.ends_with(".reset")
	return a_time > b_time


static func _save_key(path: String) -> String:
	## Comparaison de chemins indépendante du séparateur et de la casse Windows.
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path).to_lower()
	if path.is_absolute_path():
		return path.to_lower()
	return ProjectSettings.globalize_path("res://" + path).to_lower()


static func is_save_protected(path: String) -> bool:
	## Une protection devient caduque si l'utilisateur ou un test supprime les
	## deux fichiers : un nouveau profil peut alors être enregistré.
	var key := _save_key(path)
	if not _protected_saves.has(key):
		return false
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		_protected_saves.erase(key)
		return false
	return true


func _persist_recovered_profile(path: String) -> bool:
	## Le secours est valide mais le principal manque ou est corrompu. On
	## reconstruit les deux copies pour qu'un repli ultérieur ne revienne pas
	## à l'état incomplet. Le secours n'est remplacé qu'après le principal.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		push_warning("[ShipState] profil réel non réparé en mode test")
		return false
	var json_text := to_json() + "\n"
	if not _rewrite_recovered_save(path, json_text):
		return false
	if not _rewrite_recovered_save(path + ".bak", json_text):
		push_warning("[ShipState] secours non réécrit")
		return false
	return true


func _rewrite_recovered_save(path: String, json_text: String) -> bool:
	## Remplace une copie sans supprimer l'ancienne avant le renommage : une
	## coupure laisse soit l'ancienne copie, soit la nouvelle, jamais un trou.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		push_warning("[ShipState] profil réel non réparé en mode test")
		return false
	var temporary := path + ".tmp"
	## `.prev` est l'archive interne du writer et ne doit jamais être
	## supprimée avant le succès final.
	var previous := path + ".prev"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("[ShipState] réparation impossible : écriture temporaire")
		return false
	file.store_string(json_text)
	file.flush()
	file.close()
	if FileAccess.file_exists(previous):
		DirAccess.remove_absolute(previous)
	if FileAccess.file_exists(path):
		var archive_error := DirAccess.rename_absolute(path, previous)
		if archive_error != OK:
			push_warning("[ShipState] réparation impossible : %s" % error_string(archive_error))
			DirAccess.remove_absolute(temporary)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, path)
	if rename_error != OK:
		if FileAccess.file_exists(previous):
			DirAccess.rename_absolute(previous, path)
		push_warning("[ShipState] réparation impossible : %s" % error_string(rename_error))
		DirAccess.remove_absolute(temporary)
		return false
	if FileAccess.file_exists(previous):
		DirAccess.remove_absolute(previous)
	return true


func save_reset_to_file(path: String, force := false) -> bool:
	## Variante utilisée après une victoire finale. Un marqueur `.reset` est
	## écrit avant le `.tmp` : même si le processus est tué pendant l'écriture
	## du profil principal, le prochain démarrage sait que le profil neuf doit
	## gagner. L'écriture normale déplace l'ancien profil dans `.bak` ; le
	## secours est ensuite remplacé par le profil reset pour éviter qu'une
	## corruption ultérieure ne ressuscite l'ancienne progression.
	if not _write_reset_marker(path):
		return false
	if not save_to_file(path, force, true):
		return false
	if not _mirror_reset_backup(path):
		return false
	if not _clear_reset_marker(path):
		return false
	return true


func _reset_marker_is_fresh(path: String, marker: String) -> bool:
	## Le marqueur n'est prioritaire que s'il a été écrit après le profil
	## principal. Sans profil principal (kill pendant le reset), il gagne.
	var absolute_profile := App.absolute_path(path)
	var absolute_marker := App.absolute_path(marker)
	if not FileAccess.file_exists(absolute_profile):
		return true
	var profile_time := FileAccess.get_modified_time(absolute_profile)
	var marker_time := FileAccess.get_modified_time(absolute_marker)
	return marker_time >= profile_time


func _write_reset_marker(path: String) -> bool:
	var absolute := App.absolute_path(path)
	var marker := absolute + ".reset"
	var temporary := marker + ".tmp"
	if FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		error = "marqueur de reset impossible : %s" % path
		return false
	file.store_string(to_json() + "\n")
	file.flush()
	file.close()
	if FileAccess.file_exists(marker):
		var remove_error := DirAccess.remove_absolute(marker)
		if remove_error != OK:
			DirAccess.remove_absolute(temporary)
			error = "ancien marqueur de reset non remplaçable : %s" % error_string(remove_error)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, marker)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary)
		error = "marqueur de reset non finalisé : %s" % error_string(rename_error)
		return false
	return true


func _clear_reset_marker(path: String) -> bool:
	var absolute: String = App.absolute_path(path)
	for suffix in [".reset", ".reset.tmp"]:
		var marker: String = absolute + str(suffix)
		if FileAccess.file_exists(marker):
			var remove_error := DirAccess.remove_absolute(marker)
			if remove_error != OK:
				error = "marqueur de reset non supprimable : %s" % error_string(remove_error)
				return false
	return true


func _mirror_reset_backup(path: String) -> bool:
	var absolute := App.absolute_path(path)
	var backup := absolute + ".bak"
	var temporary := absolute + ".bak.tmp"
	if FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		error = "copie de secours impossible : %s" % path
		return false
	file.store_string(to_json() + "\n")
	file.flush()
	file.close()
	if FileAccess.file_exists(backup):
		var remove_error := DirAccess.remove_absolute(backup)
		if remove_error != OK:
			DirAccess.remove_absolute(temporary)
			error = "ancienne copie de secours non remplaçable : %s" % error_string(remove_error)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, backup)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary)
		error = "copie de secours non finalisée : %s" % error_string(rename_error)
		return false
	error = ""
	return true


func save_to_file(path: String, force := false, keep_reset_marker := false) -> bool:
	## Écriture atomique : le JSON complet est d'abord écrit dans `.tmp`, puis
	## remplacé. Une fermeture pendant l'écriture ne peut pas tronquer le profil.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		error = "écriture du profil réel interdite pendant les tests"
		return false
	if is_save_protected(path):
		if not force:
			error = "sauvegarde illisible conservée : écriture refusée"
			return false
		_archive_unreadable(path)
		_protected_saves.erase(_save_key(path))
	var absolute := App.absolute_path(path)
	var directory := absolute.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var temporary := absolute + ".tmp"
	var backup := absolute + ".bak"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		error = "écriture impossible : %s" % path
		return false
	file.store_string(to_json() + "\n")
	file.flush()
	file.close()
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(backup)
		var backup_error := DirAccess.rename_absolute(absolute, backup)
		if backup_error != OK:
			error = "sauvegarde précédente non déplaçable : %s" % error_string(backup_error)
			DirAccess.remove_absolute(temporary)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, absolute)
	if rename_error != OK:
		error = "remplacement atomique impossible : %s" % error_string(rename_error)
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, absolute)
		DirAccess.remove_absolute(temporary)
		return false
	# Le .bak reste en place : il sert de secours si le fichier principal
	# devient illisible après une fermeture brutale. Le profil est déjà écrit ;
	# un simple échec de suppression du marqueur ne doit pas faire croire à
	# l'appelant que la sauvegarde a échoué. On réécrit alors le marqueur avec
	# le profil courant pour qu'il ne puisse pas ressusciter un état antérieur.
	if not keep_reset_marker and not _clear_reset_marker(path):
		push_warning("[ShipState] marqueur de reset non supprimé ; marqueur aligné sur le profil")
		_write_reset_marker(path)
		error = ""
	return true

func _archive_unreadable(path: String) -> void:
	## Réinitialisation explicitement demandée : on garde une copie des fichiers
	## illisibles avant que l'écriture atomique ne les remplace.
	for source_value in [path, path + ".bak"]:
		var source := str(source_value)
		if not FileAccess.file_exists(source):
			continue
		var target := source + ".corrupt"
		if FileAccess.file_exists(target):
			continue
		var input := FileAccess.open(source, FileAccess.READ)
		if input == null:
			continue
		var content := input.get_as_text()
		input.close()
		var output := FileAccess.open(target, FileAccess.WRITE)
		if output == null:
			continue
		output.store_string(content)
		output.flush()
		output.close()


func export_as3_ship() -> String:
	var entries: Array = []
	for module in get_ship_modules():
		var text := "%d,%d" % [module.type_id, module.level]
		if module.type_id == 50:
			## Les PV exportés sont ceux du catalogue du module fabriqué : le
			## niveau du vaisseau ne modifie jamais ses statistiques.
			var base_stats := catalog.stats_for(module.type_id, module.level, module.crafted)
			text += ",%d,%d,%d,%d,%d" % [
				int(base_stats.get("damage", 0)), int(base_stats.get("range", 0)),
				int(base_stats.get("bulletsCount", 0)), int(base_stats.get("HP", 0)),
				int(base_stats.get("price", module.price)),
			]
		text += ",%d,%d" % [module.cell.x, module.cell.y]
		entries.append({"text": text, "cell": module.cell})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: Vector2i = a["cell"]
		var cb: Vector2i = b["cell"]
		if ca.y == cb.y:
			return ca.x < cb.x
		return ca.y < cb.y)
	var result: Array = []
	for entry in entries:
		result.append(str(entry["text"]))
	return "#".join(result)


func import_as3_ship(text: String) -> bool:
	clear()
	if text.strip_edges().is_empty():
		error = "sauvegarde AS3 vide"
		return false
	for raw in text.split("#"):
		if raw.strip_edges().is_empty():
			continue
		var parts := raw.split(",")
		if parts.size() < 4:
			error = "entrée AS3 incomplète : %s" % raw
			return false
		var type_id := int(parts[0])
		var level := int(parts[1])
		var crafted: Dictionary = {}
		var cell_offset := 2
		if type_id == 50:
			if parts.size() < 9:
				error = "module fabriqué AS3 incomplet"
				return false
			crafted = {
				"damage": int(parts[2]), "range": int(parts[3]),
				"bulletsCount": int(parts[4]), "HP": int(parts[5]),
				"price": int(parts[6]),
			}
			cell_offset = 7
		var cell := Vector2i(int(parts[cell_offset]), int(parts[cell_offset + 1]))
		var module := add_module(type_id, level, "ship", cell, 0, crafted)
		if module == null:
			error = "import AS3 impossible pour %s" % raw
			return false
	if not is_valid():
		var valid := validate_ship()
		error = str(valid.get("reason", "vaisseau AS3 invalide"))
		return false
	return true


func clear() -> void:
	grid.clear()
	modules.clear()
	port_size = 13
	crystals = 0
	next_id = 1
	error = ""
	_reset_progress()


func reset_after_win() -> bool:
	## WinRoom.as : `giveIt("WINNER")` puis `GameplayScene.reset()`. Dans
	## l'APK, les trophées vivent dans un SharedObject permanent : ils
	## survivent donc au reset. Ici ils sont dans le profil ; on repart du
	## profil de départ canonique puis on restaure uniquement les trophées et
	## leurs compteurs. Aucun autre champ (cristaux, port, modules, niveaux,
	## ressources, essais, score, récompense en attente) n'est conservé.
	## Retourne faux sans modifier le profil si le catalogue ne permet pas de
	## construire un vaisseau de départ valide : mieux vaut conserver l'ancien
	## profil que d'en sauvegarder un vide.
	var saved_achievements: Dictionary = achievements.duplicate(true)
	var saved_counts: Dictionary = achievement_counts.duplicate(true)
	var saved_accessibility := touch_settings()
	var fresh := ShipState.create_default(catalog)
	if fresh == null:
		error = "reset impossible : profil de départ indisponible"
		return false
	var fresh_valid := fresh.validate_ship()
	if not fresh.error.is_empty() or not bool(fresh_valid.get("ok", false)):
		error = "reset impossible : %s" % (fresh.error if not fresh.error.is_empty()
			else str(fresh_valid.get("reason", "vaisseau de départ invalide")))
		return false
	_adopt(fresh)
	achievements = saved_achievements
	achievement_counts = saved_counts
	apply_touch_settings(saved_accessibility)
	error = ""
	return true


func _reset_progress() -> void:
	apply_touch_settings({})
	ship_level = 1
	crystals_r = 1
	crystals_g = 1
	crystals_b = 1
	engineers = 3
	current_level = Vector2i.ZERO
	completed_level = Vector2i(-1, 0)
	max_completed_level = 0
	completed_levels.clear()
	_level_resources.clear()
	unlocked_modules.clear()
	for pair in ProgressRules.starting_unlocked():
		unlocked_modules.append(pair.duplicate())
	containers.clear()
	achievements.clear()
	achievement_counts.clear()
	tries = 0
	score = 0
	farm_best_wave = 0
	farm_runs = 0
	farm_best_combo = 0
	farm_total_crystals = 0
	pending_reward.clear()
	award_rng = AS3Random.new(0)


func _load_progress(data: Dictionary) -> void:
	var raw_accessibility: Variant = data.get("accessibility", {})
	apply_touch_settings((raw_accessibility as Dictionary) \
		if typeof(raw_accessibility) == TYPE_DICTIONARY else {})
	crystals_r = int(data.get("crystalsR", data.get("crystals_r", 1)))
	crystals_g = int(data.get("crystalsG", data.get("crystals_g", 1)))
	crystals_b = int(data.get("crystalsB", data.get("crystals_b", 1)))
	engineers = int(data.get("engineers", data.get("ingenersCount", 3)))
	var level_data: Variant = data.get("level", {})
	if typeof(level_data) == TYPE_DICTIONARY:
		current_level = Vector2i(int(level_data.get("x", 0)), int(level_data.get("y", 0)))
	else:
		current_level = Vector2i(int(data.get("currentLevelX", 0)), int(data.get("currentLevelY", 0)))
	var completed_data: Variant = data.get("completed", {})
	if typeof(completed_data) == TYPE_DICTIONARY:
		completed_level = Vector2i(int(completed_data.get("x", -1)), int(completed_data.get("y", 0)))
	else:
		completed_level = Vector2i(int(data.get("completedLevelX", -1)), int(data.get("completedLevelY", 0)))
	max_completed_level = int(data.get("maxCompleted", data.get("maxCompletedLevelNum", 0)))
	completed_levels.clear()
	var raw_levels: Variant = data.get("levels", {})
	if typeof(raw_levels) == TYPE_DICTIONARY:
		for key in raw_levels.keys():
			if bool(raw_levels[key]):
				completed_levels[str(key)] = true
	elif typeof(raw_levels) == TYPE_ARRAY:
		for value in raw_levels:
			completed_levels[str(value)] = true
	if completed_level.x >= 0:
		completed_levels[_level_key(completed_level.x, completed_level.y)] = true
		max_completed_level = maxi(max_completed_level, completed_level.x)
	unlocked_modules.clear()
	var raw_unlocked: Variant = data.get("unlockedModules", data.get("unlocked", []))
	if typeof(raw_unlocked) == TYPE_ARRAY:
		for value in raw_unlocked:
			if typeof(value) == TYPE_ARRAY and value.size() >= 2:
				unlocked_modules.append([int(value[0]), int(value[1])])
			elif typeof(value) == TYPE_DICTIONARY:
				unlocked_modules.append([int(value.get("type", -1)), int(value.get("level", 1))])
	elif typeof(raw_unlocked) == TYPE_DICTIONARY:
		for key in raw_unlocked.keys():
			unlocked_modules.append([int(key), int(raw_unlocked[key])])
	if unlocked_modules.is_empty():
		for pair in ProgressRules.starting_unlocked():
			unlocked_modules.append(pair.duplicate())
	containers.clear()
	for value in data.get("containers", []):
		containers.append(int(value))
	var raw_achievements: Variant = data.get("achievements", {})
	if typeof(raw_achievements) == TYPE_DICTIONARY:
		achievements = (raw_achievements as Dictionary).duplicate(true)
	achievement_counts.clear()
	var raw_counts: Variant = data.get("achievementCounts", {})
	if typeof(raw_counts) == TYPE_DICTIONARY:
		for key in (raw_counts as Dictionary).keys():
			achievement_counts[str(key)] = maxi(0, int((raw_counts as Dictionary)[key]))
	for key in achievements.keys():
		if bool(achievements[key]):
			achievement_counts[str(key)] = maxi(int(achievement_counts.get(str(key), 0)),
				achievement_target(str(key)))
	tries = maxi(0, int(data.get("tries", 0)))
	score = maxi(0, int(data.get("score", 0)))
	farm_best_wave = maxi(0, int(data.get("farmBestWave", 0)))
	farm_runs = maxi(0, int(data.get("farmRuns", 0)))
	farm_best_combo = maxi(0, int(data.get("farmBestCombo", 0)))
	farm_total_crystals = maxi(0, int(data.get("farmTotalCrystals", 0)))


func _load_level_resources(raw: Variant) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		error = "ressources de niveau invalides"
		return false
	var saved := raw as Dictionary
	for key in saved:
		if typeof(saved[key]) != TYPE_ARRAY:
			error = "liste de ressources invalide"
			return false
		for value in saved[key]:
			if typeof(value) != TYPE_DICTIONARY:
				error = "ressource invalide"
				return false
			var entry := value as Dictionary
			if typeof(entry.get("kind")) != TYPE_STRING \
					or str(entry["kind"]) not in ["res_C", "res_R", "res_G", "res_B", "res_f", "res_cont", "res_aust", "res_enginer"]:
				error = "type de ressource invalide"
				return false
			for coordinate in ["x", "y"]:
				if typeof(entry.get(coordinate)) not in [TYPE_INT, TYPE_FLOAT] \
						or not is_finite(float(entry[coordinate])):
					error = "position de ressource invalide"
					return false
	_level_resources = saved.duplicate(true)
	return true


func _load_pending_reward(raw: Variant) -> bool:
	if typeof(raw) != TYPE_DICTIONARY:
		error = "récompense en attente invalide"
		return false
	var pending := raw as Dictionary
	if pending.is_empty():
		return true
	for key in ["levelX", "levelY", "crystals"]:
		if not pending.has(key) or typeof(pending[key]) not in [TYPE_INT, TYPE_FLOAT]:
			error = "récompense en attente invalide : %s" % key
			return false
	if int(pending["levelX"]) < 0 or int(pending["levelX"]) > ProgressRules.FINAL_LEVEL \
			or int(pending["crystals"]) < 0:
		error = "récompense en attente hors limites"
		return false
	if pending.has("stored") and (
			typeof(pending["stored"]) not in [TYPE_INT, TYPE_FLOAT]
			or int(pending["stored"]) < 0):
		error = "compteur de butin en attente invalide"
		return false
	if pending.has("grabber") and (
			typeof(pending["grabber"]) not in [TYPE_INT, TYPE_FLOAT]
			or int(pending["grabber"]) < 0
			or int(pending["grabber"]) > ProgressRules.GRABBER_MAX_LEVEL):
		error = "déblocage de grappin en attente invalide"
		return false
	if typeof(pending.get("options")) != TYPE_ARRAY or (pending["options"] as Array).size() > 2:
		error = "choix de récompense invalides"
		return false
	if str(pending.get("returnRoute", "")) not in ["hangar", "map"]:
		error = "destination de récompense invalide"
		return false
	for value in pending["options"]:
		if typeof(value) != TYPE_DICTIONARY:
			error = "choix de récompense invalide"
			return false
		var choice := value as Dictionary
		if typeof(choice.get("type")) not in [TYPE_INT, TYPE_FLOAT] \
				or typeof(choice.get("level")) not in [TYPE_INT, TYPE_FLOAT] \
				or catalog.make_module(int(choice["type"]), int(choice["level"])) == null:
			error = "module de récompense invalide"
			return false
	pending_reward = pending.duplicate(true)
	return true


func is_level_completed(level_x: int, level_y: int) -> bool:
	return bool(completed_levels.get(_level_key(level_x, level_y), false))


func has_level_resources(level_x: int, level_y: int) -> bool:
	return _level_resources.has(_level_key(level_x, level_y))


func has_any_level_resources() -> bool:
	return not _level_resources.is_empty()


func saved_level_resources(level_x: int, level_y: int) -> Variant:
	## Instantané des ressources au sol de cette planète, ou null si elle
	## n'a jamais été quittée en cours de partie. La copie protège l'état
	## sauvegardé des mutations faites par l'appelant.
	var saved: Variant = _level_resources.get(_level_key(level_x, level_y), null)
	if saved is Array:
		return (saved as Array).duplicate(true)
	return null


func store_level_resources(level_x: int, level_y: int, entries: Array) -> void:
	## L'appelant garde la propriété de son tableau : le profil en conserve
	## une copie indépendante.
	_level_resources[_level_key(level_x, level_y)] = entries.duplicate(true)


func level_available(level_x: int, level_y: int = 0) -> bool:
	return ProgressRules.is_level_available(self, level_x, level_y)


func complete_level(level_x: int, level_y: int) -> bool:
	## GameplayScene.completeLevel + recalcMaxCompletedLeve. Idempotent :
	## rejouer un niveau déjà terminé n'ajoute aucun doublon ni récompense.
	if level_x < 0 or level_x > ProgressRules.FINAL_LEVEL:
		return false
	var key := _level_key(level_x, level_y)
	_level_resources.erase(key)
	var first_time := not completed_levels.has(key)
	completed_levels[key] = true
	completed_level = Vector2i(level_x, level_y)
	max_completed_level = maxi(max_completed_level, level_x)
	return first_time


func mark_try() -> void:
	tries += 1


func container_value_for_level(level_x: int) -> int:
	## Même valeur qu'un conteneur ramassé sur cette planète.
	return maxi(1, int(float(level_x) / 3.0) + 1)


func add_container(value: int = -1) -> void:
	containers.append(value if value != -1 else container_value_for_level(current_level.x))


func apply_collected_resources(items: Array) -> Dictionary:
	## Resource.applyCollectedResourcesToBase, appelé par GameplayScene.onHide
	## pour chaque module encore vivant. `res_C` n'a aucune branche dans
	## l'original : il n'est donc pas inventé ici.
	var applied := {"R": 0, "G": 0, "B": 0, "containers": 0, "port": 0, "engineers": 0}
	for value in items:
		var kind := str(value)
		match kind:
			"res_R":
				crystals_r += 1
				applied["R"] = int(applied["R"]) + 1
			"res_G":
				crystals_g += 1
				applied["G"] = int(applied["G"]) + 1
			"res_B":
				crystals_b += 1
				applied["B"] = int(applied["B"]) + 1
			"res_cont":
				add_container()
				applied["containers"] = int(applied["containers"]) + 1
			"res_aust":
				add_container(-20)
				give_achievement("SAVE20")
				applied["containers"] = int(applied["containers"]) + 1
			"res_enginer":
				add_container(-30)
				give_achievement("SAVE20")
				applied["containers"] = int(applied["containers"]) + 1
	return applied


func open_container() -> Dictionary:
	## Conteneur positif : module du niveau indiqué (le type vient du tirage
	## d'amélioration, faute de champ type dans CONTAINERS). -30 = ingénieur,
	## -20 = extension du port, d'après getBoxType/addEnginer/increasePort.
	if containers.is_empty():
		return {"ok": false, "reason": "aucun conteneur"}
	var value := int(containers.pop_front())
	if value == -30:
		engineers += 1
		return {"ok": true, "kind": "engineer", "engineers": engineers}
	if value == -20:
		if port_size >= ProgressRules.MAX_PORT_SIZE:
			containers.push_front(value)
			return {"ok": false, "reason": "port déjà complet"}
		port_size += 1
		if port_size >= ProgressRules.MAX_PORT_SIZE:
			give_achievement("BUILD45")
		return {"ok": true, "kind": "port", "portSize": port_size}
	var award := ProgressRules.roll_award(self, maxi(0, value))
	if award.is_empty():
		containers.push_front(value)
		return {"ok": false, "reason": "aucune amélioration disponible"}
	var module := add_module(int(award["type"]), int(award["level"]), "store")
	if module == null:
		containers.push_front(value)
		return {"ok": false, "reason": error}
	# Une caisse qui donne une arme de niveau supérieur rend ce niveau acquis :
	# il est enregistré comme débloqué, sinon la proposition de fin de niveau
	# redemanderait le niveau que le joueur a déjà en main. Les armes aliens
	# (ALIENGUN) sont exclues : elles ne comptent jamais comme débloquées.
	if module.type_id != ProgressRules.ALIENGUN_TYPE:
		ProgressRules.unlock_module(self, module.type_id, module.level)
	return {"ok": true, "kind": "module", "type": module.type_id, "level": module.level}


func buy_module(type_id: int, level: int) -> Dictionary:
	## ShopItem.onClick : prix du module en cristaux, ajout au stock.
	if ProgressRules.is_premium_type(type_id):
		return {"ok": false, "reason": "module premium : achat IAP non disponible"}
	if not ProgressRules.is_unlocked(self, type_id, level):
		return {"ok": false, "reason": "module non débloqué"}
	var price := int(catalog.stats_for(type_id, level).get("price", -1))
	if price < 0:
		return {"ok": false, "reason": "module absent du catalogue"}
	if crystals < price:
		return {"ok": false, "reason": "NOCRYSTALS", "price": price, "crystals": crystals}
	var module := add_module(type_id, level, "store")
	if module == null:
		return {"ok": false, "reason": error}
	crystals -= price
	return {"ok": true, "price": price, "moduleId": module.id, "crystals": crystals}


func craft_preview(red: int, green: int, blue: int) -> ShipModule:
	## Aperçu de CraftRoom.updateModule :
	## `Module.getNew(50, R+G+B-2, 0, 0, R+1, 95+25G, B, 5+2(R+G+B), 4(R+G+B))`.
	## Aucun état n'est modifié ; il faut au moins un cristal de chaque couleur.
	if catalog == null or red <= 0 or green <= 0 or blue <= 0:
		return null
	return catalog.make_module(50, red + green + blue - 2, "store", Vector2i(-1, -1),
		0, {"R": red, "G": green, "B": blue})


func craft_module(red: int, green: int, blue: int) -> Dictionary:
	## CraftRoom.go() : fabrique le module type 50 puis le range dans le stock.
	##
	## La limite d'ingénieurs de CraftRoom.canIncrease est évaluée AVANT chaque
	## incrément : `max(1,R) + max(1,G) + max(1,B) < engineers`. Avec R/G/B >= 1
	## chaque cristal compte pour un ingénieur, donc une répartition atteignable
	## ne dépasse jamais `engineers` ; la fabrication refuse au-delà.
	if red <= 0:
		return {"ok": false, "reason": "NEED_RC"}
	if green <= 0:
		return {"ok": false, "reason": "NEED_GC"}
	if blue <= 0:
		return {"ok": false, "reason": "NEED_BC"}
	var total := red + green + blue
	if total > engineers:
		return {"ok": false, "reason": "INGENERS", "total": total, "engineers": engineers}
	if red > crystals_r or green > crystals_g or blue > crystals_b:
		return {"ok": false, "reason": "NOCRYSTALS", "total": total}
	var preview := craft_preview(red, green, blue)
	if preview == null:
		return {"ok": false, "reason": error if not error.is_empty() else "module impossible"}
	var module := add_module(50, preview.level, "store", Vector2i(-1, -1), 0,
		{"R": red, "G": green, "B": blue})
	if module == null:
		return {"ok": false, "reason": error}
	crystals_r -= red
	crystals_g -= green
	crystals_b -= blue
	return {
		"ok": true,
		"moduleId": module.id,
		"level": module.level,
		"price": module.price,
		"stats": module.stats.duplicate(true),
		"engineersUsed": total,
		"crystalsR": crystals_r,
		"crystalsG": crystals_g,
		"crystalsB": crystals_b,
	}


func sell_preview(id: String) -> Dictionary:
	## Même décision que `sell_module`, sans rien retirer : les deux écrans
	## peuvent annoncer le prix exact ou la raison du refus avant le geste.
	var module := get_module(id)
	if module == null:
		return {"ok": false, "code": "not_found", "reason": "module introuvable"}
	if module.premium or ProgressRules.is_premium_type(module.type_id):
		return {"ok": false, "code": "premium", "reason": "Premium non revendable"}
	if module.location == "ship":
		## Acceptor vérifie le vaisseau après retrait : une cabine, du carburant
		## et de la capacité doivent subsister. On projette les totaux sans
		## toucher au vaisseau, avec la même validation que `validate_ship`.
		var projected := totals()
		projected["cabins"] = int(projected["cabins"]) - int(module.stat("control", 0))
		projected["fuel"] = int(projected["fuel"]) - int(module.stat("fuel", 0))
		projected["capacity"] = int(projected["capacity"]) - int(module.stat("capacity", 0))
		var validation := _validate_vital_totals(projected)
		if not bool(validation.get("ok", false)):
			return {
				"ok": false,
				"reason": str(validation.get("reason", "vaisseau invalide")),
				"code": str(validation.get("code", "")),
			}
	var paid := module.paid_price if module.paid_price > 0 else module.price
	return {"ok": true, "refund": ProgressRules.sell_price(paid), "price": module.price}


func sell_module(id: String) -> Dictionary:
	## Acceptor : floor(prix / 2 + 0,6), jamais pour un module premium.
	var quote := sell_preview(id)
	if not bool(quote.get("ok", false)):
		return {"ok": false, "reason": str(quote.get("reason", "module introuvable"))}
	var module := get_module(id)
	if module == null:
		return {"ok": false, "reason": "module introuvable"}
	if module.location == "ship":
		grid.remove(module.id)
	modules.erase(module.id)
	var refund := int(quote.get("refund", 0))
	crystals += refund
	return {"ok": true, "refund": refund, "crystals": crystals, "module": module.name_key}


func grant_award(type_id: int, level: int) -> Dictionary:
	## LevelCongrats.selectAvard : Hangar.unlockModule(type, niveau) seulement,
	## puis UPGRADE20 au niveau 20. Aucun Module.getNew / attachModule :
	## la victoire débloque l'amélioration, le joueur doit encore l'acheter.
	if type_id < 0 or level < 1:
		return {"ok": false, "code": "invalid", "reason": "récompense invalide"}
	if catalog.make_module(type_id, level) == null:
		return {"ok": false, "code": "missing_catalog", "reason": "récompense absente du catalogue"}
	var unlocked := ProgressRules.unlock_module(self, type_id, level)
	# Le trophée UPGRADE20 tire son nom du « niveau 20 » de l'original AS3 :
	# il est délivré au niveau 20 d'un module, pas au niveau cosmétique 10 du
	# vaisseau.
	if level >= ProgressRules.CATALOG_MAX_LEVEL:
		give_achievement("UPGRADE20")
	return {"ok": true, "type": type_id, "level": level, "unlocked": unlocked}


func achievement_target(name: String) -> int:
	return maxi(1, int(ACHIEVEMENT_TARGETS.get(name, 1)))


func achievement_progress(name: String) -> int:
	if bool(achievements.get(name, false)):
		return achievement_target(name)
	return clampi(int(achievement_counts.get(name, 0)), 0, achievement_target(name))


func give_achievement(name: String, amount: int = 1) -> bool:
	## AchievementButton.giveIt : le compteur n'avance que tant que le trophée
	## n'est pas obtenu, puis le trophée est validé au seuil `countToGive`.
	if name.is_empty() or amount <= 0 or bool(achievements.get(name, false)):
		return false
	var target := achievement_target(name)
	var count := mini(target, achievement_progress(name) + amount)
	achievement_counts[name] = count
	if count < target:
		return false
	achievements[name] = true
	achievement_earned.emit(name)
	return true


func _level_key(level_x: int, level_y: int) -> String:
	return "%d:%d" % [level_x, level_y]


func _id_number(id: String) -> int:
	if id.begins_with("m"):
		return int(id.substr(1))
	return 0


func _failure(code: String, reason: String) -> Dictionary:
	return {"ok": false, "code": code, "reason": reason}
