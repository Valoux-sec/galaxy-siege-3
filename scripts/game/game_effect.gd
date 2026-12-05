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
var scale_x := 1.0
var scale_y := 1.0
var rotation := 0.0
var alpha := 1.0
var tint := Color.WHITE
var finished := false
## Animation `shield_f` : l'arc reste accroché à `anchor`, tourné vers
## `direction`, et oscille sur `radius` comme le `midX` d'origine.
var timeline_kind := ""
var anchor := Vector2.ZERO
var direction := Vector2.UP
var radius := 32.0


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


const SHIELD_ARC_ROTATION := -PI / 2.0
## `shield_f` appelle `this.remove` à la frame 21, soit 0,35 s à 60 fps.
const SHIELD_F_FRAMES := 21.0


static func create_shield_hit(at: Vector2, radius: float = 32.0,
		direction: Vector2 = Vector2.UP) -> GameEffect:
	## Module.damageIt : shield_f (111) pour les modules 20/40.
	##
	## L'original place l'arc au centre du module, le tourne vers l'attaquant
	## (`r = atan2(attacker - module)`) puis anime `midX` entre 57 et 53.
	## On conserve l'orientation, le va-et-vient sur le rayon et la
	## contraction de l'arc pendant 21 frames. La direction par défaut est le
	## haut, ce qui reproduit le placement historique quand l'attaquant n'est
	## pas connu.
	var effect := GameEffect.new()
	var aimed := direction
	if aimed.length_squared() < 0.0001:
		aimed = Vector2.UP
	aimed = aimed.normalized()
	effect.timeline_kind = "shield_f"
	effect.anchor = at
	effect.direction = aimed
	effect.radius = maxf(radius, 8.0)
	effect.rotation = aimed.angle()
	effect.position = at + aimed * effect.radius
	effect.texture_id = 111
	effect.frame_count = 1
	effect.frame_speed = 0.0
	effect.max_life = SHIELD_F_FRAMES / 60.0
	# `scale = range / 64` dans Module.as, puis la timeline applique 0,5 sur
	# scaleX/scaleY : pour un rayon de 40 l'arc final mesure 5 x 20 px.
	effect.scale = clampf(radius / 64.0, 0.35, 1.6) * 0.5
	effect.tint = Color(0.66, 0.88, 1.0, 1.0)
	return effect


static func create_heal_spark(at: Vector2) -> GameEffect:
	## `eff_e` (Ship_eff_razryad, texture 159) : huit images jouées sur 24
	## frames, posées sur chaque module atteint par la vague de réparation.
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 159
	effect.frame_count = 8
	effect.frame_speed = 0.22
	effect.max_life = 0.55
	effect.scale = 0.8
	effect.rotation = fposmod(at.x * 0.7 + at.y * 0.3, TAU)
	effect.tint = Color(0.62, 1.0, 0.82, 0.95)
	return effect


static func create_support_streak(at: Vector2, angle: float) -> GameEffect:
	## `supportShip_w` : six arcs `Help_circle_w` (74) qui s'écartent du
	## module appelant, puis s'effacent.
	var effect := GameEffect.new()
	effect.position = at + Vector2.RIGHT.rotated(angle) * 10.0
	effect.velocity = Vector2.RIGHT.rotated(angle) * 260.0
	effect.texture_id = 74
	effect.frame_count = 1
	effect.frame_speed = 0.0
	effect.max_life = 0.5
	effect.scale = 1.0
	effect.rotation = angle + PI / 2.0
	effect.tint = Color(0.72, 1.0, 0.86, 0.9)
	return effect


static func create_muzzle(at: Vector2, angle: float, damage: int,
		bullet_type: int = 0) -> GameEffect:
	## Gun.fire : animation 87, deux images, échelle 2*(0.2 + sqrt(dégâts)*0.4).
	var effect := GameEffect.new()
	effect.position = at
	effect.texture_id = 87
	# Gun.fire : `fire.frame = module.bulletType` ; Bullet_shoot n'a que deux
	# images, donc la frame affichée suit la parité du type de balle.
	effect.frame = float(bullet_type % 2)
	effect.frame_count = 2
	effect.frame_speed = 0.0
	effect.max_life = 0.14
	effect.scale = (0.2 + sqrt(float(maxi(1, damage))) * 0.4) * 2.0
	effect.rotation = angle
	return effect


func update() -> void:
	life += 1.0 / 60.0
	if timeline_kind == "shield_f":
		_update_shield_f()
	else:
		frame += frame_speed
		position += velocity
		velocity *= 0.94
		alpha = clampf(1.0 - life / maxf(max_life, 0.001), 0.0, 1.0)
	if life >= max_life or frame >= float(frame_count):
		finished = true


func _update_shield_f() -> void:
	## Timeline d'origine : midX 57,53,57,54,57,55,57,56,57 aux frames
	## 0,3,6...21 ; scaleX 0,5 -> 0,45 ; scaleY 0,5 -> 0,4 ; alpha 1 puis
	## retrait à la frame 21. Un sinus de période 6 frames reproduit le
	## va-et-vient ; le fondu final n'existe pas dans l'AS3 mais évite le
	## clignotement sec de la dernière image.
	var progress := clampf(life / maxf(max_life, 0.001), 0.0, 1.0)
	var age := life * 60.0
	var wobble := sin(age * TAU / 6.0) * 0.035
	position = anchor + direction * (radius * (1.0 + wobble))
	rotation = direction.angle() + wobble * 0.22
	scale_x = lerpf(1.0, 0.9, progress)
	scale_y = lerpf(1.0, 0.8, progress)
	if progress < 0.82:
		alpha = 1.0
	else:
		alpha = clampf((1.0 - progress) / 0.18, 0.0, 1.0)
