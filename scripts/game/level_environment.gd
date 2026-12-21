class_name LevelEnvironment
extends RefCounted
## Environnements de niveau de campagne : astéroïdes, turbulence et gravité.
##
## L'attribution est déterministe à partir du numéro de niveau : les trois
## premiers niveaux (0 à 2) restent neutres pour l'apprentissage, puis les
## trois environnements tournent en cycle strict astéroïdes → turbulence →
## gravité, donc trois niveaux consécutifs ne partagent jamais le même
## environnement. La Faille et les tests de boss isolés gardent
## l'environnement neutre.
##
## Les effets restent lisibles sur smartphone :
## - astéroïdes : une vague est annoncée 1,5 s avant son entrée, plafonnée à
##   8 rochers, destructible par les tirs du joueur, dégâts modestes ;
## - turbulence : repos, annonce de 1,5 s puis rafale de 3 s qui pousse le
##   vaisseau dans une direction fixe visible ;
## - gravité : deux puits visibles dans le couloir central attirent le
##   vaisseau tant qu'il reste dans leur rayon.
## Aucune texture n'est ajoutée et le terrain n'est jamais modifié.

enum Kind { NONE, ASTEROIDS, TURBULENCE, GRAVITY }

const TUTORIAL_LEVELS := 3
const INTENSITY_MIN := 0.75
const INTENSITY_MAX := 1.25
const INTRO_FRAMES := 240
## Marge de tolérance autour d'un module pour l'impact d'un astéroïde.
const MODULE_HIT_RADIUS := 16.0

# Astéroïdes
const ASTEROID_FIRST_DELAY := 360
const ASTEROID_PERIOD := 480
const ASTEROID_TELEGRAPH := 90
const ASTEROID_SPEED := 2.2
const ASTEROID_RADIUS_MIN := 12.0
const ASTEROID_RADIUS_MAX := 20.0
const ASTEROID_DAMAGE := 5
const ASTEROID_LIFETIME := 720
const MAX_ASTEROIDS := 8
const ASTEROID_EDGE_MARGIN := 60.0
const SHIP_HALF_SIZE := 16.0

# Turbulence
const TURBULENCE_FIRST_CALM := 240
const TURBULENCE_CALM := 300
const TURBULENCE_TELEGRAPH := 90
const TURBULENCE_GUST := 180
const TURBULENCE_FORCE := 0.0045

# Gravité
const GRAVITY_WELL_COUNT := 2
const GRAVITY_RADIUS := 230.0
const GRAVITY_FORCE := 0.005

var kind: int = Kind.NONE
var kind_name := "none"
var level_number := 0
var seed_value := 0
var intensity := 1.0
var frames := 0
var world_size := Vector2(900.0, 2100.0)
var world_center_x := 450.0
## Débordement horizontal du décor (0 en 16:9, ~123 px en 20:9), synchronisé
## par `GameView` : les astéroïdes naissent hors de toute la zone visible.
var view_margin := 0.0
var rng: AS3Random = AS3Random.new(0, AS3Random.Variant.A)

# Astéroïdes
var asteroid_phase := "idle"
var asteroid_timer := 0
var asteroid_telegraph: Dictionary = {}
var asteroids: Array = []
var asteroid_wave := 0
var asteroid_spawned := 0
var asteroid_destroyed := 0
var asteroid_hits := 0
var asteroid_shots := 0
var events: Array = []
var _asteroid_serial := 0

# Turbulence
var turbulence_phase := "idle"
var turbulence_timer := 0
var turbulence_direction := Vector2.RIGHT
var turbulence_angle := 0.0
var turbulence_cycles := 0
var turbulence_forced := false

# Gravité
var gravity_wells: Array = []
var gravity_in_field := false
var gravity_field_index := -1


static func kind_for_level(level_value: int) -> int:
	# Cycle strict astéroïdes → turbulence → gravité : trois niveaux
	# consécutifs ne partagent jamais le même environnement.
	if level_value < TUTORIAL_LEVELS:
		return Kind.NONE
	var order := (level_value - TUTORIAL_LEVELS) % 3
	match order:
		0:
			return Kind.ASTEROIDS
		1:
			return Kind.TURBULENCE
	return Kind.GRAVITY


static func kind_name_for(kind_value: int) -> String:
	match kind_value:
		Kind.ASTEROIDS:
			return "asteroids"
		Kind.TURBULENCE:
			return "turbulence"
		Kind.GRAVITY:
			return "gravity"
	return "none"


