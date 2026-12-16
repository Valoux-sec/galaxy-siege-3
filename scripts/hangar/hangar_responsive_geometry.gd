extends RefCounted
## Géométrie responsive du hangar : rectangles du HUD par instance et calcul
## de la grille du vaisseau.
##
## Un stage 820 x 480 garde le layout d'origine. Un stage plus large (téléphone
## 20:9) ancre les commandes au bord droit, centre le bandeau du haut, place la
## planète hors du vaisseau et cherche la plus grande grille qui reste entre le
## HUD et les bordures. Chaque overlay possède sa propre instance : le layout
## lu dans la scène isole ainsi l'aperçu éditeur et les autres écrans.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK, donc
## introuvable au chargement. L'overlay fait `const ... := preload(...)`.

const GEOMETRY := preload("res://scripts/hangar/hangar_geometry.gd")

const BASE_STAGE_SIZE := Vector2(820.0, 480.0)
## Débordements mesurés sur les couches HD pour une cellule de 50 px, par
## rapport au bord de la grille : 10 px de chaque côté (70 px de large au
## total), 23,68 px au-dessus (48,68 px depuis le centre du module) et
## 26,76 px sous la grille (51,76 px depuis le centre).
const SHIP_SIDE_OVERHANG := 10.0 / 50.0
const SHIP_TOP_OVERHANG := 23.68293 / 50.0
const SHIP_FLAME_OVERHANG := 26.76 / 50.0
## Espace minimal entre le vaisseau et le HUD ou les bordures du stage.
const HUD_GAP := 2.0
const STAGE_EDGE_MARGIN := 4.0
const RECT_EPSILON := 0.001
## Seuil au-delà duquel le stage est considéré comme plus large que 16:9.
const WIDE_THRESHOLD := 0.5
## Décalages dérivés du panneau de stock et des pastilles du niveau du vaisseau.
const STORE_TOP_OFFSET := 52.0
const STORE_BOTTOM_OFFSET := 35.0
## Zone visible du stock autour du panneau HD : 8 px à gauche, 4 px à droite et
## 2 px en haut et en bas.
const STORE_HUD_OFFSET := Vector2(8, 2)
const STORE_HUD_SIZE_DELTA := Vector2(12, 4)
## Marge entre le bord droit du stage et la planète.
const PLANET_RIGHT_MARGIN := 10.0


## Rectangles et grille d'un layout donné, tous typés. Une instance `Frame`
## sert de layout courant, une autre de layout de base avant adaptation.
class Frame extends RefCounted:
	var launch_rect: Rect2 = GEOMETRY.LAUNCH_RECT
	var map_rect: Rect2 = GEOMETRY.MAP_RECT
	var shop_rect: Rect2 = GEOMETRY.SHOP_RECT
	var settings_rect: Rect2 = GEOMETRY.SETTINGS_RECT
	var lab_rect: Rect2 = GEOMETRY.LAB_RECT
	var modules_rect: Rect2 = GEOMETRY.MODULES_RECT
	var sell_rect: Rect2 = GEOMETRY.SELL_RECT
	var container_rect: Rect2 = GEOMETRY.CONTAINER_RECT
	var description_rect: Rect2 = GEOMETRY.DESCRIPTION_RECT
	var stock_panel_rect: Rect2 = GEOMETRY.STOCK_PANEL_RECT
	var store_hud_rect: Rect2 = GEOMETRY.STORE_HUD_RECT
	var farm_rect: Rect2 = GEOMETRY.FARM_RECT
	var top_fuel_rect: Rect2 = GEOMETRY.TOP_FUEL_RECT
	var top_capacity_rect: Rect2 = GEOMETRY.TOP_CAPACITY_RECT
	var top_modules_rect: Rect2 = GEOMETRY.TOP_MODULES_RECT
	var ship_level_rect: Rect2 = GEOMETRY.SHIP_LEVEL_RECT
	var ship_upgrade_rect: Rect2 = GEOMETRY.SHIP_UPGRADE_RECT
	var top_planet_rect: Rect2 = GEOMETRY.TOP_PLANET_RECT
	var crystal_rect: Rect2 = GEOMETRY.CRYSTAL_RECT
	var ship_level_click_rect: Rect2 = GEOMETRY.SHIP_LEVEL_CLICK_RECT
	var store_top_y: float = GEOMETRY.STORE_TOP_Y
	var store_bottom_y: float = GEOMETRY.STORE_BOTTOM_Y
	var grid_origin: Vector2 = GEOMETRY.GRID_ORIGIN
	var grid_cell: float = GEOMETRY.CELL
	var grid_rect: Rect2 = GEOMETRY.GRID_RECT

	func copy_from(other: Frame) -> void:
		launch_rect = other.launch_rect
		map_rect = other.map_rect
		shop_rect = other.shop_rect
		settings_rect = other.settings_rect
		lab_rect = other.lab_rect
		modules_rect = other.modules_rect
		sell_rect = other.sell_rect
		container_rect = other.container_rect
		description_rect = other.description_rect
		stock_panel_rect = other.stock_panel_rect
		store_hud_rect = other.store_hud_rect
		farm_rect = other.farm_rect
		top_fuel_rect = other.top_fuel_rect
		top_capacity_rect = other.top_capacity_rect
		top_modules_rect = other.top_modules_rect
		ship_level_rect = other.ship_level_rect
		ship_upgrade_rect = other.ship_upgrade_rect
		top_planet_rect = other.top_planet_rect
		crystal_rect = other.crystal_rect
		ship_level_click_rect = other.ship_level_click_rect
		store_top_y = other.store_top_y
		store_bottom_y = other.store_bottom_y
		grid_origin = other.grid_origin
		grid_cell = other.grid_cell
		grid_rect = other.grid_rect

	func clone() -> Frame:
		var copy := Frame.new()
		copy.copy_from(self)
		return copy


