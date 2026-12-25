extends "res://scripts/game/game_asset_hud_tests.gd"
## Kit lance-roquettes, art des armes et pilote de l'ancien `_test_assets`.
## Les contrôles restent dans des sous-fonctions, pour garder un seul cas.


func _test_assets() -> void:
	_start("nebuleuses de fond")
	_check("dix nebuleuses fournies", HangarAssets.NEBULA_PATHS.size() == 10,
		str(HangarAssets.NEBULA_PATHS.size()))
	var unique_paths: Dictionary = {}
	var paths_unique := true
	for neb_path in HangarAssets.NEBULA_PATHS:
		if unique_paths.has(neb_path):
			paths_unique = false
		unique_paths[neb_path] = true
	_check("chaque nebula a son propre fichier", paths_unique)
	var stable := true
	var covered: Dictionary = {}
	for level_value in range(128):
		var index_value := HangarAssets.nebula_index(level_value)
		if index_value < 0 or index_value >= HangarAssets.NEBULA_PATHS.size():
			stable = false
			continue
		covered[index_value] = true
		# Le même niveau doit toujours désigner la même nébuleuse.
		if HangarAssets.nebula_index(level_value) != level_value % HangarAssets.NEBULA_PATHS.size():
			stable = false
	_check("une nebula par niveau sur toute la campagne", stable,
		"%d des dix images utilisées sur 128 niveaux" % covered.size())
	_check("tuile seamless carree", HangarAssets.NEBULA_TILE_SIZE == 512.0,
		str(HangarAssets.NEBULA_TILE_SIZE))
	_end()
	_start("ressources graphiques de partie")
	_check_game_hud_assets()
	_check_game_module_art()
	_check_game_rocket_assets()
	_check_game_weapon_art()
	_end()