func setup(level_data: Dictionary, disabled: bool = false) -> void:
	level_number = int(level_data.get("number", level_data.get("x", 0)))
	var raw_size: Variant = level_data.get("worldSize", null)
	if raw_size is Array and (raw_size as Array).size() >= 2:
		var size_list := raw_size as Array
		world_size = Vector2(float(size_list[0]), float(size_list[1]))
	else:
		world_size = Vector2(
			float(level_data.get("width", 18)) * 50.0,
			float(level_data.get("height", 42)) * 50.0)
	world_center_x = world_size.x * 0.5
	view_margin = 0.0
	seed_value = int(level_data.get("seed", 0)) * 31 \
		+ int(level_data.get("x", level_number)) * 917 + 7919
	rng.set_seed(seed_value)
	intensity = INTENSITY_MIN + (INTENSITY_MAX - INTENSITY_MIN) \
		* clampf(float(level_number) / 127.0, 0.0, 1.0)
	kind = Kind.NONE if disabled else kind_for_level(level_number)
	kind_name = kind_name_for(kind)
	frames = 0
	events.clear()
	asteroids.clear()
	asteroid_telegraph = {}
	asteroid_wave = 0
	asteroid_spawned = 0
	asteroid_destroyed = 0
	asteroid_hits = 0
	asteroid_shots = 0
	_asteroid_serial = 0
	asteroid_phase = "idle"
	asteroid_timer = 0
	turbulence_phase = "idle"
	turbulence_timer = 0
	turbulence_direction = Vector2.RIGHT
	turbulence_angle = 0.0
	turbulence_cycles = 0
	turbulence_forced = false
	gravity_wells.clear()
	gravity_in_field = false
	gravity_field_index = -1
	match kind:
		Kind.ASTEROIDS:
			asteroid_phase = "wait"
			asteroid_timer = ASTEROID_FIRST_DELAY
		Kind.TURBULENCE:
			turbulence_phase = "calm"
			turbulence_timer = TURBULENCE_FIRST_CALM
		Kind.GRAVITY:
			_build_gravity_wells()


func is_active() -> bool:
	return kind != Kind.NONE


func _build_gravity_wells() -> void:
	gravity_wells.clear()
	var first_y := maxf(GRAVITY_RADIUS + 40.0, world_size.y * 0.34)
	var last_y := minf(world_size.y - GRAVITY_RADIUS - 40.0, world_size.y * 0.68)
	gravity_wells.append({"position": Vector2(world_center_x, first_y),
		"radius": GRAVITY_RADIUS})
	gravity_wells.append({"position": Vector2(world_center_x, last_y),
		"radius": GRAVITY_RADIUS})


func apply_forces(ship: ShipController) -> void:
	## Forces continues appliquées avant le pas du vaisseau : poussée de
	## rafale ou attraction vers un puits. Sans effet tant que l'annonce ou
	## le calme est en cours.
	turbulence_forced = false
	gravity_in_field = false
	gravity_field_index = -1
	if ship == null or kind == Kind.NONE:
		return
	if kind == Kind.TURBULENCE and turbulence_phase == "gust":
		ship.velocity += turbulence_direction * (TURBULENCE_FORCE * intensity)
		turbulence_forced = true
	elif kind == Kind.GRAVITY:
		var nearest_index := -1
		var nearest_distance := INF
		for index in range(gravity_wells.size()):
			var well := gravity_wells[index] as Dictionary
			var well_position := well["position"] as Vector2
			var radius := float(well["radius"])
			var to_center := well_position - ship.position
			var distance := to_center.length()
			if distance >= radius:
				continue
			# Au centre exact, le champ reste actif (HUD et anneau) même si
			# la direction d'attraction est nulle.
			gravity_in_field = true
			if distance > 0.01:
				ship.velocity += to_center / distance \
					* (GRAVITY_FORCE * intensity)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_index = index
		gravity_field_index = nearest_index


func update(ship: ShipController, camera: Vector2, damage_callback: Callable = Callable()) -> void:
	## Avance les minuteries et les dangers. `frames` compte les mises à jour
	## depuis le chargement du niveau. Les impacts appellent `damage_callback`
	## (module, dégâts, direction), branché sur `damage_ship_module`.
	frames += 1
	events.clear()
	match kind:
		Kind.ASTEROIDS:
			_update_asteroids(ship, camera, damage_callback)
		Kind.TURBULENCE:
			_update_turbulence()
		Kind.GRAVITY:
			pass


func _update_turbulence() -> void:
	match turbulence_phase:
		"calm":
			turbulence_timer -= 1
			if turbulence_timer <= 0:
				_begin_turbulence_warning()
		"warning":
			turbulence_timer -= 1
			if turbulence_timer <= 0:
				turbulence_phase = "gust"
				turbulence_timer = TURBULENCE_GUST
				turbulence_cycles += 1
		"gust":
			turbulence_timer -= 1
			if turbulence_timer <= 0:
				turbulence_phase = "calm"
				turbulence_timer = TURBULENCE_CALM


