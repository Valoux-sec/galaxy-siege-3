class_name TextureGenerator
extends RefCounted
## Portage des générateurs de textures AS3 (étape 2).
##
## Sources :
## - Player.getGunTextureFrame / generateGun (Player.as) ;
## - Player.getModuleFrame (Player.as) ;
## - Player.generateRocket / recreateTextures (Player.as) ;
## - Galaxy.generateAlien / generateAlienBody (Galaxy.as).
##
## Ce sont des générateurs par ASSEMBLAGE de symboles vectoriels (base + détails
## + glow + matrice de couleur), pas des générateurs de bruit. Les images de
## base et de détails sont les rendus FFDec des symboles d'origine. Les appels
## Random.g() des enfants de la base sont consommés pour conserver la séquence
## du générateur ; les variantes de frame internes à la base restent une limite
## documentée (les PNG exportés sont aplatis).

const AS3R := preload("res://scripts/generators/as3_random.gd")
const OPS := preload("res://scripts/generators/image_ops.gd")
const PALETTES := preload("res://scripts/generators/palettes.gd")

const GUN_SPECS := {
	34: {"detail": "_ship_detail_s", "color": "rocket_launcher", "body": 0.06,
		"mirror": false, "border": 1, "module": false},
	37: {"detail": "_ship_detail_s", "color": "rifle", "body": 0.06,
		"mirror": false, "border": 1, "module": false},
	39: {"detail": "_ship_detail_s", "color": "laser", "body": 0.06,
		"mirror": false, "border": 1, "module": false},
	41: {"detail": "_alien_details1", "color": "alien", "body": 0.06,
		"mirror": false, "border": 1, "module": false},
	45: {"detail": "_ship_detail_s", "color": "custom", "body": 0.06,
		"mirror": false, "border": 1, "module": false},
	163: {"detail": "_ship_detail_s", "color": "plasma", "body": 0.06,
		"mirror": false, "border": 1, "module": false},
	51: {"detail": "_ship_detail_s", "color": "cabin", "body": 0.05,
		"mirror": false, "border": 1, "module": true},
	52: {"detail": "_ship_detail_s", "color": "shield", "body": 0.07,
		"mirror": true, "border": 1, "module": true},
	54: {"detail": "_ship_detail_s", "color": "fuel", "body": 0.07,
		"mirror": true, "border": 1, "module": true},
	138: {"detail": "_ship_detail_s", "color": "shield2", "body": 0.07,
		"mirror": true, "border": 1, "module": true},
}

const ALIEN_SPECS := {
	2: {"base": 33, "size": 2, "label": "small"},
	3: {"base": 36, "size": 3, "label": "middle"},
	4: {"base": 38, "size": 4, "label": "big"},
}
## Les corps HD font 8x la frame d'origine et les pièces sont ré-exportées du
## SWF à la même échelle. La composition 8x (`HD_ALIEN_SCALE`) sert telle
## quelle aux contrôles HD ; en jeu, les images HD sont réduites à
## `ALIEN_APPEARANCE_SCALE` et dessinées à leur taille logique (64/128), ce qui
## garde l'empreinte de jeu avec des bords nets à 1080p.
const HD_ALIEN_SCALE := 8.0
## Échelle des apparences d'aliens réellement affichées en jeu (partie et
## fiche de planète). À 1080p, les canevas logiques de 64 px (petit) et 128 px
## (moyen, grand) occupent 144 et 288 px de haut (150 et 300 px de large avec
## l'étirement 16:9) : 2,5x fournit 160 et 320 px de source, soit un surplus
## de 1,07 à 1,11x. À 1440p (192 et 384 px de haut), ces sources sont
## agrandies de 1,2 à 1,25x : léger flou sur les traits fins ; 3,5x couvrirait
## 1440p avec le même surplus, sans payer le canevas 8x. La composition 8x
## (`HD_ALIEN_SCALE`) reste réservée aux contrôles HD (`--verify-generators`) ;
## le laboratoire des générateurs compose à 1x.
const ALIEN_APPEARANCE_SCALE := 2.5
## Les tourelles générées utilisent les corps et détails 8x de la passe HD.
## Le canevas 64x64 devient 512x512, puis le jeu le dessine à 64 px.
const HD_GUN_SCALE := 8.0


static func generate_gun(base_image: int, seed: int, level: int,
		render_scale: float = 1.0) -> Dictionary:
	if not GUN_SPECS.has(base_image):
		return {}
	var spec := _dict(GUN_SPECS[base_image])
	# getGunTextureFrame : Random.seed(param2), generateGun(..., 0.06, false).
	return _generate_turret(base_image, seed, level, spec, false, true, render_scale)


