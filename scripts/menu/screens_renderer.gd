extends Node
## Rendu hors écran de tous les écrans interactifs + comparaison aux references.
##
## Lancer :
##   godot --path . -- --render-screens=docs/renders/screens
##   godot --path . -- --render-screens=docs/renders/screens --verify-screens-compare
##
## Chaque ecran est rendu dans un SubViewport 820 x 480 (comme les references
## de l'etape 1). En mode --verify-screens-compare, chaque image est comparee
## pixel a pixel a docs/renders/reference/<route>.png et un ecart au-dela du
## seuil fait echouer la verification.
##
## Pourquoi ce fichier existe : les suites headless (--verify-screens etc.) ne
## controlent que la STRUCTURE des ecrans (noeuds, signaux, champs). Elles n ont
## jamais detecte les regressions "boutons invisibles" de decembre, parce
## qu'un overlay qui ne dessine rien passe toutes les verifications de
## structure. Seule une comparaison de pixels peut l attraper.
##
## Contrat : chaque ecran anime doit figer son horloge quand `renderMode`
## est vrai (`set_render_mode`). Les frames reelles qui precedent `setup()`
## font varier une horloge non gelee d'une execution a l autre.

## Table unique scene -> route et écarts connus bornés, partagée avec
## `tools/compare_renders.py`. `ref` est le nom du PNG de référence (nom de
## scène d'origine, pas la route). `modules` et `farm` n'ont pas de référence :
## ils sont rendus mais pas comparés.
const SCREENS_TABLE := "res://Data/render_screens.json"

const REFERENCE_DIR := "docs/renders/reference"
## Seuils du rapport publié : 0,2 % de pixels au-delà de 16/255 et écart
## absolu moyen <= 2,0, alignés sur `tools/compare_renders.py`.
const DEFAULT_THRESHOLD_PCT := 0.2
const DEFAULT_MEAN_ABS := 2.0
## Écarts connus chargés depuis `knownDifferences` de `Data/render_screens.json`
## (source unique partagée avec `tools/compare_renders.py`). Clés = nom de
## référence, pas la route. Un écart n'est accepté que sous ses deux plafonds.
var _known_differences: Dictionary = {}

var compare := false
var failures: Array = []


func _ready() -> void:
	_parse_local_args()
	await _run()


var output_dir := ""


func _parse_local_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--verify-screens-compare":
			compare = true
		elif arg.begins_with("--render-screens="):
			## Dossier de sortie explicite : indispensable depuis un export
			## (res:// y pointe sur le dossier de l'executable, pas le depot).
			output_dir = arg.trim_prefix("--render-screens=")


