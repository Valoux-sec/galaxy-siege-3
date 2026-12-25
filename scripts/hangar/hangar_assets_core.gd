extends "res://scripts/hangar/hangar_assets_state.gd"


static func flame_scale_x(frame: float) -> float:
	return _flame_key(FLAME_SCALE_KEYS, frame)


static func flame_offset(scale_x: float) -> float:
	## Distance entre le centre de la plaque et celui de la flamme pour que le
	## bord visible de la flamme touche la plaque : plus elle se rétracte, plus
	## elle se rapproche de la buse au lieu de rétrécir sur place.
	return FLAME_PLATE_HALF + FLAME_ART_HALF * scale_x


static func flame_center_x(scale_x: float) -> float:
	## Centre de la flamme sur l'axe de poussée, par rapport au centre du
	## module : son bord visible reste collé à la plaque à toutes les frames.
	return ENGINE_PLATE_OFFSET.x - flame_offset(scale_x)


static func _flame_key(keys: Array, frame: float) -> float:
	var phase := fposmod(frame, FLAME_CYCLE)
	for index in range(keys.size() - 1):
		var current: Vector2 = keys[index]
		var next: Vector2 = keys[index + 1]
		if phase < next.x:
			return lerpf(current.y, next.y, (phase - current.x) / (next.x - current.x))
	return float((keys[keys.size() - 1] as Vector2).y)


static func is_button_art(texture_name: String) -> bool:
	## Tous les PNG de boutons de l'APK partagent ces conventions de nom.
	var lower := texture_name.to_lower()
	return lower.begins_with("btn_") or lower.contains("_btn") \
		or lower.ends_with("btn") or lower.contains("ui_resume") \
		or lower.contains("pic_button") or lower.contains("ui_cryg") \
		or lower.contains("ui_cryr") or lower.contains("ui_cryy") \
		or lower.contains("ui_m_settings") or lower.contains("ui_mm_info") \
		or lower.contains("pic_add")


static func _make_hd_texture(image: Image, logical_size: Vector2) -> Texture2D:
	## Prépare une image HD (mipmaps, décompression) et lui attache sa taille
	## logique. Point unique pour les corps et les sprites ré-exportés.
	var prepared := image.duplicate()
	if prepared.is_compressed():
		prepared.decompress()
	if not prepared.has_mipmaps():
		prepared.generate_mipmaps()
	var result := ImageTexture.create_from_image(prepared)
	result.set_meta("logical_size", logical_size)
	return result


static func _load_cached_hd_texture(cache: Dictionary, key: String, path: String,
		logical_size: Vector2) -> Texture2D:
	## Charge, met en cache (même les échecs) et prépare une texture HD.
	if cache.has(key):
		return cache[key] as Texture2D
	if not ResourceLoader.exists(path):
		cache[key] = null
		return null
	var source := App.load_texture(path)
	if source == null:
		cache[key] = null
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		cache[key] = null
		return null
	var result := _make_hd_texture(image, logical_size)
	cache[key] = result
	return result


static func hd_enemy_texture(animation_id: int) -> Texture2D:
	## Texture HD 8x du corps, avec l'empreinte logique de la petite frame.
	## Mipmaps activés : les aliens sont souvent dessinés en dessous de la
	## résolution source (8x), ce qui évite le scintillement en mouvement.
	if not GeneratorAssets.has_hd_enemy(animation_id):
		return null
	var logical_size := GeneratorAssets.enemy_logical_size(animation_id)
	if logical_size == Vector2.ZERO:
		return null
	var key := "%d" % animation_id
	if _hd_enemy_textures.has(key):
		return _hd_enemy_textures[key] as Texture2D
	var image := GeneratorAssets.hd_enemy_image(animation_id)
	if image == null:
		return null
	var result := _make_hd_texture(image, logical_size)
	_hd_enemy_textures[key] = result
	return result