static func generate_module(base_image: int, seed: int, level: int) -> Dictionary:
	## getModuleFrame : animation 51 complète, cadre `_module_base2` compris.
	return _generate_module(base_image, seed, level, true)


static func generate_module_content(base_image: int, seed: int, level: int) -> Dictionary:
	## Contenu seul, découpé à la texture module 52 x 50 comme
	## `aplyColorsToTexture` : le port dessine par-dessus la base du dépôt
	## (`base.png`) à la place du cadre d'origine.
	return _generate_module(base_image, seed, level, false)


static func _generate_module(base_image: int, seed: int, level: int,
		with_frame: bool) -> Dictionary:
	if not GUN_SPECS.has(base_image):
		return {}
	var spec := _dict(GUN_SPECS[base_image])
	if not bool(spec.get("module", false)):
		return {}
	# Random.seed(param2 + param3), generateGun(..., 0.05/0.07, mirror, ...),
	# puis moduleBaseClip + hpBarBG.
	return _generate_turret(base_image, seed, level, spec, true, with_frame)


static func _generate_turret(base_image: int, seed: int, level: int, spec: Dictionary,
		module_mode: bool, with_frame := true, render_scale: float = 1.0) -> Dictionary:
	var base_meta := GeneratorAssets.base_meta(base_image)
	if base_meta.is_empty():
		return {}
	var base_image_data := GeneratorAssets.base_frame(base_image, 1)
	if base_image_data == null:
		return {}
	render_scale = maxf(1.0, render_scale)
	# Les modules (cabine, bouclier, réservoir) gardent leur composition 1x :
	# seules les tourelles de `generate_gun` demandent la version HD.
	if module_mode:
		render_scale = 1.0
	var rect := _dict(base_meta.get("rect", {}))
	var logical_width := int(rect.get("w", 64))
	var logical_height := int(rect.get("h", 64))
	var width := maxi(1, roundi(float(logical_width) * render_scale))
	var height := maxi(1, roundi(float(logical_height) * render_scale))
	var base_layer := OPS.canvas(width, height)
	var base_scale := 1.0 + float(mini(level, 11)) * float(spec.get("body", 0.06))
	var base_source := base_image_data
	if is_equal_approx(render_scale, HD_GUN_SCALE):
		var hd_base := GeneratorAssets.hd_gun_base_image(base_image, 1)
		if hd_base != null:
			base_source = hd_base
	if base_source == base_image_data and render_scale != 1.0:
		base_source = base_image_data.duplicate()
		base_source.resize(maxi(1, roundi(float(base_image_data.get_width()) * render_scale)),
			maxi(1, roundi(float(base_image_data.get_height()) * render_scale)),
			Image.INTERPOLATE_LANCZOS)
	_place_base(base_layer, base_source, base_meta, base_scale, width, height,
		render_scale)

	var rng := AS3R.new(seed + (level if module_mode else 0))
	_consume_base_children(rng, base_meta)
	var rows := mini(level + 1, 11)
	if level > 11:
		rng.set_seed(rng.g() + level * 17)
		rows = 11

	# generateGun : _loc28_ = first + 1, _loc22_ = last - 1, en pixels
	# logiques. En HD, le corps est un ré-export 8x dont les bords arrondis ne
	# tombent pas sur 8 fois ceux du 1x : scanner la composition logique garde
	# la portée des détails (et la bouche) identique au 1x.
	var bounds := _scan_bounds(base_layer, int(height / 2.0))
	if render_scale != 1.0:
		bounds = _scan_logical_bounds(base_image_data, base_meta, base_scale,
			logical_width, logical_height)
	var left := float(bounds.x + 1)
	var right := float(bounds.y - 1)
	if right < left:
		left = 0.0
		right = float(logical_width - 1)
	var mirror := bool(spec.get("mirror", false))
	var detail_count := _draw_gun_details(base_layer, base_image_data, base_meta, spec, rng,
		level, width, height, left, right, mirror, render_scale)

	# getModuleFrame ajoute hpBarBG à la texture générée, avant le filtre ; le
	# contenu seul s'en passe, `module_layers` ajoutant déjà la barre de PV.
	if module_mode and with_frame:
		_add_part(base_layer, "_hp_back_bg", 1)

	var palette := PALETTES.for_module(str(spec.get("color", ""))) if module_mode \
		else PALETTES.for_gun(str(spec.get("color", "")))
	var generated := OPS.filter(base_layer, palette, int(spec.get("border", 2)),
		render_scale)

	var output := generated
	if module_mode:
		var module_base := GeneratorAssets.part_meta("_module_base2")
		var module_base_image := GeneratorAssets.part_frame("_module_base2", 1)
		if module_base_image == null:
			return {}
		var frame_anchor := GeneratorAssets.frame_origin(module_base, 1)
		if with_frame:
			output = OPS.canvas(width, height)
			OPS.blit(output, module_base_image, Vector2.ZERO, frame_anchor,
				Vector2.ONE, 0.0, 1.0)
			OPS.blit(output, generated, Vector2.ZERO, Vector2.ZERO,
				Vector2.ONE, 0.0, 1.0)
		else:
			# aplyColorsToTexture dessine cadre et art dans la texture module 51
			# (52 x 50) : l'art, qui déborde du canevas 64 x 64 aux niveaux
			# élevés, y est découpé sur la zone exacte de la base.
			output = generated.get_region(Rect2i(int(-frame_anchor.x),
				int(-frame_anchor.y), module_base_image.get_width(),
				module_base_image.get_height()))

	var mid_data := _dict(base_meta.get("mid", {}))
	var mid_x := float(mid_data.get("x", 0.0))
	var mid_point := 0.0
	if absf(mid_x) > 0.00001:
		mid_point = -mid_x * base_scale
	var shoot_point := 0.0
	if not mirror:
		shoot_point = right - float(logical_width) / 2.0

	return {
		"image": output,
		"width": logical_width,
		"height": logical_height,
		"renderScale": render_scale,
		"seed": seed,
		"level": level,
		"base": base_image,
		"module": module_mode,
		"mirror": mirror,
		"details": detail_count,
		"shootPoint": shoot_point,
		"midPoint": mid_point,
		"baseScale": base_scale,
		"palette": str(spec.get("color", "")),
	}


