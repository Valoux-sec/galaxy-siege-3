class_name HangarOverlay
extends Control
## Couche interactive du hangar : grille, modules, glisser-déposer, sélection
## et informations. Le décor statique (planètes, boutons, panneaux) est rendu
## en dessous par le SceneView de l'étape 1.

signal state_changed
signal selection_changed(module_id: String)
signal launch_requested
signal map_requested
signal shop_requested
signal settings_requested
signal craft_requested
signal modules_requested

## `go` (757, 422, rect 90 x 78), `mapScene`/`shop`/`settings` (585/654/516, 441).
const LAUNCH_RECT := Rect2(712, 383, 90, 78)
const MAP_RECT := Rect2(554, 415, 60, 52)
const SHOP_RECT := Rect2(623, 415, 60, 52)
const SETTINGS_RECT := Rect2(485, 415, 60, 52)
## `labBtn` de la scène : bouton `Btn_craft` (654, 388, rect 60 x 52). Il
## n'apparaît que si `engineers > 3` (Hangar.labIsVisible) ; la zone s'arrête
## au-dessus du bouton boutique (415).
const LAB_RECT := Rect2(623, 362, 60, 52)
## Bouton d'inspection des modules (route `modules`), dessiné par l'overlay
## au-dessus du bouton carte : il ne touche pas `LAB_RECT` (atelier craft).
const MODULES_RECT := Rect2(554, 362, 60, 52)
const SELL_RECT := Rect2(462, 401, 112, 24)
const CONTAINER_RECT := Rect2(78, 318, 150, 22)
## Durée du rappel visuel sur l'atelier quand il vient d'être débloqué.
const LAB_FLASH_DURATION := 3.0

const GRID_ORIGIN := Vector2(278, 110)
const CELL := 50.0
const GRID_RECT := Rect2(253, 85, 450, 250)
const DRAG_THRESHOLD := 7.0
## L'Acceptor d'origine accepte 4 colonnes dans un rectangle de 200 px, mais
## le panneau visible du hangar s'arrête vers x=180 : la 4e colonne dessinait
## son module hors de l'HUD. On garde le pas de 50 px, on décale l'origine à
## x=32 pour la marge d'un sprite 64 et on passe à 3 colonnes.
const STORE_COLUMNS := 3
## Zone visible du panneau d'inventaire (bordures comprises), pour les tests
## de débordement.
const STORE_HUD_RECT := Rect2(0, 18, 180, 347)
## Le plus grand sprite de module est un carré de 64 x 64 : on garde 32 px
## de marge autour de chaque centre du stock, même pour les canons générés.
## Les canons de haut niveau sont décalés par leur `midPoint` ; la couche de
## découpe ci-dessous arrête donc aussi tout art qui dépasserait encore.
const STORE_ART_HALF := 32.0


class StoreLayer extends Control:
	## Peintre séparé : le parent `clip_contents` découpe ce nœud à l'HUD, ce
	## qu'un `_draw` direct sur HangarOverlay ne permettrait pas.
	var painter: Callable = Callable()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var state: ShipState = null
var selected_id := ""
var drag_id := ""
var press_id := ""
var press_position := Vector2.ZERO
var drag_position := Vector2.ZERO
var mouse_position := Vector2.ZERO
var mouse_inside := false
var _touch_active := false
var _launch_down := false
var _map_down := false
var _shop_down := false
var _settings_down := false
var _lab_down := false
var _modules_down := false
var _sell_down := false
var _container_down := false
var _hover_key := ""
var _flash_cells: Array = []
var _flash_timer := 0.0
var _lab_flash_timer := 0.0
var _status_message := ""
var _status_timer := 0.0
## Le temps du hangar (flamme des réacteurs, éclats, messages) s'écoule en jeu :
## l'objet `engine` de l'original garde son clip dans le hangar, donc la timeline
## `engine.f.tl` y tourne. En mode rendu il est figé pour que les captures
## restent reproductibles au pixel près.
var time_frozen := false
var flame_clock := 0.0
var _status_error := false
var _store_clip: Control = null
var _store_layer: StoreLayer = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_mouse_entered)
	mouse_exited.connect(_mouse_exited)
	_build_store_layer()
	set_process(true)
	queue_redraw()


