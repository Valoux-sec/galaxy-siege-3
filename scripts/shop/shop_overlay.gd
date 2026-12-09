class_name ShopOverlay
extends Control

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")
## Boutique des modules.
##
## Géométrie reprise de ShopItem.as : cinq colonnes de 62 px à partir de
## x = 300 (pas de 95), carte = module 62 x 62, prix sous le module, bouton
## d'achat dessous, groupes empilés et défilement vertical. L'inventaire de
## gauche est le `defaultAcceptor` du décor ; la zone VENDRE est le panneau
## rouge `trash`, comme dans l'original.
##
## Achat : bouton ACHETER de la carte, ou glissement de la carte dans
## l'inventaire. Revente : glissement d'un module de l'inventaire sur VENDRE.
## Les modules premium restent visibles mais exigent un achat intégré absent.
##
## Découpage étape 4 : les nombres vivent dans `shop_geometry.gd`, le dessin
## dans `shop_skin.gd`, et cet overlay ne garde que l'état, les entrées et les
## actions (docs/UI-SCREEN-PATTERN.md). Les `static var` ci-dessous réexposent
## la géométrie pour préserver l'API publique : `progress_tests.gd` lit
## ShopOverlay.INVENTORY_RECT, SCROLL_TRACK_RECT, SHOP_VIEW_RECT, TRASH_RECT,
## PREVIOUS_RECT et les deux flèches de l'inventaire.

const GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")

## Réexposés pour progress_tests.gd (API publique inchangée).
static var INVENTORY_COLUMNS := GEOMETRY.INVENTORY_COLUMNS
static var INVENTORY_VISIBLE_ROWS := GEOMETRY.INVENTORY_VISIBLE_ROWS

signal state_changed
signal back_requested

static var CLOSE_RECT := GEOMETRY.close_rect()
## Fenêtre de défilement des cartes ; la description et VENDRE restent fixes.
static var SHOP_VIEW_RECT := GEOMETRY.shop_view_rect()
## Pagination placée avant le bouton « + » du décor (671, 23, 38 x 44),
## qu'elle chevauchait auparavant.
static var PREVIOUS_RECT := GEOMETRY.previous_rect()
static var NEXT_RECT := GEOMETRY.next_rect()
static var SCROLL_TRACK_RECT := GEOMETRY.scroll_track_rect()
## `defaultAcceptor` de la scène d'origine : le panneau de gauche, où sont
## rangés les modules achetés (rect source -96,-160,200,328 autour de 100,190).
static var INVENTORY_RECT := GEOMETRY.inventory_rect()
static var INVENTORY_PREV_RECT := GEOMETRY.inventory_prev_rect()
static var INVENTORY_NEXT_RECT := GEOMETRY.inventory_next_rect()
## `trash` de la scène : le panneau rouge du bas, où l'original revend les
## modules déposés.
static var TRASH_RECT := GEOMETRY.trash_rect()

## Taille d'une carte (module + prix + bouton).
static var CARD_SIZE := GEOMETRY.card_size()


class ShopLayer extends Control:
	## Peintre séparé : le parent `clip_contents` découpe la grille à la
	## fenêtre de défilement, ce qu'un `_draw` direct sur ShopOverlay ne
	## permettrait pas (les cartes passeraient sur la description).
	var painter: Callable = Callable()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)


var state: ShipState = null
var catalog: ModuleCatalog = null
var items: Array = []
var selected_index := -1
var mouse_position := Vector2.ZERO
var status := ""
var status_error := false
var drag_index := -1
var _status_timer := 0.0
var _touch_active := false
var _touch_scroll_pending := false
var _touch_scroll_active := false
var _touch_scroll_was_active := false
var _touch_scroll_start := Vector2.ZERO
var _touch_scroll_last := 0.0
var _touch_scroll_accum := 0.0
var _scroll_drag_active := false
var _hover_key := ""
var _success_index := -1
var _success_timer := 0.0
var _scroll_row := 0
var _rows: Array = []
var _headers: Array = []
## Positions de défilement : débuts de rangées, puis le bas exact du contenu.
var _stops: Array = []
var _content_height := 0.0
var _drag_active := false
var _press_index := -1
var _press_buy_index := -1
var _press_position := Vector2.ZERO
var _inventory_press_id := ""
var _inventory_drag_id := ""
var _inventory_selected_id := ""
var _inventory_scroll_row := 0
var _inventory_flash_id := ""
var _inventory_flash_timer := 0.0
var _view: ShopLayer = null
var _drag_layer: ShopLayer = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_build_layers()
	set_process(true)
	queue_redraw()


func _build_layers() -> void:
	_view = ShopLayer.new()
	_view.name = "ShopView"
	_view.position = SHOP_VIEW_RECT.position
	_view.size = SHOP_VIEW_RECT.size
	_view.clip_contents = true
	_view.painter = _paint_shop
	add_child(_view)

	_drag_layer = ShopLayer.new()
	_drag_layer.name = "ShopDrag"
	_drag_layer.size = Vector2(App.STAGE_SIZE)
	_drag_layer.painter = _paint_overlay
	add_child(_drag_layer)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_hover_key = ""
		_cancel_drag()


func set_state(value: ShipState) -> void:
	state = value
	catalog = value.catalog if value != null else ModuleCatalog.new()
	_scroll_row = 0
	_inventory_scroll_row = 0
	_inventory_selected_id = ""
	_touch_scroll_pending = false
	_touch_scroll_active = false
	_touch_scroll_was_active = false
	_scroll_drag_active = false
	selected_index = -1
	_cancel_drag()
	_refresh()
	# Sélection initiale : le panneau de description annonce tout de suite le
	# premier module plutôt que de rester vide.
	selected_index = 0 if not items.is_empty() else -1
	_inventory_scroll_row = _inventory_max_scroll_row()
	_redraw()


