extends "res://scripts/hangar/hangar_assets_core.gd"


static func display_size(texture: Texture2D) -> Vector2:
	## Les PNG HD rapportent leur taille logique (celle de l'APK) pour que les
	## écrans continuent de dessiner les boutons à leur taille d'origine.
	if texture != null and texture.has_meta("logical_size"):
		return texture.get_meta("logical_size")
	return texture.get_size() if texture != null else Vector2.ZERO


static func hd_sprite_texture(sprite_dir: String, frame: int,
		logical_size: Vector2) -> Texture2D:
	## Texture HD avec son empreinte logique. Retourne null si ce sprite n'a
	## pas de version HD : l'appelant garde alors la frame FFDec 1x.
	## Seul propriétaire des textures HD des scènes, bordures de décor
	## comprises (étoiles, grille et ligne de carte) : `SceneView` n'a
	## aucune exception par scène.
	if sprite_dir.is_empty():
		return null
	var key := "%s:%d" % [sprite_dir, frame]
	return _load_cached_hd_texture(_hd_sprite_textures, key,
		hd_sprite_path(sprite_dir, frame), logical_size)


static func nebula_art(key: int) -> Texture2D:
	## Texture de la nébuleuse de cette clé, telle quelle. La réduction à la
	## taille de tuile est faite une fois par la vue, pas ici : `nebula_art`
	## renvoie la source.
	var index := nebula_index(key)
	if _nebula_textures.has(index):
		return _nebula_textures[index] as Texture2D
	var loaded := App.load_texture(nebula_path(key))
	_nebula_textures[index] = loaded
	return loaded


static func hd_button_texture(sprite_dir: String, frame: int,
		logical_size: Vector2) -> Texture2D:
	## Cache statique : sans lui, chaque nouvel écran relisait le PNG, le
	## décompressait, générait ses mipmaps et recréait une ImageTexture (donc
	## un envoi GPU) pour chaque bouton à chaque bascule.
	if not is_button_art(sprite_dir):
		return null
	var key := "%s:%d:%.2fx%.2f" % [sprite_dir, frame, logical_size.x, logical_size.y]
	return _load_cached_hd_texture(_hd_button_textures, key,
		hd_button_path(sprite_dir, frame), logical_size)