func _build_store_layer() -> void:
	## Le stock est dessiné sous l'overlay, dans un contrôle qui coupe ses
	## débordements au panneau : même un canon décalé ne peut pas sortir de
	## l'inventaire. `show_behind_parent` laisse le fantôme de glisser au-dessus.
	_store_clip = Control.new()
	_store_clip.name = "StoreClip"
	_store_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_store_clip.clip_contents = true
	_store_clip.show_behind_parent = true
	_store_clip.position = STORE_HUD_RECT.position
	_store_clip.size = STORE_HUD_RECT.size
	add_child(_store_clip)
	_store_layer = StoreLayer.new()
	_store_layer.name = "StoreLayer"
	_store_layer.painter = _draw_store_layer
	# Le peintre utilise les coordonnées absolues du hangar ; le clip, lui,
	# commence sous le bord supérieur du panneau.
	_store_layer.position = -STORE_HUD_RECT.position
	_store_layer.size = STORE_HUD_RECT.size
	_store_clip.add_child(_store_layer)


func set_state(value: ShipState, select_id: String = "") -> void:
	state = value
	selected_id = select_id if value != null and value.get_module(select_id) != null else ""
	drag_id = ""
	press_id = ""
	_flash_cells.clear()
	_flash_timer = 0.0
	_status_message = ""
	_status_timer = 0.0
	queue_redraw()


func set_selected(module_id: String) -> void:
	selected_id = module_id if state != null and state.get_module(module_id) != null else ""
	queue_redraw()


func selected_module() -> ShipModule:
	if state == null or selected_id.is_empty():
		return null
	return state.get_module(selected_id)


func lab_visible() -> bool:
	## Hangar.labIsVisible : l'atelier s'ouvre à partir de quatre ingénieurs.
	return state != null and state.engineers > 3


func announce_lab_unlock() -> void:
	## Le bouton atelier vient d'apparaître dans le décor : message explicite et
	## cadre animé sur `LAB_RECT` (`_draw_lab_flash`), pour qu'il ne passe pas
	## inaperçu au milieu de l'écran du hangar.
	_lab_flash_timer = LAB_FLASH_DURATION
	_status_error = false
	_status_message = "Ingénieur recruté (%d) — atelier débloqué" % (
		state.engineers if state != null else 0)
	_status_timer = 4.0
	queue_redraw()


func _process(delta: float) -> void:
	if time_frozen:
		return
	flame_clock += delta
	queue_redraw()
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		queue_redraw()
	if _lab_flash_timer > 0.0:
		_lab_flash_timer = maxf(0.0, _lab_flash_timer - delta)
		queue_redraw()
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			_status_message = ""
			queue_redraw()


func _draw() -> void:
	_draw_cells()
	_draw_links()
	_draw_ship_modules()
	_draw_drag()
	_draw_range_circle()
	_draw_highlights()
	_draw_top_bar()
	_draw_description()
	_draw_containers()
	_draw_modules_button()
	_draw_lab_flash()
	_draw_hover_highlight()
	_draw_flash()


# --- Géométrie et dessin ----------------------------------------------------

func cell_center(cell: Vector2i) -> Vector2:
	return GRID_ORIGIN + Vector2(cell.x * CELL, cell.y * CELL)


func cell_at(point: Vector2) -> Vector2i:
	var local := point - GRID_ORIGIN
	return Vector2i(floori(local.x / CELL), floori(local.y / CELL))


func point_in_grid(point: Vector2) -> bool:
	return GRID_RECT.has_point(point)


func _draw_cells() -> void:
	if state == null:
		return
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			var center := cell_center(cell)
			var unlocked := state.cell_is_unlocked(cell)
			var texture := HangarAssets.texture(69 if unlocked else 70, 0)
			if texture != null:
				var size := texture.get_size()
				var modulate := Color(1, 1, 1, 0.78 if unlocked else 0.38)
				draw_set_transform(center, 0.0, Vector2.ONE)
				draw_texture_rect(texture, Rect2(-size / 2.0, size), false, modulate)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if not unlocked:
				draw_line(center + Vector2(-9, -9), center + Vector2(9, 9),
					Color(0.75, 0.83, 0.78, 0.28), 1.0)
				draw_line(center + Vector2(-9, 9), center + Vector2(9, -9),
					Color(0.75, 0.83, 0.78, 0.28), 1.0)
	if point_in_grid(mouse_position):
		var hover := cell_at(mouse_position)
		# L'art d'un module déborde de sa case : quand la souris est sur ce
		# débordement, cell_at() renvoie la case voisine et le carré de survol
		# se décalait du cadre vert. On suit la case du module survolé.
		if drag_id.is_empty():
			var hover_id := _module_at(mouse_position)
			var hover_module: ShipModule = state.get_module(hover_id) \
				if not hover_id.is_empty() else null
			if hover_module != null:
				hover = hover_module.cell
		if state.cell_is_unlocked(hover):
			draw_rect(Rect2(cell_center(hover) - Vector2(24, 24), Vector2(48, 48)),
				Color(0.34, 0.9, 0.65, 0.45), false, 1.0)


