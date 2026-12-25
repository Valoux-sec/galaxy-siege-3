class_name ShipState
extends RefCounted
## État sérialisable du vaisseau et de son stock.
##
## Règles reprises de Hangar.shipIsWrong() : le vaisseau doit conserver au moins
## une cabine, du carburant et de la capacité. La connexité est calculée pour
## l'affichage, mais n'est PAS une condition de validation dans le code AS3.

signal achievement_earned(name: String)

const DAILY_CHALLENGE := preload("res://scripts/progression/daily_challenge.gd")

const SCHEMA := "gs3.ship/1"
## Version du format de sauvegarde. Les versions antérieures restent lisibles
## via `migrate_save` ; une version future est refusée proprement.
## Version 4 : défi quotidien hors ligne et trois configurations de vaisseau.
## Version 5 : rapports de combat, records par niveau et totaux de carrière.
## Version 6 : historique économique borné (gains et dépenses consultables).
const SAVE_VERSION := 6
## Le catalogue normal s'arrête au niveau 10 ; un module fabriqué (type 50) est
## hors de cette échelle et garde ses propres statistiques R/G/B.
const MAX_SHIP_LEVEL := 10
## Progression cosmétique du vaisseau : chaque palier coûte des cristaux, y
## compris le niveau 2. Le coût ne dépend jamais des modules installés : il ne
## peut donc pas être détourné en vidant le port. La montée ne change que le
## châssis de base affiché, jamais le niveau, les PV ou le prix des modules.
## Index = niveau atteint. Total des niveaux 2 à 10 : 3 800 cristaux, soit
## 28,2 % du budget de campagne effectif (13 468 cristaux) au lieu de 40,5 %
## auparavant : les premiers paliers restent 80 et 140, les paliers hauts
## sont adoucis car la montée reste purement cosmétique.
const SHIP_UPGRADE_COSTS := [0, 0, 80, 140, 200, 270, 360, 470, 600, 750, 930]
## Historique économique : 100 dernières opérations, de la plus ancienne à la
## plus récente. Chaque entrée : {seq, kind, currency, amount, balance, detail}.
const ECONOMY_HISTORY_LIMIT := 100
const ECONOMY_KINDS := ["buy", "sell", "upgrade", "craft", "reward", "farm",
	"daily", "gather", "loot"]
