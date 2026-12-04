class_name GameEffect
extends RefCounted
## Effet visuel léger (impact, explosion) sans allocation de nœud.
##
## Les animations restent celles de l'APK : `Pic_expl_s` (88), `Pic_explodeMod`
## (85), `Bullet_shoot` (87). Chaque effet est retiré à la fin de son animation,
## ce qui évite l'accumulation de nœuds et de textures.

var position := Vector2.ZERO
var velocity := Vector2.ZERO
var texture_id := 88
var frame_count := 8
var frame := 0.0
var frame_speed := 0.25
var life := 0.0
var max_life := 2.0
var scale := 1.0
var rotation := 0.0
var alpha := 1.0
var finished := false


static func create_hit(at: Vector2, damage: int, direction: Vector2) -> GameEffect:
	var effect := GameEffect.new()
	effect.position = at
	effect.velocity = -direction * (1.0 + minf(3.0, float(damage) * 0.2))
	effect.texture_id = 88 if damage >= 3 else 87
	effect.frame_count = 8 if damage >= 3 else 2
	effect.frame_speed = 0.35
	effect.max_life = 0.6 if damage >= 3 else 0.2
	effect.scale = 0.45 + minf(1.2, float(damage) * 0.08)
	effect.rotation = fposmod(at.x * 0.37 + at.y * 0.11, TAU)
	return effect


static func create_explosion(at: Vector2, scale_value: float = 1.0) -> GameEffect:
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 90
	effect.frame_count = 6
	effect.frame_speed = 0.3
	effect.max_life = 0.9
	effect.scale = scale_value
	return effect


static func create_enemy_explosion(at: Vector2, large: bool = false) -> GameEffect:
	## Alien.onDie : exp_a_s (88) pour bounds < 20, exp_a_b (91) sinon.
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 91 if large else 88
	effect.frame_count = 8
	effect.frame_speed = 0.33
	effect.max_life = 1.05
	effect.scale = 1.25 if large else 0.9
	return effect


static func create_module_explosion(at: Vector2) -> GameEffect:
	## exp_module : animation 85, dix images dans l'objet extrait.
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 85
	effect.frame_count = 10
	effect.frame_speed = 0.38
	effect.max_life = 1.25
	effect.scale = 1.0
	return effect


static func create_module_fire(at: Vector2) -> GameEffect:
	## Module.onDie : exp_fire (89) ajouté aux modules à carburant/contrôle.
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 89
	effect.frame_count = 3
	effect.frame_speed = 0.32
	# L'objet exp_fire dure 140 frames à 60 fps ; on conserve sa durée
	# perceptible sans créer un nœud persistant.
	effect.max_life = 1.4
	effect.scale = 0.95
	return effect


static func create_shield_hit(at: Vector2, radius: float = 32.0) -> GameEffect:
	## Module.damageIt : shield_f (111) pour les modules 20/40.
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 111
	effect.frame_count = 1
	effect.frame_speed = 0.0
	effect.max_life = 0.35
	effect.scale = clampf(radius / 64.0, 0.35, 1.6)
	return effect


static func create_muzzle(at: Vector2, angle: float, damage: int,
		bullet_type: int = 0) -> GameEffect:
	## Gun.fire : animation 87, deux images, échelle 2*(0.2 + sqrt(dégâts)*0.4).
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 87
	effect.frame_count = 2
	# Gun.fire : fire.frame = module.bulletType. L'animation 87 ne possède
	# que deux images ; MSprite affiche la dernière au-delà. Le feu de bouche
	# reste sur cette frame (animSpeed nul dans Gun.as).
	effect.frame = float(clampi(bullet_type, 0, 1))
	effect.frame_speed = 0.0
	effect.max_life = 0.14
	effect.scale = (0.2 + sqrt(float(maxi(1, damage))) * 0.4) * 2.0
	effect.rotation = angle
	if bullet_type == 1:
		effect.scale *= 1.15
	return effect


func update() -> void:
	life += 1.0 / 60.0
	frame += frame_speed
	position += velocity
	velocity *= 0.94
	alpha = clampf(1.0 - life / maxf(max_life, 0.001), 0.0, 1.0)
	if life >= max_life or frame >= float(frame_count):
		finished = true
