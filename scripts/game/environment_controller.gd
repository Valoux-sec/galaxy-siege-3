class_name EnvironmentController
extends RefCounted

const CREW := preload("res://scripts/game/crew_generation.gd")
## Environnement du niveau : ressources, ramassage et décor mobile.
##
## La génération reprend Galaxy.generateResources / generatePermanentResources :
##   6 ressources au niveau 0, 16 avant le niveau 4, 90 ensuite ;
##   3 % de cristaux rares, un conteneur garanti par planète neuve et 28 %
##   de chance d'un second après le niveau 1 ;
##   `min(4, niveau / 2)` réservoirs de carburant.
## Les pilotes et ingénieurs suivent le tirage de Galaxy.generate après
## generateName, puis les ressources restantes sont reprises entre tentatives.
## Les positions sont déterministes (le RNG est seedé avec `seed + 77`) afin
## que les tests et les captures soient reproductibles. L'original utilise
## `Math.random()` pour quelques placements ; cette différence est documentée.

const TAKER_SPEED := 1.9
const PICKUP_DISTANCE := 13.0
const SCAN_INTERVAL := 15
# Taker2 (niveaux 2-3) : rotation progressive et vitesse accumulée.
const TAKER2_TURN := 0.08
const TAKER2_ACCEL := 0.13
const TAKER2_DRAG := 0.95
# Taker.update : fermeture à moins de 13 px sur chaque axe, retour au
# module à moins de 8 px sur chaque axe. L'original teste des écarts
# absolus, pas une distance euclidienne.
const TAKER_GRAB_DISTANCE := 13.0
const TAKER_RETURN_DISTANCE := 8.0
# Taker : la ressource tenue est placée dans la pince. `grabber_hold_offset`
# garde x = 15 pour l'art d'origine et ramène la pince fournie du niveau 1 à
# ses pointes visibles (9,08 px).
# TakerMagnet : aspiration à 2,5 px par image dans le rayon du module.
const MAGNET_SPEED := 2.5
## Un objet au sol reste entièrement dans l'espace libre. Son emprise réelle
## (échelle, oscillation et marge) vient de ResourceNode : aucune ressource ne
## doit être dans les bordures rocheuses.
const RESOURCE_SPACING := 24.0

var level: Dictionary = {}
var terrain: TerrainGenerator = null
var resources: Array = []
var rng: AS3Random = AS3Random.new(0)
# module.id -> tableau de pinces (niveau 3 : deux pinces, Module.as).
var takers: Dictionary = {}
## Ressource que chaque TakerMagnet (niveau 4+) est en train d'attirer : c'est
## ce qui permet de dessiner la tige et l'aimant orienté vers elle, au lieu de
## laisser l'aimant figé sur le module comme les autres couches.
var magnet_targets: Dictionary = {}
var crystals_collected := 0
var _magnet_collected: Array = []
var resources_stored := 0
var fuel_collected := 0
var pickup_events: Array = []
## Propriétaire des stocks du hangar et des ressources sauvegardées.
var source_state: ShipState = null


