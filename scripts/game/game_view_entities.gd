extends "res://scripts/game/game_view_world.gd"


## Entités du monde de jeu : ennemis, boss, vaisseau, modules et projectiles.
##
## Hérite du décor et des helpers de `game_view_world.gd`.




func _draw_boss_health() -> void:
	## Barre de vie affichée pendant le combat contre la base-boss, sous le
	## cœur. Dessinée après les parties pour rester lisible par-dessus.
	var target := controller.objective
	if target == null or not target.activated or target.hp <= 0:
		return
	var screen := target.position - controller.camera
	if screen.x < -160.0 - backdrop_margin or screen.y < -160.0 \
			or screen.x > 980.0 + backdrop_margin or screen.y > 640.0:
		return
	var rect := boss_bar_rect(screen)
	var ratio := target.health_ratio()
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.12)
	var boss := controller.enemies.boss if controller.enemies != null else null
	draw_rect(rect.grow(1.0), Color(0, 0, 0, 0.7))
	draw_rect(rect, Color(0.12, 0.04, 0.06, 0.9))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)),
		Color(0.95, 0.2, 0.25, 0.95))
	if boss != null and boss.is_vulnerable():
		# Fenêtre de vulnérabilité : le cœur et sa barre passent en or.
		var exposed := Color(1.0, 0.82, 0.32, 0.22 + 0.16 * pulse)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)),
			exposed, true)
		draw_rect(rect.grow(2.4 + pulse * 1.4),
			Color(1.0, 0.84, 0.38, 0.55 + 0.35 * pulse), false, 1.4)
	else:
		draw_rect(rect.grow(1.5 + pulse),
			Color(1.0, 0.38, 0.32, 0.14 + 0.18 * pulse), false, 1.0)
	var edge_x := rect.position.x + rect.size.x * ratio
	draw_line(Vector2(edge_x, rect.position.y - 2.0),
		Vector2(edge_x, rect.end.y + 2.0),
		Color(1.0, 0.93, 0.72, 0.45 + 0.45 * sin(frames * 0.22)), 2.0, true)
	if boss != null:
		# Trois témoins de palier sous la barre : le palier courant est allumé.
		var pip_width := 10.0
		var pip_height := 3.0
		var pip_gap := 4.0
		var total_width := 3.0 * pip_width + 2.0 * pip_gap
		var pip_x := rect.position.x + (rect.size.x - total_width) * 0.5
		var pip_y := rect.end.y + 4.0
		for index in range(3):
			var pip_rect := Rect2(pip_x + float(index) * (pip_width + pip_gap),
				pip_y, pip_width, pip_height)
			draw_rect(pip_rect.grow(1.0), Color(0, 0, 0, 0.65))
			if index < boss.combat_stage:
				var pip_color := Color(1.0, 0.56, 0.26, 0.95)
				if index == 1:
					pip_color = Color(1.0, 0.38, 0.52, 0.95)
				elif index == 2:
					pip_color = Color(1.0, 0.24, 0.22, 0.95)
				draw_rect(pip_rect, pip_color, true)
			else:
				draw_rect(pip_rect, Color(0.28, 0.14, 0.18, 0.9), true)


# --- Ennemis et base ---------------------------------------------------------

func _draw_boss_background() -> void:
	if controller.enemies == null or controller.enemies.boss == null:
		return
	var boss := controller.enemies.boss
	if boss.plan.is_empty():
		return
	var camera := controller.camera
	var heart := boss.heart
	if heart == null:
		return
	var center := heart.position - camera
	# Conduits et parois ajoutés par AlienBaseGenerator.addSides/addLairObj.
	for value in boss.plan.get("sideParts", []):
		var side := value as Dictionary
		var offset_value := side.get("offset", [0, 0]) as Array
		var offset := Vector2(float(offset_value[0]), float(offset_value[1]))
		var texture := HangarAssets.texture(127)
		if texture != null:
			var at := center + offset
			_draw_texture_centered(texture, at, 0.0, Vector2.ONE,
				Color(0.62, 0.38, 0.52, 0.88))
	for value in boss.parts:
		var part := value as BossPart
		if part == null or part.dead:
			continue
		var pipe := HangarAssets.texture(126)
		if pipe != null:
			_draw_texture_centered(pipe, part.position - camera, 0.0,
				Vector2.ONE, Color(0.38, 0.22, 0.32, 0.8))


func _draw_enemies() -> void:
	if controller.enemies == null:
		return
	var camera := controller.camera
	# Partie statique de la base.
	for value in controller.enemies.boss.parts:
		var part := value as BossPart
		if part == null or part.dead:
			continue
		var profile := controller.enemies.database.get_profile_shared(part.profile_id)
		if profile.is_empty():
			continue
		var screen := part.position - camera
		if screen.x < -100 - backdrop_margin or screen.y < -100 \
				or screen.x > 920 + backdrop_margin or screen.y > 600:
			continue
		var texture_id := int(profile.get("texture", 0))
		var frames := maxi(1, int(profile.get("frames", 1)))
		var frame := 0
		if frames > 1 and (part.damage_flash > 0.0
				or controller.enemies.boss.parts_frame2 > 0):
			frame = 1
		var texture := HangarAssets.texture(texture_id, frame)
		if texture == null:
			continue
		var tint := Color(1, 0.55, 0.55) if part.damage_flash > 0.0 else Color(1, 1, 1, 0.94)
		_draw_texture_centered(texture, screen, part.rotation, Vector2.ONE, tint)
		_draw_enemy_health(part, screen)
	# Aliens mobiles.
	for value in controller.enemies.enemies:
		var alien := value as EnemyAlien
		if alien == null or not alien.alive():
			continue
		var screen := alien.position - camera
		if screen.x < -100 - backdrop_margin or screen.y < -100 \
				or screen.x > 920 + backdrop_margin or screen.y > 540:
			continue
		_draw_alien(alien, screen)
	# Espions.
	for value in controller.enemies.spies:
		var spy := value as EnemySpy
		if spy == null or not spy.alive():
			continue
		var screen := spy.position - camera
		var texture_id := 186
		if spy.phase == 2:
			texture_id = 187
		var texture := HangarAssets.texture(texture_id)
		if texture != null:
			_draw_texture_centered(texture, screen, spy.rotation, Vector2.ONE,
				Color(1, 0.62, 0.8, 0.96))
		if spy.phase == 1:
			var head := HangarAssets.texture(188)
			if head != null:
				_draw_texture_centered(head, screen + Vector2(0, -18), 0.0,
					Vector2.ONE, Color(1, 0.7, 0.9, 0.9))
	# Faisceaux, rayons et bras ravisseur.
	_draw_boss_hazards()