func _draw_links() -> void:
	if state == null:
		return
	var occupied := state.grid.occupied_cells()
	for row in range(ShipGrid.HEIGHT):
		for column in range(ShipGrid.WIDTH):
			var cell := Vector2i(column, row)
			if occupied.has(cell):
				continue
			var code := 0
			if occupied.has(cell + Vector2i.RIGHT):
				code += 1
			if occupied.has(cell + Vector2i.UP):
				code += 2
			if occupied.has(cell + Vector2i.LEFT):
				code += 4
			if occupied.has(cell + Vector2i.DOWN):
				code += 8
			if code <= 2 or code == 4 or code == 8:
				continue
			var frame := code - 3
			if code == 9 and occupied.has(cell + Vector2i.RIGHT) and occupied.has(cell + Vector2i.DOWN):
				frame = 5
			elif code == 12 and occupied.has(cell + Vector2i.LEFT) and occupied.has(cell + Vector2i.DOWN):
				frame = 1
			var texture := HangarAssets.texture(53, frame)
			if texture == null:
				continue
			var center := cell_center(cell)
			var size := texture.get_size()
			draw_set_transform(center, 0.0, Vector2.ONE)
			draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
				Color(1, 1, 1, 0.70))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_store_layer(canvas: CanvasItem) -> void:
	_draw_store_modules(canvas)
	_draw_store_highlights(canvas)


func _draw_store_modules(canvas: CanvasItem) -> void:
	if state == null:
		return
	var store := _visible_store_modules()
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		_draw_module(module, center, false, canvas)


func _draw_ship_modules() -> void:
	if state == null:
		return
	var engines := _engine_module_ids()
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		_draw_module(module, cell_center(module.cell), false, self,
			engines.has(module.id))


func _engine_module_ids() -> Array:
	## L'original ne pose que deux réacteurs aux extrémités de la rangée
	## inférieure. Ici, chaque module sans voisin directement en dessous en
	## reçoit un, pour que la rangée du bas soit équipée sur toute sa largeur.
	var candidates: Array = []
	for module in state.get_ship_modules():
		if state.grid.module_at(module.cell + Vector2i.DOWN).is_empty():
			candidates.append(module)
	var result: Array = []
	for module in candidates:
		result.append((module as ShipModule).id)
	return result


func set_render_mode(value: bool) -> void:
	## Captures reproductibles : le temps du hangar se fige, flamme comprise.
	time_frozen = value
	if time_frozen:
		flame_clock = 0.0
	queue_redraw()


func freeze_flame(frames: float) -> void:
	## Mode rendu : horloge arrêtée sur une frame précise de `engine.f.tl`.
	## Une capture peut ainsi viser une pose de pulsation sans temps qui court.
	time_frozen = true
	flame_clock = fposmod(frames, HangarAssets.FLAME_CYCLE) / 60.0
	queue_redraw()


func flame_frames() -> float:
	## Frame courante de la timeline, à 60 images par seconde (`MEngine.fps`).
	return fposmod(flame_clock * 60.0, HangarAssets.FLAME_CYCLE)


func flame_pose() -> Vector2:
	## Pose de la flamme : `x` = scaleX de la timeline `engine.f.tl` ; `y` =
	## centre de la flamme sur l'axe de poussée, par rapport au centre du
	## module. Toujours calculée depuis `flame_clock`, même figé, pour qu'une
	## capture puisse viser une frame précise.
	var scale_x := HangarAssets.flame_scale_x(flame_frames())
	return Vector2(scale_x, HangarAssets.flame_center_x(scale_x))


func is_frozen_at(frames: float) -> bool:
	## Vrai si le temps est arrêté sur cette frame de la flamme : le renderer
	## contrôle l'état réellement dessiné sans relire deux champs séparés.
	return time_frozen and is_equal_approx(flame_frames(),
		fposmod(frames, HangarAssets.FLAME_CYCLE))


