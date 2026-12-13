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


func _draw() -> void:
	if not Engine.is_editor_hint() or not preview_win_panel:
		return
	var geom = read_geometry()
	var font := ASSETS.font()
	# Voile sombre.
	draw_rect(geom.scrim, GEOMETRY.END_SCRIM_COLOR, true)
	# Panneau central : même 9-slice et même échelle relative qu'en jeu.
	var panel := _draw_panel(geom)
	# Titre réel, comme en jeu : la texture 5 est un aplat noir.
	if font != null:
		var title := "COMPLETE"
		var title_pos := Vector2(
			geom.title.x - GEOMETRY.END_TITLE_WIDTH / 2.0,
			geom.title.y + font.get_ascent(GEOMETRY.END_TITLE_SIZE) * 0.5)
		draw_string_outline(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER,
			GEOMETRY.END_TITLE_WIDTH, GEOMETRY.END_TITLE_SIZE,
			GEOMETRY.END_TITLE_OUTLINE_SIZE, GEOMETRY.END_TITLE_OUTLINE_COLOR)
		draw_string(font, title_pos, title, HORIZONTAL_ALIGNMENT_CENTER,
			GEOMETRY.END_TITLE_WIDTH, GEOMETRY.END_TITLE_SIZE, GEOMETRY.END_TITLE_COLOR)
	# Lignes de texte (valeurs d'exemple : seules les positions comptent ici).
	if font != null:
		draw_string(font, geom.sector.position, "SECTEUR 01  ·  00:42",
			HORIZONTAL_ALIGNMENT_CENTER, geom.sector.size.x, GEOMETRY.END_SECTOR_SIZE,
			GEOMETRY.END_SECTOR_COLOR)
		var lines := [
			"Modules : 5 / 9",
			"Ressources récupérées : 12",
			"Cristaux : 340",
			"Récompense : 21 cristaux",
			"Cœur alien détruit",
		]
		for index in range(lines.size()):
			draw_string(font, Vector2(geom.lines.position.x,
				geom.lines.position.y + index * GEOMETRY.END_LINES_STEP),
				lines[index], HORIZONTAL_ALIGNMENT_CENTER, geom.lines.size.x,
				GEOMETRY.END_LINES_SIZE, GEOMETRY.END_LINES_COLOR)
		draw_string(font, geom.pick.position, "Choisissez une amélioration :",
			HORIZONTAL_ALIGNMENT_LEFT, geom.pick.size.x, GEOMETRY.END_PICK_SIZE,
			GEOMETRY.END_PICK_COLOR)
		draw_string(font, geom.error.position, "Récompense impossible pour l'instant",
			HORIZONTAL_ALIGNMENT_LEFT, geom.error.size.x, GEOMETRY.END_ERROR_SIZE,
			GEOMETRY.END_ERROR_COLOR)
	# Bouton OK du panneau sans choix.
	var ok := ASSETS.texture(GEOMETRY.WIN_BTN_ANIM)
	if ok != null:
		GAME_HUD_SKIN.draw_button(self, ok, geom.ok, Color(1, 1, 1, 0.92))
	# Deux cartes de récompense.
	for index in range(geom.slots.size()):
		_draw_slot(geom.slots[index], font, ok)
	# Repères des cadres éditables : sans eux, l'éditeur ne montre que le dessin.
	_draw_marker_frames(geom, panel)


func _draw_panel(geom) -> Rect2:
	## Retourne la boîte du panneau, pratique pour les repères.
	var texture := ASSETS.texture(GEOMETRY.WIN_SLICE9_ANIM)
	if texture == null:
		return Rect2()
	var natural: Vector2 = texture.get_size()
	if natural.x <= 0.0 or natural.y <= 0.0:
		return Rect2()
	draw_set_transform(geom.panel.get_center(), 0.0,
		Vector2(geom.panel.size.x / natural.x, geom.panel.size.y / natural.y))
	draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
		Color(1, 1, 1, 0.88))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return geom.panel


func _draw_slot(slot: Dictionary, font, button_texture) -> void:
	if slot.is_empty():
		return
	# Aperçu du module : le jeu dessine les couches du module choisi, ce qui
	# demande un contrôleur. Un cadre suffit pour placer les éléments.
	var module_rect := Rect2(slot["module"] - Vector2(32, 32), Vector2(64, 64))
	draw_rect(module_rect, Color(0.4, 0.9, 0.8, 0.16), true)
	draw_rect(module_rect, Color(0.55, 0.95, 0.85, 0.4), false, 1.0)
	if font != null:
		draw_string(font, module_rect.position + Vector2(4, 40), "MODULE",
			HORIZONTAL_ALIGNMENT_LEFT, 64, GEOMETRY.WIN_NAME_SIZE,
			GEOMETRY.WIN_NAME_COLOR)
	# Flèche animée : première image, la position est ce qui se règle ici.
	var arrow := ASSETS.texture(GEOMETRY.WIN_ARROW_ANIM, 0)
	if arrow != null:
		_draw_centered(arrow, slot["arrow"], GEOMETRY.WIN_ARROW_TINT)
	# Halo pulsé.
	var highlight := ASSETS.texture(GEOMETRY.WIN_HIGHLIGHT_ANIM, 0)
	if highlight != null:
		_draw_centered(highlight, slot["highlight"],
			Color(1, 1, 1, GEOMETRY.WIN_HIGHLIGHT_PULSE_BASE))
	# Bouton de choix.
	if button_texture != null:
		GAME_HUD_SKIN.draw_button(self, button_texture, slot["button"],
			Color(1, 1, 1, GEOMETRY.WIN_BUTTON_ALPHA_IDLE))
	# Nom (valeur d'exemple) : le jeu n'ajoute pas de ligne « Niveau ».
	if font != null:
		draw_string(font, slot["name"].position, "Tourelle laser",
			HORIZONTAL_ALIGNMENT_CENTER, slot["name"].size.x,
			GEOMETRY.WIN_NAME_SIZE, GEOMETRY.WIN_NAME_COLOR)



func _draw_centered(texture: Texture2D, center: Vector2, tint: Color) -> void:
	var size: Vector2 = texture.get_size()
	var rect := Rect2(center - size / 2.0, size)
	draw_texture_rect(texture, rect, false, tint)


func _draw_marker_frames(geom, panel: Rect2) -> void:
	## Contours discrets des zones déplaçables, pour voir ce qu'on sélectionne.
	var outline := Color(0.35, 0.95, 0.8, 0.28)
	for key in ["scrim", "sector", "lines", "pick", "error", "ok"]:
		var rect: Rect2 = geom[key]
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		draw_rect(rect, outline, false, 1.0)
	for index in range(geom.slots.size()):
		var slot: Dictionary = geom.slots[index]
		if slot.is_empty():
			continue
		draw_rect(slot["button"], outline, false, 1.0)
	if panel.size.x > 0.0 and panel.size.y > 0.0:
		draw_rect(panel, Color(0.4, 0.8, 1.0, 0.3), false, 1.0)
	for point in [geom.title]:
		draw_circle(point, 3.0, outline)