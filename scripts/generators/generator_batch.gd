class_name GeneratorBatch
extends RefCounted
## Jeu de validation reproductible : 12 seeds par catégorie (armes, modules,
## roquettes, aliens). Le même appel produit toujours la même image.

const TG := preload("res://scripts/generators/texture_generator.gd")
const OPS := preload("res://scripts/generators/image_ops.gd")
const AS3R := preload("res://scripts/generators/as3_random.gd")
## Bordures de décor remasterisées (haute résolution, seamless).
const BORDER_ART := preload("res://scripts/generators/border_art.gd")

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
	# Les bordures de décor : tailles et surtout TUILAGE (une bordure non
	# seamless montrerait un raccord au milieu de l'écran).
	var border_report: Dictionary = BORDER_ART.verify()
	checked += int(border_report.get("checked", 0))
	if not border_report.get("ok", false):
		for failure_value in border_report["failures"]:
			var border_failure: Dictionary = failure_value
			failures.append({"entry": {"category": "borders",
				"name": str(border_failure.get("name", ""))},
				"reason": str(border_failure.get("reason", ""))})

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