func _draw_engine(center: Vector2, canvas: CanvasItem) -> void:
	var root := HangarAssets.MODULE_ART_ROTATION
	var plate := HangarAssets.texture(79, 0)
	if plate != null:
		var size := plate.get_size()
		canvas.draw_set_transform(center + HangarAssets.ENGINE_PLATE_OFFSET.rotated(root),
			root, Vector2.ONE)
		canvas.draw_texture_rect(plate, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, 0.85))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Flamme : la timeline `engine.f.tl` tourne dans le hangar, avec le même
	# calage que la vue en vol (bord visible collé à la plaque).
	var flame := HangarAssets.texture(119, 0)
	if flame == null:
		return
	var flame_size := flame.get_size()
	var pose := flame_pose()
	canvas.draw_set_transform(center + Vector2(pose.y, 0).rotated(root),
		root, Vector2(pose.x, 1))
	canvas.draw_texture_rect(flame, Rect2(-flame_size / 2.0, flame_size), false,
		Color(1, 1, 1, 1))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_module(module: ShipModule, center: Vector2, ghost: bool,
		canvas: CanvasItem, with_engine: bool = false) -> void:
	var layers := HangarAssets.module_layers(module)
	# Module.getNew tourne le module de -90° : l'art et les offsets des couches
	# suivent la même rotation qu'en vol (HangarAssets.layer_pose).
	if with_engine:
		_draw_engine(center, canvas)
	HangarAssets.draw_layers(canvas, center, layers, 1.0, 0.72 if ghost else 1.0)


func _draw_drag() -> void:
	if state == null or drag_id.is_empty():
		return
	var module := state.get_module(drag_id)
	if module == null:
		return
	var center := drag_position
	if point_in_grid(drag_position):
		center = cell_center(cell_at(drag_position))
	_draw_module(module, center, true, self)
	if point_in_grid(drag_position):
		var cell := cell_at(drag_position)
		var ok := _can_preview(module, cell)
		var color := Color(0.32, 0.95, 0.56, 0.72) if ok else Color(1.0, 0.32, 0.28, 0.78)
		draw_rect(Rect2(cell_center(cell) - Vector2(24, 24), Vector2(48, 48)),
			color, false, 2.0)
		if not ok:
			draw_line(cell_center(cell) + Vector2(-15, -15),
				cell_center(cell) + Vector2(15, 15), color, 2.0)
			draw_line(cell_center(cell) + Vector2(-15, 15),
				cell_center(cell) + Vector2(15, -15), color, 2.0)


func _can_preview(module: ShipModule, cell: Vector2i) -> bool:
	if state == null or module == null:
		return false
	var occupant := state.find_ship_module_at(cell)
	if occupant != null and occupant.id != module.id:
		return bool(state.can_swap_modules(module.id, occupant.id).get("ok", false))
	var check := state.grid.can_place(cell, module.footprint, module.rotation,
		module.id, module.allowed_rotations)
	if not bool(check.get("ok", false)):
		return false
	for value in check.get("cells", []):
		if not state.cell_is_unlocked(value):
			return false
	return true


func _draw_range_circle() -> void:
	var module := selected_module()
	if module == null or module.location != "ship":
		return
	var range_value := float(module.stat("range", 0))
	if range_value <= 0.0:
		return
	draw_arc(cell_center(module.cell), range_value, 0.0, TAU, 96,
		Color(0.24, 0.86, 0.68, 0.16), 1.0, true)


func _draw_highlights() -> void:
	if state == null:
		return
	var hover_id := _module_at(mouse_position) if mouse_inside and drag_id.is_empty() else ""
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		var center := cell_center(module.cell)
		if module.id == selected_id:
			_draw_highlight(center, 0.92, self)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, self)


func _draw_store_highlights(canvas: CanvasItem) -> void:
	if state == null:
		return
	var hover_id := _module_at(mouse_position) if mouse_inside and drag_id.is_empty() else ""
	var store := _visible_store_modules()
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		if module.id == selected_id:
			_draw_highlight(center, 0.92, canvas)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, canvas)