func _draw_alien(alien: EnemyAlien, screen: Vector2) -> void:
	# Galaxy.recreateTextures régénère le corps de chaque niveau ; les
	# textures 33/36/38 ne servent plus que de secours. Le profil n'est lu en
	# référence (sans copie profonde) que lorsque cette texture manque.
	var texture := alien.appearance.get("texture", null) as Texture2D
	if texture == null:
		var profile := controller.enemies.database.get_profile_shared(alien.profile_id)
		var texture_id := int(profile.get("texture", 33))
		var frames := maxi(1, int(profile.get("frames", 2)))
		var frame := clampi(alien.visual_frame, 0, frames - 1)
		texture = HangarAssets.texture(texture_id, frame)
	if texture == null:
		return
	var tint := Color(1, 0.5, 0.5) if alien.damage_flash > 0.0 else Color.WHITE
	var limb_scale := 1.0
	if alien.is_farm_boss:
		# Aura lisible autour du boss mobile, sans nouvelle texture : le coût
		# reste deux primitives et le boss se distingue des gros aliens.
		var frames_now := float(controller.state.time_frames)
		var pulse := 0.9 + 0.1 * sin(frames_now * 0.22)
		var aura := alien.bounds * alien.visual_scale
		draw_circle(screen, aura * 1.45 * pulse,
			Color(0.95, 0.16, 0.08, 0.10), true, -1.0, true)
		draw_arc(screen, aura * 1.5 * pulse, 0.0, TAU, 40,
			Color(1.0, 0.38, 0.22, 0.48), 2.0, true)
		if alien.damage_flash <= 0.0:
			tint = Color(1.0, 0.8, 0.7, 1.0)
		limb_scale = alien.visual_scale
	draw_set_transform(screen, alien.rotation,
		Vector2.ONE * alien.visual_scale)
	draw_texture_rect(texture, _texture_rect(texture), false, tint)
	if alien.size >= 64:
		# AlienPart : bras (42) et mains (40) du grand alien, recolorés par
		# la matrice du niveau comme aplyColorsToTexture dans l'original. Les
		# membres suivent l'échelle du boss pour rester solidaires du corps.
		var part_tint: Color = alien.appearance.get("tint", Color.WHITE) as Color
		var hand := HangarAssets.texture(40, 0)
		var neck := HangarAssets.texture(42, 0)
		var limb_tint := tint * part_tint
		var hand_rect := _texture_rect(hand) if hand != null else Rect2()
		var neck_rect := _texture_rect(neck) if neck != null else Rect2()
		for side in [-1.0, 1.0]:
			var angle: float = alien.rotation + float(side) * 0.55
			var direction := Vector2(cos(angle), sin(angle))
			if neck != null:
				draw_set_transform(screen + direction * 17.0 * limb_scale,
					angle, Vector2(0.9, 0.9) * limb_scale)
				draw_texture_rect(neck, neck_rect, false, limb_tint)
			if hand != null:
				draw_set_transform(screen + direction * 32.0 * limb_scale,
					angle, Vector2(0.85, 0.85) * limb_scale)
				draw_texture_rect(hand, hand_rect, false, limb_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_enemy_health(alien, screen)
	_draw_role_marker(alien, screen)
	if alien.is_shooter:
		var marker := HangarAssets.texture(87, 0)
		if marker != null:
			_draw_texture_centered(marker, screen + Vector2(0, -alien.bounds - 6),
				0.0, Vector2(0.35, 0.35), Color(1, 0.4, 0.35, 0.7))


func _draw_role_marker(alien: EnemyAlien, screen: Vector2) -> void:
	## Marqueur discret du rôle : arcs colorés ou pictogramme, sans texture.
	var color := _enemy_role_color(str(alien.role))
	if color == Color.WHITE:
		return
	var radius := alien.bounds * alien.visual_scale
	match str(alien.role):
		EnemyAlien.ROLE_FAST:
			for side in [-0.9, PI - 0.9]:
				draw_arc(screen, radius + 4.0, side, side + 1.8, 8,
					Color(color.r, color.g, color.b, 0.72), 2.0, true)
		EnemyAlien.ROLE_TANK:
			draw_arc(screen, radius + 5.0, 0.0, TAU, 28,
				Color(color.r, color.g, color.b, 0.52), 2.4, true)
			draw_arc(screen, radius + 9.0, -0.65, 0.65, 8,
				Color(color.r, color.g, color.b, 0.85), 2.0, true)
			draw_arc(screen, radius + 9.0, PI - 0.65, PI + 0.65, 8,
				Color(color.r, color.g, color.b, 0.85), 2.0, true)
		EnemyAlien.ROLE_RANGED:
			var top := screen + Vector2(0.0, -radius - 16.0)
			draw_arc(top, 5.0, 0.0, TAU, 12,
				Color(color.r, color.g, color.b, 0.85), 1.6, true)
			draw_line(top + Vector2(-8.0, 0.0), top + Vector2(8.0, 0.0),
				Color(color.r, color.g, color.b, 0.85), 1.4, true)
			draw_line(top + Vector2(0.0, -8.0), top + Vector2(0.0, 8.0),
				Color(color.r, color.g, color.b, 0.85), 1.4, true)
		EnemyAlien.ROLE_SUPPORT:
			var top := screen + Vector2(0.0, -radius - 17.0)
			draw_rect(Rect2(top.x - 5.0, top.y - 1.5, 10.0, 3.0),
				Color(color.r, color.g, color.b, 0.88), true)
			draw_rect(Rect2(top.x - 1.5, top.y - 5.0, 3.0, 10.0),
				Color(color.r, color.g, color.b, 0.88), true)


func _draw_alien_telegraphs(camera: Vector2) -> void:
	## Avertissements des rôles : appelés après les effets, donc au-dessus du
	## vaisseau, des boucliers et des projectiles, mais sous les hazards du boss
	## et les HUD. Uniquement des primitives vectorielles.
	var frames := float(controller.state.time_frames)
	var pulse := 0.5 + 0.5 * sin(frames * 0.32)
	for value in controller.enemies.enemies:
		var alien := value as EnemyAlien
		if alien == null or not alien.alive():
			continue
		var screen := alien.position - camera
		if screen.x < -440.0 - backdrop_margin or screen.y < -440.0 \
				or screen.x > 1260.0 + backdrop_margin or screen.y > 1000.0:
			continue
		if alien.is_telegraphing():
			_draw_enemy_telegraph(alien, screen, camera, pulse)
		if alien.heal_flash_frames > 0:
			var flash := clampf(float(alien.heal_flash_frames)
				/ float(EnemyAlien.SUPPORT_FLASH_FRAMES), 0.0, 1.0)
			var ring := 24.0 + (1.0 - flash) \
				* maxf(40.0, EnemyAlien.SUPPORT_RADIUS - 24.0)
			draw_arc(screen, ring, 0.0, TAU, 36,
				Color(0.45, 1.0, 0.62, flash * 0.82), 2.6, true)


func _draw_enemy_telegraph(alien: EnemyAlien, screen: Vector2,
		camera: Vector2, pulse: float) -> void:
	var progress := alien.telegraph_progress()
	var color := _enemy_role_color(str(alien.role))
	var direction := Vector2(cos(alien.telegraph_angle), sin(alien.telegraph_angle))
	match alien.telegraph_kind:
		"dash":
			var length := maxf(60.0, alien.telegraph_range)
			var tip := screen + direction * length
			var perp := Vector2(-direction.y, direction.x)
			_draw_telegraph_line(screen, tip, color,
				0.30 + progress * 0.28, 3.4 + progress * 3.2)
			draw_line(screen, tip,
				Color(1.0, 0.96, 0.85, 0.30 + progress * 0.34), 1.1, true)
			draw_line(tip + perp * 12.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.2, true)
			draw_line(tip - perp * 12.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.2, true)
			draw_line(tip + perp * 12.0, tip,
				Color(color.r, color.g, color.b, 0.95), 2.6, true)
			draw_line(tip - perp * 12.0, tip,
				Color(color.r, color.g, color.b, 0.95), 2.6, true)
			_draw_progress_arc(screen, alien.bounds + 8.0, progress, color)
		"slam":
			var radius := maxf(22.0, alien.bounds * alien.visual_scale + 12.0)
			draw_circle(screen, radius * (0.62 + 0.38 * progress),
				Color(color.r, color.g, color.b, 0.07 + 0.14 * progress), true)
			draw_arc(screen, radius, 0.0, TAU, 32,
				Color(0.01, 0.02, 0.05, 0.42), 5.0, true)
			draw_arc(screen, radius, 0.0, TAU, 32,
				Color(color.r, color.g, color.b, 0.52 + 0.34 * pulse), 2.8, true)
			_draw_progress_arc(screen, radius - 4.0, progress, color)
			var tip := screen + direction * maxf(50.0, alien.telegraph_range)
			var perp := Vector2(-direction.y, direction.x)
			_draw_telegraph_line(screen, tip, color,
				0.24 + progress * 0.24, 2.4 + progress * 2.0)
			draw_line(tip + perp * 10.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.0, true)
			draw_line(tip - perp * 10.0, tip,
				Color(0.01, 0.02, 0.05, 0.4), 4.0, true)
			draw_line(tip + perp * 10.0, tip,
				Color(color.r, color.g, color.b, 0.92), 2.4, true)
			draw_line(tip - perp * 10.0, tip,
				Color(color.r, color.g, color.b, 0.92), 2.4, true)
		"shot":
			## Le réticule vise le point annoncé (module ciblé) au lieu de
			## prolonger systématiquement le trait à 360 px au-delà de la cible.
			var aim_point: Vector2 = alien.telegraph_target_position - camera
			var aim_vector: Vector2 = aim_point - screen
			var length := clampf(aim_vector.length(), 48.0,
				maxf(48.0, alien.telegraph_range))
			var tip := screen + direction * length
			_draw_telegraph_line(screen, tip, color,
				0.26 + progress * 0.26, 2.2 + progress * 2.2)
			draw_line(screen, tip,
				Color(1.0, 0.9, 0.94, 0.24 + progress * 0.34), 1.0, true)
			var ring_radius := 9.0 + 4.0 * pulse
			draw_arc(tip, ring_radius, 0.0, TAU, 18,
				Color(0.01, 0.02, 0.05, 0.55), 3.8, true)
			draw_arc(tip, ring_radius, 0.0, TAU, 18,
				Color(color.r, color.g, color.b, 0.95), 2.2, true)
			draw_line(tip + Vector2(-14.0, 0.0), tip + Vector2(-6.0, 0.0),
				Color(0.01, 0.02, 0.05, 0.5), 3.6, true)
			draw_line(tip + Vector2(6.0, 0.0), tip + Vector2(14.0, 0.0),
				Color(0.01, 0.02, 0.05, 0.5), 3.6, true)
			draw_line(tip + Vector2(-14.0, 0.0), tip + Vector2(-6.0, 0.0),
				Color(color.r, color.g, color.b, 0.92), 2.0, true)
			draw_line(tip + Vector2(6.0, 0.0), tip + Vector2(14.0, 0.0),
				Color(color.r, color.g, color.b, 0.92), 2.0, true)
			_draw_progress_arc(screen, alien.bounds + 8.0, progress, color)
		"heal":
			var radius := maxf(30.0, alien.telegraph_range)
			## Zone de soin réelle (170 px) : remplissage plus léger pour ne pas
			## masquer les alliés ni les autres télégraphes qu'elle recouvre.
			draw_circle(screen, radius,
				Color(color.r, color.g, color.b, 0.04 + 0.07 * progress), true)
			draw_arc(screen, radius, 0.0, TAU, 48,
				Color(0.01, 0.02, 0.05, 0.32), 4.4, true)
			draw_arc(screen, radius, 0.0, TAU, 48,
				Color(color.r, color.g, color.b, 0.36 + 0.26 * pulse), 2.2, true)
			draw_arc(screen, radius * (0.35 + 0.6 * progress), 0.0, TAU, 40,
				Color(0.74, 1.0, 0.80, 0.34 + 0.30 * progress), 2.2, true)
			_draw_progress_arc(screen, alien.bounds + 9.0, progress, color)


func _draw_enemy_health(enemy: EnemyBase, screen: Vector2) -> void:
	var alien := enemy as EnemyAlien
	if alien != null and alien.is_farm_boss:
		# Le boss a sa barre pleine largeur en haut de l'écran.
		return
	if enemy.max_hp <= 1 or enemy.hp >= enemy.max_hp:
		return
	var ratio := clampf(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0)
	var width := 26.0 if enemy.size < 8 else 38.0
	draw_rect(Rect2(screen.x - width / 2.0, screen.y - enemy.bounds - 10, width, 3),
		Color(0, 0, 0, 0.65))
	draw_rect(Rect2(screen.x - width / 2.0, screen.y - enemy.bounds - 10, width * ratio, 3),
		Color(1, 0.28, 0.28, 0.95))


func _draw_boss_hazards() -> void:
	var boss := controller.enemies.boss
	var camera := controller.camera
	var frames := float(controller.state.time_frames)
	# Fenêtre de vulnérabilité : halo doré autour du cœur exposé.
	if boss != null and boss.heart != null and boss.is_vulnerable():
		var heart_screen := boss.heart.position - camera
		var halo_pulse := 0.5 + 0.5 * sin(frames * 0.2)
		var halo_radius := 30.0 + 5.0 * halo_pulse
		draw_circle(heart_screen, halo_radius,
			Color(1.0, 0.82, 0.34, 0.08 + 0.08 * halo_pulse), true)
		draw_arc(heart_screen, halo_radius, 0.0, TAU, 36,
			Color(0.01, 0.02, 0.05, 0.45), 5.0, true)
		draw_arc(heart_screen, halo_radius, 0.0, TAU, 36,
			Color(1.0, 0.84, 0.38, 0.62 + 0.3 * halo_pulse), 2.8, true)
		for tick in range(3):
			var tick_angle := frames * 0.05 + float(tick) * TAU / 3.0
			var inner := heart_screen + Vector2(cos(tick_angle), sin(tick_angle)) * (halo_radius + 4.0)
			var outer := heart_screen + Vector2(cos(tick_angle), sin(tick_angle)) * (halo_radius + 11.0)
			draw_line(inner, outer, Color(1.0, 0.9, 0.55, 0.9), 2.2, true)
	# Télégraphes des attaques de zone : zone remplie, anneau de progression
	# et repères fixes pour lire le danger avant l'impact.
	for value in boss_strike_telegraphs():
		var telegraph := value as Dictionary
		var center: Vector2 = telegraph["center"]
		var radius := float(telegraph["radius"])
		var progress := float(telegraph["progress"])
		var color: Color = telegraph["color"]
		var pulse := float(telegraph["pulse"])
		draw_circle(center, radius, Color(color.r, color.g, color.b, 0.06 + 0.14 * progress), true)
		draw_circle(center, radius * (0.25 + 0.55 * progress),
			Color(color.r, color.g, color.b, 0.08 + 0.12 * progress), true)
		draw_arc(center, radius, 0.0, TAU, 56, Color(0.01, 0.02, 0.05, 0.5), 5.4, true)
		draw_arc(center, radius, 0.0, TAU, 56,
			Color(color.r, color.g, color.b, 0.55 + 0.32 * pulse), 2.6, true)
		draw_arc(center, radius - 4.0, -PI / 2.0,
			-PI / 2.0 + TAU * maxf(progress, 0.03), 48,
			Color(1.0, 0.94, 0.78, 0.6 + 0.35 * progress), 2.4, true)
		for tick in range(4):
			var angle := PI * 0.25 + float(tick) * PI * 0.5
			var direction := Vector2(cos(angle), sin(angle))
			draw_line(center + direction * (radius - 6.0),
				center + direction * (radius + 6.0),
				Color(color.r, color.g, color.b, 0.8), 2.4, true)
		if str(telegraph["kind"]) == "nova":
			draw_arc(center, radius * 0.66, 0.0, TAU, 40,
				Color(color.r, color.g, color.b, 0.4 + 0.3 * pulse), 1.8, true)
		elif str(telegraph["kind"]) == "deluge":
			draw_arc(center, radius * 0.5, 0.0, TAU, 32,
				Color(1.0, 0.86, 0.5, 0.42 + 0.3 * pulse), 2.0, true)
			draw_line(center + Vector2(-radius * 0.7, 0.0),
				center + Vector2(radius * 0.7, 0.0),
				Color(color.r, color.g, color.b, 0.45), 1.6, true)
			draw_line(center + Vector2(0.0, -radius * 0.7),
				center + Vector2(0.0, radius * 0.7),
				Color(color.r, color.g, color.b, 0.45), 1.6, true)
		var marker := 7.0 + 2.0 * pulse
		draw_rect(Rect2(center - Vector2(marker, marker) * 0.5,
			Vector2(marker, marker)), Color(1.0, 0.95, 0.8, 0.7), false, 1.8)
	# Onde d'impact courte après la résolution.
	for value in boss.strikes:
		var strike := value as Dictionary
		if str(strike.get("state", "")) != "impact":
			continue
		var total := maxi(1, int(strike.get("impactTotal", 18)))
		var left := maxi(0, int(strike.get("impactLeft", 0)))
		var alpha := clampf(float(left) / float(total), 0.0, 1.0)
		var center: Vector2 = (strike.get("center", boss.heart.position) as Vector2) - camera
		var radius := float(strike.get("radius", 64.0))
		draw_circle(center, radius * (1.0 + 0.22 * (1.0 - alpha)),
			Color(1.0, 0.62, 0.24, alpha * 0.32), false, 3.0, true)
		draw_circle(center, radius * 0.6, Color(1.0, 0.86, 0.5, alpha * 0.2), true)
	## Télégraphes des rayons du cœur : pendant le compte à rebours (30 pas),
	## une ligne pointillée pulsée montre exactement la trajectoire avant le tir.
	for value in boss_ray_telegraphs():
		var telegraph := value as Dictionary
		var aim_start: Vector2 = telegraph["start"]
		var aim_direction: Vector2 = telegraph["direction"]
		var aim_length: float = float(telegraph["length"])
		var urgency: float = float(telegraph["urgency"])
		var pulse: float = float(telegraph["pulse"])
		var aim_color: Color = telegraph["color"]
		var aim_alpha: float = aim_color.a
		draw_line(aim_start, aim_start + aim_direction * aim_length,
			telegraph["glow"], 1.2, true)
		var dash_length := 18.0
		var gap := 14.0
		var travelled := 14.0
		while travelled < aim_length:
			var dash_start := aim_start + aim_direction * travelled
			var dash_end := aim_start + aim_direction * minf(travelled + dash_length, aim_length)
			draw_line(dash_start, dash_end, aim_color, 1.8 + urgency * 0.8, true)
			travelled += dash_length + gap
		var aim_tip := aim_start + aim_direction * (aim_length - 18.0)
		var aim_side := Vector2(-aim_direction.y, aim_direction.x) * 7.0
		draw_line(aim_tip, aim_tip - aim_direction * 12.0 + aim_side, aim_color, 2.0, true)
		draw_line(aim_tip, aim_tip - aim_direction * 12.0 - aim_side, aim_color, 2.0, true)
		if urgency > 0.6:
			draw_arc(aim_start, 10.0 + 4.0 * pulse, 0.0, TAU, 16,
				Color(1.0, 0.6, 0.42, 0.7 * urgency), 2.0, true)
	for value in boss.beams:
		var beam := value as Dictionary
		if not beam.has("end"):
			continue
		var start: Vector2 = beam["mount"] - camera
		var end: Vector2 = beam["end"] - camera
		var direction := start.direction_to(end)
		var length := start.distance_to(end)
		var texture := HangarAssets.texture(83)
		if texture != null:
			var midpoint := (start + end) / 2.0
			var natural := _texture_size(texture)
			var beam_alpha := 0.22 if bool(beam.get("paused", false)) else 0.68
			draw_set_transform(midpoint, direction.angle(),
				Vector2(length / 16.0, 0.7 if beam_alpha < 0.5 else 1.2))
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 0.3, 0.35, beam_alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(end, 4.0, Color(1, 0.55, 0.45, 0.35 if bool(beam.get("paused", false)) else 0.8))
	for value in boss.rays:
		var ray := value as Dictionary
		if not bool(ray.get("firing", false)) or not ray.has("end"):
			continue
		var start: Vector2 = ray["start"] - camera
		var end: Vector2 = ray["end"] - camera
		var direction := start.direction_to(end)
		var texture := HangarAssets.texture(124)
		if texture != null:
			var natural := _texture_size(texture)
			var ray_alpha := 0.24 if bool(ray.get("paused", false)) else 0.72
			draw_set_transform((start + end) / 2.0, direction.angle(),
				Vector2(start.distance_to(end) / 128.0, 0.8))
			draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
				Color(1, 0.38, 0.3, ray_alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var end_texture := HangarAssets.texture(125)
		if end_texture != null:
			_draw_texture_centered(end_texture, end, 0.0, Vector2(0.7, 0.7),
				Color(1, 0.55, 0.35, 0.3 if bool(ray.get("paused", false)) else 0.8))
	if not boss.taker.is_empty():
		# AlieBaseTaker : le lien est un enfant de la base, dessiné derrière
		# le cœur, à chaque image et même au repos.
		var link_texture := HangarAssets.texture(184)
		var arm_position: Vector2 = boss.taker.get("position", boss.heart.position)
		var link_position: Vector2 = boss.taker.get("origin",
			boss.heart.position + Vector2(0, -40))
		if link_texture != null:
			var metrics := BossController.link_metrics(link_position - camera,
				arm_position - camera)
			var center: Vector2 = metrics["position"]
			var link_scale: Vector2 = metrics["scale"]
			var link_natural := HangarAssets.display_size(link_texture)
			draw_set_transform(center, float(metrics["rotation"]), link_scale)
			draw_texture_rect(link_texture, Rect2(-link_natural / 2.0, link_natural),
				false, Color(1, 0.5, 0.7, 0.7))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for explosion_value in boss.explosions:
		var explosion := explosion_value as Dictionary
		var at: Vector2 = explosion.get("position", boss.heart.position) - camera
		draw_circle(at, 9.0, Color(1, 0.35, 0.2, 0.65))
		draw_circle(at, 4.0, Color(1, 0.85, 0.45, 0.9))


func _draw_boss_taker() -> void:
	var boss := controller.enemies.boss
	if boss == null or boss.taker.is_empty():
		return
	var camera := controller.camera
	var taker_position: Vector2 = boss.taker.get("position", boss.heart.position)
	# AlieBaseTaker : `midY = -22` pendant la saisie décale le dessin de la
	# pince au-dessus du module, dont les mâchoires refermées occupent le haut.
	# La valeur n'est réinitialisée qu'à la fin de la retraite.
	if str(boss.taker.get("state", "")) in ["drag", "retreat"]:
		taker_position += Vector2(0, -22)
	# La pince suit `r` (oscillation devant la bouche puis module saisi).
	var taker_texture := HangarAssets.texture(183, int(boss.taker.get("frame", 0)))
	if taker_texture == null:
		taker_texture = HangarAssets.texture(183)
	if taker_texture != null:
		_draw_texture_centered(taker_texture, taker_position - camera,
			float(boss.taker.get("rotation", 0.0)), Vector2.ONE,
			Color(1, 0.55, 0.75, 0.92))


# --- Vaisseau ----------------------------------------------------------------

func _draw_ship_body() -> void:
	if controller.ship == null:
		return
	var ship_modules := controller.ship.modules
	# Résoudre les couches avant les réacteurs : une amélioration ou un
	# remplacement sur place invalide ainsi le cache des réacteurs dès cette
	# image, et le plan de dessin n'est validé qu'une fois par module.
	var plans: Array = []
	plans.resize(ship_modules.size())
	for index in range(ship_modules.size()):
		var value := ship_modules[index] as GameShipModule
		if value != null and value.alive:
			plans[index] = _module_plan_for(value)
	_draw_links()
	_draw_engines()
	for index in range(ship_modules.size()):
		var module := ship_modules[index] as GameShipModule
		if module == null:
			continue
		if not module.alive:
			_draw_dead_module(module)
			continue
		_draw_module(module, plans[index])


func _draw_shield_fields() -> void:
	## Le motif circulaire remplace les 12 ou 16 sprites de chaque bouclier.
	if controller == null or controller.ship == null:
		return
	var frames := float(controller.state.time_frames)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.is_shield:
			continue
		var ratio := clampf(float(module.hp) / float(maxi(1, module.max_hp)), 0.0, 1.0)
		if ratio <= 0.001:
			continue
		var center := module.position - controller.camera
		var radius := module.shield_field_radius()
		if center.x < -radius - 40.0 - backdrop_margin or center.y < -radius - 40.0 \
				or center.x > 860.0 + radius + backdrop_margin \
				or center.y > 520.0 + radius:
			continue
		var phase := float(module.cell.x) * 0.9 + float(module.cell.y) * 1.7
		# Un bouclier abîmé respire plus vite et plus fort.
		var breathe := 1.0 + (0.022 + 0.025 * (1.0 - ratio)) \
			* sin(frames * 0.075 + phase)
		var field_radius := radius * breathe
		var color := EQUIPMENT.color(module.type_id,module.level)
		var reduced := controller.reduced_effects
		draw_circle(center,field_radius,Color(color,0.03+ratio*0.035),true,-1.0,true)
		var speed := 0.0065 if module.type_id==20 else -0.009
		var spin := 0.0 if reduced else frames*speed+phase
		_draw_texture_centered(EQUIPMENT.spark(6 if module.type_id==20 else 7),
			center,spin,Vector2.ONE*(field_radius/22.0),Color(1,1,1,0.14+ratio*0.28))
		if not reduced:
			var sweep := fposmod(frames*speed*2.7+phase,TAU)
			draw_arc(center,field_radius*0.98,sweep,sweep+PI*0.52,18,
				Color(color.lightened(0.45),0.12+ratio*0.30),1.6,true)


func _draw_support_wings() -> void:
	if controller == null:
		return
	var frames := int(controller.state.time_frames) if controller.state != null else 0
	var wing_tint := Color(0.72, 1.0, 0.86, 0.96)
	for value in controller.support_wings:
		var wing := value as SupportWing
		if wing == null:
			continue
		# Champ du bouclier du support : même rond que les modules 40, mais
		# teinté allié et sans collision (les aliens ne ciblent pas le
		# support, comme dans l'AS3).
		if wing.shield_unit != null and wing.shield_unit.alive:
			var shield_screen := wing.shield_unit.position - controller.camera
			var radius := wing.shield_radius()
			draw_circle(shield_screen, radius,
				Color(0.35, 0.95, 0.7, 0.05), true, -1.0, true)
			draw_arc(shield_screen, radius, 0.0, TAU, 40,
				Color(0.55, 1.0, 0.8, 0.35), 1.5, true)
		for unit_value in wing.units:
			var module := unit_value as GameShipModule
			if module == null:
				continue
			var screen := module.position - controller.camera
			if screen.x < -70 - backdrop_margin or screen.y < -70 \
					or screen.x > 890 + backdrop_margin or screen.y > 550:
				continue
			var art_rotation := MODULE_ART_ROTATION
			var kit_drawn := false
			for layer_value in _layers_for(module):
				var layer := layer_value as Dictionary
				var texture := layer.get("texture", null) as Texture2D
				if texture == null:
					continue
				if bool(layer.get("kit", false)):
					if not kit_drawn:
						kit_drawn = true
						var kit_angle := art_rotation
						if module.is_shooter and module.gun != null:
							kit_angle = module.gun.angle
						TURRET_KIT.draw(self, module, screen, kit_angle, frames, wing_tint)
					continue
				if not _should_draw_rocket_layer(module, layer):
					continue
				var offset := layer.get("offset", Vector2.ZERO) as Vector2
				var scale_value := layer.get("scale", Vector2.ONE) as Vector2
				if module.is_shooter and bool(layer.get("weapon", false)) \
						and module.gun != null:
					var weapon_angle := module.gun.angle
					if not layer.get("pivot",false) and not layer.get("rocket",false):
						offset.x += _visual_recoil(module)
					_draw_texture_centered(texture,
						screen + offset.rotated(weapon_angle), weapon_angle,
						scale_value, wing_tint)
				else:
					var rotation := float(layer.get("rotation", 0.0)) + art_rotation
					_draw_texture_centered(texture, screen + offset.rotated(art_rotation),
						rotation, scale_value, wing_tint)


func _draw_special_waves() -> void:
	if controller == null:
		return
	var frames := float(controller.state.time_frames)
	for value in controller.nuclear_blasts:
		var blast := value as NuclearBlast
		if blast == null:
			continue
		var screen := blast.position - controller.camera
		var radius := blast.blast_radius()
		var fade := 1.0 - blast.progress()
		# Pic blanc au centre, puis anneau orange et onde de choc.
		draw_circle(screen, radius,
			Color(1.0, 0.78, 0.45, 0.06 * fade), true, -1.0, true)
		draw_arc(screen, radius, 0.0, TAU, 64,
			Color(1.0, 0.72, 0.35, 0.85 * fade), 3.0, true)
		draw_arc(screen, radius * 0.92, 0.0, TAU, 48,
			Color(1.0, 0.95, 0.7, 0.35 * fade), 1.5, true)
		var core := 26.0 + float(blast.phase) * 6.0
		draw_circle(screen, core, Color(1.0, 0.97, 0.82, 0.8 * fade),
			true, -1.0, true)
	var pulse := 0.6 + 0.4 * sin(frames * 0.2)
	for value in controller.repair_waves:
		var wave := value as RepairWave
		if wave == null:
			continue
		var screen := wave.center - controller.camera
		draw_arc(screen, wave.radius(), 0.0, TAU, 56,
			Color(0.55, 1.0, 0.78, 0.5 * pulse), 2.0, true)


func _draw_grabbers() -> void:
	if controller.ship == null:
		return
	# Taker.as : la pince sort ouverte jusqu'à la ressource, se referme, puis
	# la ramène au module. Seul le taker du niveau 1 porte le fil (enfant `l`
	# de objects.json) ; les drones Taker2 des niveaux 2-3 volent sans câble.
	# Un drone au repos reste sur le module, sans flamme : `_draw_module`
	# dessine sa couche statique et la boucle ci-dessous ignore les entrées
	# `idle`. TakerMagnet (niveau 4+) reste fixe sur le vaisseau : ses couches
	# statiques sont dessinées par `_draw_module`, sans fil, tige ni copie au
	# bout d'un câble.
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.is_grabber():
			continue
		if not HangarAssets.grabber_extends(module.level):
			continue
		var entries := controller.environment.taker_entries(module.id)
		var art_rotation := controller.ship.rotation + MODULE_ART_ROTATION
		var slot := 0
		for value_entry in entries:
			var taker := value_entry as Dictionary
			var entry_slot := slot
			slot += 1
			var phase := str(taker.get("phase", "idle"))
			if phase == "idle":
				continue
			var claw_screen := (taker.get("pos", module.position) as Vector2) \
				- controller.camera
			# Le fil (texture 109) est l'enfant `l` du symbole `taker` du niveau 1.
			# Taker2 n'en a pas : les drones des niveaux 2 et 3 ne sont pas reliés
			# au module, même pendant leur sortie.
			if HangarAssets.grabber_uses_wire(module.level):
				var offset := taker.get("offset", Vector2.ZERO) as Vector2
				var base_screen := module.position + offset.rotated(art_rotation) \
					- controller.camera
				var delta := claw_screen - base_screen
				var distance := delta.length()
				var angle := delta.angle() if distance > 1.0 else art_rotation
				var wire := HangarAssets.grabber_wire()
				if wire != null and distance > 1.0:
					# Le fil source est un dégradé métallique : sa largeur est
					# fixée à GRABBER_WIRE_WIDTH, sa longueur suit la distance.
					var wire_scale := Vector2(
						distance / float(wire.get_width()),
						HangarAssets.GRABBER_WIRE_WIDTH / float(wire.get_height()))
					_draw_texture_centered(wire,
						(base_screen + claw_screen) * 0.5, angle,
						wire_scale, Color(1, 1, 1, 0.95))
					var wire_frames := float(controller.state.time_frames)
					for spark_index in range(2):
						var travel := fposmod(wire_frames * 0.045
							+ float(spark_index) * 0.5, 1.0)
						var spark_at := claw_screen.lerp(base_screen, travel)
						draw_circle(spark_at, 2.0,
							Color(0.55, 0.95, 1.0, 0.75 - 0.45 * travel),
							true, -1.0, true)
						draw_circle(spark_at, 4.6,
							Color(0.35, 0.8, 1.0, 0.16), true, -1.0, true)
			# Taker oriente sa pince avec `r`, l'angle de déplacement.
			var heading := float(taker.get("heading", 0.0)) + art_rotation
			# Les drones 2-3 n'ont de flamme qu'en vol : elle est dessinée
			# ici, derrière le corps, seulement pour une entrée sortie du
			# module (phase non idle). Au repos, aucune flamme.
			if HangarAssets.grabber_uses_drone(module.level):
				_draw_grabber_flame(claw_screen, heading, entry_slot)
			# Ouverte pendant la sortie, refermée dès qu'elle tient l'objet.
			var closed := phase == "retract"
			var claw := EQUIPMENT.texture(25,module.level,1 if closed else 2)
			var claw_scale := Vector2.ONE
			if claw == null:
				claw = _grabber_claw_texture(module.level,closed)
				claw_scale = HangarAssets.grabber_claw_scale(module.level)
			_draw_texture_centered(claw,claw_screen,heading,claw_scale,Color.WHITE)


func _draw_grabber_flame(center: Vector2, heading: float, slot: int) -> void:
	## Flamme des drones 2-3 en vol uniquement : longueur et léger balancement
	## pilotés par `state.time_frames`, ancrés sur la tuyère (bord droit du
	## PNG).
	var flame := HangarAssets.grabber_flame_art()
	if flame == null:
		return
	var frames := float(controller.state.time_frames)
	var flame_pose := HangarAssets.grabber_flame_pose(center, heading, frames, slot)
	var direction: Vector2 = flame_pose["direction"]
	var scale_x := float(flame_pose["scale_x"])
	var anchor: Vector2 = flame_pose["anchor"]
	_draw_flame_glow(anchor - direction * (HangarAssets.GRABBER_FLAME_DRAW_SIZE.x
		* scale_x * 0.35), 6.0 * scale_x, Color(0.25, 0.58, 1.0, 0.14))
	_draw_texture_centered(flame, flame_pose["center"],
		float(flame_pose["rotation"]), flame_pose["scale"] as Vector2,
		Color(1, 1, 1, 1))


func _draw_links() -> void:
	var ship := controller.ship
	# La liste des cellules occupées ne change qu'à l'achat ou à la perte
	# d'un module : offsets et frames de liens sont mémorisés.
	if _links_changed(ship.modules):
		_rebuild_links(ship)
	# Le cache des réacteurs dépend de la disposition des modules : il est
	# vidé en même temps que les liens.
	var camera := controller.camera
	var link_tint := Color(1, 1, 1, 0.72)
	var link_rotation := ship.rotation
	for index in range(_link_frames.size()):
		var texture := HangarAssets.texture(53, _link_frames[index])
		if texture == null:
			continue
		var world := ship.position + _link_offsets[index].rotated(link_rotation)
		draw_set_transform(world - camera, link_rotation, Vector2.ONE)
		draw_texture_rect(texture, _texture_rect(texture), false, link_tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_engines() -> void:
	# La plaque du réacteur reste visible à l'arrêt ; la flamme n'apparaît
	# que pendant une commande de déplacement (`engine_on`), comme dans l'AS3.
	var frames := float(controller.state.time_frames)
	if not _engine_modules_valid:
		_engine_base_modules = _engine_bottom_modules(controller.ship.modules)
		for value in _engine_base_modules:
			var bottom_module := value as GameShipModule
			# Le bas du module dépend de sa texture (les cabines sont plus
			# hautes que la base standard) : le réacteur doit rester visible
			# juste sous le module, avant la flamme.
			_module_visual_bottom(bottom_module)
		_engine_modules_valid = true
		_engine_order_valid = false
	var texture := HangarAssets.texture(79)
	if texture == null:
		return
	var flame := HangarAssets.texture(119)
	var show_flame := flame != null and engine_flame_visible(controller.ship)
	var flame_scale := HangarAssets.flame_scale_x(frames) if show_flame else 1.0
	var flame_offset := HangarAssets.flame_offset(flame_scale) if show_flame else 0.0
	var ambient := ambient_layers_enabled(controller)
	var ship_rotation := controller.ship.rotation
	# L'ordre de dessin des réacteurs dépend de leur position à l'écran
	# (`position.x`), donc de la rotation du vaisseau : il est retri quand la
	# rotation change, comme le faisait `engine_modules` à chaque image.
	if not _engine_order_valid or _engine_order_rotation != ship_rotation:
		_engine_modules_cache = _engine_base_modules.duplicate()
		_engine_modules_cache.sort_custom(_engine_order)
		_engine_bottoms_cache.clear()
		for value in _engine_modules_cache:
			var ordered_module := value as GameShipModule
			_engine_bottoms_cache.append(float(_module_bottom_cache.get(
				ordered_module.get_instance_id(), 25.0)))
		_engine_order_rotation = ship_rotation
		_engine_order_valid = true
	var camera := controller.camera
	var bottom_modules := _engine_modules_cache
	var plate_rect := _texture_rect(texture)
	var plate_tint := Color(1, 1, 1, 1)
	var plate_rotation := ship_rotation + MODULE_ART_ROTATION
	for module_index in range(bottom_modules.size()):
		var module := bottom_modules[module_index] as GameShipModule
		# Le réacteur se cale juste sous la coque : la plaque dépassait de
		# 3 px vers le bas, la flamme suivait d'autant.
		var bottom := float(_engine_bottoms_cache[module_index])
		var offset := Vector2(0, bottom - 2.0).rotated(ship_rotation)
		var screen := module.position + offset - camera
		# Le réacteur d'origine est une plaque verticale placée derrière le
		# module ; comme le vaisseau vole vers le haut, elle devient
		# horizontale et s'intercale entre le module et la flamme.
		draw_set_transform(screen, plate_rotation, Vector2.ONE)
		draw_texture_rect(texture, plate_rect, false, plate_tint)
		if not show_flame:
			continue
		# Timeline de l'objet `engine` d'origine (`engine.f.tl`) : 0,99 -> 0,8 ->
		# 0,99 -> 0,58 -> 0,99 sur 59 frames. La flamme se rétracte vers la buse
		# au lieu de rétrécir sur place : son centre se rapproche de la plaque à
		# mesure qu'elle raccourcit, pour que son bord visible reste collé au
		# réacteur. Tous les réacteurs partagent le cycle du vaisseau.
		# Le sprite d'origine pointe vers la gauche ; le tourner vers l'arrière.
		_draw_texture_centered(flame,
			screen + Vector2(0, flame_offset).rotated(ship_rotation),
			ship_rotation + MODULE_ART_ROTATION,
			Vector2(flame_scale, 1),
			Color(1, 1, 1, 1))
		# Étincelles de propulsion : trois braises par réacteur, en cycle
		# déterministe derrière la flamme (coupées en effets réduits).
		if ambient:
			for spark_index in range(3):
				var cycle := fposmod(frames * 0.055 + float(spark_index) * 0.33
					+ float(module_index) * 0.19, 1.0)
				var side := (float(spark_index) - 1.0) * 5.0 \
					+ sin(frames * 0.2 + float(spark_index) * 1.7
						+ float(module_index)) * 2.2 * cycle
				var ember := screen + Vector2(side, 8.0 + cycle * 27.0).rotated(ship_rotation)
				var ember_alpha := (1.0 - cycle) * 0.8
				if ember_alpha > 0.04:
					draw_circle(ember, 1.0 + 1.5 * (1.0 - cycle),
						Color(1.0, 0.72, 0.32, ember_alpha), true, -1.0, true)
					draw_circle(ember, 0.6 + 0.7 * (1.0 - cycle),
						Color(1.0, 0.96, 0.78, ember_alpha), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_module(module: GameShipModule, plan_override: Variant = null) -> void:
	var plan: Array = _module_plan_for(module) if plan_override == null \
		else plan_override as Array
	# Quand un collecteur est sorti, sa couche statique est masquée ici et
	# redessinée dans `_draw_grabbers` : câble + pince au niveau 1, drone +
	# flamme aux niveaux 2-3. Un drone au repos garde sa couche statique,
	# sans flamme.
	var grabber_index := 0
	var camera := controller.camera
	var screen := module.position - camera
	var tint := Color(1, 1, 1, 1)
	if module.damage_flash > 0.0:
		tint = Color(1, 0.52, 0.52, 1)
	var shooter := module.is_shooter
	var weapon_angle := module.gun.angle if shooter and module.gun != null else 0.0
	var art_rotation := controller.ship.rotation + MODULE_ART_ROTATION
	var frames := int(controller.state.time_frames) if controller.state != null else 0
	var button_used := module.button_used
	var fuel_ratio := -1.0
	var kit_drawn := false
	for value in plan:
		var entry := value as Array
		# Le fond et l'art du réservoir sont des couches normales ; seule la
		# tranche de liquide est découpée selon le carburant restant.
		if int(entry[0]) == 1:
			if fuel_ratio < 0.0:
				fuel_ratio = _player_fuel_ratio()
			HangarAssets.draw_fuel_fill(self, screen, entry[1] as Dictionary, 1.0,
				tint.a, fuel_ratio)
			continue
		var flags := int(entry[6])
		if flags & PLAN_KIT:
			# Le kit 60/61/62 dessine son groupe de calques une seule fois, dans
			# l'ordre z du plan, à la place de la boucle de couches ordinaires.
			if not kit_drawn:
				kit_drawn = true
				var kit_angle := art_rotation
				if shooter and module.gun != null:
					kit_angle = weapon_angle
				TURRET_KIT.draw(self, module, screen, kit_angle, frames, tint)
			continue
		if flags & PLAN_ROCKET and not module.loaded_rocket_visible():
			continue
		var offset := entry[3] as Vector2
		if flags & PLAN_GRABBER:
			var slot := int(entry[7])
			if slot < 0:
				slot = grabber_index
			grabber_index += 1
			if controller.environment.taker_out(module, slot):
				continue
		# Module.buttonPressed : le bouton 55/56/57 disparaît après usage,
		# le module et sa barre de PV restent.
		if flags & PLAN_BUTTON and button_used:
			continue
		var texture := entry[1] as Texture2D
		var rect := entry[2] as Rect2
		var scale_value := entry[5] as Vector2
		# Le châssis du module reste solidaire du vaisseau : seule la tourelle
		# (couche marquée `weapon`) suit l'angle de visée du canon.
		if shooter and flags & PLAN_WEAPON:
			# Gun.update : `midX` recule de `backforce` au tir puis revient ; le
			# feu de bouche, lui, reste au point de sortie statique. L'enfant
			# `rocket` du lance-roquettes (placé en (0,0) dans Gun.as) ne subit
			# pas ce recul.
			var recoil := 0.0
			if module.gun != null and not (flags & (PLAN_ROCKET | PLAN_PIVOT)):
				recoil = _visual_recoil(module)
			# La roquette glisse sur les rails pendant la seconde moitié du
			# rechargement. Sa disponibilité et la cadence restent simulées.
			if flags & PLAN_ROCKET and not controller.reduced_effects:
				var reload_ratio := clampf(2.0 * module.current_delay / maxf(1.0,module.delay),0.0,1.0)
				offset.x -= reload_ratio * 6.0
				scale_value *= 1.0 - reload_ratio*0.14
			var weapon_offset := offset + Vector2(recoil, 0.0)
			_draw_texture_centered_pre(texture, rect,
				screen + weapon_offset.rotated(weapon_angle),
				weapon_angle, scale_value, tint)
		else:
			var rotation_value := float(entry[4]) + art_rotation
			if flags & PLAN_ROTOR and not controller.reduced_effects:
				var spin := -0.024 if module.type_id==40 else 0.018
				rotation_value += frames * spin * (1.0+module.level*0.025)
				scale_value *= 1.0 + 0.045*sin(frames*0.11+module.cell.x)
			if flags & PLAN_BUTTON and not controller.reduced_effects:
				scale_value *= 1.0 + 0.025*sin(frames*0.09+module.cell.y)
			_draw_texture_centered_pre(texture, rect,
				screen + offset.rotated(art_rotation),
				rotation_value, scale_value, tint)
	var ratio := clampf(float(module.hp) / float(maxi(1, module.max_hp)), 0.0, 1.0)
	if ratio < 0.999:
		_draw_module_health(module, screen, ratio)
	if module.damage_flash > 0.0 or ratio < 0.45:
		_draw_module_damage_sparks(module, screen, ratio)


func _draw_module_damage_sparks(module: GameShipModule, screen: Vector2,
		ratio: float = -1.0) -> void:
	## Étincelles de panne : elles apparaissent sur un module touché ou très
	## abîmé et changent toutes les 4 frames de simulation.
	if ratio < 0.0:
		ratio = module.health_ratio()
	if module.damage_flash <= 0.0 and ratio >= 0.45:
		return
	var frames := int(controller.state.time_frames)
	var step := int(frames / 4)
	var count := 2 if ratio >= 0.2 else 3
	for index in range(count):
		var seed_a := _variety_hash(step, module.cell.x * 7 + index * 13,
			module.cell.y * 5 + index + 3)
		if seed_a % 6 == 0:
			continue
		var seed_b := _variety_hash(step + 11, module.cell.y * 9 + index * 3,
			module.cell.x + 17)
		var angle := float(seed_a % 628) / 100.0
		var radius := 14.0 + float((seed_b >> 3) % 120) / 10.0
		var at := screen + Vector2(cos(angle), sin(angle)) * radius
		var direction := Vector2.RIGHT.rotated(angle + 1.1)
		var length := 3.5 + float((seed_b >> 7) % 30) / 10.0
		var flicker := 0.65 + 0.35 * sin(float(frames) * 0.3 + float(index) * 2.0)
		var alpha_value := clampf(0.35 + 0.45 * module.damage_flash, 0.0, 0.95) * flicker
		draw_line(at, at + direction * length,
			Color(1.0, 0.8, 0.38, alpha_value), 1.6, true)
		draw_line(at, at - direction * (length * 0.6),
			Color(1.0, 0.97, 0.75, alpha_value * 0.75), 1.0, true)
		draw_circle(at, 1.2, Color(1.0, 0.95, 0.7, alpha_value), true, -1.0, true)


func _draw_dead_module(module: GameShipModule) -> void:
	var texture := HangarAssets.texture(81, 0)
	if texture == null:
		return
	var age := controller.state.time_frames - module.death_frame
	var frame := clampi(int(age / 8), 0, 3)
	var selected := HangarAssets.texture(81, frame)
	if selected == null:
		selected = texture
	# dead.png est en haute résolution : l'échelle du dessin la ramène à
	# l'empreinte 53 x 50 de Module_dead (puis au 0,92 d'origine).
	_draw_texture_centered(selected,
		module.position - controller.camera,
		controller.ship.rotation + MODULE_ART_ROTATION,
		HangarAssets.dead_draw_scale() * 0.92,
		Color(0.5, 0.45, 0.45, 0.75))


func _draw_module_health(module: GameShipModule, screen: Vector2,
		ratio: float = -1.0) -> void:
	if ratio < 0.0:
		ratio = module.health_ratio()
	if ratio >= 0.999:
		return
	var frame := clampi(int(ratio * 4.999), 0, 4)
	var texture := HangarAssets.texture(84, frame)
	if texture == null:
		draw_rect(Rect2(screen.x - 2, screen.y - 18, 4, 14 * ratio), Color(0.75, 0.2, 0.2, 0.9))
		return
	var position := screen + Vector2(-18, (ratio - 1.0) * 12.0).rotated(controller.ship.rotation)
	_draw_texture_centered(texture, position, controller.ship.rotation,
		Vector2(1, ratio * 1.5), Color(1, 1, 1, 0.88))


func _draw_laser_charges() -> void:
	## Le Laser chargé (niveaux 6 à 20) accumule son énergie à la bouche avant
	## le faisceau. Le cercle se ferme et grossit avec `laserCharge`.
	if controller == null or controller.ship == null:
		return
	var frames := float(controller.state.time_frames)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or not module.uses_charged_laser():
			continue
		if module.laser_charge_frames <= 0 or module.gun == null:
			continue
		var muzzle := module.gun.muzzle_position() - controller.camera
		var direction := Vector2.RIGHT.rotated(module.gun.angle)
		var progress := module.laser_charge_ratio()
		var pulse := 0.75 + 0.25 * sin(frames * 0.35)
		var radius := 7.0 + progress * 12.0
		draw_circle(muzzle, radius + 4.0,
			Color(0.18, 0.62, 1.0, (0.10 + progress * 0.14) * pulse),
			true, -1.0, true)
		draw_arc(muzzle, radius + 2.0, 0.0, TAU, 32,
			Color(0.28, 0.62, 1.0, 0.18 + 0.12 * progress), 3.0, true)
		draw_arc(muzzle, radius, -PI / 2.0,
			-PI / 2.0 + TAU * maxf(progress, 0.04), 28,
			Color(0.62, 0.95, 1.0, 0.62 + 0.3 * progress), 2.5, true)
		draw_circle(muzzle, 2.5 + progress * 2.5,
			Color(0.82, 0.99, 1.0, 0.7 + 0.25 * progress), true, -1.0, true)
		draw_line(muzzle, muzzle + direction * (6.0 + progress * 14.0),
			Color(0.5, 0.92, 1.0, 0.42 + 0.3 * progress), 2.0, true)
		for index in range(4):
			var spark_angle := frames * 0.08 + float(index) * PI / 2.0
			var inner := radius + 1.0
			var outer := radius + 4.0 + 3.0 * pulse
			draw_line(muzzle + Vector2.RIGHT.rotated(spark_angle) * inner,
				muzzle + Vector2.RIGHT.rotated(spark_angle) * outer,
				Color(0.6, 0.94, 1.0, 0.35 + 0.35 * progress), 1.2, true)


func _draw_turret_charges() -> void:
	## Anneau de chargement du kit (Railgun, Scatter, Tesla) : dessiné à la
	## bouche pendant les dernières frames avant le tir, quand la tourelle tient
	## une cible. L'anneau grossit et s'opacifie avec l'avancement, avec une
	## pulsation déterministe ; le flash de bouche prend le relais au tir.
	if controller == null or controller.ship == null or not TURRET_KIT.usable():
		return
	var frames := float(controller.state.time_frames)
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module == null or not module.alive or module.gun == null:
			continue
		if not TURRET_KIT.is_kit_type(module.type_id):
			continue
		var cooldown := float(module.effective_cooldown_frames())
		var window := minf(KIT_CHARGE_FRAMES, maxf(4.0, cooldown * 0.5))
		if module.gun.target == null or float(module.current_delay) > window:
			continue
		var remaining := maxf(0.0, float(module.current_delay))
		var progress := clampf(1.0 - remaining / window, 0.0, 1.0)
		var key := TURRET_KIT.effect_key(module.type_id, "charge")
		var muzzle := module.gun.muzzle_position() - controller.camera
		var pulse := 0.82 + 0.18 * sin(frames * 0.35 + float(module.cell.x) * 0.9)
		var alpha := clampf((0.28 + 0.62 * progress) * pulse, 0.0, 1.0)
		TURRET_KIT.draw_effect(self, key, muzzle, module.gun.angle,
			0.68 + 0.32 * progress, alpha)


func _draw_projectiles() -> void:
	for value in controller.projectiles.projectiles:
		var projectile := value as GameProjectile
		if projectile == null:
			continue
		var screen := projectile.position - controller.camera
		if screen.x < -30 - backdrop_margin or screen.y < -30 \
				or screen.x > 850 + backdrop_margin or screen.y > 510:
			continue
		if projectile.kind == "laser_beam":
			# Faisceau cyan à trois épaisseurs : halo, corps et cœur blanc.
			# L'extrémité est la portée de l'arme, pas un projectile mobile.
			var direction := Vector2.RIGHT.rotated(projectile.rotation)
			var end := screen + direction * projectile.beam_length
			var pulse := 0.82 + 0.18 * sin(float(projectile.lifetime) * 0.7)
			var width := projectile.beam_width
			draw_line(screen, end, Color(0.12, 0.45, 1.0, 0.16 * pulse),
				width * 2.0, true)
			draw_line(screen, end, Color(0.25, 0.82, 1.0, 0.58 * pulse),
				width, true)
			draw_line(screen, end, Color(0.86, 1.0, 1.0, 0.95),
				maxf(2.0, width * 0.32), true)
			draw_circle(screen, 4.0 + width * 0.18,
				Color(0.62, 0.95, 1.0, 0.85), true, -1.0, true)
			draw_circle(end, 3.0, Color(0.55, 0.9, 1.0, 0.7), true, -1.0, true)
			continue
		if projectile.kind == "rail":
			# Railgun : trait bleu-blanc très fin, avec un halo et une traînée.
			var direction := Vector2.RIGHT.rotated(projectile.rotation)
			var tail := screen - direction * minf(projectile.rail_distance, 38.0 + projectile.level*1.35)
			draw_line(tail, screen, Color(0.12, 0.45, 1.0, 0.22), 10.0, true)
			draw_line(tail, screen, Color(0.35, 0.85, 1.0, 0.72), 4.0, true)
			draw_line(tail, screen, Color(0.92, 1.0, 1.0, 0.98), 1.6, true)
			# Tête du projectile : éclair cyan du kit pour le Railgun (60).
			var kit_head := int(projectile.owner_type) == 60 \
				and TURRET_KIT.draw_effect(self, "rail_projectile", screen,
					projectile.rotation, 1.0, projectile.alpha)
			if not kit_head:
				draw_circle(screen, 3.2, Color(0.78, 0.97, 1.0, 0.95), true, -1.0, true)
			continue
		if projectile.kind == "arc":
			# Tesla : éclair violet/cyan en zigzag entre la bouche et les cibles.
			var points: Array = projectile.arc_points
			if points.size() >= 2:
				var pulse := 0.7 + 0.3 * sin(float(projectile.lifetime) * 1.9)
				# L'orbe du projectile Tesla avance le long de l'éclair pendant
				# les 8 frames de l'arc (sinon l'explosion d'impact, dessinée
				# au-dessus, la cacherait entièrement sur la cible).
				var orb_wave := clampf(1.0 - float(projectile.arc_frames - 1) \
					/ float(GameProjectile.TESLA_ARC_FRAMES - 1), 0.0, 1.0)
				var segment_count := points.size() - 1
				for index in range(points.size() - 1):
					var from := (points[index] as Vector2) - controller.camera
					var to := (points[index + 1] as Vector2) - controller.camera
					var segment := to - from
					var normal := Vector2(-segment.y, segment.x).normalized()
					var mid := from + segment * 0.5 \
						+ normal * sin(float(projectile.lifetime) * 1.3 + float(index) * 2.1) * (4.0+0.27*projectile.level)
					draw_line(from, mid, Color(0.45, 0.25, 1.0, 0.22 * pulse), 9.0, true)
					draw_line(mid, to, Color(0.45, 0.25, 1.0, 0.22 * pulse), 9.0, true)
					draw_line(from, mid, Color(0.45, 0.85, 1.0, 0.78 * pulse), 3.0, true)
					draw_line(mid, to, Color(0.45, 0.85, 1.0, 0.78 * pulse), 3.0, true)
					draw_line(from, mid, Color(0.95, 0.98, 1.0, 0.95), 1.2, true)
					draw_line(mid, to, Color(0.95, 0.98, 1.0, 0.95), 1.2, true)
					# Orbe du projectile Tesla (62) : avance de la bouche vers la
					# cible, orienté sur le segment (la queue suit l'éclair).
					var orb_t := clampf(orb_wave * float(segment_count) - float(index),
						0.0, 1.0)
					var along := clampf(orb_t*2.0,0.0,2.0)
					var orb_at := from.lerp(mid,along) if along<=1.0 else mid.lerp(to,along-1.0)
					var kit_orb := int(projectile.owner_type) == 62 and orb_t>0.0 and orb_t<1.0 \
						and TURRET_KIT.draw_effect(self, "tesla_projectile", orb_at,
							segment.angle(), 0.85 + 0.25 * pulse,
							clampf(0.75 + 0.25 * pulse, 0.0, 1.0))
					if not kit_orb:
						draw_circle(to, 3.0, Color(0.8, 0.95, 1.0, 0.85 * pulse), true, -1.0, true)
			continue
		if projectile.kind == "rocket":
			_draw_missile(projectile,screen)
			continue
		if not projectile.is_enemy and _draw_player_bolt(projectile,screen):
			continue
		var texture := HangarAssets.texture(82,projectile_frame(projectile))
		if texture != null:
			var direction := Vector2.RIGHT.rotated(projectile.rotation)
			draw_line(screen-direction*(9.0+projectile.scale*6.0),screen,
				Color(1.0,0.45,0.35,0.26*projectile.alpha),2.6,true)
			var tint := Color(1,0.62,0.52,projectile.alpha) if projectile.is_enemy \
				else Color(1,1,1,projectile.alpha)
			_draw_texture_centered(texture,screen,projectile.rotation,
				Vector2(projectile.scale*projectile.stretch,projectile.scale),tint)


func _draw_player_bolt(p: GameProjectile, at: Vector2) -> bool:
	var slot := -1
	match p.owner_type:
		10: slot=0
		15: slot=1
		35: slot=2
		36: slot=3
		50: slot=4
		61: slot=9
		_: return false
	# Les cinq variantes avancées sont groupées par rang sur la même planche.
	if p.level>5 and slot!=1:
		var column := 4 if slot==9 else maxi(0,slot-1)
		slot = 10 + 5*clampi((p.level-6)/5,0,2) + column
	var sprite := EQUIPMENT.spark(slot)
	if sprite == null:
		return false
	var weight := clampf(0.57+p.level*0.017+sqrt(maxf(p.scale,0.0))*0.09,0.6,1.17)
	var size := Vector2(weight,weight)
	if p.bullet_type==1:
		# La queue du trait part exactement de la bouche à la première image.
		size.x=GameProjectile.laser_beam_half_length(p.scale,p.stretch)/25.0
	elif p.owner_type==36 and not controller.reduced_effects:
		size *= 1.0+sin(p.lifetime*0.44)*0.07
	elif p.owner_type==61:
		size *= 0.78
	_draw_texture_centered(sprite,at,p.rotation,size,Color(1,1,1,p.alpha))
	return true


func _draw_missile(p: GameProjectile, at: Vector2) -> void:
	# La même charge quitte le berceau. Allumage lié au départ, puis la flamme
	# suit la direction du corps et se raccourcit si le propulseur s'éteint.
	var missile := EQUIPMENT.texture(30,p.level,2)
	var lift := clampf(float(p.lifetime)/6.0,0.0,1.0)
	var size := lerpf(1.0,0.57+0.009*p.level,lift)*maxf(p.scale,0.0)
	var direction := Vector2.RIGHT.rotated(p.rotation)
	var tint := Color(1,1,1,p.alpha)
	if missile==null:
		var old := HangarAssets.rocket_art(p.level,true)
		_draw_texture_centered(old,at,p.rotation,Vector2.ONE*p.scale*HangarAssets.rocket_hd_factor(p.level),tint)
		return
	var length := size*(0.36+minf(0.22,p.velocity.length()*0.03))
	if not controller.reduced_effects:
		length *= 1.0+0.11*sin(p.lifetime*0.87)
	var tail := 17.0*(.90+float((p.level-1)/5)*.06)
	var flame := at-direction*(tail*size+length*22.0)
	_draw_texture_centered(EQUIPMENT.spark(8),flame,p.rotation,Vector2(length,size*0.72),tint)
	_draw_texture_centered(missile,at,p.rotation,Vector2.ONE*size,tint)


func _draw_effects() -> void:
	for value in controller.projectiles.effects:
		var effect := value as GameEffect
		if effect == null:
			continue
		var screen := effect.position - controller.camera
		var margin := 80.0
		if not effect.vfx.is_empty():
			# La feuille VFX est plus large que les anciens impacts : le
			# culling doit couvrir toute la cellule visible.
			margin = maxf(margin, VFX.cell_radius(effect.vfx) * effect.scale)
		if screen.x < -margin - backdrop_margin or screen.y < -margin \
				or screen.x > 820.0 + margin + backdrop_margin \
				or screen.y > 480.0 + margin:
			continue
		if effect.shot_family>0 and effect.kit_effect.is_empty():
			var intensity := clampf(effect.alpha,0.0,1.0)
			var power := clampf(0.38+effect.shot_level*0.016,0.4,0.92)
			var hue := EQUIPMENT.color(effect.shot_family,effect.shot_level)
			if controller.reduced_effects:
				power *= 0.68
			var flash_size := Vector2(power*(0.6+intensity*0.56),power*intensity)
			_draw_texture_centered(EQUIPMENT.spark(5),screen,effect.rotation,flash_size,
				Color(hue.lightened(0.24),intensity))
			continue
		if not effect.kit_effect.is_empty():
			# Effet partagé du kit (flash de bouche, explosion) : ancre fixée
			# par le manifeste, croissance et fondu pendant la vie.
			var progress := clampf(effect.life / maxf(effect.max_life, 0.001),
				0.0, 1.0)
			TURRET_KIT.draw_effect(self, effect.kit_effect, screen,
				effect.rotation, 1.0 + effect.kit_grow * progress, effect.alpha,
				effect.tint)
			continue
		if not effect.vfx.is_empty():
			_draw_vfx(effect, screen)
			continue
		var texture_id := effect.texture_id
		var frame := clampi(int(effect.frame), 0, effect.frame_count - 1)
		var texture := HangarAssets.texture(texture_id, frame)
		if texture == null:
			continue
		draw_set_transform(screen, effect.rotation,
			Vector2(effect.scale * effect.scale_x, effect.scale * effect.scale_y))
		draw_texture_rect(texture, _texture_rect(texture), false,
			Color(effect.tint.r, effect.tint.g, effect.tint.b,
				effect.alpha * effect.tint.a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_vfx(effect: GameEffect, screen: Vector2) -> void:
	var texture := VFX.sheet(effect.vfx)
	var cell := VFX.cell_size(effect.vfx)
	if texture == null or cell == Vector2.ZERO:
		return
	var source := VFX.frame_region(effect.vfx, int(effect.frame))
	draw_set_transform(screen, effect.rotation,
		Vector2(effect.scale * effect.scale_x, effect.scale * effect.scale_y))
	draw_texture_rect_region(texture, Rect2(-cell / 2.0, cell), source,
		Color(effect.tint.r, effect.tint.g, effect.tint.b,
			effect.alpha * effect.tint.a))


func _draw_debug_grid() -> void:
	var camera := controller.camera
	draw_rect(Rect2(0, 0, 820, 480), Color(0.1, 0.8, 0.5, 0.35), false, 1.0)
	draw_string(HangarAssets.font(), Vector2(8, 16),
		"dbg ship %.0f,%.0f cam %.0f,%.0f proj %d" % [
			controller.ship.position.x, controller.ship.position.y,
			camera.x, camera.y, controller.projectiles.projectiles.size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 1, 0.7))