static func texture(animation_id: int, frame: int = 0) -> Texture2D:
	# Clé entière (sans allocation) pour le cas courant ; repli sur la clé
	# chaîne historique si la frame sort de la plage encodée.
	var key: Variant = animation_id * 4096 + frame \
		if frame >= 0 and frame < 4096 else "%d:%d" % [animation_id, frame]
	if _textures.has(key):
		return _textures[key] as Texture2D
	if frame == 0 and animation_id in [26,31,35,43]:
		var family := [26,31,35,43].find(animation_id)
		var filename := "res://assets/sprites/terrain/strata_%d.png" % family
		if ResourceLoader.exists(filename):
			var terrain := load(filename) as Texture2D
			if terrain != null:
				var hd := _make_hd_texture(terrain.get_image(),Vector2(512,768))
				hd.set_meta("terrain_banks",6)
				_textures[key] = hd
				return hd
	if GeneratorAssets.has_hd_enemy(animation_id):
		var hd_enemy := hd_enemy_texture(animation_id)
		if hd_enemy != null:
			_textures[key] = hd_enemy
			return hd_enemy
	if animation_id == 44 and frame == 0:
		var base_override := _base_override_texture()
		if base_override != null:
			_textures[key] = base_override
			return base_override
	if animation_id == 55 and frame == 0:
		var alien_base_override := _alien_base_override_texture()
		if alien_base_override != null:
			_textures[key] = alien_base_override
			return alien_base_override
	if animation_id == 182 and frame == 0:
		var cabin_override := _cabin_override_texture()
		if cabin_override != null:
			_textures[key] = cabin_override
			return cabin_override
	# Module_dead n'a qu'une image upscalée : elle sert pour les quatre images
	# de la séquence de destruction.
	if animation_id == 81:
		var dead_override := _dead_override_texture()
		if dead_override != null:
			_textures[key] = dead_override
			return dead_override
	var data := DataStore.get_texture(animation_id)
	var sprite := _dict(data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		_textures[key] = null
		return null
	var sprite_size := _array_from(sprite.get("size", []))
	var logical_size := Vector2(
		float(sprite_size[0]) if sprite_size.size() > 0 else 0.0,
		float(sprite_size[1]) if sprite_size.size() > 1 else 0.0)
	var hd_sprite := hd_sprite_texture(str(sprite.get("dir", "")), frame,
		logical_size)
	if hd_sprite != null:
		_textures[key] = hd_sprite
		return hd_sprite
	var hd_button := hd_button_texture(str(sprite.get("dir", "")), frame, logical_size)
	if hd_button != null:
		_textures[key] = hd_button
		return hd_button
	var index := clampi(frame, 0, int(sprite["frames"]) - 1) + 1
	var path := "%s/%s/%d.png" % [App.SPRITE_DIR, str(sprite["dir"]), index]
	var image_texture := App.load_texture(path)
	if image_texture == null:
		_textures[key] = null
		return null
	_textures[key] = image_texture
	return image_texture


static func _base_override_texture() -> Texture2D:
	## Niveau 1 : même traitement que les châssis 2 à 10, source 312×312
	## réduite à 156×150 (3× l'empreinte FFDec) avec mipmaps.
	if _base_override_attempted:
		return _base_override
	_base_override_attempted = true
	_base_override = _resized_override_texture(BASE_OVERRIDE_PATH, BASE_LEVEL_TEXTURE_SIZE)
	return _base_override


static func _alien_base_override_texture() -> Texture2D:
	if _alien_base_attempted:
		return _alien_base_override
	_alien_base_attempted = true
	_alien_base_override = _resized_override_texture(ALIEN_BASE_OVERRIDE_PATH,
		ALIEN_BASE_CACHE_SIZE)
	return _alien_base_override


static func _level_base_texture(level: int) -> Texture2D:
	## Châssis modulaire de niveau 1 à 10.
	## Les modules fabriqués (type 50) montent au niveau 38 : faute d'art
	## au-delà de 10, ils gardent le châssis du niveau 10.
	if level < BASE_LEVEL_MIN:
		return _base_override_texture()
	var index := clampi(level, BASE_LEVEL_MIN, BASE_LEVEL_MAX)
	if _level_bases.has(index):
		return _level_bases[index] as Texture2D
	# Pas de mipmaps sur la source 312×312 : elles seraient jetées par le
	# redimensionnement. On les génère une fois la texture à sa taille finale.
	var base := _resized_override_texture(BASE_LEVEL_PATH % index, BASE_LEVEL_TEXTURE_SIZE)
	_level_bases[index] = base
	return base


static func hd_turret_art_path(type_id: int, level: int) -> String:
	## Chemin du PNG fourni pour une arme et un niveau (vide si aucun).
	return str(_hd_turret_spec(type_id, level).get("path", ""))


static func hd_turret_art_texture(type_id: int, level: int) -> Texture2D:
	## Art fourni d'un niveau pour une arme. Le chargement direct du PNG évite
	## de dépendre du cache .ctex en développement ; l'export retombe sur la
	## texture importée, comme pour la base et la cabine personnalisées.
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_textures.has(key):
		return _hd_turret_textures[key] as Texture2D
	if _hd_turret_texture_attempted.has(key):
		return null
	_hd_turret_texture_attempted[key] = true
	var spec := _hd_turret_spec(type_id, level)
	if spec.is_empty():
		return null
	var image := _override_image(str(spec["path"]))
	var texture: Texture2D = null
	if image != null:
		texture = ImageTexture.create_from_image(image)
	_hd_turret_textures[key] = texture
	return texture


static func hd_turret_art_metrics(type_id: int, level: int) -> Dictionary:
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_metrics_cache.has(key):
		return (_hd_turret_metrics_cache[key] as Dictionary).duplicate()
	var spec := _hd_turret_spec(type_id, level)
	if spec.is_empty():
		return {}
	var metrics := _hd_turret_metrics(hd_turret_art_texture(type_id, level),
		float(spec["visibleWidth"]), float(spec["pivotX"]), bool(spec["dense"]))
	if not metrics.is_empty():
		_hd_turret_metrics_cache[key] = metrics
	return metrics.duplicate()


static func _hd_turret_metrics(texture: Texture2D, visible_width: float,
		pivot_x: float, dense: bool) -> Dictionary:
	## Géométrie d'une tourelle fournie, exprimée dans le repère du canon
	## orienté vers la droite : `layerOffset` place le pivot sur le module,
	## `muzzle` donne la distance du bout du canon et `rear` l'arrière de la
	## coque. Les valeurs sont déduites des pixels opaques du PNG, pas d'une
	## constante qui pourrait diverger de l'image livrée. `dense` écarte les
	## colonnes et lignes isolées que `get_used_rect` conserverait. Un
	## `pivot_x` négatif cale la bouche sur `HD_TURRET_MUZZLE`.
	if texture == null:
		return {}
	var image := texture.get_image()
	if image == null or image.is_empty():
		return {}
	var used := _dense_used_rect(image) if dense else image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return {}
	var scale_value := visible_width / float(used.size.x)
	var pivot := Vector2(pivot_x, used.get_center().y)
	if pivot_x < 0.0:
		# `pivotX` absent : la bouche de la famille fixe le pivot.
		pivot.x = float(used.end.x) - HD_TURRET_MUZZLE / scale_value
	var center := Vector2(texture.get_width(), texture.get_height()) * 0.5
	return {
		"texture": texture,
		"used": used,
		"pivot": pivot,
		"scale": scale_value,
		"layerOffset": (center - pivot) * scale_value,
		"muzzle": (used.end.x - pivot.x) * scale_value,
		"rear": (used.position.x - pivot.x) * scale_value,
		"visibleWidth": float(used.size.x) * scale_value,
		"visibleHeight": float(used.size.y) * scale_value,
	}


static func uses_hd_turret_art(module: ShipModule) -> bool:
	## Vrai quand `HD_TURRET_OVERRIDES` (armes d'origine) ou `NEW_TURRET_SPECS`
	## (armes 60/61/62, paliers 1-7/8-14/15-20) fournit un PNG pour ce niveau.
	return module != null and not _hd_turret_spec(module.type_id, module.level).is_empty()


static func base_draw_scale() -> Vector2:
	return _base_scale_for(texture(44, 0))


static func cabin_draw_scale() -> Vector2:
	return _texture_scale(texture(182, 0), CABIN_TEXTURE_SIZE)


static func dead_draw_scale() -> Vector2:
	return _texture_scale(texture(81, 0), DEAD_TEXTURE_SIZE)


static func draw_layers(canvas, center: Vector2, layers: Array,
		factor: float = 1.0, alpha: float = 1.0, stowed: bool = false) -> void:
	## Dessine les couches d'un module autour de `center` à l'échelle `factor`
	## (offsets compris), même règle que Module.getNew : rotation -90° puis
	## décalage de couche tourné. Utilisé par le hangar, l'atelier de craft, la
	## boutique et l'atelier d'inspection, pour qu'ils ne puissent pas diverger.
	## Les couches sont statiques : les drones des grappins 2-3 n'ont aucune
	## flamme au repos, la flamme n'existe qu'en vol (`GameView`).
	for value in layers:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		var offset: Vector2 = layer.get("offset", Vector2.ZERO)
		var scale_value: Vector2 = layer.get("scale", Vector2.ONE) * factor
		# Au garage, le fût est rentré si une autre pièce occupe la case avant.
		# Son pivot est conservé. Le plan partagé reste inchangé.
		if stowed and layer.get("barrel", false) and offset.x>12.0:
			scale_value.x *= 12.0 / offset.x
			offset.x = 12.0
		var pose := layer_pose(offset, float(layer.get("rotation", 0.0)))
		var size := display_size(texture)
		canvas.draw_set_transform(center + (pose["offset"] as Vector2) * factor,
			float(pose["rotation"]), scale_value)
		canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_fuel_fill(canvas: CanvasItem, center: Vector2, layer: Dictionary,
		factor: float = 1.0, alpha: float = 1.0, ratio: float = 1.0) -> void:
	## Dessine le liquide d'un réservoir. La texture est déjà masquée sur le
	## verre ; on n'en dessine que la tranche comprise entre le fond du tube et
	## le niveau courant, donc le liquide ne peut ni déborder ni monter au-delà
	## du verre. `ratio` vaut 1 pour un réservoir plein et 0 pour un vide.
	var texture: Texture2D = layer.get("texture", null)
	if texture == null:
		return
	var texture_height := float(texture.get_height())
	var tube_top := float(layer.get("tubeTop", 0))
	var tube_bottom := float(layer.get("tubeBottom", texture_height))
	if tube_bottom <= tube_top or texture_height <= 0.0:
		return
	var cutoff := lerpf(tube_bottom, tube_top, clampf(ratio, 0.0, 1.0))
	if cutoff >= texture_height - 0.001:
		return
	cutoff = clampf(cutoff, 0.0, texture_height)
	var size: Vector2 = texture.get_size()
	var local_scale: float = size.y / texture_height
	var offset: Vector2 = layer.get("offset", Vector2.ZERO)
	var scale_value: Vector2 = layer.get("scale", Vector2.ONE) * factor
	var pose := layer_pose(offset, float(layer.get("rotation", 0.0)))
	var source := Rect2(0.0, cutoff, float(texture.get_width()),
		texture_height - cutoff)
	var destination := Rect2(-size.x / 2.0,
		-size.y / 2.0 + cutoff * local_scale, size.x, size.y - cutoff * local_scale)
	canvas.draw_set_transform(center + (pose["offset"] as Vector2) * factor,
		float(pose["rotation"]), scale_value)
	canvas.draw_texture_rect_region(texture, destination, source,
		Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func rocket_base_art(level: int = 1) -> Texture2D:
	## Boîtier du lance-roquettes : 20 variantes HD progressives (niveau 1 =
	## roquette_base.png, niveaux 2 à 20 = roquette_base2..20.png).
	var art_level := clampi(level, ROCKET_LEVEL_MIN, ROCKET_LEVEL_MAX)
	if art_level == 1:
		return _rocket_override("rocket_base", ROCKET_BASE_OVERRIDE_PATH,
			ROCKET_BASE_TEXTURE_SIZE)
	return _rocket_override("rocket_base%d" % art_level,
		ROCKET_BASE_LEVEL_PATH % art_level, ROCKET_BASE_TEXTURE_SIZE)


static func rocket_level_art(level: int) -> Texture2D:
	## Roquette HD fournie pour ce niveau (1 à 20) ; null hors de cette plage
	## ou si le PNG manque.
	if level < ROCKET_LEVEL_MIN or level > ROCKET_LEVEL_MAX:
		return null
	return _rocket_override("rocket_level%d" % level,
		ROCKET_LEVEL_PATH % level, Vector2i.ZERO)


static func rocket_flame_art() -> Texture2D:
	## Flamme HD du projectile, dessinée derrière la roquette par GameView.
	return _rocket_override("rocket_flame", ROCKET_FLAME_PATH, Vector2i.ZERO)


static func _rocket_override(key: String, path: String, target: Vector2i) -> Texture2D:
	var cache_key := "custom:" + key
	if _textures.has(cache_key):
		return _textures[cache_key] as Texture2D
	var image := _override_image(path, true, false)
	if image == null:
		_textures[cache_key] = null
		return null
	# target == Vector2i.ZERO : pas de réduction, on garde la haute résolution.
	if target != Vector2i.ZERO and image.get_size() != target:
		image.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(image)
	_textures[cache_key] = texture
	return texture


static func _override_level_texture(cache: Dictionary, attempted: Dictionary,
		level: int, path: String) -> Texture2D:
	## Cache paresseux d'un art fourni par niveau, avec mémo des échecs.
	if cache.has(level):
		return cache[level] as Texture2D
	if attempted.has(level):
		return null
	attempted[level] = true
	var image := _override_image(path)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	cache[level] = texture
	return texture


static func shield_art(level: int) -> Texture2D:
	## Art fourni du SHIELD (type 20). Vide hors niveaux 1 à 10 ou si le PNG
	## manque : le contenu généré reprend alors. Le PROTOSHIELD (type 40) a
	## son propre art et n'utilise jamais ces textures.
	var path := shield_art_path(level)
	if path.is_empty():
		return null
	return _override_level_texture(_shield_textures, _shield_texture_attempted,
		level, path)


static func protoshield_art(level: int) -> Texture2D:
	## Art fourni du PROTOSHIELD (type 40), niveaux 1 à 10. Vide au-delà ou si
	## le PNG manque : l'art généré du type 40 reprend. Le SHIELD (type 20)
	## n'utilise jamais ces textures.
	var path := protoshield_art_path(level)
	if path.is_empty():
		return null
	return _override_level_texture(_protoshield_textures, _protoshield_texture_attempted,
		level, path)


static func _grabber_texture(key: String, path: String, trim: bool = false,
		mipmaps: bool = true, logical_size: Variant = null) -> Texture2D:
	## Cache paresseux partagé par les arts du GRABBER (pince, fil, drone,
	## flamme, aimant).
	if _grabber_textures.has(key):
		return _grabber_textures[key] as Texture2D
	var image := _override_image(path, trim, mipmaps)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
		if typeof(logical_size) == TYPE_VECTOR2:
			texture.set_meta("logical_size", logical_size)
	_grabber_textures[key] = texture
	return texture


static func grabber_art(closed: bool) -> Texture2D:
	## Pince fournie du GRABBER. Le PNG 886 x 1152 est recadré sur son alpha
	## et garde sa haute résolution ; la couche de dessin l'échelle à
	## GRABBER_DRAW_HEIGHT. La pince ouverte sert pendant la sortie, la pince
	## fermée au repos, pendant la prise et pendant le retour.
	## La pointe visible des mâchoires tombe à 402 px du centre du PNG recadré
	## (860 x 1107), soit 9,08 px une fois dessinée à 25 px de haut.
	var key := "closed" if closed else "open"
	var path := GRABBER_CLOSED_PATH if closed else GRABBER_OPEN_PATH
	return _grabber_texture(key, path, true)


static func grabber_wire() -> Texture2D:
	## Fil fourni du Taker niveau 1. La texture est un dégradé métallique :
	## la largeur du câble est fixée au dessin, la longueur suit la distance.
	return _grabber_texture("wire", GRABBER_WIRE_PATH)


static func grabber_drone_art(level: int) -> Texture2D:
	## Drone HD du GRABBER (niveaux 2-3), en cache. La taille logique reste
	## 33 x 33 px pour que le hangar et le vol gardent les mêmes offsets et
	## la même tenue de ressource que l'ancien Ship_droid_1.
	if level < GRABBER_DRONE_LEVEL_MIN or level > GRABBER_DRONE_LEVEL_MAX:
		return null
	return _grabber_texture("drone:%d" % level, GRABBER_DRONE_PATH % level, false,
		true, Vector2(GRABBER_DRONE_TEXTURE_SIZE))


static func grabber_flame_art() -> Texture2D:
	## Flamme HD unique des drones 2-3. Le PNG est recadré sur son alpha :
	## le bord droit est la buse, le bord gauche la pointe.
	return _grabber_texture("flame", GRABBER_FLAME_PATH, true, true,
		GRABBER_FLAME_DRAW_SIZE)


static func magnet_art(level: int) -> Texture2D:
	## Aimant fourni du GRABBER de ce niveau : `MAGNET_OVERRIDES` couvre 4 à
	## 10 ; les niveaux 11 à 20 réutilisent l'aimant du niveau 10.
	var art_level := clampi(level, 4, 10)
	var key := "magnet:%d" % art_level
	var path: Variant = MAGNET_OVERRIDES.get(art_level, "")
	if typeof(path) == TYPE_STRING and not str(path).is_empty():
		return _grabber_texture(key, str(path), true, false)
	_grabber_textures[key] = null
	return null


static func fuel_tank_draw_scale(level: int) -> Vector2:
	## Échelle de la couche d'art pour que le PNG source tienne dans
	## FUEL_TANK_DRAW_SIZE (50 x 48), comme les boucliers.
	return (fuel_tank_art(level).get("scale", Vector2.ONE) as Vector2)


static func _add_fuel_fill(layers: Array, fuel: Dictionary) -> void:
	var texture: Texture2D = fuel.get("fill", null)
	if texture == null:
		return
	layers.append({
		"texture": texture,
		"offset": Vector2.ZERO,
		"rotation": FUEL_TANK_ART_ROTATION,
		"scale": fuel.get("mask_scale", fuel.get("scale", Vector2.ONE)) as Vector2,
		"weapon": false,
		"kind": "fuel_fill",
		"tubeTop": int(fuel.get("top", 0)),
		"tubeBottom": int(fuel.get("bottom", texture.get_height())),
	})


static func _add_module_base(layers: Array, level: int = 1, base_id: int = 44) -> void:
	var base_texture: Texture2D = null
	var draw_scale := Vector2.ONE
	if base_id == 44:
		base_texture = _level_base_texture(level)
		if base_texture == null:
			base_texture = texture(44, 0)
		draw_scale = _base_scale_for(base_texture)
	elif base_id == 55:
		base_texture = texture(55, 0)
		draw_scale = _texture_scale(base_texture, ALIEN_BASE_TEXTURE_SIZE)
	else:
		base_texture = texture(base_id, 0)
	if base_texture == null:
		return
	# Les châssis 44 sont réduits à 156×150 puis ramenés à 52×50 ; la coque
	# alien 55 est réduite à 159×159 puis ramenée à 53×53. Les autres bases
	# gardent le format du sprite d'origine.
	_add(layers, base_texture, Vector2.ZERO, 0.0, draw_scale)
	# Le viewer peut reconnaître le châssis sans deviner son index : le
	# libellé d'aperçu décrit alors l'art du module, pas la base.
	if not layers.is_empty():
		(layers[layers.size() - 1] as Dictionary)["base"] = true
