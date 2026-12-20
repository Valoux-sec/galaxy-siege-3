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
const NAV_STICK_DEADZONE := 0.55
const NAV_STICK_RELEASE := 0.3
const FX := preload("res://scripts/ui/screen_fx.gd")
const SUCCESS_FX_DURATION := 0.7
const SELL_FX_DURATION := 0.55

signal state_changed
signal back_requested
signal module_bought(type_id: int, level: int)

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
## Navigation clavier / manette : cible de focus courante et anneau visible.
## La souris et le tactile gardent leurs chemins ; ils masquent juste l'anneau.
var _focus_key := ""
var _focus_visible := false
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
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
## Confirmation d'achat ou de vente : dialogue modal léger (YES/NO), souris,
## tactile, clavier et manette. Action vide = aucun dialogue ouvert.
var _confirm_action := ""
var _confirm_index := -1
var _confirm_module_id := ""
var _confirm_title := ""
var _confirm_text := ""
var _confirm_focus := "yes"
var _confirm_hover := ""
var _confirm_press := ""
var _sell_fx_timer := 0.0
var _view: ShopLayer = null
var _drag_layer: ShopLayer = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	CARD_SIZE = GEOMETRY.card_size()
	_build_layers()
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	if not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	set_process(true)
	_grab_initial_focus.call_deferred()
	queue_redraw()


func _grab_initial_focus() -> void:
	if is_inside_tree() and is_visible_in_tree():
		grab_focus()


func _on_language_changed() -> void:
	## Les noms de modules et les libellés changent : on reconstruit la liste
	## sans perdre la sélection ni le focus.
	_refresh()
	if selected_index >= items.size():
		selected_index = items.size() - 1
	if confirm_open():
		_refresh_confirm_texts()
	_redraw()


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
	elif what == NOTIFICATION_FOCUS_EXIT:
		_focus_visible = false
		_stick_axes = Vector2.ZERO
		_stick_direction = Vector2i.ZERO
		_redraw()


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
	_clear_confirm()
	_sell_fx_timer = 0.0
	_cancel_drag()
	_refresh()
	# Sélection initiale : le panneau de description annonce tout de suite le
	# premier module plutôt que de rester vide.
	selected_index = 0 if not items.is_empty() else -1
	_inventory_scroll_row = _inventory_max_scroll_row()
	_focus_key = "item:0" if not items.is_empty() else "close"
	_focus_visible = false
	_stick_axes = Vector2.ZERO
	_stick_direction = Vector2i.ZERO
	if is_inside_tree() and not has_focus() and is_visible_in_tree():
		_grab_initial_focus.call_deferred()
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
			else ("WEAPONS" if type_id in [10, 15, 30, 35, 36, 50, 60, 61, 62] else "SERVICES")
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
	if _sell_fx_timer > 0.0:
		_sell_fx_timer = maxf(0.0, _sell_fx_timer - delta)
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


func _pointer_position() -> Vector2:
	## Le survol souris est ignoré pendant la navigation clavier/manette : sans
	## cela, un pointeur resté sur un autre contrôle dessinerait un second cadre
	## décalé en plus du focus.
	return Vector2(-1.0, -1.0) if _focus_visible else mouse_position