static func hd_button_path(sprite_dir: String, frame: int) -> String:
	return "res://assets/sprites/hd_buttons/%s/%d.png" % [sprite_dir, frame + 1]


static func hd_sprite_path(sprite_dir: String, frame: int) -> String:
	## Images ré-exportées en HD (aliens, planètes, membres) : même
	## arborescence de sprite que les frames FFDec d'origine.
	return "res://assets/sprites/hd/%s/%d.png" % [sprite_dir, frame + 1]


static func nebula_index(key: int) -> int:
	## Une nébuleuse par clé de décor, sans trou : la vue de jeu passe le
	## numéro de niveau, la fiche de planète la graine du niveau. La clé fait
	## le tour de la table, donc une même clé retrouve toujours la même image.
	if key < 0 or NEBULA_PATHS.is_empty():
		return 0
	return key % NEBULA_PATHS.size()


static func nebula_path(key: int) -> String:
	return NEBULA_PATHS[nebula_index(key)]


static func _dead_override_texture() -> Texture2D:
	if _dead_override_attempted:
		return _dead_override
	_dead_override_attempted = true
	var image := _override_image(DEAD_OVERRIDE_PATH)
	if image != null:
		_dead_override = ImageTexture.create_from_image(image)
	return _dead_override


static func _cabin_override_texture() -> Texture2D:
	if _cabin_override_attempted:
		return _cabin_override
	_cabin_override_attempted = true
	var image := _override_image(CABIN_OVERRIDE_PATH, true)
	if image != null:
		_cabin_override = ImageTexture.create_from_image(image)
	return _cabin_override


static func _hd_turret_spec(type_id: int, level: int) -> Dictionary:
	## Entrée complétée avec les valeurs de la famille : largeur visible,
	## mode dense et pivot. Un `pivotX` absent vaut -1 et sera déduit de
	## l'empreinte du PNG pour retrouver la bouche de `HD_TURRET_MUZZLE`.
	var by_level: Variant = HD_TURRET_OVERRIDES.get(type_id, {})
	if typeof(by_level) != TYPE_DICTIONARY or (by_level as Dictionary).is_empty():
		return _new_turret_spec(type_id, level)
	var value: Variant = (by_level as Dictionary).get(level, {})
	if typeof(value) != TYPE_DICTIONARY:
		return _new_turret_spec(type_id, level)
	var spec := (value as Dictionary).duplicate()
	if not spec.has("path"):
		return _new_turret_spec(type_id, level)
	if not spec.has("visibleWidth"):
		spec["visibleWidth"] = HD_TURRET_VISIBLE_WIDTH
	if not spec.has("dense"):
		spec["dense"] = false
	if not spec.has("pivotX"):
		spec["pivotX"] = -1.0
	return spec


static func _new_turret_spec(type_id: int, level: int) -> Dictionary:
	## Art des nouvelles armes : un PNG par palier (1-7, 8-14, 15-20).
	if not NEW_TURRET_SPECS.has(type_id) or level < 1 or level > 20:
		return {}
	var info: Dictionary = NEW_TURRET_SPECS[type_id]
	var tier: int = TURRET_KIT.tier_for_level(level)
	return {
		"path": "res://assets/sprites/%s_tier%d.png" % [str(info["prefix"]), tier],
		"visibleWidth": HD_TURRET_VISIBLE_WIDTH,
		"dense": true,
		"pivotX": -1.0,
	}


