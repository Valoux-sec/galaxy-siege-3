class_name GameShipModule
extends RefCounted
## Instance runtime d'un module installé.
##
## Les valeurs sont lues depuis `ShipModule.stats`, donc depuis les paramètres
## originaux (`Player.initModilesTable` / `ParametersSet`) et non recalculées
## ici. `currentDelay`, `currentBullet`, `delay` et `bulletsCount` reprennent
## exactement les champs de Unit.as et Module.as.

const SHOOTER_TYPES := [10, 15, 30, 35, 36, 50, 60, 61, 62]
const CABIN_TYPES := [0, 1, 2, 3]
const SHIELD_TYPES := [20, 40]
## Module.updateView : les types 55/56/57 portent un bouton `mod_*` cliquable
## (41 x 41, centré sur le module) au lieu d'une arme.
const BUTTON_TYPES := [55, 56, 57]
const BUTTON_RADIUS := 21.0
## À partir du niveau 6, le Laser ne tire plus une balle : il charge son canon
## puis émet un faisceau continu. La durée du faisceau augmente d'un cran par
## niveau (18 à 42 images pour les niveaux 6 à 10 d'origine, puis prolongée
## jusqu'à 102 images au niveau 20 de l'extension) ; la charge reste identique
## pour que l'amélioration soit lisible.
const CHARGED_LASER_MIN_LEVEL := 6
const CHARGED_LASER_CHARGE_FRAMES := 36
const CHARGED_LASER_BEAM_BASE_FRAMES := 18
const CHARGED_LASER_BEAM_STEP_FRAMES := 6
const CHARGED_LASER_BEAM_MAX_STEP := 14
## Trames de la texture 82 (`Bullet_1`) choisies pour que la couleur du tir
## reprenne celle de la tourelle : 0 rouge-orangé, 1 bleu, 2 violet, 5 vert.
const SHOT_FRAME_RED := 0
const SHOT_FRAME_BLUE := 1
const SHOT_FRAME_PURPLE := 2
const SHOT_FRAME_GREEN := 5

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
## Valeurs de catalogue conservées avant synergies : `ShipController` les
## réapplique à chaque recalcul pour que la perte d'un partenaire retire
## exactement le bonus sans dérive cumulative.
var base_damage := 0
var base_weapon_range := 0.0
var base_delay := 90
var base_max_hp := 1
## Multiplicateur de délai de la synergie Feu concentré (0,9 ou 1,0).
## Conservé pour appliquer la remise APRÈS le plancher de 10 images : les
## armes rapides (délai <= 10) gagnent ainsi une cadence réelle.
var synergy_delay_scale := 1.0
var bullets_per_volley := 1
## Nouvelles armes : nombre de plombs du canon à plomb (61) et nombre de
## cibles enchaînées par la bobine Tesla (62).
var pellets := 1
var chain_count := 1
var current_bullet := 1
var current_delay := 22
## État du Laser chargé (niveaux 6 à 20). Les compteurs sont en frames ;
## `laser_charge_total` sert à la jauge et `laser_beam_frames` est l'unique
## horloge de durée du faisceau.
var laser_charge_frames := 0
var laser_charge_total := 0
var laser_beam_frames := 0
var bullet_type := 0
## Trame d'affichage du projectile : elle suit la couleur de la tourelle sans
## changer `bullet_type`, qui garde la mécanique d'origine (vitesse et
## étirement du Laser 1-5 notamment).
var bullet_frame := 0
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
	base_max_hp = max_hp
	base_damage = damage
	base_weapon_range = weapon_range
	base_delay = delay
	bullets_per_volley = maxi(1, int(module.stat("bulletsCount", 1)))
	pellets = maxi(1, int(module.stat("pellets", 1)))
	chain_count = maxi(1, int(module.stat("chain", 1)))
	current_bullet = bullets_per_volley
	current_delay = int(delay / 4.0)
	reset_laser_state()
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
	bullet_frame = shot_frame_for(type_id, level)
	if is_shooter:
		gun = GameGun.new()
		gun.setup(self)


func health_ratio() -> float:
	return clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)


func uses_charged_laser() -> bool:
	## Le changement de comportement s'applique aux niveaux 6 à 20 (faisceau
	## prolongé de 18 à 102 images par palier de 6).
	return type_id == 15 and level >= CHARGED_LASER_MIN_LEVEL


func muzzle_frame() -> int:
	## Feu de bouche 87 (deux images : 0 rouge-orangé, 1 bleu) : même famille
	## que le projectile pour que le Laser 1-5 n'ait plus d'éclair bleu.
	return bullet_frame % 2


