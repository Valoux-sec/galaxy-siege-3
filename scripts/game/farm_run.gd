class_name FarmRun
extends RefCounted
## Directeur de la Faille : vagues infinies, mais économie volontairement
## bornée. Le mode ne touche jamais aux planètes : il ne produit que des
## cristaux et des ressources, avec un bonus de vague qui plafonne et diminue
## après la quinzième vague. La série (combo) monte tant que la coque encaisse
## zéro dégât ; une seule touche la remet à zéro.
##
## Le directeur ne crée aucune entité de rendu : il utilise le `spawn_alien`
## existant d'EnemySystem, donc les aliens, les cibles, les drops et les sons
## restent ceux du combat des planètes. Toutes les 5 vagues, il ajoute un boss
## mobile de palier avec des attaques télégraphiées.
##
## Le bonus de risque est une récompense non bancarisée : il monte à chaque
## vague sans dégât, se remet à zéro à la première touche et n'est versé
## qu'à l'extraction. Une destruction ou un abandon le perd entièrement. Le
## montant perdu sur la dernière touche reste disponible pour le bilan.

const BOSS_ATTACK := preload("res://scripts/game/farm_boss_attack.gd")

const PREP_FRAMES := 150
const INTERMISSION_FRAMES := 150
const SPAWN_INTERVAL := 8
const MAX_ACTIVE_ENEMIES := 42
const COMBO_MAX := 10
const COMBO_STEP := 0.05
const EXTRACTION_SALVAGE := 100
const LOSS_SALVAGE := 50
const DPS_TIER_CAP := 24
## À partir de cette vague, le bonus de vague commence à diminuer. Les drops
## ordinaires restent, eux, la récompense du temps passé et du risque pris.
const REWARD_DECAY_WAVE := 15
const REWARD_FLOOR := 0.35
## Boss de palier : une vague sur cinq, avec un plafond de VFX texturés actifs
## pour que la lisibilité et le rendu restent bornés.
const BOSS_WAVE_INTERVAL := 5
const BOSS_TELEGRAPH_FRAMES := 54
const BOSS_ATTACK_INTERVAL := 210
const BOSS_NOVA_RADIUS := 150.0
const BOSS_BARRAGE_RADIUS := 64.0
const BOSS_BARRAGE_COUNT := 3
const BOSS_VFX_BUDGET := 12
const BOSS_VFX_SOURCE := "farm_boss"
## Bonus de risque : la part « vagues » plafonne pour qu'une série infinie ne
## produise pas un montant absurde, et la série sans dégât multiplie jusqu'à 2.
const RISK_BONUS_WAVE_CAP := 30
const RISK_BONUS_COMBO_STEP := 0.1

var enemies: EnemySystem = null
var rng: AS3Random = AS3Random.new(0)
var seed_value := 0
var wave := 0
var phase := "prep"
var timer := PREP_FRAMES
var pending: Array = []
var spawn_timer := 0
var wave_frame := 0
var active_spawned := 0
var damage_taken := 0
var combo := 0
var max_combo := 0
var no_damage_wave := true
var pending_crystals := 0
## Récompense non sécurisée, versée uniquement par une extraction réussie.
var risk_bonus := 0
## Montant perdu sur la dernière touche, conservé pour le panneau de fin.
var risk_bonus_lost := 0
var banner := ""
var banner_frames := 0
var events: Array = []
var finished := false
var started_frame := 0
var boss: EnemyAlien = null
var boss_attacks: Array = []
var boss_attack_timer := 0
var boss_pattern := 0
var boss_attacks_started := 0
var boss_attacks_resolved := 0
var boss_defeated := 0
var boss_wave_reward := 0
var boss_vfx_spawned := 0
var boss_vfx_peak := 0


