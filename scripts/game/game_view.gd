class_name GameView
extends "res://scripts/game/game_view_entities.gd"


## Vue du monde de jeu : composition de la scène et ordre de dessin.
##
## Le rendu est réparti dans `game_view_core.gd` (état et helpers),
## `game_view_world.gd` (décor) et `game_view_entities.gd` (entités).




func _draw() -> void:
	draw_rect(Rect2(-backdrop_margin, 0.0, _frame_width(), 480.0),
		Color("03060d"))
	if controller == null:
		return
	_draw_background()
	# Contraste constant derrière les projectiles, quelle que soit la nébuleuse.
	draw_rect(Rect2(-backdrop_margin, 0, _frame_width(), 480), Color("020e2559"))
	_draw_terrain()
	_draw_environment()
	_draw_boss_background()
	_draw_objective()
	_draw_ship_body()
	# Espions, aliens et parties du boss passent au-dessus de la coque ; la
	# pince et la barre de vie de la base restent dessinées ensuite, par-dessus
	# les ennemis. Les télégraphes des rôles viennent plus bas, au-dessus du
	# vaisseau et des boucliers, pour garder leurs traits lisibles.
	_draw_enemies()
	_draw_boss_taker()
	_draw_boss_health()
	_draw_laser_charges()
	_draw_turret_charges()
	# Le champ de force reste au-dessus de la coque, mais assez transparent
	# pour laisser lire les modules.
	_draw_shield_fields()
	_draw_support_wings()
	# GameplayScene.spawnResource ajoute chaque ressource à `mainLayer` après
	# le vaisseau : elles doivent donc passer au-dessus de la coque et des
	# modules, notamment pendant le tractage.
	_draw_resources()
	_draw_grabbers()
	# Taker.as ajoute la cible comme enfant de la pince : la ressource tenue
	# repasse au-dessus de l'art de la pince, sinon la moitié cachée par
	# l'anneau laisse un vide entre les mâchoires.
	_draw_resources(true)
	_draw_projectiles()
	_draw_special_waves()
	_draw_effects()
	_draw_alien_telegraphs(controller.camera)
	_draw_farm_boss_hazards()
	_draw_farm_boss_bar()
	_draw_danger_vignette()
	if show_debug:
		_draw_debug_grid()


