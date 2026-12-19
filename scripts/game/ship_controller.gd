class_name ShipController
extends RefCounted
## Physique et agrégats du vaisseau, d'après Ship.as.
##
## Constantes et ordre reproduits :
## - `SPEED = 0.015` par frame, appliqué aux axes X/Y ;
## - frottement `0.99` avec carburant, `0.995` sans carburant, puis
##   `0.98` supplémentaire pendant `lockScreenCounter` ;
## - `rSpeed *= 0.95`, rotation appliquée au vaisseau ;
## - consommation `0.005`/frame en poussée (sauf pendant le verrou d'écran)
##   et `0.0015`/frame au repos ;
## - statistiques recalculées uniquement sur les modules vivants ;
## - collision au sol testée 20 px devant/derrière chaque module ;
## - correction de bord écran avec une force `1/380`.
## Le vaisseau n'est jamais déplacé directement par la souris : les entrées
## sont converties en poussées, comme dans le jeu d'origine.

const SHIP_STATS := preload("res://scripts/ship/ship_stats.gd")
const SPEED := 0.015
const FRICTION_FUEL := 0.99
const FRICTION_EMPTY := 0.995
const LOCK_FRICTION := 0.98
const ROTATION_FRICTION := 0.95
const FUEL_THRUST := 0.005
const FUEL_IDLE := 0.0015
const EDGE_FORCE := 380.0
const SCREEN_SIZE := Vector2(820, 480)

var source_state: ShipState = null
var modules: Array = []
var position := Vector2.ZERO
var velocity := Vector2.ZERO
var rotation := 0.0
var rotation_speed := 0.0
var width := 25.0
var height := 25.0
var total_fuel := 0
var current_fuel := 0.0
## La Faille entretient le réacteur : le carburant ne baisse jamais et un
## vaisseau sans réservoir garde une poussée minimale. La campagne conserve la
## consommation normale.
var unlimited_fuel := false
var total_cabins := 0
var total_capacity := 0
var improve_firerate := 0
var improve_shield := 0
var speed := SPEED
var engine_on := false
var fuel_alerted := false
var initial_fuel_set := false


func setup(value: ShipState) -> void:
	source_state = value
	modules.clear()
	for source in value.get_ship_modules():
		var module := GameShipModule.new()
		module.setup(source)
		modules.append(module)
	_layout_modules()
	total_fuel = 0
	recalc_stats()
	current_fuel = float(total_fuel)
	initial_fuel_set = true
	disable_engines()


func _layout_modules() -> void:
	if modules.is_empty():
		width = 25.0
		height = 25.0
		return
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for module in modules:
		var raw := Vector2((module.cell.x - 4) * 50.0, (module.cell.y - 2) * 50.0)
		module.local_offset = raw
		min_x = minf(min_x, raw.x)
		max_x = maxf(max_x, raw.x)
		min_y = minf(min_y, raw.y)
		max_y = maxf(max_y, raw.y)
	var center_shift := Vector2(-(max_x + min_x) / 2.0, -(max_y + min_y) / 2.0)
	for module in modules:
		module.local_offset += center_shift
	width = (max_x - min_x) / 2.0 + 25.0
	height = (max_y - min_y) / 2.0 + 25.0


func recalc_stats() -> Dictionary:
	improve_firerate = 0
	improve_shield = 0
	speed = SPEED
	total_fuel = 0
	total_cabins = 0
	total_capacity = 0
	for module in modules:
		if module != null and module.source != null:
			module.apply_synergies({})
	var entries: Array = []
	for module in modules:
		if module == null or not module.alive:
			continue
		entries.append({"id": module.id, "type_id": module.type_id,
			"cell": module.cell, "alive": true})
	var bonuses: Dictionary = SHIP_STATS.synergy_bonuses(entries).get("byId", {})
	for module in modules:
		if module == null:
			continue
		if module.alive:
			module.apply_synergies(bonuses.get(module.id, {}))
		if not module.alive:
			continue
		if module.type_id == 1:
			improve_firerate += 1
		elif module.type_id == 2:
			improve_shield += 1
		elif module.type_id == 3:
			speed *= 1.3
		total_capacity += module.capacity
		total_fuel += module.fuel
		total_cabins += module.control
	return {
		"fuel": total_fuel,
		"cabins": total_cabins,
		"capacity": total_capacity,
		"fireRate": improve_firerate,
		"shield": improve_shield,
		"speed": speed,
	}


func update_module_positions() -> void:
	for module in modules:
		module.position = position + module.local_offset.rotated(rotation)


func disable_engines() -> void:
	## `Ship.update` coupe les moteurs à chaque frame ; la fin de partie doit
	## aussi les couper immédiatement, sans attendre un `step()` qui n'aura
	## plus lieu.
	engine_on = false