static func shot_frame_for(module_type: int, module_level: int) -> int:
	## Couleur du tir alignée sur la tourelle : Laser 1-5 rouge (tourelles HD
	## rouges) ; Laser 6-20 bleu (HD cyan/bleues puis générées bleu-violet ;
	## feu de bouche bleu, le tir étant un faisceau cyan/bleu) ; ALIENGUN rouge
	## (accents rouges) ; Plasma vert ; arme artisanale violette ; Riffle
	## rouge-orangé.
	match module_type:
		15:
			return SHOT_FRAME_BLUE if module_level >= CHARGED_LASER_MIN_LEVEL \
				else SHOT_FRAME_RED
		36:
			return SHOT_FRAME_GREEN
		50:
			return SHOT_FRAME_PURPLE
		60:
			return SHOT_FRAME_BLUE
		61:
			return SHOT_FRAME_RED
		62:
			return SHOT_FRAME_PURPLE
		_:
			return SHOT_FRAME_RED


func is_laser_beam_active() -> bool:
	return laser_beam_frames > 0


func reset_laser_state() -> void:
	laser_charge_frames = 0
	laser_charge_total = 0
	laser_beam_frames = 0


func charged_laser_charge_frames() -> int:
	if not uses_charged_laser():
		return 0
	return CHARGED_LASER_CHARGE_FRAMES


func charged_laser_beam_frames() -> int:
	## 18 frames au niveau 6, +6 par niveau (42 au niveau 10), puis jusqu'à
	## 102 frames au niveau 20 : l'extension prolonge la progression.
	if not uses_charged_laser():
		return 0
	var step := clampi(level - CHARGED_LASER_MIN_LEVEL, 0, CHARGED_LASER_BEAM_MAX_STEP)
	return CHARGED_LASER_BEAM_BASE_FRAMES + step * CHARGED_LASER_BEAM_STEP_FRAMES


func laser_charge_ratio() -> float:
	if laser_charge_total <= 0:
		return 0.0
	return clampf(1.0 - float(laser_charge_frames) / float(laser_charge_total),
		0.0, 1.0)


func loaded_rocket_visible() -> bool:
	## Module.updateLogic : Gun.shoot cache l'enfant `rocket` au tir ; il
	## réapparaît quand currentDelay < delay / 2 pendant la recharge.
	return type_id == 30 and current_delay < delay / 2.0


func can_shoot() -> bool:
	return alive and is_shooter and gun != null and damage > 0


func is_cabin() -> bool:
	return type_id in CABIN_TYPES


func is_grabber() -> bool:
	return type_id == 25


func is_railgun() -> bool:
	return type_id == 60


func is_scatter() -> bool:
	return type_id == 61


func is_tesla() -> bool:
	return type_id == 62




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


func effective_cooldown_frames() -> int:
	## Recharge entre salves : plancher historique de 10 images, puis remise
	## Feu concentré appliquée après ce plancher (et non sur le délai brut),
	## pour que les armes rapides (délai <= 10) en profitent réellement.
	if synergy_delay_scale < 0.999:
		var base_cooldown := float(maxi(base_delay, 10))
		return maxi(1, int(floor(base_cooldown * synergy_delay_scale)))
	return maxi(delay, 10)


func apply_synergies(bonus: Dictionary) -> void:
	## Applique les multiplicateurs de placement calculés par `ShipStats`.
	## Sans bonus (cas par défaut), les valeurs de catalogue sont restaurées
	## à l'identique : aucune dérive pour les tests et les anciennes parties.
	var damage_scale := float(bonus.get("damage", 1.0))
	var delay_scale := float(bonus.get("delay", 1.0))
	var range_scale := float(bonus.get("range", 1.0))
	var hp_scale := float(bonus.get("hp", 1.0))
	synergy_delay_scale = delay_scale if delay_scale > 0.0 else 1.0
	damage = int(round(float(base_damage) * damage_scale))
	delay = maxi(1, int(floor(float(base_delay) * delay_scale)))
	weapon_range = base_weapon_range * range_scale
	var new_max_hp := maxi(1, int(ceil(float(base_max_hp) * hp_scale)))
	if alive and new_max_hp != max_hp:
		hp = clampi(hp + (new_max_hp - max_hp), 0, new_max_hp)
	max_hp = new_max_hp
	var cooldown := effective_cooldown_frames()
	if current_delay > cooldown:
		current_delay = cooldown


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
		"laserCharge": laser_charge_frames,
		"laserChargeTotal": laser_charge_total,
		"laserBeam": laser_beam_frames,
		"gunAngle": gun.angle if gun != null else 0.0,
		"target": gun.target.id if gun != null and gun.target != null else "",
	}
