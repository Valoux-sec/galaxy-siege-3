class_name ProjectileSystem
extends RefCounted
## Création, déplacement et destruction des projectiles.
##
## Le pool est représenté par un tableau compact : les projectiles terminés
## sont retirés en fin de frame. Un plafond dur (512) protège la mémoire même
## si une configuration extrême tirait davantage de projectiles simultanés.

const MAX_PROJECTILES := 512

var projectiles: Array = []
var effects: Array = []
var hits: Array = []
var shots := 0
var enemy_shots := 0
var created_total := 0
var removed_total := 0
var world_size := Vector2(900, 2100)
var spawns_by_type: Dictionary = {}
## Télémétrie : nombre de projectiles joueurs créés et numéro de tir.
var player_shots_total := 0
var player_shot_serial := 0


func _next_player_shot_id() -> int:
	player_shot_serial += 1
	player_shots_total += 1
	return player_shot_serial


func setup(size_value: Vector2) -> void:
	world_size = size_value
	projectiles.clear()
	effects.clear()
	hits.clear()
	shots = 0
	enemy_shots = 0
	created_total = 0
	removed_total = 0
	spawns_by_type.clear()
	player_shots_total = 0
	player_shot_serial = 0


func spawn_weapon_projectile(module: GameShipModule, origin: Vector2, angle: float,
		target: CombatTarget, targets: Array = []) -> GameProjectile:
	if module == null or not module.can_shoot():
		return null
	if projectiles.size() >= MAX_PROJECTILES:
		return null
	if module.type_id == 60:
		return spawn_rail_projectile(module, origin, angle, target)
	if module.type_id == 61:
		var volley := spawn_scatter_volley(module, origin, angle, target)
		return volley[0] if not volley.is_empty() else null
	if module.type_id == 62:
		return spawn_tesla_arc(module, origin, angle, target, targets)
	var projectile: GameProjectile
	if module.type_id == 30:
		projectile = GameProjectile.new()
		projectile.setup_rocket(origin, angle, module.damage, module.level, target,
			module, world_size)
	else:
		projectile = GameProjectile.new()
		# Le Laser HD aligne la queue de son trait sur la bouche du PNG. Le
		# Riffle tire des balles (type 0) : son origine est déjà la bouche
		# mesurée via `gun.shoot_point`, et le drapeau ne s'y applique pas.
		var align_tail := module.bullet_type == 1 \
			and module.source != null \
			and HangarAssets.uses_hd_turret_art(module.source)
		projectile.setup_bullet(origin, angle, module.damage, module.bullet_type,
			target, module, world_size, align_tail, module.bullet_frame)
	projectile.shot_id = _next_player_shot_id()
	projectiles.append(projectile)
	shots += 1
	created_total += 1
	var type_key := str(module.type_id)
	spawns_by_type[type_key] = int(spawns_by_type.get(type_key, 0)) + 1
	return projectile


func spawn_rail_projectile(module: GameShipModule, origin: Vector2,
		angle: float, target: CombatTarget) -> GameProjectile:
	## Railgun : un seul projectile perforant par tir.
	if module == null or not module.can_shoot() or projectiles.size() >= MAX_PROJECTILES:
		return null
	var projectile := GameProjectile.new()
	projectile.setup_rail(origin, angle, module.damage, module.weapon_range, target,
		module, world_size, module.bullet_frame)
	projectile.shot_id = _next_player_shot_id()
	projectiles.append(projectile)
	_count_shot(module)
	return projectile


