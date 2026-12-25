extends RefCounted
## Base de ShipState : constantes, état sérialisable, logique du vaisseau,
## réglages tactiles et helpers économiques. Voir ship_state.gd pour l'API.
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


func _level_key(level_x: int, level_y: int) -> String:
	return "%d:%d" % [level_x, level_y]


func _id_number(id: String) -> int:
	if id.begins_with("m"):
		return int(id.substr(1))
	return 0


func _failure(code: String, reason: String) -> Dictionary:
	return {"ok": false, "code": code, "reason": reason}