func _draw_highlight(center: Vector2, alpha: float, canvas: CanvasItem) -> void:
	var texture := HangarAssets.texture(75, 0)
	if texture == null:
		canvas.draw_rect(Rect2(center - Vector2(27, 27), Vector2(54, 54)),
			Color(0.36, 0.95, 0.68, alpha * 0.45), false, 2.0)
		return
	var size := texture.get_size()
	canvas.draw_set_transform(center, 0.0, Vector2.ONE)
	canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
		Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_top_bar() -> void:
	if state == null:
		return
	var font_asset := HangarAssets.font()
	var totals := state.totals()
	var text_color := Color("#e4f1fb")
	draw_string(font_asset, Vector2(310, 36), str(int(totals["fuel"])),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, text_color)
	draw_string(font_asset, Vector2(399, 36), str(int(totals["capacity"])),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, text_color)
	draw_string(font_asset, Vector2(485, 36),
		"%d/%d" % [int(totals["modules"]), state.port_size],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, text_color)
	draw_string(font_asset, Vector2(735, 28), str(state.crystals),
		HORIZONTAL_ALIGNMENT_RIGHT, 62, 13, Color("#ffe6a0"))
	var planet_name := MapModel.generate_name(
		state.current_level.x * 17 + state.current_level.y * 1825 + 266226)
	if state.current_level.x > 0:
		planet_name += " (%d)" % state.current_level.x
	draw_string(font_asset, Vector2(310, 68), planet_name,
		HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color(0.66, 0.82, 0.70, 0.9))
	draw_string(font_asset, Vector2(712, 438), "LAUNCH",
		HORIZONTAL_ALIGNMENT_CENTER, 90, 12, Color(1, 0.92, 0.72, 0.82))


func _draw_description() -> void:
	if state == null:
		return
	var font_asset := HangarAssets.font()
	# DescriptionFrame est placé à (179, 433) dans la scène d'origine ; seuls
	# ses textes sont ancrés dans le panneau visible (x 190..450, y 400..480).
	var panel_x := 203.0
	var panel_y := 404.0
	var module := selected_module()
	var values_rows := 0
	if module != null:
		var title := DataStore.get_text(module.name_key, "default")
		if title.is_empty():
			title = module.name_key
		var prefix := "★ " if module.premium else ""
		draw_string(font_asset, Vector2(panel_x, panel_y),
			"%s%s  ·  niveau %d" % [prefix, title, module.level],
			HORIZONTAL_ALIGNMENT_LEFT, 255, 12, Color("#f2e6ff"))
		var values: Array = []
		values.append(["Prix", str(module.price)])
		values.append(["PV", str(int(module.stat("HP", 0)))])
		if int(module.stat("damage", 0)) > 0:
			values.append(["Dégâts", str(int(module.stat("damage", 0)))])
		if int(module.stat("range", 0)) > 0:
			values.append(["Portée", str(int(module.stat("range", 0)))])
		if int(module.stat("capacity", 0)) > 0:
			values.append(["Capacité", str(int(module.stat("capacity", 0)))])
		if int(module.stat("fuel", 0)) > 0:
			values.append(["Carburant", str(int(module.stat("fuel", 0)))])
		if float(module.stat("delay", 0)) > 0:
			values.append(["Recharge", "%.2f s" % (float(module.stat("delay")) / 60.0)])
		var index := 0
		for pair in values:
			var column := index % 3
			var row := index / 3
			draw_string(font_asset, Vector2(panel_x + column * 84, panel_y + 17 + row * 15),
				"%s : %s" % [pair[0], pair[1]], HORIZONTAL_ALIGNMENT_LEFT, 82,
				9, Color(0.83, 0.92, 0.97, 0.9))
			index += 1
		values_rows = maxi(1, int(ceil(float(values.size()) / 3.0)))
		if _status_message.is_empty():
			draw_string(font_asset, Vector2(panel_x, panel_y + 17 + values_rows * 15),
				"Cliquez-glissez  ·  Suppr. pour retirer",
				HORIZONTAL_ALIGNMENT_LEFT, 255, 9, Color(0.52, 0.66, 0.72, 0.8))
	if module != null and not module.premium:
		var sell_value := ProgressRules.sell_price(module.price)
		draw_rect(SELL_RECT, Color(0.12, 0.16, 0.2, 0.78), true)
		draw_rect(SELL_RECT, Color(0.9, 0.65, 0.35, 0.55), false, 1.0)
		draw_string(font_asset, SELL_RECT.position + Vector2(6, 16),
			"VENDRE  +%d" % sell_value, HORIZONTAL_ALIGNMENT_LEFT, 100, 9,
			Color(1.0, 0.88, 0.62, 0.95))
	if not _status_message.is_empty():
		var color := Color(1.0, 0.58, 0.48, 0.95) if _status_error \
			else Color(0.54, 0.97, 0.72, 0.95)
		draw_string(font_asset, Vector2(panel_x, panel_y + 17 + values_rows * 15 + 15),
			_status_message, HORIZONTAL_ALIGNMENT_LEFT, 255, 9, color)


