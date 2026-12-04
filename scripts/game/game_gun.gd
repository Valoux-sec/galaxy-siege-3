class_name GameGun
extends RefCounted
## Tourelle runtime : reprise de Gun.as.
##
## `rotationSpeed = 0.07` (0.035 pour les roquettes), cible acquise par
## Module.updateLogic toutes les 16 frames (`GameplayScene.time & 0x0F == 6`),
## tir uniquement si l'angle restant est inférieur ou égal à la vitesse de
## rotation. Le point de sortie vient des métriques de `getGunTextureFrame` ;
## 28 px ne sert que de repli si le générateur n'est pas disponible.

const DEFAULT_ROTATION_SPEED := 0.07
const ROCKET_ROTATION_SPEED := 0.035
const SHOOT_POINT := 28.0
# Gun.updtaeView : `fire.midX = 3`. `getMidpointFromTexture` n'est jamais
# appelé dans l'AS3, donc l'image 87 est bien dessinée 3 px plus loin que le
# point de sortie de la balle (qui, lui, reste à `shootPoint`).
const FLASH_OFFSET := 3.0

var module: GameShipModule = null
var angle := -PI / 2.0
var target: CombatTarget = null
var rotation_speed := DEFAULT_ROTATION_SPEED
var shoot_point := SHOOT_POINT
var recoil := 0.0
var recoil_speed := 0.0
var shots := 0


func setup(value: GameShipModule) -> void:
	module = value
	angle = -PI / 2.0
	rotation_speed = ROCKET_ROTATION_SPEED if module.type_id == 30 else DEFAULT_ROTATION_SPEED
	shoot_point = 0.0 if module.type_id == 30 else SHOOT_POINT
	# Gun.updtaeView reprend allShootPoints + midX du générateur. Le point de
	# sortie dépend donc du canon dessiné, pas d'une constante commune.
	if module.type_id != 30:
		var metrics := HangarAssets.gun_metrics(module.source)
		if not metrics.is_empty():
			shoot_point = float(metrics.get("shootPoint", shoot_point))
	target = null
	recoil = 0.0
	recoil_speed = 0.0
	shots = 0


func angle_to(point: Vector2) -> float:
	var delta := atan2(point.y - module.position.y, point.x - module.position.x) - angle
	while delta > PI:
		delta -= TAU
	while delta < -PI:
		delta += TAU
	return delta


func rotate_step(speed: float) -> float:
	var delta := 0.0
	if target != null:
		delta = angle_to(target.position)
	angle = _step_to(angle, angle + delta, speed)
	angle = fposmod(angle, TAU)
	return delta


func aim_error() -> float:
	if target == null:
		return INF
	return absf(angle_to(target.position))


func muzzle_position() -> Vector2:
	return module.position + Vector2(cos(angle), sin(angle)) * shoot_point


func flash_position() -> Vector2:
	## Position du feu de bouche `Bullet_shoot` (texture 87).
	return muzzle_position() + Vector2(cos(angle), sin(angle)) * FLASH_OFFSET


func kick() -> void:
	# Gun.shoot : `midXspeed = backforce` (impulsion, pas déplacement) et
	# `midXt = midX` (0). Le canon recule de quelques pixels puis revient ;
	# la roquette (type 30) a un recul fixe de 1 px.
	var backforce := -1.0
	if module != null and module.type_id != 30:
		backforce = -minf(8.0, sqrt(float(maxi(1, module.damage))))
	recoil_speed = backforce
	shots += 1


func update_recoil() -> void:
	recoil += recoil_speed
	recoil_speed += -recoil / 20.0
	recoil_speed *= 0.8


func _step_to(current: float, goal: float, speed: float) -> float:
	if absf(goal - current) <= speed:
		return goal
	if goal > current:
		return current + speed
	return current - speed