func _refresh() -> void:
	items.clear()
	_rows.clear()
	_headers.clear()
	_stops.clear()
	_content_height = 0.0
	if state == null:
		_stops.append(0.0)
		return
	var pairs: Array = state.unlocked_modules.duplicate(true)
	pairs.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) == int(b[0]):
			return int(a[1]) < int(b[1])
		return int(a[0]) < int(b[0]))
	var groups := {"WEAPONS": [], "SERVICES": [], "PREMIUM": []}
	for pair in pairs:
		if typeof(pair) != TYPE_ARRAY or pair.size() < 2:
			continue
		var type_id := int(pair[0])
		var level := int(pair[1])
		var data := catalog.stats_for(type_id, level)
		if data.is_empty():
			continue
		var premium := ProgressRules.is_premium_type(type_id)
		var group := "PREMIUM" if premium \
			else ("WEAPONS" if type_id in [10, 15, 30, 35, 36, 50] else "SERVICES")
		var type_data := catalog.get_type(type_id)
		var short_name := DataStore.get_text(str(type_data.get("nameKey", "")), "default")
		if short_name.is_empty():
			short_name = str(type_data.get("nameKey", str(type_id)))
		groups[group].append({
			"type": type_id,
			"level": level,
			"premium": premium,
			"price": int(data.get("price", 0)),
			"name": ProgressRules.module_name(type_id, level),
			"shortName": short_name,
			"group": group,
			"art": catalog.make_module(type_id, level, "store"),
		})
	var content := 0.0
	for group in ["WEAPONS", "SERVICES", "PREMIUM"]:
		var entries: Array = groups[group]
		if entries.is_empty():
			continue
		_headers.append({"group": group, "y": content})
		_rows.append({"y": content, "height": GEOMETRY.GROUP_HEADER_HEIGHT})
		content += GEOMETRY.GROUP_HEADER_HEIGHT
		var card_rows := int(ceil(float(entries.size()) / GEOMETRY.COLUMNS))
		for row in range(card_rows):
			_rows.append({"y": content + row * GEOMETRY.ROW_PITCH, "height": CARD_SIZE.y})
			for column in range(GEOMETRY.COLUMNS):
				var offset := row * GEOMETRY.COLUMNS + column
				if offset >= entries.size():
					break
				var item: Dictionary = entries[offset]
				item["column"] = column
				item["contentY"] = content + row * GEOMETRY.ROW_PITCH
				item["index"] = items.size()
				items.append(item)
		content += card_rows * GEOMETRY.ROW_PITCH + GEOMETRY.GROUP_GAP
	_content_height = content
	_build_scroll_stops()
	_scroll_row = clampi(_scroll_row, 0, _max_scroll_row())
	_inventory_scroll_row = clampi(_inventory_scroll_row, 0, _inventory_max_scroll_row())


func _redraw() -> void:
	queue_redraw()
	if _view != null:
		_view.queue_redraw()
	if _drag_layer != null:
		_drag_layer.queue_redraw()


func _process(delta: float) -> void:
	## Les couches ne se redessinent plus à chaque frame : seules les
	## animations en cours demandent un rafraîchissement.
	var animated := false
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			status = ""
		animated = true
	if _success_timer > 0.0:
		_success_timer = maxf(0.0, _success_timer - delta)
		animated = true
	if _inventory_flash_timer > 0.0:
		_inventory_flash_timer = maxf(0.0, _inventory_flash_timer - delta)
		animated = true
	if animated:
		_redraw()


func _set_status(message: String, is_error: bool, duration: float = 3.0) -> void:
	status = message
	status_error = is_error
	_status_timer = duration
	_redraw()


# ---------------------------------------------------------------- dessin


func _draw() -> void:
	_draw_header()
	_draw_inventory()
	_draw_scroll_controls()
	_draw_scroll_track()
	_draw_description()
	_draw_trash()
	if CLOSE_RECT.has_point(mouse_position):
		draw_rect(CLOSE_RECT, Color(1, 1, 1, 0.08), true)


