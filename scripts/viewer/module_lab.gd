extends Control
## Atelier d'inspection des modules : les 20 types du catalogue à tous leurs
## niveaux, dessinés exactement comme dans le hangar (case `GA_cell` du hangar
## + couches `HangarAssets.mounted_layers`, rotation -90° comprise). Le châssis
## de chaque module suit le niveau global du vaisseau, comme dans le hangar et
## la partie (profil sauvegardé, niveau 1 sans profil ; niveau 1 figé en rendu).
##
## Lancer :
##   godot --path . -- --module-lab
## Rendre (PNG + rapport) :
##   godot --path . -- --render-modules=docs/renders/modules
## Route : `Router.goto("modules")`.

const TILE := 70.0
const HEADER_ROW := 26.0
const LABEL_WIDTH := 158.0
const PAD := 10.0
const PREVIEW_SCALE := 3.0
## Largeur maximale du contenu : sur un écran large la scène reste centrée au
## lieu de coller la grille à gauche et l'aperçu à droite. 2000 laisse tenir
## la grille complète (1568 px) et l'aperçu (340 px) côte à côte : le rendu
## 2000 × 1700 montre les 20 niveaux à l'échelle 1:1, sans défilement.
const CONTENT_MAX_WIDTH := 2000.0
## Panneau d'aperçu à droite, gouttière entre la grille et lui, marges du
## cadre et hauteur du reste de l'interface (titre, sous-titre, rapport et
## séparations), retirée de la fenêtre pour ajuster la grille.
const SIDE_WIDTH := 340.0
const BODY_SEPARATION := 16.0
const MARGINS := 20.0
const CHROME_HEIGHT := 144.0
## Échelle minimale de l'ajustement (fenêtre très petite).
const MIN_GRID_SCALE := 0.05
## HangarOverlay._draw_cells : case déverrouillée de la grille (58 × 58).
const CELL_TEXTURE := 69

const COLOR_BG := Color("#0b0e14")
const COLOR_PANEL := Color("#161b26")
const COLOR_BORDER := Color("#2b3547")
const COLOR_TEXT := Color("#e5e9f0")
const COLOR_MUTED := Color("#8b97ab")
const COLOR_ACCENT := Color("#53d39b")
const COLOR_SELECTED := Color("#e9eef7")
## Niveau global du vaisseau appliqué au châssis de tous les modules.
var ship_level := 1
var catalog: ModuleCatalog = null
var rows: Array = []
var entry_count := 0
var layer_total := 0
var art_missing: Array = []
var generated := false
var _ship_level_fixed := false
var _content: VBoxContainer = null
var _subtitle: Label = null
var _scroll: ScrollContainer = null
var _grid_wrap: Control = null
var _grid: Control = null
var _grid_scale := 1.0
var _preview: Control = null
var _info: Label = null
var _report: Label = null
var _selected := Vector2i(0, 0)
var _hover := Vector2i(-1, -1)


class LabSurface extends Control:
	## Surface dessinée à la main : un peintre reçoit la surface pendant son
	## `_draw`, ce qui évite un nœud par vignette (347 modules).
	var painter: Callable = Callable()

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


func _ready() -> void:
	prepare()
	_load_ship_level()
	_generate_rows()


func prepare() -> void:
	## Charge le catalogue et construit l'interface, sans dépendre de l'arbre :
	## `_ready` l'appelle, les tests aussi (une scène hors arbre n'a pas de
	## `_ready`). Idempotent.
	if not rows.is_empty():
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catalog = ModuleCatalog.new()
	rows = ModuleLabData.build_rows(catalog)
	entry_count = 0
	for row in rows:
		entry_count += (row["levels"] as Array).size()
	_build_ui()
	resized.connect(_layout)
	_layout()
	_refresh()


func setup(params: Dictionary) -> void:
	## Appelé par le routeur (`Router.goto("modules")`) et par les rendus :
	## `state` applique le niveau du vaisseau qu'il porte, `renderMode` fige le
	## niveau à 1 sans lire le profil local.
	if params.has("state") and params["state"] is ShipState:
		_ship_level_fixed = true
		_apply_ship_level((params["state"] as ShipState).ship_level)
	elif bool(params.get("renderMode", false)):
		_ship_level_fixed = true
		_apply_ship_level(1)