func setup(enemy_system: EnemySystem, seed_input: int) -> void:
	enemies = enemy_system
	seed_value = seed_input
	rng = AS3Random.new(seed_input ^ 0x5A17)
	wave = 0
	phase = "prep"
	timer = PREP_FRAMES
	pending.clear()
	spawn_timer = 0
	wave_frame = 0
	active_spawned = 0
	damage_taken = 0
	combo = 0
	max_combo = 0
	no_damage_wave = true
	pending_crystals = 0
	risk_bonus = 0
	banner = DataStore.get_text("UI_FARM_BANNER_READY", "default")
	banner_frames = 90
	events.clear()
	finished = false
	started_frame = 0
	boss = null
	boss_attacks.clear()
	boss_attack_timer = 0
	boss_pattern = 0
	boss_attacks_started = 0
	boss_attacks_resolved = 0
	boss_defeated = 0
	boss_wave_reward = 0
	boss_vfx_spawned = 0
	boss_vfx_peak = 0


func update(frame: int) -> void:
	if finished or enemies == null:
		return
	if started_frame == 0:
		started_frame = frame
	# Un projectile peut tuer le boss après le passage du directeur : on
	# solde la prime et on annule ses attaques avant qu'elles ne frappent
	# encore, sans attendre le cleanup suivant.
	if boss != null and not boss.alive():
		_on_boss_defeated(frame)
	if banner_frames > 0:
		banner_frames -= 1
	match phase:
		"prep":
			timer -= 1
			if timer <= 0:
				_start_wave(frame)
		"active":
			wave_frame += 1
			_update_boss_attacks(frame)
			if not pending.is_empty():
				spawn_timer -= 1
				if spawn_timer <= 0:
					_spawn_next()
					spawn_timer = SPAWN_INTERVAL
		"intermission":
			timer -= 1
			if timer <= 0:
				_start_wave(frame)
		_:
			pass


func debug_stop_spawning() -> void:
	## Banc de performance : fige le directeur sans supprimer les ennemis déjà
	## créés. Aucune vague suivante ne doit modifier la population mesurée.
	finished = true
	pending.clear()
	boss_attacks.clear()
	banner = ""
	banner_frames = 0


func debug_start_boss(wave_number: int = BOSS_WAVE_INTERVAL,
		initial_delay: int = 30, at: Vector2 = Vector2.ZERO) -> EnemyAlien:
	## Point d'entrée des tests et du banc : installe un boss isolé, sans
	## toucher aux aliens déjà présents. Le directeur reste actif pour que ses
	## attaques télégraphiées soient mises à jour.
	if enemies == null:
		return null
	finished = false
	wave = maxi(wave_number, BOSS_WAVE_INTERVAL)
	phase = "active"
	timer = 0
	pending.clear()
	wave_frame = 0
	active_spawned = 0
	no_damage_wave = true
	boss_attacks.clear()
	if not _spawn_boss(at):
		return null
	boss_attack_timer = maxi(1, initial_delay)
	return boss


func after_cleanup(frame: int) -> void:
	if finished or phase != "active":
		return
	if boss != null and not boss.alive():
		_on_boss_defeated(frame)
	if not pending.is_empty():
		return
	if _population() == 0:
		_clear_wave()


func on_ship_damage(amount: int) -> void:
	if finished or amount <= 0:
		return
	damage_taken += amount
	max_combo = maxi(max_combo, combo)
	no_damage_wave = false
	combo = 0
	# La série et le bonus non sécurisé tombent ensemble : le joueur doit
	# décider entre continuer à risquer ce butin ou l'extraire.
	var lost := risk_bonus
	risk_bonus = 0
	if lost > 0:
		risk_bonus_lost = lost
		events.append({"type": "risk_bonus_lost", "wave": wave, "amount": lost})
		banner = DataStore.get_text("UI_FARM_BANNER_RISK_LOST", "default")
		banner_frames = 120