func _text(canvas: CanvasItem, position: Vector2, value: String, size: int,
		color: Color, width: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(HangarAssets.font(), position, value, align, width, size, color)


func _draw_header() -> void:
	var crystals := state.crystals if state != null else 0
	_text(self, Vector2(GEOMETRY.GRID_LEFT, 40), "MODULES", 16, GEOMETRY.COLOR_TITLE, 200)
	draw_line(Vector2(GEOMETRY.GRID_LEFT, 47), Vector2(GEOMETRY.GRID_LEFT + 4.0 * GEOMETRY.COLUMN_STEP
		+ CARD_SIZE.x, 47), Color(0.14, 0.3, 0.34, 0.55), 1.0)
	# Le fond du compteur de cristaux est déjà dessiné par la scène de base.
	_text(self, Vector2(735, 28), str(crystals), 13, GEOMETRY.COLOR_GOLD, 62,
		HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_scroll_controls() -> void:
	var maximum := _max_scroll_row()
	if maximum == 0:
		return
	for control in [[PREVIOUS_RECT, "^", _scroll_row > 0],
			[NEXT_RECT, "v", _scroll_row < maximum]]:
		var rect: Rect2 = control[0]
		var enabled: bool = control[2]
		var hovered := rect.has_point(mouse_position)
		var fill := Color(0.05, 0.1, 0.13, 0.94)
		if hovered and enabled:
			fill = Color(0.08, 0.17, 0.2, 0.98)
		draw_rect(rect, fill, true)
		draw_rect(rect, Color(0.25, 0.88, 0.76, 0.75 if enabled else 0.2), false, 1.0)
		_text(self, rect.position + Vector2(0, 14), str(control[1]), 11,
			Color(0.78, 1.0, 0.94, 0.95 if enabled else 0.28),
			rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _scroll_track_hit_rect() -> Rect2:
	## La piste fait 4 px de large : la zone de clic est élargie à 16 px pour
	## rester attrapable à la souris comme au doigt.
	return Rect2(SCROLL_TRACK_RECT.position.x - 6.0, SCROLL_TRACK_RECT.position.y,
		SCROLL_TRACK_RECT.size.x + 12.0, SCROLL_TRACK_RECT.size.y)


func _scroll_thumb_rect() -> Rect2:
	var height := maxf(28.0, SCROLL_TRACK_RECT.size.y * SHOP_VIEW_RECT.size.y
		/ maxf(_content_height, 1.0))
	var ratio := clampf(_scroll_offset() / _max_scroll_px(), 0.0, 1.0)
	var y := SCROLL_TRACK_RECT.position.y + ratio * (SCROLL_TRACK_RECT.size.y - height)
	return Rect2(SCROLL_TRACK_RECT.position.x, y, SCROLL_TRACK_RECT.size.x, height)


func _draw_scroll_track() -> void:
	if _max_scroll_row() == 0 or _max_scroll_px() <= 0.0:
		return
	var hot := _scroll_track_hit_rect().has_point(mouse_position)
	draw_rect(SCROLL_TRACK_RECT, Color(0.06, 0.12, 0.15, 0.95), true)
	draw_rect(_scroll_thumb_rect(),
		Color(0.26, 0.62, 0.68, 1.0 if hot else 0.9), true)


func _scroll_to_track(y: float) -> void:
	var thumb := _scroll_thumb_rect()
	var travel := maxf(1.0, SCROLL_TRACK_RECT.size.y - thumb.size.y)
	var ratio := clampf((y - SCROLL_TRACK_RECT.position.y - thumb.size.y * 0.5)
		/ travel, 0.0, 1.0)
	_scroll_row = int(round(ratio * _max_scroll_row()))
	_redraw()


func _scrollbar_press(position: Vector2) -> bool:
	if _max_scroll_row() == 0 or not _scroll_track_hit_rect().has_point(position):
		return false
	_scroll_drag_active = true
	_scroll_to_track(position.y)
	return true


func _paint_shop(canvas: CanvasItem) -> void:
	var scroll := _scroll_offset()
	for value in _headers:
		var header: Dictionary = value
		var y := float(header["y"]) - scroll
		if y < -GEOMETRY.GROUP_HEADER_HEIGHT or y > SHOP_VIEW_RECT.size.y:
			continue
		_paint_group_header(canvas, str(header["group"]), y)
	for index in range(items.size()):
		var item: Dictionary = items[index]
		if not _item_visible(item):
			continue
		var local := _item_rect(index).position - SHOP_VIEW_RECT.position
		var hovered := SHOP_VIEW_RECT.has_point(mouse_position) \
			and _item_rect(index).has_point(mouse_position) \
			and not _drag_active and _inventory_drag_id.is_empty()
		_paint_card(canvas, item, Rect2(local, CARD_SIZE), index == selected_index,
			hovered)
	# Un dégradé au bas de la fenêtre signale la suite : la rangée suivante est
	# volontairement coupée, comme dans une liste défilante, mais sans arête nette.
	# En bas de liste, il disparaît pour ne pas assombrir le dernier bouton.
	if _has_more_below():
		for step in range(22):
			var alpha := 0.02 + 0.045 * step
			canvas.draw_rect(Rect2(0.0, SHOP_VIEW_RECT.size.y - 44.0 + step * 2.0,
				495.0, 2.0), Color(0.01, 0.025, 0.045, alpha), true)


func _paint_group_header(canvas: CanvasItem, group: String, y: float) -> void:
	var baseline := y + 15.0
	var center := GEOMETRY.GRID_LEFT + 2.0 * GEOMETRY.COLUMN_STEP + CARD_SIZE.x / 2.0 - SHOP_VIEW_RECT.position.x
	var width := 150.0
	_text(canvas, Vector2(center - width / 2.0, baseline), group, 13,
		Color(0.58, 0.88, 0.9, 0.95), width, HORIZONTAL_ALIGNMENT_CENTER)
	var label_width := HangarAssets.font().get_string_size(group,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var gap := label_width / 2.0 + 12.0
	var left_start := GEOMETRY.GRID_LEFT - SHOP_VIEW_RECT.position.x
	var right_end := GEOMETRY.GRID_LEFT + 4.0 * GEOMETRY.COLUMN_STEP + CARD_SIZE.x - SHOP_VIEW_RECT.position.x
	canvas.draw_line(Vector2(left_start, baseline - 5.0),
		Vector2(center - gap, baseline - 5.0), Color(0.12, 0.3, 0.34, 0.75), 1.0)
	canvas.draw_line(Vector2(center + gap, baseline - 5.0),
		Vector2(right_end, baseline - 5.0), Color(0.12, 0.3, 0.34, 0.75), 1.0)


func _paint_card(canvas: CanvasItem, item: Dictionary, rect: Rect2, selected: bool,
		hovered: bool, alpha: float = 1.0) -> void:
	var premium := bool(item.get("premium", false))
	var price := int(item.get("price", 0))
	var affordable := state != null and not premium and state.crystals >= price
	var buy_rect := Rect2(rect.position + Vector2(0, GEOMETRY.BUY_TOP),
		Vector2(rect.size.x, GEOMETRY.BUY_HEIGHT))
	var buy_hovered := hovered and buy_rect.has_point(mouse_position)

	canvas.draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size),
		Color(0, 0, 0, 0.3 * alpha), true)
	canvas.draw_rect(rect, Color(GEOMETRY.COLOR_CARD.r, GEOMETRY.COLOR_CARD.g, GEOMETRY.COLOR_CARD.b,
		GEOMETRY.COLOR_CARD.a * alpha), true)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, GEOMETRY.TILE_HEIGHT)),
		Color(GEOMETRY.COLOR_TILE.r, GEOMETRY.COLOR_TILE.g, GEOMETRY.COLOR_TILE.b, GEOMETRY.COLOR_TILE.a * alpha), true)
	canvas.draw_line(rect.position + Vector2(1, 1),
		rect.position + Vector2(rect.size.x - 1, 1), Color(1, 1, 1, 0.05 * alpha), 1.0)

	var art: ShipModule = item.get("art") as ShipModule
	_draw_module_art_on(canvas, art, rect.position + Vector2(rect.size.x / 2.0, 28.0),
		0.78, alpha)
	if premium:
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)),
			Color(0.85, 0.7, 0.35, 0.8 * alpha), true)

	# Nom du module : dégradé au bas de la vignette, pour ne pas trancher l'art.
	for step in range(4):
		canvas.draw_rect(Rect2(rect.position + Vector2(0, GEOMETRY.TILE_HEIGHT - 15.0 + step * 4.0),
			Vector2(rect.size.x, 4.0)),
			Color(0.015, 0.04, 0.06, (0.35 + 0.17 * step) * alpha), true)
	_text(canvas, rect.position + Vector2(2, GEOMETRY.TILE_HEIGHT - 4.0),
		str(item.get("shortName", "")).to_upper(), 7,
		Color(0.78, 0.9, 0.97, 0.95 * alpha), rect.size.x - 4,
		HORIZONTAL_ALIGNMENT_CENTER)

	# Niveau, en pastille sur la vignette.
	canvas.draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(21, 11)),
		Color(0.02, 0.06, 0.09, 0.82 * alpha), true)
	canvas.draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(21, 11)),
		Color(0.18, 0.45, 0.45, 0.7 * alpha), false, 1.0)
	_text(canvas, rect.position + Vector2(3, 12), "N%d" % int(item.get("level", 1)),
		8, Color(0.6, 0.92, 0.86, 0.95 * alpha), 21, HORIZONTAL_ALIGNMENT_CENTER)

	# Prix, sur le bandeau du bas.
	var price_rect := Rect2(rect.position + Vector2(0, GEOMETRY.PRICE_TOP),
		Vector2(rect.size.x, GEOMETRY.PRICE_HEIGHT))
	canvas.draw_rect(price_rect, Color(0.02, 0.05, 0.08, 0.95 * alpha), true)
	canvas.draw_line(price_rect.position, price_rect.position + Vector2(rect.size.x, 0),
		Color(0.14, 0.3, 0.35, 0.8 * alpha), 1.0)
	if premium:
		_text(canvas, price_rect.position + Vector2(0, 11), "$", 9,
			Color(GEOMETRY.COLOR_GOLD.r, GEOMETRY.COLOR_GOLD.g, GEOMETRY.COLOR_GOLD.b, alpha), rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_draw_gem(canvas, price_rect.position + Vector2(10, 7.5), 3.6,
			Color(0.45, 0.86, 1.0, alpha))
		_text(canvas, price_rect.position + Vector2(16, 11), str(price), 9,
			Color(1.0, 0.87, 0.6, alpha))

	# Bouton d'achat.
	var fill := Color(0.06, 0.2, 0.16, 0.95 * alpha)
	var edge := Color(0.25, 0.83, 0.6, 0.9 * alpha)
	var label := "ACHETER"
	var label_color := Color(0.74, 1.0, 0.89, alpha)
	if buy_hovered and affordable:
		fill = Color(0.08, 0.3, 0.23, 0.98 * alpha)
		edge = Color(0.36, 0.96, 0.73, alpha)
	elif premium:
		fill = Color(0.18, 0.15, 0.08, 0.95 * alpha)
		edge = Color(0.62, 0.51, 0.26, 0.9 * alpha)
		label = "PREMIUM"
		label_color = Color(0.95, 0.83, 0.55, alpha)
	elif not affordable:
		fill = Color(0.08, 0.11, 0.14, 0.92 * alpha)
		edge = Color(0.2, 0.27, 0.31, 0.9 * alpha)
		label_color = Color(0.44, 0.53, 0.6, alpha)
		if buy_hovered:
			fill = Color(0.12, 0.16, 0.2, 0.95 * alpha)
	canvas.draw_rect(buy_rect, fill, true)
	canvas.draw_rect(buy_rect, edge, false, 1.0)
	_text(canvas, buy_rect.position + Vector2(0, 16), label, 8, label_color,
		buy_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	var border := Color(GEOMETRY.COLOR_BORDER.r, GEOMETRY.COLOR_BORDER.g, GEOMETRY.COLOR_BORDER.b,
		GEOMETRY.COLOR_BORDER.a * alpha)
	if selected:
		border = Color(GEOMETRY.COLOR_ACCENT.r, GEOMETRY.COLOR_ACCENT.g, GEOMETRY.COLOR_ACCENT.b, alpha)
	elif hovered:
		border = Color(0.3, 0.62, 0.68, 0.95 * alpha)
	canvas.draw_rect(rect, border, false, 1.5 if selected else 1.0)

	var index := int(item.get("index", -1))
	if index == _success_index and _success_timer > 0.0:
		canvas.draw_rect(rect, Color(0.45, 1.0, 0.7, _success_timer * 0.5), true)


func _draw_gem(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-radius, 0),
		center + Vector2(0, -radius * 1.35),
		center + Vector2(radius, 0),
		center + Vector2(0, radius * 1.35),
	]), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-radius, 0),
		center + Vector2(0, radius * 1.35),
		center + Vector2(0, 0),
	]), Color(1, 1, 1, color.a * 0.35))