func _run() -> void:
	_reset_preview_state()
	if output_dir.is_empty():
		output_dir = App.absolute_path("docs/renders/screens")
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[ScreensRender] dossier impossible : %s" % output_dir)
		get_tree().quit(2)
		return

	var catalog := ModuleCatalog.new()
	var screens := _load_screens()
	if screens.is_empty():
		print("SCREENS_RENDER " + JSON.stringify({
			"ok": false, "screens": 0, "failures": failures}))
		get_tree().quit(2)
		return
	var routes: Array = []
	var refs := {}
	var scenes_map := {}
	for entry in screens:
		var route: String = entry["route"]
		routes.append(route)
		refs[route] = str(entry["ref"])
		scenes_map[route] = str(entry["scene"])
	## Un ancien manifeste ne doit pas survivre a un rendu incomplet.
	var manifest_path := output_dir.path_join("manifest.json")
	if FileAccess.file_exists(manifest_path):
		DirAccess.remove_absolute(manifest_path)

	var rendered := 0
	for entry in screens:
		var route: String = entry["route"]
		var scene_path: String = entry["scene"]
		var ref_name: String = str(entry.get("ref", ""))
		var image := await _render_screen(scene_path, catalog)
		if image == null:
			failures.append({"case": route, "label": "rendu", "ok": false})
			continue
		var path := output_dir.path_join("%s.png" % route)
		if image.save_png(path) != OK:
			failures.append({"case": route, "label": "ecriture PNG", "ok": false})
			continue
		rendered += 1

		if compare and not ref_name.is_empty():
			var ref_path := App.absolute_path("%s/%s.png" % [REFERENCE_DIR, ref_name])
			if not FileAccess.file_exists(ref_path):
				failures.append({"case": route, "label": "reference absente", "ok": false})
				continue
			var reference := Image.load_from_file(ref_path)
			var metrics := _compare_metrics(image, reference)
			var mean_abs := float(metrics["meanAbs"])
			var pct_over16 := float(metrics["pctOver16"])
			var standard_ok := mean_abs <= DEFAULT_MEAN_ABS \
				and pct_over16 <= DEFAULT_THRESHOLD_PCT
			var known: Dictionary = _known_differences.get(ref_name, {})
			var known_ok := false
			if not standard_ok and not known.is_empty():
				known_ok = mean_abs <= float(known["maxMeanAbs"]) \
					and pct_over16 <= float(known["maxPctOver16"])
			var ok: bool = standard_ok or known_ok
			if not ok:
				failures.append({"case": route,
					"label": "ecart visuel %.4f%% / moyenne %.3f" % [pct_over16, mean_abs],
					"ok": false})
			var status := "OK" if standard_ok else (
				"OK (ecart connu borne)" if known_ok else "FAIL")
			print("[ScreensRender] %s diff=%.4f%% mean=%.3f %s" % [route,
				pct_over16, mean_abs, status])

	if rendered == screens.size():
		## Manifeste relu par `tools/compare_renders.py` : il prouve que le rendu
		## complet a utilise la meme table (routes, scenes et references).
		var manifest := {"table": SCREENS_TABLE, "routes": routes,
			"scenes": scenes_map, "refs": refs}
		var manifest_file := FileAccess.open(manifest_path, FileAccess.WRITE)
		if manifest_file == null:
			failures.append({"case": "manifeste", "label": "ecriture impossible",
				"ok": false})
		else:
			manifest_file.store_string(JSON.stringify(manifest, "  ", false) + "\n")
			manifest_file.close()

	print("SCREENS_RENDER " + JSON.stringify({
		"ok": failures.is_empty(),
		"screens": screens.size(),
		"failures": failures,
	}))
	await get_tree().process_frame
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0 if failures.is_empty() else 1)


func _reset_preview_state() -> void:
	## Références en anglais par défaut, langue de capture optionnelle via
	## `--capture-language=fr` ou `--capture-language=ru`. Les réglages audio sont
	## remis par défaut sans écriture disque.
	Audio.apply_settings({})


