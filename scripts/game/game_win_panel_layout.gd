@tool
extends Control
## Scène éditable du panneau de fin de mission de campagne.
##
## Ouvrir `scenes/game_win_panel.tscn` dans l'éditeur montre le panneau refondu
## en aperçu (mêmes cadres et blocs que le jeu, avec des valeurs d'exemple).
## Chaque zone éditable est un marqueur `Control` que l'on peut déplacer et
## redimensionner ; en jeu, `GameUI` lit ces marqueurs et cache ce layout : un
## seul overlay dessine, le rendu ne change pas.
##
## Lecture runtime : `GameUI.set_win_panel_layout()` appelle
## `game_win_panel_geometry.from_layout()` avec ce nœud.

@export var preview_win_panel := true:
	set(value):
		preview_win_panel = value
		queue_redraw()

const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")
const WIN_SKIN := preload("res://scripts/game/game_win_skin.gd")
const ASSETS := preload("res://scripts/hangar/hangar_assets.gd")

## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image. `null` garde le dessin normal.
var draw_target = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Engine.is_editor_hint():
		# Le jeu lit les cadres mais ne dessine rien ici.
		visible = false
		return
	queue_redraw()


func read_geometry():
	## Conteneur de géométrie rempli depuis les marqueurs de cette scène.
	## Type volontairement déduit à l'appel : `:=` sur une valeur non typée
	## échoue à la compilation.
	return WIN_PANEL.from_layout(self)


func _canvas():
	return draw_target if draw_target != null else self


func _draw() -> void:
	if not preview_win_panel:
		return
	if not Engine.is_editor_hint() and draw_target == null:
		return
	var canvas = _canvas()
	var geom = read_geometry()
	var font := ASSETS.font()
	WIN_SKIN.draw_preview(canvas, geom, font, 1.5)
