class_name ShopOverlay
extends Control

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")
## Boutique des modules.
##
## Géométrie reprise de ShopItem.as : cinq colonnes de 62 px à partir de
## x = 300 (pas de 95) en 820/compact, six colonnes de 74 px en large (20:9),
## carte = module 62 x 62, prix sous le module, bouton d'achat dessous,
## groupes empilés et défilement vertical. L'inventaire de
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
## Dimensions de la grille d'inventaire : lues par `progress_tests.gd`.
static var INVENTORY_COLUMNS := GEOMETRY.INVENTORY_COLUMNS
static var INVENTORY_VISIBLE_ROWS := GEOMETRY.INVENTORY_VISIBLE_ROWS
## `trash` de la scène : le panneau rouge du bas, où l'original revend les
## modules déposés.
static var TRASH_RECT := GEOMETRY.trash_rect()

## Taille d'une carte (module + prix + bouton).
static var CARD_SIZE := GEOMETRY.card_size()

var _base_close_rect := GEOMETRY.close_rect()
var _base_shop_view_rect := GEOMETRY.shop_view_rect()
var _base_previous_rect := GEOMETRY.previous_rect()
var _base_next_rect := GEOMETRY.next_rect()
var _base_scroll_track_rect := GEOMETRY.scroll_track_rect()
var _base_inventory_rect := GEOMETRY.inventory_rect()
var _base_inventory_prev_rect := GEOMETRY.inventory_prev_rect()
var _base_inventory_next_rect := GEOMETRY.inventory_next_rect()
var _base_trash_rect := GEOMETRY.trash_rect()
var _base_card_size := GEOMETRY.card_size()
## Taille courante d'une carte : 62 × 97 en 820/compact, 74 × 97 en large.
var card_size := GEOMETRY.card_size()
var stage_size := Vector2(App.STAGE_SIZE)
## Vrai sur mobile, dans les tests de zone sûre et en capture mobile : le HUD
## d'inventaire cadré remplace le panneau du décor dès 820 px logiques (mode
## compact) et s'agrandit au-delà de 968 px (mode large). Faux en 820
## bureau/éditeur pour préserver la référence visuelle.
var framed_inventory := false
## Décalage de la vue boutique et de la rangée panneau d'information + VENDRE
## (centrées entre l'inventaire et la croix).
var shop_offset := Vector2.ZERO
var bottom_offset := Vector2.ZERO
var header_offset := Vector2.ZERO
## Grille des cartes : première colonne et pas horizontal. En 820, la grille
## garde 62 px de large, 5 colonnes et un pas de 95 ; en large, les cartes
## passent à 74 px, la grille à 6 colonnes et le pas se resserre pour remplir
## la vue alignée sur la rangée basse.
var grid_left := GEOMETRY.GRID_LEFT
var column_step := GEOMETRY.COLUMN_STEP
## Colonnes de la grille : 5 en 820/compact, 6 en large.
var columns := GEOMETRY.COLUMNS
## HUD d'inventaire responsive des écrans larges : rectangle cadré, en-tête et
## aide déplacés à l'intérieur. Vide en 820 (le panneau du décor reste).
var inventory_panel_rect := Rect2()
var inventory_title_pos := Vector2.ZERO
var inventory_header_pos := Vector2.ZERO
var inventory_count_pos := Vector2.ZERO
var inventory_count_width := 68.0
var inventory_line_start := Vector2.ZERO
var inventory_line_end := Vector2.ZERO
var inventory_hint_pos := Vector2(8, 346)
var inventory_hint_width := 172.0
var _inventory_slot_origin := Vector2(GEOMETRY.INVENTORY_GRID_LEFT, GEOMETRY.INVENTORY_GRID_TOP)
var _inventory_slot_size := GEOMETRY.INVENTORY_SLOT
var _inventory_cell_step := GEOMETRY.INVENTORY_CELL_STEP