const ECONOMY_CURRENCIES := ["crystal", "R", "G", "B"]
const ECONOMY_DETAIL_KEYS := ["type", "level", "wave"]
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
## Préfixe d'un code de sauvegarde exporté : `GS3-SAVE-1:<somme>:<base64>`.
const EXPORT_PREFIX := "GS3-SAVE-1:"
const EXPORT_FORMAT := "gs3-save-export"
const EXPORT_VERSION := 1
const EXPORT_MAX_CHARS := 8_000_000
const EXPORT_MAX_JSON_BYTES := 4 * 1024 * 1024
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
## Défi quotidien facultatif : une seule tentative enregistrée par date locale,
## sans série punitive. La récompense est plafonnée par `DailyChallenge`.
var daily_date := ""
var daily_attempted := false
var daily_wave := 0
var daily_combo := 0
var daily_reward := 0
var daily_extracted := false
var daily_runs := 0
var daily_best_wave := 0
## Rapports de combat : records par niveau et totaux de carrière.
var battle_records: Dictionary = {}
var career_battles := 0
var career_wins := 0
var career_losses := 0
var career_damage_dealt := 0
var career_damage_taken := 0
var career_kills := 0
var career_shots := 0
var career_hits := 0
var career_bonus_crystals := 0
## Trois emplacements de construction : nom, modules et cases.
var ship_configs: Array = [{}, {}, {}]
## Historique des gains et dépenses (soldes après opération, plafonné).
var economy_history: Array = []
var economy_seq := 0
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
		_record_economy("upgrade", "crystal", -cost, {"level": target})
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
	touch_left_handed = App.saved_flag(settings.get("leftHanded"), false)
	touch_anchor_slot = clampi(int(App.saved_number(settings.get("anchorSlot"), 0)), 0, 1)
	touch_scale = clampf(App.saved_number(settings.get("scale"), 1.0), 0.75, 1.35)
	touch_opacity = clampf(App.saved_number(settings.get("opacity"), 1.0), 0.25, 1.0)
	touch_sensitivity = clampf(App.saved_number(settings.get("sensitivity"), 1.0), 0.5, 2.0)
	var quality := str(settings.get("effectsQuality", ""))
	if quality not in ["low", "medium", "high"]:
		# Anciennes sauvegardes : le booléen effets réduits donne faible/élevé.
		quality = "low" if App.saved_flag(settings.get("reducedEffects"), false) else "high"
	effects_quality = quality
	reduced_effects = quality == "low"
	fps_cap = 30 if int(App.saved_number(settings.get("fpsCap"), 60)) == 30 else 60
	touch_haptics_enabled = App.saved_flag(settings.get("haptics"), true)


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
		"dailyChallenge": {
			"date": daily_date,
			"attempted": daily_attempted,
			"wave": daily_wave,
			"combo": daily_combo,
			"reward": daily_reward,
			"extracted": daily_extracted,
			"runs": daily_runs,
			"bestWave": daily_best_wave,
		},
		"shipConfigs": ship_configs.duplicate(true),
		"economyHistory": economy_history.duplicate(true),
		"economySeq": economy_seq,
		"battleRecords": battle_records.duplicate(true),
		"battleCareer": battle_career_dict(),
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
	## trois modes de joystick. Version 3 : profils graphiques et limite FPS.
	## Version 4 : défi quotidien et trois configurations de vaisseau. Les champs
	## absents gardent leur valeur par défaut, aucune progression n'est modifiée.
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
				if App.saved_flag(accessibility.get("reducedEffects"), false) else "high"
		if not accessibility.has("fpsCap"):
			accessibility["fpsCap"] = 60
	if version <= 2:
		out["accessibility"] = accessibility
	if version <= 3:
		if typeof(out.get("shipConfigs", null)) != TYPE_ARRAY:
			out["shipConfigs"] = [{}, {}, {}]
		if typeof(out.get("dailyChallenge", null)) != TYPE_DICTIONARY:
			out["dailyChallenge"] = {
				"date": "",
				"attempted": false,
				"wave": 0,
				"combo": 0,
				"reward": 0,
				"extracted": false,
				"runs": 0,
				"bestWave": 0,
			}
	if version <= 4:
		if typeof(out.get("battleRecords", null)) != TYPE_DICTIONARY:
			out["battleRecords"] = {}
		if typeof(out.get("battleCareer", null)) != TYPE_DICTIONARY:
			out["battleCareer"] = {}
	if version <= 5:
		if typeof(out.get("economyHistory", null)) != TYPE_ARRAY:
			out["economyHistory"] = []
		if typeof(out.get("economySeq", null)) not in [TYPE_INT, TYPE_FLOAT]:
			out["economySeq"] = 0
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
	# Refuser les champs de progression mal typés avant toute conversion.
	# Le lecteur peut alors se rabattre sur la copie précédente.
	for key in ["portSize", "crystals", "nextId", "shipLevel", "crystalsR", "crystalsG",
			"crystalsB", "crystals_r", "crystals_g", "crystals_b", "engineers", "ingenersCount",
			"currentLevelX", "currentLevelY", "completedLevelX", "completedLevelY", "tries",
			"score", "farmBestWave", "farmRuns", "farmBestCombo", "farmTotalCrystals"]:
		if data.has(key) and not _is_finite_integer(data[key]):
			error = "compteur de sauvegarde invalide : %s" % key
			return false
	for key in ["level", "completed"]:
		var coords: Variant = data.get(key)
		if coords is Dictionary and (not _is_finite_integer(coords.get("x", 0)) \
				or not _is_finite_integer(coords.get("y", 0))):
			error = "coordonnées de progression invalides : %s" % key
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
	if not _load_progress(data):
		return false
	_load_daily_challenge(data.get("dailyChallenge", {}))
	_load_economy_history(data)
	_load_battle_records(data)
	_load_ship_configs(data.get("shipConfigs", []))
	if not _load_pending_reward(data.get("pendingReward", {})):
		return false
	if not _load_level_resources(data.get("levelResources", {})):
		return false
	var raw_entries: Variant = data.get("modules", [])
	if typeof(raw_entries) != TYPE_ARRAY:
		error = "liste de modules invalide"
		return false
	var entries: Array = raw_entries
	var max_paid_price := catalog.max_price() if catalog != null else 0
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			error = "entrée de module invalide"
			return false
		var entry: Dictionary = value
		var raw_type: Variant = entry.get("type", -1)
		var raw_level: Variant = entry.get("level", 1)
		if not _is_finite_integer(raw_type) or not _is_finite_integer(raw_level):
			error = "type ou niveau de module invalide"
			return false
		var type_id := int(raw_type)
		var level := int(raw_level)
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
		if typeof(raw_cell) != TYPE_ARRAY or (raw_cell as Array).size() < 2 \
				or not _is_finite_integer((raw_cell as Array)[0]) \
				or not _is_finite_integer((raw_cell as Array)[1]):
			error = "coordonnées de module invalides"
			return false
		var cell_array: Array = raw_cell
		var raw_rotation: Variant = entry.get("rotation", 0)
		if not _is_finite_integer(raw_rotation):
			error = "orientation de module invalide"
			return false
		var rotation := int(raw_rotation)
		if rotation < 0 or rotation > 270 or rotation % 90 != 0:
			error = "orientation de module invalide"
			return false
		var module := catalog.make_module(type_id, level, location,
			Vector2i(-1, -1), rotation, crafted)
		if module == null:
			error = "module impossible à reconstruire : type %d niveau %d" % [type_id, level]
			return false
		var raw_paid: Variant = entry.get("paidPrice", module.price)
		if not _is_finite_integer(raw_paid) or int(raw_paid) < 0 \
				or int(raw_paid) > max_paid_price:
			error = "prix payé invalide"
			return false
		module.paid_price = int(raw_paid)
		module.id = str(entry.get("id", "m%d" % next_id))
		if module.id.is_empty() or modules.has(module.id):
			error = "identifiant de module dupliqué : %s" % module.id
			return false
		module.cell = Vector2i(int(cell_array[0]), int(cell_array[1]))
		module.location = location
		module.rotation = rotation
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
	daily_date = candidate.daily_date
	daily_attempted = candidate.daily_attempted
	daily_wave = candidate.daily_wave
	daily_combo = candidate.daily_combo
	daily_reward = candidate.daily_reward
	daily_extracted = candidate.daily_extracted
	daily_runs = candidate.daily_runs
	daily_best_wave = candidate.daily_best_wave
	battle_records = candidate.battle_records.duplicate(true)
	career_battles = candidate.career_battles
	career_wins = candidate.career_wins
	career_losses = candidate.career_losses
	career_damage_dealt = candidate.career_damage_dealt
	career_damage_taken = candidate.career_damage_taken
	career_kills = candidate.career_kills
	career_shots = candidate.career_shots
	career_hits = candidate.career_hits
	career_bonus_crystals = candidate.career_bonus_crystals
	ship_configs = candidate.ship_configs.duplicate(true)
	economy_history = candidate.economy_history.duplicate(true)
	economy_seq = candidate.economy_seq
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
	# Les tests et captures utilisent un profil isolé, sans lecture du profil réel.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		return false
	## Après une coupure entre le renommage de l'ancienne sauvegarde et celui
	## du fichier temporaire, le fichier principal peut manquer ou être
	## incomplet. `.bak` est alors le dernier profil complet connu.
	## Un temporaire récent et complet peut contenir le dernier tour.
	## Plus ancien que le profil publié, il ne sert que de dernier recours.
	var candidates: Array = []
	var reset_marker := path + ".reset"
	var stale_reset_marker := ""
	if FileAccess.file_exists(reset_marker):
		# Un marqueur plus ancien que le profil principal ne doit pas écraser
		# une progression plus récente, mais reste un secours si ce profil
		# devient illisible.
		if _candidate_is_fresh(path, reset_marker):
			candidates.append(reset_marker)
		else:
			stale_reset_marker = reset_marker
	var temporary := path + ".tmp"
	var old_temporary := false
	if FileAccess.file_exists(temporary):
		old_temporary = not _candidate_is_fresh(path, temporary)
		if not old_temporary:
			candidates.append(temporary)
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
	if old_temporary:
		candidates.append(temporary)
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
		var parsed: Variant = App.parse_saved_json(json_text)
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
		# Ordre strict, y compris si les deux fichiers portent le même suffixe.
		var priority := {".reset": 0, ".prev": 1, ".bak": 2}
		return int(priority.get("." + a.get_extension(), 3)) < int(priority.get("." + b.get_extension(), 3))
	return a_time > b_time