func spawn_scatter_volley(module: GameShipModule, origin: Vector2,
		angle: float, target: CombatTarget) -> Array:
	## Canon à plomb : une salve en éventail de `pellets` balles courtes.
	var result: Array = []
	if module == null or not module.can_shoot():
		return result
	var count := maxi(1, module.pellets)
	var spread := 0.18
	for index in range(count):
		if projectiles.size() >= MAX_PROJECTILES:
			break
		var offset := (float(index) - float(count - 1) * 0.5) * spread
		var projectile := GameProjectile.new()
		projectile.setup_bullet(origin, angle + offset, module.damage, 0, target,
			module, world_size, false, module.bullet_frame)
		projectile.homing = false
		projectile.max_distance = maxf(1.0, module.weapon_range)
		projectile.scale *= 0.8
		projectile.shot_id = _next_player_shot_id()
		projectiles.append(projectile)
		result.append(projectile)
	if not result.is_empty():
		_count_shot(module, result.size())
	return result


func spawn_tesla_arc(module: GameShipModule, origin: Vector2, angle: float,
		target: CombatTarget, targets: Array = []) -> GameProjectile:
	## Bobine Tesla : éclair instantané qui enchaîne jusqu'à `chain_count`
	## cibles proches. Les dégâts sont appliqués dès la création.
	if module == null or not module.can_shoot() or projectiles.size() >= MAX_PROJECTILES:
		return null
	var chain_targets: Array = targets
	if chain_targets.is_empty() and target != null:
		chain_targets = [target]
	var projectile := GameProjectile.new()
	projectile.setup_tesla(origin, angle, module.damage, module.chain_count,
		GameProjectile.TESLA_CHAIN_RANGE, module.weapon_range, target,
		chain_targets, module, world_size, module.bullet_frame)
	if projectile.arc_points.size() <= 1:
		return null
	projectile.shot_id = _next_player_shot_id()
	# L'éclair a déjà appliqué ses dégâts et rempli ses événements :
	# tous portent le numéro unique du tir (un seul tir touché compté).
	for hit in projectile.arc_hit_events:
		if hit is Dictionary:
			var hit_entry := hit as Dictionary
			hit_entry["shotId"] = projectile.shot_id
			if GameEffect.is_kit_owner(projectile.owner_type):
				var at := projectile.position
				var record: Variant = hit_entry.get("position", [])
				if typeof(record) == TYPE_ARRAY and (record as Array).size() >= 2:
					at = Vector2(float((record as Array)[0]), float((record as Array)[1]))
				effects.append(GameEffect.create_weapon_hit(at,
					int(hit_entry.get("damage", 1)),
					projectile.position.direction_to(at), projectile.owner_type))
	projectiles.append(projectile)
	_count_shot(module)
	return projectile


func _count_shot(module: GameShipModule, created: int = 1) -> void:
	shots += 1
	created_total += created
	var type_key := str(module.type_id)
	spawns_by_type[type_key] = int(spawns_by_type.get(type_key, 0)) + 1


func spawn_laser_beam(module: GameShipModule, origin: Vector2,
		angle: float) -> GameProjectile:
	## Faisceau du Laser chargé : un seul objet par tir, contrairement aux
	## projectiles standards, mais il reste dans le pool et compte comme un
	## tir pour les statistiques et le rendu.
	if module == null or not module.can_shoot() or projectiles.size() >= MAX_PROJECTILES:
		return null
	var projectile := GameProjectile.new()
	projectile.setup_laser_beam(origin, angle, module)
	projectile.shot_id = _next_player_shot_id()
	projectiles.append(projectile)
	shots += 1
	created_total += 1
	var type_key := str(module.type_id)
	spawns_by_type[type_key] = int(spawns_by_type.get(type_key, 0)) + 1
	return projectile


func spawn_enemy_projectile(origin: Vector2, angle: float, damage_value: int,
		bullet_type_value: int, target: CombatTarget) -> GameProjectile:
	if projectiles.size() >= MAX_PROJECTILES:
		return null
	var projectile := GameProjectile.new()
	projectile.setup_enemy(origin, angle, damage_value, bullet_type_value, target)
	projectiles.append(projectile)
	enemy_shots += 1
	created_total += 1
	spawns_by_type["enemy"] = int(spawns_by_type.get("enemy", 0)) + 1
	return projectile