static func _draw_gun_details(layer: Image, base_layer: Image, base_meta: Dictionary,
		spec: Dictionary, rng: AS3R, level: int, width: int, height: int,
		left: float, right: float, mirror: bool, render_scale: float = 1.0) -> int:
	## `left` et `right` sont des bornes logiques : la composition 8x les
	## multiplie au moment du dessin, comme la version 1x.
	var part_name := str(spec.get("detail", "_ship_detail_s"))
	var part_meta := GeneratorAssets.part_meta(part_name)
	var frame_count := GeneratorAssets.frame_count(part_meta)
	if frame_count <= 0:
		return 0
	var anchor := GeneratorAssets.frame_origin(part_meta, 1) * render_scale
	var scan_step := maxi(1, roundi(render_scale))
	var body_factor := float(spec.get("body", 0.06))
	var rows := mini(level + 1, 11)
	var total := 0
	var center_y := float(height) / 2.0

	for _row in range(rows):
		var count := 1
		if not mirror:
			var raw := rng.g() % 50
			count = 1 + int(raw * raw / 833.0)
		var scale_y := (0.9 + rng.rnd() * 0.2) * (1.0 + float(mini(level, 11)) * body_factor / 5.0)
		var scale_x := scale_y
		var angle := rng.rnd() * 20.0 + 5.0
		var angle_step := -9.0 + rng.rnd() * 4.0
		var x := left + rng.rnd() * maxf(0.0, right - left)
		var x_step := 3.0 + rng.rnd() * 6.0
		var frame_seed := rng.g()

		var remaining := count
		while remaining > 0:
			var detail_frame := frame_seed % frame_count + 1
			var detail := _turret_part(part_name, detail_frame, render_scale)
			if detail == null:
				break
			var draw_x := x * render_scale
			# Le balayage AS3 échantillonne le détail qui descend (`down_y`).
			var down_y := center_y
			var up_y := center_y
			var guard := 0
			while OPS.alpha_at(base_layer, draw_x, down_y) > 0.0 and guard < 512:
				up_y -= float(scan_step)
				down_y += float(scan_step)
				guard += 1

			# _loc23_ (descend, scaleY négatif, rotation +angle), puis _loc25_.
			OPS.blit(layer, detail, Vector2(draw_x, down_y), anchor,
				Vector2(scale_x, -scale_y), deg_to_rad(angle), 1.0)
			OPS.blit(layer, detail, Vector2(draw_x, up_y), anchor,
				Vector2(scale_x, scale_y), deg_to_rad(-angle), 1.0)
			total += 2

			if mirror:
				var mirror_x := float(width) - draw_x
				# _loc8_ (descend) : scaleX -, scaleY -, rotation -angle.
				OPS.blit(layer, detail, Vector2(mirror_x, down_y), anchor,
					Vector2(-scale_x, -scale_y), deg_to_rad(-angle), 1.0)
				# _loc6_ (monte) : scaleX -, scaleY +, rotation +angle.
				OPS.blit(layer, detail, Vector2(mirror_x, up_y), anchor,
					Vector2(-scale_x, scale_y), deg_to_rad(angle), 1.0)
				total += 2

			scale_y *= 0.9
			angle += angle_step
			x += x_step * scale_y
			if x > right:
				break
			remaining -= 1
	return total


