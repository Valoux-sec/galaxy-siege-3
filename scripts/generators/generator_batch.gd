class_name GeneratorBatch
extends RefCounted
## Jeu de validation reproductible : 12 seeds par catégorie (armes, modules,
## roquettes, aliens). Le même appel produit toujours la même image.

const TG := preload("res://scripts/generators/texture_generator.gd")
const OPS := preload("res://scripts/generators/image_ops.gd")
const AS3R := preload("res://scripts/generators/as3_random.gd")

const SEEDS := [7, 42, 99, 123, 777, 1337, 2221, 7960, 8099, 92173, 54330, 266226]

const GUN_TYPES := [
	{"label": "laser", "base": 39},
	{"label": "rifle", "base": 37},
	{"label": "alien", "base": 41},
	{"label": "plasma", "base": 163},
	{"label": "rocket_launcher", "base": 34},
	{"label": "crafted", "base": 45},
]
const MODULE_TYPES := [
	{"label": "cabin", "base": 51},
	{"label": "shield", "base": 52},
	{"label": "shield2", "base": 138},
	{"label": "fuel", "base": 54},
]
const ALIEN_TYPES := [
	{"label": "small", "size": 2},
	{"label": "middle", "size": 3},
	{"label": "big", "size": 4},
]


static func entries() -> Array:
	var result: Array = []
	for index in range(SEEDS.size()):
		var gun: Dictionary = GUN_TYPES[index % GUN_TYPES.size()]
		result.append({
			"category": "gun",
			"label": str(gun["label"]),
			"seed": int(SEEDS[index]),
			"level": 1 + index % 5,
			"base": int(gun["base"]),
			"index": index,
		})
	for index in range(SEEDS.size()):
		var module: Dictionary = MODULE_TYPES[index % MODULE_TYPES.size()]
		result.append({
			"category": "module",
			"label": str(module["label"]),
			"seed": int(SEEDS[index]),
			"level": 1 + index % 4,
			"base": int(module["base"]),
			"index": index,
		})
	for index in range(SEEDS.size()):
		result.append({
			"category": "rocket",
			"label": "rocket_fire" if index % 2 == 1 else "rocket",
			"seed": int(SEEDS[index]),
			"level": index % 10,
			"base": 50,
			"withFire": index % 2 == 1,
			"index": index,
		})
	for index in range(SEEDS.size()):
		for alien_index in range(ALIEN_TYPES.size()):
			var alien: Dictionary = ALIEN_TYPES[alien_index]
			result.append({
				"category": "alien",
				"label": str(alien["label"]),
				"seed": int(SEEDS[index]),
				"level": 0,
				"size": int(alien["size"]),
				"paletteSeed": int(SEEDS[(index * 5 + 2) % SEEDS.size()]),
				"eyesSeed": int(SEEDS[(index * 7 + 3) % SEEDS.size()]),
				"index": index * ALIEN_TYPES.size() + alien_index,
			})
	return result


static func generate(entry: Dictionary) -> Dictionary:
	match str(entry.get("category", "")):
		"gun":
			return TG.generate_gun(int(entry.get("base", 39)),
				int(entry.get("seed", 0)), int(entry.get("level", 1)))
		"module":
			return TG.generate_module(int(entry.get("base", 51)),
				int(entry.get("seed", 0)), int(entry.get("level", 1)))
		"rocket":
			return TG.generate_rocket(int(entry.get("level", 0)),
				int(entry.get("seed", 0)), bool(entry.get("withFire", false)))
		"alien":
			return TG.generate_alien(int(entry.get("size", 2)),
				int(entry.get("seed", 0)), int(entry.get("paletteSeed", -1)),
				int(entry.get("eyesSeed", -1)))
		_:
			return {}