func _load_ship_level(path: String = "") -> void:
	## Même source que le hangar et la partie : le profil sauvegardé
	## (`ShipState.PROFILE_PATH`) ; sans profil, le niveau reste 1. Sans `path`
	## explicite, ne lit rien si `setup()` a fixé le niveau, en rendu d'écrans,
	## en capture ou en test.
	if path.is_empty():
		if _ship_level_fixed or App.test_mode or App.render_screens \
				or not App.capture_ui.is_empty():
			return
		path = ShipState.PROFILE_PATH
	ship_level = _ship_level_from_file(path)
	_update_subtitle()


func _ship_level_from_file(path: String) -> int:
	## Niveau global du vaisseau lu dans un profil sauvegardé ; 1 si le
	## fichier est absent ou illisible. `ShipState` borne déjà le niveau.
	if catalog == null or not catalog.loaded:
		return 1
	var state := ShipState.new(catalog)
	if not state.load_from_file(path):
		return 1
	return state.ship_level


func _apply_ship_level(level: int) -> void:
	var clamped := clampi(level, 1, ShipState.MAX_SHIP_LEVEL)
	if clamped == ship_level:
		return
	ship_level = clamped
	_update_subtitle()
	if rows.is_empty():
		return
	generated = true
	_fill_all()


func _chassis_label() -> String:
	return "niveau du vaisseau (NIV. %d)" % ship_level


func _update_subtitle() -> void:
	if _subtitle == null:
		return
	_subtitle.text = "%d types · %d modules · dessin identique au hangar (case GA_cell + couches module_layers) · châssis : %s" % [
		rows.size(), entry_count, _chassis_label()]


func _layout() -> void:
	## Contenu centré et plafonné ; la grille entière (20 niveaux × tous les
	## types) est ajustée pour tenir dans la fenêtre sans défilement, à
	## l'échelle 1:1 quand la place suffit (rendu 2000 × 1700). La largeur du
	## contenu se resserre sur la grille réduite et l'aperçu, puis reste
	## centrée par les deux marges extensibles de la rangée. Dans l'arbre, un
	## second passage mesure la zone réelle du défilement (`_fit_actual`).
	if _content == null:
		return
	_apply_grid_scale(grid_scale_for(size))
	_resize_content()
	if is_inside_tree():
		_fit_actual.call_deferred()


func _resize_content() -> void:
	var max_content := clampf(size.x - MARGINS * 2.0, 480.0, CONTENT_MAX_WIDTH)
	var needed := grid_base_size().x * _grid_scale + BODY_SEPARATION + SIDE_WIDTH
	_content.custom_minimum_size.x = minf(max_content, needed)


func _fit_actual() -> void:
	## Ajuste sur la zone réellement laissée par les conteneurs : la hauteur
	## du titre, du sous-titre et du rapport est mesurée, pas estimée. Une
	## police ou un libellé plus haut ne peut pas rogner la grille.
	if not is_inside_tree() or _scroll == null or _content == null:
		return
	var area := _scroll.size
	var base := grid_base_size()
	if area.x <= 0.0 or area.y <= 0.0 or base.x <= 0.0 or base.y <= 0.0:
		return
	var scale_value := clampf(minf(area.x / base.x, area.y / base.y),
		MIN_GRID_SCALE, 1.0)
	if not is_equal_approx(scale_value, _grid_scale):
		_apply_grid_scale(scale_value)
	_resize_content()


func _on_scroll_resized() -> void:
	if is_inside_tree():
		_fit_actual.call_deferred()


func grid_base_size() -> Vector2:
	## Taille de la grille à l'échelle 1:1 : 20 colonnes de niveaux + libellés.
	return Vector2(LABEL_WIDTH + ModuleLabData.MAX_LEVEL * TILE + PAD,
		HEADER_ROW + rows.size() * TILE + PAD)