func spawn_test_bullet(origin: Vector2, angle: float, damage_value: int,
		bullet_type: int, target: CombatTarget) -> GameProjectile:
	# Outil de test/rendu : même chemin de données qu'un tir normal.
	if projectiles.size() >= MAX_PROJECTILES:
		return null
	var owner := GameShipModule.new()
	owner.type_id = 10
	owner.id = "test"
	var projectile := GameProjectile.new()
	projectile.setup_bullet(origin, angle, damage_value, bullet_type, target, owner, world_size)
	projectiles.append(projectile)
	created_total += 1
	return projectile


func update(targets: Array, shields: Array) -> void:
	## `shields` : champs de force des modules 20/40 (ShipModuleTarget). Un tir
	## ennemi qui entre dans le rond est bloqué sur le cercle puis renvoyé.
	hits.clear()
	# Compaction en place : aucun tableau temporaire par frame.
	var projectile_write := 0
	var projectile_index := 0
	while projectile_index < projectiles.size():
		var projectile := projectiles[projectile_index] as GameProjectile
		projectile_index += 1
		if projectile == null or projectile.finished:
			removed_total += 1
			continue
		projectile.update_logic(world_size, targets, effects, shields)
		# Les impacts du faisceau sont produits à chaque tick, pas seulement
		# à sa disparition : on les remonte au contrôleur pour les statistiques.
		if projectile.kind == "laser_beam" and not projectile.beam_hit_events.is_empty():
			for hit in projectile.beam_hit_events:
				hits.append(hit)
			projectile.beam_hit_events.clear()
		if projectile.kind == "rail" and not projectile.rail_hit_events.is_empty():
			for hit in projectile.rail_hit_events:
				hits.append(hit)
			projectile.rail_hit_events.clear()
		if projectile.kind == "arc" and not projectile.arc_hit_events.is_empty():
			for hit in projectile.arc_hit_events:
				hits.append(hit)
			projectile.arc_hit_events.clear()
		if projectile.finished:
			removed_total += 1
			# Faisceau, rail et éclair renseignent déjà leurs vrais impacts.
			# Un projectile qui sort du monde ou dépasse sa portée sans avoir
			# touché (plombs manqués, cible disparue) n'émet aucun hit : seuls
			# les impacts réellement appliqués par CollisionSystem comptent.
			if projectile.kind not in ["laser_beam", "rail", "arc"] \
					and projectile.last_hit_damage > 0 \
					and not projectile.last_hit_target.is_empty():
				hits.append({
					"target": projectile.last_hit_target,
					"damage": projectile.last_hit_damage,
					"kind": projectile.kind,
					"ownerType": projectile.owner_type,
					"shotId": projectile.shot_id,
					"position": [projectile.position.x, projectile.position.y],
				})
		else:
			projectiles[projectile_write] = projectile
			projectile_write += 1
	projectiles.resize(projectile_write)
	var effect_write := 0
	var effect_index := 0
	while effect_index < effects.size():
		var effect := effects[effect_index] as GameEffect
		effect_index += 1
		if effect == null:
			continue
		effect.update()
		if not effect.finished:
			effects[effect_write] = effect
			effect_write += 1
	effects.resize(effect_write)


func clear() -> void:
	removed_total += projectiles.size()
	projectiles.clear()
	effects.clear()
	hits.clear()


func count_by_kind(kind_value: String) -> int:
	var count := 0
	for projectile in projectiles:
		if (projectile as GameProjectile).kind == kind_value:
			count += 1
	return count




func summary() -> Dictionary:
	return {
		"active": projectiles.size(),
		"created": created_total,
		"removed": removed_total,
		"shots": shots,
		"enemyShots": enemy_shots,
		"effects": effects.size(),
		"byType": spawns_by_type.duplicate(true),
		"cap": MAX_PROJECTILES,
	}