static func generate_rocket(level: int, seed: int, with_fire: bool = false,
		rng_override: AS3Random = null) -> Dictionary:
	var base_id := 50
	var base_meta := GeneratorAssets.base_meta(base_id)
	var base_image_data := GeneratorAssets.base_frame(base_id, 1)
	if base_meta.is_empty() or base_image_data == null:
		return {}
	var rect := _dict(base_meta.get("rect", {}))
	var width := int(rect.get("w", 64))
	var height := int(rect.get("h", 32))
	var base_scale := 1.0 + float(mini(level, 11)) * 0.08
	var base_layer := OPS.canvas(width, height)
	_place_base(base_layer, base_image_data, base_meta, base_scale, width, height)

	# Player.recreateTextures enchaîne les dix generateRocket sur le même flux
	# Random.seed(7) : rng_override transmet l'état courant.
	var rng: AS3Random = rng_override if rng_override != null else AS3R.new(seed)
	# generateRocket ne randomise pas les enfants de la base (contrairement à
	# generateGun/generateAlien) : ne pas consommer d'appel RNG ici.
	var rows := int(level / 2.0) + 1
	if level > 11:
		rng.set_seed(rng.g() + level * 17)
		rows = 11
	rows = mini(rows, 11)

	var part_meta := GeneratorAssets.part_meta("_rocket_details")
	var frame_count := GeneratorAssets.frame_count(part_meta)
	var anchor := GeneratorAssets.frame_origin(part_meta, 1)
	# _loc4_.scaleX vaut 1 : la portée des détails n'utilise pas l'échelle du
	# corps (_loc7_.scaleX), contrairement au placement du feu.
	var left := -6.0 + float(width) / 2.0
	var right := 7.0 + float(width) / 2.0
	var center_y := float(height) / 2.0
	var details := 0
	for _row in range(rows):
		var scale := 0.8 + rng.rnd() * 0.2 * base_scale
		var angle := rng.rnd() * 10.0
		var x := left + rng.rnd() * maxf(0.0, right - left)
		var frame_seed := rng.g()
		var detail_frame := frame_seed % frame_count + 1
		var detail := GeneratorAssets.part_frame("_rocket_details", detail_frame)
		if detail == null:
			continue
		var down_y := center_y
		var up_y := center_y
		var guard := 0
		while OPS.alpha_at(base_layer, x, down_y) > 0.0 and guard < 512:
			up_y -= 1.0
			down_y += 1.0
			guard += 1
		# L'ordre AS3 est : premier détail vers le bas (scaleY +), second vers le
		# haut (scaleY -, miroir vertical).
		OPS.blit(base_layer, detail, Vector2(x, down_y), anchor,
			Vector2(scale, scale), deg_to_rad(angle), 1.0)
		OPS.blit(base_layer, detail, Vector2(x, up_y), anchor,
			Vector2(scale, -scale), deg_to_rad(-angle), 1.0)
		details += 2
		# generateRocket ne fait qu'une paire de détails par rangée.

	var filtered := _filter_rocket(base_layer, PALETTES.ROCKET.duplicate())
	var fire_image: Image = null
	if with_fire:
		# recreateTextures : le tableau [moduleFireClip, _loc3_] dessine le feu
		# SANS filtre, puis la roquette avec le filtre normal (pas de shadow).
		fire_image = OPS.canvas(width, height)
		var fire := GeneratorAssets.part_frame("_module_fire", 1)
		var fire_meta := GeneratorAssets.part_meta("_module_fire")
		if fire != null:
			var fire_anchor := GeneratorAssets.frame_origin(fire_meta, 1)
			OPS.blit(fire_image, fire,
				Vector2(float(width) / 2.0 - 7.0 * base_scale, center_y),
				fire_anchor, Vector2(base_scale, base_scale), 0.0, 1.0)
		var normal := OPS.filter(base_layer, PALETTES.ROCKET.duplicate(), 2)
		OPS.blit(fire_image, normal, Vector2.ZERO, Vector2.ZERO,
			Vector2.ONE, 0.0, 1.0)

	return {
		"image": fire_image if with_fire else filtered,
		"baseImage": filtered,
		"width": width,
		"height": height,
		"seed": seed,
		"level": level,
		"base": base_id,
		"details": details,
		"baseScale": base_scale,
	}