func setup(level_ref: Dictionary, terrain_ref: TerrainGenerator, profile: ShipState = null) -> void:
	level = level_ref
	terrain = terrain_ref
	source_state = profile
	resources.clear()
	takers.clear()
	magnet_targets.clear()
	crystals_collected = 0
	resources_stored = 0
	fuel_collected = 0
	pickup_events.clear()
	var seed_value := int(level.get("seed", 0))
	var level_x := int(level.get("x", 0))
	var level_y := int(level.get("y", 0))
	rng.set_seed(seed_value + 77)
	var saved: Variant = null
	# La Faille ne partage jamais l'instantané d'une planète : son niveau est
	# régénéré à chaque run et ses ressources ne doivent pas être persistées.
	if profile != null and not bool(level.get("farm", false)):
		saved = profile.saved_level_resources(level_x, level_y)
	if saved is Array:
		# L'instantané est complet, carburant compris : le régénérer
		# ajouterait des ressources à chaque reprise.
		var migrated := false
		for entry in saved:
			var kind := str(entry["kind"])
			var at := Vector2(float(entry["x"]), float(entry["y"]))
			# Les anciennes sauvegardes peuvent contenir un butin tombé dans une
			# bordure : on le replace dans l'espace libre au lieu de le laisser là.
			if not _resource_fits(at, kind):
				var safe := _safe_position_near(at, kind, true)
				if safe.x >= 0.0:
					at = safe
					migrated = true
			var node := ResourceNode.new()
			node.setup(kind, at)
			resources.append(node)
		if migrated:
			persist_level_resources()
	else:
		# La Faille ne doit jamais offrir de butin ambiant : seuls les aliens
		# tués et les ressources qu'ils lâchent alimentent le run. Sinon, entrer
		# puis extraire immédiatement serait une boucle de farm gratuite.
		if not bool(level.get("farm", false)):
			_generate_resources(int(level.get("number", 0)), profile)
			_generate_fuel(int(level.get("number", 0)))
			# Ajoutée après les tirages d'origine (conteneur, cristaux, équipage,
			# carburant) : la séquence seedée de Galaxy.generateResources reste
			# intacte et la caisse n'utilise que les valeurs suivantes du RNG.
			_ensure_guaranteed_containers(profile, level_x, level_y)


func _generate_resources(level_number: int, profile: ShipState) -> void:
	var base_count := 6
	if level_number >= 4:
		base_count = 90
	elif level_number >= 1:
		base_count = 16
	if level_number > 1 and rng.rnd() < float(level.get("containerChance", 0.28)):
		_add_resource("res_cont")
	for _index in range(base_count):
		_add_resource(_random_crystal_kind())
	if level_number > 3:
		for kind in ["res_G", "res_R", "res_B"]:
			if rng.g() % 2 > 0:
				_add_resource(kind)
	if level_number > 1 and profile != null:
		# Même tirage que la fiche de planète : Galaxy.generateName réinitialise
		# Random avec seed + 444, puis deux tirages convertis en int.
		var crew := CREW.counts(profile, level_number, int(level.get("seed", 0)))
		for _index in range(int(crew["engineers"])):
			_add_resource("res_enginer")
		for _index in range(int(crew["pilots"])):
			_add_resource("res_aust")


func _generate_fuel(level_number: int) -> void:
	var fuel_count := mini(4, int(level_number / 2.0))
	for _index in range(fuel_count):
		_add_resource("res_f")


func _ensure_guaranteed_containers(profile: ShipState, level_x: int,
		level_y: int) -> void:
	## Une planète terminée a déjà livré ses caisses au butin : elle n'en
	## reçoit plus de garantie. Hors victoire, l'instantané des ressources
	## suffit à savoir si celle de la visite précédente a été prise.
	if profile != null and profile.is_level_completed(level_x, level_y):
		return
	for _index in range(maxi(0, int(level.get("guaranteedContainers", 1)))):
		_add_resource("res_cont", true)


func _random_crystal_kind() -> String:
	if rng.rnd() > 0.03:
		return "res_C"
	match rng.g() % 3:
		0:
			return "res_R"
		1:
			return "res_G"
	return "res_B"


func _find_any_ground_position(kind: String = "res_cont") -> Vector2:
	## Dernier recours réservé aux caisses garanties : on part du centre de la
	## carte et _safe_position_near choisit l'espace libre le plus proche dont
	## toute l'emprise reste hors des bordures.
	if terrain == null:
		return Vector2(-1, -1)
	var center := terrain.cell_center(int(terrain.width / 2), int(terrain.height / 2))
	return _safe_position_near(center, kind, true)


func _position_is_free(at: Vector2) -> bool:
	## Le placement normal évite déjà le terrain ; ce contrôle protège le
	## repli d'une caisse garantie et les butins lâchés du chevauchement.
	for node in resources:
		if (node as ResourceNode).position.distance_to(at) < RESOURCE_SPACING:
			return false
	return true


func _inside_world(at: Vector2) -> bool:
	if terrain == null:
		return true
	var size := terrain.world_size()
	return at.x >= 0.0 and at.y >= 0.0 and at.x < size.x and at.y < size.y