func _draw_terrain() -> void:
	var terrain := controller.level.terrain
	if terrain == null:
		return
	var atlas_index := terrain_atlas_index(terrain)
	var atlas := terrain_atlas(terrain)
	if atlas == null:
		return
	var drawn_atlas: Texture2D = _variation_atlas(atlas)
	var tile_half := Vector2(TILE_DRAW / 2.0, TILE_DRAW / 2.0)
	var banks := int(atlas.get_meta("terrain_banks",1))
	var sector := terrain_tint(int(controller.state.level_number))
	var tile_tint := Color.WHITE.lerp(sector,0.24) if banks>1 else sector.darkened(0.32)
	var extended := backdrop_margin > 0.0
	var revision := terrain.render_revision
	# Les variantes d'autotile et les bords décoratifs ne dépendent que du
	# terrain : les tuiles non nulles sont mises à plat par colonne (lignes
	# triées et bornes de colonnes en tableaux compactés) une fois par
	# révision, puis chaque tuile est décalée par la caméra avec le même
	# appel `draw_texture_rect_region` et le même ordre qu'auparavant pour
	# garder un rendu identique au pixel près. Un creusement ou une
	# extension de la Faille incrémente `render_revision` et reconstruit
	# les listes.
	var tiles: Array = _terrain_draw_tiles
	var rows_flat: PackedInt32Array = _terrain_draw_rows
	var starts: PackedInt32Array = _terrain_draw_starts
	if _terrain_draw_terrain != terrain \
			or _terrain_draw_revision != revision \
			or _terrain_draw_extended != extended \
			or _terrain_draw_width != terrain.width \
			or _terrain_draw_height != terrain.height \
			or _terrain_draw_atlas_index != atlas_index \
			or _terrain_draw_atlas != drawn_atlas:
		var crop := terrain_atlas_crop(atlas_index)
		var frame_data: Array = []
		var cached: Variant = _terrain_frames_cache.get(atlas_index, null)
		if cached is Dictionary \
				and (cached as Dictionary).get("atlas", null) == atlas:
			frame_data = (cached as Dictionary)["frames"] as Array
		else:
			var frame_size := Vector2.ONE * (TERRAIN_TILE_SOURCE * terrain_atlas_zoom(atlas))
			var dest_scale := Vector2(TILE_DRAW / frame_size.x, TILE_DRAW / frame_size.y)
			var atlas_bounds := Rect2(Vector2.ZERO, atlas.get_size())
			for frame in range(16*banks):
				var source := terrain_source_rect(frame, frame_size, crop)
				var visible_source := source.intersection(atlas_bounds)
				if visible_source.size.x <= 0.0 or visible_source.size.y <= 0.0:
					frame_data.append(null)
					continue
				frame_data.append([visible_source, visible_source.size * dest_scale,
					(visible_source.position - source.position) * dest_scale])
			_terrain_frames_cache[atlas_index] = {"atlas": atlas, "frames": frame_data}
		tiles = []
		rows_flat = PackedInt32Array()
		starts = PackedInt32Array()
		var variant_rows := _terrain_variant_rows(terrain, extended)
		var variant_offset := TerrainGenerator.SIDE_PAD if extended else 0
		for cell_x in range(-variant_offset, terrain.width + variant_offset):
			var cache_x := cell_x + variant_offset
			var variants: PackedInt32Array = variant_rows[cache_x]
			var world_x := (float(cell_x) + 0.5) * CELL
			starts.append(tiles.size())
			for cell_y in range(terrain.height):
				var variant := int(variants[cell_y])
				if variant < 0 or variant >= 255:
					continue
				var frame := clampi(variant, 0, 15)
				# Les six régions partagent leur bord avec leurs voisines. Leur
				# position dépend du monde, jamais du défilement de la caméra.
				if banks==6:
					frame += 16*(posmod(cell_x,2)+2*posmod(cell_y,3))
				var info: Variant = frame_data[frame]
				if info == null:
					continue
				var tile := info as Array
				rows_flat.append(cell_y)
				tiles.append([Vector2(world_x, (float(cell_y) + 0.5) * CELL),
					tile[2] as Vector2, tile[1] as Vector2, tile[0] as Rect2])
		starts.append(tiles.size())
		_terrain_draw_terrain = terrain
		_terrain_draw_revision = revision
		_terrain_draw_extended = extended
		_terrain_draw_width = terrain.width
		_terrain_draw_height = terrain.height
		_terrain_draw_atlas_index = atlas_index
		_terrain_draw_atlas = drawn_atlas
		_terrain_draw_tiles = tiles
		_terrain_draw_rows = rows_flat
		_terrain_draw_starts = starts
	var camera := controller.camera
	var min_x := int(floor((camera.x - backdrop_margin) / CELL)) - 1
	var max_x := int(floor((camera.x + 820.0 + backdrop_margin) / CELL)) + 1
	if not extended:
		min_x = maxi(0, min_x)
		max_x = mini(terrain.width - 1, max_x)
	var min_y := maxi(0, int(floor(camera.y / CELL)) - 1)
	var max_y := mini(terrain.height - 1, int(floor((camera.y + 480.0) / CELL)) + 1)
	var column_offset := TerrainGenerator.SIDE_PAD if extended else 0
	var camera_x := camera.x
	var camera_y := camera.y
	var column_count := starts.size() - 1
	for cell_x in range(min_x, max_x + 1):
		var cache_x := cell_x + column_offset
		if cache_x < 0 or cache_x >= column_count:
			continue
		var start := starts[cache_x]
		var finish := starts[cache_x + 1]
		if start == finish:
			continue
		var index := start
		if finish - start > 16:
			var lo := start
			var hi := finish
			while lo < hi:
				var mid := (lo + hi) >> 1
				if rows_flat[mid] < min_y:
					lo = mid + 1
				else:
					hi = mid
			index = lo
		while index < finish:
			var cell_y := rows_flat[index]
			if cell_y > max_y:
				break
			if cell_y >= min_y:
				var tile := tiles[index] as Array
				var world_center := tile[0] as Vector2
				var center := Vector2(world_center.x - camera_x, world_center.y - camera_y)
				draw_texture_rect_region(drawn_atlas,
					Rect2(center - tile_half + (tile[1] as Vector2), tile[2] as Vector2),
					tile[3] as Rect2, tile_tint)
			index += 1