func step(state: GameState, level: LevelManager, camera: Vector2, input: Dictionary,
		screen_locked: bool = false) -> void:
	disable_engines()
	if unlimited_fuel:
		# Le réservoir affiché reste plein : la brèche alimente le réacteur.
		current_fuel = maxf(float(total_fuel), 1.0)
	var thrust := false
	if current_fuel > 0.0:
		if bool(input.get("down", false)):
			engine_on = true
			thrust = true
			velocity.y += speed
		if bool(input.get("up", false)):
			engine_on = true
			thrust = true
			velocity.y -= speed
		if bool(input.get("right", false)):
			engine_on = true
			thrust = true
			rotation_speed += (0.06 - rotation) / 1000.0
			velocity.x += speed
		if bool(input.get("left", false)):
			engine_on = true
			thrust = true
			rotation_speed += (-0.06 - rotation) / 1000.0
			velocity.x -= speed
		# Ship.as : la poussée ne consomme du carburant que si
		# `lockScreenCounter <= 0`.
		if thrust and not unlimited_fuel and not screen_locked:
			current_fuel -= FUEL_THRUST
		if not unlimited_fuel:
			current_fuel -= FUEL_IDLE
			if current_fuel < 1.0 and state.rng.rnd() > maxf(0.0, current_fuel):
				engine_on = false
		velocity *= FRICTION_FUEL
	else:
		velocity *= FRICTION_EMPTY
	# Ship.as applique ce frottement en plus, même réservoir vide.
	if screen_locked:
		velocity *= LOCK_FRICTION
	current_fuel = maxf(0.0, current_fuel)
	rotation_speed *= ROTATION_FRICTION
	position += velocity
	rotation += rotation_speed
	_apply_terrain_collisions(level)
	_apply_screen_edges(camera)
	update_module_positions()


func _apply_terrain_collisions(level: LevelManager) -> void:
	if level == null or level.terrain == null:
		return
	for module in modules:
		if not module.alive:
			continue
		if velocity.x > 0.0 and level.terrain.is_ground_world(module.position + Vector2(20, 0)):
			velocity.x *= -0.1
		elif velocity.x < 0.0 and level.terrain.is_ground_world(module.position - Vector2(20, 0)):
			velocity.x *= -0.1
		if velocity.y > 0.0 and level.terrain.is_ground_world(module.position + Vector2(0, 20)):
			velocity.y *= -0.1
		elif velocity.y < 0.0 and level.terrain.is_ground_world(module.position - Vector2(0, 20)):
			velocity.y *= -0.1


func _apply_screen_edges(camera: Vector2) -> void:
	var screen := position - camera
	if velocity.x > 0.0 and screen.x > SCREEN_SIZE.x - width:
		velocity.x += (screen.x - (SCREEN_SIZE.x - width)) / -EDGE_FORCE
	elif velocity.x < 0.0 and screen.x < width:
		velocity.x += (screen.x - width) / -EDGE_FORCE
	if velocity.y > 0.0 and screen.y > SCREEN_SIZE.y - height:
		velocity.y += (screen.y - (SCREEN_SIZE.y - height)) / -EDGE_FORCE
	elif velocity.y < 0.0 and screen.y < height:
		velocity.y += (screen.y - height) / -EDGE_FORCE


func screen_position(camera: Vector2) -> Vector2:
	return position - camera


func alive_modules() -> Array:
	var result: Array = []
	for module in modules:
		if module.alive:
			result.append(module)
	return result


func shooters() -> Array:
	var result: Array = []
	for module in modules:
		if module.alive and module.is_shooter and module.gun != null:
			result.append(module)
	return result


func grabbers() -> Array:
	var result: Array = []
	for module in modules:
		if module.alive and module.is_grabber():
			result.append(module)
	return result


func first_cabin() -> GameShipModule:
	for module in modules:
		if module.alive and module.is_cabin():
			return module
	return null


func module_by_id(module_id: String) -> GameShipModule:
	for module in modules:
		if module.id == module_id:
			return module
	return null






func add_to_fuel(amount: float) -> void:
	current_fuel = minf(float(total_fuel), current_fuel + amount)


func to_dict() -> Dictionary:
	return {
		"position": [position.x, position.y],
		"velocity": [velocity.x, velocity.y],
		"rotation": rotation,
		"width": width,
		"height": height,
		"fuel": current_fuel,
		"totalFuel": total_fuel,
		"cabins": total_cabins,
		"capacity": total_capacity,
		"fireRate": improve_firerate,
		"shield": improve_shield,
		"speed": speed,
		"modules": modules.size(),
		"aliveModules": alive_modules().size(),
	}