func _begin_turbulence_warning() -> void:
	## Huit directions lisibles (une par quart de quadrant) : le joueur voit
	## d'où vient la rafale avant qu'elle ne pousse le vaisseau.
	var step_index := rng.g() % 8
	turbulence_angle = float(step_index) * TAU / 8.0
	turbulence_direction = Vector2.RIGHT.rotated(turbulence_angle)
	turbulence_phase = "warning"
	turbulence_timer = TURBULENCE_TELEGRAPH


func _update_asteroids(ship: ShipController, camera: Vector2,
		damage_callback: Callable) -> void:
	if asteroid_phase == "wait":
		asteroid_timer -= 1
		if asteroid_timer <= 0:
			_begin_asteroid_telegraph(camera)
	elif asteroid_phase == "telegraph":
		asteroid_timer -= 1
		if asteroid_timer <= 0:
			_spawn_asteroid_wave(camera)
			asteroid_phase = "wait"
			asteroid_timer = ASTEROID_PERIOD
	var write_index := 0
	for value in asteroids:
		var rock := value as Dictionary
		var position_value := (rock["position"] as Vector2) \
			+ (rock["velocity"] as Vector2)
		rock["position"] = position_value
		rock["age"] = int(rock["age"]) + 1
		rock["rotation"] = float(rock["rotation"]) + float(rock["spin"])
		var keep := int(rock["age"]) < ASTEROID_LIFETIME \
			and position_value.x > -220.0 \
			and position_value.x < world_size.x + 220.0 \
			and position_value.y > -220.0 \
			and position_value.y < world_size.y + 220.0
		if keep and ship != null:
			var radius := float(rock["radius"])
			for module_value in ship.modules:
				var module := module_value as GameShipModule
				if module == null or not module.alive:
					continue
				if module.position.distance_to(position_value) \
						> radius + MODULE_HIT_RADIUS:
					continue
				var direction := position_value.direction_to(module.position)
				if direction.length_squared() < 0.01:
					direction = Vector2.UP
				var damage := int(round(float(ASTEROID_DAMAGE) * intensity))
				if damage_callback.is_valid():
					damage_callback.call(module.id, damage, direction)
				asteroid_hits += 1
				events.append({"type": "asteroid_impact",
					"position": position_value, "module": module.id,
					"damage": damage})
				keep = false
				break
		if keep:
			asteroids[write_index] = rock
			write_index += 1
	asteroids.resize(write_index)


func _begin_asteroid_telegraph(camera: Vector2) -> void:
	var direction := 1.0 if (rng.g() & 1) == 0 else -1.0
	var lane := camera.y + 70.0 + rng.rnd() * 340.0
	lane = clampf(lane, 50.0, maxf(60.0, world_size.y - 50.0))
	var second_chance := 0.30 + (intensity - INTENSITY_MIN) * 0.45
	var count := 2 if rng.rnd() < second_chance else 1
	asteroid_telegraph = {
		"direction": direction,
		"lane_y": lane,
		"count": count,
	}
	asteroid_phase = "telegraph"
	asteroid_timer = ASTEROID_TELEGRAPH


func _spawn_asteroid_wave(camera: Vector2) -> void:
	var count := int(asteroid_telegraph.get("count", 1))
	var direction := float(asteroid_telegraph.get("direction", 1.0))
	var lane := float(asteroid_telegraph.get("lane_y", camera.y + 240.0))
	for index in range(count):
		if asteroids.size() >= MAX_ASTEROIDS:
			break
		var radius := lerpf(ASTEROID_RADIUS_MIN, ASTEROID_RADIUS_MAX, rng.rnd())
		var lateral := (float(index) - float(count - 1) * 0.5) * 46.0
		var spawn_y := clampf(lane + lateral, 30.0, maxf(40.0, world_size.y - 30.0))
		# Départ hors du cadre 820 et de ses marges 20:9, pour qu'aucun
		# rocher n'apparaisse dans le champ visible.
		var spawn_x := camera.x - view_margin - ASTEROID_EDGE_MARGIN - radius \
			if direction > 0.0 \
			else camera.x + 820.0 + view_margin + ASTEROID_EDGE_MARGIN + radius
		var speed := (ASTEROID_SPEED + rng.rnd() * 0.7) \
			* (0.88 + 0.12 * intensity)
		_asteroid_serial += 1
		asteroids.append({
			"id": _asteroid_serial,
			"position": Vector2(spawn_x, spawn_y),
			"velocity": Vector2(direction * speed, rng.rnd() * 0.5 - 0.25),
			"radius": radius,
			"hp": 2 if radius >= 17.0 else 1,
			"rotation": rng.rnd() * TAU,
			"spin": (rng.rnd() - 0.5) * 0.05,
			"shape": rng.g() % 6,
			"age": 0,
		})
		asteroid_spawned += 1
	asteroid_wave += 1
	asteroid_telegraph = {}


