extends SceneTree
## Rendu des textures de bordure (décors de niveau) en ligne de commande.
##
##   godot --headless --path . --script res://scripts/generators/border_art_cli.gd -- render
##
## Comportement : `render` écrit les PNG dans `assets/sprites/`, `verify` ne
## fait que les contrôles (tuilage, tailles) sans écrire.

const BORDERS := preload("res://scripts/generators/border_art.gd")


func _init():
	var args := OS.get_cmdline_user_args()
	var mode := "render"
	for value in args:
		if str(value) in ["render", "verify"]:
			mode = str(value)
	if mode == "verify":
		var report: Dictionary = BORDERS.verify()
		print("BORDER_VERIFY " + JSON.stringify(report))
		quit(0 if report["ok"] else 1)
		return
	var report: Dictionary = BORDERS.render_all()
	print("BORDER_RENDER " + JSON.stringify(report))
	quit(0 if report["ok"] else 1)