func _draw_containers() -> void:
	if state == null or state.containers.is_empty():
		return
	var font_asset := HangarAssets.font()
	draw_rect(CONTAINER_RECT, Color(0.12, 0.16, 0.2, 0.82), true)
	draw_rect(CONTAINER_RECT, Color(0.62, 0.86, 0.78, 0.5), false, 1.0)
	draw_string(font_asset, CONTAINER_RECT.position + Vector2(6, 15),
		"CONTENEURS x%d" % state.containers.size(),
		HORIZONTAL_ALIGNMENT_LEFT, 138, 9, Color(0.68, 0.94, 0.82, 0.95))


func _draw_modules_button() -> void:
	## Entrée du hangar vers l'atelier d'inspection des modules : le bouton est
	## dessiné ici plutôt que dans la scène, pour rester à côté du bouton LAB
	## (`LAB_RECT`) sans modifier le décor statique.
	draw_rect(MODULES_RECT, Color(0.05, 0.12, 0.18, 0.92), true)
	draw_rect(MODULES_RECT, Color(0.35, 0.75, 0.75, 0.6), false, 1.5)
	var font_asset := HangarAssets.font()
	if font_asset != null:
		draw_string(font_asset, MODULES_RECT.position + Vector2(0, 32), "MODULES",
			HORIZONTAL_ALIGNMENT_CENTER, MODULES_RECT.size.x, 9,
			Color(0.66, 0.9, 0.9, 0.9))


func _draw_lab_flash() -> void:
	## Le bouton atelier apparaît dans le décor (`labBtn`) dès quatre
	## ingénieurs : un cadre animé et le message de `announce_lab_unlock`
	## évitent que le joueur le découvre par hasard.
	if _lab_flash_timer <= 0.0:
		return
	var alpha := clampf(_lab_flash_timer / LAB_FLASH_DURATION, 0.0, 1.0)
	draw_rect(LAB_RECT, Color(0.36, 0.95, 0.72, 0.18 * alpha), true)
	draw_rect(LAB_RECT.grow(2.0), Color(0.36, 0.95, 0.72, 0.45 + 0.45 * alpha),
		false, 2.0)


func _draw_flash() -> void:
	if _flash_timer <= 0.0:
		return
	var alpha := clampf(_flash_timer / 1.1, 0.0, 1.0) * 0.7
	for value in _flash_cells:
		var cell: Vector2i = value
		draw_rect(Rect2(cell_center(cell) - Vector2(24, 24), Vector2(48, 48)),
			Color(1.0, 0.22, 0.18, alpha), false, 2.0)


# --- Entrée et mutations ---------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if _touch_active:
			return
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index != MOUSE_BUTTON_LEFT:
			if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT:
				_cancel_drag()
			return
		if mouse_event.pressed:
			_begin_press(mouse_event.position)
		else:
			_end_press(mouse_event.position)
		accept_event()
	elif event is InputEventMouseMotion:
		if _touch_active:
			return
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position)
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_touch_active = true
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		var touch_drag := event as InputEventScreenDrag
		_touch_active = true
		_move_pointer(touch_drag.position)
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			_cancel_drag()
			accept_event()
		elif key.keycode == KEY_DELETE or key.keycode == KEY_BACKSPACE:
			_remove_selected()
			accept_event()


func _begin_press(position: Vector2) -> void:
	grab_focus()
	mouse_position = position
	mouse_inside = true
	_update_hover(position)
	if LAUNCH_RECT.has_point(position):
		_launch_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if MAP_RECT.has_point(position):
		_map_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if SHOP_RECT.has_point(position):
		_shop_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if SETTINGS_RECT.has_point(position):
		_settings_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if lab_visible() and LAB_RECT.has_point(position):
		_lab_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if MODULES_RECT.has_point(position):
		_modules_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if CONTAINER_RECT.has_point(position) and state != null and not state.containers.is_empty():
		_container_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	if SELL_RECT.has_point(position) and selected_module() != null:
		_sell_down = true
		press_id = ""
		drag_id = ""
		queue_redraw()
		return
	var module_id := _module_at(position)
	if module_id.is_empty():
		selected_id = ""
		selection_changed.emit("")
		press_id = ""
		queue_redraw()
		return
	selected_id = module_id
	press_id = module_id
	press_position = position
	drag_id = ""
	Audio.play_sfx(21)
	selection_changed.emit(module_id)
	queue_redraw()


