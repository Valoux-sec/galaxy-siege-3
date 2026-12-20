extends Node
## Rendu hors écran de l'atelier des modules : une image de toute la grille
## (20 types × 20 niveaux, colonnes N11 à N20 comprises) et un rapport JSON
## qui vérifie la présence de l'art et la vue complète.
##
## Lancer :
##   godot --path . -- --render-modules=docs/renders/modules
##
## Le SubViewport est plus grand que la fenêtre (2000 × 1700) pour que la
## grille entière tienne dans l'image à l'échelle 1:1 (1568 × 1436 px, plus
## l'aperçu 340 px) ; aucun état utilisateur n'est lu ni écrit.
## En `--headless` il n'y a pas de renderer : le rapport est écrit, l'image
## est sautée.

const LAB_SCENE := preload("res://scenes/module_lab.tscn")
const RENDER_SIZE := Vector2i(2000, 1700)
const IMAGE_NAME := "module-lab.png"
const REPORT_NAME := "module-lab-report.json"


func _ready() -> void:
	_run()


func _run() -> void:
	var output_dir := App.absolute_path(App.module_output)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output_dir)
	if mkdir_error != OK:
		push_error("[ModuleLabRender] dossier impossible : %s" % output_dir)
		get_tree().quit(2)
		return

	var viewport := SubViewport.new()
	viewport.size = RENDER_SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var screen := LAB_SCENE.instantiate() as Control
	# Rendu reproductible : châssis au niveau 1 du vaisseau, sans lire le profil.
	screen.call("setup", {"renderMode": true})
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Génération synchrone : le rendu n'a pas besoin de la progression ligne à
	# ligne, et l'image ne peut pas être prise en pleine génération.
	screen.call("generate_now")
	await get_tree().process_frame
	await get_tree().process_frame
	var report: Dictionary = screen.call("report")

	var image_name := ""
	if DisplayServer.get_name() == "headless":
		print("[ModuleLabRender] headless : image sautée")
	else:
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image == null or image.is_empty():
			push_error("[ModuleLabRender] image vide")
			get_tree().quit(1)
			return
		var path := output_dir.path_join(IMAGE_NAME)
		var save_error := image.save_png(path)
		print("[ModuleLabRender] %s (%dx%d, %s)" % [path, image.get_width(),
			image.get_height(), error_string(save_error)])
		image_name = IMAGE_NAME

	report["image"] = image_name
	report["viewport"] = [RENDER_SIZE.x, RENDER_SIZE.y]
	var report_path := output_dir.path_join(REPORT_NAME)
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("MODULE_LAB_REPORT " + JSON.stringify(report))
	get_tree().quit(0 if bool(report.get("ok", false)) else 1)