func _resource_fits(at: Vector2, kind: String = "res_C") -> bool:
	## Emprise réelle d'un objet au sol (échelle, oscillation et marge) : tous
	## les points de contrôle doivent être dans la carte et hors du sol.
	if terrain == null:
		return true
	if not _inside_world(at):
		return false
	var size := terrain.world_size()
	var half := ResourceNode.clearance_half(kind)
	if at.x < half.x or at.y < half.y \
			or at.x > size.x - half.x or at.y > size.y - half.y:
		return false
	for gx in range(-1, 2):
		for gy in range(-1, 2):
			var sample := at + Vector2(half.x * float(gx), half.y * float(gy))
			if terrain.is_ground_world(sample):
				return false
	return true


func _settle_resource(node: ResourceNode) -> void:
	## Ramène un objet devenu hors de l'espace libre (annulation de tractage,
	## arrivée par un autre chemin) vers la position sûre la plus proche.
	if node == null or _resource_fits(node.position, node.kind):
		return
	var safe := _safe_position_near(node.position, node.kind, true)
	if safe.x >= 0.0:
		node.position = safe


func _step_resource(node: ResourceNode, step: Vector2) -> bool:
	## Avance un objet d'un pas sans jamais traverser le terrain solide.
	## Glisse sur un axe si le pas complet est bloqué.
	if node == null:
		return false
	if terrain == null or _resource_fits(node.position + step, node.kind):
		node.position += step
		return true
	var slide_x := node.position + Vector2(step.x, 0.0)
	if absf(step.x) > 0.001 and _resource_fits(slide_x, node.kind):
		node.position = slide_x
		return true
	var slide_y := node.position + Vector2(0.0, step.y)
	if absf(step.y) > 0.001 and _resource_fits(slide_y, node.kind):
		node.position = slide_y
		return true
	return false


func _place_resource_safely(node: ResourceNode, desired: Vector2) -> void:
	## Amène un objet tenu ou tracté vers sa position voulue par petits pas
	## (jamais de saut à travers une paroi) ; il reste dans l'espace libre.
	if node == null:
		return
	var delta := desired - node.position
	var max_axis := maxf(absf(delta.x), absf(delta.y))
	if max_axis <= 0.001:
		return
	var steps := maxi(1, int(ceil(max_axis / 8.0)))
	var step := delta / float(steps)
	for _index in range(steps):
		if not _step_resource(node, step):
			break


func _safe_position_near(preferred: Vector2, kind: String = "res_C",
		avoid_overlap: bool = true) -> Vector2:
	## Position sûre la plus proche : la position voulue si elle est dans
	## l'espace libre, sinon le centre d'une case libre qui garde toute
	## l'emprise de l'objet hors des bordures (et des autres objets au besoin).
	if _resource_fits(preferred, kind) \
			and (not avoid_overlap or _position_is_free(preferred)):
		return preferred
	if terrain == null:
		return preferred
	var base_cell := Vector2i(int(preferred.x / 50.0), int(preferred.y / 50.0))
	var radius := 6
	for pass_index in range(2 if avoid_overlap else 1):
		var best := Vector2(-1, -1)
		var best_distance := INF
		for cell_y in range(base_cell.y - radius, base_cell.y + radius + 1):
			for cell_x in range(base_cell.x - radius, base_cell.x + radius + 1):
				if not terrain.is_ground_cell(cell_x, cell_y):
					continue
				var center := terrain.cell_center(cell_x, cell_y)
				if not _resource_fits(center, kind):
					continue
				if pass_index == 0 and avoid_overlap \
						and not _position_is_free(center):
					continue
				var distance := center.distance_squared_to(preferred)
				if distance < best_distance:
					best_distance = distance
					best = center
		if best.x >= 0.0:
			return best
	# Balayage complet si aucune case proche ne convient.
	var any_safe := Vector2(-1, -1)
	var any_safe_distance := INF
	for cell_y in range(terrain.height):
		for cell_x in range(terrain.width):
			if terrain.is_ground_cell(cell_x, cell_y):
				continue
			var center := terrain.cell_center(cell_x, cell_y)
			if not _resource_fits(center, kind):
				continue
			var distance := center.distance_squared_to(preferred)
			if distance < any_safe_distance:
				any_safe_distance = distance
				any_safe = center
	return any_safe