func _check_game_rocket_assets() -> void:
	var rocket_module := catalog.make_module(30, 2)
	var rocket_layers := HangarAssets.module_layers(rocket_module, rocket_module.level)
	var rocket_module_texture := HangarAssets.rocket_module_art(2)
	var rocket_module_size := HangarAssets.rocket_module_size(2)
	var rocket_projectile_texture := HangarAssets.rocket_art(2, false)
	var rocket_base_texture := HangarAssets.rocket_base_art(2)
	var rocket_layer_found := false
	for value in rocket_layers:
		var layer := value as Dictionary
		var layer_texture := layer.get("texture", null) as Texture2D
		if (rocket_module_texture != null and layer_texture != null
				and layer_texture.get_image().get_data() == rocket_module_texture.get_image().get_data()):
			rocket_layer_found = true
	_check("roquette chargée sur le module", rocket_layer_found)
	var rocket_source := HangarAssets.rocket_module_source_size(2)
	var rocket_drawn := Vector2(HangarAssets.rocket_module_size(2))
	_check("roquette du module en haute résolution",
		rocket_source.x > float(HangarAssets.rocket_module_width())
		and rocket_module_texture.get_size() == rocket_source
		and is_equal_approx(
			rocket_source.x * HangarAssets.rocket_module_draw_scale(2).x,
			rocket_drawn.x),
		"source %s / dessiné %s" % [rocket_source, rocket_drawn])
	var turret_layer := rocket_layers[1] as Dictionary if rocket_layers.size() > 1 else {}
	var rocket_child_layer := rocket_layers[2] as Dictionary if rocket_layers.size() > 2 else {}
	var rocket_base_under: bool = rocket_layers.size() == 4 \
		and rocket_base_texture != null \
		and (rocket_layers[0] as Dictionary).get("texture", null) != rocket_base_texture \
		and (rocket_layers[1] as Dictionary).get("texture", null) == rocket_base_texture \
		and bool(turret_layer.get("weapon", false)) \
		and not bool(turret_layer.get("rocket", false)) \
		and bool(rocket_child_layer.get("rocket", false))
	_check("base, boîtier-tourelle sous la roquette", rocket_base_under,
		"%d couches" % rocket_layers.size())
	var housing_size := Vector2(HangarAssets.ROCKET_BASE_TEXTURE_SIZE)
	_check("boîtier de roquette contenu dans la base",
		rocket_base_texture != null
		and rocket_base_texture.get_size() == housing_size
		and housing_size == Vector2(32, 30)
		and HangarAssets.rocket_module_width() == 30,
		"%s / attendu %s" % [
			rocket_base_texture.get_size() if rocket_base_texture != null else "aucun",
			housing_size])
	# La texture est haute résolution : la taille à l'écran vient de
	# rocket_module_draw_scale, pas d'un resize au chargement.
	var rocket_expected_height := 0
	if rocket_projectile_texture != null and rocket_projectile_texture.get_size().x > 0.0:
		rocket_expected_height = int(round(
			float(HangarAssets.rocket_module_width())
			* rocket_projectile_texture.get_size().y
			/ rocket_projectile_texture.get_size().x))
	_check("roquette chargée dans le boîtier à l'échelle du module",
		rocket_module_texture != null and rocket_projectile_texture != null
		and rocket_module_texture.get_size() == HangarAssets.rocket_module_source_size(2)
		and rocket_module_size == Vector2(HangarAssets.rocket_module_width(),
			rocket_expected_height)
		and rocket_module_size.x <= housing_size.x
		and rocket_module_size.y <= housing_size.y
		and rocket_module_size.x >= housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO
		and rocket_child_layer.has("offset")
		and rocket_child_layer.get("offset") == Vector2.ZERO
		and is_equal_approx(
			rocket_module_texture.get_size().x * HangarAssets.rocket_module_draw_scale(2).x,
			rocket_module_size.x)
		and rocket_projectile_texture.get_width() > 64.0
		and rocket_projectile_texture.get_size().x == rocket_module_texture.get_size().x,
		"%s / %s / boîtier %s" % [
			rocket_module_texture.get_size() if rocket_module_texture != null else "aucune",
			rocket_projectile_texture.get_size() if rocket_projectile_texture != null else "aucune",
			housing_size])
	var supplied_module_texture := HangarAssets.rocket_module_art(1)
	var supplied_module_size := HangarAssets.rocket_module_size(1)
	var supplied_projectile_texture := HangarAssets.rocket_art(1, false)
	_check("roquette chargée niveau 1 dans le boîtier",
		supplied_module_texture != null and supplied_projectile_texture != null
		and supplied_module_texture.get_size() == HangarAssets.rocket_module_source_size(1)
		and supplied_module_size == Vector2(HangarAssets.rocket_module_width(), 7)
		and supplied_module_size.x <= housing_size.x
		and supplied_module_size.y <= housing_size.y
		and supplied_module_size.x >= housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO
		and is_equal_approx(
			supplied_module_texture.get_size().x * HangarAssets.rocket_module_draw_scale(1).x,
			supplied_module_size.x)
		and supplied_projectile_texture.get_width() > 64.0,
		"%s / %s" % [
			supplied_module_texture.get_size() if supplied_module_texture != null else "aucune",
			supplied_projectile_texture.get_size() if supplied_projectile_texture != null else "aucune"])
	var rocket_levels_ok := true
	var rocket_levels_report := ""
	var rocket_composition_ok := true
	for level in range(1, 21):
		var module_texture := HangarAssets.rocket_module_art(level)
		var module_size := HangarAssets.rocket_module_size(level)
		var full_texture := HangarAssets.rocket_art(level, false)
		var expected_height := 0
		if full_texture != null and full_texture.get_size().x > 0.0:
			expected_height = int(round(
				float(HangarAssets.rocket_module_width())
				* full_texture.get_size().y / full_texture.get_size().x))
		if module_texture == null or full_texture == null \
				or module_texture.get_size() != HangarAssets.rocket_module_source_size(level) \
				or not is_equal_approx(module_size.x,
					float(HangarAssets.rocket_module_width())) \
				or int(module_size.y) != expected_height \
				or module_size.x > housing_size.x \
				or module_size.y > housing_size.y \
				or module_size.x < housing_size.x * HangarAssets.ROCKET_MODULE_MIN_WIDTH_RATIO:
			rocket_levels_ok = false
			rocket_levels_report += "%d:%s/%s " % [level,
				module_texture.get_size() if module_texture != null else "aucune",
				full_texture.get_size() if full_texture != null else "aucune"]
		var level_module := catalog.make_module(30, level)
		var level_layers := HangarAssets.module_layers(level_module, level)
		var level_weapons := 0
		var level_rockets := 0
		for layer_value in level_layers:
			var layer := layer_value as Dictionary
			if bool(layer.get("rocket", false)):
				level_rockets += 1
			elif bool(layer.get("weapon", false)):
				level_weapons += 1
		if level_layers.size() != 4 or level_weapons != 1 or level_rockets != 1:
			rocket_composition_ok = false
			rocket_levels_report += "composition %d:%d (%d arme, %d roquette) " % [
				level, level_layers.size(), level_weapons, level_rockets]
	_check("roquettes de module tenues dans le boîtier aux niveaux 1 à 20",
		rocket_levels_ok, rocket_levels_report)
	_check("base + boîtier-tourelle + roquette + PV aux niveaux 1 à 20",
		rocket_composition_ok, rocket_levels_report)
	var rocket_hd_ok := true
	var rocket_hd_report := ""
	var rocket_hd_hashes: Dictionary = {}
	for level in range(1, 21):
		var hd_texture := HangarAssets.rocket_module_art(level)
		if hd_texture == null or hd_texture.get_width() <= 64:
			rocket_hd_ok = false
			rocket_hd_report += "%d:%s " % [level,
				hd_texture.get_size() if hd_texture != null else "aucune"]
			continue
		var image_hash := hash(hd_texture.get_image().get_data())
		if rocket_hd_hashes.has(image_hash):
			rocket_hd_ok = false
			rocket_hd_report += "%d=identique(%d) " % [level, rocket_hd_hashes[image_hash]]
		rocket_hd_hashes[image_hash] = level
	_check("roquettes HD fournies pour les niveaux 1 à 20", rocket_hd_ok,
		rocket_hd_report)
	var rocket_base_hd_ok := true
	var rocket_base_hd_report := ""
	var rocket_base_hashes: Dictionary = {}
	for level in range(1, 21):
		var rocket_base_tex := HangarAssets.rocket_base_art(level)
		if rocket_base_tex == null or rocket_base_tex.get_size() != housing_size:
			rocket_base_hd_ok = false
			rocket_base_hd_report += "%d:%s " % [level,
				rocket_base_tex.get_size() if rocket_base_tex != null else "aucune"]
			continue
		var rocket_base_hash := hash(rocket_base_tex.get_image().get_data())
		if rocket_base_hashes.has(rocket_base_hash):
			rocket_base_hd_ok = false
			rocket_base_hd_report += "%d=identique(%d) " % [level, rocket_base_hashes[rocket_base_hash]]
		rocket_base_hashes[rocket_base_hash] = level
	_check("boîtiers de roquette HD distincts aux niveaux 1 à 20", rocket_base_hd_ok,
		rocket_base_hd_report)
	var base_clamped := HangarAssets.rocket_base_art(21)
	var base_level20 := HangarAssets.rocket_base_art(20)
	_check("boîtier de roquette au-delà du niveau 20 : niveau 20 réutilisé",
		base_clamped != null and base_level20 != null
		and base_clamped.get_image().get_data() == base_level20.get_image().get_data())
	var rocket_clamped := HangarAssets.rocket_art(21, false)
	var rocket_level20 := HangarAssets.rocket_art(20, false)
	_check("roquette HD au-delà du niveau 20 : niveau 20 réutilisé",
		rocket_clamped != null and rocket_level20 != null
		and rocket_clamped.get_image().get_data() == rocket_level20.get_image().get_data())
	var rocket_flame := HangarAssets.rocket_flame_art()
	_check("flamme HD des roquettes niveaux 2 à 20",
		rocket_flame != null and rocket_flame.get_size() == Vector2(512, 256)
		and not HangarAssets.rocket_has_flame(1)
		and HangarAssets.rocket_has_flame(2)
		and HangarAssets.rocket_has_flame(10)
		and HangarAssets.rocket_has_flame(20),
		"%s" % (rocket_flame.get_size() if rocket_flame != null else "aucune"))
	var flame_visual_ok := false
	var flame_visual_report := "aucune"
	if rocket_flame != null:
		var rocket_flame_image := rocket_flame.get_image()
		var flame_width := rocket_flame_image.get_width()
		var flame_height := rocket_flame_image.get_height()
		var flame_opaque := 0
		var flame_blue := 0
		var flame_white := 0
		for y in range(0, flame_height, 3):
			for x in range(0, flame_width, 3):
				var flame_color := rocket_flame_image.get_pixel(x, y)
				if flame_color.a <= 0.5:
					continue
				flame_opaque += 1
				if flame_color.b > flame_color.r + 0.157 and flame_color.b > flame_color.g + 0.04:
					flame_blue += 1
				if flame_color.r > 0.78 and flame_color.g > 0.78 and flame_color.b > 0.78:
					flame_white += 1
		flame_visual_ok = flame_opaque > 0 \
			and float(flame_blue) / float(flame_opaque) > 0.4 and flame_white > 0
		flame_visual_report = "opaque=%d bleu=%d blanc=%d" % [
			flame_opaque, flame_blue, flame_white]
	_check("flamme HD bleue avec cœur clair", flame_visual_ok, flame_visual_report)
	var rocket_visual_ok := true
	var rocket_visual_report := ""
	for level in range(1, 21):
		var rocket_visual_texture := HangarAssets.rocket_module_art(level)
		if rocket_visual_texture == null:
			rocket_visual_ok = false
			rocket_visual_report += "%d:nulle " % level
			continue
		var rocket_visual_image := rocket_visual_texture.get_image()
		var rocket_visual_width := rocket_visual_image.get_width()
		var rocket_visual_height := rocket_visual_image.get_height()
		if rocket_visual_width <= 0 or rocket_visual_height <= 0:
			rocket_visual_ok = false
			rocket_visual_report += "%d:vide " % level
			continue
		var corners_clear: bool = rocket_visual_image.get_pixel(0, 0).a == 0.0 \
			and rocket_visual_image.get_pixel(rocket_visual_width - 1, 0).a == 0.0 \
			and rocket_visual_image.get_pixel(0, rocket_visual_height - 1).a == 0.0 \
			and rocket_visual_image.get_pixel(rocket_visual_width - 1, rocket_visual_height - 1).a == 0.0
		var silhouette_ok: bool = rocket_visual_width >= 860 and rocket_visual_width <= 990 \
			and rocket_visual_height >= 180 and rocket_visual_height <= 340
		var center_opaque := 0
		var center_red := 0
		var nose_opaque := 0
		var nose_red := 0
		for y in range(0, rocket_visual_height, 2):
			for x in range(0, rocket_visual_width, 2):
				var c := rocket_visual_image.get_pixel(x, y)
				if c.a <= 0.5:
					continue
				var fx := float(x) / float(rocket_visual_width)
				var fy := absf(float(y) - float(rocket_visual_height) * 0.5)
				var is_red: bool = c.r > c.g + 0.12 and c.r > c.b + 0.12 and c.r > 0.35
				if fx >= 0.30 and fx <= 0.68 and fy <= float(rocket_visual_height) * 0.22:
					center_opaque += 1
					if is_red:
						center_red += 1
				if fx >= 0.58 and fx <= 0.82 and fy <= float(rocket_visual_height) * 0.30:
					nose_opaque += 1
					if is_red:
						nose_red += 1
		var rocket_palette := _rocket_hd_palette_counts(rocket_visual_image,
			Rect2i(0, 0, rocket_visual_width, rocket_visual_height), 2)
		var safe_total := float(maxi(1, int(rocket_palette["total"])))
		var red_center_ratio := float(center_red) / float(maxi(1, center_opaque))
		var red_nose_ratio := float(nose_red) / float(maxi(1, nose_opaque))
		var orange_ratio := float(rocket_palette["orange"]) / safe_total
		var cyan_ratio := float(rocket_palette["cyan"]) / safe_total
		var gold_ratio := float(rocket_palette["gold"]) / safe_total
		var steel_ratio := float(rocket_palette["steel"]) / safe_total
		var palette_ok := false
		if level <= 7:
			palette_ok = orange_ratio >= 0.08 and cyan_ratio <= 0.01 and gold_ratio <= 0.02
		elif level <= 14:
			palette_ok = cyan_ratio >= 0.045 and gold_ratio <= 0.03 and orange_ratio <= 0.07
		else:
			palette_ok = gold_ratio >= 0.045 and cyan_ratio >= 0.025 \
				and orange_ratio <= 0.06 and steel_ratio >= 0.22
		if not corners_clear or not silhouette_ok or not palette_ok \
				or red_center_ratio < 0.24 or red_nose_ratio < 0.30 or steel_ratio < 0.14:
			rocket_visual_ok = false
			rocket_visual_report += "%d:coins=%s taille=%dx%d rouge=%.2f/%.2f orange=%.3f cyan=%.3f or=%.3f acier=%.3f " % [
				level, corners_clear, rocket_visual_width, rocket_visual_height,
				red_center_ratio, red_nose_ratio, orange_ratio, cyan_ratio,
				gold_ratio, steel_ratio]
	_check("roquettes HD 1 à 20 : ogive rouge, paliers orange/cyan/or, contours bleu nuit, coins vides",
		rocket_visual_ok, rocket_visual_report)
	var rocket_source_ok := true
	var rocket_source_report := ""
	var rocket_raw_hashes: Dictionary = {}
	for level in range(1, 21):
		var raw_rocket := HangarAssets._override_image(
			HangarAssets.ROCKET_LEVEL_PATH % level, false, false)
		if raw_rocket == null or raw_rocket.get_size() != Vector2i(1024, 1024):
			rocket_source_ok = false
			rocket_source_report += "%d:source " % level
			continue
		var raw_used := raw_rocket.get_used_rect()
		var raw_clear: bool = raw_rocket.get_pixel(0, 0).a == 0.0 \
			and raw_rocket.get_pixel(1023, 0).a == 0.0 \
			and raw_rocket.get_pixel(0, 1023).a == 0.0 \
			and raw_rocket.get_pixel(1023, 1023).a == 0.0
		var raw_margin: bool = raw_used.position.x >= 20 and raw_used.position.y >= 20 \
			and raw_used.end.x <= 1004 and raw_used.end.y <= 1004
		var raw_hash := hash(raw_rocket.get_data())
		if not raw_clear or not raw_margin or rocket_raw_hashes.has(raw_hash):
			rocket_source_ok = false
			rocket_source_report += "%d:coins=%s marge=%s doublon=%s " % [
				level, raw_clear, raw_margin, rocket_raw_hashes.has(raw_hash)]
		rocket_raw_hashes[raw_hash] = level
	_check("sources roquettes 1024 × 1024 : 20 images uniques, coins vides, aucune coupe",
		rocket_source_ok, rocket_source_report)
	var base_visual_ok := true
	var base_visual_report := ""
	for level in range(1, 21):
		var visual_base_tex := HangarAssets.rocket_base_art(level)
		if visual_base_tex == null or visual_base_tex.get_size() != housing_size:
			base_visual_ok = false
			base_visual_report += "%d:taille " % level
			continue
		var base_visual_image := visual_base_tex.get_image()
		base_visual_image.convert(Image.FORMAT_RGBA8)
		var bw := base_visual_image.get_width()
		var bh := base_visual_image.get_height()
		var corners_clear: bool = base_visual_image.get_pixel(0, 0).a <= 0.1 \
			and base_visual_image.get_pixel(bw - 1, 0).a <= 0.1 \
			and base_visual_image.get_pixel(0, bh - 1).a <= 0.1 \
			and base_visual_image.get_pixel(bw - 1, bh - 1).a <= 0.1
		var bed := base_visual_image.get_pixel(16, 15)
		var bed_ok: bool = bed.a > 0.9 and bed.r < 0.20 and bed.g < 0.30 \
			and bed.b < 0.40 and bed.b > bed.r
		var rail := base_visual_image.get_pixel(16, 2)
		var rail_ok: bool = rail.a > 0.9 and rail.b > rail.r + 0.03 \
			and rail.b > rail.g and rail.r + rail.g + rail.b > 0.6
		var raw_base := HangarAssets._override_image(
			HangarAssets.ROCKET_BASE_OVERRIDE_PATH if level == 1 \
			else HangarAssets.ROCKET_BASE_LEVEL_PATH % level, false, false)
		var raw_ok := raw_base != null and raw_base.get_size() == Vector2i(1024, 1024)
		var raw_clear := false
		var raw_ratio_ok := false
		var palette_ok := false
		if raw_ok:
			var raw_used := raw_base.get_used_rect()
			raw_clear = raw_base.get_pixel(0, 0).a == 0.0 \
				and raw_base.get_pixel(1023, 0).a == 0.0 \
				and raw_base.get_pixel(0, 1023).a == 0.0 \
				and raw_base.get_pixel(1023, 1023).a == 0.0 \
				and raw_used.position.x >= 20 and raw_used.position.y >= 20 \
				and raw_used.end.x <= 1004 and raw_used.end.y <= 1004
			var raw_ratio := float(raw_used.size.y) / float(maxi(1, raw_used.size.x))
			raw_ratio_ok = raw_ratio >= 0.90 and raw_ratio <= 0.96
			var base_palette := _rocket_hd_palette_counts(raw_base, raw_used, 4)
			var total := float(maxi(1, int(base_palette["total"])))
			var orange_ratio := float(base_palette["orange"]) / total
			var cyan_ratio := float(base_palette["cyan"]) / total
			var gold_ratio := float(base_palette["gold"]) / total
			var steel_ratio := float(base_palette["steel"]) / total
			if level <= 7:
				palette_ok = orange_ratio >= 0.04 and cyan_ratio <= 0.001 \
					and gold_ratio <= 0.005 and steel_ratio >= 0.50
			elif level <= 14:
				palette_ok = cyan_ratio >= 0.04 and orange_ratio <= 0.001 \
					and gold_ratio <= 0.005 and steel_ratio >= 0.50
			else:
				palette_ok = gold_ratio >= 0.025 and cyan_ratio >= 0.005 \
					and orange_ratio <= 0.01 and steel_ratio >= 0.50
			if not palette_ok:
				base_visual_report += "%d:orange=%.3f cyan=%.3f or=%.3f acier=%.3f " % [
					level, orange_ratio, cyan_ratio, gold_ratio, steel_ratio]
		if not corners_clear or not bed_ok or not rail_ok or not raw_ok \
				or not raw_clear or not raw_ratio_ok or not palette_ok:
			base_visual_ok = false
			base_visual_report += "%d:coins=%s lit=%s rail=%s brut=%s marge=%s ratio=%s " % [
				level, corners_clear, bed_ok, rail_ok, raw_ok, raw_clear, raw_ratio_ok]
	_check("boîtiers HD 1 à 20 : berceau à rails, canal sombre, paliers orange/cyan/or, sources 1024 × 1024",
		base_visual_ok, base_visual_report)
	# Chaque ancre de la table est confrontée au PNG source : première colonne
	# contenant un pixel opaque (alpha > 0,5) dans la boîte recadrée. La table
	# reste fixe au premier tir, mais un écart avec l'image fait échouer le test.
	var tail_anchor_ok := HangarAssets.ROCKET_TAIL_ANCHORS.size() == 20
	var tail_anchor_report := ""
	for level in range(1, 21):
		var tail_anchor := HangarAssets.rocket_tail_anchor(level)
		var anchor_source := HangarAssets._override_image(
			HangarAssets.ROCKET_LEVEL_PATH % level, false, false)
		var measured_anchor := -1
		if anchor_source != null:
			var anchor_used := anchor_source.get_used_rect()
			for x in range(anchor_used.position.x, anchor_used.end.x):
				var column_opaque := false
				for y in range(anchor_used.position.y, anchor_used.end.y):
					if anchor_source.get_pixel(x, y).a > 0.5:
						column_opaque = true
						break
				if column_opaque:
					measured_anchor = x - anchor_used.position.x
					break
		if measured_anchor < 0 or not is_equal_approx(tail_anchor, float(measured_anchor)) \
				or not is_equal_approx(tail_anchor, 3.0):
			tail_anchor_ok = false
			tail_anchor_report += "%d:table=%.1f mesure=%d " % [level, tail_anchor, measured_anchor]
	_check("ancrage de flamme sur la tuyère réelle (20 niveaux)", tail_anchor_ok,
		tail_anchor_report)
	_check("ancrage de flamme borné au niveau 20",
		is_equal_approx(HangarAssets.rocket_tail_anchor(21),
			HangarAssets.rocket_tail_anchor(20)))
	var static_rocket := HangarAssets.texture(50, (2 - 1) * 2)
	_check("roquette détachée de la texture fixe", static_rocket != null
		and rocket_module_texture != null
		and static_rocket.get_image().get_data() != rocket_module_texture.get_image().get_data())
	# Au repos, la pince reste fixe au module ; le câble n'est dessiné que


