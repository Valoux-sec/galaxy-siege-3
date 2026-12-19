@tool
extends Control
## Scène éditable du panneau de victoire (`LevelCongrats` / `win_panel`).
##
## Ouvrir `scenes/game_win_panel.tscn` dans l'éditeur montre le panneau en
## aperçu : chaque élément visible est un nœud `Control` que l'on peut déplacer
## et redimensionner à la souris (flèches de l'éditeur pour les points), et
## l'aperçu se redessine aussitôt. En jeu, `GameUI` lit ces mêmes marqueurs et
## cache ce layout : un seul overlay dessine, le rendu ne change pas.
##
## Même motif que `hangar_hud_layout.gd` et `craft_hud_layout.gd`, qui en sont
## le modèle. La différence : ce layout ne porte pas de décor complet, seulement
## le panneau de fin, et l'aperçu est dessiné par ce script (le panneau a besoin
## d'un contrôleur en état de victoire, inexistant dans l'éditeur).
##
## Lecture runtime : `GameUI.set_win_panel_layout()` appelle
## `game_win_panel_geometry.from_layout()` avec ce nœud.

@export var preview_win_panel := true:
	set(value):
		preview_win_panel = value
		queue_redraw()

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const GAME_HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
const WIN_PANEL := preload("res://scripts/game/game_win_panel_geometry.gd")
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
	# Voile sombre.
	canvas.draw_rect(geom.scrim, GEOMETRY.END_SCRIM_COLOR, true)
	# Panneau central : même cadre vectoriel à coins vifs qu'en jeu.
	var panel := _draw_panel(geom)
	# Titre réel, comme en jeu : la texture 5 est un aplat noir.
	if font != null:
		var title := DataStore.get_text("UI_WIN_TITLE_WON", "default")
		var title_pos := Vector2(
			geom.title.x - GEOMETRY.END_TITLE_WIDTH / 2.0,
			geom.title.y + font.get_ascent(GEOMETRY.END_TITLE_SIZE) * 0.5)
		canvas.draw_string_outline(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER,
			GEOMETRY.END_TITLE_WIDTH, GEOMETRY.END_TITLE_SIZE,
			GEOMETRY.END_TITLE_OUTLINE_SIZE, GEOMETRY.END_TITLE_OUTLINE_COLOR)
		canvas.draw_string(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER,
			GEOMETRY.END_TITLE_WIDTH, GEOMETRY.END_TITLE_SIZE, GEOMETRY.END_TITLE_COLOR)
	# Lignes de texte (valeurs d'exemple : seules les positions comptent ici).
	if font != null:
		canvas.draw_string(font, geom.sector.position,
			DataStore.get_text("UI_WIN_SECTOR", "default") % [1, "00:42"],
			HORIZONTAL_ALIGNMENT_CENTER, geom.sector.size.x, GEOMETRY.END_SECTOR_SIZE,
			GEOMETRY.END_SECTOR_COLOR)
		var lines := [
			DataStore.get_text("UI_WIN_MODULES", "default") % [5, 9, 12],
			DataStore.get_text("UI_WIN_CRYSTALS", "default") % [340, 21],
			DataStore.get_text("UI_WIN_CORE_DESTROYED", "default"),
		]
		for index in range(lines.size()):
			canvas.draw_string(font, Vector2(geom.lines.position.x,
				geom.lines.position.y + index * GEOMETRY.END_LINES_STEP),
				lines[index], HORIZONTAL_ALIGNMENT_CENTER, geom.lines.size.x,
				GEOMETRY.END_LINES_SIZE, GEOMETRY.END_LINES_COLOR)
		canvas.draw_string(font, geom.pick.position, DataStore.get_text("UI_WIN_PICK", "default"),
			HORIZONTAL_ALIGNMENT_LEFT, geom.pick.size.x, GEOMETRY.END_PICK_SIZE,
			GEOMETRY.END_PICK_COLOR)
		canvas.draw_string(font, geom.error.position,
			DataStore.get_text("UI_WIN_REWARD_PENDING", "default"),
			HORIZONTAL_ALIGNMENT_LEFT, geom.error.size.x, GEOMETRY.END_ERROR_SIZE,
			GEOMETRY.END_ERROR_COLOR)
	# Bouton OK du panneau sans choix.
	GAME_HUD_SKIN.draw_win_button(canvas, geom.ok, false)
	# Deux cartes de récompense.
	for index in range(geom.slots.size()):
		_draw_slot(canvas, geom.slots[index], font)
	# Repères des cadres éditables : sans eux, l'éditeur ne montre que le dessin.
	_draw_marker_frames(canvas, geom, panel)


func _draw_panel(geom) -> Rect2:
	## Retourne la boîte du panneau, pratique pour les repères.
	var rect: Rect2 = GAME_HUD_SKIN.end_panel_frame_rect(geom)
	GAME_HUD_SKIN.draw_end_panel_frame(_canvas(), rect)
	return rect


func _draw_slot(canvas, slot: Dictionary, font) -> void:
	if slot.is_empty():
		return
	# Aperçu du module : le jeu dessine les couches du module choisi, ce qui
	# demande un contrôleur. Un cadre suffit pour placer les éléments.
	var module_rect := Rect2(slot["module"] - Vector2(32, 32), Vector2(64, 64))
	canvas.draw_rect(module_rect, Color(0.4, 0.9, 0.8, 0.16), true)
	canvas.draw_rect(module_rect, Color(0.55, 0.95, 0.85, 0.4), false, 1.0)
	if font != null:
		canvas.draw_string(font, module_rect.position + Vector2(4, 40), "MODULE",
			HORIZONTAL_ALIGNMENT_LEFT, 64, GEOMETRY.WIN_NAME_SIZE,
			GEOMETRY.WIN_NAME_COLOR)
	# Flèches vectorielles à coins vifs (direction puis repère).
	GAME_HUD_SKIN.draw_win_arrow(canvas, slot["arrow"], GEOMETRY.WIN_ARROW_TINT.a)
	GAME_HUD_SKIN.draw_win_arrow(canvas, slot["highlight"],
		GEOMETRY.WIN_HIGHLIGHT_PULSE_BASE)
	# Bouton de choix à coins vifs.
	GAME_HUD_SKIN.draw_win_button(canvas, slot["button"], false)
	# Nom (valeur d'exemple) : le jeu n'ajoute pas de ligne « Niveau ».
	if font != null:
		canvas.draw_string(font, slot["name"].position, ProgressRules.module_name(35, 1),
			HORIZONTAL_ALIGNMENT_CENTER, slot["name"].size.x,
			GEOMETRY.WIN_NAME_SIZE, GEOMETRY.WIN_NAME_COLOR)



func _draw_marker_frames(canvas, geom, panel: Rect2) -> void:
	## Contours discrets des zones déplaçables, pour voir ce qu'on sélectionne.
	var outline := Color(0.35, 0.95, 0.8, 0.28)
	for key in ["scrim", "sector", "lines", "pick", "error", "ok"]:
		var rect: Rect2 = geom[key]
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		canvas.draw_rect(rect, outline, false, 1.0)
	for index in range(geom.slots.size()):
		var slot: Dictionary = geom.slots[index]
		if slot.is_empty():
			continue
		canvas.draw_rect(slot["button"], outline, false, 1.0)
	if panel.size.x > 0.0 and panel.size.y > 0.0:
		canvas.draw_rect(panel, Color(0.4, 0.8, 1.0, 0.3), false, 1.0)
	for point in [geom.title]:
		canvas.draw_circle(point, 3.0, outline)