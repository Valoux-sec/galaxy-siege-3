extends RefCounted
## Comparaison pixel des captures de partie à une référence figée.
##
## Les contrôles de rectangles vérifient des positions ; ils ne voient ni un
## bouton qui ne se dessine plus, ni une couleur de HUD qui change. Chaque
## capture est comparée à son PNG de `docs/renders/game/baseline/` : un
## pourcentage de pixels différents au-delà du seuil fait échouer le rendu.
##
## La liste des références fait foi : une capture dont la fonction disparaît
## est signalée comme absente, et une capture nouvelle sans référence aussi.
##
## Le seuil de pixels (16 niveaux sur 255) est celui des golden images
## d'écrans (`scripts/menu/screens_renderer.gd`), pour la même raison : il
## ignore les arrondis d'anti-aliasing mais attrape un élément déplacé.

const BASELINE_DIR := "docs/renders/game/baseline"
const PIXEL_THRESHOLD := 16


static func compare(output_dir: String, names: Array, baseline_dir: String,
		threshold: float) -> Dictionary:
	## Le rapport est publié : il garde un chemin projet, pas un chemin machine.
	var display_dir := baseline_dir
	var root := ProjectSettings.globalize_path("res://")
	if display_dir.begins_with(root):
		display_dir = display_dir.trim_prefix(root)
	var report := {
		"ok": true,
		"threshold": threshold,
		"pixelThreshold": PIXEL_THRESHOLD,
		"baselineDir": display_dir,
		"captures": {},
		"failures": [],
	}
	if not DirAccess.dir_exists_absolute(baseline_dir):
		## Sans références, la protection n'existe pas : échouer vaut mieux que
		## rendre un verdict vert trompeur. `--no-game-compare` reste l'opt-out.
		report["ok"] = false
		report["failures"].append({"name": "*", "diff": 1.0,
			"reason": "dossier de références absent : " + display_dir})
		return report
	var expected := _png_names(baseline_dir)
	var rendered := {}
	for value in names:
		rendered[str(value)] = true
	var all := expected.duplicate()
	for value in names:
		var extra := str(value)
		if not all.has(extra):
			all.append(extra)
	for value in all:
		var capture_name := str(value)
		var entry := {"diff": 1.0, "changedPixels": 0, "totalPixels": 0, "ok": false}
		if not expected.has(capture_name):
			entry["reason"] = "capture sans référence"
		elif not rendered.has(capture_name):
			entry["reason"] = "capture absente du rendu"
		else:
			var rendered_path := output_dir.path_join(capture_name + ".png")
			var baseline_path := baseline_dir.path_join(capture_name + ".png")
			if not FileAccess.file_exists(rendered_path):
				entry["reason"] = "fichier de capture absent"
			elif not FileAccess.file_exists(baseline_path):
				entry["reason"] = "référence absente"
			else:
				var rendered_image := Image.load_from_file(rendered_path)
				var baseline_image := Image.load_from_file(baseline_path)
				if rendered_image == null or baseline_image == null \
						or rendered_image.is_empty() or baseline_image.is_empty():
					entry["reason"] = "image illisible"
				elif rendered_image.get_size() != baseline_image.get_size():
					entry["reason"] = "taille %s / %s" % [
						rendered_image.get_size(), baseline_image.get_size()]
				else:
					rendered_image.convert(Image.FORMAT_RGBA8)
					baseline_image.convert(Image.FORMAT_RGBA8)
					var total := rendered_image.get_width() * rendered_image.get_height()
					var changed := _changed_pixels(rendered_image, baseline_image)
					entry["changedPixels"] = changed
					entry["totalPixels"] = total
					entry["diff"] = float(changed) / float(maxi(1, total))
					entry["ok"] = float(entry["diff"]) <= threshold
		report["captures"][capture_name] = entry
		if not bool(entry["ok"]):
			report["ok"] = false
			var failure := {"name": capture_name, "diff": entry["diff"]}
			if entry.has("reason"):
				failure["reason"] = entry["reason"]
			report["failures"].append(failure)
	return report


static func _png_names(dir: String) -> Array:
	var names: Array = []
	var access := DirAccess.open(dir)
	if access == null:
		return names
	for file in access.get_files():
		if file.get_extension().to_lower() == "png":
			names.append(file.get_basename())
	names.sort()
	return names


static func _changed_pixels(a: Image, b: Image) -> int:
	## Compte les pixels dont une composante RVB dépasse le seuil, comme
	## `_compare_images` des golden images d'écrans. L'alpha est ignoré : les
	## captures de partie sont opaques.
	var data_a := a.get_data()
	var data_b := b.get_data()
	var size := mini(data_a.size(), data_b.size())
	var changed := 0
	var index := 0
	while index + 3 < size:
		if absi(data_a[index] - data_b[index]) > PIXEL_THRESHOLD \
				or absi(data_a[index + 1] - data_b[index + 1]) > PIXEL_THRESHOLD \
				or absi(data_a[index + 2] - data_b[index + 2]) > PIXEL_THRESHOLD:
			changed += 1
		index += 4
	return changed