func _paint_overlay(canvas: CanvasItem) -> void:
	_paint_drag(canvas)
	_paint_toast(canvas)


func _paint_drag(canvas: CanvasItem) -> void:
	if _drag_active and drag_index >= 0 and drag_index < items.size():
		var item: Dictionary = items[drag_index]
		var rect := Rect2(mouse_position - CARD_SIZE / 2.0, CARD_SIZE)
		_paint_card(canvas, item, rect, false, false, 0.95)
		var edge := GEOMETRY.COLOR_ACCENT if _drop_is_valid(drag_index) else GEOMETRY.COLOR_DANGER
		canvas.draw_rect(rect.grow(1.5), edge, false, 2.0)
		return
	if _inventory_drag_id.is_empty() or state == null:
		return
	var module := state.get_module(_inventory_drag_id)
	if module == null:
		return
	_draw_module_art_on(canvas, module, mouse_position, 0.72, 0.95)
	var preview := _sell_preview(_inventory_drag_id)
	var color := GEOMETRY.COLOR_ACCENT if bool(preview.get("ok", false)) else GEOMETRY.COLOR_DANGER
	canvas.draw_string(HangarAssets.font(), mouse_position + Vector2(-80, -40),
		"VENDRE" if bool(preview.get("ok", false)) else str(preview.get("reason", "")),
		HORIZONTAL_ALIGNMENT_CENTER, 160, 9, color)


func _draw_inventory() -> void:
	if state == null:
		return
	var store := _inventory_modules()
	var dragging := _drag_active and drag_index >= 0 and drag_index < items.size()
	var valid := dragging and _drop_is_valid(drag_index)
	var edge := Color(0.34, 0.95, 0.67, 0.85) if valid \
		else Color(1.0, 0.43, 0.36, 0.9)
	if dragging:
		var hovered := INVENTORY_RECT.has_point(mouse_position)
		draw_rect(INVENTORY_RECT, Color(0.28, 0.9, 0.58, 0.12 if valid else 0.09), true)
		draw_rect(INVENTORY_RECT, edge, false, 2.0 if hovered else 1.0)
		_text(self, Vector2(12, 36), _drop_hint(drag_index), 9, edge, 180)
	else:
		_text(self, Vector2(12, 36), "INVENTAIRE", 10,
			Color(0.64, 0.86, 0.82, 0.95), 120)
		_text(self, Vector2(96, 36), str(store.size()), 10, GEOMETRY.COLOR_GOLD, 68,
			HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(12, 42), Vector2(168, 42), Color(0.16, 0.38, 0.4, 0.7), 1.0)

	var visible := _inventory_visible_modules(store)
	var hovered_module := _inventory_hover_module()
	for index in range(visible.size()):
		var module: ShipModule = visible[index]
		var rect := _inventory_slot_rect(index)
		var selected := module.id == _inventory_selected_id
		var hover := hovered_module != null and hovered_module.id == module.id
		draw_rect(rect, Color(0.03, 0.06, 0.09, 0.62), true)
		var slot_edge := Color(0.1, 0.2, 0.24, 0.9)
		if selected:
			slot_edge = GEOMETRY.COLOR_ACCENT
		elif hover:
			slot_edge = Color(0.3, 0.62, 0.68, 0.9)
		draw_rect(rect, slot_edge, false, 1.0)
		if dragging and INVENTORY_RECT.has_point(mouse_position):
			draw_rect(rect.grow(-1.0), Color(0.32, 0.95, 0.6, 0.08), true)
		if module.location == "ship":
			draw_circle(rect.position + Vector2(rect.size.x - 7.0, 7.0), 2.4,
				Color(0.35, 0.8, 0.95, 0.9))
		if module.id == _inventory_drag_id:
			continue
		_draw_module_art_on(self, module, rect.get_center(), 0.54)
		if module.id == _inventory_flash_id and _inventory_flash_timer > 0.0:
			draw_rect(rect.grow(1.0), Color(0.4, 1.0, 0.7, _inventory_flash_timer), false,
				2.0)
	_draw_inventory_scroll()
	_draw_inventory_hint(hovered_module)