static func render_validation(output_dir: String) -> Dictionary:
	var absolute_dir := App.absolute_path(output_dir)
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var manifest: Array = []
	var failures := 0
	for entry_value in entries():
		var entry: Dictionary = entry_value
		var output := generate(entry)
		if output.is_empty() or not output.has("image"):
			failures += 1
			continue
		var image: Image = output["image"]
		var filename := "%02d_%s_%s_seed%d_l%d.png" % [
			int(entry.get("index", 0)), str(entry.get("category", "")),
			str(entry.get("label", "")), int(entry.get("seed", 0)),
			int(entry.get("level", 0))]
		var path := absolute_dir.path_join(filename)
		var error := image.save_png(path)
		if error != OK:
			failures += 1
			continue
		var public_result := _public_result(output)
		public_result["category"] = str(entry.get("category", ""))
		public_result["label"] = str(entry.get("label", ""))
		public_result["index"] = int(entry.get("index", 0))
		public_result["path"] = output_dir.path_join(filename)
		public_result["metrics"] = _metrics(image)
		manifest.append(public_result)

	var report := {
		"generator": "GeneratorBatch.render_validation",
		"seedCount": SEEDS.size(),
		"entries": manifest.size(),
		"failures": failures,
		"output": output_dir,
		"files": manifest,
	}
	var manifest_path := absolute_dir.path_join("manifest.json")
	var file := FileAccess.open(manifest_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false))
		file.close()
	return report