func grid_available_size(viewport_size: Vector2) -> Vector2:
	## Place réservée à la grille dans la fenêtre, sans l'aperçu ni le texte.
	var content_width := clampf(viewport_size.x - MARGINS * 2.0, 480.0,
		CONTENT_MAX_WIDTH)
	return Vector2(
		maxf(1.0, content_width - SIDE_WIDTH - BODY_SEPARATION),
		maxf(1.0, viewport_size.y - MARGINS * 2.0 - CHROME_HEIGHT))


func grid_scale_for(viewport_size: Vector2) -> float:
	## Échelle d'ajustement : les 20 niveaux et toutes les lignes tiennent
	## dans la fenêtre. 1.0 quand la place suffit (rendu 2000 × 1700).
	var base := grid_base_size()
	if base.x <= 0.0 or base.y <= 0.0:
		return 1.0
	var available := grid_available_size(viewport_size)
	return clampf(minf(available.x / base.x, available.y / base.y),
		MIN_GRID_SCALE, 1.0)


func grid_fits(viewport_size: Vector2) -> bool:
	## Vrai si la grille entière tient dans la place réservée à cette taille.
	var displayed := grid_base_size() * grid_scale_for(viewport_size)
	var available := grid_available_size(viewport_size)
	return displayed.x <= available.x + 0.01 and displayed.y <= available.y + 0.01


func _apply_grid_scale(scale_value: float) -> void:
	## La grille garde ses coordonnées 1:1 (dessin, survol, clic) ; seule son
	## enveloppe est mise à l'échelle pour que les 20 colonnes tiennent.
	_grid_scale = scale_value
	if _grid_wrap != null and _grid != null:
		var base := grid_base_size()
		_grid_wrap.custom_minimum_size = base * _grid_scale
		_grid.size = base
		_grid.scale = Vector2(_grid_scale, _grid_scale)
		_grid.queue_redraw()
	_update_report()


func _update_report() -> void:
	if _report == null:
		return
	_report.text = "%d types · %d modules · %d couches · %d sans art · grille %d %%" % [
		rows.size(), entry_count, layer_total, art_missing.size(),
		int(roundf(_grid_scale * 100.0))]


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = COLOR_BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	margin.add_child(row)
	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(left_spacer)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	row.add_child(_content)
	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(right_spacer)
	var title := Label.new()
	title.text = "Tous les modules — inspection"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	_content.add_child(title)

	_subtitle = Label.new()
	_subtitle.add_theme_font_size_override("font_size", 12)
	_subtitle.add_theme_color_override("font_color", COLOR_MUTED)
	_content.add_child(_subtitle)
	_update_subtitle()

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	_content.add_child(body)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.resized.connect(_on_scroll_resized)
	body.add_child(_scroll)

	_grid_wrap = Control.new()
	_grid_wrap.name = "GridWrap"
	_grid_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_grid_wrap)

	_grid = LabSurface.new()
	_grid.name = "Grid"
	_grid.custom_minimum_size = grid_base_size()
	_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_grid.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_grid.set("painter", Callable(self, "_paint_grid"))
	_grid.gui_input.connect(_on_grid_input)
	_grid.mouse_exited.connect(_on_grid_exit)
	_grid_wrap.add_child(_grid)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)

	_preview = LabSurface.new()
	_preview.name = "Preview"
	_preview.custom_minimum_size = Vector2(SIDE_WIDTH, SIDE_WIDTH)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.set("painter", Callable(self, "_paint_preview"))
	side.add_child(_preview)

	_info = Label.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", 13)
	_info.add_theme_color_override("font_color", COLOR_TEXT)
	side.add_child(_info)

	var note := Label.new()
	note.text = "Vue complète : les 20 niveaux et tous les types tiennent dans la fenêtre (réduits si elle est petite), avec l'aperçu ×3 à droite. Survolez un module pour l'agrandir, cliquez pour l'épingler. Les modules débordent volontairement de leur case, comme en jeu."
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_color_override("font_color", COLOR_MUTED)
	side.add_child(note)

	_report = Label.new()
	_report.add_theme_font_size_override("font_size", 10)
	_report.add_theme_color_override("font_color", COLOR_MUTED)
	_content.add_child(_report)


