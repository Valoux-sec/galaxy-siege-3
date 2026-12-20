class_name GameState
extends RefCounted
## État d'une partie, séparé du rendu et des systèmes de simulation.
##
## L'original ne possède pas de machine à états explicite : `GameplayScene`
## utilise `_gameIsEnded` et les transitions `goHome()` / `win()`. On conserve
## les mêmes phases observables, avec une phase READY supplémentaire pour
## distinguer un niveau chargé d'un niveau démarré.

signal phase_changed(phase: int)
signal eventLogged(message: String)

enum Phase { READY, PLAYING, WON, LOST }

var phase := Phase.READY
var level_x := 0
var level_y := 0
var level_number := 0
var seed := 0
var time_frames := 0
var reason := ""
var reward_crystals := 0
var crystals_collected := 0
var resources_collected: Dictionary = {}
var modules_lost := 0
var objective_destroyed := false
var score := 0
var enemies_destroyed := 0
## Télémétrie détaillée du combat (rapport de fin de niveau).
var damage_dealt := 0
var damage_received := 0
var shots_fired := 0
var shots_hit := 0
var damage_by_weapon: Dictionary = {}
var kills_by_role: Dictionary = {}
## Récompense adaptée au boss : base de la variante + un palier par phase
## de combat franchie (0, 1 ou 2). Ajoutée à `reward_crystals` à la victoire.
var boss_reward_bonus := 0
var boss_reward_base := 0
var boss_stage_bonus := 0
var boss_stage_reached := 0
var boss_reward_recorded := false
var battle_report: Dictionary = {}
var _hit_shots: Dictionary = {}
var rng: AS3Random = AS3Random.new(0)


func configure(level: Dictionary, seed_value: int, reward: int) -> void:
	phase = Phase.READY
	level_x = int(level.get("x", 0))
	level_y = int(level.get("y", 0))
	level_number = int(level.get("number", level_x))
	seed = seed_value
	time_frames = 0
	reason = ""
	reward_crystals = reward
	crystals_collected = 0
	resources_collected.clear()
	modules_lost = 0
	objective_destroyed = false
	score = 0
	enemies_destroyed = 0
	damage_dealt = 0
	damage_received = 0
	shots_fired = 0
	shots_hit = 0
	damage_by_weapon.clear()
	kills_by_role.clear()
	boss_reward_bonus = 0
	boss_reward_base = 0
	boss_stage_bonus = 0
	boss_stage_reached = 0
	boss_reward_recorded = false
	battle_report.clear()
	_hit_shots.clear()
	rng.set_seed(seed_value)


func begin() -> bool:
	if phase != Phase.READY:
		return false
	phase = Phase.PLAYING
	phase_changed.emit(phase)
	return true


func win(completed_objective: bool = true) -> bool:
	if phase != Phase.PLAYING:
		return false
	phase = Phase.WON
	reason = "objective_destroyed" if completed_objective else "win"
	objective_destroyed = completed_objective
	phase_changed.emit(phase)
	return true


func lose(loss_reason: String = "ship_destroyed") -> bool:
	if phase != Phase.PLAYING:
		return false
	phase = Phase.LOST
	reason = loss_reason
	phase_changed.emit(phase)
	return true


func extract() -> bool:
	## Fin volontaire de la Faille. Ce n'est pas une victoire de campagne :
	## `objective_destroyed` reste faux et aucun écran de récompense de planète
	## ne doit s'ouvrir.
	if phase != Phase.PLAYING:
		return false
	phase = Phase.WON
	reason = "farm_extracted"
	objective_destroyed = false
	phase_changed.emit(phase)
	eventLogged.emit("FAILLE EXTRAITE")
	return true


func is_playing() -> bool:
	return phase == Phase.PLAYING


func is_finished() -> bool:
	return phase == Phase.WON or phase == Phase.LOST


func register_collected(kind: String, count: int = 1) -> void:
	resources_collected[kind] = int(resources_collected.get(kind, 0)) + count


func record_player_shots(count: int) -> void:
	if count > 0:
		shots_fired += count


func record_player_hit(weapon_type: int, applied: int, shot_id: int = 0) -> void:
	## `applied` est le nombre de PV réellement retirés à la cible. Un même
	## projectile (faisceau, rail, éclair) ne compte qu'une fois comme touché.
	if applied <= 0:
		return
	damage_dealt += applied
	var key := str(weapon_type)
	var raw_entry: Variant = damage_by_weapon.get(key, null)
	var entry: Dictionary = raw_entry if typeof(raw_entry) == TYPE_DICTIONARY else {
		"damage": 0, "hits": 0,
	}
	entry["damage"] = int(entry.get("damage", 0)) + applied
	entry["hits"] = int(entry.get("hits", 0)) + 1
	damage_by_weapon[key] = entry
	if shot_id > 0:
		if not _hit_shots.has(shot_id):
			_hit_shots[shot_id] = true
			shots_hit += 1
	else:
		shots_hit += 1


func record_kill(role: String) -> void:
	var key := role if not role.is_empty() else "alien"
	kills_by_role[key] = int(kills_by_role.get(key, 0)) + 1


func record_damage_received(applied: int) -> void:
	if applied > 0:
		damage_received += applied


func record_boss_reward(base_bonus: int, stage_bonus: int, stages: int) -> int:
	## Crédite la récompense de boss une seule fois, avant `win()`.
	if boss_reward_recorded:
		return 0
	boss_reward_recorded = true
	boss_reward_base = maxi(0, base_bonus)
	boss_stage_bonus = maxi(0, stage_bonus)
	boss_stage_reached = maxi(0, stages)
	boss_reward_bonus = boss_reward_base + boss_stage_bonus
	if boss_reward_bonus > 0 and phase == Phase.PLAYING:
		reward_crystals += boss_reward_bonus
	return boss_reward_bonus




func phase_name() -> String:
	match phase:
		Phase.READY:
			return "ready"
		Phase.PLAYING:
			return "playing"
		Phase.WON:
			return "won"
		Phase.LOST:
			return "lost"
	return "unknown"


func snapshot() -> Dictionary:
	return {
		"phase": phase_name(),
		"level": level_number,
		"levelX": level_x,
		"levelY": level_y,
		"seed": seed,
		"timeFrames": time_frames,
		"reason": reason,
		"rewardCrystals": reward_crystals,
		"crystalsCollected": crystals_collected,
		"resourcesCollected": resources_collected.duplicate(true),
		"modulesLost": modules_lost,
		"objectiveDestroyed": objective_destroyed,
		"score": score,
		"enemiesDestroyed": enemies_destroyed,
		"damageDealt": damage_dealt,
		"damageReceived": damage_received,
		"shotsFired": shots_fired,
		"shotsHit": shots_hit,
		"damageByWeapon": damage_by_weapon.duplicate(true),
		"killsByRole": kills_by_role.duplicate(true),
		"bossRewardBonus": boss_reward_bonus,
		"bossRewardBase": boss_reward_base,
		"bossStageBonus": boss_stage_bonus,
		"bossStageReached": boss_stage_reached,
	}