func _update_hover(position: Vector2) -> void:
	var key := ""
	if LAUNCH_RECT.has_point(position):
		key = "launch"
	elif MAP_RECT.has_point(position):
		key = "map"
	elif SHOP_RECT.has_point(position):
		key = "shop"
	elif SETTINGS_RECT.has_point(position):
		key = "settings"
	elif lab_visible() and LAB_RECT.has_point(position):
		key = "craft"
	elif MODULES_RECT.has_point(position):
		key = "modules"
	elif CONTAINER_RECT.has_point(position) and state != null and not state.containers.is_empty():
		key = "containers"
	elif SELL_RECT.has_point(position) and selected_module() != null:
		key = "sell"
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


func _draw_hover_highlight() -> void:
	if _hover_key.is_empty():
		return
	var rect := Rect2()
	match _hover_key:
		"launch":
			rect = LAUNCH_RECT
		"map":
			rect = MAP_RECT
		"shop":
			rect = SHOP_RECT
		"settings":
			rect = SETTINGS_RECT
		"craft":
			rect = LAB_RECT
		"modules":
			rect = MODULES_RECT
		"containers":
			rect = CONTAINER_RECT
		"sell":
			rect = SELL_RECT
	if rect.size.x > 0.0:
		draw_rect(rect, Color(0.36, 0.95, 0.72, 0.35), false, 1.5)


func _move_pointer(position: Vector2) -> void:
	mouse_position = position
	mouse_inside = point_in_grid(position) or Rect2(0, 0, 260, 380).has_point(position)
	_update_hover(position)
	if press_id.is_empty():
		queue_redraw()
		return
	if drag_id.is_empty() and position.distance_to(press_position) >= DRAG_THRESHOLD:
		drag_id = press_id
		drag_position = position
	elif not drag_id.is_empty():
		drag_position = position
	queue_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	if _launch_down:
		var launch := LAUNCH_RECT.has_point(position)
		_launch_down = false
		if launch:
			Audio.play_sfx(42)
			launch_requested.emit()
		queue_redraw()
		return
	if _map_down:
		var open_map := MAP_RECT.has_point(position)
		_map_down = false
		if open_map:
			Audio.play_sfx(2)
			map_requested.emit()
		queue_redraw()
		return
	if _shop_down:
		var open_shop := SHOP_RECT.has_point(position)
		_shop_down = false
		if open_shop:
			Audio.play_sfx(2)
			shop_requested.emit()
		queue_redraw()
		return
	if _settings_down:
		var open_settings := SETTINGS_RECT.has_point(position)
		_settings_down = false
		if open_settings:
			Audio.play_sfx(2)
			settings_requested.emit()
		queue_redraw()
		return
	if _lab_down:
		var open_craft := LAB_RECT.has_point(position) and lab_visible()
		_lab_down = false
		if open_craft:
			Audio.play_sfx(2)
			craft_requested.emit()
		queue_redraw()
		return
	if _modules_down:
		var open_modules := MODULES_RECT.has_point(position)
		_modules_down = false
		if open_modules:
			Audio.play_sfx(2)
			modules_requested.emit()
		queue_redraw()
		return
	if _container_down:
		var open := CONTAINER_RECT.has_point(position)
		_container_down = false
		if open:
			_open_container()
		queue_redraw()
		return
	if _sell_down:
		var sell := SELL_RECT.has_point(position)
		_sell_down = false
		if sell:
			_sell_selected()
		queue_redraw()
		return
	if drag_id.is_empty():
		press_id = ""
		queue_redraw()
		return
	var module := state.get_module(drag_id) if state != null else null
	if module == null:
		_cancel_drag()
		return
	var result: Dictionary
	var target := Vector2i(-1, -1)
	if point_in_grid(position):
		target = cell_at(position)
		var occupant := state.find_ship_module_at(target)
		if occupant != null and occupant.id != module.id:
			result = state.swap_modules(module.id, occupant.id)
		elif module.location == "store":
			result = state.place_from_store(module.id, target, module.rotation)
		else:
			result = state.move_module(module.id, target, module.rotation)
	else:
		if module.location == "ship":
			result = state.remove_to_store(module.id)
		else:
			result = {"ok": true, "ignored": true}
	if bool(result.get("ok", false)):
		if not bool(result.get("ignored", false)):
			_status_message = str(result.get("message", ""))
			_status_error = false
			_status_timer = 2.5
			Audio.play_sfx(19)
			state_changed.emit()
	else:
		Audio.play_sfx(20)
		_flash_result(module, str(result.get("reason", "Placement impossible.")), target)
	selected_id = module.id
	drag_id = ""
	press_id = ""
	queue_redraw()