static func _dense_used_rect(image: Image,
		min_pixels: int = HD_TURRET_DENSE_MIN_PIXELS) -> Rect2i:
	## Rectangle des pixels opaques en écartant les colonnes et les lignes qui
	## n'en portent pas au moins `min_pixels` : un reflet isolé ne doit pas
	## déplacer la bouche ni l'échelle de l'art.
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return Rect2i()
	var source := image
	if source.get_format() != Image.FORMAT_RGBA8:
		source = image.duplicate()
		source.convert(Image.FORMAT_RGBA8)
	var data := source.get_data()
	if data.size() < width * height * 4:
		return image.get_used_rect()
	var columns := PackedInt32Array()
	columns.resize(width)
	var rows := PackedInt32Array()
	rows.resize(height)
	for y in range(height):
		var row_offset := y * width * 4
		for x in range(width):
			if data[row_offset + x * 4 + 3] > 12:
				columns[x] += 1
				rows[y] += 1
	var min_x := -1
	var max_x := -1
	for x in range(width):
		if columns[x] >= min_pixels:
			if min_x < 0:
				min_x = x
			max_x = x
	var min_y := -1
	var max_y := -1
	for y in range(height):
		if rows[y] >= min_pixels:
			if min_y < 0:
				min_y = y
			max_y = y
	if min_x < 0 or max_x < min_x or min_y < 0 or max_y < min_y:
		return image.get_used_rect()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func _override_image(path: String, trim := false, mipmaps := true) -> Image:
	var image: Image = null
	# En développement, lire le PNG source évite de dépendre du cache .ctex
	# s'il n'a pas encore été réimporté. Dans un export, le fichier source
	# n'est pas dans le PCK : on retombe sur la texture importée.
	var absolute := App.absolute_path(path)
	if FileAccess.file_exists(absolute):
		image = Image.load_from_file(absolute)
	if image == null or image.is_empty():
		var imported := App.load_texture(path)
		if imported != null:
			image = imported.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	# Le PNG de la cabine garde une marge transparente : on ne garde que la
	# zone utile pour la caler sur celle du sprite FFDec.
	if trim:
		var used := image.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			image = image.get_region(used)
	# La texture reste en haute résolution ; c'est la couche de dessin qui
	# l'échelle à la taille du sprite. Les mipmaps évitent l'aliasing ; les
	# châssis par niveau, réduits après chargement, les demandent plus tard.
	if mipmaps and not image.has_mipmaps():
		image.generate_mipmaps()
	return image


static func _resized_override_texture(path: String, target: Vector2i) -> Texture2D:
	## Redimensionne un art fourni à sa taille de cache, puis génère les
	## mipmaps à la taille finale (celles de la source seraient jetées).
	var image := _override_image(path, false, false)
	if image == null:
		return null
	if image.get_size() != target:
		image.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _base_scale_for(base_texture: Texture2D) -> Vector2:
	return _texture_scale(base_texture, BASE_TEXTURE_SIZE)


static func _texture_scale(value: Texture2D, target: Vector2i) -> Vector2:
	if value == null:
		return Vector2.ONE
	var size := value.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ONE
	return Vector2(float(target.x), float(target.y)) / size


static func layer_pose(offset: Vector2, rotation: float) -> Dictionary:
	## Position et rotation d'une couche dans le repère du module tourné.
	return {
		"offset": offset.rotated(MODULE_ART_ROTATION),
		"rotation": MODULE_ART_ROTATION + rotation,
	}


static func _rocket_frames() -> Array:
	if not _rocket_art.is_empty():
		return _rocket_art
	var rng := AS3Random.new(7)
	for index in range(10):
		var generated := TG.generate_rocket(index, 7, true, rng)
		if generated.is_empty():
			break
		_rocket_art.append(generated)
	return _rocket_art


static func rocket_tail_anchor(level: int) -> float:
	## Position de la sortie de tuyère dans la texture recadrée (pixels source
	## depuis le bord gauche). Table mesurée sur les 20 PNG HD du kit.
	var art_level := clampi(level, ROCKET_LEVEL_MIN, ROCKET_LEVEL_MAX)
	return float(ROCKET_TAIL_ANCHORS[art_level - 1])


static func rocket_module_width() -> int:
	## Largeur dessinée de la roquette chargée : 30/32 de la longueur du
	## boîtier (30 px sur 32 px), pour rester bien visible entre les rails.
	return int(round(float(ROCKET_BASE_TEXTURE_SIZE.x) * ROCKET_MODULE_LENGTH_RATIO))