static func _save_key(path: String) -> String:
	## Comparaison de chemins indépendante du séparateur et de la casse Windows.
	if path.begins_with("user://") or path.begins_with("res://"):
		return ProjectSettings.globalize_path(path).simplify_path().to_lower()
	if path.is_absolute_path():
		return path.simplify_path().to_lower()
	return ProjectSettings.globalize_path("res://" + path).simplify_path().to_lower()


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
	# Le temporaire d'origine reste intact durant toute la réparation.
	# Une fois la cible restaurée, ne jamais relire ce temporaire obsolète.
	if FileAccess.file_exists(path + ".tmp"):
		DirAccess.remove_absolute(App.absolute_path(path + ".tmp"))
	if not _rewrite_recovered_save(path + ".bak", json_text):
		push_warning("[ShipState] secours non réécrit")
		return false
	return true


func _finish_write(file: FileAccess, contents: String, temporary: String) -> bool:
	# Un disque plein ne doit jamais provoquer la rotation des copies.
	var written := file.store_string(contents)
	file.flush()
	var complete := written and file.get_error() == OK \
		and file.get_position() == contents.to_utf8_buffer().size()
	file.close()
	if not complete:
		DirAccess.remove_absolute(temporary)
		error = "écriture incomplète : %s" % temporary.get_file()
	return complete


func _rewrite_recovered_save(path: String, json_text: String) -> bool:
	## Remplace une copie sans supprimer l'ancienne avant le renommage : une
	## coupure laisse soit l'ancienne copie, soit la nouvelle, jamais un trou.
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		push_warning("[ShipState] profil réel non réparé en mode test")
		return false
	var temporary := path + ".repair"
	## `.prev` est l'archive interne du writer et ne doit jamais être
	## supprimée avant le succès final.
	var previous := path + ".prev"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_warning("[ShipState] réparation impossible : écriture temporaire")
		return false
	if not _finish_write(file, json_text, temporary):
		return false
	# Si le fichier .prev est le dernier profil valide, ne pas l'écraser
	# avant publication. Le fichier utilisé lors du renommage est distinct.
	if FileAccess.file_exists(previous):
		previous = path + ".repair.prev"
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
	if App.test_mode and _save_key(path) == _save_key(PROFILE_PATH):
		error = "réinitialisation du profil réel interdite pendant les tests"
		return false
	if is_save_protected(path) and not force:
		error = "sauvegarde illisible conservée : réinitialisation refusée"
		return false
	if not _write_reset_marker(path):
		return false
	if not save_to_file(path, force, true):
		return false
	if not _mirror_reset_backup(path):
		return false
	if not _clear_reset_marker(path):
		return false
	return true


func _candidate_is_fresh(path: String, marker: String) -> bool:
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
	if not _finish_write(file, to_json() + "\n", temporary):
		return false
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
	if not _finish_write(file, to_json() + "\n", temporary):
		return false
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