static func verify() -> Dictionary:
	var checked := 0
	var failures: Array = []
	var rng := AS3R.new(7)
	if rng.state != 7:
		failures.append({"entry": {"category": "rng"}, "reason": "état initial du RNG faux"})
	var sensitivity := _seed_sensitivity()
	if not sensitivity["ok"]:
		failures.append({"entry": {"category": "rng"},
			"reason": "certaines catégories ignorent la seed"})
	for entry_value in entries():
		var entry: Dictionary = entry_value
		var first := generate(entry)
		var second := generate(entry)
		checked += 1
		if first.is_empty() or second.is_empty():
			failures.append({"entry": entry, "reason": "sortie vide"})
			continue
		var first_image: Image = first["image"]
		var second_image: Image = second["image"]
		if first_image.get_width() != second_image.get_width() \
				or first_image.get_height() != second_image.get_height():
			failures.append({"entry": entry, "reason": "dimensions instables"})
			continue
		if first_image.get_data() != second_image.get_data():
			failures.append({"entry": entry, "reason": "non reproductible"})
			continue
		var coverage := OPS.coverage(first_image)
		if coverage < 0.002:
			failures.append({"entry": entry, "reason": "image vide"})
			continue
		var bbox := OPS.alpha_bbox(first_image)
		if bbox.size.x <= 0 or bbox.size.y <= 0:
			failures.append({"entry": entry, "reason": "bbox vide"})
			continue
		var expected := _expected_size(entry)
		if first_image.get_width() != expected.x or first_image.get_height() != expected.y:
			failures.append({"entry": entry, "reason": "dimensions %dx%d au lieu de %dx%d" % [
				first_image.get_width(), first_image.get_height(), expected.x, expected.y]})
	# Composition HD : image 8x, taille logique et attackPoint inchangés.
	var hd_body := TG.generate_alien(2, 7, 42, 11, null, TG.HD_ALIEN_SCALE)
	checked += 1
	var hd_image: Image = hd_body.get("image", null)
	var hd_logical := Vector2(float(hd_body.get("width", 0)), float(hd_body.get("height", 0)))
	if hd_image == null or hd_logical == Vector2.ZERO:
		failures.append({"entry": {"category": "alien", "label": "hd"},
			"reason": "composition HD vide"})
	elif hd_image.get_width() != int(hd_logical.x) * int(TG.HD_ALIEN_SCALE) \
			or hd_image.get_height() != int(hd_logical.y) * int(TG.HD_ALIEN_SCALE):
		failures.append({"entry": {"category": "alien", "label": "hd"},
			"reason": "image HD %dx%d pour une taille logique %dx%d" % [
				hd_image.get_width(), hd_image.get_height(), int(hd_logical.x), int(hd_logical.y)]})
	elif absf(float(hd_body.get("attackPoint", 0.0))) >= hd_logical.x:
		failures.append({"entry": {"category": "alien", "label": "hd"},
			"reason": "attackPoint non logique"})
	# Les pièces HD doivent exister : sans elles, la composition 8x reste
	# nette pour le corps mais floue pour les épines, yeux et mâchoires.
	for part_name in GeneratorAssets.HD_ALIEN_PART_DIRS:
		var part := GeneratorAssets.hd_part_image(str(part_name), 1)
		checked += 1
		if part == null:
			failures.append({"entry": {"category": "alien", "label": str(part_name)},
				"reason": "pièce HD absente"})
		elif part.get_width() < 64 or part.get_height() < 64:
			failures.append({"entry": {"category": "alien", "label": str(part_name)},
				"reason": "pièce HD trop petite : %dx%d" % [
					part.get_width(), part.get_height()]})
	# _alien_part : la pièce HD se dessine au facteur 1 (elle est déjà à 8x),
	# et la composition multiplie l'ancre par render_scale. Un double facteur
	# ou une ancre restée en 1x décalerait les épines, yeux et mâchoires.
	for part_name in GeneratorAssets.HD_ALIEN_PART_DIRS:
		var one := GeneratorAssets.part_frame(str(part_name), 1)
		var hd_part := TG._alien_part(str(part_name), 1, TG.HD_ALIEN_SCALE)
		var hd_part_image: Image = hd_part.get("image", null)
		checked += 1
		if one == null or hd_part_image == null:
			failures.append({"entry": {"category": "alien", "label": str(part_name)},
				"reason": "pièce 1x ou HD absente pour _alien_part"})
		elif not is_equal_approx(float(hd_part.get("draw_scale", 0.0)), 1.0):
			failures.append({"entry": {"category": "alien", "label": str(part_name)},
				"reason": "facteur de dessin HD %.2f au lieu de 1" % float(
					hd_part.get("draw_scale", 0.0))})
		elif hd_part_image.get_width() < one.get_width() * 4 \
				or hd_part_image.get_height() < one.get_height() * 4:
			failures.append({"entry": {"category": "alien", "label": str(part_name)},
				"reason": "pièce HD %dx%d pas agrandie par rapport à %dx%d" % [
					hd_part_image.get_width(), hd_part_image.get_height(),
					one.get_width(), one.get_height()]})
	# À 2x, une pièce HD est réduite et se dessine au facteur 1 ; sans HD
	# (ici une pièce sans ré-export), la frame 1x garde le facteur 2.
	var spike_one := GeneratorAssets.part_frame("_enemy_spike", 1)
	var scaled_part := TG._alien_part("_enemy_spike", 1, 2.0)
	var scaled_image: Image = scaled_part.get("image", null)
	var fallback_one := GeneratorAssets.part_frame("_rocket_details", 1)
	var fallback_part := TG._alien_part("_rocket_details", 1, 2.0)
	var fallback_image: Image = fallback_part.get("image", null)
	checked += 1
	var scaled_ok := scaled_image != null and spike_one != null \
		and scaled_image.get_width() == roundi(float(spike_one.get_width()) * 2.0) \
		and scaled_image.get_height() == roundi(float(spike_one.get_height()) * 2.0) \
		and is_equal_approx(float(scaled_part.get("draw_scale", 0.0)), 1.0)
	var fallback_ok := fallback_image != null and fallback_one != null \
		and fallback_image.get_width() == fallback_one.get_width() \
		and fallback_image.get_height() == fallback_one.get_height() \
		and is_equal_approx(float(fallback_part.get("draw_scale", 0.0)), 2.0)
	if not scaled_ok or not fallback_ok:
		failures.append({"entry": {"category": "alien", "label": "pièces 2x"},
			"reason": "pièce 2x : HD %s, repli sans HD %s" % [
				str(scaled_ok), str(fallback_ok)]})
	# Tourelles HD : Riffle 6-20, ALIENGUN 6-10, Laser 11-20, Plasma 1-10 et
	# Arme artisanale 1-38 n'ont pas de PNG fourni. La composition 8x doit
	# garder un canevas 512x512, l'empreinte, la bouche et le nombre de
	# détails de la version 1x. Les niveaux 16, 20 et 38 dépassent la limite
	# de 11 lignes : le générateur change alors de graine, d'où ces cas.
	# Le Laser 16/20 a déjà montré un écart de détails : il reste couvert.
	for gun_case in [[37, 53, 6], [37, 53, 20], [39, 7960, 16], [39, 7960, 20],
			[41, 8141, 6], [41, 8169, 10], [163, 92173, 5], [163, 92173, 10],
			[45, 12345, 5], [45, 12345, 38]]:
		var gun_base := int(gun_case[0])
		var gun_seed := int(gun_case[1])
		var gun_level := int(gun_case[2])
		var gun_label := "%d:%d" % [gun_base, gun_level]
		var gun_one := TG.generate_gun(gun_base, gun_seed, gun_level)
		var gun_hd := TG.generate_gun(gun_base, gun_seed, gun_level, TG.HD_GUN_SCALE)
		var gun_one_image: Image = gun_one.get("image", null)
		var gun_hd_image: Image = gun_hd.get("image", null)
		checked += 1
		if gun_one_image == null or gun_hd_image == null:
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "composition 1x ou 8x vide"})
			continue
		if int(gun_hd.get("width", 0)) != 64 or int(gun_hd.get("height", 0)) != 64:
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "empreinte HD %sx%s au lieu de 64x64" % [
					gun_hd.get("width", 0), gun_hd.get("height", 0)]})
		elif gun_hd_image.get_width() < gun_one_image.get_width() * 4:
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "image HD %dx%d pas agrandie" % [
					gun_hd_image.get_width(), gun_hd_image.get_height()]})
		elif absf(float(gun_hd.get("shootPoint", 0.0))
				- float(gun_one.get("shootPoint", 0.0))) > 1.5:
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "bouche HD %.2f contre 1x %.2f" % [
					gun_hd.get("shootPoint", 0.0), gun_one.get("shootPoint", 0.0)]})
		elif int(gun_hd.get("details", -1)) != int(gun_one.get("details", -2)):
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "détails HD %d contre 1x %d" % [
					gun_hd.get("details", -1), gun_one.get("details", -2)]})
		elif not is_equal_approx(float(gun_hd.get("renderScale", 0.0)), TG.HD_GUN_SCALE):
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "renderScale HD %s au lieu de %s" % [
					gun_hd.get("renderScale", 0.0), TG.HD_GUN_SCALE]})
		elif gun_hd_image.get_width() != 512 or gun_hd_image.get_height() != 512:
			failures.append({"entry": {"category": "gun", "label": gun_label},
				"reason": "canevas HD %dx%d au lieu de 512x512" % [
					gun_hd_image.get_width(), gun_hd_image.get_height()]})
		else:
			# Cadre HD contre 1x : même silhouette (3 px) et même couverture
			# (0,1) ; le nombre de détails et la bouche sont vérifiés plus haut.
			# Le glow de 2 px perd ses pixels d'alpha < 1/255 après réduction
			# du 8x : mesuré jusqu'à 2,6 px d'écart sur l'artisanale niveau 38.
			var hd_bounds := OPS.alpha_bbox(gun_hd_image)
			var one_bounds := OPS.alpha_bbox(gun_one_image)
			var hd_coverage := OPS.coverage(gun_hd_image)
			var one_coverage := OPS.coverage(gun_one_image)
			var scale := TG.HD_GUN_SCALE
			if hd_bounds.size == Vector2i.ZERO or one_bounds.size == Vector2i.ZERO:
				failures.append({"entry": {"category": "gun", "label": gun_label},
					"reason": "cadre HD ou 1x vide"})
			elif absf(float(hd_bounds.position.x) / scale
					- float(one_bounds.position.x)) > 3.0 \
					or absf(float(hd_bounds.position.y) / scale
						- float(one_bounds.position.y)) > 3.0 \
					or absf(float(hd_bounds.size.x) / scale
						- float(one_bounds.size.x)) > 3.0 \
					or absf(float(hd_bounds.size.y) / scale
						- float(one_bounds.size.y)) > 3.0:
				failures.append({"entry": {"category": "gun", "label": gun_label},
					"reason": "cadre HD %s/%.0f contre 1x %s" % [
						hd_bounds, scale, one_bounds]})
			elif absf(hd_coverage - one_coverage) > 0.1:
				failures.append({"entry": {"category": "gun", "label": gun_label},
					"reason": "couverture HD %.3f contre 1x %.3f" % [
						hd_coverage, one_coverage]})
	for part_name in GeneratorAssets.HD_GUN_PART_DIRS:
		var gun_part := GeneratorAssets.hd_part_image(str(part_name), 1)
		checked += 1
		# La barre de PV (_hp_back_bg) est étroite par nature (40 x 176 à 8x).
		if gun_part == null or gun_part.get_width() < 24 or gun_part.get_height() < 24:
			failures.append({"entry": {"category": "gun", "label": str(part_name)},
				"reason": "détail de tourelle HD absent ou trop petit"})
	return {
		"ok": failures.is_empty(),
		"checked": checked,
		"failures": failures,
		"seedCount": SEEDS.size(),
		"categories": ["gun", "module", "rocket", "alien"],
		"seedSensitivity": sensitivity,
	}