func _draw_farm_boss_hazards(canvas = null) -> void:
	var target = canvas if canvas != null else self
	## Avertissements des attaques de palier : le cercle se remplit pendant le
	## délai de garde, puis laisse une onde courte après l'impact. Aucun effet
	## texturé n'est créé ici : le budget du banc reste réservé aux explosions.
	var farm := controller.enemies.farm
	if farm == null:
		return
	var font := HangarAssets.font()
	var frames := float(controller.state.time_frames)
	for value in farm.boss_attacks:
		var attack: Variant = value
		if bool(attack.finished):
			continue
		var center: Vector2 = attack.center - controller.camera
		var radius: float = attack.radius
		if bool(attack.is_telegraphing()):
			var progress: float = attack.progress()
			var pulse := 0.5 + 0.5 * sin(frames * 0.28)
			target.draw_circle(center, radius,
				Color(1.0, 0.12, 0.06, 0.06 + progress * 0.12), true)
			target.draw_arc(center, radius, 0.0, TAU, 64,
				Color(1.0, 0.34, 0.18, 0.42 + progress * 0.35), 2.0, true)
			target.draw_arc(center, radius * (0.45 + progress * 0.45), -PI / 2.0,
				-PI / 2.0 + TAU * maxf(progress, 0.03), 48,
				Color(1.0, 0.72, 0.38, 0.55 + 0.3 * pulse), 3.0, true)
			# Quatre repères fixes : la zone dangereuse reste lisible même
			# quand le remplissage passe sous le vaisseau.
			for tick in range(4):
				var angle := float(tick) * PI / 2.0 + PI / 4.0
				var inner := center + Vector2(cos(angle), sin(angle)) * (radius - 5.0)
				var outer := center + Vector2(cos(angle), sin(angle)) * (radius + 5.0)
				target.draw_line(inner, outer, Color(1.0, 0.55, 0.3, 0.75), 2.0, true)
			var text_color := Color(1.0, 0.78, 0.52, 0.9)
			# Garde le nom de l'attaque dans l'écran, y compris pour une nova
			# centrée près du bord haut.
			var label_x := clampf(center.x - 80.0, 0.0, 660.0)
			var label_y := clampf(center.y - radius - 9.0, 54.0, 470.0)
			target.draw_string(font, Vector2(label_x, label_y),
				str(attack.label()), HORIZONTAL_ALIGNMENT_CENTER, 160.0, 10,
				text_color)
		else:
			var impact: float = attack.impact_progress()
			var alpha := maxf(0.0, 1.0 - impact)
			target.draw_circle(center, radius * (1.0 + impact * 0.28),
				Color(1.0, 0.52, 0.16, alpha * 0.42), false, 3.0, true)
			target.draw_circle(center, radius * 0.72 * (1.0 + impact * 0.15),
				Color(1.0, 0.78, 0.38, alpha * 0.22), true)


func _draw_farm_boss_bar(canvas = null) -> void:
	var target = canvas if canvas != null else self
	var farm := controller.enemies.farm
	if farm == null or farm.boss == null or not farm.boss.alive():
		return
	var boss := farm.boss
	var ratio := clampf(float(boss.hp) / float(maxi(1, boss.max_hp)), 0.0, 1.0)
	var font := HangarAssets.font()
	var width := 320.0
	var left := (820.0 - width) / 2.0
	# Bandeau sombre : le titre et les PV restent lisibles même quand le
	# boss passe derrière eux.
	target.draw_rect(Rect2(left - 8.0, 4.0, width + 16.0, 44.0),
		Color(0.02, 0.03, 0.05, 0.62), true)
	target.draw_string(font, Vector2(left, 16.0),
		DataStore.get_text("UI_FARM_BOSS_BAR", "default") % farm.wave,
		HORIZONTAL_ALIGNMENT_CENTER, width, 10, Color(1.0, 0.66, 0.5, 0.95))
	target.draw_rect(Rect2(left, 21.0, width, 9.0), Color(0.02, 0.03, 0.05, 0.88), true)
	target.draw_rect(Rect2(left, 21.0, width * ratio, 9.0),
		Color(0.92, 0.24, 0.16, 0.96), true)
	target.draw_rect(Rect2(left, 21.0, width, 9.0), Color(1.0, 0.58, 0.38, 0.5), false, 1.0)
	target.draw_string(font, Vector2(left, 42.0),
		DataStore.get_text("UI_FARM_BOSS_HP", "default") % [boss.hp, boss.max_hp],
		HORIZONTAL_ALIGNMENT_CENTER, width, 8, Color(1.0, 0.78, 0.66, 0.8))