func _add_resource(kind: String, force_place: bool = false) -> void:
	var at := _find_open_position(kind)
	if at.x < 0.0 and force_place:
		at = _find_any_ground_position(kind)
	if at.x < 0.0:
		return
	var node := ResourceNode.new()
	node.setup(kind, at)
	resources.append(node)


func _find_open_position(kind: String = "res_C") -> Vector2:
	var width := int(level.get("width", 18))
	var height := int(level.get("height", 42))
	var y := (rng.rnd() * float(height - 20) + 12.0) * 50.0
	var direction := 50.0 if (rng.g() & 1) == 0 else -50.0
	if rng.g() % 2 == 0:
		direction *= 2.0
	var x := width * 25.0
	var guard := 0
	while guard < 400:
		if x < 50.0 or x > float(width * 50 - 50):
			break
		if terrain == null or not terrain.is_ground_world(Vector2(x, y)):
			break
		x += direction
		guard += 1
	x -= direction
	if terrain != null and terrain.is_ground_world(Vector2(x, y)):
		# Repli déterministe : chercher une case libre autour de la position.
		for attempt in range(80):
			var cell_x := (int(x / 50.0) + attempt * 7) % width
			var cell_y := (int(y / 50.0) + attempt * 11) % height
			if not terrain.is_ground_cell(cell_x, cell_y):
				var center := terrain.cell_center(cell_x, cell_y)
				if _resource_fits(center, kind):
					return center
		return _safe_position_near(Vector2(x, y), kind, false)
	var result := Vector2(
		clampf(x + rng.rnd() * 50.0 - 25.0, 25.0, float(width * 50 - 25)),
		clampf(y + rng.rnd() * 50.0 - 25.0, 25.0, float(height * 50 - 25)))
	if not _resource_fits(result, kind):
		var safe := _safe_position_near(result, kind, false)
		if safe.x >= 0.0:
			return safe
	return result


func update(ship: ShipController, state: GameState) -> void:
	pickup_events.clear()
	for value in ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.is_grabber():
			continue
		if HangarAssets.grabber_extends(module.level):
			_update_takers(module, ship, state)
		else:
			_update_magnet(module, ship, state)
	for value in resources:
		var node := value as ResourceNode
		if node == null:
			continue
		node.bob_phase += 0.08
		if node.state == "moving":
			if not _resource_fits(node.position, node.kind):
				_settle_resource(node)
				node.velocity = Vector2.ZERO
				node.state = "idle"
				continue
			var step := node.velocity
			if _resource_fits(node.position + step, node.kind):
				node.position += step
				node.velocity *= 0.96
			else:
				# Glissement le long de la bordure, ou arrêt net : un objet
				# lancé ne peut jamais entrer dans le terrain solide.
				var slide_x := node.position + Vector2(step.x, 0.0)
				var slide_y := node.position + Vector2(0.0, step.y)
				if absf(step.x) > 0.001 and _resource_fits(slide_x, node.kind):
					node.position = slide_x
					node.velocity.y = 0.0
					node.velocity.x *= 0.96
				elif absf(step.y) > 0.001 and _resource_fits(slide_y, node.kind):
					node.position = slide_y
					node.velocity.x = 0.0
					node.velocity.y *= 0.96
				else:
					node.velocity = Vector2.ZERO
			if node.velocity.length_squared() < 0.0001:
				node.velocity = Vector2.ZERO
				node.state = "idle"
		elif node.state == "tractor":
			var module := ship.module_by_id(node.module_id)
			if module == null or not module.alive or module.current_loading >= module.capacity:
				node.state = "idle"
				node.module_id = ""
				_settle_resource(node)
				continue
			if _taker_carries(module, node):
				# Taker.as : la ressource est tenue par la pince, c'est elle qui
				# la ramène jusqu'au module.
				continue
			# Ressource forcée en tractage sans pince (import, sauvegarde) :
			# elle rejoint le module comme auparavant.
			var direction := node.position.direction_to(module.position)
			_step_resource(node, direction * TAKER_SPEED)
			if node.position.distance_to(module.position) < PICKUP_DISTANCE:
				_collect(node, module, ship, state)