func sync_shop_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les rectangles viennent des nœuds du layout de la scène : l'éditeur
	## les montre et les déplace, le jeu lit leurs positions avant de
	## dessiner. Sans nœuds (tests, captures), les valeurs du JSON restent.
	## Même mécanisme que `HangarOverlay.sync_hud_layout`, qui en est le
	## modèle.
	_base_close_rect = GEOMETRY.close_rect()
	_base_shop_view_rect = GEOMETRY.shop_view_rect()
	_base_previous_rect = GEOMETRY.previous_rect()
	_base_next_rect = GEOMETRY.next_rect()
	_base_scroll_track_rect = GEOMETRY.scroll_track_rect()
	_base_inventory_rect = GEOMETRY.inventory_rect()
	_base_inventory_prev_rect = GEOMETRY.inventory_prev_rect()
	_base_inventory_next_rect = GEOMETRY.inventory_next_rect()
	_base_trash_rect = GEOMETRY.trash_rect()
	_base_card_size = GEOMETRY.card_size()
	CARD_SIZE = _base_card_size
	card_size = _base_card_size
	if layout != null:
		var origin := Vector2.ZERO
		if layout is Control:
			origin = (layout as Control).position
		for value in layout.get_children():
			var control := value as Control
			if control == null:
				continue
			var rect := Rect2(control.position + origin, control.size)
			match String(control.name):
				"CLOSE_RECT": _base_close_rect = rect
				"SHOP_VIEW_RECT": _base_shop_view_rect = rect
				"PREVIOUS_RECT": _base_previous_rect = rect
				"NEXT_RECT": _base_next_rect = rect
				"SCROLL_TRACK_RECT": _base_scroll_track_rect = rect
				"INVENTORY_RECT": _base_inventory_rect = rect
				"INVENTORY_PREV_RECT": _base_inventory_prev_rect = rect
				"INVENTORY_NEXT_RECT": _base_inventory_next_rect = rect
				"TRASH_RECT": _base_trash_rect = rect
				"CARD_SIZE":
					_base_card_size = rect.size
					CARD_SIZE = rect.size
					card_size = rect.size
		if hide_layout:
			layout.visible = false
	_apply_layout()
	_place_view()
	_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## HUD cadré sur mobile : panneau compact au-dessus de la rangée basse en
	## 820/16:9 ou avec une grande encoche, panneau large responsive au-delà de
	## 968 px logiques. Dans les deux cas le panneau s'écarte des bords de la
	## zone sûre (encoche, coins), la grille boutique est recentrée et la rangée
	## d'information + VENDRE reste centrée entre ce panneau et la croix, qui
	## s'ancre au bord droit avec le compteur de cristaux.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	_place_view()
	if _drag_layer != null:
		_drag_layer.size = stage_size
	_redraw()


