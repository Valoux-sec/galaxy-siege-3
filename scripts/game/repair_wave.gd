class_name RepairWave
extends RefCounted
## Vague de réparation du module REPAIR MODULE (56), d'après `ShipWave.as`
## (`eff_healWave`) et `Effect.as` (type 2).
##
## L'onde part du module cliqué et avance de 5 px par frame. Chaque module du
## vaisseau atteint est soigné une seule fois de la moitié de ses PV maximaux,
## plafonné à `HP` (`ShipWave.healModule`), puis reçoit l'éclair `eff_e`
## (texture 159). L'onde se retire quand tous les modules vivants au départ ont
## été atteints.

const SPEED := 5.0
const MAX_RADIUS := 700.0

var center := Vector2.ZERO
var phase := 0.0
var finished := false
var healed: Dictionary = {}
var heal_events: Array = []


func setup(at: Vector2) -> void:
	center = at
	phase = 0.0
	finished = false
	healed.clear()
	heal_events.clear()


func radius() -> float:
	return phase


func update(ship: ShipController, effects: Array) -> void:
	if finished or ship == null:
		return
	phase += SPEED
	var radius_squared := phase * phase
	for value in ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive:
			continue
		if healed.has(module.id):
			continue
		if center.distance_squared_to(module.position) > radius_squared:
			continue
		healed[module.id] = true
		var before := module.hp
		if module.hp < module.max_hp:
			# `Math.min(HP, currentHP + HP / 2)` : l'ajout vaut la moitié des
			# PV maximaux, jamais plus que ce qu'il manque.
			module.hp = mini(module.max_hp,
				int(floor(float(module.hp) + float(module.max_hp) * 0.5)))
		heal_events.append({"module": module.id, "before": before,
			"after": module.hp, "maxHp": module.max_hp})
		if module.hp > before:
			effects.append(GameEffect.create_heal_spark(module.position))
	var all_healed := true
	for value in ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive and not healed.has(module.id):
			all_healed = false
			break
	if all_healed or phase >= MAX_RADIUS:
		finished = true


func summary() -> Dictionary:
	return {
		"center": [center.x, center.y],
		"radius": radius(),
		"healed": healed.size(),
		"events": heal_events.size(),
	}