static func generate_alien(size: int, seed: int, palette_seed: int = -1,
		eyes_seed: int = -1, rng_override: AS3Random = null,
		render_scale: float = 1.0, grayscale: bool = false) -> Dictionary:
	if not ALIEN_SPECS.has(size):
		return {}
	var spec := _dict(ALIEN_SPECS[size])
	var base_id := int(spec.get("base", 33))
	var base_meta := GeneratorAssets.base_meta(base_id)
	var base_image_data := GeneratorAssets.base_frame(base_id, 1)
	if base_meta.is_empty() or base_image_data == null:
		return {}
	var rect := _dict(base_meta.get("rect", {}))
	var logical_width := int(rect.get("w", 64))
	var logical_height := int(rect.get("h", 64))
	render_scale = maxf(1.0, render_scale)
	var width := maxi(1, roundi(float(logical_width) * render_scale))
	var height := maxi(1, roundi(float(logical_height) * render_scale))
	var base_layer := OPS.canvas(width, height)
	# Au-delà de 1x, le corps HD est utilisé à l'échelle du canevas (réduit
	# nativement en LANCZOS, ou tel quel à 8x) pour garder les bords nets sans
	# composer un canevas 8x. À 1x on garde la frame d'origine ; sans corps HD,
	# on agrandit la frame 1x.
	var base_image := base_image_data
	if render_scale > 1.0:
		var hd_base := _hd_scaled_image(GeneratorAssets.hd_enemy_image(base_id),
			base_image_data, render_scale, "base:%d:%.4f" % [base_id, render_scale])
		if hd_base != null:
			base_image = hd_base
	if base_image == base_image_data and render_scale != 1.0:
		base_image = base_image_data.duplicate()
		base_image.resize(maxi(1, roundi(float(base_image_data.get_width()) * render_scale)),
			maxi(1, roundi(float(base_image_data.get_height()) * render_scale)),
			Image.INTERPOLATE_LANCZOS)
	OPS.blit(base_layer, base_image, Vector2.ZERO,
		GeneratorAssets.frame_origin(base_meta, 1) * render_scale, Vector2.ONE, 0.0, 1.0)

	# Galaxy.enchaines les trois generateAlienBody sur le même flux Random :
	# rng_override transmet l'état courant, sinon le corps repart de `seed`.
	var rng: AS3Random = rng_override if rng_override != null else AS3R.new(seed)
	# Galaxy.generateAlienBody reçoit _loc10_ = Random.g() (frame des yeux) en
	# param3 ; generateAlien ne tire PAS ce g() lui-même. Pour un appel
	# autonome, on dérive une valeur déterministe sans toucher au flux spikes.
	var eye_frame_seed := eyes_seed
	if eye_frame_seed < 0:
		eye_frame_seed = AS3R.new(seed ^ 0x5F3759DF).g()
	_consume_base_children(rng, base_meta)

	var size_factor := float(int(spec.get("size", 2)) - 2) + 1.0
	var spike_rows := int(spec.get("size", 2)) * 2
	if (rng.g() & 0x7F) < 60:
		spike_rows -= 1
	var spike_count := _draw_alien_spikes(base_layer, width, height, size_factor, rng,
		spike_rows, render_scale)

	var eye_parts := _place_alien_eyes(base_layer, width, height, eye_frame_seed, rng,
		render_scale)
	var jaws := 0
	var jaw_position := Vector2.ZERO
	if int(spec.get("size", 2)) > 2 and (rng.g() & 1) != 0:
		var jaw_frame := rng.g() % GeneratorAssets.frame_count(
			GeneratorAssets.part_meta("_enemy_jaws")) + 1
		var jaw_part := _alien_part("_enemy_jaws", jaw_frame, render_scale)
		var jaw: Image = jaw_part["image"]
		var jaw_scale: float = jaw_part["draw_scale"]
		var jaw_anchor := GeneratorAssets.frame_origin(
			GeneratorAssets.part_meta("_enemy_jaws"), 1) * render_scale
		if jaw != null:
			var jx := 0.0
			var jy := float(height) / 2.0
			var guard := 0
			while OPS.alpha_at(base_layer, jx, jy) <= 0.0 and guard < 30:
				jx = eye_parts.x + (5.0 + rng.rnd() * 30.0) * render_scale
				guard += 1
			if guard < 30:
				jaw_position = Vector2(jx, jy)
				OPS.blit(base_layer, jaw, jaw_position, jaw_anchor,
					Vector2(jaw_scale, jaw_scale), 0.0, 1.0)
				jaws = 1

	var palette := PALETTES.alien(palette_seed if palette_seed >= 0 else seed)
	if grayscale:
		palette = PALETTES.grayscale(palette)
	var filtered := OPS.filter(base_layer, palette, 2)
	var attack_point := _attack_point(filtered, 4.0 * render_scale) / render_scale
	return {
		"image": filtered,
		"width": logical_width,
		"height": logical_height,
		"seed": seed,
		"paletteSeed": palette_seed if palette_seed >= 0 else seed,
		"eyesSeed": eye_frame_seed,
		"size": size,
		"sizeLabel": str(spec.get("label", "")),
		"base": base_id,
		"spikes": spike_count,
		"jaws": jaws,
		"eyes": 2,
		"eyeX": eye_parts.x / render_scale,
		"eyeY": eye_parts.y / render_scale,
		"jawPosition": [jaw_position.x / render_scale, jaw_position.y / render_scale],
		"attackPoint": attack_point,
	}