func _apply_layout() -> void:
	var previous_columns := columns
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	header_offset = Vector2(extra, 0.0)
	CLOSE_RECT = _shift_rect(_base_close_rect, extra)
	card_size = _base_card_size
	var wide := GEOMETRY.is_wide_layout(stage_size.x)
	if wide:
		INVENTORY_RECT = GEOMETRY.wide_inventory_rect(stage_size.x)
		var arrows: Array = GEOMETRY.wide_inventory_arrows(stage_size.x)
		INVENTORY_PREV_RECT = arrows[0]
		INVENTORY_NEXT_RECT = arrows[1]
		_inventory_slot_origin = GEOMETRY.wide_inventory_grid_origin(stage_size.x)
		_inventory_slot_size = GEOMETRY.wide_inventory_slot(stage_size.x)
		_inventory_cell_step = GEOMETRY.wide_inventory_cell_step(stage_size.x)
		inventory_panel_rect = INVENTORY_RECT
		inventory_title_pos = GEOMETRY.INVENTORY_WIDE_TITLE_POS
		inventory_header_pos = GEOMETRY.INVENTORY_WIDE_HEADER_POS
		inventory_count_pos = GEOMETRY.wide_inventory_count_pos(stage_size.x)
		inventory_count_width = GEOMETRY.INVENTORY_WIDE_COUNT_WIDTH
		inventory_line_start = Vector2(GEOMETRY.INVENTORY_WIDE_TITLE_POS.x,
			GEOMETRY.INVENTORY_WIDE_LINE_Y)
		inventory_line_end = Vector2(INVENTORY_RECT.end.x - GEOMETRY.INVENTORY_PANEL_PADDING,
			GEOMETRY.INVENTORY_WIDE_LINE_Y)
		inventory_hint_pos = GEOMETRY.wide_inventory_hint_pos(stage_size.x)
		inventory_hint_width = GEOMETRY.wide_inventory_hint_width(stage_size.x)
		var available_left := INVENTORY_RECT.end.x
		var available_right := CLOSE_RECT.position.x
		var row_left := GEOMETRY.MODULE_PANEL_RECT.position.x
		var row_right := GEOMETRY.SELL_FRAME_LEFT + GEOMETRY.SELL_SHIFT + GEOMETRY.SELL_FRAME_WIDTH
		var row_width := row_right - row_left
		bottom_offset = Vector2(available_left + (available_right - available_left - row_width) * 0.5 - row_left, 0.0)
		var view_left := row_left + bottom_offset.x
		SHOP_VIEW_RECT = Rect2(view_left, _base_shop_view_rect.position.y, row_width,
			_base_shop_view_rect.size.y)
		shop_offset = Vector2(view_left - _base_shop_view_rect.position.x, 0.0)
		card_size = Vector2(GEOMETRY.SHOP_WIDE_CARD_WIDTH, _base_card_size.y)
		grid_left = view_left
		columns = GEOMETRY.SHOP_WIDE_COLUMNS
		column_step = (row_width - GEOMETRY.SHOP_WIDE_TRACK_STRIP - card_size.x) \
			/ float(columns - 1)
		SCROLL_TRACK_RECT = Rect2(
			SHOP_VIEW_RECT.end.x - GEOMETRY.SHOP_WIDE_TRACK_OFFSET,
			_base_scroll_track_rect.position.y, _base_scroll_track_rect.size.x,
			_base_scroll_track_rect.size.y)
	elif framed_inventory:
		INVENTORY_RECT = GEOMETRY.INVENTORY_COMPACT_RECT
		INVENTORY_PREV_RECT = GEOMETRY.INVENTORY_COMPACT_PREV_RECT
		INVENTORY_NEXT_RECT = GEOMETRY.INVENTORY_COMPACT_NEXT_RECT
		_inventory_slot_origin = Vector2(GEOMETRY.INVENTORY_COMPACT_GRID_LEFT, GEOMETRY.INVENTORY_COMPACT_GRID_TOP)
		_inventory_slot_size = GEOMETRY.INVENTORY_COMPACT_SLOT
		_inventory_cell_step = GEOMETRY.INVENTORY_CELL_STEP
		inventory_panel_rect = INVENTORY_RECT
		inventory_title_pos = GEOMETRY.INVENTORY_COMPACT_TITLE_POS
		inventory_header_pos = GEOMETRY.INVENTORY_COMPACT_HEADER_POS
		inventory_count_pos = GEOMETRY.INVENTORY_COMPACT_COUNT_POS
		inventory_count_width = GEOMETRY.INVENTORY_COMPACT_COUNT_WIDTH
		inventory_line_start = Vector2(GEOMETRY.INVENTORY_COMPACT_TITLE_POS.x,
			GEOMETRY.INVENTORY_COMPACT_LINE_Y)
		inventory_line_end = Vector2(INVENTORY_RECT.end.x - 12.0,
			GEOMETRY.INVENTORY_COMPACT_LINE_Y)
		inventory_hint_pos = GEOMETRY.INVENTORY_COMPACT_HINT_POS
		inventory_hint_width = GEOMETRY.INVENTORY_COMPACT_HINT_WIDTH
		shop_offset = Vector2(extra * 0.5, 0.0)
		bottom_offset = Vector2.ZERO
		if extra > 0.0:
			var row_left := GEOMETRY.MODULE_PANEL_RECT.position.x
			var row_right := GEOMETRY.SELL_FRAME_LEFT + GEOMETRY.SELL_SHIFT + GEOMETRY.SELL_FRAME_WIDTH
			var row_width := row_right - row_left
			var left_margin := INVENTORY_RECT.position.x
			bottom_offset = Vector2(left_margin + (CLOSE_RECT.position.x - left_margin
				- row_width) * 0.5 - row_left, 0.0)
		SHOP_VIEW_RECT = _shift_rect(_base_shop_view_rect, shop_offset.x)
		SCROLL_TRACK_RECT = _shift_rect(_base_scroll_track_rect, shop_offset.x)
		grid_left = GEOMETRY.GRID_LEFT + shop_offset.x
		column_step = GEOMETRY.COLUMN_STEP
		columns = GEOMETRY.COLUMNS
	else:
		INVENTORY_RECT = _base_inventory_rect
		INVENTORY_PREV_RECT = _base_inventory_prev_rect
		INVENTORY_NEXT_RECT = _base_inventory_next_rect
		_inventory_slot_origin = Vector2(GEOMETRY.INVENTORY_GRID_LEFT, GEOMETRY.INVENTORY_GRID_TOP)
		_inventory_slot_size = GEOMETRY.INVENTORY_SLOT
		_inventory_cell_step = GEOMETRY.INVENTORY_CELL_STEP
		inventory_panel_rect = Rect2()
		inventory_hint_pos = Vector2(8, 346)
		inventory_hint_width = 172.0
		shop_offset = Vector2(extra * 0.5, 0.0)
		bottom_offset = Vector2.ZERO
		SHOP_VIEW_RECT = _shift_rect(_base_shop_view_rect, shop_offset.x)
		SCROLL_TRACK_RECT = _shift_rect(_base_scroll_track_rect, shop_offset.x)
		grid_left = GEOMETRY.GRID_LEFT + shop_offset.x
		column_step = GEOMETRY.COLUMN_STEP
		columns = GEOMETRY.COLUMNS
	PREVIOUS_RECT = _shift_rect(_base_previous_rect, shop_offset.x)
	NEXT_RECT = _shift_rect(_base_next_rect, shop_offset.x)
	TRASH_RECT = _shift_rect(_base_trash_rect, bottom_offset.x)
	if columns != previous_columns and state != null:
		_refresh()