func taker_entries(module_id: String) -> Array:
	return takers.get(module_id, [])


func magnet_target(module_id: String) -> ResourceNode:
	## Ressource en cours d'attraction pour ce TakerMagnet, ou null.
	return magnet_targets.get(module_id, null) as ResourceNode


func taker_out(module: GameShipModule, index: int) -> bool:
	## La pince d'indice `index` a quitté le module (sortie ou retour).
	if module == null:
		return false
	var entries := taker_entries(module.id)
	if index < 0 or index >= entries.size():
		return false
	return str((entries[index] as Dictionary).get("phase", "idle")) != "idle"


func _ensure_takers(module: GameShipModule, ship: ShipController) -> Array:
	var entries: Array = takers.get(module.id, [])
	var offsets := HangarAssets.grabber_claw_offsets(module.level)
	if entries.size() == offsets.size():
		return entries
	entries.clear()
	var art_rotation := ship.rotation + HangarAssets.MODULE_ART_ROTATION
	for offset in offsets:
		# `local` est la position de la pince dans le repère du module
		# (comme l'enfant Taker de Module.as). Elle suit donc le vaisseau
		# automatiquement ; `pos` n'est qu'un cache monde pour le rendu.
		var local: Vector2 = offset
		entries.append({
			"offset": local,
			"local": local,
			"pos": module.position + local.rotated(art_rotation),
			"phase": "idle",
			"node": null,
			"heading": 0.0,
			"speed": Vector2.ZERO,
			"delay": 0,
			"hold": 0,
		})
	takers[module.id] = entries
	return entries


func _taker_carries(module: GameShipModule, node: ResourceNode) -> bool:
	for value in taker_entries(module.id):
		if (value as Dictionary).get("node") == node:
			return true
	return false