static func font() -> Font:
	if not _font_attempted:
		_font_attempted = true
		var loaded := load(FONT_PATH)
		if loaded is FontFile:
			_font = loaded as FontFile
	if _font != null:
		return _font
	return ThemeDB.fallback_font


static func shield_art_path(level: int) -> String:
	if level < 1 or level > SHIELD_LEVEL_MAX:
		return ""
	return SHIELD_PATH % level


static func protoshield_art_path(level: int) -> String:
	if level < 1 or level > PROTOSHIELD_LEVEL_MAX:
		return ""
	return PROTOSHIELD_PATH % level


static func grabber_uses_drone(level: int) -> bool:
	## Vrai pour les GRABBER 2-3 : le drone se détache et vole avec sa flamme.
	return level >= GRABBER_DRONE_LEVEL_MIN and level <= GRABBER_DRONE_LEVEL_MAX


static func grabber_flame_scale_x(frame: float, phase: float = 0.0) -> float:
	## Facteur de longueur de la flamme : cycle court et déterministe, décalé
	## par `phase` (0..1) pour que deux drones du niveau 3 ne battent pas
	## exactement en phase. Piloté par `state.time_frames`, jamais par l'horloge.
	var local := fposmod(frame + phase * GRABBER_FLAME_CYCLE, GRABBER_FLAME_CYCLE)
	for index in range(GRABBER_FLAME_KEYS.size() - 1):
		var current: Vector2 = GRABBER_FLAME_KEYS[index]
		var next: Vector2 = GRABBER_FLAME_KEYS[index + 1]
		if local < next.x:
			return lerpf(current.y, next.y, (local - current.x) / (next.x - current.x))
	return float((GRABBER_FLAME_KEYS[GRABBER_FLAME_KEYS.size() - 1] as Vector2).y)


static func grabber_flame_phase(slot: int) -> float:
	## Décalage de phase d'un drone : le second drone du niveau 3 ne bat pas
	## en même temps que le premier.
	return float(slot) * GRABBER_FLAME_PHASE_STEP


static func grabber_flame_pose(body_center: Vector2, heading: float,
		frame: float, slot: int) -> Dictionary:
	## Pose complète de la flamme d'un drone en vol : centre, rotation
	## (léger balancement), échelle, ancre sur la tuyère et direction. Le
	## centre du corps est celui du drone redessiné par `GameView` ; un drone
	## au repos n'a pas de flamme.
	var phase := grabber_flame_phase(slot)
	var scale_x := grabber_flame_scale_x(frame, phase)
	var direction := Vector2.RIGHT.rotated(heading)
	var anchor := body_center - direction * GRABBER_FLAME_NOZZLE_X
	var center := anchor - direction * (GRABBER_FLAME_DRAW_SIZE.x * scale_x * 0.5)
	var sway := sin(frame * GRABBER_FLAME_SWAY_SPEED + phase * TAU) * GRABBER_FLAME_SWAY
	return {"center": center, "rotation": heading + sway,
		"scale": Vector2(scale_x, 1.0), "anchor": anchor,
		"scale_x": scale_x, "direction": direction}


static func grabber_claw_offsets(level: int) -> Array:
	## Taker2 niveau 3 : deux pinces à (-6, 9) et (6, -9).
	if level == 3:
		return [Vector2(-6, 9), Vector2(6, -9)]
	return [Vector2.ZERO]


static func uses_magnet(level: int) -> bool:
	## Niveaux 4 et plus : l'aimant reste au module et attire les ressources.
	return level >= 4


static func grabber_extends(level: int) -> bool:
	## Niveaux 1-3 : la pince sort du module (fil au niveau 1, drones en 2-3).
	## Les niveaux 4+ n'ont pas d'entrée de sortie : l'aimant ne se détache pas.
	return level >= 1 and level <= 3