static func _shift_rect(rect: Rect2, dx: float) -> Rect2:
	return Rect2(rect.position + Vector2(dx, 0.0), rect.size)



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
## Cible d'audit : les contrôles headless remplacent `self` pour enregistrer
## le vrai `_draw()` sans rendre d'image.
var draw_target = null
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
	CARD_SIZE = GEOMETRY.card_size()
	_build_layers()
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	set_process(true)
	queue_redraw()


func _build_layers() -> void:
	_view = ShopLayer.new()
	_view.name = "ShopView"
	_view.clip_contents = true
	_view.painter = _paint_shop
	add_child(_view)
	_place_view()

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
		var card_rows := int(ceil(float(entries.size()) / float(columns)))
		for row in range(card_rows):
			_rows.append({"y": content + row * GEOMETRY.ROW_PITCH, "height": card_size.y})
			for column in range(columns):
				var offset := row * columns + column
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


func _place_view() -> void:
	## Une seule source pour la position et la taille du clip : le constructeur
	## des couches et la synchronisation du layout passent par ici.
	if _view == null:
		return
	_view.position = SHOP_VIEW_RECT.position
	_view.size = SHOP_VIEW_RECT.size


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

const SKIN := preload("res://scripts/shop/shop_skin.gd")


func _canvas_or_self(canvas = null):
	if canvas != null:
		return canvas
	return draw_target if draw_target != null else self


func _draw() -> void:
	var canvas = _canvas_or_self()
	_draw_header(canvas)
	_draw_inventory(canvas)
	_draw_scroll_controls(canvas)
	_draw_scroll_track(canvas)
	_draw_description(canvas)
	_draw_trash(canvas)
	if CLOSE_RECT.has_point(mouse_position):
		canvas.draw_rect(CLOSE_RECT, Color(1, 1, 1, 0.08), true)