func _update_takers(module: GameShipModule, ship: ShipController, state: GameState) -> void:
	## Taker.update : la pince sort jusqu'à la ressource, se referme dessus,
	## puis la ramène au module avant de chercher une autre cible. Comme dans
	## l'original, la pince est un enfant du module : sa position est stockée
	## dans le repère du module, donc elle suit translation et rotation du
	## vaisseau sans dérive du fil.
	var entries := _ensure_takers(module, ship)
	var art_rotation := ship.rotation + HangarAssets.MODULE_ART_ROTATION
	# Taker2.goOnProcess/goBackProcess retirent la vitesse du vaisseau : la
	# pince traîne derrière le module. On l'exprime dans le repère du module.
	var ship_step := ship.velocity.rotated(-art_rotation)
	for value in entries:
		var taker := value as Dictionary
		var base_local := taker["offset"] as Vector2
		var local := taker["local"] as Vector2
		var node := taker.get("node") as ResourceNode
		if node != null and not resources.has(node):
			taker["node"] = null
			taker["phase"] = "idle"
			node = null
		var phase := str(taker.get("phase", "idle"))
		if phase != "idle" and node == null:
			taker["phase"] = "idle"
			phase = "idle"
		if phase == "idle":
			# Au repos, Taker.update replace la pince sur `module + base`.
			local = base_local
			taker["speed"] = Vector2.ZERO
			var delay := int(taker.get("delay", 0))
			if delay > 0:
				taker["delay"] = delay - 1
			elif module.current_loading < module.capacity:
				var base := module.position + base_local.rotated(art_rotation)
				var target := _nearest_resource(base, module.weapon_range)
				if target != null:
					target.state = "tractor"
					target.module_id = module.id
					taker["node"] = target
					taker["phase"] = "extend"
					taker["heading"] = 0.0
					taker["speed"] = Vector2.ZERO
					taker["delay"] = SCAN_INTERVAL
			taker["local"] = local
			taker["pos"] = module.position + local.rotated(art_rotation)
			continue
		if phase == "extend":
			var target_world := node.position
			var target_local := (target_world - module.position).rotated(-art_rotation)
			# La pince avance ouverte ; Taker2 (niveaux 2-3) glisse avec son
			# inertie d'origine. `heading` est l'angle local de `r`, utilisé
			# pour orienter la pince vers là où elle va.
			if module.level <= 1:
				var delta := target_local - local
				var distance := delta.length()
				if distance > 0.01:
					taker["heading"] = delta.angle()
					distance = minf(distance, TAKER_SPEED)
					local += delta.normalized() * distance
			else:
				local = _taker2_step(taker, local, target_local, ship_step)
			var world := module.position + local.rotated(art_rotation)
			taker["local"] = local
			taker["pos"] = world
			if absf(world.x - target_world.x) < TAKER_GRAB_DISTANCE \
					and absf(world.y - target_world.y) < TAKER_GRAB_DISTANCE:
				taker["phase"] = "retract"
				taker["hold"] = 15
				taker["speed"] = Vector2.ZERO
			continue
		# Taker.update : dans la branche `taked`, currentDelay (15) s'écoule
		# avant le retour ; la pince garde la ressource sans bouger.
		var hold := int(taker.get("hold", 0))
		if hold > 0:
			# La ressource reste dans la pince pendant la pause : elle suit
			# la translation du vaisseau comme la pince.
			taker["hold"] = hold - 1
			var held_world := module.position + local.rotated(art_rotation)
			taker["local"] = local
			taker["pos"] = held_world
			if node != null:
				var held_heading := float(taker.get("heading", 0.0)) + art_rotation
				var held_offset := HangarAssets.grabber_hold_offset(module.level)
				_place_resource_safely(node, held_world + Vector2(cos(held_heading),
					sin(held_heading)) * held_offset)
			continue
		if module.level <= 1:
			var back := -local
			var distance := back.length()
			if distance <= TAKER_SPEED:
				local = Vector2.ZERO
			else:
				local += back / distance * TAKER_SPEED
			taker["heading"] = local.angle() if local.length() > 0.01 else 0.0
		else:
			local = _taker2_step(taker, local, Vector2.ZERO, ship_step)
		var world := module.position + local.rotated(art_rotation)
		taker["local"] = local
		taker["pos"] = world
		if absf(world.x - module.position.x) < TAKER_RETURN_DISTANCE \
				and absf(world.y - module.position.y) < TAKER_RETURN_DISTANCE:
			if node != null and module.current_loading < module.capacity:
				_collect(node, module, ship, state)
			elif node != null:
				node.state = "idle"
				node.module_id = ""
				_settle_resource(node)
			taker["node"] = null
			taker["phase"] = "idle"
			taker["local"] = base_local
			taker["pos"] = module.position + base_local.rotated(art_rotation)
			taker["heading"] = 0.0
			taker["speed"] = Vector2.ZERO
			taker["delay"] = SCAN_INTERVAL
			continue
		if node != null:
			# Taker place la ressource dans la pince : elle suit l'orientation
			# de la pince (r), pas le fil.
			var heading := float(taker.get("heading", 0.0)) + art_rotation
			var hold_offset := HangarAssets.grabber_hold_offset(module.level)
			_place_resource_safely(node, world + Vector2(cos(heading), sin(heading)) * hold_offset)


func _taker2_step(taker: Dictionary, local: Vector2, destination: Vector2,
		ship_step: Vector2) -> Vector2:
	## Taker2.goOnProcess/goBackProcess : la pince subit d'abord le
	## déplacement du vaisseau, puis braque et accélère avec inertie.
	local -= ship_step
	var heading := float(taker.get("heading", 0.0))
	var speed := taker.get("speed", Vector2.ZERO) as Vector2
	heading = _step_angle(heading, (destination - local).angle(), TAKER2_TURN)
	speed += Vector2(cos(heading), sin(heading)) * TAKER2_ACCEL
	speed *= TAKER2_DRAG
	taker["heading"] = heading
	taker["speed"] = speed
	return local + speed


