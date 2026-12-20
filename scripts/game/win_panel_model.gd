extends RefCounted
## Données réelles du panneau de fin de mission (victoire et défaite).
##
## Aucune valeur n'est inventée : le rapport vient de la télémétrie de
## `GameState` (ou du rapport sauvegardé avec la récompense en attente). Un
## ancien rapport migré sans télémétrie est marqué `legacy` et le panneau
## affiche « — » au lieu de zéros trompeurs. La durée vient de `report.frames`,
## jamais de `controller.state.time_frames` (remis à zéro au rechargement d'une
## récompense en attente).

const BATTLE_REPORT := preload("res://scripts/game/battle_report.gd")

const OBJECTIVE_ORDER := [
	BATTLE_REPORT.OBJ_NO_LOSS,
	BATTLE_REPORT.OBJ_SWIFT,
	BATTLE_REPORT.OBJ_ACCURATE,
]
const OBJECTIVE_LABEL_KEYS := {
	BATTLE_REPORT.OBJ_NO_LOSS: "UI_WIN_OBJ_NO_LOSS",
	BATTLE_REPORT.OBJ_SWIFT: "UI_WIN_OBJ_SWIFT",
	BATTLE_REPORT.OBJ_ACCURATE: "UI_WIN_OBJ_ACCURATE",
}
const OBJECTIVE_BONUSES := {
	BATTLE_REPORT.OBJ_NO_LOSS: BATTLE_REPORT.BONUS_NO_LOSS,
	BATTLE_REPORT.OBJ_SWIFT: BATTLE_REPORT.BONUS_SWIFT,
	BATTLE_REPORT.OBJ_ACCURATE: BATTLE_REPORT.BONUS_ACCURATE,
}

## Statistiques affichées sur une carte d'amélioration, par priorité.
const STAT_ROWS := [
	{"key": "HP", "label": "UI_SHOP_STAT_HP", "kind": "int"},
	{"key": "damage", "label": "UI_SHOP_STAT_DAMAGE", "kind": "int"},
	{"key": "fuel", "label": "UI_SHOP_STAT_FUEL", "kind": "int"},
	{"key": "capacity", "label": "UI_SHOP_STAT_CAPACITY", "kind": "int"},
	{"key": "range", "label": "UI_SHOP_STAT_RANGE", "kind": "int"},
	{"key": "delay", "label": "UI_SHOP_STAT_RELOAD", "kind": "delay"},
	{"key": "bulletsCount", "label": "UI_WIN_STAT_BULLETS", "kind": "int"},
]
const MAX_CARD_STATS := 3


static func report_for(controller) -> Dictionary:
	## Rapport déjà calculé par l'écran (bonus et record compris), sinon
	## reconstruit depuis la télémétrie réelle (rendus et tests isolés).
	if controller == null:
		return BATTLE_REPORT.build(null, null, false)
	var won: bool = controller.state.phase == GameState.Phase.WON
	var raw: Variant = controller.state.battle_report
	if typeof(raw) == TYPE_DICTIONARY and not (raw as Dictionary).is_empty() \
			and bool((raw as Dictionary).get("won", false)) == won:
		return raw as Dictionary
	var profile = controller.ship.source_state if controller.ship != null else null
	return BATTLE_REPORT.build(controller.state, profile, won)