func _start_wave(frame: int) -> void:
	wave += 1
	phase = "active"
	wave_frame = 0
	active_spawned = 0
	no_damage_wave = true
	boss_wave_reward = 0
	pending = _build_plan(wave)
	spawn_timer = 0
	banner = DataStore.get_text("UI_FARM_BANNER_WAVE", "default") % wave
	if is_boss_wave(wave):
		banner = DataStore.get_text("UI_FARM_BANNER_BOSS_WAVE", "default") % wave
	banner_frames = 120
	events.append({
		"type": "wave_started",
		"wave": wave,
		"count": pending.size(),
		"frame": frame,
	})


func _clear_wave() -> void:
	var clean := no_damage_wave
	if clean:
		combo = mini(COMBO_MAX, combo + 1)
	max_combo = maxi(max_combo, combo)
	var gain := wave_reward(wave, combo)
	pending_crystals += gain
	# Le bonus de risque n'est gagné que sur une vague entièrement propre.
	# Une touche le remet à zéro et interdit le gain de la vague en cours.
	if clean:
		var risk_gain := risk_bonus_gain(wave, combo)
		risk_bonus += risk_gain
		events.append({"type": "risk_bonus_earned", "wave": wave,
			"combo": combo, "gain": risk_gain, "total": risk_bonus})
	phase = "intermission"
	timer = INTERMISSION_FRAMES
	if boss_wave_reward > 0:
		# Une vague de boss doit montrer les deux gains même si le boss était
		# la dernière cible : le bandeau de vague ne doit pas effacer la prime.
		banner = DataStore.get_text("UI_FARM_BANNER_BOSS_CLEARED", "default") % [
			boss_wave_reward, wave, gain]
		boss_wave_reward = 0
		banner_frames = 180
	else:
		banner = DataStore.get_text("UI_FARM_BANNER_WAVE_CLEARED", "default") % [wave, gain]
		banner_frames = 120
	events.append({
		"type": "wave_cleared",
		"wave": wave,
		"gain": gain,
		"combo": combo,
	})
	if events.size() > 120:
		events = events.slice(events.size() - 80, events.size())


static func is_boss_wave(wave_number: int) -> bool:
	## Palier fixe : 5, 10, 15... Le boss reste un événement lisible, pas une
	## apparition aléatoire. La fonction est statique pour les tests et le banc.
	return wave_number > 0 and wave_number % BOSS_WAVE_INTERVAL == 0


func _build_plan(wave_number: int) -> Array:
	# Rampe lisible : la première vague est une mise en jambes, puis les trois
	# tailles arrivent progressivement. Le plafond de population évite qu'une
	# vague très avancée ne transforme l'écran en mur impossible à lire.
	var boss_wave := is_boss_wave(wave_number)
	var small := 4 + mini(wave_number, 18)
	var middle := 0
	if wave_number >= 2:
		middle = 1 + mini(int((wave_number - 2) / 2.0), 8)
	var big := 0
	if wave_number >= 4:
		big = 1 + mini(int((wave_number - 4) / 4.0), 5)
	if boss_wave:
		# Le boss porte la vague : moins d'adds, et aucun autre gros alien.
		small = 3 + mini(int(wave_number / 10.0), 4)
		middle = 1 if wave_number >= 10 else 0
		big = 0
	var plan: Array = []
	if boss_wave:
		plan.append("boss")
	for _index in range(small):
		plan.append("small")
	for _index in range(middle):
		plan.append("middle")
	for _index in range(big):
		plan.append("big")
	if plan.size() > MAX_ACTIVE_ENEMIES:
		plan.resize(MAX_ACTIVE_ENEMIES)
	# Mélange déterministe des adds ; le boss reste en tête du plan.
	var first := 1 if boss_wave else 0
	for index in range(plan.size() - 1, first, -1):
		var swap := first + int(rng.g() % (index - first + 1))
		var value: Variant = plan[index]
		plan[index] = plan[swap]
		plan[swap] = value
	return plan


