class_name HealthSystem
extends RefCounted
## Dégâts, boucliers et survie du vaisseau.
##
## Règles reprises de Unit.damageIt et Module.onDie :
## - cabine 2 vivante : 25 % d'ignorer un dégât de 1, sinon -25 % par cabine ;
## - les PV appartiennent aux modules (pas de PV global inventé) ;
## - la mort d'une cabine retire son `controll` de `TOTAL_CABINS` ;
## - la mort de la dernière cabine déclenche `goHome()` (défaite) ;
## - la mort d'un réservoir réduit `currentFuel` au prorata du carburant perdu ;
## - les boucliers 20/40 régénèrent de `min(5, HP/20)` toutes les 60 frames,
##   à la frame 30.

const SHIELD_REGEN_TYPES := [20, 40]


func damage_module(ship: ShipController, module: GameShipModule, amount: int,
		state: GameState) -> Dictionary:
	if ship == null or module == null or not module.alive or amount <= 0:
		return {"applied": 0, "destroyed": false, "gameOver": false, "drops": [], "position": Vector2.ZERO}
	var applied := amount
	if ship.improve_shield > 0:
		if amount <= 1:
			if state.rng.rnd() < 0.25:
				return {"applied": 0, "destroyed": false, "gameOver": false, "drops": [], "position": Vector2.ZERO}
		else:
			applied = int(float(amount) - float(amount) / 4.0 * float(ship.improve_shield))
			applied = maxi(1, applied)
	module.take_raw_damage(applied)
	if module.alive:
		return {"applied": applied, "destroyed": false, "gameOver": false, "drops": [], "position": Vector2.ZERO}

	state.modules_lost += 1
	module.death_frame = state.time_frames
	var drops: Array = []
	if module.is_grabber():
		drops = module.loaded_items.duplicate()
		module.loaded_items.clear()
		module.current_loading = 0
	ship.total_cabins -= module.control
	var old_total_fuel := ship.total_fuel
	if module.fuel > 0 or module.control > 0:
		if old_total_fuel > 0:
			ship.current_fuel *= 1.0 - float(module.fuel) / float(old_total_fuel)
			ship.current_fuel = maxf(0.0, ship.current_fuel)
	ship.recalc_stats()
	var game_over := ship.total_cabins <= 0
	if game_over:
		state.lose("ship_destroyed")
	# Return position for LosedDetail effect
	var mod_pos := module.get_world_position(ship.position)
	return {
		"applied": applied,
		"destroyed": true,
		"gameOver": game_over,
		"drops": drops,
		"position": mod_pos,
	}


func regen_shields(ship: ShipController, time_frames: int) -> int:
	if time_frames % 60 != 30:
		return 0
	var healed := 0
	for value in ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive:
			continue
		if module.type_id not in SHIELD_REGEN_TYPES:
			continue
		if module.hp >= module.max_hp:
			continue
		var step := mini(5, int(float(module.max_hp) / 20.0))
		module.hp = mini(module.max_hp, module.hp + step)
		healed += step
	return healed


func destroy_cabins(ship: ShipController, state: GameState) -> int:
	var destroyed := 0
	for value in ship.modules.duplicate():
		var module := value as GameShipModule
		if module != null and module.alive and module.is_cabin():
			var result := damage_module(ship, module, module.hp, state)
			if bool(result.get("destroyed", false)):
				destroyed += 1
	return destroyed


func damage_ship_test(ship: ShipController, state: GameState, amount: int) -> Dictionary:
	# Outil de test/rendu : applique un dégât à la première cabine vivante.
	var cabin := ship.first_cabin()
	if cabin == null:
		return {"applied": 0, "destroyed": false, "gameOver": true, "drops": []}
	return damage_module(ship, cabin, amount, state)


func damage_random_module(ship: ShipController, state: GameState, amount: int) -> Dictionary:
	for value in ship.modules:
		var module := value as GameShipModule
		if module != null and module.alive:
			return damage_module(ship, module, amount, state)
	return {"applied": 0, "destroyed": false, "gameOver": true, "drops": []}