## Résultat typé de la recherche de grille : cellule et rectangle au sol.
class GridFit extends RefCounted:
	var cell: float
	var rect: Rect2

	func _init(p_cell: float, p_rect: Rect2) -> void:
		cell = p_cell
		rect = p_rect


var current: Frame = Frame.new()
var stage_size: Vector2 = BASE_STAGE_SIZE
var _base: Frame = null


func read_layout(layout: Node) -> void:
	## Copie les rectangles des nœuds `HudLayout` de la scène dans `current`,
	## puis fige ce layout comme base avant d'appliquer le cadrage courant.
	if layout == null:
		return
	var origin := Vector2.ZERO
	if layout is Control:
		origin = (layout as Control).position
	for value in layout.get_children():
		var control := value as Control
		if control == null:
			continue
		var rect := Rect2(control.position + origin, control.size)
		match String(control.name):
			"Launch": current.launch_rect = rect
			"Map": current.map_rect = rect
			"Shop": current.shop_rect = rect
			"Settings": current.settings_rect = rect
			"Lab": current.lab_rect = rect
			"Modules": current.modules_rect = rect
			"Sell": current.sell_rect = rect
			"Container": current.container_rect = rect
			"Description": current.description_rect = rect
			"StockPanel":
				current.stock_panel_rect = rect
				current.store_hud_rect = Rect2(rect.position - STORE_HUD_OFFSET,
					rect.size + STORE_HUD_SIZE_DELTA)
			"TopFuel": current.top_fuel_rect = rect
			"TopCapacity": current.top_capacity_rect = rect
			"TopModules": current.top_modules_rect = rect
			"ShipLevel": current.ship_level_rect = rect
			"ShipUpgrade": current.ship_upgrade_rect = rect
			"TopPlanet": current.top_planet_rect = rect
			"Crystal": current.crystal_rect = rect
			"Farm": current.farm_rect = rect
			"Grid":
				current.grid_cell = maxf(1.0, minf(rect.size.x, rect.size.y))
				current.grid_origin = rect.position \
					+ Vector2(current.grid_cell, current.grid_cell) / 2.0
				current.grid_rect = Rect2(rect.position, Vector2(
					current.grid_cell * float(ShipGrid.WIDTH),
					current.grid_cell * float(ShipGrid.HEIGHT)))
	_base = current.clone()
	_apply_stage_layout()


func apply_stage_layout(value: Vector2) -> void:
	stage_size = Vector2(maxf(1.0, value.x), maxf(1.0, value.y))
	if _base == null:
		_base = current.clone()
	_apply_stage_layout()