func _spawn_next() -> void:
	if pending.is_empty() or enemies == null:
		return
	var kind := str(pending[0])
	if kind == "boss":
		# Une vague de palier garde son boss en tête, même si le profil géant
		# manque : dans ce cas on retire l'entrée pour ne pas bloquer la vague.
		if _spawn_boss():
			pending.pop_front()
			active_spawned += 1
		else:
			pending.pop_front()
		return
	var settings_key := "small"
	var profile_id := "alien_small"
	match kind:
		"middle":
			settings_key = "middle"
			profile_id = "alien_middle"
		"big":
			settings_key = "big"
			profile_id = "alien_big"
	if not enemies.config.settings.has(settings_key):
		pending.pop_front()
		return
	var profile := enemies.database.get_profile(profile_id)
	if profile.is_empty():
		pending.pop_front()
		return
	var settings := enemies.config.settings_for(settings_key)
	_apply_wave_scaling(settings)
	var at := _spawn_position()
	if at == Vector2.ZERO:
		return
	var alien := enemies.spawn_alien(profile, settings, at, rng)
	if alien != null:
		pending.pop_front()
		active_spawned += 1


func _spawn_boss(at_override: Vector2 = Vector2.ZERO) -> bool:
	if enemies == null:
		return false
	if boss != null and boss.alive():
		return true
	if not enemies.config.settings.has("big"):
		return false
	var profile := enemies.database.get_profile("alien_big")
	if profile.is_empty():
		return false
	var settings := enemies.config.settings_for("big")
	_apply_wave_scaling(settings)
	var at := at_override if at_override != Vector2.ZERO else _boss_spawn_position()
	if at == Vector2.ZERO:
		return false
	var alien := enemies.spawn_alien(profile, settings, at, rng, true)
	if alien == null:
		return false
	boss = alien
	boss.is_farm_boss = true
	boss.is_kamikaze = false
	boss.visual_scale = 1.55
	boss.bounds = maxf(boss.bounds, 48.0)
	boss.attack_point = maxf(boss.attack_point, 48.0)
	# Le boss est un mur de PV, pas un contact qui efface un module d'un coup.
	boss.damage = maxi(2, mini(4, int(float(settings.get("damage", 7)) / 2.0)))
	boss.max_hp = maxi(120, int(ceil(float(boss.max_hp) * _boss_hp_multiplier())))
	boss.hp = boss.max_hp
	boss.delay = maxi(90, int(boss.delay))
	boss.current_delay = 90
	boss.speed *= 0.75
	boss.attack_speed *= 0.75
	boss_attack_timer = 120
	boss_pattern = 0
	banner = DataStore.get_text("UI_FARM_BOSS_BAR", "default") % wave
	banner_frames = 180
	events.append({
		"type": "boss_spawned", "wave": wave, "hp": boss.max_hp,
		"position": [at.x, at.y],
	})
	enemies.audio_events.append({"id": 52 + int(rng.g() % 3), "volume": 1.0})
	return true


func _boss_spawn_position() -> Vector2:
	if enemies == null:
		return Vector2.ZERO
	var camera := enemies.camera
	var width := float(enemies.level.get("width", 18)) * 50.0
	var height := float(enemies.level.get("height", 20)) * 50.0
	for offset_y in range(120, 280, 40):
		for offset_x in [0, -90, 90, -180, 180]:
			var candidate := Vector2(
				clampf(camera.x + 410.0 + float(offset_x), 60.0, width - 60.0),
				clampf(camera.y + float(offset_y), 60.0, height - 60.0))
			if enemies.environment == null or enemies.environment.terrain == null \
					or not enemies.environment.terrain.is_ground_world(candidate):
				return candidate
	return _spawn_position()


func _boss_hp_multiplier() -> float:
	return minf(14.0, 5.0 + float(wave) * 0.2)


func boss_attack_damage() -> int:
	return mini(5, 2 + int(float(wave) / 15.0))


func boss_reward(wave_number: int) -> int:
	return mini(90, 10 + maxi(0, wave_number) * 2)