func generate_now() -> void:
	## Génère tout de suite : rendu de contrôle, capture `--capture-ui` et
	## tests. La génération progressive éventuellement en cours s'arrête au
	## prochain tour (elle voit `generated` levé).
	if generated:
		return
	generated = true
	_fill_all()


func _fill_all() -> void:
	layer_total = 0
	art_missing.clear()
	for row in rows:
		_fill_row(row)
	_refresh()


func _fill_row(row: Dictionary) -> void:
	art_missing.append_array(ModuleLabData.fill_row(row, ship_level))
	layer_total += int(row["layer_count"])


func _generate_rows() -> void:
	## Génération progressive (≈ 2,7 s pour 347 modules) : la fenêtre s'ouvre
	## tout de suite et les lignes se remplissent une à une. Sous `--capture-ui`
	## tout est généré avant la première frame, sinon la capture montre des
	## lignes encore vides.
	if not is_inside_tree() or not App.capture_ui.is_empty():
		generate_now()
		return
	generated = false
	layer_total = 0
	art_missing.clear()
	for row in rows:
		_fill_row(row)
		_refresh()
		await get_tree().process_frame
		if not is_inside_tree() or generated:
			return
	generated = true
	_refresh()


func _refresh() -> void:
	if _grid != null:
		_grid.queue_redraw()
	if _preview != null:
		_preview.queue_redraw()
	_update_info()


func _update_info() -> void:
	if _info == null:
		return
	_update_report()
	var key := _hover if _hover.x >= 0 else _selected
	var entry := _entry_at(key)
	if entry.is_empty():
		_info.text = "Aucun module."
		return
	var module: ShipModule = entry["module"]
	var layers: Array = entry.get("layers", [])
	var art_size := Vector2.ZERO
	var chassis_line := ""
	for value in layers:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		# Le châssis est la plus grande couche, mais ce n'est pas l'art du
		# module : on l'ignore pour annoncer la taille réellement dessinée.
		if bool(layer.get("base", false)):
			# Le châssis suit le niveau du vaisseau, pas celui du module.
			chassis_line = "Châssis : " + _chassis_label()
			continue
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		# Taille réellement dessinée (la texture de base est un grand PNG
		# réduit par la couche) ; la barre de vie, plus petite, est ignorée.
		var drawn: Vector2 = HangarAssets.display_size(texture) * (layer.get("scale", Vector2.ONE) as Vector2)
		if drawn.x * drawn.y > art_size.x * art_size.y:
			art_size = drawn
	var levels := _level_span(key)
	var details := "Type %d · niveaux %s" % [module.type_id, levels]
	if module.type_id == ModuleLabData.CRAFTED_TYPE:
		details += " · artisané : R = niveau, G = B = 1 (20 premiers des 38 niveaux)"
	var art_line := "%d couches" % layers.size()
	if art_size != Vector2.ZERO:
		art_line = "%d couche%s · art %d × %d px" % [layers.size(),
			"" if layers.size() == 1 else "s", int(roundf(art_size.x)),
			int(roundf(art_size.y))]
	var lines := PackedStringArray([
		ProgressRules.module_name(module.type_id, module.level),
		details,
		art_line,
	])
	if not chassis_line.is_empty():
		lines.append(chassis_line)
	lines.append("Repère : cellule 48 × 48, pas de 50 px du hangar")
	_info.text = "\n".join(lines)


func _entry_at(key: Vector2i) -> Dictionary:
	if key.x < 0 or key.y < 0 or key.x >= rows.size():
		return {}
	var slots: Array = rows[key.x]["slots"]
	if key.y >= slots.size():
		return {}
	var value: Variant = slots[key.y]
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _preview_entry() -> Dictionary:
	return _entry_at(_hover if _hover.x >= 0 else _selected)


func _level_span(key: Vector2i) -> String:
	## Niveaux réellement disponibles pour ce type (55 et 57 s'arrêtent à 3).
	if key.x < 0 or key.x >= rows.size():
		return "—"
	var available: Array = rows[key.x]["levels"]
	if available.is_empty():
		return "—"
	return "%d-%d" % [int(available[0]), int(available[available.size() - 1])]


