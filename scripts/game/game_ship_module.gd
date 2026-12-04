class_name GameShipModule
extends RefCounted
## Instance runtime d'un module installé.
##
## Les valeurs sont lues depuis `ShipModule.stats`, donc depuis les paramètres
## originaux (`Player.initModilesTable` / `ParametersSet`) et non recalculées
## ici. `currentDelay`, `currentBullet`, `delay` et `bulletsCount` reprennent
## exactement les champs de Unit.as et Module.as.

const SHOOTER_TYPES := [10, 15, 30, 35, 36, 50]
const CABIN_TYPES := [0, 1, 2, 3]
const SHIELD_TYPES := [20, 40]
## Module.updateView : les types 55/56/57 portent un bouton `mod_*` cliquable
## (41 x 41, centré sur le module) au lieu d'une arme.
const BUTTON_TYPES := [55, 56, 57]
const BUTTON_RADIUS := 21.0

var source: ShipModule = null
var id := ""
var type_id := 0
var level := 1
var cell := Vector2i(-1, -1)
var local_offset := Vector2.ZERO
var position := Vector2.ZERO
var rotation := 0.0
var max_hp := 1
var hp := 1
var alive := true
var death_frame := -1
var damage_flash := 0.0

var damage := 0
var weapon_range := 0.0
var delay := 90
var bullets_per_volley := 1
var current_bullet := 1
var current_delay := 22
var bullet_type := 0
var is_shooter := false
var is_shield := false
var is_button := false
var button_used := false
var control := 0
var fuel := 0
var capacity := 0
var current_loading := 0
var loaded_items: Array = []
var gun: GameGun = null


func setup(module: ShipModule) -> void:
	source = module
	id = module.id
	type_id = module.type_id
	level = module.level
	cell = module.cell
	max_hp = maxi(1, int(module.stat("HP", 1)))
	hp = max_hp
	damage = int(module.stat("damage", 0))
	weapon_range = float(module.stat("range", 0))
	delay = maxi(1, int(module.stat("delay", 90)))
	bullets_per_volley = maxi(1, int(module.stat("bulletsCount", 1)))
	current_bullet = bullets_per_volley
	current_delay = int(delay / 4.0)
	control = int(module.stat("control", 0))
	fuel = int(module.stat("fuel", 0))
	capacity = int(module.stat("capacity", 0))
	is_shooter = type_id in SHOOTER_TYPES
	is_shield = type_id in SHIELD_TYPES
	is_button = type_id in BUTTON_TYPES
	button_used = false
	match type_id:
		15:
			bullet_type = 1
		35:
			bullet_type = 4
		36:
			bullet_type = 5
		_:
			bullet_type = 0
	if is_shooter:
		gun = GameGun.new()
		gun.setup(self)


func health_ratio() -> float:
	return clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)


func can_shoot() -> bool:
	return alive and is_shooter and gun != null and damage > 0


func is_cabin() -> bool:
	return type_id in CABIN_TYPES


func is_grabber() -> bool:
	return type_id == 25


func is_fuel() -> bool:
	return type_id == 5


func can_use_button() -> bool:
	return is_button and alive and not button_used


func button_hit(world_position: Vector2) -> bool:
	return can_use_button() \
		and position.distance_to(world_position) <= BUTTON_RADIUS


func shield_field_radius() -> float:
	## Rayon du champ de force des modules 20/40 : la portée des armes, qui
	## est aussi `bounds` dans `ShipModuleTarget`. Le rendu et la collision
	## lisent cette même valeur, donc le rond dessiné est la zone qui bloque.
	if not is_shield:
		return 0.0
	return weapon_range


func take_raw_damage(amount: int) -> int:
	if not alive or amount <= 0:
		return 0
	hp = maxi(0, hp - amount)
	damage_flash = 1.0
	if hp <= 0:
		alive = false
	return amount


func tick_visual() -> void:
	damage_flash = maxf(0.0, damage_flash - 0.08)


func release() -> void:
	## Coupe le cycle GameShipModule <-> GameGun et détache la source de
	## sauvegarde. Appelé à la fermeture d'une partie, pas pendant le combat.
	if gun != null:
		gun.target = null
		gun.module = null
		gun = null
	loaded_items.clear()
	source = null
	alive = false


func reset_cooldown() -> void:
	current_delay = int(delay / 4.0)
	current_bullet = bullets_per_volley


func to_dict() -> Dictionary:
	return {
		"id": id,
		"type": type_id,
		"level": level,
		"cell": [cell.x, cell.y],
		"hp": hp,
		"maxHp": max_hp,
		"alive": alive,
		"damage": damage,
		"buttonUsed": button_used,
		"range": weapon_range,
		"delay": delay,
		"gunAngle": gun.angle if gun != null else 0.0,
		"target": gun.target.id if gun != null and gun.target != null else "",
	}
