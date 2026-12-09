class_name NuclearBlast
extends RefCounted
## Explosion du module ATOMIC BOMB (55), d'après `NuclearExplode.as`.
##
## L'objet `nuclear`/`nuclear2` de l'APK porte `radius` (20 puis 32 frames) et
## `damage` (1 puis 2) ; il n'existe pas d'objet `nuclear3` extrait, donc le
## niveau 3 prolonge la série de 12 frames et gagne un point de dégâts. Chaque
## frame où l'onde est active inflige `damage` à toute unité ennemie dans le
## disque `100 + phase * 20` px et la repousse, comme `damageIt` dans l'AS3.
## Les cases de terrain traversées par l'anneau sont creusées.

const BASE_RADIUS_FRAMES := 20
const RADIUS_FRAMES_PER_LEVEL := 12

var position := Vector2.ZERO
var level := 1
var damage := 1
var radius_frames := BASE_RADIUS_FRAMES
var phase := 0
var finished := false
var hit_events: Array = []


func setup(at: Vector2, module_level: int) -> void:
	position = at
	level = clampi(module_level, 1, 3)
	radius_frames = BASE_RADIUS_FRAMES + (level - 1) * RADIUS_FRAMES_PER_LEVEL
	damage = level
	phase = 0
	finished = false
	hit_events.clear()


func blast_radius() -> float:
	return 100.0 + float(phase) * 20.0


func progress() -> float:
	return clampf(float(phase) / float(maxi(1, radius_frames)), 0.0, 1.0)


func update(enemies: Array, spies: Array, boss_parts: Array,
		terrain: TerrainGenerator = null) -> void:
	if finished:
		return
	phase += 1
	if phase >= radius_frames:
		finished = true
		return
	var radius := blast_radius()
	var radius_squared := radius * radius
	var targets: Array = []
	targets.append_array(enemies)
	targets.append_array(spies)
	targets.append_array(boss_parts)
	for value in targets:
		var enemy := value as EnemyBase
		if enemy == null or not enemy.alive():
			continue
		var delta := enemy.position - position
		if delta.length_squared() > radius_squared:
			continue
		var applied := enemy.take_damage(damage)
		var direction := Vector2.UP
		if delta.length_squared() > 0.0001:
			direction = delta.normalized()
		# Unit.damageIt : `xSpeed += param2 / size` (le recul n'est pas
		# appliqué aux parties statiques de la base).
		enemy.apply_impact(direction * float(damage))
		if applied > 0:
			hit_events.append({"target": enemy.profile_id, "amount": applied,
				"position": [enemy.position.x, enemy.position.y]})
	_clear_terrain(terrain)


func _clear_terrain(terrain: TerrainGenerator) -> void:
	if terrain == null:
		return
	# Galaxy.clearTile : l'anneau est échantillonné tous les `5 / phase` rad
	# pendant les premiers tiers de l'explosion.
	if float(phase) > float(radius_frames) / 3.0:
		return
	var step_angle := 5.0 / float(maxi(1, phase))
	var angle := 0.0
	# Le point d'impact est creusé lui aussi : l'anneau à blast_radius()
	# laissait la case sous la bombe intacte (test « la bombe creuse le
	# terrain »).
	terrain.clear_world_cell(position)
	# Creusement sur le MEME rayon que l'anneau dessiné par GameView
	# (`blast_radius()`), sinon le rendu montre un cratère plus grand que la
	# terre réellement retirée.
	var carve_radius := blast_radius()
	while angle < TAU:
		var point := position + Vector2(cos(angle), sin(angle)) * carve_radius
		terrain.clear_world_cell(point)
		angle += step_angle
	terrain.refresh_dirty_tiles()


func summary() -> Dictionary:
	return {
		"position": [position.x, position.y],
		"level": level,
		"damage": damage,
		"radiusFrames": radius_frames,
		"phase": phase,
		"radius": blast_radius(),
		"hits": hit_events.size(),
	}