static func _step_angle(current: float, target: float, step: float) -> float:
	return current + clampf(wrapf(target - current, -PI, PI), -step, step)


func _update_magnet(module: GameShipModule, ship: ShipController, state: GameState) -> void:
	## TakerMagnet : l'aimant reste attaché au module et attire les ressources
	## de son rayon ; elles sont collectées à moins de 13 px. La ressource la
	## plus proche est mémorisée pour que la vue oriente l'aimant vers elle.
	var collected: Array = _magnet_collected
	collected.clear()
	if module.current_loading >= module.capacity:
		magnet_targets.erase(module.id)
		return
	var nearest: ResourceNode = null
	var best_distance := module.weapon_range
	for value in resources:
		var node := value as ResourceNode
		if node == null or node.state != "idle":
			continue
		var delta := module.position - node.position
		var distance := delta.length()
		if distance > module.weapon_range or distance < 0.001:
			continue
		if distance < best_distance:
			best_distance = distance
			nearest = node
		if distance < TAKER_GRAB_DISTANCE:
			collected.append(node)
		else:
			_step_resource(node, delta / distance * MAGNET_SPEED)
	magnet_targets[module.id] = nearest
	for node_value in collected:
		if module.current_loading >= module.capacity:
			break
		_collect(node_value as ResourceNode, module, ship, state)
	collected.clear()


func _nearest_resource(from: Vector2, radius: float) -> ResourceNode:
	var best: ResourceNode = null
	var best_distance := radius * radius
	for value in resources:
		var node := value as ResourceNode
		if node == null or node.state != "idle":
			continue
		var distance := from.distance_squared_to(node.position)
		if distance <= best_distance:
			best_distance = distance
			best = node
	return best


func _collect(node: ResourceNode, module: GameShipModule, ship: ShipController,
		state: GameState) -> void:
	if node.kind == "res_f":
		ship.add_to_fuel(2.0)
		fuel_collected += 1
		state.register_collected("res_f")
		pickup_events.append({"kind": node.kind, "module": module.id, "fuel": 2.0})
		_remove_resource(node)
		return
	module.loaded_items.append(node.kind)
	module.current_loading += 1
	resources_stored += 1
	if node.kind == "res_C":
		crystals_collected += 1
		state.crystals_collected += 1
		# Module.loadResource ne crédite `Hangar.crystals` que pour une
		# ressource sans nom ; les cristaux restent donc dans le grappin et
		# sont appliqués au retour via loaded_items (GameplayScene.winOkClick).
	state.register_collected(node.kind)
	pickup_events.append({"kind": node.kind, "module": module.id, "stored": true})
	_remove_resource(node)
	node.state = "collected"


func persist_level_resources() -> void:
	## La sauvegarde du profil peut survenir pendant une partie (pause
	## Android, retour au hangar). On fige les ressources restantes à chaque
	## retrait ou dépôt : au rechargement, elles sont restaurées à leur
	## position exacte au lieu d'être régénérées.
	if source_state == null:
		return
	if bool(level.get("farm", false)):
		## Le butin de la Faille est bancarisé par GameScreen à la fin du run,
		## avec la pénalité de destruction. L'écrire ici le ferait réapparaître
		## et contournerait la règle de risque.
		return
	source_state.store_level_resources(int(level.get("x", 0)),
		int(level.get("y", 0)), snapshot_resources())


func _remove_resource(node: ResourceNode) -> void:
	var index := resources.find(node)
	if index >= 0:
		resources.remove_at(index)
	# Une ressource collectée ne peut plus être la cible d'un aimant : sans ce
	# nettoyage, la vue dessinerait la tige vers un nœud disparu.
	for key in magnet_targets:
		if magnet_targets[key] == node:
			magnet_targets.erase(key)
	# Toute ressource retirée (caisse, cristal, carburant) doit disparaître de
	# l'instantané, sinon une sauvegarde de pause la ferait réapparaître.
	persist_level_resources()


