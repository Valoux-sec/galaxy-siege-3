class_name GameState
extends RefCounted
## État d'une partie, séparé du rendu et des systèmes de simulation.
##
## L'original ne possède pas de machine à états explicite : `GameplayScene`
## utilise `_gameIsEnded` et les transitions `goHome()` / `win()`. On conserve
## les mêmes phases observables, avec une phase READY supplémentaire pour
## distinguer un niveau chargé d'un niveau démarré.

signal phase_changed(phase: int)
signal eventLogged(text: String)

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
	eventLogged.emit("MISSION COMPLETE")
	return true


func lose(loss_reason: String = "ship_destroyed") -> bool:
	if phase != Phase.PLAYING:
		return false
	phase = Phase.LOST
	reason = loss_reason
	phase_changed.emit(phase)
	eventLogged.emit("LOSE")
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


func elapsed_seconds() -> float:
	return float(time_frames) / 60.0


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
	}