func _tile_center(key: Vector2i) -> Vector2:
	return Vector2(LABEL_WIDTH + key.y * TILE + TILE / 2.0,
		HEADER_ROW + key.x * TILE + TILE / 2.0)


func _tile_at(point: Vector2) -> Vector2i:
	if point.x < LABEL_WIDTH or point.y < HEADER_ROW:
		return Vector2i(-1, -1)
	var column := int(floorf((point.x - LABEL_WIDTH) / TILE))
	var row := int(floorf((point.y - HEADER_ROW) / TILE))
	if column < 0 or column >= ModuleLabData.MAX_LEVEL or row < 0 or row >= rows.size():
		return Vector2i(-1, -1)
	var slots: Array = rows[row]["slots"]
	if column >= slots.size() or typeof(slots[column]) != TYPE_DICTIONARY:
		return Vector2i(-1, -1)
	return Vector2i(row, column)


func _on_grid_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_set_hover(_tile_at(motion.position))
		return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	var key := _tile_at(button.position)
	if key.x >= 0:
		_selected = key
		_refresh()


func _on_grid_exit() -> void:
	_set_hover(Vector2i(-1, -1))


func _set_hover(key: Vector2i) -> void:
	if key == _hover:
		return
	_hover = key
	_refresh()


func _paint_grid(canvas: Control) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), COLOR_PANEL)
	var font := HangarAssets.font()
	for level in range(1, ModuleLabData.MAX_LEVEL + 1):
		var header_x := LABEL_WIDTH + (level - 1) * TILE + TILE / 2.0
		canvas.draw_string(font, Vector2(header_x - 8.0, 17.0), "N%d" % level,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COLOR_MUTED)
	for row_index in range(rows.size()):
		var row: Dictionary = rows[row_index]
		var row_y := HEADER_ROW + row_index * TILE
		# Deux lignes : identifiant du type puis nom localisé (les noms longs
		# comme « ROCKET LAUNCHER » ne tiennent pas sur une seule ligne).
		canvas.draw_string(font, Vector2(PAD, row_y + TILE / 2.0 - 3.0),
			"#%d" % int(row["type_id"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
			COLOR_MUTED)
		canvas.draw_string(font, Vector2(PAD, row_y + TILE / 2.0 + 12.0),
			str(row["name"]), HORIZONTAL_ALIGNMENT_LEFT, LABEL_WIDTH - PAD * 2.0,
			10, COLOR_TEXT)
		# 55 et 57 n'ont que trois niveaux : le dire sur la ligne, sinon les
		# cases vides de N4 à N10 passent pour un défaut d'affichage.
		var levels: Array = row["levels"]
		if levels.size() < ModuleLabData.MAX_LEVEL:
			canvas.draw_string(font, Vector2(PAD, row_y + TILE / 2.0 + 26.0),
				"%d niveaux" % levels.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				COLOR_MUTED)
	# Cases d'abord, modules ensuite : l'art d'un module déborde un peu de sa
	# case, exactement comme dans la grille du hangar.
	for row_index in range(rows.size()):
		var slots: Array = rows[row_index]["slots"]
		var cell := HangarAssets.texture(CELL_TEXTURE, 0)
		if cell == null:
			continue
		var cell_size := HangarAssets.display_size(cell)
		for column in range(slots.size()):
			if typeof(slots[column]) != TYPE_DICTIONARY:
				continue
			var center := _tile_center(Vector2i(row_index, column))
			canvas.draw_set_transform(center, 0.0, Vector2.ONE)
			canvas.draw_texture_rect(cell, Rect2(-cell_size / 2.0, cell_size),
				false, Color(1, 1, 1, 0.78))
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for row_index in range(rows.size()):
		var slots: Array = rows[row_index]["slots"]
		for column in range(slots.size()):
			var value: Variant = slots[column]
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var layers: Array = (value as Dictionary).get("layers", [])
			# Même composition que HangarOverlay : l'art déborde de la case.
			HangarAssets.draw_layers(canvas, _tile_center(Vector2i(row_index, column)),
				layers)
	_draw_marker(canvas, _hover, COLOR_ACCENT, 2.0)
	_draw_marker(canvas, _selected, COLOR_SELECTED, 1.0)


func _draw_marker(canvas: Control, key: Vector2i, color: Color, width: float) -> void:
	if _entry_at(key).is_empty():
		return
	var center := _tile_center(key)
	canvas.draw_rect(Rect2(center - Vector2(TILE, TILE) / 2.0 + Vector2(3, 3),
		Vector2(TILE, TILE) - Vector2(6, 6)), color, false, width)


func _paint_preview(canvas: Control) -> void:
	var preview_size := canvas.size
	var step := 16.0
	for y in range(int(ceil(preview_size.y / step))):
		for x in range(int(ceil(preview_size.x / step))):
			if (x + y) % 2 == 0:
				canvas.draw_rect(Rect2(x * step, y * step, step, step),
					Color("#11161f"))
	canvas.draw_rect(Rect2(Vector2.ZERO, preview_size), COLOR_BORDER, false, 1.0)
	var center := preview_size / 2.0
	var entry := _preview_entry()
	if entry.is_empty():
		canvas.draw_string(HangarAssets.font(), Vector2(16, 26), "Aucun module",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_MUTED)
		return
	var cell := HangarAssets.texture(CELL_TEXTURE, 0)
	if cell != null:
		var cell_size := HangarAssets.display_size(cell)
		canvas.draw_set_transform(center, 0.0, Vector2(PREVIEW_SCALE, PREVIEW_SCALE))
		canvas.draw_texture_rect(cell, Rect2(-cell_size / 2.0, cell_size), false,
			Color(1, 1, 1, 0.45))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_line(center + Vector2(-14, 0), center + Vector2(14, 0),
		Color(1, 1, 1, 0.18), 1.0)
	canvas.draw_line(center + Vector2(0, -14), center + Vector2(0, 14),
		Color(1, 1, 1, 0.18), 1.0)
	var module: ShipModule = entry["module"]
	var layers: Array = entry.get("layers", [])
	HangarAssets.draw_layers(canvas, center, layers, PREVIEW_SCALE)
	canvas.draw_string(HangarAssets.font(), Vector2(12, preview_size.y - 12),
		"%s · #%d" % [ProgressRules.module_name(module.type_id, module.level),
			module.type_id], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COLOR_MUTED)


func _grid_actually_visible() -> bool:
	## Dans l'arbre, mesure la zone de défilement réelle : la grille affichée
	## doit tenir entière et aucune barre de défilement ne doit apparaître.
	## Hors arbre (tests), reprend la géométrie calculée.
	if is_inside_tree() and _scroll != null and _scroll.size.x > 0.0 \
			and _scroll.size.y > 0.0:
		var displayed := grid_base_size() * _grid_scale
		var scrollbar := _scroll.get_h_scroll_bar().visible \
			or _scroll.get_v_scroll_bar().visible
		return displayed.x <= _scroll.size.x + 0.5 \
			and displayed.y <= _scroll.size.y + 0.5 and not scrollbar
	if size.x > 0.0 and size.y > 0.0:
		return grid_fits(size)
	return true


func report() -> Dictionary:
	## Rapport utilisé par `--render-modules` (mêmes données que l'écran) ; le
	## contrôle complet sans interface est `--verify-modules`.
	var layout_ok := _grid_actually_visible()
	return {
		"ok": generated and rows.size() == ModuleLabData.EXPECTED_TYPES
			and ModuleLabData.state_ok(entry_count, layer_total, art_missing)
			and layout_ok,
		"types": rows.size(),
		"modules": entry_count,
		"layers": layer_total,
		"missingArt": art_missing.duplicate(),
		"shipLevel": ship_level,
		"tile": TILE,
		"gridColumns": ModuleLabData.MAX_LEVEL,
		"gridRows": rows.size(),
		"gridScale": snappedf(_grid_scale, 0.0001),
		"gridVisible": layout_ok,
		"detail": ModuleLabData.detail(rows),
	}