func _apply_stage_layout() -> void:
	if _base == null:
		_base = current.clone()
	current.copy_from(_base)
	var extra := maxf(0.0, stage_size.x - BASE_STAGE_SIZE.x)
	if extra > WIDE_THRESHOLD:
		_apply_wide_layout(extra)
	_recompute_derived_layout()


func _recompute_derived_layout() -> void:
	current.store_top_y = current.stock_panel_rect.position.y + STORE_TOP_OFFSET
	current.store_bottom_y = current.stock_panel_rect.end.y - STORE_BOTTOM_OFFSET
	current.ship_level_click_rect = Rect2(current.ship_level_rect.position,
		Vector2(maxf(1.0, current.ship_upgrade_rect.position.x
			- current.ship_level_rect.position.x), current.ship_level_rect.size.y))


func _apply_wide_layout(extra: float) -> void:
	## Bandeau du haut centré ; stock et fiche au bord gauche ; commandes
	## collées au bord droit. La planète passe en haut à droite pour libérer
	## la rangée haute du vaisseau.
	var top_shift := extra * 0.5
	current.farm_rect = _shifted_x(_base.farm_rect, top_shift)
	current.top_fuel_rect = _shifted_x(_base.top_fuel_rect, top_shift)
	current.top_capacity_rect = _shifted_x(_base.top_capacity_rect, top_shift)
	current.top_modules_rect = _shifted_x(_base.top_modules_rect, top_shift)
	current.ship_level_rect = _shifted_x(_base.ship_level_rect, top_shift)
	current.ship_upgrade_rect = _shifted_x(_base.ship_upgrade_rect, top_shift)
	current.crystal_rect = _shifted_x(_base.crystal_rect, top_shift)
	var planet := _base.top_planet_rect
	planet.position.x = stage_size.x - PLANET_RIGHT_MARGIN - planet.size.x
	current.top_planet_rect = planet
	current.launch_rect = _shifted_x(_base.launch_rect, extra)
	current.map_rect = _shifted_x(_base.map_rect, extra)
	current.shop_rect = _shifted_x(_base.shop_rect, extra)
	current.settings_rect = _shifted_x(_base.settings_rect, extra)
	current.lab_rect = _shifted_x(_base.lab_rect, extra)
	current.modules_rect = _shifted_x(_base.modules_rect, extra)
	current.sell_rect = _shifted_x(_base.sell_rect, extra)
	var fitted := _fit_ship_grid()
	current.grid_cell = fitted.cell
	current.grid_rect = fitted.rect
	current.grid_origin = fitted.rect.position \
		+ Vector2(fitted.cell, fitted.cell) * 0.5


static func _shifted_x(rect: Rect2, dx: float) -> Rect2:
	var shifted := rect
	shifted.position.x += dx
	return shifted


func ship_visual_rect() -> Rect2:
	## Boîte englobante du vaisseau dessiné (modules et flammes compris).
	return _ship_visual_rect(current.grid_rect, current.grid_cell)


func _ship_visual_rect(grid_rect: Rect2, cell: float) -> Rect2:
	var side := cell * SHIP_SIDE_OVERHANG
	var top_over := cell * SHIP_TOP_OVERHANG
	var bottom_over := cell * SHIP_FLAME_OVERHANG
	return Rect2(grid_rect.position - Vector2(side, top_over),
		grid_rect.size + Vector2(side * 2.0, top_over + bottom_over))


func _fit_ship_grid() -> GridFit:
	## Plus grande cellule qui place la boîte du vaisseau dans le stage sans
	## toucher le HUD. Recherche par dichotomie ; le résultat est arrondi au
	## centième de pixel vers le bas pour rester stable d'un rendu à l'autre.
	var obstacles := hud_obstacles()
	var base_cell: float = _base.grid_cell
	var base_rect: Rect2 = _base.grid_rect
	var max_width := float(ShipGrid.WIDTH) + 2.0 * SHIP_SIDE_OVERHANG
	var max_height := float(ShipGrid.HEIGHT) + SHIP_TOP_OVERHANG + SHIP_FLAME_OVERHANG
	var usable := stage_size - Vector2(STAGE_EDGE_MARGIN, STAGE_EDGE_MARGIN) * 2.0
	var max_cell := minf(usable.x / max_width, usable.y / max_height)
	if max_cell <= base_cell:
		return GridFit.new(base_cell, base_rect)
	var base_origin := _find_grid_top_left(base_cell, obstacles)
	if not base_origin.is_finite():
		return GridFit.new(base_cell, base_rect)
	var low := base_cell
	var high := max_cell
	for _index in range(18):
		var middle := (low + high) * 0.5
		if _find_grid_top_left(middle, obstacles).is_finite():
			low = middle
		else:
			high = middle
	var cell := maxf(base_cell, floorf(low * 100.0) / 100.0)
	var origin := _find_grid_top_left(cell, obstacles)
	if not origin.is_finite():
		cell = base_cell
		origin = base_origin
	return GridFit.new(cell, Rect2(origin, Vector2(
		cell * float(ShipGrid.WIDTH), cell * float(ShipGrid.HEIGHT))))