func _apply_wave_scaling(settings: Dictionary) -> void:
	## La difficulté monte vite au début puis s'aplatit : au-delà du palier 24,
	## seuls le nombre et la composition des vagues augmentent. Cela garde le
	## mode « infini » sans rendre les PV ou les dégâts exponentiels.
	var tier := mini(maxi(0, wave - 1), DPS_TIER_CAP)
	var hp_factor := 1.0 + float(tier) * 0.055
	var base_hp := maxi(1, int(settings.get("hp", 1)))
	settings["hp"] = maxi(1, int(ceil(float(base_hp) * hp_factor)))
	var base_damage := maxi(1, int(settings.get("damage", 1)))
	settings["damage"] = base_damage + mini(int(tier / 6.0), 4)
	var base_delay := maxi(30, int(settings.get("delay", 180)))
	settings["delay"] = maxi(36, int(float(base_delay) * (1.0 - float(mini(tier, 20)) * 0.018)))
	settings["speed"] = float(settings.get("speed", 0.05)) * (1.0 + float(mini(tier, 16)) * 0.012)
	settings["attackSpeed"] = float(settings.get("attackSpeed", 0.05)) * (1.0 + float(mini(tier, 16)) * 0.01)


func _spawn_position() -> Vector2:
	var level_width := float(enemies.level.get("width", 18)) * 50.0
	var level_height := float(enemies.level.get("height", 20)) * 50.0
	var camera := enemies.camera
	for _attempt in range(10):
		var x := camera.x + 45.0 + float(rng.g() % 710)
		var y := camera.y - 28.0 - float(rng.g() % 95)
		x = clampf(x, 22.0, level_width - 22.0)
		y = clampf(y, 22.0, level_height - 90.0)
		if enemies.environment == null or enemies.environment.terrain == null:
			return Vector2(x, y)
		if not enemies.environment.terrain.is_ground_world(Vector2(x, y)):
			return Vector2(x, y)
	# Repli systématique : les tirages peuvent tous tomber dans un amas. On
	# balaie une bande autour de la caméra, pas le haut de la carte : le niveau
	# de la Faille est très haut et un repli au sommet créerait un ennemi à des
	# centaines de milliers de pixels de la cible.
	if enemies.environment != null and enemies.environment.terrain != null:
		var max_x := maxi(24, int(level_width) - 22)
		var max_y := maxi(70, int(level_height) - 90)
		var scan_top := maxi(70, int(camera.y) - 420)
		var scan_bottom := mini(max_y, int(camera.y) + 200)
		if scan_bottom <= scan_top:
			scan_top = maxi(70, int(camera.y) - 40)
			scan_bottom = mini(max_y, scan_top + 200)
		for scan_y in range(scan_top, scan_bottom, 40):
			for scan_x in range(24, max_x, 40):
				var candidate := Vector2(float(scan_x), float(scan_y))
				if not enemies.environment.terrain.is_ground_world(candidate):
					return candidate
	return Vector2.ZERO


func _update_boss_attacks(frame: int) -> void:
	if not boss_attacks.is_empty():
		for value in boss_attacks.duplicate():
			var attack: Variant = value
			if bool(attack.finished):
				boss_attacks.erase(attack)
				continue
			if bool(attack.advance()):
				_resolve_boss_attack(attack, frame)
	if boss == null or not boss.alive():
		return
	if boss_attacks.is_empty():
		boss_attack_timer -= 1
		if boss_attack_timer <= 0:
			_start_boss_attack(frame)