func resolve_projectile_hits(projectiles: ProjectileSystem,
		effects: Array = []) -> void:
	## Les tirs du joueur percent les astéroïdes : un petit rocher tombe en
	## un coup, un gros en deux. Les tirs ennemis et les rayons traversent.
	if kind != Kind.ASTEROIDS or asteroids.is_empty() or projectiles == null:
		return
	for projectile_value in projectiles.projectiles:
		var projectile := projectile_value as GameProjectile
		if projectile == null or projectile.finished or projectile.is_enemy:
			continue
		if projectile.kind in ["laser_beam", "arc", "rail"]:
			continue
		var start := projectile.previous_position
		var end := projectile.position
		for index in range(asteroids.size() - 1, -1, -1):
			var rock := asteroids[index] as Dictionary
			if not _segment_hits_circle(start, end, rock["position"] as Vector2,
					float(rock["radius"]) + 5.0):
				continue
			var hit_position := rock["position"] as Vector2
			var remaining := int(rock["hp"]) - 1
			rock["hp"] = remaining
			var destroyed := remaining <= 0
			if destroyed:
				asteroids.remove_at(index)
				asteroid_destroyed += 1
				asteroid_shots += 1
			var hit_direction := projectile.velocity.normalized()
			if hit_direction.length_squared() < 0.01:
				hit_direction = Vector2.UP
			effects.append(GameEffect.create_weapon_hit(hit_position,
				3 if destroyed else 1, hit_direction, int(projectile.owner_type)))
			projectile.finished = true
			break


static func _segment_hits_circle(start: Vector2, end: Vector2,
		center: Vector2, radius: float) -> bool:
	var segment := end - start
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return start.distance_squared_to(center) <= radius * radius
	var t := clampf((center - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * t
	return closest.distance_squared_to(center) <= radius * radius


func name_key() -> String:
	match kind:
		Kind.ASTEROIDS:
			return "UI_ENV_ASTEROIDS"
		Kind.TURBULENCE:
			return "UI_ENV_TURBULENCE"
		Kind.GRAVITY:
			return "UI_ENV_GRAVITY"
	return ""


func intro_key() -> String:
	match kind:
		Kind.ASTEROIDS:
			return "UI_ENV_INTRO_ASTEROIDS"
		Kind.TURBULENCE:
			return "UI_ENV_INTRO_TURBULENCE"
		Kind.GRAVITY:
			return "UI_ENV_INTRO_GRAVITY"
	return ""


func hud_status_key() -> String:
	match kind:
		Kind.ASTEROIDS:
			if asteroid_phase == "telegraph":
				return "UI_ENV_STATUS_ASTEROIDS_INCOMING"
			if not asteroids.is_empty():
				return "UI_ENV_STATUS_ASTEROIDS_ACTIVE"
			return "UI_ENV_STATUS_CLEAR"
		Kind.TURBULENCE:
			if turbulence_phase == "gust":
				return "UI_ENV_STATUS_GUST_ACTIVE"
			if turbulence_phase == "warning":
				return "UI_ENV_STATUS_GUST_INCOMING"
			return "UI_ENV_STATUS_CLEAR"
		Kind.GRAVITY:
			if gravity_in_field:
				return "UI_ENV_STATUS_PULL"
			return "UI_ENV_STATUS_CLEAR"
	return ""


func hud_visible() -> bool:
	return kind != Kind.NONE


func hud_alert() -> bool:
	match kind:
		Kind.ASTEROIDS:
			return asteroid_phase == "telegraph" or not asteroids.is_empty()
		Kind.TURBULENCE:
			return turbulence_phase in ["warning", "gust"]
		Kind.GRAVITY:
			return gravity_in_field
	return false


func intro_visible() -> bool:
	return kind != Kind.NONE and frames < INTRO_FRAMES


func summary() -> Dictionary:
	return {
		"kind": kind_name,
		"level": level_number,
		"intensity": snappedf(intensity, 0.001),
		"frames": frames,
		"asteroids": asteroids.size(),
		"asteroidPhase": asteroid_phase,
		"asteroidWaves": asteroid_wave,
		"asteroidSpawned": asteroid_spawned,
		"asteroidDestroyed": asteroid_destroyed,
		"asteroidHits": asteroid_hits,
		"asteroidShots": asteroid_shots,
		"turbulencePhase": turbulence_phase,
		"turbulenceCycles": turbulence_cycles,
		"turbulenceDirection": [snappedf(turbulence_direction.x, 0.0001),
			snappedf(turbulence_direction.y, 0.0001)],
		"gravityWells": gravity_wells.size(),
		"gravityInField": gravity_in_field,
	}
