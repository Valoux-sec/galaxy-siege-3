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


func update() -> void:
	life += 1.0 / 60.0
	frame += frame_speed
	position += velocity
	velocity *= 0.94
	alpha = clampf(1.0 - life / maxf(max_life, 0.001), 0.0, 1.0)
	if life >= max_life or frame >= float(frame_count):
		finished = true