func _open_container() -> void:
	if state == null:
		return
	var lab_before := lab_visible()
	var result := state.open_container()
	var opened := bool(result.get("ok", false))
	_status_error = not opened
	_status_timer = 2.5
	if not opened:
		_status_message = str(result.get("reason", "Ouverture impossible."))
	elif lab_visible() and not lab_before:
		# Le bouton atelier vient d'apparaître : `announce_lab_unlock` est alors
		# le seul à écrire le message (et à armer le cadre animé).
		announce_lab_unlock()
	else:
		var kind := str(result.get("kind", ""))
		match kind:
			"module":
				_status_message = "Module %d niveau %d ajouté au stock" % [
					int(result.get("type", 0)), int(result.get("level", 1))]
			"port":
				_status_message = "Port étendu à %d" % int(result.get("portSize", 0))
			"engineer":
				_status_message = "Ingénieur recruté (%d)" % int(result.get("engineers", 0))
			_:
				_status_message = "Conteneur ouvert : " + kind
	if opened:
		state_changed.emit()
	queue_redraw()


func _cancel_drag() -> void:
	press_id = ""
	drag_id = ""
	_launch_down = false
	_map_down = false
	_shop_down = false
	_settings_down = false
	_lab_down = false
	_modules_down = false
	_sell_down = false
	_container_down = false
	queue_redraw()


func _sell_selected() -> void:
	if state == null or selected_id.is_empty():
		return
	var module := state.get_module(selected_id)
	if module == null:
		return
	var result := state.sell_module(selected_id)
	if bool(result.get("ok", false)):
		_status_message = "Vendu : +%d cristaux" % int(result.get("refund", 0))
		_status_error = false
		_status_timer = 2.5
		Audio.play_sfx(18)
		selected_id = ""
		selection_changed.emit("")
		state_changed.emit()
	else:
		_status_message = str(result.get("reason", "Revente impossible"))
		_status_error = true
		_status_timer = 2.5
		Audio.play_sfx(15)
	queue_redraw()


func _remove_selected() -> void:
	if state == null or selected_id.is_empty():
		return
	var module := state.get_module(selected_id)
	if module == null:
		return
	if module.location != "ship":
		_status_message = "Ce module est déjà dans le stock."
		_status_error = true
		_status_timer = 2.5
		queue_redraw()
		return
	var result := state.remove_to_store(selected_id)
	if bool(result.get("ok", false)):
		_status_message = str(result.get("message", "Module retiré."))
		_status_error = false
		_status_timer = 2.5
		state_changed.emit()
	else:
		_flash_result(module, str(result.get("reason", "Retrait impossible.")))
	queue_redraw()


func _flash_result(module: ShipModule, reason: String, target: Vector2i = Vector2i(-1, -1)) -> void:
	_status_message = reason
	_status_error = true
	_status_timer = 4.0
	_flash_cells.clear()
	var cell := target if state != null and state.grid.in_bounds(target) else module.cell
	_flash_cells.append(cell)
	_flash_timer = 1.1
	queue_redraw()


func _module_at(point: Vector2) -> String:
	if state == null:
		return ""
	var best_id := ""
	var best_distance := 34.0
	for module in state.get_ship_modules():
		if module.id == drag_id:
			continue
		var distance := point.distance_to(cell_center(module.cell))
		if distance < best_distance:
			best_distance = distance
			best_id = module.id
	var store := _visible_store_modules()
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var distance := point.distance_to(_store_position(index, store.size()))
		if distance < best_distance:
			best_distance = distance
			best_id = module.id
	return best_id


func _visible_store_modules() -> Array:
	var result: Array = []
	if state == null:
		return result
	for module in state.get_store_modules():
		if module.id != drag_id:
			result.append(module)
	return result


func _store_position(index: int, count: int) -> Vector2:
	# Acceptor.realignAll() pour `defaultAcceptor` : pas de 50 px, 3 colonnes
	# pour rester dans le panneau visible. Le x est décalé de 29 à 32 px pour
	# laisser la demi-largeur d'un sprite 64 x 64 dans l'HUD.
	var rows := maxi(1, int(ceil(float(count) / float(STORE_COLUMNS))))
	var spacing_y := 50.0
	if rows > 1:
		spacing_y = minf(50.0, float(328 - 50) / float(rows - 1))
	var column := index % STORE_COLUMNS
	var row := index / STORE_COLUMNS
	return Vector2(STORE_HUD_RECT.position.x + STORE_ART_HALF + column * 50,
		55 + row * spacing_y)


func _mouse_entered() -> void:
	mouse_inside = true


func _mouse_exited() -> void:
	mouse_inside = false
	_hover_key = ""
	if drag_id.is_empty():
		queue_redraw()