static func appearance_texture(body: Dictionary) -> Texture2D:
	## Enveloppe une composition d'alien en texture avec sa taille logique.
	## Point unique pour le jeu et l'écran Détails. Les mipmaps évitent le
	## scintillement quand l'apparence est réduite à son empreinte de jeu.
	var image: Image = body.get("image", null)
	if image == null:
		return null
	var prepared := image
	if not prepared.has_mipmaps():
		prepared = image.duplicate()
		prepared.generate_mipmaps()
	var texture := ImageTexture.create_from_image(prepared)
	var logical := Vector2(float(body.get("width", 64)),
		float(body.get("height", 64)))
	texture.set_meta("logical_size", logical)
	# Emprise opaque en unités logiques : la fiche de planète s'en sert pour
	# borner chaque corps à sa ligne, car le canevas 128 px contient des
	# marges transparentes et des épines qui dépassent le cadre de base.
	var used := image.get_used_rect()
	var opaque := logical
	var opaque_rect := Rect2(Vector2.ZERO, logical)
	if used.size.x > 0 and used.size.y > 0:
		opaque_rect = Rect2(
			Vector2(
				float(used.position.x) * logical.x / float(maxi(1, image.get_width())),
				float(used.position.y) * logical.y / float(maxi(1, image.get_height()))),
			Vector2(
				float(used.size.x) * logical.x / float(maxi(1, image.get_width())),
				float(used.size.y) * logical.y / float(maxi(1, image.get_height()))))
		opaque = opaque_rect.size
	texture.set_meta("opaque_size", opaque)
	# Position de l'emprise dans le canevas logique : les bras du grand alien
	# s'ancrent à l'origine (0, 0) de ce canevas, comme le clip du corps.
	texture.set_meta("opaque_rect", opaque_rect)
	return texture


static func _turret_part(name: String, frame: int, render_scale: float) -> Image:
	## Détail de tourelle à l'échelle de la composition : pièce HD réduite
	## au-delà de 1x, sinon frame 1x agrandie (LANCZOS) ou telle quelle à 1x.
	var one := GeneratorAssets.part_frame(name, frame)
	if render_scale > 1.0:
		var hd_part := _hd_scaled_image(GeneratorAssets.hd_part_image(name, frame),
			one, render_scale, "gun_part:%s:%d:%.4f" % [name, frame, render_scale],
			HD_GUN_SCALE)
		if hd_part != null:
			return hd_part
	if one == null or render_scale == 1.0:
		return one
	var scaled := one.duplicate() as Image
	scaled.resize(maxi(1, roundi(float(one.get_width()) * render_scale)),
		maxi(1, roundi(float(one.get_height()) * render_scale)),
		Image.INTERPOLATE_LANCZOS)
	return scaled


## Images HD redimensionnées une fois par échelle (corps 33/36/38, pièces
## d'aliens et détails de tourelle), partagées par tous les appels.
static var _scaled_hd_cache: Dictionary = {}


static func _hd_scaled_image(hd: Image, frame: Image, render_scale: float,
		key: String, full_scale: float = HD_ALIEN_SCALE) -> Image:
	if hd == null:
		return null
	if is_equal_approx(render_scale, full_scale) or frame == null:
		return hd
	if _scaled_hd_cache.has(key):
		return _scaled_hd_cache[key] as Image
	var scaled := hd.duplicate() as Image
	scaled.resize(maxi(1, roundi(float(frame.get_width()) * render_scale)),
		maxi(1, roundi(float(frame.get_height()) * render_scale)),
		Image.INTERPOLATE_LANCZOS)
	_scaled_hd_cache[key] = scaled
	return scaled