func _start_boss_attack(frame: int) -> void:
	if boss == null or not boss.alive():
		return
	var kind := BOSS_ATTACK.KIND_NOVA if boss_pattern % 2 == 0 else BOSS_ATTACK.KIND_BARRAGE
	boss_pattern += 1
	var centers: Array[Vector2] = []
	var radius := BOSS_NOVA_RADIUS if kind == BOSS_ATTACK.KIND_NOVA else BOSS_BARRAGE_RADIUS
	if kind == BOSS_ATTACK.KIND_NOVA:
		centers.append(boss.position)
	else:
		centers = _boss_barrage_centers()
	var damage := boss_attack_damage()
	var centers_data: Array = []
	for index in range(centers.size()):
		var attack := BOSS_ATTACK.new()
		var telegraph := BOSS_TELEGRAPH_FRAMES + (index * 8 if kind == BOSS_ATTACK.KIND_BARRAGE else 0)
		attack.setup(kind, centers[index], radius, telegraph, damage, boss.position, index)
		boss_attacks.append(attack)
		centers_data.append([centers[index].x, centers[index].y])
	boss_attacks_started += centers.size()
	boss_attack_timer = BOSS_ATTACK_INTERVAL
	banner = DataStore.get_text("UI_FARM_BANNER_BOSS_ATTACK", "default") % DataStore.get_text(
		"UI_FARM_ATTACK_NOVA" if kind == BOSS_ATTACK.KIND_NOVA else "UI_FARM_ATTACK_BARRAGE",
		"default")
	banner_frames = 60
	events.append({
		"type": "boss_attack_telegraph", "kind": kind,
		"count": centers.size(), "centers": centers_data, "frame": frame,
	})


func _boss_barrage_centers() -> Array[Vector2]:
	var centers: Array[Vector2] = []
	for value in enemies.module_targets:
		var target: Variant = value
		if target == null or not target.is_targetable():
			continue
		var point: Vector2 = target.position
		if not centers.has(point):
			centers.append(point)
	for index in range(centers.size() - 1, 0, -1):
		var swap := int(rng.g() % (index + 1))
		var value: Vector2 = centers[index]
		centers[index] = centers[swap]
		centers[swap] = value
	if centers.size() > BOSS_BARRAGE_COUNT:
		centers.resize(BOSS_BARRAGE_COUNT)
	if centers.is_empty():
		var base: Vector2 = enemies.ship.position if enemies.ship != null \
			else enemies.camera + Vector2(410.0, 250.0)
		centers.append(base)
		centers.append(base + Vector2(-42.0, 16.0))
		centers.append(base + Vector2(42.0, 16.0))
	return centers


func _resolve_boss_attack(attack: Variant, frame: int) -> void:
	var hits := enemies.damage_area(attack.center, attack.radius, attack.damage,
		attack.source)
	var nova := str(attack.kind) == BOSS_ATTACK.KIND_NOVA
	var effect_count := 4 if nova else 2
	for index in range(effect_count):
		var angle := TAU * float(index) / float(effect_count) + float(wave) * 0.17
		var distance: float = float(attack.radius) * 0.62 if nova else 9.0
		_spawn_boss_vfx(attack.center
			+ Vector2(cos(angle), sin(angle)) * distance, true)
	boss_attacks_resolved += 1
	events.append({
		"type": "boss_strike", "kind": str(attack.kind),
		"hits": hits, "radius": attack.radius, "frame": frame,
	})
	enemies.audio_events.append({"id": 50, "volume": 0.6})


func _spawn_boss_vfx(at: Vector2, large: bool = true) -> void:
	if enemies == null or enemies.projectiles == null:
		return
	if boss_vfx_count() >= BOSS_VFX_BUDGET:
		return
	var effect := GameEffect.create_enemy_explosion(at, large)
	effect.source = BOSS_VFX_SOURCE
	enemies.projectiles.effects.append(effect)
	boss_vfx_spawned += 1
	boss_vfx_peak = maxi(boss_vfx_peak, boss_vfx_count())


func boss_vfx_count() -> int:
	## Compteur public partagé par les tests et le banc : une seule définition
	## de « VFX du boss » évite que la mesure et le plafond divergent.
	var count := 0
	if enemies == null or enemies.projectiles == null:
		return count
	for value in enemies.projectiles.effects:
		var effect := value as GameEffect
		if effect != null and effect.source == BOSS_VFX_SOURCE:
			count += 1
	return count