func _load_screens() -> Array:
	## La table vit dans `Data/render_screens.json` : la renommer dans ce seul
	## fichier met a jour le rendu et la comparaison Python ensemble.
	if not FileAccess.file_exists(SCREENS_TABLE):
		return _table_failure("table absente : %s" % SCREENS_TABLE)
	var text := FileAccess.get_file_as_string(SCREENS_TABLE)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return _table_failure("JSON invalide : %s" % SCREENS_TABLE)
	_known_differences = {}
	var known_raw: Variant = (parsed as Dictionary).get("knownDifferences", {})
	if not known_raw is Dictionary:
		return _table_failure("objet knownDifferences invalide")
	for known_key in (known_raw as Dictionary).keys():
		var ref_key := str(known_key)
		var spec_value: Variant = (known_raw as Dictionary)[known_key]
		if ref_key.is_empty() or not spec_value is Dictionary:
			return _table_failure("ecart connu invalide : %s" % ref_key)
		var spec := spec_value as Dictionary
		var reason_value: Variant = spec.get("reason", "")
		var mean_value: Variant = spec.get("maxMeanAbs", null)
		var pct_value: Variant = spec.get("maxPctOver16", null)
		if not reason_value is String or str(reason_value).strip_edges().is_empty():
			return _table_failure("ecart connu %s : raison absente" % ref_key)
		var mean_type := typeof(mean_value)
		var pct_type := typeof(pct_value)
		if (mean_type != TYPE_FLOAT and mean_type != TYPE_INT) \
				or (pct_type != TYPE_FLOAT and pct_type != TYPE_INT):
			return _table_failure("ecart connu %s : plafonds invalides" % ref_key)
		var mean_limit := float(mean_value)
		var pct_limit := float(pct_value)
		if mean_limit < 0.0 or pct_limit < 0.0:
			return _table_failure("ecart connu %s : plafond negatif" % ref_key)
		_known_differences[ref_key] = {"reason": str(reason_value),
			"maxMeanAbs": mean_limit, "maxPctOver16": pct_limit}
	var raw: Variant = (parsed as Dictionary).get("screens", [])
	if not raw is Array or (raw as Array).is_empty():
		return _table_failure("liste screens absente")
	var result: Array = []
	var seen_routes := {}
	var seen_refs := {}
	for index in range((raw as Array).size()):
		var entry: Variant = (raw as Array)[index]
		if not entry is Dictionary:
			return _table_failure("entree %d : objet attendu" % index)
		var route_raw: Variant = (entry as Dictionary).get("route", "")
		var scene_raw: Variant = (entry as Dictionary).get("scene", "")
		var ref_raw: Variant = (entry as Dictionary).get("ref", "")
		if not route_raw is String or not scene_raw is String or not ref_raw is String:
			return _table_failure(
				"entree %d : route, scene et ref doivent etre des chaines" % index)
		var route := str(route_raw)
		var scene_path := str(scene_raw)
		var ref_name := str(ref_raw)
		if route.is_empty() or scene_path.is_empty():
			return _table_failure("entree %d : route ou scene vide" % index)
		if seen_routes.has(route):
			return _table_failure("route en double : %s" % route)
		## La table doit suivre `Router.ROUTES` : sinon le rendu et la
		## comparaison decriraient une route que le jeu n'ouvre pas.
		if str(Router.ROUTES.get(route, "")) != scene_path:
			return _table_failure("route %s : scene differente de Router.ROUTES" % route)
		if not ref_name.is_empty() and seen_refs.has(ref_name):
			return _table_failure("reference en double : %s" % ref_name)
		## `ResourceLoader.exists` suit les remaps d'un export (`.tscn` -> `.scn`)
		## la ou `FileAccess.file_exists` peut echouer dans le PCK.
		if not ResourceLoader.exists(scene_path):
			return _table_failure("scene absente : %s" % scene_path)
		seen_routes[route] = true
		if not ref_name.is_empty():
			seen_refs[ref_name] = true
		result.append({"route": route, "scene": scene_path, "ref": ref_name})
	for known_key in _known_differences.keys():
		if not seen_refs.has(known_key):
			return _table_failure("ecart connu sans reference : %s" % str(known_key))
	return result


func _table_failure(label: String) -> Array:
	push_error("[ScreensRender] table : %s" % label)
	failures.append({"case": "table", "label": label, "ok": false})
	return []


func _render_screen(scene_path: String, catalog: ModuleCatalog) -> Image:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("[ScreensRender] scene introuvable : %s" % scene_path)
		return null
	var viewport := SubViewport.new()
	viewport.size = App.STAGE_SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var screen := packed.instantiate() as Control
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Laisser deux frames aux _ready() puis setup()
	await get_tree().process_frame
	await get_tree().process_frame
	var state := ShipState.create_default(catalog)
	if screen.has_method("setup"):
		screen.call("setup", {"renderMode": true, "state": state})
	# Deux frames de plus pour que _draw() ait tourne avec l'etat
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var texture := viewport.get_texture().get_image()
	viewport.queue_free()
	return texture


func _compare_metrics(a: Image, b: Image) -> Dictionary:
	## Memes metriques que `tools/compare_renders.py` : moyenne des ecarts
	## absolus par canal (0-255) et pourcentage de pixels au-dela de 16/255.
	if a.get_width() != b.get_width() or a.get_height() != b.get_height():
		return {"meanAbs": 255.0, "pctOver16": 100.0}
	var diff_pixels := 0
	var sum_abs := 0.0
	var total := a.get_width() * a.get_height()
	for y in range(a.get_height()):
		for x in range(a.get_width()):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var max_diff := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)),
				absf(ca.b - cb.b))
			# Seuil strict > 16/255, comme `compare_renders.py` (HARD_THRESHOLD) ;
			# marge de float pour ne pas compter un ecart de 16/255 exact.
			if max_diff > 0.06275:
				diff_pixels += 1
			sum_abs += (absf(ca.r - cb.r) + absf(ca.g - cb.g)
				+ absf(ca.b - cb.b)) / 3.0
	return {
		"meanAbs": sum_abs / float(maxi(total, 1)) * 255.0,
		"pctOver16": float(diff_pixels) / float(maxi(total, 1)) * 100.0,
	}