func _draw_inventory_scroll() -> void:
	var maximum := _inventory_max_scroll_row()
	if maximum == 0:
		return
	for control in [[INVENTORY_PREV_RECT, "^", _inventory_scroll_row > 0],
			[INVENTORY_NEXT_RECT, "v", _inventory_scroll_row < maximum]]:
		var rect: Rect2 = control[0]
		var enabled: bool = control[2]
		draw_rect(rect, Color(0.09, 0.16, 0.2, 0.9), true)
		draw_rect(rect, Color(0.32, 0.8, 0.72, 0.6 if enabled else 0.2), false, 1.0)
		_text(self, rect.position + Vector2(0, 13), str(control[1]), 9,
			Color(0.8, 0.95, 0.9, 0.95 if enabled else 0.3), rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)
	_text(self, Vector2(32, 300), "%d / %d" % [_inventory_scroll_row + 1, maximum + 1],
		9, GEOMETRY.COLOR_MUTED, 120, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_inventory_hint(hovered_module: ShipModule) -> void:
	var text := ""
	var color := GEOMETRY.COLOR_MUTED
	if not _inventory_drag_id.is_empty():
		text = "Relâchez sur VENDRE"
		color = GEOMETRY.COLOR_GOLD
	else:
		var module := hovered_module
		if module == null and not _inventory_selected_id.is_empty():
			module = state.get_module(_inventory_selected_id)
		if module != null:
			var title := DataStore.get_text(module.name_key, "default")
			if title.is_empty():
				title = module.name_key
			text = "%s%s  ·  N%d" % ["Équipé · " if module.location == "ship" else "",
				title, module.level]
		else:
			text = "Glissez un module vers VENDRE"
	_text(self, Vector2(12, 332), text, 8, color, 164)


func _draw_description() -> void:
	var item := _focus_shop_item()
	var module := _focus_inventory_module()
	if not item.is_empty():
		var title := "%s%s  ·  Niv. %d" % [
			"★ " if bool(item.get("premium", false)) else "",
			str(item.get("shortName", "")), int(item.get("level", 1))]
		_text(self, Vector2(196, 410), title, 11, Color(0.93, 0.87, 1.0, 0.98), 210)
		_draw_values(_shop_values(item))
		_draw_hint(_shop_hint(item))
		return
	if module != null:
		var title := DataStore.get_text(module.name_key, "default")
		if title.is_empty():
			title = module.name_key
		_text(self, Vector2(196, 410), "%s%s  ·  Niv. %d" % [
			"★ " if module.premium else "", title, module.level], 11,
			Color(0.93, 0.87, 1.0, 0.98), 210)
		_draw_values(_module_values(module))
		_draw_hint(_inventory_hint(module))
		return
	_text(self, Vector2(196, 410), "Sélectionnez un module", 10,
		Color(0.58, 0.72, 0.8, 0.85), 210)
	_text(self, Vector2(196, 430), "ACHETER ou glisser dans l'inventaire",
		9, GEOMETRY.COLOR_MUTED, 210)


func _draw_values(values: Array) -> void:
	for index in range(values.size()):
		var column := index % 3
		var row := index / 3
		var pair: Array = values[index]
		_text(self, Vector2(196 + column * 71, 425 + row * 13),
			"%s %s" % [pair[0], pair[1]], 9, Color(0.8, 0.89, 0.94, 0.92), 69)


func _draw_hint(value: String) -> void:
	_text(self, Vector2(196, 455), value, 9, GEOMETRY.COLOR_MUTED, 212)


func _paint_toast(canvas: CanvasItem) -> void:
	## Retour d'achat ou de refus, au-dessus de la grille : le joueur voit la
	## réponse sans quitter la carte qu'il vient de cliquer.
	if _status_timer <= 0.0 or status.is_empty():
		return
	var fade := clampf(_status_timer / 0.35, 0.0, 1.0)
	var rect := Rect2(290, 350, 400, 26)
	var color := GEOMETRY.COLOR_DANGER if status_error else Color(0.4, 1.0, 0.7, 1.0)
	canvas.draw_rect(rect, Color(0.015, 0.04, 0.06, 0.92 * fade), true)
	canvas.draw_rect(rect, Color(color.r, color.g, color.b, 0.85 * fade), false, 1.0)
	canvas.draw_string(HangarAssets.font(), rect.position + Vector2(0, 17), status,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9,
		Color(color.r, color.g, color.b, 0.98 * fade))


func trash_preview() -> Dictionary:
	## Aperçu de la revente : dès qu'un module d'inventaire est sélectionné, le
	## panneau VENDRE annonce son montant exact, comme `TRASH2` dans
	## `descModule` de l'original. Pendant le glissement, c'est le module
	## réellement saisi qui compte.
	var focus_id := _inventory_drag_id
	if focus_id.is_empty():
		focus_id = _inventory_selected_id
	if focus_id.is_empty():
		return {}
	return _sell_preview(focus_id)


func _draw_trash() -> void:
	var font := HangarAssets.font()
	var dragging := not _inventory_drag_id.is_empty()
	var preview := trash_preview()
	var focused := not preview.is_empty()
	var valid := bool(preview.get("ok", false))
	var edge := GEOMETRY.COLOR_ACCENT if valid else GEOMETRY.COLOR_DANGER
	if dragging:
		draw_rect(TRASH_RECT, Color(0.3, 0.95, 0.6, 0.12) if valid
			else Color(1.0, 0.4, 0.3, 0.1), true)
		draw_rect(TRASH_RECT, edge, false, 2.0)
	elif focused:
		## Sélection au repos : un liseré discret annonce la cible sans imiter
		## l'état actif d'un glissement en cours.
		draw_rect(TRASH_RECT, edge, false, 1.0)
	draw_string(font, TRASH_RECT.position + Vector2(0, 20), "VENDRE",
		HORIZONTAL_ALIGNMENT_CENTER, TRASH_RECT.size.x, 12,
		Color(1.0, 0.86, 0.68, 0.96))
	if focused:
		if valid:
			draw_string(font, TRASH_RECT.position + Vector2(0, 41),
				"Vendre +%d" % int(preview.get("refund", 0)),
				HORIZONTAL_ALIGNMENT_CENTER, TRASH_RECT.size.x, 10, edge)
			draw_string(font, TRASH_RECT.position + Vector2(0, 55),
				"Relâchez ici" if dragging else "Glissez vers VENDRE",
				HORIZONTAL_ALIGNMENT_CENTER, TRASH_RECT.size.x, 8,
				Color(0.75, 0.85, 0.88, 0.8))
		else:
			## La raison détaillée est dans la description (plus large) : ici on
			## évite d'inviter à un geste qui sera refusé.
			draw_string(font, TRASH_RECT.position + Vector2(0, 41),
				"Vente impossible", HORIZONTAL_ALIGNMENT_CENTER,
				TRASH_RECT.size.x, 10, edge)
			draw_string(font, TRASH_RECT.position + Vector2(0, 55),
				"Voir la description", HORIZONTAL_ALIGNMENT_CENTER,
				TRASH_RECT.size.x, 8, Color(0.75, 0.85, 0.88, 0.8))
	else:
		draw_string(font, TRASH_RECT.position + Vector2(0, 39),
			"Glissez un module de l'inventaire", HORIZONTAL_ALIGNMENT_CENTER,
			TRASH_RECT.size.x, 8, Color(0.62, 0.76, 0.8, 0.8))
		draw_string(font, TRASH_RECT.position + Vector2(0, 53),
			"Revente : moitié du prix", HORIZONTAL_ALIGNMENT_CENTER,
			TRASH_RECT.size.x, 8, Color(0.52, 0.66, 0.7, 0.7))


func _draw_module_art_on(canvas: CanvasItem, module: ShipModule, center: Vector2,
		art_scale: float, alpha: float = 1.0) -> void:
	if module == null:
		return
	var layers: Array = []
	for value in HangarAssets.module_layers(module,
			state.ship_level if state != null else module.level):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		var offset: Vector2 = layer.get("offset", Vector2.ZERO)
		var scale_value: Vector2 = layer.get("scale", Vector2.ONE)
		# La barre de vie du hangar n'est pas une partie de l'icône boutique.
		if offset == Vector2(-18, 0) and scale_value == Vector2(1, 1.5):
			continue
		layers.append(layer)
	HangarAssets.draw_layers(canvas, center, layers, art_scale, alpha)


# ------------------------------------------------------------- description


func _focus_shop_item() -> Dictionary:
	if selected_index >= 0 and selected_index < items.size():
		return items[selected_index]
	return {}


func _focus_inventory_module() -> ShipModule:
	if state == null or _inventory_selected_id.is_empty():
		return null
	return state.get_module(_inventory_selected_id)


func _shop_values(item: Dictionary) -> Array:
	var values: Array = []
	if bool(item.get("premium", false)):
		values.append(["Prix", "$"])
	else:
		values.append(["Prix", str(int(item.get("price", 0)))])
	var art: ShipModule = item.get("art") as ShipModule
	if art != null:
		_append_stats(values, art)
	return values.slice(0, 6)


func _module_values(module: ShipModule) -> Array:
	var values: Array = []
	var quote := state.sell_preview(module.id) if state != null else {}
	var refund := int(quote.get("refund", ProgressRules.sell_price(
		module.paid_price if module.paid_price > 0 else module.price)))
	values.append(["Valeur", str(refund)])
	_append_stats(values, module)
	return values.slice(0, 6)


func _append_stats(values: Array, module: ShipModule) -> void:
	values.append(["PV", str(int(module.stat("HP", 0)))])
	if int(module.stat("damage", 0)) > 0:
		values.append(["Dégâts", str(int(module.stat("damage", 0)))])
	if int(module.stat("range", 0)) > 0:
		values.append(["Portée", str(int(module.stat("range", 0)))])
	if float(module.stat("delay", 0)) > 0:
		values.append(["Recharge", "%.2f s" % (float(module.stat("delay")) / 60.0)])
	if int(module.stat("capacity", 0)) > 0:
		values.append(["Capacité", str(int(module.stat("capacity", 0)))])
	if int(module.stat("fuel", 0)) > 0:
		values.append(["Carburant", str(int(module.stat("fuel", 0)))])


func _shop_hint(item: Dictionary) -> String:
	if bool(item.get("premium", false)):
		return "Achat intégré indisponible"
	if state == null or state.crystals < int(item.get("price", 0)):
		return "Cristaux insuffisants : %d requis" % int(item.get("price", 0))
	return "ACHETER  ·  ou glisser vers l'inventaire"


func _inventory_hint(module: ShipModule) -> String:
	var preview := _sell_preview(module.id)
	if not bool(preview.get("ok", false)):
		return str(preview.get("reason", "Revente impossible"))
	return "Vendre +%d  ·  glissez vers VENDRE" % int(preview.get("refund", 0))


# --------------------------------------------------------------- inventaire


func _inventory_modules() -> Array:
	## Tout ce que le joueur possède, équipé ou au stock : l'inventaire du
	## shop montre les deux, avec un point sur les modules équipés. Les achats
	## récents arrivent en fin de liste grâce à leur identifiant croissant.
	if state == null:
		return []
	var result: Array = []
	for value in state.modules.values():
		var module := value as ShipModule
		if module != null:
			result.append(module)
	result.sort_custom(func(a: ShipModule, b: ShipModule) -> bool:
		return int(str(a.id).trim_prefix("m")) < int(str(b.id).trim_prefix("m")))
	return result


func _inventory_visible_modules(modules: Array = []) -> Array:
	var store := modules if not modules.is_empty() else _inventory_modules()
	var max_slots := GEOMETRY.INVENTORY_COLUMNS * GEOMETRY.INVENTORY_VISIBLE_ROWS
	if store.size() <= max_slots:
		return store
	var start := mini(_inventory_scroll_row * GEOMETRY.INVENTORY_COLUMNS,
		store.size() - max_slots)
	return store.slice(start, start + max_slots)


func _inventory_max_scroll_row() -> int:
	var rows := int(ceil(float(_inventory_modules().size()) / GEOMETRY.INVENTORY_COLUMNS))
	return maxi(0, rows - GEOMETRY.INVENTORY_VISIBLE_ROWS)


func _scroll_inventory_by(rows: int) -> void:
	_inventory_scroll_row = clampi(_inventory_scroll_row + rows, 0,
		_inventory_max_scroll_row())
	_redraw()


func _inventory_slot_rect(index: int) -> Rect2:
	var column := index % GEOMETRY.INVENTORY_COLUMNS
	var row := index / GEOMETRY.INVENTORY_COLUMNS
	return Rect2(GEOMETRY.INVENTORY_GRID_LEFT + column * GEOMETRY.INVENTORY_CELL_STEP,
		GEOMETRY.INVENTORY_GRID_TOP + row * GEOMETRY.INVENTORY_CELL_STEP, GEOMETRY.INVENTORY_SLOT,
		GEOMETRY.INVENTORY_SLOT)


func _inventory_slot_center(index: int) -> Vector2:
	return _inventory_slot_rect(index).get_center()


func _inventory_hover_module() -> ShipModule:
	if state == null or _drag_active or not _inventory_drag_id.is_empty():
		return null
	if not INVENTORY_RECT.has_point(mouse_position):
		return null
	return _inventory_module_at(mouse_position)


func _inventory_module_at(position: Vector2) -> ShipModule:
	var visible := _inventory_visible_modules()
	for index in range(visible.size()):
		if _inventory_slot_rect(index).has_point(position):
			return visible[index] as ShipModule
	return null


# -------------------------------------------------------------- défilement


func _max_scroll_px() -> float:
	return maxf(0.0, _content_height - SHOP_VIEW_RECT.size.y)


func _build_scroll_stops() -> void:
	## Une position par début de rangée, plus le bas exact du contenu : la
	## dernière rangée reste entièrement atteignable, même quand elle commence
	## sous le bas de la fenêtre.
	_stops.clear()
	var maximum := _max_scroll_px()
	if maximum <= 0.01:
		_stops.append(0.0)
		return
	for row in _rows:
		var y := float(row["y"])
		if y < maximum - 0.01:
			_stops.append(y)
	_stops.append(maximum)


func _scroll_offset() -> float:
	if _stops.is_empty():
		return 0.0
	return float(_stops[clampi(_scroll_row, 0, _stops.size() - 1)])


func _max_scroll_row() -> int:
	return maxi(0, _stops.size() - 1)


func _has_more_below() -> bool:
	## Vrai tant qu'il reste du contenu sous la fenêtre : c'est ce qui justifie
	## le dégradé du bas. À l'arrêt final, le dégradé s'efface.
	return _max_scroll_px() - _scroll_offset() > 1.0


func _scroll_by(rows: int) -> void:
	_scroll_row = clampi(_scroll_row + rows, 0, _max_scroll_row())
	_redraw()


func _item_rect(index: int) -> Rect2:
	if index < 0 or index >= items.size():
		return Rect2()
	var item: Dictionary = items[index]
	return Rect2(Vector2(GEOMETRY.GRID_LEFT + float(item["column"]) * GEOMETRY.COLUMN_STEP,
		SHOP_VIEW_RECT.position.y + float(item["contentY"]) - _scroll_offset()),
		CARD_SIZE)


func _item_visible(item: Dictionary) -> bool:
	var index := int(item.get("index", -1))
	if index < 0:
		return false
	var rect := _item_rect(index)
	return rect.end.y > SHOP_VIEW_RECT.position.y \
		and rect.position.y < SHOP_VIEW_RECT.end.y


func _buy_rect(index: int) -> Rect2:
	var rect := _item_rect(index)
	return Rect2(rect.position + Vector2(0, GEOMETRY.BUY_TOP),
		Vector2(rect.size.x, GEOMETRY.BUY_HEIGHT))


func _item_at(position: Vector2) -> int:
	if not SHOP_VIEW_RECT.has_point(position):
		return -1
	for index in range(items.size()):
		if _item_visible(items[index]) and _item_rect(index).has_point(position):
			return index
	return -1


# ------------------------------------------------------------------ achat


func _drop_is_valid(index: int) -> bool:
	if state == null or index < 0 or index >= items.size():
		return false
	var item: Dictionary = items[index]
	return not bool(item["premium"]) and state.crystals >= int(item["price"])


func _drop_hint(index: int) -> String:
	if index < 0 or index >= items.size():
		return "Inventaire"
	var item: Dictionary = items[index]
	if bool(item["premium"]):
		return "Premium indisponible"
	if state == null or state.crystals < int(item["price"]):
		return "Cristaux insuffisants"
	return "Déposer pour acheter"


func _purchase_item(index: int) -> void:
	if state == null or index < 0 or index >= items.size():
		return
	selected_index = index
	_inventory_selected_id = ""
	var item: Dictionary = items[index]
	if bool(item["premium"]):
		_set_status("Achat premium indisponible sans IAP.", true)
		Audio.play_sfx(15)
		return
	var result := state.buy_module(int(item["type"]), int(item["level"]))
	if not bool(result.get("ok", false)):
		if str(result.get("reason", "")) == "NOCRYSTALS":
			_set_status("Cristaux insuffisants : %d requis" % int(item["price"]), true)
		else:
			_set_status(str(result.get("reason", "Achat impossible")), true)
		Audio.play_sfx(15)
		return
	_set_status("%s acheté" % str(item["shortName"]), false)
	_success_index = index
	_success_timer = 0.7
	Audio.play_sfx(18)
	_inventory_scroll_row = _inventory_max_scroll_row()
	_inventory_flash_id = str(result.get("moduleId", ""))
	_inventory_flash_timer = 1.0
	state_changed.emit()


func _sell_preview(module_id: String) -> Dictionary:
	if state == null or module_id.is_empty():
		return {"ok": false, "reason": ""}
	return state.sell_preview(module_id)


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var preview := _sell_preview(module_id)
	if not bool(preview.get("ok", false)):
		_set_status(str(preview.get("reason", "Revente impossible")), true)
		Audio.play_sfx(15)
		return
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		_set_status("Vendu : +%d cristaux" % int(result.get("refund", 0)), false)
		Audio.play_sfx(18)
		if _inventory_selected_id == module_id:
			_inventory_selected_id = ""
		_inventory_scroll_row = mini(_inventory_scroll_row, _inventory_max_scroll_row())
		state_changed.emit()
	else:
		_set_status(str(result.get("reason", "Revente impossible")), true)
		Audio.play_sfx(15)


# ------------------------------------------------------------------ entrée


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position, (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		accept_event()
	elif event is InputEventMouseButton:
		if _touch_active:
			return
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
			var step := -1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if INVENTORY_RECT.has_point(mouse.position):
				_scroll_inventory_by(step)
			elif SHOP_VIEW_RECT.has_point(mouse.position):
				_scroll_by(step)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			if mouse.pressed:
				_cancel_drag()
			return
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_press(mouse.position)
		else:
			_end_press(mouse.position)
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if SHOP_VIEW_RECT.has_point(touch.position):
				_touch_scroll_pending = true
				_touch_scroll_start = touch.position
				_touch_scroll_last = touch.position.y
				_touch_scroll_accum = 0.0
			_begin_press(touch.position)
		else:
			var scrolled := _touch_scroll_active or _touch_scroll_was_active
			_touch_scroll_pending = false
			_touch_scroll_active = false
			_touch_scroll_was_active = false
			if scrolled:
				## Le geste était un défilement : il ne sélectionne ni n'achète.
				_drag_active = false
				drag_index = -1
				_press_index = -1
				_press_buy_index = -1
				_redraw()
			else:
				_end_press(touch.position)
			_touch_active = false
		accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _scroll_drag_active:
			_touch_active = true
			_scroll_to_track(drag.position.y)
			accept_event()
			return
		_touch_scroll(drag.position)
		_touch_active = true
		_move_pointer(drag.position, true)
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			if _drag_active or _press_index >= 0 or not _inventory_drag_id.is_empty():
				_cancel_drag()
			else:
				Audio.play_sfx(2)
				back_requested.emit()
			accept_event()


func _touch_scroll(position: Vector2) -> void:
	## Sur la grille, un glissement vertical fait défiler la liste ; un
	## glissement plutôt horizontal continue de porter la carte (achat ou
	## dépôt), comme à la souris.
	if not _touch_scroll_pending or _max_scroll_row() == 0:
		return
	var dx := position.x - _touch_scroll_start.x
	var dy := position.y - _touch_scroll_start.y
	if not _touch_scroll_active:
		if absf(dy) < 14.0:
			return
		if absf(dy) <= absf(dx) * 1.25:
			_touch_scroll_pending = false
			return
		## Le doigt quitte le geste d'achat : on abandonne la carte sans
		## passer par `_cancel_drag()`, qui couperait aussi le défilement.
		_drag_active = false
		drag_index = -1
		_press_index = -1
		_press_buy_index = -1
		_hover_key = ""
		_touch_active = true
		_touch_scroll_active = true
		_touch_scroll_was_active = true
		_touch_scroll_accum = 0.0
		_touch_scroll_last = _touch_scroll_start.y
	_touch_scroll_accum += position.y - _touch_scroll_last
	_touch_scroll_last = position.y
	while absf(_touch_scroll_accum) >= GEOMETRY.TOUCH_SCROLL_STEP:
		if _touch_scroll_accum > 0.0:
			_scroll_by(-1)
			_touch_scroll_accum -= GEOMETRY.TOUCH_SCROLL_STEP
		else:
			_scroll_by(1)
			_touch_scroll_accum += GEOMETRY.TOUCH_SCROLL_STEP


func _begin_press(position: Vector2) -> void:
	mouse_position = position
	_update_hover(position)
	_press_index = -1
	_press_buy_index = -1
	_press_position = position
	_inventory_press_id = ""
	_inventory_drag_id = ""
	if CLOSE_RECT.has_point(position):
		Audio.play_sfx(2)
		back_requested.emit()
		return
	if _max_scroll_row() > 0 and PREVIOUS_RECT.has_point(position):
		_scroll_by(-1)
		return
	if _max_scroll_row() > 0 and NEXT_RECT.has_point(position):
		_scroll_by(1)
		return
	if _scrollbar_press(position):
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_PREV_RECT.has_point(position):
		_scroll_inventory_by(-1)
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_NEXT_RECT.has_point(position):
		_scroll_inventory_by(1)
		return
	var index := _item_at(position)
	if index >= 0:
		_press_index = index
		_press_buy_index = index if _buy_rect(index).has_point(position) else -1
		selected_index = index
		_inventory_selected_id = ""
		status = ""
		Audio.play_sfx(2)
		_redraw()
		return
	var module := _inventory_module_at(position)
	if module != null:
		_inventory_press_id = module.id
		_inventory_selected_id = module.id
		selected_index = -1
		status = ""
		Audio.play_sfx(2)
	_redraw()


func _move_pointer(position: Vector2, pressed: bool) -> void:
	mouse_position = position
	if _scroll_drag_active and pressed:
		_scroll_to_track(position.y)
		return
	if _drag_active or not _inventory_drag_id.is_empty():
		_redraw()
		return
	if _press_index >= 0 and pressed \
			and position.distance_to(_press_position) >= GEOMETRY.DRAG_THRESHOLD:
		drag_index = _press_index
		_drag_active = true
		_press_buy_index = -1
		_hover_key = ""
		_redraw()
		return
	if not _inventory_press_id.is_empty() and pressed \
			and position.distance_to(_press_position) >= GEOMETRY.DRAG_THRESHOLD:
		_inventory_drag_id = _inventory_press_id
		_hover_key = ""
		_redraw()
		return
	if not pressed:
		_update_hover(position)
		_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	_scroll_drag_active = false
	var dragged := drag_index
	var was_drag := _drag_active
	var inventory_dragged := _inventory_drag_id
	var press_index := _press_index
	var press_buy := _press_buy_index
	var dropped := was_drag and dragged >= 0 and INVENTORY_RECT.has_point(position)
	_drag_active = false
	drag_index = -1
	_press_index = -1
	_press_buy_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	if not inventory_dragged.is_empty():
		if TRASH_RECT.has_point(position):
			_sell_module(inventory_dragged)
		else:
			_set_status("Déposez le module dans la zone VENDRE.", true, 2.0)
	elif dropped:
		_purchase_item(dragged)
	elif was_drag:
		_set_status("Déposez la carte dans l'inventaire à gauche.", true, 2.0)
	elif press_buy >= 0 and press_buy == press_index \
			and _buy_rect(press_buy).has_point(position):
		_purchase_item(press_buy)
	_redraw()


func _cancel_drag() -> void:
	drag_index = -1
	_drag_active = false
	_press_index = -1
	_press_buy_index = -1
	_inventory_press_id = ""
	_inventory_drag_id = ""
	_scroll_drag_active = false
	_touch_active = false
	_touch_scroll_pending = false
	_touch_scroll_active = false
	_touch_scroll_was_active = false
	_redraw()


func _update_hover(position: Vector2) -> void:
	var key := "close" if CLOSE_RECT.has_point(position) else ""
	if key.is_empty() and SHOP_VIEW_RECT.has_point(position):
		var index := _item_at(position)
		if index >= 0:
			key = "item:%d" % index
	if key.is_empty() and INVENTORY_RECT.has_point(position):
		var module := _inventory_module_at(position)
		if module != null:
			key = "inv:" + module.id
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)