func _text(canvas, position: Vector2, value: String, size: int,
		color: Color, width: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(HangarAssets.font(), position, value, align, width, size, color)


func _draw_header(canvas = null) -> void:
	var target = _canvas_or_self(canvas)
	var crystals := state.crystals if state != null else 0
	SKIN.draw_header(target, crystals, header_offset, inventory_panel_rect.size.x <= 0.0)


func _draw_scroll_controls(canvas = null) -> void:
	var target = _canvas_or_self(canvas)
	var maximum := _max_scroll_row()
	if maximum == 0:
		return
	SKIN.draw_scroll_controls(target, mouse_position, _scroll_row, maximum,
		PREVIOUS_RECT, NEXT_RECT)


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


func _draw_scroll_track(canvas = null) -> void:
	if _max_scroll_row() == 0 or _max_scroll_px() <= 0.0:
		return
	var target = _canvas_or_self(canvas)
	SKIN.draw_scroll_track(target, mouse_position, _scroll_offset(), _max_scroll_px(),
		SCROLL_TRACK_RECT, SHOP_VIEW_RECT)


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


func _paint_shop(canvas) -> void:
	SKIN.paint_shop(canvas, _headers, items, SHOP_VIEW_RECT, card_size,
		_scroll_offset(), mouse_position, selected_index, _drag_active,
		_inventory_drag_id, _item_visible, _item_rect, _has_more_below(),
		_draw_module_art_on, columns, grid_left, column_step, _success_index,
		_success_timer)




func _paint_card(canvas, item: Dictionary, rect: Rect2, selected: bool,
		hovered: bool, alpha: float = 1.0) -> void:
	SKIN.paint_card(canvas, item, rect, selected, hovered, SHOP_VIEW_RECT, card_size,
		mouse_position, alpha, _draw_module_art_on, _success_index, _success_timer)




func _paint_overlay(canvas) -> void:
	SKIN.paint_overlay(canvas, _paint_drag, _paint_toast)


func _paint_drag(canvas) -> void:
	SKIN.paint_drag(canvas, mouse_position, _drag_active, drag_index, items,
		_inventory_drag_id, _paint_card, _drop_is_valid, _module_of_id,
		_sell_preview, _draw_module_art_on, card_size)


func _draw_inventory(canvas = null) -> void:
	if state == null:
		return
	var target = _canvas_or_self(canvas)
	var store := _inventory_modules()
	var dragging := _drag_active and drag_index >= 0 and drag_index < items.size()
	var hud := {}
	if inventory_panel_rect.size.x > 0.0:
		hud = {
			"panel_rect": inventory_panel_rect,
			"title_pos": inventory_title_pos,
			"header_pos": inventory_header_pos,
			"count_pos": inventory_count_pos,
			"count_width": inventory_count_width,
			"line_start": inventory_line_start,
			"line_end": inventory_line_end,
		}
	SKIN.draw_inventory(target, INVENTORY_RECT, store,
		_inventory_visible_modules(store), dragging, drag_index, mouse_position,
		_inventory_selected_id, _inventory_flash_id, _inventory_flash_timer,
		_inventory_hover_module(), _inventory_drag_id, _inventory_scroll_row,
		_inventory_max_scroll_row(), _inventory_slot_rect, _draw_module_art_on,
		Vector2.ZERO, INVENTORY_PREV_RECT, INVENTORY_NEXT_RECT, hud)
	SKIN.draw_inventory_hint(target, _inventory_hover_module(),
		_inventory_selected_id, _inventory_drag_id, state, Vector2.ZERO,
		inventory_hint_pos, inventory_hint_width)






func _draw_description(canvas = null) -> void:
	var target = _canvas_or_self(canvas)
	SKIN.draw_description(target, _focus_shop_item(), _focus_inventory_module(),
		_shop_values, _shop_hint, bottom_offset, _draw_module_art_on)






func _paint_toast(canvas) -> void:
	SKIN.paint_toast(canvas, status, status_error, _status_timer, bottom_offset)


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


func _draw_trash(canvas = null) -> void:
	var target = _canvas_or_self(canvas)
	SKIN.draw_trash(target, TRASH_RECT, not _inventory_drag_id.is_empty(),
		trash_preview(), state)


func _draw_module_art_on(canvas, module: ShipModule, center: Vector2,
		art_scale: float, alpha: float = 1.0) -> void:
	SKIN.draw_module_art_on(canvas, module, center, art_scale, alpha, state)


# ------------------------------------------------------------- description


func _focus_shop_item() -> Dictionary:
	if selected_index >= 0 and selected_index < items.size():
		return items[selected_index]
	return {}


func _focus_inventory_module() -> ShipModule:
	if state == null or _inventory_selected_id.is_empty():
		return null
	return state.get_module(_inventory_selected_id)


func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func _shop_values(focus) -> Array:
	## `focus` : carte de boutique (Dictionary) ou module possédé (ShipModule).
	var values: Array = []
	var art: ShipModule = null
	if focus is Dictionary:
		var item: Dictionary = focus
		if bool(item.get("premium", false)):
			values.append([_t("UI_SHOP_STAT_PRICE"), "$"])
		else:
			values.append([_t("UI_SHOP_STAT_PRICE"), str(int(item.get("price", 0)))])
		art = item.get("art") as ShipModule
	elif focus is ShipModule:
		art = focus as ShipModule
	if art != null:
		_append_stats(values, art)
	return values.slice(0, 6)




func _append_stats(values: Array, module: ShipModule) -> void:
	values.append([_t("UI_SHOP_STAT_HP"), str(int(module.stat("HP", 0)))])
	if int(module.stat("damage", 0)) > 0:
		values.append([_t("UI_SHOP_STAT_DAMAGE"), str(int(module.stat("damage", 0)))])
	if int(module.stat("range", 0)) > 0:
		values.append([_t("UI_SHOP_STAT_RANGE"), str(int(module.stat("range", 0)))])
	if float(module.stat("delay", 0)) > 0:
		values.append([_t("UI_SHOP_STAT_RELOAD"),
			"%.2f s" % (float(module.stat("delay")) / 60.0)])
	if int(module.stat("capacity", 0)) > 0:
		values.append([_t("UI_SHOP_STAT_CAPACITY"), str(int(module.stat("capacity", 0)))])
	if int(module.stat("fuel", 0)) > 0:
		values.append([_t("UI_SHOP_STAT_FUEL"), str(int(module.stat("fuel", 0)))])


func _shop_hint(focus) -> String:
	if focus is ShipModule:
		return _inventory_hint(focus as ShipModule)
	if not (focus is Dictionary):
		return ""
	var item: Dictionary = focus
	if bool(item.get("premium", false)):
		return _t("UI_SHOP_PREMIUM_UNAVAILABLE")
	if state == null or state.crystals < int(item.get("price", 0)):
		return _t("UI_SHOP_NOT_ENOUGH_CRYSTALS") % int(item.get("price", 0))
	return _t("UI_SHOP_HINT_BUY")


func _inventory_hint(module: ShipModule) -> String:
	var preview := _sell_preview(module.id)
	if not bool(preview.get("ok", false)):
		return str(preview.get("reason", _t("UI_SHOP_SELL_IMPOSSIBLE")))
	return _t("UI_SHOP_HINT_SELL") % int(preview.get("refund", 0))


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
	## Fenêtre alignée sur les rangées : la dernière page peut avoir des cases
	## vides, mais aucun module n'est coupé ni décalé d'une colonne.
	var max_scroll := _inventory_max_scroll_for(store.size())
	var row := clampi(_inventory_scroll_row, 0, max_scroll)
	var start := row * GEOMETRY.INVENTORY_COLUMNS
	return store.slice(start, start + max_slots)


func _inventory_max_scroll_for(size: int) -> int:
	var rows := int(ceil(float(size) / GEOMETRY.INVENTORY_COLUMNS))
	return maxi(0, rows - GEOMETRY.INVENTORY_VISIBLE_ROWS)


func _inventory_max_scroll_row() -> int:
	return _inventory_max_scroll_for(_inventory_modules().size())


func _scroll_inventory_by(rows: int) -> void:
	_inventory_scroll_row = clampi(_inventory_scroll_row + rows, 0,
		_inventory_max_scroll_row())
	_redraw()


func _inventory_slot_rect(index: int) -> Rect2:
	var column := index % GEOMETRY.INVENTORY_COLUMNS
	var row := index / GEOMETRY.INVENTORY_COLUMNS
	return Rect2(_inventory_slot_origin.x + column * _inventory_cell_step,
		_inventory_slot_origin.y + row * _inventory_cell_step, _inventory_slot_size,
		_inventory_slot_size)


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
	return Rect2(Vector2(grid_left + float(item["column"]) * column_step,
		SHOP_VIEW_RECT.position.y + float(item["contentY"]) - _scroll_offset()),
		card_size)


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
		return _t("UI_SHOP_INVENTORY")
	var item: Dictionary = items[index]
	if bool(item["premium"]):
		return _t("UI_SHOP_PREMIUM_UNAVAILABLE_SHORT")
	if state == null or state.crystals < int(item["price"]):
		return _t("UI_SHOP_NOT_ENOUGH_CRYSTALS_SHORT")
	return _t("UI_SHOP_DROP_TO_BUY")


func _purchase_item(index: int) -> void:
	if state == null or index < 0 or index >= items.size():
		return
	selected_index = index
	_inventory_selected_id = ""
	var item: Dictionary = items[index]
	if bool(item["premium"]):
		_set_status(_t("UI_SHOP_PREMIUM_NO_IAP"), true)
		Audio.play_sfx(15)
		return
	var result := state.buy_module(int(item["type"]), int(item["level"]))
	if not bool(result.get("ok", false)):
		if str(result.get("reason", "")) == "NOCRYSTALS":
			_set_status(_t("UI_SHOP_NOT_ENOUGH_CRYSTALS") % int(item["price"]), true)
		else:
			_set_status(_t("UI_SHOP_BUY_IMPOSSIBLE"), true)
		Audio.play_sfx(15)
		return
	_set_status(_t("UI_SHOP_BOUGHT") % str(item["shortName"]), false)
	_success_index = index
	_success_timer = 0.7
	Audio.play_sfx(18)
	_inventory_scroll_row = _inventory_max_scroll_row()
	_inventory_flash_id = str(result.get("moduleId", ""))
	_inventory_flash_timer = 1.0
	state_changed.emit()


func _module_of_id(module_id: String) -> ShipModule:
	if state == null or module_id.is_empty():
		return null
	return state.get_module(module_id)


func _sell_preview(module_id: String) -> Dictionary:
	if state == null or module_id.is_empty():
		return {"ok": false, "reason": ""}
	var preview := state.sell_preview(module_id)
	if bool(preview.get("ok", false)) or preview.is_empty():
		return preview
	var localized := preview.duplicate()
	match str(preview.get("code", "")):
		"not_found":
			localized["reason"] = _t("UI_SHOP_ERR_NOT_FOUND")
		"premium":
			localized["reason"] = _t("UI_SHOP_ERR_PREMIUM")
		"no_cabin", "no_fuel", "no_capacity":
			localized["reason"] = DataStore.validation_reason(preview)
		_:
			localized["reason"] = _t("UI_SHOP_ERR_INVALID_SHIP")
	return localized


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var preview := _sell_preview(module_id)
	if not bool(preview.get("ok", false)):
		_set_status(str(preview.get("reason", _t("UI_SHOP_SELL_IMPOSSIBLE"))), true)
		Audio.play_sfx(15)
		return
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		_set_status(_t("UI_SHOP_SOLD") % int(result.get("refund", 0)), false)
		Audio.play_sfx(18)
		if _inventory_selected_id == module_id:
			_inventory_selected_id = ""
		_inventory_scroll_row = mini(_inventory_scroll_row, _inventory_max_scroll_row())
		state_changed.emit()
	else:
		_set_status(_t("UI_SHOP_SELL_IMPOSSIBLE"), true)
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
			_set_status(_t("UI_SHOP_DROP_IN_SELL"), true, 2.0)
	elif dropped:
		_purchase_item(dragged)
	elif was_drag:
		_set_status(_t("UI_SHOP_DROP_IN_INVENTORY"), true, 2.0)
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