func export_code() -> Dictionary:
	## Produit un code texte autonome (base64 compressé) contenant le profil
	## complet, sa version de schéma et une somme d'intégrité. Le code peut être
	## copié dans le presse-papiers, un message ou un fichier sans dépendre du
	## chemin de sauvegarde local.
	var payload := {
		"format": EXPORT_FORMAT,
		"version": EXPORT_VERSION,
		"saveVersion": SAVE_VERSION,
		"createdAt": Time.get_datetime_string_from_system(true),
		"data": to_dict(),
	}
	var json_bytes := JSON.stringify(payload, "", false).to_utf8_buffer()
	var encoded := Marshalls.raw_to_base64(json_bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	var checksum := encoded.sha256_text().substr(0, 16)
	return {
		"ok": true,
		"code": EXPORT_PREFIX + checksum + ":" + encoded,
		"checksum": checksum,
		"payloadBytes": json_bytes.size(),
		"saveVersion": SAVE_VERSION,
	}


func import_code(code: String, save_path: String = "") -> Dictionary:
	## Valide un code exporté (format, somme d'intégrité, migration et profil),
	## puis l'adopte. Si `save_path` est fourni, le profil importé est d'abord
	## écrit de façon atomique : la sauvegarde précédente reste en `.bak` et un
	## échec d'écriture ne modifie pas l'état courant.
	var text := code.strip_edges()
	if text.is_empty():
		return {"ok": false, "code": "empty"}
	if not text.begins_with(EXPORT_PREFIX) or text.length() > EXPORT_MAX_CHARS:
		return {"ok": false, "code": "format"}
	var body := text.substr(EXPORT_PREFIX.length())
	var separator := body.find(":")
	if separator != 16:
		return {"ok": false, "code": "format"}
	var checksum := body.substr(0, separator)
	var encoded := body.substr(separator + 1).strip_edges()
	if encoded.is_empty() or encoded.sha256_text().substr(0, 16) != checksum:
		return {"ok": false, "code": "checksum"}
	var compressed := Marshalls.base64_to_raw(encoded)
	if compressed.is_empty():
		return {"ok": false, "code": "format"}
	var json_bytes := compressed.decompress_dynamic(EXPORT_MAX_JSON_BYTES,
		FileAccess.COMPRESSION_DEFLATE)
	if json_bytes.is_empty():
		return {"ok": false, "code": "format"}
	var parsed: Variant = App.parse_saved_json(json_bytes.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "code": "format"}
	var payload := parsed as Dictionary
	if str(payload.get("format", "")) != EXPORT_FORMAT \
			or int(payload.get("version", 0)) != EXPORT_VERSION:
		return {"ok": false, "code": "format"}
	var raw_data: Variant = payload.get("data")
	if typeof(raw_data) != TYPE_DICTIONARY:
		return {"ok": false, "code": "format"}
	var candidate := ShipState.new(catalog if catalog != null else ModuleCatalog.new())
	if not candidate.from_dict(raw_data as Dictionary):
		error = candidate.error
		return {"ok": false, "code": "invalid", "detail": candidate.error}
	if candidate.get_ship_modules().is_empty():
		return {"ok": false, "code": "invalid", "detail": "vaisseau vide"}
	if not save_path.is_empty() and not candidate.save_to_file(save_path):
		var save_error := candidate.error
		error = save_error
		return {"ok": false, "code": "save_failed", "detail": save_error}
	_adopt(candidate)
	error = ""
	return {"ok": true, "code": "ok", "saveVersion": SAVE_VERSION,
		"modules": candidate.modules.size(), "crystals": candidate.crystals}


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
	if not _finish_write(file, to_json() + "\n", temporary):
		return false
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
	## Import transactionnel : le profil courant n'est remplacé qu'après
	## validation complète de la liste AS3 dans un état candidat.
	var candidate := ShipState.new(catalog)
	if not candidate._import_as3_in_place(text):
		error = candidate.error
		return false
	_adopt(candidate)
	error = ""
	return true


func _import_as3_in_place(text: String) -> bool:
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
		for index in range(parts.size()):
			parts[index] = parts[index].strip_edges()
		var crafted: Dictionary = {}
		var cell_offset := 2
		if not parts[0].is_valid_int() or not parts[1].is_valid_int():
			error = "entrée AS3 invalide : %s" % raw
			return false
		var type_id := int(parts[0])
		var level := int(parts[1])
		if type_id == 50:
			if parts.size() < 9:
				error = "module fabriqué AS3 incomplet"
				return false
			for index in range(2, 9):
				if not parts[index].is_valid_int():
					error = "module fabriqué AS3 invalide : %s" % raw
					return false
			crafted = {
				"damage": int(parts[2]), "range": int(parts[3]),
				"bulletsCount": int(parts[4]), "HP": int(parts[5]),
				"price": int(parts[6]),
			}
			cell_offset = 7
		if not parts[cell_offset].is_valid_int() \
				or not parts[cell_offset + 1].is_valid_int():
			error = "cellule AS3 invalide : %s" % raw
			return false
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
	daily_date = ""
	daily_attempted = false
	daily_wave = 0
	daily_combo = 0
	daily_reward = 0
	daily_extracted = false
	daily_runs = 0
	daily_best_wave = 0
	battle_records.clear()
	career_battles = 0
	career_wins = 0
	career_losses = 0
	career_damage_dealt = 0
	career_damage_taken = 0
	career_kills = 0
	career_shots = 0
	career_hits = 0
	career_bonus_crystals = 0
	ship_configs = [{}, {}, {}]
	economy_history.clear()
	economy_seq = 0
	pending_reward.clear()
	award_rng = AS3Random.new(0)


func _load_progress(data: Dictionary) -> bool:
	## Valide et borne la progression : une sauvegarde ne doit jamais injecter
	## de valeurs négatives, hors carte ou de conteneurs inconnus. Les profils
	## existants valides restent relus à l'identique (aller-retour conservé).
	var raw_accessibility: Variant = data.get("accessibility", {})
	apply_touch_settings((raw_accessibility as Dictionary) \
		if typeof(raw_accessibility) == TYPE_DICTIONARY else {})
	crystals_r = maxi(0, int(data.get("crystalsR", data.get("crystals_r", 1))))
	crystals_g = maxi(0, int(data.get("crystalsG", data.get("crystals_g", 1))))
	crystals_b = maxi(0, int(data.get("crystalsB", data.get("crystals_b", 1))))
	engineers = maxi(0, int(data.get("engineers", data.get("ingenersCount", 3))))
	var level_data: Variant = data.get("level")
	var raw_level_x := 0
	var raw_level_y := 0
	if typeof(level_data) == TYPE_DICTIONARY:
		raw_level_x = int(level_data.get("x", 0))
		raw_level_y = int(level_data.get("y", 0))
	else:
		raw_level_x = int(data.get("currentLevelX", 0))
		raw_level_y = int(data.get("currentLevelY", 0))
	current_level = Vector2i(clampi(raw_level_x, 0, 127), clampi(raw_level_y, -2, 2))
	var completed_data: Variant = data.get("completed")
	var raw_completed_x := -1
	var raw_completed_y := 0
	if typeof(completed_data) == TYPE_DICTIONARY:
		raw_completed_x = int(completed_data.get("x", -1))
		raw_completed_y = int(completed_data.get("y", 0))
	else:
		raw_completed_x = int(data.get("completedLevelX", -1))
		raw_completed_y = int(data.get("completedLevelY", 0))
	completed_level = Vector2i(clampi(raw_completed_x, -1, 127),
		clampi(raw_completed_y, -2, 2))
	if completed_level.x < 0:
		completed_level.y = 0
	# `maxCompleted` sauvegardé n'est jamais adopté tel quel : il est recalculé
	# uniquement depuis les niveaux réellement terminés ci-dessous.
	max_completed_level = 0
	completed_levels.clear()
	var raw_levels: Variant = data.get("levels", {})
	if typeof(raw_levels) == TYPE_DICTIONARY:
		for key in raw_levels.keys():
			if App.saved_flag(raw_levels[key]):
				_add_completed_level_key(str(key))
	elif typeof(raw_levels) == TYPE_ARRAY:
		for value in raw_levels:
			_add_completed_level_key(str(value))
	if completed_level.x >= 0:
		completed_levels[_level_key(completed_level.x, completed_level.y)] = true
		max_completed_level = maxi(max_completed_level, completed_level.x)
	for key in completed_levels.keys():
		max_completed_level = maxi(max_completed_level, int(str(key).split(":")[0]))
	unlocked_modules.clear()
	var seen_modules: Dictionary = {}
	var raw_unlocked: Variant = data.get("unlockedModules", data.get("unlocked", []))
	if typeof(raw_unlocked) == TYPE_ARRAY:
		for value in raw_unlocked:
			if typeof(value) == TYPE_ARRAY and value.size() >= 2:
				_append_unlocked_module(value[0], value[1], seen_modules)
			elif typeof(value) == TYPE_DICTIONARY:
				_append_unlocked_module(value.get("type", -1),
					value.get("level", 1), seen_modules)
	elif typeof(raw_unlocked) == TYPE_DICTIONARY:
		for key in raw_unlocked.keys():
			# Les clés JSON de l'ancien format sont toujours des chaînes.
			if str(key).is_valid_int():
				_append_unlocked_module(int(str(key)), raw_unlocked[key], seen_modules)
	if unlocked_modules.is_empty():
		for pair in ProgressRules.starting_unlocked():
			unlocked_modules.append(pair.duplicate())
	var raw_containers: Variant = data.get("containers", [])
	if typeof(raw_containers) != TYPE_ARRAY:
		error = "liste de conteneurs invalide"
		return false
	containers.clear()
	for value in raw_containers:
		if not _is_finite_integer(value):
			error = "valeur de conteneur invalide"
			return false
		var container_value := int(value)
		if not (container_value in [-30, -20] or (container_value >= 0 and container_value <= 43)):
			error = "valeur de conteneur hors bornes"
			return false
		containers.append(container_value)
	var raw_achievements: Variant = data.get("achievements", {})
	if typeof(raw_achievements) == TYPE_DICTIONARY:
		for key in (raw_achievements as Dictionary).keys():
			achievements[str(key)] = App.saved_flag(raw_achievements[key])
	achievement_counts.clear()
	var raw_counts: Variant = data.get("achievementCounts", {})
	if typeof(raw_counts) == TYPE_DICTIONARY:
		for key in (raw_counts as Dictionary).keys():
			achievement_counts[str(key)] = maxi(0, int(App.saved_number((raw_counts as Dictionary)[key])))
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
	return true


func _add_completed_level_key(raw_key: String) -> void:
	## N'accepte que les clés `x:y` de la carte (x 0..127, y -2..2).
	var parts := raw_key.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return
	var level_x := int(parts[0])
	var level_y := int(parts[1])
	if level_x < 0 or level_x > 127 or level_y < -2 or level_y > 2:
		return
	completed_levels[_level_key(level_x, level_y)] = true


func _append_unlocked_module(raw_type: Variant, raw_level: Variant,
		seen: Dictionary) -> void:
	if not _is_finite_integer(raw_type) or not _is_finite_integer(raw_level):
		return
	var type_id := int(raw_type)
	var level := int(raw_level)
	if catalog == null or not catalog.has_type(type_id):
		return
	if level < 1 or level > catalog.max_level_for(type_id):
		return
	var key := "%d:%d" % [type_id, level]
	if seen.has(key):
		return
	seen[key] = true
	unlocked_modules.append([type_id, level])


static func _is_finite_integer(value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floor(number)


func _load_daily_challenge(raw: Variant) -> void:
	daily_date = ""
	daily_attempted = false
	daily_wave = 0
	daily_combo = 0
	daily_reward = 0
	daily_extracted = false
	daily_runs = 0
	daily_best_wave = 0
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var saved := raw as Dictionary
	daily_runs = maxi(0, int(App.saved_number(saved.get("runs"))))
	daily_best_wave = maxi(0, int(App.saved_number(saved.get("bestWave"))))
	var date_value := str(saved.get("date", ""))
	if not DAILY_CHALLENGE.is_valid_date_key(date_value):
		return
	daily_date = date_value
	daily_attempted = App.saved_flag(saved.get("attempted"), false)
	if daily_attempted:
		daily_wave = maxi(0, int(App.saved_number(saved.get("wave"))))
		daily_combo = maxi(0, int(App.saved_number(saved.get("combo"))))
		daily_reward = clampi(int(App.saved_number(saved.get("reward"))), 0, DAILY_CHALLENGE.REWARD_CAP)
		daily_extracted = App.saved_flag(saved.get("extracted"), false)


func battle_career_dict() -> Dictionary:
	return {
		"battles": career_battles,
		"wins": career_wins,
		"losses": career_losses,
		"damageDealt": career_damage_dealt,
		"damageTaken": career_damage_taken,
		"kills": career_kills,
		"shots": career_shots,
		"hits": career_hits,
		"bonusCrystals": career_bonus_crystals,
	}


func _load_battle_records(data: Dictionary) -> void:
	## Lecture tolérante (sauvegardes v4 sans ces champs) : seules les entrées
	## bien formées sont conservées, les compteurs sont bornés à zéro.
	battle_records.clear()
	var raw_records: Variant = data.get("battleRecords", {})
	if typeof(raw_records) == TYPE_DICTIONARY:
		for raw_key in (raw_records as Dictionary).keys():
			var key := str(raw_key)
			if not key.contains(":"):
				continue
			var raw_entry: Variant = (raw_records as Dictionary)[raw_key]
			if typeof(raw_entry) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = raw_entry
			battle_records[key] = {
				"clears": maxi(0, int(App.saved_number(entry.get("clears")))),
				"levelNumber": maxi(0, int(App.saved_number(entry.get("levelNumber")))),
				"bestRating": maxi(0, int(App.saved_number(entry.get("bestRating")))),
				"bestDamage": maxi(0, int(App.saved_number(entry.get("bestDamage")))),
				"bestTime": maxi(0, int(App.saved_number(entry.get("bestTime")))),
				"bestAccuracy": clampi(int(App.saved_number(entry.get("bestAccuracy"))), 0, 100),
				"bestBonus": maxi(0, int(App.saved_number(entry.get("bestBonus")))),
				"bestWeaponType": maxi(0, int(App.saved_number(entry.get("bestWeaponType")))),
				"bestWeaponDamage": maxi(0, int(App.saved_number(entry.get("bestWeaponDamage")))),
				"bestWeaponName": str(entry.get("bestWeaponName", "")),
			}
	var raw_career: Variant = data.get("battleCareer", {})
	var career: Dictionary = raw_career if typeof(raw_career) == TYPE_DICTIONARY else {}
	career_battles = maxi(0, int(App.saved_number(career.get("battles"))))
	career_wins = maxi(0, int(App.saved_number(career.get("wins"))))
	career_losses = maxi(0, int(App.saved_number(career.get("losses"))))
	career_damage_dealt = maxi(0, int(App.saved_number(career.get("damageDealt"))))
	career_damage_taken = maxi(0, int(App.saved_number(career.get("damageTaken"))))
	career_kills = maxi(0, int(App.saved_number(career.get("kills"))))
	career_shots = maxi(0, int(App.saved_number(career.get("shots"))))
	career_hits = maxi(0, int(App.saved_number(career.get("hits"))))
	career_bonus_crystals = maxi(0, int(App.saved_number(career.get("bonusCrystals"))))


func level_record(level_x: int, level_y: int) -> Dictionary:
	var key := _level_key(level_x, level_y)
	var raw_entry: Variant = battle_records.get(key, {})
	return (raw_entry as Dictionary) if typeof(raw_entry) == TYPE_DICTIONARY else {}


func best_rating_record() -> Dictionary:
	## Record de niveau au meilleur score de performance (0 si aucun combat).
	var best := {}
	var best_rating := 0
	for raw_key in battle_records.keys():
		var entry: Variant = battle_records[raw_key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var rating := int((entry as Dictionary).get("bestRating", 0))
		if rating > best_rating:
			best_rating = rating
			best = {"key": str(raw_key), "rating": rating,
				"levelNumber": int((entry as Dictionary).get("levelNumber", 0))}
	return best


func fastest_clear_frames() -> int:
	## Meilleur temps de victoire, en frames (0 si aucun niveau terminé).
	var fastest := 0
	for raw_key in battle_records.keys():
		var entry: Variant = battle_records[raw_key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var frames := int((entry as Dictionary).get("bestTime", 0))
		if frames > 0 and (fastest <= 0 or frames < fastest):
			fastest = frames
	return fastest


func record_battle(level_x: int, level_y: int, report: Dictionary) -> void:
	## Enregistre un rapport de combat une fois : totaux de carrière pour les
	## victoires comme les défaites, records personnels pour les victoires.
	if report.is_empty():
		return
	var won := bool(report.get("won", false))
	career_battles += 1
	if won:
		career_wins += 1
	else:
		career_losses += 1
	career_damage_dealt += maxi(0, int(report.get("damageDealt", 0)))
	career_damage_taken += maxi(0, int(report.get("damageTaken", 0)))
	career_kills += maxi(0, int(report.get("kills", 0)))
	career_shots += maxi(0, int(report.get("shots", 0)))
	career_hits += maxi(0, int(report.get("hits", 0)))
	career_bonus_crystals += maxi(0, int(report.get("bonus", 0))) if won else 0
	if not won or level_x < 0:
		return
	var key := _level_key(level_x, level_y)
	var entry := level_record(level_x, level_y).duplicate(true)
	var previous_weapon_damage := int(entry.get("bestWeaponDamage", 0))
	entry["clears"] = int(entry.get("clears", 0)) + 1
	entry["levelNumber"] = int(report.get("levelNumber", level_x))
	entry["bestRating"] = maxi(int(entry.get("bestRating", 0)),
		int(report.get("bestRating", report.get("rating", 0))))
	entry["bestDamage"] = maxi(int(entry.get("bestDamage", 0)),
		int(report.get("damageDealt", 0)))
	var frames := int(report.get("frames", 0))
	var previous_time := int(entry.get("bestTime", 0))
	if frames > 0 and (previous_time <= 0 or frames < previous_time):
		entry["bestTime"] = frames
	entry["bestAccuracy"] = maxi(int(entry.get("bestAccuracy", 0)),
		clampi(int(report.get("accuracy", 0)), 0, 100))
	entry["bestBonus"] = maxi(int(entry.get("bestBonus", 0)),
		maxi(0, int(report.get("bonus", 0))))
	var weapon_damage := maxi(0, int(report.get("bestWeaponDamage", 0)))
	if weapon_damage >= previous_weapon_damage and weapon_damage > 0:
		entry["bestWeaponType"] = int(report.get("bestWeaponType", 0))
		entry["bestWeaponDamage"] = weapon_damage
		entry["bestWeaponName"] = str(report.get("bestWeaponName", ""))
	battle_records[key] = entry


func _load_ship_configs(raw: Variant) -> void:
	## Assainit les trois configurations sans bloquer le profil : chaque entrée
	## est validée par le helper unique du catalogue et ses statistiques sont
	## recalculées, jamais reprises telles quelles du fichier.
	ship_configs = [{}, {}, {}]
	if typeof(raw) != TYPE_ARRAY:
		return
	var saved := raw as Array
	for index in range(mini(3, saved.size())):
		var value: Variant = saved[index]
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var slot := value as Dictionary
		var raw_modules: Variant = slot.get("modules", [])
		if typeof(raw_modules) != TYPE_ARRAY:
			continue
		var modules: Array = []
		for raw_module in raw_modules:
			var cleaned := ModuleCatalog.clean_config_entry(raw_module, catalog)
			if not cleaned.is_empty():
				modules.append(cleaned)
		var slot_name := str(slot.get("name", "")).strip_edges()
		if slot_name.length() > 40:
			slot_name = slot_name.substr(0, 40)
		if modules.is_empty() and slot_name.is_empty():
			continue
		ship_configs[index] = {"name": slot_name, "modules": modules}


func daily_attempted_for(date_key: String) -> bool:
	return not date_key.is_empty() and daily_date == date_key and daily_attempted


func daily_status(date_key: String) -> Dictionary:
	var attempted := daily_attempted_for(date_key)
	return {
		"date": date_key,
		"attempted": attempted,
		"wave": daily_wave if attempted else 0,
		"combo": daily_combo if attempted else 0,
		"reward": daily_reward if attempted else 0,
		"extracted": daily_extracted if attempted else false,
		"runs": daily_runs,
		"bestWave": daily_best_wave,
	}


func record_daily_attempt(date_key: String, wave: int, combo: int,
		extracted: bool) -> Dictionary:
	## Enregistre l'unique tentative de la date locale et verse la récompense
	## plafonnée. Une seconde tentative le même jour est refusée sans mutation ;
	## une nouvelle date repart à zéro, sans série punitive.
	if not DAILY_CHALLENGE.is_valid_date_key(date_key):
		return {"ok": false, "code": "invalid_date", "reward": 0}
	if daily_attempted_for(date_key):
		return {"ok": false, "code": "already_attempted", "date": date_key,
			"reward": 0}
	if daily_date != date_key:
		daily_date = date_key
		daily_attempted = false
		daily_wave = 0
		daily_combo = 0
		daily_reward = 0
		daily_extracted = false
	var wave_value := maxi(0, wave)
	var combo_value := maxi(0, combo)
	var reward := DAILY_CHALLENGE.reward_for_wave(wave_value)
	daily_date = date_key
	daily_attempted = true
	daily_wave = wave_value
	daily_combo = combo_value
	daily_reward = reward
	daily_extracted = extracted
	daily_runs += 1
	daily_best_wave = maxi(daily_best_wave, wave_value)
	if reward > 0:
		crystals += reward
		_record_economy("daily", "crystal", reward, {"wave": wave_value})
	return {"ok": true, "date": date_key, "wave": wave_value,
		"combo": combo_value, "reward": reward,
		"cap": DAILY_CHALLENGE.REWARD_CAP, "extracted": extracted}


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
	for key in ["baseCrystals", "performanceBonus", "bossBonus", "bossStages"]:
		if pending.has(key) and (typeof(pending[key]) not in [TYPE_INT, TYPE_FLOAT]
				or int(pending[key]) < 0):
			error = "bonus de performance en attente invalide"
			return false
	if pending.has("report") and typeof(pending["report"]) != TYPE_DICTIONARY:
		error = "rapport de combat en attente invalide"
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
	for currency in ["R", "G", "B"]:
		var gained := int(applied[currency])
		if gained > 0:
			_record_economy("gather", currency, gained)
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
	# redemanderait le niveau que le joueur a déjà en main. L'ALIENGUN suit
	# maintenant la règle commune (récompense à partir du niveau 20).
	ProgressRules.unlock_module(self, module.type_id, module.level)
	if module.level >= ProgressRules.CATALOG_MAX_LEVEL:
		give_achievement("UPGRADE20")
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
	if price > 0:
		_record_economy("buy", "crystal", -price, {"type": type_id, "level": level})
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
	_record_economy("craft", "R", -red, {"level": module.level})
	_record_economy("craft", "G", -green, {"level": module.level})
	_record_economy("craft", "B", -blue, {"level": module.level})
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
	var sold_type := module.type_id
	var sold_level := module.level
	if module.location == "ship":
		grid.remove(module.id)
	modules.erase(module.id)
	var refund := int(quote.get("refund", 0))
	crystals += refund
	if refund > 0:
		_record_economy("sell", "crystal", refund,
			{"type": sold_type, "level": sold_level})
	return {"ok": true, "refund": refund, "crystals": crystals, "module": module.name_key}


func credit_crystals(amount: int, kind: String, detail: Dictionary = {}) -> void:
	## Crédite des cristaux en traçant l'opération dans l'historique économique.
	## Les montants nuls ou négatifs et les types inconnus sont ignorés (aucune
	## écriture) pour que le solde et l'historique ne divergent jamais.
	if amount <= 0 or kind not in ECONOMY_KINDS:
		return
	crystals += amount
	_record_economy(kind, "crystal", amount, detail)


func _record_economy(kind: String, currency: String, amount: int,
		detail: Dictionary = {}) -> void:
	## Ajoute une entrée d'historique avec le solde APRÈS l'opération. Le
	## plafond conserve les ECONOMY_HISTORY_LIMIT entrées les plus récentes.
	if amount == 0 or kind not in ECONOMY_KINDS or currency not in ECONOMY_CURRENCIES:
		return
	economy_seq += 1
	economy_history.append({
		"seq": economy_seq,
		"kind": kind,
		"currency": currency,
		"amount": amount,
		"balance": _currency_balance(currency),
		"detail": _sanitize_economy_detail(detail),
	})
	if economy_history.size() > ECONOMY_HISTORY_LIMIT:
		economy_history = economy_history.slice(
			economy_history.size() - ECONOMY_HISTORY_LIMIT)


func _currency_balance(currency: String) -> int:
	match currency:
		"R":
			return crystals_r
		"G":
			return crystals_g
		"B":
			return crystals_b
	return crystals


func _sanitize_economy_detail(detail: Dictionary) -> Dictionary:
	var out := {}
	for key in ECONOMY_DETAIL_KEYS:
		if not detail.has(key):
			continue
		var value: Variant = detail[key]
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
			continue
		if typeof(value) == TYPE_FLOAT and not is_finite(float(value)):
			continue
		var number := int(value)
		if number >= 0:
			out[key] = number
	return out


func _load_economy_history(data: Dictionary) -> void:
	## Lecture tolérante : les entrées inconnues ou mal formées sont ignorées,
	## la séquence repart au maximum valide et le plafond est réappliqué.
	economy_history.clear()
	economy_seq = 0
	var saved_seq: Variant = data.get("economySeq", 0)
	if typeof(saved_seq) in [TYPE_INT, TYPE_FLOAT] \
			and (typeof(saved_seq) == TYPE_INT or is_finite(float(saved_seq))):
		economy_seq = maxi(0, int(saved_seq))
	var raw: Variant = data.get("economyHistory", [])
	var last_seq := 0
	if typeof(raw) == TYPE_ARRAY:
		for value in raw:
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var entry := value as Dictionary
			var kind := str(entry.get("kind", ""))
			var currency := str(entry.get("currency", ""))
			if kind not in ECONOMY_KINDS or currency not in ECONOMY_CURRENCIES:
				continue
			var raw_amount: Variant = entry.get("amount", null)
			var raw_balance: Variant = entry.get("balance", null)
			if typeof(raw_amount) not in [TYPE_INT, TYPE_FLOAT] \
					or typeof(raw_balance) not in [TYPE_INT, TYPE_FLOAT]:
				continue
			if (typeof(raw_amount) == TYPE_FLOAT and not is_finite(float(raw_amount))) \
					or (typeof(raw_balance) == TYPE_FLOAT and not is_finite(float(raw_balance))):
				continue
			var amount := int(raw_amount)
			if amount == 0:
				continue
			var raw_seq: Variant = entry.get("seq", 0)
			var seq := 0
			if typeof(raw_seq) in [TYPE_INT, TYPE_FLOAT] \
					and (typeof(raw_seq) == TYPE_INT or is_finite(float(raw_seq))):
				seq = maxi(0, int(raw_seq))
			# Séquences normalisées : strictement croissantes et uniques, même
			# pour une sauvegarde corrompue (doublons ou valeurs manquantes).
			if seq <= 0:
				seq = maxi(economy_seq, last_seq) + 1
			elif seq <= last_seq:
				seq = last_seq + 1
			last_seq = seq
			economy_seq = maxi(economy_seq, seq)
			var raw_detail: Variant = entry.get("detail", {})
			var detail: Dictionary = _sanitize_economy_detail(raw_detail) \
				if typeof(raw_detail) == TYPE_DICTIONARY else {}
			economy_history.append({
				"seq": seq,
				"kind": kind,
				"currency": currency,
				"amount": amount,
				"balance": maxi(0, int(raw_balance)),
				"detail": detail,
			})
	economy_seq = maxi(economy_seq, last_seq)
	if economy_history.size() > ECONOMY_HISTORY_LIMIT:
		economy_history = economy_history.slice(
			economy_history.size() - ECONOMY_HISTORY_LIMIT)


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