func _check_game_weapon_art() -> void:
	## `rocket_flame` servait aux deux parties de l'ancien cas.
	var rocket_flame := HangarAssets.rocket_flame_art()
	# lorsqu'une ressource est tractée (couche `grabber` + texture 109).
	var grabber := catalog.make_module(25, 1)
	var grabber_layers := HangarAssets.module_layers(grabber, grabber.level)
	var claw_texture: Texture2D = null
	for value in grabber_layers:
		var layer := value as Dictionary
		if bool(layer.get("grabber", false)):
			claw_texture = layer.get("texture", null)
	_check("pince du grappin au repos", claw_texture != null)
	_check("fil du grappin disponible", HangarAssets.grabber_wire() != null)
	# Rocket.frame = (niveau - 1) * 2 + 1 : le projectile utilise le PNG HD du
	# niveau ; la flamme des niveaux 2 à 10 est un calque séparé.
	var rocket_art := HangarAssets.rocket_art(3, true)
	var rocket_body := HangarAssets.rocket_art(3, false)
	_check("roquette HD avec flamme séparée", rocket_art != null and rocket_body != null
		and rocket_flame != null
		and rocket_art.get_image().get_data() == rocket_body.get_image().get_data()
		and HangarAssets.rocket_has_flame(3)
		and not HangarAssets.rocket_has_flame(1))
	var rocket_controller := _controller(_catalog_state())
	var rocket_owner := _module_of_type(rocket_controller, 30)
	_check("module roquette en jeu", rocket_owner != null)
	if rocket_owner != null:
		_check("roquette chargée visible au repos", rocket_owner.loaded_rocket_visible())
		rocket_controller.debug_activate_objective()
		rocket_owner.gun.target = rocket_controller.objective
		rocket_owner.gun.angle = -PI / 2.0
		rocket_owner.current_delay = 0
		rocket_owner.current_bullet = 1
		rocket_controller.weapons._shoot(rocket_owner)
		_check("roquette chargée cachée au tir", not rocket_owner.loaded_rocket_visible(),
			"délai %d" % rocket_owner.current_delay)
		rocket_owner.current_delay = int(rocket_owner.delay / 2.0)
		_check("roquette chargée cachée à mi-recharge",
			not rocket_owner.loaded_rocket_visible())
		rocket_owner.current_delay = int(rocket_owner.delay / 2.0) - 1
		_check("roquette chargée réaffichée après mi-recharge",
			rocket_owner.loaded_rocket_visible())
		rocket_owner.current_delay = 0
		var rocket_projectile := GameProjectile.new()
		rocket_projectile.setup_rocket(Vector2.ZERO, 0.0, 6, 3, null, rocket_owner,
			Vector2(800, 600))
		_check("roquette non redimensionnée", is_equal_approx(rocket_projectile.scale, 1.0))
	# Gun.fire : `fire.frame = module.bulletType` sur les deux images de 87.
	_check("feu de bouche pair", is_zero_approx(GameEffect.create_muzzle(
		Vector2.ZERO, 0.0, 5, 2).frame))
	_check("feu de bouche impair", is_equal_approx(GameEffect.create_muzzle(
		Vector2.ZERO, 0.0, 5, 3).frame, 1.0))
	# generateGun met l'enfant `body` à l'échelle autour de son point
	# d'enregistrement (32,32) : l'art du canon reste centré dans la texture à
	# tous les niveaux. Sinon le canon dérive de 9,6 px au niveau 5 et le point
	# de sortie tombe à côté : le feu de bouche flotte devant la tourelle.
	# `shootPoint = right - width / 2` sur le canon dessiné ; avant le correctif
	# d'ancrage, le niveau 5 donnait 31 px (bord de la texture), hors de l'art.
	var laser_gun_l5: Dictionary = {}
	for level in [1, 5, 11]:
		var gun := TextureGenerator.generate_gun(39, 7960, level)
		var gun_image: Image = gun.get("image", null)
		_check("canon laser niveau %d généré" % level, gun_image != null)
		if gun_image == null:
			continue
		_check("point de sortie du canon laser niveau %d" % level,
			is_equal_approx(float(gun.get("shootPoint", -1.0)),
				{1: 13.0, 5: 16.0, 11: 21.0}[level]),
			str(gun.get("shootPoint", "aucun")))
		if level > 1:
			# À faible échelle l'art dissymétrique ne distingue pas les deux
			# ancrages (centre de bbox 30,0 après correctif contre 31,9 avant) ;
			# les niveaux élevés, eux, sont sans ambiguïté (37,5 avant au 5).
			var bounds := _opaque_bounds(gun_image)
			var centre := bounds.get_center()
			var target := Vector2(gun_image.get_width(), gun_image.get_height()) / 2.0
			_check("canon laser niveau %d centré" % level,
				absf(centre.x - target.x) <= 3.0 and absf(centre.y - target.y) <= 3.0,
				"%s vs %s" % [centre, target])
		if level == 5:
			laser_gun_l5 = gun
	if not laser_gun_l5.is_empty():
		var laser_image: Image = laser_gun_l5.get("image")
		var laser_bounds := _opaque_bounds(laser_image)
		# Le feu de bouche doit rester posé sur l'art dessiné, pas au-delà du
		# bord de la texture.
		var muzzle_x := float(laser_image.get_width()) / 2.0 \
			+ float(laser_gun_l5.get("shootPoint", 0.0))
		_check("feu de bouche sur le canon (niveau 5)",
			muzzle_x <= laser_bounds.end.x - 2.0 and muzzle_x >= laser_bounds.get_center().x,
			"feu %.1f, art %.1f..%.1f" % [muzzle_x, laser_bounds.position.x,
				laser_bounds.end.x])
	# La roquette suit la même règle de mise à l'échelle (`body` en 31,16).
	var rockets := 0
	for level in [1, 5, 11, 20]:
		var rocket_texture := HangarAssets.rocket_art(level, false)
		if rocket_texture != null and rocket_texture.get_width() > 64:
			rockets += 1
	_check("roquettes HD aux niveaux 1/5/11/20", rockets == 4, str(rockets))
	var game_font := HangarAssets.font()
	## `HangarAssets.font()` retombe sur la police système si l'import manque :
	## vérifier la ressource réelle, sinon le test des accents passerait à tort.
	_check("police Days One importée", game_font is FontFile
		and str(game_font.resource_path).ends_with("DaysOne-Regular.ttf"),
		str(game_font.resource_path) if game_font != null else "absente")
	var missing := ""
	if game_font != null:
		for c in ["é", "È", "ç", "œ", "à", "ô", "î", "ù", "«", "»", "…", "–", "’"]:
			if not game_font.has_char(c.unicode_at(0)):
				missing += c
	_check("police avec accents français", game_font != null and missing.is_empty(),
		"manquants : %s" % missing)
	var atlas := HangarAssets.texture(26)
	if atlas != null:
		_check("atlas de terrain 8 x 2", atlas.get_width() >= 500 and atlas.get_height() >= 128,
			"%dx%d" % [atlas.get_width(), atlas.get_height()])