static func grabber_uses_wire(level: int) -> bool:
	## Enfant `l` du taker niveau 1 : le fil n'existe qu'à ce niveau.
	return level == 1


static func fuel_tank_art(level: int) -> Dictionary:
	## Prépare l'art du réservoir fourni (niveaux 1 à 10) et ses deux calques
	## masqués : un fond sombre pour que le verre vide reste lisible, puis le
	## liquide ambré. Le masque est déduit de l'alpha du verre et reste à
	## l'intérieur du tube. Si un PNG manque, le réservoir généré reprend.
	if level < 1 or level > FUEL_TANK_LEVEL_MAX:
		return {}
	if _fuel_tanks.has(level):
		return _fuel_tanks[level] as Dictionary
	# L'art est dessiné à taille fixe (50 x 48) : les mipmaps mélangent le
	# métal fin aux marges transparentes et le rendent invisible à cette
	# échelle. On charge donc l'art sans mipmaps ; les masques du verre en
	# génèrent plus bas.
	var image := _override_image(FUEL_TANK_PATH % level, false, false)
	if image == null or image.is_empty():
		_fuel_tanks[level] = {}
		return {}
	image = image.duplicate()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var used := _alpha_used_rect(image)
	if used.size.x > 0 and used.size.y > 0:
		image = image.get_region(used)
	if image.get_width() <= 0 or image.get_height() <= 0:
		_fuel_tanks[level] = {}
		return {}
	# L'art reste à la résolution du PNG source ; seule la couche de dessin
	# l'ajuste à FUEL_TANK_DRAW_SIZE, comme les boucliers. Les masques du
	# verre sont des aplats : 256 px au plus suffisent pour le dessin à 50 px.
	var art_width := image.get_width()
	var art_height := image.get_height()
	# Échelle UNIFORME, comme les boucliers et les protoboucliers : un PNG
	# haut et étroit (les niveaux 1 à 5 ont une bbox de 382 x 866 à 484 x 861)
	# ne doit PAS être étiré pour remplir la case - le métal du réservoir se
	# déformait. L'art garde ses proportions et tient dans 50 x 48.
	var draw_scale := Vector2.ONE * minf(
		FUEL_TANK_DRAW_SIZE.x / float(art_width),
		FUEL_TANK_DRAW_SIZE.y / float(art_height))
	var mask_factor := minf(1.0,
		float(FUEL_TANK_MASK_MAX_SIZE) / float(maxi(art_width, art_height)))
	var mask_width := maxi(1, int(round(float(art_width) * mask_factor)))
	var mask_height := maxi(1, int(round(float(art_height) * mask_factor)))
	# Le masque est l'image d'origine réduite à 256 px au plus. Son échelle est
	# calculée depuis la taille réelle APRÈS arrondi de mask_width/mask_height :
	# sans ça, l'arrondi laisse un écart de quelques centièmes de pixel entre le
	# liquide et le métal qu'il doit couvrir.
	var drawn_size := Vector2(art_width, art_height) * draw_scale
	var mask_scale := Vector2(
		drawn_size.x / float(mask_width),
		drawn_size.y / float(mask_height))
	var mask_source: Image = image.duplicate() as Image
	mask_source.resize(mask_width, mask_height, Image.INTERPOLATE_BILINEAR)
	var source_data: PackedByteArray = mask_source.get_data()
	var fill_data := PackedByteArray()
	fill_data.resize(mask_width * mask_height * 4)
	var backdrop_data := PackedByteArray()
	backdrop_data.resize(mask_width * mask_height * 4)
	var liquid_r := int(round(FUEL_TANK_LIQUID_COLOR.r * 255.0))
	var liquid_g := int(round(FUEL_TANK_LIQUID_COLOR.g * 255.0))
	var liquid_b := int(round(FUEL_TANK_LIQUID_COLOR.b * 255.0))
	var liquid_a := int(round(FUEL_TANK_LIQUID_COLOR.a * 255.0))
	var interior_r := int(round(FUEL_TANK_INTERIOR_COLOR.r * 255.0))
	var interior_g := int(round(FUEL_TANK_INTERIOR_COLOR.g * 255.0))
	var interior_b := int(round(FUEL_TANK_INTERIOR_COLOR.b * 255.0))
	var interior_a := int(round(FUEL_TANK_INTERIOR_COLOR.a * 255.0))
	var top := mask_height
	var bottom := 0
	var count := 0
	for y in range(mask_height):
		var row := y * mask_width
		for x in range(mask_width):
			var index := (row + x) * 4
			var alpha_value := int(source_data[index + 3])
			# Le verre est semi-transparent ; le métal opaque et le fond
			# transparent sont exclus. La fenêtre coupe aussi les chapeaux
			# haut et bas pour ne jamais remplir le métal.
			if alpha_value <= 20 or alpha_value >= 250:
				continue
			var normalized_x := (float(x) + 0.5) / float(mask_width)
			var normalized_y := (float(y) + 0.5) / float(mask_height)
			if normalized_x <= FUEL_TANK_GLASS_X_MIN \
					or normalized_x >= FUEL_TANK_GLASS_X_MAX \
					or normalized_y <= FUEL_TANK_GLASS_Y_MIN \
					or normalized_y >= FUEL_TANK_GLASS_Y_MAX:
				continue
			fill_data[index] = liquid_r
			fill_data[index + 1] = liquid_g
			fill_data[index + 2] = liquid_b
			fill_data[index + 3] = liquid_a
			backdrop_data[index] = interior_r
			backdrop_data[index + 1] = interior_g
			backdrop_data[index + 2] = interior_b
			backdrop_data[index + 3] = interior_a
			top = mini(top, y)
			bottom = maxi(bottom, y + 1)
			count += 1
	if count <= 0 or bottom <= top:
		_fuel_tanks[level] = {}
		return {}
	# Au niveau 10, les deux canisters du haut sont du métal peint : seules
	# les deux fenêtres du bas laissent voir le carburant. On limite la jauge
	# à cette paire basse pour que le niveau baisse visiblement dans le verre.
	var fill_top := top
	if level == FUEL_TANK_LEVEL_MAX:
		fill_top = bottom - maxi(1, int(round(float(bottom - top) * 0.28)))
		fill_top = clampi(fill_top, top, bottom - 1)
		for clear_y in range(top, fill_top):
			var clear_index := clear_y * mask_width * 4
			for clear_x in range(mask_width):
				var index := clear_index + clear_x * 4
				fill_data[index] = 0
				fill_data[index + 1] = 0
				fill_data[index + 2] = 0
				fill_data[index + 3] = 0
	var fill := Image.create_from_data(mask_width, mask_height, false,
		Image.FORMAT_RGBA8, fill_data)
	var backdrop := Image.create_from_data(mask_width, mask_height, false,
		Image.FORMAT_RGBA8, backdrop_data)
	fill.generate_mipmaps()
	backdrop.generate_mipmaps()
	var entry := {
		"art": ImageTexture.create_from_image(image),
		"backdrop": ImageTexture.create_from_image(backdrop),
		"fill": ImageTexture.create_from_image(fill),
		"scale": draw_scale,
		"mask_scale": mask_scale,
		"top": fill_top,
		"bottom": bottom,
	}
	_fuel_tanks[level] = entry
	return entry