static func _seed_sensitivity() -> Dictionary:
	var probes := [
		{"category": "gun", "base": 39, "level": 1, "a": 7, "b": 42},
		{"category": "module", "base": 51, "level": 1, "a": 7, "b": 42},
		{"category": "rocket", "level": 3, "a": 7, "b": 42},
		{"category": "alien", "size": 3, "a": 7, "b": 42},
	]
	var results: Array = []
	var ok := true
	for probe_value in probes:
		var probe: Dictionary = probe_value
		var first := generate(probe.merged({"seed": probe["a"]}, true))
		var second := generate(probe.merged({"seed": probe["b"]}, true))
		var differs := false
		if not first.is_empty() and not second.is_empty():
			differs = (first["image"] as Image).get_data() != (second["image"] as Image).get_data()
		if not differs:
			ok = false
		results.append({"category": str(probe["category"]), "differs": differs,
			"seeds": [probe["a"], probe["b"]]})
	return {"ok": ok, "probes": results}


static func _expected_size(entry: Dictionary) -> Vector2i:
	match str(entry.get("category", "")):
		"rocket":
			return Vector2i(64, 32)
		"alien":
			return Vector2i(64, 64) if int(entry.get("size", 2)) == 2 else Vector2i(128, 128)
		_:
			return Vector2i(64, 64)


static func _metrics(image: Image) -> Dictionary:
	var bbox := OPS.alpha_bbox(image)
	return {
		"width": image.get_width(),
		"height": image.get_height(),
		"coverage": snappedf(OPS.coverage(image), 0.0001),
		"meanAlpha": snappedf(OPS.mean_alpha(image), 0.0001),
		"uniqueColors": OPS.unique_colors(image),
		"bbox": [bbox.position.x, bbox.position.y, bbox.size.x, bbox.size.y],
	}


static func _public_result(output: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in output.keys():
		if key == "image" or key == "baseImage":
			continue
		result[str(key)] = output[key]
	return result