func _draw() -> void:
	var canvas = _canvas_or_self()
	_draw_header(canvas)
	_draw_inventory(canvas)
	_draw_scroll_controls(canvas)
	_draw_scroll_track(canvas)
	_draw_description(canvas)
	_draw_trash(canvas)
	if not _focus_visible and CLOSE_RECT.has_point(mouse_position):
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
	SKIN.draw_scroll_controls(target, _pointer_position(), _scroll_row, maximum,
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
	SKIN.draw_scroll_track(target, _pointer_position(), _scroll_offset(), _max_scroll_px(),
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
		_scroll_offset(), _pointer_position(), selected_index, _drag_active,
		_inventory_drag_id, _item_visible, _item_rect, _has_more_below(),
		_draw_module_art_on, columns, grid_left, column_step, _success_index,
		_success_timer, state.crystals if state != null else 0)




func _paint_card(canvas, item: Dictionary, rect: Rect2, selected: bool,
		hovered: bool, alpha: float = 1.0) -> void:
	SKIN.paint_card(canvas, item, rect, selected, hovered, SHOP_VIEW_RECT, card_size,
		mouse_position, alpha, _draw_module_art_on, _success_index, _success_timer,
		state.crystals if state != null else 0)




func _paint_overlay(canvas) -> void:
	SKIN.paint_overlay(canvas, _paint_drag, _paint_toast, _paint_focus,
		_paint_fx, _paint_confirm)


func _paint_fx(canvas) -> void:
	## Éclats courts après un achat (carte) ou une vente (zone VENDRE) :
	## nuls au repos, donc absents des captures de référence.
	if _success_timer > 0.0 and _success_index >= 0 and _success_index < items.size():
		var progress := FX.burst_progress(_success_timer, SUCCESS_FX_DURATION)
		var rect := _item_rect(_success_index)
		if rect.size.x > 0.0:
			FX.draw_burst(canvas, rect.get_center(), progress,
				GEOMETRY.COLOR_ACCENT, 46.0, 8, 2.0)
	if _sell_fx_timer > 0.0:
		var progress := FX.burst_progress(_sell_fx_timer, SELL_FX_DURATION)
		FX.draw_burst(canvas, TRASH_RECT.get_center(), progress,
			GEOMETRY.COLOR_GOLD, 54.0, 8, 2.0)


func _paint_confirm(canvas) -> void:
	if not confirm_open():
		return
	SKIN.draw_confirm(canvas, stage_size, _confirm_title, _confirm_text,
		_confirm_focus if _focus_visible else "", _confirm_hover)


func _paint_drag(canvas) -> void:
	SKIN.paint_drag(canvas, mouse_position, _drag_active, drag_index, items,
		_inventory_drag_id, _paint_card, _drop_is_valid, _module_of_id,
		_sell_preview, _draw_module_art_on, card_size)


func _paint_focus(canvas) -> void:
	## Peint sur le calque supérieur (après la vue découpée) pour que l'anneau
	## reste au-dessus des cartes et ne soit pas rogné par le clip.
	if not _focus_visible or _focus_key.is_empty() or confirm_open():
		return
	## La case d'inventaire sélectionnée et le panneau VENDRE actif dessinent
	## déjà leur propre liseré : un anneau extérieur décalé ferait doublon.
	if _focus_key.begins_with("inv:"):
		return
	if _focus_key == "trash" and not trash_preview().is_empty():
		return
	var rect := _focus_rect_for_key(_focus_key)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	if _focus_key.begins_with("item:"):
		var clipped := rect.intersection(SHOP_VIEW_RECT)
		if clipped.size.x <= 2.0 or clipped.size.y <= 2.0:
			return
		SKIN.draw_focus(canvas, clipped.grow(-1.0), "card")
		var index := int(_focus_key.trim_prefix("item:"))
		var buy := _buy_rect(index).intersection(SHOP_VIEW_RECT)
		if buy.size.x > 2.0 and buy.size.y > 2.0:
			SKIN.draw_focus(canvas, buy.grow(-1.0), "button")
	else:
		SKIN.draw_focus(canvas, rect, "button")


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
		_inventory_visible_modules(store), dragging, drag_index, _pointer_position(),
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
	## Aperçu de la revente : dès qu'un module du stock est sélectionné, le
	## panneau VENDRE annonce son montant exact, comme `TRASH2` dans
	## `descModule` de l'original. Pendant le glissement, c'est le module
	## réellement saisi qui compte. Un module installé dans le vaisseau n'est
	## jamais concerné par l'inventaire de la boutique.
	var focus_id := _inventory_drag_id
	if focus_id.is_empty():
		focus_id = _inventory_selected_id
	if focus_id.is_empty():
		return {}
	var module := _module_of_id(focus_id)
	if module == null or module.location != "store":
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
	var module := state.get_module(_inventory_selected_id)
	if module == null or module.location != "store":
		return null
	return module


func _t(key: String) -> String:
	return DataStore.get_text(key, "default")


func confirm_open() -> bool:
	return not _confirm_action.is_empty()


func confirm_yes_rect() -> Rect2:
	return (FX.confirm_button_rects(stage_size) as Dictionary)["yes"]


func confirm_no_rect() -> Rect2:
	return (FX.confirm_button_rects(stage_size) as Dictionary)["no"]


func _confirm_key_at(position: Vector2) -> String:
	if not confirm_open():
		return ""
	if confirm_yes_rect().has_point(position):
		return "yes"
	if confirm_no_rect().has_point(position):
		return "no"
	return ""


func _refresh_confirm_texts() -> void:
	## Reconstruit le texte du dialogue dans la langue courante.
	if _confirm_action == "buy" and _confirm_index >= 0 and _confirm_index < items.size():
		var item: Dictionary = items[_confirm_index]
		_confirm_title = _t("UI_SHOP_CONFIRM_BUY_TITLE")
		_confirm_text = _t("UI_SHOP_CONFIRM_BUY_TEXT") % [
			"%s %s" % [str(item.get("shortName", "")),
				_t("UI_SHOP_LEVEL_SHORT") % int(item.get("level", 1))],
			int(item.get("price", 0))]
	elif _confirm_action == "sell":
		var module := _module_of_id(_confirm_module_id)
		var preview := _sell_preview(_confirm_module_id)
		if module == null or not bool(preview.get("ok", false)):
			_clear_confirm()
			return
		var module_title := DataStore.get_text(module.name_key, "default")
		if module_title.is_empty():
			module_title = module.name_key
		_confirm_title = _t("UI_SHOP_CONFIRM_SELL_TITLE")
		_confirm_text = _t("UI_SHOP_CONFIRM_SELL_TEXT") % [module_title,
			int(preview.get("refund", 0))]


func _open_confirm(action: String, index: int, module_id: String) -> void:
	_confirm_action = action
	_confirm_index = index
	_confirm_module_id = module_id
	_confirm_focus = "yes"
	_confirm_hover = ""
	_confirm_press = ""
	_refresh_confirm_texts()
	if _confirm_action.is_empty():
		return
	Audio.set_modal(true)
	_cancel_drag()
	Audio.play_sfx(2)
	_redraw()


func _exit_tree() -> void:
	if confirm_open():
		Audio.set_modal(false)


func _clear_confirm() -> void:
	if confirm_open():
		Audio.set_modal(false)
	_confirm_action = ""
	_confirm_index = -1
	_confirm_module_id = ""
	_confirm_title = ""
	_confirm_text = ""
	_confirm_hover = ""
	_confirm_press = ""


func _cancel_confirm() -> void:
	if not confirm_open():
		return
	_clear_confirm()
	_redraw()


func _confirm_move_focus() -> void:
	_confirm_focus = "no" if _confirm_focus == "yes" else "yes"
	## Le clavier ou la manette viennent de reprendre la main : l'anneau de
	## focus doit être visible même si le dialogue a été ouvert à la souris.
	_focus_visible = true
	Audio.play_sfx(3)
	_redraw()


func _confirm_activate(key: String) -> void:
	if key == "yes":
		_accept_confirm()
	else:
		_cancel_confirm()


func _accept_confirm() -> void:
	## Exécute l'action confirmée : l'achat ou la vente réels passent par les
	## mêmes règles que l'API (`_purchase_item` / `_sell_module`).
	var action := _confirm_action
	var index := _confirm_index
	var module_id := _confirm_module_id
	_clear_confirm()
	if action == "buy":
		_purchase_item(index)
	elif action == "sell":
		_sell_module(module_id)
	_redraw()


func _request_purchase(index: int) -> void:
	## Point d'entrée des boutons, dépôts et validation clavier : un achat
	## valide demande confirmation ; un refus (premium, cristaux) reste direct.
	if state == null or index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	if bool(item.get("premium", false)) or state.crystals < int(item.get("price", 0)):
		_purchase_item(index)
		return
	selected_index = index
	_inventory_selected_id = ""
	_open_confirm("buy", index, "")


func _request_sell(module_id: String) -> void:
	## La vente valide demande confirmation ; un refus reste montré direct.
	if state == null or module_id.is_empty():
		return
	var preview := _sell_preview(module_id)
	if not bool(preview.get("ok", false)):
		_sell_module(module_id)
		return
	_open_confirm("sell", -1, module_id)


func _shop_values(focus) -> Array:
	## `focus` : carte de boutique (Dictionary) ou module possédé (ShipModule).
	## Pour une carte, chaque statistique qui diffère du meilleur module du même
	## type déjà possédé reçoit un écart coloré (`[label, valeur, écart, couleur]`).
	var values: Array = []
	var art: ShipModule = null
	var compare: Dictionary = {}
	if focus is Dictionary:
		var item: Dictionary = focus
		if bool(item.get("premium", false)):
			values.append([_t("UI_SHOP_STAT_PRICE"), "$"])
		else:
			values.append([_t("UI_SHOP_STAT_PRICE"), str(int(item.get("price", 0)))])
		art = item.get("art") as ShipModule
		compare = _owned_comparison(int(item.get("type", -1)), art)
	elif focus is ShipModule:
		art = focus as ShipModule
	if art != null:
		_append_stats(values, art, compare)
	return values.slice(0, 6)


func _owned_best_module(type_id: int) -> ShipModule:
	## Meilleur module possédé (stock ou vaisseau) du même type : le niveau le
	## plus élevé sert de référence de comparaison dans la fiche boutique.
	if state == null or type_id < 0:
		return null
	var best: ShipModule = null
	for value in state.modules.values():
		var module := value as ShipModule
		if module == null or module.type_id != type_id:
			continue
		if best == null or module.level > best.level:
			best = module
	return best


func _owned_comparison(type_id: int, art: ShipModule) -> Dictionary:
	var owned := _owned_best_module(type_id)
	if owned == null or art == null:
		return {}
	var result := {}
	for stat_key in ["HP", "damage", "range", "capacity", "fuel"]:
		var delta := int(art.stat(stat_key, 0)) - int(owned.stat(stat_key, 0))
		if delta != 0:
			result[stat_key] = delta
	var delay_delta := float(art.stat("delay", 0.0)) - float(owned.stat("delay", 0.0))
	if absf(delay_delta) > 0.001:
		result["delay"] = delay_delta
	return result


func _delta_pair(label: String, value_text: String, stat_key: String,
		compare: Dictionary, reload: bool = false) -> Array:
	if not compare.has(stat_key):
		return [label, value_text]
	var delta := float(compare[stat_key])
	if reload:
		return [label, value_text, "(%+.2f s)" % (delta / 60.0), FX.delta_color(delta < 0.0)]
	return [label, value_text, "(%+d)" % int(delta), FX.delta_color(delta > 0.0)]


func _append_stats(values: Array, module: ShipModule, compare: Dictionary = {}) -> void:
	values.append(_delta_pair(_t("UI_SHOP_STAT_HP"), str(int(module.stat("HP", 0))),
		"HP", compare))
	if int(module.stat("damage", 0)) > 0:
		values.append(_delta_pair(_t("UI_SHOP_STAT_DAMAGE"),
			str(int(module.stat("damage", 0))), "damage", compare))
	if int(module.stat("range", 0)) > 0:
		values.append(_delta_pair(_t("UI_SHOP_STAT_RANGE"),
			str(int(module.stat("range", 0))), "range", compare))
	if float(module.stat("delay", 0)) > 0:
		values.append(_delta_pair(_t("UI_SHOP_STAT_RELOAD"),
			"%.2f s" % (float(module.stat("delay")) / 60.0), "delay", compare, true))
	if int(module.stat("capacity", 0)) > 0:
		values.append(_delta_pair(_t("UI_SHOP_STAT_CAPACITY"),
			str(int(module.stat("capacity", 0))), "capacity", compare))
	if int(module.stat("fuel", 0)) > 0:
		values.append(_delta_pair(_t("UI_SHOP_STAT_FUEL"),
			str(int(module.stat("fuel", 0))), "fuel", compare))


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
	## Seuls les modules du stock ("store") figurent dans l'inventaire de la
	## boutique : les modules installés dans le vaisseau restent au hangar.
	## Les achats récents arrivent en fin de liste grâce à leur identifiant
	## croissant (`get_store_modules()` trie déjà par numéro d'identifiant).
	if state == null:
		return []
	return state.get_store_modules()


func _inventory_visible_modules(modules = null) -> Array:
	var store: Array = modules if modules != null else _inventory_modules()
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
	if state == null or _focus_visible or _drag_active \
			or not _inventory_drag_id.is_empty():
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
	module_bought.emit(int(item["type"]), int(item["level"]))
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
		_sell_fx_timer = SELL_FX_DURATION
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
		# Un vrai mouvement souris reprend la main après un toucher : sans
		# cela, la souris resterait ignorée jusqu'au toucher suivant.
		_touch_active = false
		if _focus_visible:
			_focus_visible = false
			_redraw()
		var motion := event as InputEventMouseMotion
		_move_pointer(motion.position, (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP,
				MOUSE_BUTTON_WHEEL_DOWN]:
			if confirm_open():
				accept_event()
				return
			var step := -1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if INVENTORY_RECT.has_point(mouse.position):
				_scroll_inventory_by(step)
			elif SHOP_VIEW_RECT.has_point(mouse.position):
				_scroll_by(step)
			accept_event()
			return
		if mouse.button_index == MOUSE_BUTTON_RIGHT:
			if mouse.pressed:
				if confirm_open():
					_cancel_confirm()
				else:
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
		if _focus_visible:
			_focus_visible = false
			_redraw()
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
		if key.pressed and _handle_key(key):
			accept_event()
	elif event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if button.pressed and _handle_joypad_button(button.button_index):
			accept_event()
	elif event is InputEventJoypadMotion:
		if _handle_joypad_motion(event as InputEventJoypadMotion):
			accept_event()


func _handle_key(key: InputEventKey) -> bool:
	if key.alt_pressed or key.ctrl_pressed or key.meta_pressed:
		return false
	if key.echo and key.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN,
			KEY_TAB, KEY_PAGEUP, KEY_PAGEDOWN]:
		return false
	if confirm_open():
		if key.echo:
			return false
		match key.keycode:
			KEY_ESCAPE:
				Audio.play_sfx(2)
				_cancel_confirm()
				return true
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB:
				_confirm_move_focus()
				return true
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_confirm_activate(_confirm_focus)
				return true
		return false
	match key.keycode:
		KEY_ESCAPE:
			if _drag_active or _press_index >= 0 or not _inventory_drag_id.is_empty():
				_cancel_drag()
			else:
				Audio.play_sfx(2)
				back_requested.emit()
			return true
		KEY_TAB:
			_move_focus_tab(-1 if key.shift_pressed else 1)
			return true
		KEY_LEFT:
			_move_focus(Vector2.LEFT)
			return true
		KEY_RIGHT:
			_move_focus(Vector2.RIGHT)
			return true
		KEY_UP:
			_move_focus(Vector2.UP)
			return true
		KEY_DOWN:
			_move_focus(Vector2.DOWN)
			return true
		KEY_PAGEUP:
			_scroll_by(-1)
			_focus_after_page_scroll()
			return true
		KEY_PAGEDOWN:
			_scroll_by(1)
			_focus_after_page_scroll()
			return true
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_activate_focus()
			return true
	return false


func _handle_joypad_button(button_index: int) -> bool:
	if confirm_open():
		match button_index:
			JOY_BUTTON_A:
				_confirm_activate(_confirm_focus)
			JOY_BUTTON_B:
				Audio.play_sfx(2)
				_cancel_confirm()
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
				_confirm_move_focus()
			_:
				return false
		return true
	match button_index:
		JOY_BUTTON_DPAD_LEFT:
			_move_focus(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			_move_focus(Vector2.RIGHT)
		JOY_BUTTON_DPAD_UP:
			_move_focus(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN:
			_move_focus(Vector2.DOWN)
		JOY_BUTTON_A:
			_activate_focus()
		JOY_BUTTON_B:
			if _drag_active or _press_index >= 0 or not _inventory_drag_id.is_empty():
				_cancel_drag()
			else:
				Audio.play_sfx(2)
				back_requested.emit()
		_:
			return false
	return true


func _handle_joypad_motion(motion: InputEventJoypadMotion) -> bool:
	if motion.axis == JOY_AXIS_LEFT_X:
		_stick_axes.x = motion.axis_value
	elif motion.axis == JOY_AXIS_LEFT_Y:
		_stick_axes.y = motion.axis_value
	else:
		return false
	var direction := _consume_stick_direction()
	if confirm_open():
		if direction != Vector2i.ZERO:
			_confirm_move_focus()
		return true
	if direction != Vector2i.ZERO:
		_move_focus(Vector2(direction))
	return true


func _consume_stick_direction() -> Vector2i:
	## Un cran par passage de seuil : maintenir le stick ne répète pas.
	var strength := _stick_axes.length()
	if strength < NAV_STICK_RELEASE:
		_stick_direction = Vector2i.ZERO
		return Vector2i.ZERO
	if strength < NAV_STICK_DEADZONE:
		return Vector2i.ZERO
	var direction := Vector2i.ZERO
	if absf(_stick_axes.x) >= absf(_stick_axes.y):
		direction = Vector2i(1 if _stick_axes.x > 0.0 else -1, 0)
	else:
		direction = Vector2i(0, 1 if _stick_axes.y > 0.0 else -1)
	if direction == _stick_direction:
		return Vector2i.ZERO
	_stick_direction = direction
	return direction


func _focus_keys() -> Array:
	var keys: Array = ["close"]
	if _max_scroll_row() > 0:
		keys.append("prev")
		keys.append("next")
	if _inventory_max_scroll_row() > 0:
		keys.append("inv_prev")
		keys.append("inv_next")
	for index in range(items.size()):
		keys.append("item:%d" % index)
	if state != null:
		var visible := _inventory_visible_modules()
		if visible.is_empty():
			keys.append("inventory")
		else:
			for value in visible:
				var module := value as ShipModule
				if module != null:
					keys.append("inv:" + module.id)
	keys.append("trash")
	return keys


func _default_focus_key() -> String:
	var keys := _focus_keys()
	if not _focus_key.is_empty() and keys.has(_focus_key):
		return _focus_key
	if selected_index >= 0 and selected_index < items.size():
		return "item:%d" % selected_index
	for key in keys:
		if str(key).begins_with("item:"):
			return str(key)
	return str(keys[0]) if not keys.is_empty() else ""


func _focus_rect_for_key(key: String) -> Rect2:
	match key:
		"close":
			return CLOSE_RECT
		"prev":
			return PREVIOUS_RECT if _max_scroll_row() > 0 else Rect2()
		"next":
			return NEXT_RECT if _max_scroll_row() > 0 else Rect2()
		"inv_prev":
			return INVENTORY_PREV_RECT if _inventory_max_scroll_row() > 0 else Rect2()
		"inv_next":
			return INVENTORY_NEXT_RECT if _inventory_max_scroll_row() > 0 else Rect2()
		"inventory":
			return inventory_panel_rect if inventory_panel_rect.size.x > 0.0 else INVENTORY_RECT
		"trash":
			return TRASH_RECT
	if key.begins_with("item:"):
		var index := int(key.trim_prefix("item:"))
		if index >= 0 and index < items.size():
			return _item_rect(index)
	elif key.begins_with("inv:"):
		var module_id := key.trim_prefix("inv:")
		var visible := _inventory_visible_modules()
		for index in range(visible.size()):
			var module := visible[index] as ShipModule
			if module != null and module.id == module_id:
				return _inventory_slot_rect(index)
	return Rect2()


func _ensure_item_visible(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	var content_y := float(item.get("contentY", 0.0))
	var current := _scroll_offset()
	var target := current
	if content_y < current:
		target = content_y
	elif content_y + card_size.y > current + SHOP_VIEW_RECT.size.y:
		target = content_y + card_size.y - SHOP_VIEW_RECT.size.y
	else:
		return
	var best_row := clampi(_scroll_row, 0, _max_scroll_row())
	var best_distance := INF
	for row in range(_stops.size()):
		var distance := absf(float(_stops[row]) - target)
		if distance < best_distance:
			best_distance = distance
			best_row = row
	_scroll_row = clampi(best_row, 0, _max_scroll_row())


func _ensure_inventory_module_visible(module_id: String) -> void:
	var all := _inventory_modules()
	for index in range(all.size()):
		if (all[index] as ShipModule).id == module_id:
			var row := index / GEOMETRY.INVENTORY_COLUMNS
			var scroll := _inventory_scroll_row
			if row < scroll:
				scroll = row
			elif row >= scroll + GEOMETRY.INVENTORY_VISIBLE_ROWS:
				scroll = row - GEOMETRY.INVENTORY_VISIBLE_ROWS + 1
			_inventory_scroll_row = clampi(scroll, 0, _inventory_max_scroll_row())
			return


func _sync_focus_selection() -> void:
	if _focus_key.begins_with("item:"):
		var index := int(_focus_key.trim_prefix("item:"))
		if index < 0 or index >= items.size():
			return
		if selected_index != index or not _inventory_selected_id.is_empty():
			selected_index = index
			_inventory_selected_id = ""
			status = ""
		_ensure_item_visible(index)
	elif _focus_key.begins_with("inv:"):
		var module_id := _focus_key.trim_prefix("inv:")
		if state == null or state.get_module(module_id) == null:
			return
		if _inventory_selected_id != module_id or selected_index != -1:
			_inventory_selected_id = module_id
			selected_index = -1
			status = ""
		_ensure_inventory_module_visible(module_id)


func _set_focus(key: String) -> void:
	if key.is_empty():
		return
	if key == _focus_key:
		_sync_focus_selection()
		_redraw()
		return
	_focus_key = key
	_sync_focus_selection()
	Audio.play_sfx(3)
	_redraw()


func _move_focus_tab(step: int) -> void:
	_focus_visible = true
	var keys := _focus_keys()
	if keys.is_empty():
		return
	var index := keys.find(_focus_key)
	if index < 0:
		_set_focus(_default_focus_key())
		return
	index = (index + step + keys.size()) % keys.size()
	_set_focus(str(keys[index]))


func _move_inventory_focus(direction: Vector2) -> bool:
	## Déplacement en grille dans l'inventaire, avec défilement automatique
	## quand la rangée visée est hors de la fenêtre.
	var module_id := _focus_key.trim_prefix("inv:")
	var all := _inventory_modules()
	var index := -1
	for value in range(all.size()):
		if (all[value] as ShipModule).id == module_id:
			index = value
			break
	if index < 0:
		return false
	var columns := GEOMETRY.INVENTORY_COLUMNS
	var column := index % columns
	var row := index / columns
	var target := -1
	if direction == Vector2.LEFT and column > 0:
		target = index - 1
	elif direction == Vector2.RIGHT and column < columns - 1 and index + 1 < all.size():
		target = index + 1
	elif direction == Vector2.UP and row > 0:
		target = index - columns
	elif direction == Vector2.DOWN and index + columns < all.size():
		target = index + columns
	if target < 0:
		return false
	_set_focus("inv:" + (all[target] as ShipModule).id)
	return true


func _move_focus(direction: Vector2) -> void:
	_focus_visible = true
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if not keys.has(_focus_key):
		_set_focus(_default_focus_key())
		return
	if _focus_key.begins_with("inv:") and _move_inventory_focus(direction):
		return
	var current_rect := _focus_rect_for_key(_focus_key)
	if current_rect.size.x <= 0.0 or current_rect.size.y <= 0.0:
		_focus_key = _default_focus_key()
		current_rect = _focus_rect_for_key(_focus_key)
	if current_rect.size.x <= 0.0 or current_rect.size.y <= 0.0:
		return
	var origin := current_rect.get_center()
	var best_key := ""
	var best_score := INF
	for key in keys:
		var candidate := str(key)
		if candidate == _focus_key:
			continue
		var rect := _focus_rect_for_key(candidate)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var delta := rect.get_center() - origin
		var primary := delta.dot(direction)
		if primary <= 4.0:
			continue
		var secondary := absf(delta.x * direction.y - delta.y * direction.x)
		var score := primary + secondary * 1.8
		if score < best_score:
			best_score = score
			best_key = candidate
	if not best_key.is_empty():
		_set_focus(best_key)


func _focus_after_page_scroll() -> void:
	_focus_visible = true
	for index in range(items.size()):
		if _item_visible(items[index]):
			_set_focus("item:%d" % index)
			return
	_normalize_focus_after_scroll()


func _normalize_focus_after_scroll() -> void:
	var keys := _focus_keys()
	if keys.has(_focus_key):
		if _focus_key != "prev" and _focus_key != "next" 				and _focus_key != "inv_prev" and _focus_key != "inv_next":
			_sync_focus_selection()
		_redraw()
		return
	if _focus_key == "inv_prev" or _focus_key == "inv_next":
		var visible := _inventory_visible_modules()
		if not visible.is_empty():
			_set_focus("inv:" + (visible[0] as ShipModule).id)
			return
	_focus_key = _default_focus_key()
	_sync_focus_selection()
	_redraw()


func _activate_focus() -> void:
	_focus_visible = true
	var keys := _focus_keys()
	if not keys.has(_focus_key):
		_set_focus(_default_focus_key())
		return
	match _focus_key:
		"close":
			Audio.play_sfx(2)
			back_requested.emit()
		"prev":
			_scroll_by(-1)
			_normalize_focus_after_scroll()
		"next":
			_scroll_by(1)
			_normalize_focus_after_scroll()
		"inv_prev":
			_scroll_inventory_by(-1)
			_normalize_focus_after_scroll()
		"inv_next":
			_scroll_inventory_by(1)
			_normalize_focus_after_scroll()
		"trash":
			if _inventory_selected_id.is_empty():
				Audio.play_sfx(15)
			else:
				_request_sell(_inventory_selected_id)
			_redraw()
		"inventory":
			Audio.play_sfx(2)
		_:
			if _focus_key.begins_with("item:"):
				var index := int(_focus_key.trim_prefix("item:"))
				if index >= 0 and index < items.size():
					_request_purchase(index)
					_redraw()
			elif _focus_key.begins_with("inv:"):
				## Le module est déjà sélectionné par le focus ; on avance vers
				## VENDRE pour confirmer la revente sans glisser.
				_set_focus("trash")


func _touch_scroll(position: Vector2) -> void:
	## Sur la grille, un glissement vertical fait défiler la liste ; un
	## glissement plutôt horizontal continue de porter la carte (achat ou
	## dépôt), comme à la souris.
	if confirm_open():
		return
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
	if confirm_open():
		_confirm_press = _confirm_key_at(position)
		_confirm_hover = _confirm_press
		_redraw()
		return
	if is_inside_tree() and not has_focus() and is_visible_in_tree():
		grab_focus()
	_focus_visible = false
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
		_focus_key = "prev"
		_scroll_by(-1)
		return
	if _max_scroll_row() > 0 and NEXT_RECT.has_point(position):
		_focus_key = "next"
		_scroll_by(1)
		return
	if _scrollbar_press(position):
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_PREV_RECT.has_point(position):
		_focus_key = "inv_prev"
		_scroll_inventory_by(-1)
		return
	if _inventory_max_scroll_row() > 0 and INVENTORY_NEXT_RECT.has_point(position):
		_focus_key = "inv_next"
		_scroll_inventory_by(1)
		return
	var index := _item_at(position)
	if index >= 0:
		_press_index = index
		_press_buy_index = index if _buy_rect(index).has_point(position) else -1
		selected_index = index
		_focus_key = "item:%d" % index
		_inventory_selected_id = ""
		status = ""
		Audio.play_sfx(2)
		_redraw()
		return
	var module := _inventory_module_at(position)
	if module != null:
		_inventory_press_id = module.id
		_inventory_selected_id = module.id
		_focus_key = "inv:" + module.id
		selected_index = -1
		status = ""
		Audio.play_sfx(2)
	_redraw()


func _move_pointer(position: Vector2, pressed: bool) -> void:
	mouse_position = position
	if confirm_open():
		var hover := _confirm_key_at(position)
		if hover != _confirm_hover:
			_confirm_hover = hover
			if not hover.is_empty():
				Audio.play_sfx(3)
			_redraw()
		return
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
	if confirm_open():
		var key := _confirm_key_at(position)
		var pressed_key := _confirm_press
		_confirm_press = ""
		if not key.is_empty() and key == pressed_key:
			_confirm_activate(key)
		else:
			_redraw()
		return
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
			_request_sell(inventory_dragged)
		else:
			_set_status(_t("UI_SHOP_DROP_IN_SELL"), true, 2.0)
	elif dropped:
		_request_purchase(dragged)
	elif was_drag:
		_set_status(_t("UI_SHOP_DROP_IN_INVENTORY"), true, 2.0)
	elif press_buy >= 0 and press_buy == press_index \
			and _buy_rect(press_buy).has_point(position):
		_request_purchase(press_buy)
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