func debug_saturate_boss_vfx(attempts: int = 20) -> int:
	## Banc et test : tente plus d'explosions que le budget. Retourne le nombre
	## réellement vivant, qui doit rester égal à BOSS_VFX_BUDGET.
	if enemies == null:
		return 0
	var at := enemies.camera + Vector2(410.0, 240.0)
	for _index in range(maxi(0, attempts)):
		_spawn_boss_vfx(at, true)
	return boss_vfx_count()


func _on_boss_defeated(frame: int) -> void:
	if boss == null:
		return
	var at := boss.position
	var reward := boss_reward(wave)
	pending_crystals += reward
	boss_defeated += 1
	boss_wave_reward = reward
	boss_attacks.clear()
	boss_attack_timer = BOSS_ATTACK_INTERVAL
	for offset in [Vector2.ZERO, Vector2(-22.0, 12.0), Vector2(22.0, -10.0)]:
		_spawn_boss_vfx(at + offset, true)
	banner = DataStore.get_text("UI_FARM_BANNER_BOSS_DEFEATED", "default") % reward
	banner_frames = 180
	events.append({
		"type": "boss_defeated", "wave": wave, "reward": reward, "frame": frame,
	})
	boss = null


func _population() -> int:
	if enemies == null:
		return 0
	return enemies.enemies.size() + enemies.spies.size()


func wave_reward(wave_number: int, combo_value: int) -> int:
	## Bonus de fin de vague, indépendant des cristaux lâchés par les aliens.
	## Le rendement décroît après la vague 15 et plancher à 35 %, pour qu'une
	## session de deux heures ne soit pas strictement plus rentable qu'une
	## série de runs courts et risqués.
	var base := 6 + mini(maxi(0, wave_number), 8)
	var milestone := 5 if wave_number > 0 and wave_number % 5 == 0 else 0
	var decay := 1.0
	if wave_number > REWARD_DECAY_WAVE:
		decay = maxf(REWARD_FLOOR,
			1.0 - float(wave_number - REWARD_DECAY_WAVE) * 0.05)
	var combo_multiplier := 1.0 + float(clampi(combo_value, 0, COMBO_MAX)) * COMBO_STEP
	return maxi(1, int(floor(float(base + milestone) * decay * combo_multiplier)))


func risk_bonus_gain(wave_number: int, combo_value: int) -> int:
	## Gain d'une vague sans dégât. Deux facteurs lisibles : le numéro de
	## vague (plafonné) et la série courante, qui vaut jusqu'à ×2.
	var wave_part := 2 + mini(maxi(0, wave_number), RISK_BONUS_WAVE_CAP)
	var streak := 1.0 + float(clampi(combo_value, 0, COMBO_MAX)) \
		* RISK_BONUS_COMBO_STEP
	return maxi(1, int(floor(float(wave_part) * streak)))


func snapshot() -> Dictionary:
	return {
		"wave": wave,
		"phase": phase,
		"timer": timer,
		"pendingSpawns": pending.size(),
		"activeSpawned": active_spawned,
		"population": _population(),
		"combo": combo,
		"maxCombo": max_combo,
		"pendingCrystals": pending_crystals,
		"riskBonus": risk_bonus,
		"riskBonusLost": risk_bonus_lost,
		"damageTaken": damage_taken,
		"banner": banner,
		"bannerFrames": banner_frames,
		"bossAlive": boss != null and boss.alive(),
		"bossHp": boss.hp if boss != null else 0,
		"bossMaxHp": boss.max_hp if boss != null else 0,
		"bossAttackTimer": boss_attack_timer,
		"bossAttacks": boss_attacks.size(),
		"bossAttacksStarted": boss_attacks_started,
		"bossAttacksResolved": boss_attacks_resolved,
		"bossDefeated": boss_defeated,
		"bossWaveReward": boss_wave_reward,
		"bossVfxSpawned": boss_vfx_spawned,
		"bossVfxPeak": boss_vfx_peak,
		"bossVfxBudget": BOSS_VFX_BUDGET,
		"events": events.duplicate(true),
	}