static func _alpha_used_rect(image: Image, threshold: int = 8) -> Rect2i:
	## Rectangle des pixels visibles, calculé sur une vignette pour rester
	## rapide malgré les PNG 1024 x 1024. Les marges transparentes des images
	## de réservoir ne doivent pas réduire le réservoir à quelques pixels.
	if image == null or image.get_width() <= 0 or image.get_height() <= 0:
		return Rect2i()
	var probe := image.duplicate()
	var probe_width := mini(128, image.get_width())
	var probe_height := mini(128, image.get_height())
	probe.resize(maxi(1, probe_width), maxi(1, probe_height), Image.INTERPOLATE_BILINEAR)
	if probe.get_format() != Image.FORMAT_RGBA8:
		probe.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = probe.get_data()
	var min_x: int = probe.get_width()
	var min_y: int = probe.get_height()
	var max_x: int = -1
	var max_y: int = -1
	for y in range(probe.get_height()):
		for x in range(probe.get_width()):
			if int(data[(y * probe.get_width() + x) * 4 + 3]) > threshold:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return image.get_used_rect()
	var inverse_x: float = float(image.get_width()) / float(probe.get_width())
	var inverse_y: float = float(image.get_height()) / float(probe.get_height())
	var margin := 2
	var start := Vector2i(maxi(0, int(floor(float(min_x) * inverse_x)) - margin),
		maxi(0, int(floor(float(min_y) * inverse_y)) - margin))
	var end := Vector2i(mini(image.get_width(),
		int(ceil(float(max_x + 1) * inverse_x)) + margin),
		mini(image.get_height(), int(ceil(float(max_y + 1) * inverse_y)) + margin))
	return Rect2i(start, Vector2i(maxi(1, end.x - start.x), maxi(1, end.y - start.y)))


