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

## `ref` est le nom du PNG de reference (nom de scene d'origine, pas la route).
## `modules` n'a pas de reference : il est rendu mais pas compare.
const SCREENS := [
	{"route": "settings", "scene": "res://scenes/settings.tscn", "ref": "settings"},
	{"route": "game", "scene": "res://scenes/game.tscn", "ref": "level1"},
	{"route": "trophies", "scene": "res://scenes/trophies.tscn", "ref": "trophyRoom"},
	{"route": "main_menu", "scene": "res://scenes/main_menu.tscn", "ref": "mainMenu"},
	{"route": "winroom", "scene": "res://scenes/winroom.tscn", "ref": "winroom"},
	{"route": "craft", "scene": "res://scenes/craft.tscn", "ref": "craft"},
	{"route": "map", "scene": "res://scenes/map.tscn", "ref": "mapScene"},
	{"route": "farm", "scene": "res://scenes/farm.tscn", "ref": ""},
	{"route": "shop", "scene": "res://scenes/shop.tscn", "ref": "shop"},
	{"route": "hangar", "scene": "res://scenes/hangar.tscn", "ref": "hangar"},
	{"route": "modules", "scene": "res://scenes/module_lab.tscn", "ref": ""},
	{"route": "records", "scene": "res://scenes/records.tscn", "ref": "recordsRoom"},
	{"route": "details", "scene": "res://scenes/details.tscn", "ref": "details"},
]

const REFERENCE_DIR := "docs/renders/reference"
## Seuil en fraction de pixels differents. Le rendu est deterministe (RNG seme)
## donc le bruit de fond mesure est ~0.0001 ; 0.002 = 0.2% des pixels, ce qui
## attrape un objet deplace d'une quarantaine de pixels tout en tolerant les
## arrondis d'anti-aliasing.
const DEFAULT_THRESHOLD := 0.002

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
	if output_dir.is_empty():
		output_dir = App.absolute_path("docs/renders/screens")
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[ScreensRender] dossier impossible : %s" % output_dir)
		get_tree().quit(2)
		return

	var catalog := ModuleCatalog.new()

	for entry in SCREENS:
		var route: String = entry["route"]
		var scene_path: String = entry["scene"]
		var ref_name: String = str(entry.get("ref", ""))
		var image := await _render_screen(scene_path, catalog)
		if image == null:
			failures.append({"case": route, "label": "rendu", "ok": false})
			continue
		var path := output_dir.path_join("%s.png" % route)
		image.save_png(path)

		if compare and not ref_name.is_empty():
			var ref_path := App.absolute_path("%s/%s.png" % [REFERENCE_DIR, ref_name])
			if not FileAccess.file_exists(ref_path):
				failures.append({"case": route, "label": "reference absente", "ok": false})
				continue
			var reference := Image.load_from_file(ref_path)
			var diff := _compare_images(image, reference)
			var ok: bool = diff <= DEFAULT_THRESHOLD
			if not ok:
				failures.append({"case": route, "label": "ecart visuel %.4f" % diff,
					"ok": false})
			print("[ScreensRender] %s diff=%.4f %s" % [route, diff,
				"OK" if ok else "FAIL"])

	print("SCREENS_RENDER " + JSON.stringify({
		"ok": failures.is_empty(),
		"screens": SCREENS.size(),
		"failures": failures,
	}))
	get_tree().quit(0 if failures.is_empty() else 1)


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


func _compare_images(a: Image, b: Image) -> float:
	## Retourne la fraction de pixels significativement differents (>16/255).
	if a.get_width() != b.get_width() or a.get_height() != b.get_height():
		return 1.0
	var diff_pixels := 0
	var total := a.get_width() * a.get_height()
	for y in range(a.get_height()):
		for x in range(a.get_width()):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)),
				absf(ca.b - cb.b))
			if d > 0.0627451:
				diff_pixels += 1
	return float(diff_pixels) / float(total)