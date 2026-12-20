extends RefCounted
## Rapport de combat d'un niveau : télémétrie réelle de `GameState`, objectifs
## secondaires, bonus de performance et comparaison au record du niveau.
##
## Volontairement sans `class_name` : chargé par `preload` depuis les écrans,
## les tests et `ShipState`, comme les autres helpers sans cache d'éditeur.

const OBJ_NO_LOSS := "no_loss"
const OBJ_SWIFT := "swift"
const OBJ_ACCURATE := "accurate"

const BONUS_NO_LOSS := 3
const BONUS_SWIFT := 2
const BONUS_ACCURATE := 2
const ACCURATE_MIN_SHOTS := 5
const ACCURATE_MIN_PERCENT := 50
const PAR_BASE_FRAMES := 3600
const PAR_FRAMES_PER_SECTOR := 30

const _PROGRESS_RULES := preload("res://scripts/progression/progress_rules.gd")
## Champs compacts persistés dans `pending_reward["report"]`.
const SAVED_KEYS := ["won", "levelNumber", "frames", "damageDealt",
	"damageTaken", "kills", "shots", "hits", "accuracy", "bestWeaponType",
	"bestWeaponDamage", "bonus", "rating", "previousBest", "bestRating",
	"newRecord", "bossBonus", "bossBase", "bossStageBonus", "bossStages"]


static func par_frames(level_number: int) -> int:
	return PAR_BASE_FRAMES + maxi(0, level_number) * PAR_FRAMES_PER_SECTOR


static func accuracy_percent(state) -> int:
	if state == null or state.shots_fired <= 0:
		return 0
	var ratio := 100.0 * float(state.shots_hit) / float(state.shots_fired)
	return clampi(int(round(ratio)), 0, 100)


static func objective_keys(state) -> Array:
	## Trois objectifs secondaires facultatifs, calculés depuis les faits de la
	## partie : aucune donnée inventée, aucun objectif impossible sur un niveau.
	var result: Array = []
	if state == null:
		return result
	if state.modules_lost == 0:
		result.append(OBJ_NO_LOSS)
	if state.time_frames <= par_frames(state.level_number):
		result.append(OBJ_SWIFT)
	if state.shots_fired >= ACCURATE_MIN_SHOTS \
			and accuracy_percent(state) >= ACCURATE_MIN_PERCENT:
		result.append(OBJ_ACCURATE)
	return result


static func bonus_for(keys: Array) -> int:
	var bonus := 0
	for value in keys:
		match str(value):
			OBJ_NO_LOSS:
				bonus += BONUS_NO_LOSS
			OBJ_SWIFT:
				bonus += BONUS_SWIFT
			OBJ_ACCURATE:
				bonus += BONUS_ACCURATE
	return bonus


static func best_weapon(state) -> Dictionary:
	var best_type := 0
	var best_damage := 0
	var best_hits := 0
	if state == null:
		return {"type": 0, "damage": 0, "hits": 0}
	var types: Array = state.damage_by_weapon.keys()
	types.sort()
	for raw_type in types:
		var type_id := int(raw_type)
		var raw_entry: Variant = state.damage_by_weapon.get(raw_type, {})
		var entry: Dictionary = raw_entry if typeof(raw_entry) == TYPE_DICTIONARY else {}
		var dealt := maxi(0, int(entry.get("damage", 0)))
		var hits := maxi(0, int(entry.get("hits", 0)))
		if dealt > best_damage:
			best_type = type_id
			best_damage = dealt
			best_hits = hits
	return {"type": best_type, "damage": best_damage, "hits": best_hits}


static func weapon_name(type_id: int) -> String:
	if type_id <= 0:
		return ""
	var title := _PROGRESS_RULES.module_name(type_id, 0)
	if title == str(type_id):
		return ""
	return title


static func rating_for(state) -> int:
	## Note de performance : dégâts réellement infligés + ennemis éliminés.
	## Sert de record personnel par niveau ; indépendante du tirage des
	## récompenses, donc comparable d'une partie à l'autre.
	if state == null:
		return 0
	return maxi(0, state.damage_dealt) + maxi(0, state.enemies_destroyed) * 5


static func build(state, profile = null, won: bool = true) -> Dictionary:
	var objectives := objective_keys(state) if won else []
	var bonus := bonus_for(objectives) if won else 0
	var best := best_weapon(state)
	var previous_best := 0
	if profile != null and state != null and state.level_x >= 0:
		previous_best = int(profile.level_record(state.level_x, state.level_y)
			.get("bestRating", 0))
	var rating := rating_for(state)
	var new_record := won and rating > previous_best
	return {
		"won": won,
		"levelNumber": int(state.level_number) if state != null else 0,
		"frames": int(state.time_frames) if state != null else 0,
		"damageDealt": int(state.damage_dealt) if state != null else 0,
		"damageTaken": int(state.damage_received) if state != null else 0,
		"kills": int(state.enemies_destroyed) if state != null else 0,
		"shots": int(state.shots_fired) if state != null else 0,
		"hits": int(state.shots_hit) if state != null else 0,
		"accuracy": accuracy_percent(state) if state != null else 0,
		"bestWeaponType": int(best["type"]),
		"bestWeaponDamage": int(best["damage"]),
		"bestWeaponName": weapon_name(int(best["type"])),
		"objectives": objectives.duplicate(),
		"bonus": bonus,
		"bossBonus": maxi(0, int(state.boss_reward_bonus)) if state != null else 0,
		"bossBase": maxi(0, int(state.boss_reward_base)) if state != null else 0,
		"bossStageBonus": maxi(0, int(state.boss_stage_bonus)) if state != null else 0,
		"bossStages": maxi(0, int(state.boss_stage_reached)) if state != null else 0,
		"rating": rating,
		"previousBest": previous_best,
		"bestRating": maxi(previous_best, rating) if won else previous_best,
		"newRecord": new_record,
	}


static func from_saved(saved: Dictionary, state, profile = null, won: bool = true) -> Dictionary:
	## Reconstruit un rapport complet depuis les champs compacts sauvegardés
	## dans `pending_reward`. Une récompense antérieure au rapport (profil
	## migré v4) n'invente ni objectif ni bonus : le rapport est neutre et
	## marqué `legacy`, sans record. Le nom d'arme est relu dans la langue
	## courante depuis le type sauvegardé.
	if saved.is_empty():
		var legacy := build(null, null, false)
		legacy["won"] = won
		legacy["levelNumber"] = int(state.level_number) if state != null else 0
		legacy["legacy"] = true
		return legacy
	var report := build(state, profile, won)
	for key in SAVED_KEYS:
		if saved.has(key):
			report[key] = saved[key]
	if saved.has("objectives") and typeof(saved["objectives"]) == TYPE_ARRAY:
		report["objectives"] = (saved["objectives"] as Array).duplicate()
	report["won"] = won
	var saved_type := int(report.get("bestWeaponType", 0))
	if saved_type > 0:
		report["bestWeaponName"] = weapon_name(saved_type)
	return report
