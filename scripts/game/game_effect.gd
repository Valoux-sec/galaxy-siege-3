class_name GameEffect
extends RefCounted
## Feuilles VFX : chargées par preload, pas par autoload ni class_name
## (un autoload nommé comme la classe est refusé, et un class_name n'est
## pas enregistré dans un export PCK).
const VFX := preload("res://scripts/game/vfx_assets.gd")
const TURRET_KIT := preload("res://scripts/game/turret_kit.gd")
## Effet visuel léger (impact, explosion) sans allocation de nœud.
##
## Les animations viennent de l'APK : `Pic_explodeMod` (85), `exp_fire` (89),
## `Bullet_shoot` (87), ou du pack VFX pour les impacts et les explosions
## (`VfxAssets`). Chaque effet est retiré à la fin de son animation, ce qui
## évite l'accumulation de nœuds et de textures.

var position := Vector2.ZERO
var velocity := Vector2.ZERO
## Texture de l'APK ; -1 pour un effet du pack VFX.
var texture_id := 88
var shot_family := 0
var shot_level := 1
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
## Origine facultative, utilisée par le banc pour compter les VFX d'un système
## précis sans mélanger les impacts ordinaires du combat.
var source := ""
## Animation `shield_f` : l'arc reste accroché à `anchor`, tourné vers
## `direction`, et oscille sur `radius` comme le `midX` d'origine.
var timeline_kind := ""
## Une des feuilles de `VfxAssets` (impact ou explosion). Vide pour les
## animations de l'APK ; sinon `frame` avance d'une image par pas de jeu.
var vfx := ""
var anchor := Vector2.ZERO
var direction := Vector2.UP
var radius := 32.0
## Effet partagé du kit de tourelles 60/61/62 (`manifest.effects`) : clé du
## manifeste, vide sinon. `kit_grow` fait grossir l'image de 0 à cette valeur
## relative pendant la vie de l'effet (flash, explosion).
var kit_effect := ""
var kit_grow := 0.0


static func _create_vfx(kind: String, at: Vector2, scale_value: float) -> GameEffect:
	## Effet du pack VFX : une image par pas de jeu. L'art contient son propre
	## fondu, donc on n'ajoute ni transparence ni déplacement.
	var effect := GameEffect.new()
	effect.position = at
	effect.vfx = kind
	effect.texture_id = -1
	effect.frame_count = VFX.frame_count(kind)
	effect.frame_speed = 1.0
	effect.max_life = float(effect.frame_count) / 60.0
	effect.scale = scale_value
	return effect


static func create_hit(at: Vector2, damage: int, direction: Vector2) -> GameEffect:
	## Impact du pack VFX : trois paliers. SmallHit pour les tirs faibles,
	## BigHit dès 3 dégâts, Impact dès 8 - la feuille la plus longue du pack
	## (60 images), pour les coups qui doivent se voir.
	## `direction` reste dans la signature pour les appelants ; l'éclat est
	## radial, donc la rotation ne dépend que de la position.
	var kind := VFX.SMALL_HIT
	var scale_value := 0.62
	if damage >= 8:
		kind = VFX.IMPACT
		scale_value = 1.1
	elif damage >= 3:
		kind = VFX.BIG_HIT
		scale_value = 0.85
	var effect := _create_vfx(kind, at, scale_value)
	effect.rotation = fposmod(at.x * 0.37 + at.y * 0.11, TAU)
	return effect


static func create_explosion(at: Vector2, scale_value: float = 1.0) -> GameEffect:
	## Explosion finale du cœur alien : Explosion1 du pack VFX.
	return _create_vfx(VFX.EXPLOSION_1, at, scale_value)


static func create_enemy_explosion(at: Vector2, large: bool = false) -> GameEffect:
	## Alien.onDie : Explosion2 du pack pour les petits ennemis, Explosion1
	## pour les gros ennemis et les parties de boss.
	return _create_vfx(VFX.EXPLOSION_1 if large else VFX.EXPLOSION_2,
		at, 0.7 if large else 0.5)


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
	# images. Les appelants passent la trame alignée sur la couleur du tir
	# (`GameShipModule.muzzle_frame()`) : 0 rouge-orangé, 1 bleu.
	effect.frame = float(bullet_type % 2)
	effect.frame_count = 2
	effect.frame_speed = 0.0
	effect.max_life = 0.14
	effect.scale = (0.2 + sqrt(float(maxi(1, damage))) * 0.4) * 2.0
	effect.rotation = angle
	return effect


static func _create_kit(key: String, at: Vector2, rotation_value: float,
		max_life_value: float, grow: float) -> GameEffect:
	## Effet du kit de tourelles : image unique du manifeste, fondue linéaire
	## sur `max_life_value` (1 pas de jeu = 1/60 s), croissance `grow`.
	if key.is_empty() or TURRET_KIT.effect_texture(key) == null:
		return null
	var effect := GameEffect.new()
	effect.position = at
	effect.kit_effect = key
	effect.kit_grow = grow
	effect.texture_id = -1
	effect.frame_count = 1
	effect.frame_speed = 0.0
	effect.max_life = max_life_value
	effect.scale = 1.0
	effect.rotation = rotation_value
	return effect


static func create_shot_muzzle(type_id: int, muzzle: Vector2, flash: Vector2,
		angle: float, damage: int, bullet_type: int = 0) -> GameEffect:
	## Feu de bouche d'un tir : flash de bouche du kit ancré sur la bouche
	## (`muzzle`) pour 60/61/62 ; sinon animation 87 d'origine centrée sur
	## `flash`. Si le kit manque, retombe sur l'animation 87.
	if TURRET_KIT.is_kit_type(type_id):
		var kit_flash := _create_kit(TURRET_KIT.effect_key(type_id, "muzzle_flash"),
			muzzle, angle, 0.16, 0.16)
		if kit_flash != null:
			return kit_flash
	return create_muzzle(flash, angle, damage, bullet_type)


static func is_kit_owner(owner_type: int) -> bool:
	## Vrai pour un tir des tourelles 60/61/62 (effets du kit de tourelles).
	return TURRET_KIT.is_kit_type(owner_type)


static func create_weapon_hit(at: Vector2, damage: int, direction: Vector2,
		owner_type: int) -> GameEffect:
	## Impact d'un projectile : explosion commune du kit (ancrée au centre)
	## pour les tirs 60/61/62 ; sinon impact habituel du pack VFX.
	if TURRET_KIT.is_kit_type(owner_type):
		var kit_explosion := _create_kit("explosion", at, direction.angle(),
			0.30, 0.35)
		if kit_explosion != null:
			return kit_explosion
	return create_hit(at, damage, direction)


func update() -> void:
	life += 1.0 / 60.0
	if timeline_kind == "shield_f":
		_update_shield_f()
	elif not vfx.is_empty():
		# L'image du pack contient déjà son propre fondu : on ne la teinte pas
		# et on ne la déplace pas.
		frame += frame_speed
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