static func format_duration(frames: int) -> String:
	var safe := maxi(0, frames)
	var seconds := int(safe / 60.0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


static func metrics(controller, report: Dictionary) -> Dictionary:
	var legacy := bool(report.get("legacy", false))
	var frames := int(report.get("frames", 0))
	var shots := maxi(0, int(report.get("shots", 0)))
	var best_type := int(report.get("bestWeaponType", 0))
	var best_damage := maxi(0, int(report.get("bestWeaponDamage", 0)))
	var weapon_name := str(report.get("bestWeaponName", ""))
	if weapon_name.is_empty() and best_type > 0:
		weapon_name = BATTLE_REPORT.weapon_name(best_type)
	var has_weapon := not legacy and best_type > 0 and best_damage > 0 \
		and not weapon_name.is_empty()
	if not has_weapon:
		weapon_name = "—"
	return {
		"legacy": legacy,
		"frames": frames,
		"duration": "—" if legacy else format_duration(frames),
		"damage_dealt": "—" if legacy else str(maxi(0, int(report.get("damageDealt", 0)))),
		"damage_taken": "—" if legacy else str(maxi(0, int(report.get("damageTaken", 0)))),
		"kills": "—" if legacy else str(maxi(0, int(report.get("kills", 0)))),
		"shots": "—" if legacy else str(shots),
		"shots_value": shots,
		"accuracy": maxi(0, mini(100, int(report.get("accuracy", 0)))),
		"has_weapon": has_weapon,
		"best_weapon": weapon_name,
		"best_damage": best_damage,
	}


static func objectives(report: Dictionary) -> Dictionary:
	var legacy := bool(report.get("legacy", false))
	var earned_keys: Array = report.get("objectives", []) \
		if typeof(report.get("objectives", [])) == TYPE_ARRAY else []
	var items: Array = []
	for key in OBJECTIVE_ORDER:
		items.append({
			"key": key,
			"label_key": str(OBJECTIVE_LABEL_KEYS.get(key, "")),
			"bonus": int(OBJECTIVE_BONUSES.get(key, 0)),
			"earned": (not legacy) and earned_keys.has(key),
		})
	return {
		"legacy": legacy,
		"items": items,
		"bonus": maxi(0, int(report.get("bonus", 0))) if not legacy else 0,
	}


static func rewards(controller, report: Dictionary) -> Dictionary:
	## Solde avant mission, butin, récompense de mission, bonus d'objectifs,
	## bonus de boss et solde final. `known_before` est faux pour une ancienne
	## sauvegarde qui n'a pas mémorisé le solde d'avant mission : le panneau
	## affiche « — » au lieu d'inventer ce solde. Le solde final reste exact
	## (`profile.crystals` contient déjà le butin crédité à la victoire).
	var profile = controller.ship.source_state if controller != null and controller.ship != null else null
	var state = controller.state if controller != null else null
	var pending: Dictionary = {}
	if profile != null and typeof(profile.pending_reward) == TYPE_DICTIONARY:
		pending = profile.pending_reward as Dictionary
	var bonus := maxi(0, int(report.get("bonus", 0)))
	var boss := maxi(0, int(report.get("bossBonus",
		state.boss_reward_bonus if state != null else 0)))
	var total := maxi(0, int(state.reward_crystals)) if state != null else 0
	if not pending.is_empty():
		total = maxi(0, int(pending.get("crystals", total)))
		if pending.has("performanceBonus"):
			bonus = maxi(0, int(pending["performanceBonus"]))
		if pending.has("bossBonus"):
			boss = maxi(0, int(pending["bossBonus"]))
	var base := maxi(0, int(pending.get("baseCrystals", total - bonus - boss)))
	if base + bonus + boss != total:
		base = maxi(0, total - bonus - boss)
	var known_before := true
	var before := 0
	var loot := 0
	if pending.has("crystalsBefore"):
		before = int(pending["crystalsBefore"])
		if before < 0:
			known_before = false
			before = 0
		else:
			var stored_loot := int(pending.get("lootCrystals", -1))
			if stored_loot >= 0:
				loot = maxi(0, stored_loot)
			elif profile != null:
				loot = maxi(0, int(profile.crystals) - before)
	elif pending.is_empty():
		before = maxi(0, int(profile.crystals)) if profile != null else 0
		loot = 0
	else:
		known_before = false
	var final_balance := total
	if profile != null:
		final_balance = maxi(0, int(profile.crystals)) + total
	elif known_before:
		final_balance = before + loot + total
	return {
		"known_before": known_before,
		"before": before,
		"loot": loot,
		"base": base,
		"bonus": bonus,
		"boss": boss,
		"total": total,
		"final": final_balance,
	}


static func ship_info(controller, report: Dictionary) -> Dictionary:
	## Modules vivants / total et ressources récupérées. Les valeurs sont
	## mémorisées dans `pending_reward` pour rester exactes après reprise.
	var profile = controller.ship.source_state if controller != null and controller.ship != null else null
	var pending: Dictionary = {}
	if profile != null and typeof(profile.pending_reward) == TYPE_DICTIONARY:
		pending = profile.pending_reward as Dictionary
	var known_modules := true
	var alive := 0
	var total := 0
	if pending.has("modulesAlive") and pending.has("modulesTotal"):
		alive = maxi(0, int(pending["modulesAlive"]))
		total = maxi(alive, int(pending["modulesTotal"]))
	elif pending.is_empty() and controller != null and controller.ship != null:
		alive = controller.ship.alive_modules().size()
		total = controller.ship.modules.size()
	else:
		known_modules = false
	var stored := -1
	if pending.has("stored"):
		stored = maxi(0, int(pending["stored"]))
	elif pending.is_empty() and controller != null and controller.environment != null:
		stored = maxi(0, int(controller.environment.resources_stored))
	elif controller != null and controller.environment != null:
		stored = maxi(0, int(controller.environment.resources_stored))
	return {
		"known_modules": known_modules,
		"alive": alive,
		"total": total,
		"stored": stored,
		"legacy": bool(report.get("legacy", false)),
	}


static func _format_stat(kind: String, value: Variant) -> String:
	if kind == "delay":
		return "%.2f s" % (float(value) / 60.0)
	return str(int(value))


static func _stat_rows(after_stats: Dictionary, before_stats: Dictionary) -> Array:
	## Lignes de statistiques réelles de la carte, changements prioritaires.
	var changed: Array = []
	var unchanged: Array = []
	for row in STAT_ROWS:
		var key := str(row.get("key", ""))
		if not after_stats.has(key):
			continue
		var kind := str(row.get("kind", "int"))
		var after_raw: Variant = after_stats.get(key, 0)
		if kind == "int" and int(after_raw) == 0 and key != "HP":
			continue
		var before_raw: Variant = before_stats.get(key, 0) if not before_stats.is_empty() else 0
		var after_value := float(after_raw)
		var before_value := float(before_raw)
		var is_changed := before_stats.is_empty() or absf(after_value - before_value) > 0.0001
		var improved := true
		if not before_stats.is_empty():
			improved = (after_value < before_value) if kind == "delay" \
				else (after_value > before_value)
		var entry := {
			"key": key,
			"label_key": str(row.get("label", "")),
			"before": "" if before_stats.is_empty() else _format_stat(kind, before_raw),
			"after": _format_stat(kind, after_raw),
			"changed": is_changed,
			"improved": improved,
		}
		if is_changed:
			changed.append(entry)
		else:
			unchanged.append(entry)
	for entry in unchanged:
		changed.append(entry)
	return changed


static func card(controller, option: Dictionary, index: int, final_balance: int) -> Dictionary:
	## Vue complète d'une carte d'amélioration : nom, icône, niveau actuel et
	## niveau proposé, statistiques avant/après, coût réel du catalogue et état
	## de disponibilité. Le déblocage par récompense est gratuit ; le prix sert
	## à l'achat ensuite en boutique (solde insuffisant = achat différé).
	## Une carte indisponible ne porte aucun prix, niveau ni statistique
	## inventés : ces champs restent inconnus (`price = -1`, `level = 0`).
	var profile = controller.ship.source_state if controller != null and controller.ship != null else null
	var catalog = profile.catalog if profile != null else null
	var type_id := int(option.get("type", -1))
	var level := int(option.get("level", 1))
	var result := {
		"index": index,
		"type_id": type_id,
		"level": 0,
		"current_level": 0,
		"name": ProgressRules.module_name(type_id, 0) if type_id >= 0 else "",
		"price": -1,
		"state": "missing",
		"selectable": false,
		"stats": [],
		"stats_before": {},
		"stats_after": {},
	}
	if catalog == null or type_id < 0 or level < 1 or not catalog.has_type(type_id) \
			or level > catalog.max_level_for(type_id):
		return result
	var after_stats: Dictionary = catalog.stats_for(type_id, level)
	if after_stats.is_empty():
		return result
	var current := 0
	if profile != null:
		current = maxi(ProgressRules.max_unlocked(profile, type_id),
			ProgressRules.max_owned(profile, type_id))
	result["level"] = level
	result["current_level"] = current
	result["name"] = ProgressRules.module_name(type_id, level)
	result["price"] = maxi(0, int(after_stats.get("price", 0)))
	result["stats_after"] = after_stats.duplicate(true)
	var owned := current >= level
	if not owned and profile != null:
		owned = ProgressRules.is_unlocked(profile, type_id, level)
	if owned:
		# Le niveau affiché est le niveau réellement possédé (maxi de l'existant
		# et de l'option) : prix et statistiques suivent ce niveau, pas une
		# option obsolète d'un niveau inférieur.
		var shown_level := clampi(maxi(current, level), 1, catalog.max_level_for(type_id))
		var shown_stats: Dictionary = catalog.stats_for(type_id, shown_level)
		if shown_stats.is_empty():
			shown_level = level
			shown_stats = after_stats
		result["level"] = shown_level
		result["price"] = maxi(0, int(shown_stats.get("price", 0)))
		result["stats_after"] = shown_stats.duplicate(true)
		result["stats_before"] = shown_stats.duplicate(true)
		result["stats"] = _stat_rows(shown_stats, shown_stats).slice(0, MAX_CARD_STATS)
		result["state"] = "owned"
		return result
	result["selectable"] = true
	result["state"] = "expensive" if int(result["price"]) > maxi(0, final_balance) else "available"
	var before_stats: Dictionary = {}
	if current >= 1:
		before_stats = catalog.stats_for(type_id, current)
	result["stats_before"] = before_stats.duplicate(true)
	result["stats"] = _stat_rows(after_stats, before_stats).slice(0, MAX_CARD_STATS)
	return result


static func selectable_indices(controller, options: Array) -> Array:
	var result: Array = []
	if controller == null:
		return result
	var report := report_for(controller)
	var breakdown := rewards(controller, report)
	var final_balance := int(breakdown.get("final", 0))
	for index in range(options.size()):
		var option: Variant = options[index]
		if typeof(option) != TYPE_DICTIONARY:
			continue
		var info := card(controller, option as Dictionary, index, final_balance)
		if bool(info.get("selectable", false)):
			result.append(index)
	return result