func spawn_enemy_drop(kind: String, at: Vector2, velocity: Vector2) -> ResourceNode:
	# Alien.onDie : les ressources apparaissent avec une vitesse aléatoire.
	# Un ennemi tué près ou dans une bordure lâche son butin dans l'espace libre
	# le plus proche, sans élan vers le terrain solide.
	var safe := _safe_position_near(at, kind, true)
	if safe.x < 0.0:
		safe = at
	var node := ResourceNode.new()
	node.setup(kind, safe)
	node.state = "moving"
	node.velocity = velocity if safe.is_equal_approx(at) else Vector2.ZERO
	resources.append(node)
	# Le butin tombé avant la pause doit aussi survivre au rechargement.
	persist_level_resources()
	return node


func drop_items(kind_list: Array, at: Vector2) -> Array:
	var added: Array = []
	for kind in kind_list:
		var offset := Vector2(rng.rnd() * 30.0 - 15.0, rng.rnd() * 30.0 - 15.0)
		var velocity := Vector2(rng.rnd() * 6.0 - 3.0, rng.rnd() * 6.0 - 3.0)
		var preferred := at + offset
		var safe := _safe_position_near(preferred, str(kind), true)
		if safe.x < 0.0:
			safe = preferred
		var node := ResourceNode.new()
		node.setup(str(kind), safe)
		node.state = "moving"
		node.velocity = velocity if safe.is_equal_approx(preferred) else Vector2.ZERO
		resources.append(node)
		added.append(node)
	return added


func remaining_resources(include_fuel: bool = false) -> Array:
	## Ressources encore sur la carte, y compris les objets lâchés ou en cours
	## d'attraction. Le carburant est exclu par défaut : il est propre au
	## niveau et le vaisseau repart plein au suivant.
	var result: Array = []
	for value in resources:
		var node := value as ResourceNode
		if node == null or node.state == "collected":
			continue
		if node.kind == "res_f" and not include_fuel:
			continue
		result.append(node)
	return result


func snapshot_resources() -> Array:
	## Resource.all dans GameplayScene.saveLevel : ce qui reste sur la carte,
	## carburant compris, pas le chargement.
	var result: Array = []
	for value in remaining_resources(true):
		var node := value as ResourceNode
		result.append({"kind": node.kind, "x": node.position.x, "y": node.position.y})
	return result


func claim_remaining_items() -> Array:
	## Matériaux récupérés à la victoire : l'environnement les compte dans
	## resources_stored et renvoie leurs kinds pour le crédit au profil.
	var result: Array = []
	for value in remaining_resources():
		var node := value as ResourceNode
		result.append(node.kind)
	resources_stored += result.size()
	return result


func unstore_items(count: int) -> void:
	## Un grappin détruit relâche son chargement : ces objets ne sont plus
	## stockés et seront recomptés seulement s'ils sont récupérés ou gagnés.
	resources_stored = maxi(0, resources_stored - count)


func release_loaded_items(kind_list: Array, at: Vector2,
		state: GameState = null) -> Array:
	## Un grappin détruit relâche son chargement. Les cristaux quittent le
	## compteur de partie, le butin stocké est décrémenté et les ressources
	## redeviennent ramassables au sol.
	if kind_list.is_empty():
		return []
	var dropped_crystals := kind_list.count("res_C")
	crystals_collected -= dropped_crystals
	if state != null:
		state.crystals_collected -= dropped_crystals
	unstore_items(kind_list.size())
	var dropped := drop_items(kind_list, at)
	# Le butin relâché redevient ramassable : on rafraîchit l'instantané
	# immédiatement, sinon il disparaîtrait au prochain rechargement.
	persist_level_resources()
	return dropped


func resource_count(kind: String = "") -> int:
	if kind.is_empty():
		return resources.size()
	var count := 0
	for value in resources:
		if (value as ResourceNode).kind == kind:
			count += 1
	return count




func summary() -> Dictionary:
	var kinds: Dictionary = {}
	for value in resources:
		var node := value as ResourceNode
		kinds[node.kind] = int(kinds.get(node.kind, 0)) + 1
	return {
		"resources": resources.size(),
		"kinds": kinds,
		"crystalsCollected": crystals_collected,
		"stored": resources_stored,
		"fuelCollected": fuel_collected,
	}