static func _alien_part(name: String, frame: int, render_scale: float) -> Dictionary:
	## Image de pièce et facteur d'échelle du dessin. Au-delà de 1x, la pièce HD
	## est réduite à `render_scale` et se dessine au facteur 1 ; sans HD, la
	## frame 1x se dessine à `render_scale`. L'ancre reste exprimée dans le
	## repère de la composition (donc multipliée).
	if render_scale > 1.0:
		var hd := GeneratorAssets.hd_part_image(name, frame)
		if hd != null and is_equal_approx(render_scale, HD_ALIEN_SCALE):
			return {"image": hd, "draw_scale": 1.0}
		var one := GeneratorAssets.part_frame(name, frame)
		var scaled := _hd_scaled_image(hd, one, render_scale,
			"part:%s:%d:%.4f" % [name, frame, render_scale])
		if scaled != null:
			return {"image": scaled, "draw_scale": 1.0}
		return {"image": one, "draw_scale": render_scale}
	return {"image": GeneratorAssets.part_frame(name, frame), "draw_scale": render_scale}


static func _draw_alien_spikes(layer: Image, width: int, height: int, size_factor: float,
		rng: AS3R, rows: int, render_scale: float) -> int:
	var part_meta := GeneratorAssets.part_meta("_enemy_spike")
	var frame_count := GeneratorAssets.frame_count(part_meta)
	# L'ancre de la frame 1 est en pixels 1x : la composition la dessine à
	# `render_scale`, donc l'ancre suit la même échelle.
	var anchor := GeneratorAssets.frame_origin(part_meta, 1) * render_scale
	var total := 0
	for _row in range(rows):
		var raw := rng.g() % 50
		var count := 1 + int(raw * raw / 833.0)
		var scale := 0.7 + rng.rnd() * 0.3 * size_factor
		var angle := (rng.rnd() * 0.8 + 0.2) * PI
		var angle_step := 0.2 + rng.rnd() * 0.4
		var frame_seed := rng.g()
		var remaining := count
		while remaining > 0:
			var part := _alien_part("_enemy_spike", frame_seed % frame_count + 1,
				render_scale)
			var detail: Image = part["image"]
			if detail == null:
				break
			var draw_scale: float = part["draw_scale"]
			var upper := Vector2(float(width) / 2.0, float(width) / 2.0)
			var lower := upper
			var dx := cos(angle)
			var dy := -sin(angle)
			var guard := 0
			while OPS.alpha_at(layer, upper.x, upper.y) > 0.0 and guard < 512:
				lower.x += dx * render_scale
				lower.y += dy * render_scale
				upper.x += dx * render_scale
				upper.y -= dy * render_scale
				guard += 1
			OPS.blit(layer, detail, upper, anchor,
				Vector2(scale * draw_scale, -scale * draw_scale), rad_to_deg(angle), 1.0)
			OPS.blit(layer, detail, lower, anchor,
				Vector2(scale * draw_scale, scale * draw_scale), rad_to_deg(-angle), 1.0)
			total += 2
			scale *= 0.9
			angle += angle_step
			remaining -= 1
	return total


static func _place_alien_eyes(layer: Image, width: int, height: int, eyes_seed: int,
		rng: AS3R, render_scale: float) -> Vector2:
	var frame_count := GeneratorAssets.frame_count(GeneratorAssets.part_meta("_enemy_eye"))
	var frame := eyes_seed % frame_count + 1
	var part := _alien_part("_enemy_eye", frame, render_scale)
	var eye: Image = part["image"]
	if eye == null:
		return Vector2.ZERO
	var draw_scale: float = part["draw_scale"]
	var anchor := GeneratorAssets.frame_origin(
		GeneratorAssets.part_meta("_enemy_eye"), 1) * render_scale
	var eye_scale := (0.8 + rng.rnd() * 0.2) * draw_scale
	var angle := -0.2 + rng.rnd() * 0.4
	var x := 0.0
	var y := 0.0
	var guard := 0
	while OPS.alpha_at(layer, x + render_scale, y) <= 0.0 and guard < 256:
		x = float(width) * (0.2 + rng.rnd() * 0.6)
		y = float(height) * (rng.rnd() * 0.47)
		guard += 1
	# _loc11_ (scaleY +, rotation +angle) puis _loc14_ (scaleY -, rotation -angle).
	OPS.blit(layer, eye, Vector2(x, float(height) - y), anchor,
		Vector2(eye_scale, eye_scale), rad_to_deg(angle), 1.0)
	OPS.blit(layer, eye, Vector2(x, y), anchor,
		Vector2(eye_scale, -eye_scale), rad_to_deg(-angle), 1.0)
	return Vector2(x, y)