func _find_grid_top_left(cell: float, obstacles: Array[Rect2]) -> Vector2:
	var width := float(ShipGrid.WIDTH) * cell
	var height := float(ShipGrid.HEIGHT) * cell
	var side := cell * SHIP_SIDE_OVERHANG
	var top_over := cell * SHIP_TOP_OVERHANG
	var bottom_over := cell * SHIP_FLAME_OVERHANG
	var min_x := STAGE_EDGE_MARGIN + side
	var max_x := stage_size.x - STAGE_EDGE_MARGIN - side - width
	var min_y := STAGE_EDGE_MARGIN + top_over
	var max_y := stage_size.y - STAGE_EDGE_MARGIN - height - bottom_over
	if max_x < min_x - RECT_EPSILON or max_y < min_y - RECT_EPSILON:
		return Vector2.INF
	max_x = maxf(min_x, max_x)
	max_y = maxf(min_y, max_y)
	var xs: Array[float] = [min_x, max_x, (min_x + max_x) * 0.5]
	var ys: Array[float] = [min_y, max_y, (min_y + max_y) * 0.5]
	var grown: Array[Rect2] = []
	for value in obstacles:
		var rect := value.grow(HUD_GAP)
		grown.append(rect)
		xs.append(rect.position.x - side - width)
		xs.append(rect.end.x + side)
		ys.append(rect.position.y - height - bottom_over)
		ys.append(rect.end.y + top_over)
	var target_x := stage_size.x * 0.5 - width * 0.5
	var target_y := (min_y + max_y) * 0.5
	var best := Vector2.INF
	var best_score := INF
	for x_value in xs:
		if x_value < min_x - RECT_EPSILON or x_value > max_x + RECT_EPSILON:
			continue
		var x := clampf(x_value, min_x, max_x)
		for y_value in ys:
			if y_value < min_y - RECT_EPSILON or y_value > max_y + RECT_EPSILON:
				continue
			var y := clampf(y_value, min_y, max_y)
			var visual := Rect2(x - side, y - top_over,
				width + side * 2.0, height + top_over + bottom_over)
			var blocked := false
			for rect in grown:
				if _rects_overlap(visual, rect):
					blocked = true
					break
			if blocked:
				continue
			var score := absf(x - target_x) + absf(y - target_y) * 0.5
			if score < best_score - RECT_EPSILON:
				best_score = score
				best = Vector2(x, y)
	return best


func hud_obstacles() -> Array[Rect2]:
	## Rectangles du HUD à éviter : grille du vaisseau et pastilles de portée
	## lisent la même liste, mise à jour par le cadrage responsive.
	return [
		current.store_hud_rect, current.stock_panel_rect, current.container_rect,
		current.description_rect, current.sell_rect, current.settings_rect,
		current.shop_rect, current.map_rect, current.modules_rect,
		current.lab_rect, current.launch_rect, current.farm_rect,
		current.top_fuel_rect, current.top_capacity_rect, current.top_modules_rect,
		current.ship_level_rect, current.ship_upgrade_rect,
		current.top_planet_rect, current.crystal_rect,
	]


func _rects_overlap(first: Rect2, second: Rect2) -> bool:
	return first.position.x < second.end.x - RECT_EPSILON \
		and first.end.x > second.position.x + RECT_EPSILON \
		and first.position.y < second.end.y - RECT_EPSILON \
		and first.end.y > second.position.y + RECT_EPSILON