static func _gun_spec(module: ShipModule) -> Dictionary:
	if module == null:
		return {}
	var base_id := 37
	var seed := 53
	match module.type_id:
		15:
			base_id = 39
			seed = 7960
		30:
			base_id = 34
			seed = 0
		35:
			base_id = 41
			seed = 8099 + module.level * 7
		36:
			base_id = 163
			seed = 92173
		50:
			base_id = 45
			seed = int(module.stat("range", 0)) + int(module.stat("damage", 0)) * 107 \
				+ int(module.stat("bulletsCount", 0)) * 10009
		10:
			base_id = 37
			seed = 2221 if module.level == 2 else 53
		60, 61, 62:
			var info: Dictionary = NEW_TURRET_SPECS.get(module.type_id, {})
			base_id = int(info.get("base", 37))
			seed = int(info.get("seed", 53))
	return {"base": base_id, "seed": seed}


static func _add_rocket_child(layers: Array, rocket: Texture2D,
		art_scale: Vector2 = Vector2.ONE) -> void:
	## Enfant `rocket` du lance-roquettes : couche `weapon` marquée `rocket` pour
	## que GameView ne lui applique pas le recul du canon. La texture est en
	## haute résolution : `art_scale` la ramène à la largeur du boîtier (30/32).
	_add(layers, rocket, Vector2.ZERO, 0.0, art_scale, true, false, true)


static func _add(layers: Array, value: Texture2D, offset: Vector2 = Vector2.ZERO,
		rotation: float = 0.0, scale: Vector2 = Vector2.ONE,
		weapon: bool = false, grabber: bool = false,
		rocket: bool = false, button: bool = false,
		grabber_slot: int = -1) -> void:
	if value == null:
		return
	# L'échelle reste celle des données ; les renderers appliquent
	# `display_size()` pour les boutons HD.
	var layer := {"texture": value, "offset": offset, "rotation": rotation,
		"scale": scale, "weapon": weapon}
	if grabber:
		layer["grabber"] = true
	if rocket:
		layer["rocket"] = true
	if button:
		layer["button"] = true
	if grabber_slot >= 0:
		layer["grabber_slot"] = grabber_slot
	layers.append(layer)


static func _generated_key(module: ShipModule, base_level: int) -> String:
	## `base_level` fait partie de la clé : deux modules identiques montés sur
	## des vaisseaux de niveaux différents ont des châssis différents.
	return "%d:%d:%d:%d:%d:%d" % [
		module.type_id, module.level, int(module.stat("damage", 0)),
		int(module.stat("range", 0)), int(module.stat("bulletsCount", 0)),
		base_level,
	]


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func _array_from(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