static func _filter_rocket(image: Image, matrix: Array) -> Image:
	## aplyColorsToTexture(..., param10=true) pour generateRocket : deux copies
	## bordées à (-4,-2) et (-4,+2), filtre d'ombre (alpha * 0.5), puis copie
	## normale bordée. Le GlowFilter Flash reste approximé par OPS.glow_under.
	var shadow := OPS.canvas(image.get_width(), image.get_height())
	var left := OPS.filter(image, matrix.duplicate(), 1)
	var right := OPS.filter(image, matrix.duplicate(), 1)
	OPS.blit(shadow, left, Vector2(-4, -2), Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
	OPS.blit(shadow, right, Vector2(-4, 2), Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
	# shadowFilter Flash : matrice ne gardant que alpha * 0.5.
	for y in range(shadow.get_height()):
		for x in range(shadow.get_width()):
			var color := shadow.get_pixel(x, y)
			if color.a > 0.0:
				shadow.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * 0.5))
	OPS.blit(shadow, OPS.filter(image, matrix.duplicate(), 2), Vector2.ZERO,
		Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
	return shadow


static func _attack_point(image: Image, inset := 4.0) -> float:
	var y := int(image.get_height() / 2.0)
	var x := int(image.get_width() / 2.0)
	while x < image.get_width() and image.get_pixel(x, y).a <= 0.0:
		x += 1
	return float(x) - inset - float(image.get_width()) / 2.0


static func _place_base(layer: Image, image: Image, metadata: Dictionary,
		scale_factor: float, width: int, height: int, render_scale: float = 1.0) -> void:
	## generateGun/generateModule/generateRocket ne changent que l'échelle de
	## l'enfant `body` de la base, autour de son point d'enregistrement
	## (`bodyOrigin` : 32,32 dans une texture 64 x 64, 31,16 dans celle de la
	## roquette). Autour de l'origine du symbole, l'art dérive de plusieurs
	## pixels aux niveaux élevés ; pour une tourelle, le balayage du point de
	## sortie tombe alors à côté du canon (feu de bouche flottant). En HD, les
	## points sont multipliés par l'échelle et l'image HD reste à l'échelle 1.
	var body_origin := _body_origin(metadata, width, height)
	if metadata.has("bodyOrigin"):
		body_origin *= render_scale
	var frame_position := -GeneratorAssets.frame_origin(metadata, 1) * render_scale
	OPS.blit(layer, image, body_origin + (frame_position - body_origin) * scale_factor,
		Vector2.ZERO, Vector2(scale_factor, scale_factor), 0.0, 1.0)


static func _body_origin(metadata: Dictionary, width: int, height: int) -> Vector2:
	## Point d'enregistrement du <use id="body"> de la base dans le repère de
	## la texture (SVG de frame FFDec) ; à défaut, le centre du canevas.
	var value: Variant = metadata.get("bodyOrigin", null)
	if typeof(value) == TYPE_ARRAY and (value as Array).size() >= 2:
		var entries := value as Array
		return Vector2(float(entries[0]), float(entries[1]))
	return Vector2(float(width) / 2.0, float(height) / 2.0)


static func _scan_logical_bounds(base_image_data: Image, base_meta: Dictionary,
		base_scale: float, width: int, height: int) -> Vector2i:
	## Copie 1x de la composition, utilisée pour les bornes des tourelles HD.
	if width <= 0 or height <= 0 or base_image_data == null:
		return Vector2i(-1, -1)
	var layer := OPS.canvas(width, height)
	_place_base(layer, base_image_data, base_meta, base_scale, width, height)
	return _scan_bounds(layer, int(height / 2.0))


static func _scan_bounds(image: Image, y: int) -> Vector2i:
	if y < 0 or y >= image.get_height():
		return Vector2i(-1, -1)
	var first := -1
	var last := -1
	for x in range(image.get_width()):
		if image.get_pixel(x, y).a > 0.0:
			if first < 0:
				first = x
			last = x
	return Vector2i(first, last)


static func _consume_base_children(rng: AS3R, base_meta: Dictionary) -> void:
	var calls := int(base_meta.get("childCalls", 0))
	for _i in range(calls):
		rng.g()


static func _add_part(layer: Image, part_name: String, frame: int) -> void:
	var metadata := GeneratorAssets.part_meta(part_name)
	var image := GeneratorAssets.part_frame(part_name, frame)
	if image == null:
		return
	OPS.blit(layer, image, Vector2.ZERO, GeneratorAssets.frame_origin(metadata, frame),
		Vector2.ONE, 0.0, 1.0)


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func recolor_alien_part(texture: Texture2D, palette_seed: int,
		border: int = 2) -> Image:
	## aplyColorsToTexture(40/42, aliensColor, 2, ...) : les mains et cous du
	## grand alien sont recolorés par niveau comme le corps.
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	return OPS.filter(image, PALETTES.alien(palette_seed), border)
