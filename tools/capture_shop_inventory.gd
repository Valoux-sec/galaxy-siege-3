extends Node
## Capture mobile de contrôle : boutique avec 35 modules dans l'inventaire.
##
## La dernière page (23 modules visibles sur 35, dernière rangée partielle)
## montre les flèches de défilement et l'aide sous la grille. Lancer sans
## `--headless`, avec le binaire Godot du projet :
##   godot --path . res://tools/capture_shop_inventory.tscn

const SIZE := Vector2i(1600, 720)
const OUTPUT := "docs/renders/responsive/mobile/shop-inventory-35.png"
const MODULE_COUNT := 35
const VISIBLE_COUNT := 23
const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SHOP_GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")
const SHOP_SCENE := preload("res://scenes/shop.tscn")

## 33 modules ajoutés aux 2 modules du stock de départ : 35 modules dans
## l'inventaire de la boutique (les 3 modules installés sur le vaisseau
## restent au hangar), donc une dernière page de 6 rangées dont la dernière
## rangée a 3 cases remplies.
const ADDITIONS := [
	[15, 1], [30, 1], [20, 1], [40, 1], [35, 1], [55, 1], [56, 1], [57, 1],
	[10, 2], [15, 2], [30, 2], [5, 2], [25, 2],
	[10, 3], [15, 3], [30, 3], [5, 3], [25, 3],
	[10, 4], [15, 4], [30, 4], [5, 4], [25, 4],
	[40, 2], [20, 2], [35, 2], [10, 5],
	[36, 1], [1, 1], [2, 1],
	[36, 2], [1, 2], [2, 2],
]
## Articles débloqués en plus pour remplir les 6 colonnes de la boutique :
## 6 armes, 7 services et 7 premium (20 articles au total).
const UNLOCKED_ADDITIONS := [
	[10, 2], [15, 2], [30, 1], [35, 1],
	[20, 1], [40, 1], [55, 1], [56, 1], [57, 1],
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	Localizer._apply("default", false)
	STAGE_LAYOUT.force_fill_width = true
	var catalog := ModuleCatalog.new()
	if not catalog.loaded:
		push_error("[ShopInventoryCapture] catalogue indisponible : %s" % catalog.error)
		_finish(1)
		return
	var state := ShipState.create_default(catalog)
	state.crystals = 90
	for entry in ADDITIONS:
		if state.add_module(int(entry[0]), int(entry[1]), "store") == null:
			push_error("[ShopInventoryCapture] module impossible : %s" % str(entry))
			_finish(1)
			return
	var inventory_count := state.get_store_modules().size()
	if inventory_count != MODULE_COUNT:
		push_error("[ShopInventoryCapture] %d modules dans l'inventaire au lieu de %d" % [
			inventory_count, MODULE_COUNT])
		_finish(1)
		return
	for pair in UNLOCKED_ADDITIONS:
		if not state.unlocked_modules.has(pair):
			state.unlocked_modules.append(pair.duplicate())

	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().root.add_child(viewport)
	var screen := SHOP_SCENE.instantiate() as Control
	if screen == null:
		push_error("[ShopInventoryCapture] scène boutique indisponible")
		_finish(1)
		return
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	screen.call("setup", {"renderMode": true, "state": state})
	for _index in range(6):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

	var overlay = screen.get("overlay")
	if overlay == null:
		push_error("[ShopInventoryCapture] overlay boutique indisponible")
		_finish(1)
		return
	var total := int(overlay.call("_inventory_modules").size())
	var visible_count := int(overlay._inventory_visible_modules().size())
	var scroll_row := int(overlay.get("_inventory_scroll_row"))
	var max_scroll := int(overlay.call("_inventory_max_scroll_row"))
	var last_slot: Rect2 = overlay.call("_inventory_slot_rect",
		maxi(0, visible_count - 1))
	var last_slot_bottom := last_slot.end.y
	var prev_rect: Rect2 = overlay.get("INVENTORY_PREV_RECT")
	var next_rect: Rect2 = overlay.get("INVENTORY_NEXT_RECT")
	var arrows_clear: bool = prev_rect.position.y >= last_slot_bottom \
		and next_rect.position.y >= last_slot_bottom
	var inventory_rect: Rect2 = overlay.get("INVENTORY_RECT")
	var trash_rect: Rect2 = overlay.get("TRASH_RECT")
	var view_rect: Rect2 = overlay.get("SHOP_VIEW_RECT")
	var close_rect: Rect2 = overlay.get("CLOSE_RECT")
	var base_view_rect: Rect2 = overlay.get("_base_shop_view_rect")
	var base_view: Control = screen.get("_base_view")
	var hidden_names: PackedStringArray = base_view.get("hidden_names") \
		if base_view != null else PackedStringArray()
	var stage_width := float((overlay.get("stage_size") as Vector2).x)
	var shop_offset_x := float(overlay.get("shop_offset").x)
	var bottom := float((overlay.get("bottom_offset") as Vector2).x)
	var wide_inventory := SHOP_GEOMETRY.wide_inventory_rect(stage_width)
	var panel_ok: bool = inventory_rect.is_equal_approx(wide_inventory) \
		and inventory_rect.position.x >= SHOP_GEOMETRY.SAFE_MARGIN - 0.01 \
		and inventory_rect.position.y >= SHOP_GEOMETRY.SAFE_MARGIN - 0.01 \
		and inventory_rect.end.x <= stage_width - SHOP_GEOMETRY.SAFE_MARGIN + 0.01 \
		and inventory_rect.end.y <= 480.0 - SHOP_GEOMETRY.SAFE_MARGIN + 0.01 \
		and inventory_rect.end.x > SHOP_GEOMETRY.inventory_rect().end.x \
		and hidden_names.has("defaultAcceptor")
	var info_left := SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + bottom
	var sell_right := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
		+ SHOP_GEOMETRY.SELL_FRAME_WIDTH + bottom
	var view_ok: bool = is_equal_approx(view_rect.position.x,
			base_view_rect.position.x + shop_offset_x) \
		and is_equal_approx(view_rect.position.x, info_left) \
		and is_equal_approx(view_rect.end.x, sell_right) \
		and is_equal_approx(view_rect.position.x - inventory_rect.end.x,
			close_rect.position.x - view_rect.end.x)
	var sell_ok: bool = is_equal_approx(trash_rect.position.x,
			SHOP_GEOMETRY.trash_rect().position.x + bottom) \
		and info_left > inventory_rect.end.x \
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0 \
			<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
		and is_equal_approx(info_left - inventory_rect.end.x, close_rect.position.x - sell_right)
	var card_size: Vector2 = overlay.get("card_size")
	var column_step := float(overlay.get("column_step"))
	var grid_left := float(overlay.get("grid_left"))
	var columns := int(overlay.get("columns"))
	var track_rect: Rect2 = overlay.get("SCROLL_TRACK_RECT")
	var cards_right := grid_left + float(columns - 1) * column_step \
		+ card_size.x
	var first_item: Rect2 = overlay.call("_item_rect", 0)
	var sixth_item: Rect2 = overlay.call("_item_rect", 5)
	var shop_items: Array = overlay.get("items")
	var groups_ok := shop_items.size() == 20
	for group in ["WEAPONS", "SERVICES", "PREMIUM"]:
		var first_rect := Rect2()
		var sixth_rect := Rect2()
		var found_first := false
		var found_sixth := false
		for index in range(shop_items.size()):
			var item: Dictionary = shop_items[index]
			if str(item.get("group", "")) != group:
				continue
			var column := int(item.get("column", -1))
			if column == 0 and not found_first:
				first_rect = overlay.call("_item_rect", index)
				found_first = true
			elif column == 5 and not found_sixth:
				sixth_rect = overlay.call("_item_rect", index)
				found_sixth = true
		groups_ok = groups_ok and found_first and found_sixth \
			and is_equal_approx(sixth_rect.position.y, first_rect.position.y) \
			and is_equal_approx(sixth_rect.position.x,
				grid_left + 5.0 * column_step) \
			and sixth_rect.end.x <= view_rect.end.x \
				- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01
	var grid_ok: bool = columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS \
		and is_equal_approx(card_size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH) \
		and is_equal_approx(card_size.y, SHOP_GEOMETRY.card_size().y) \
		and is_equal_approx(grid_left, view_rect.position.x) \
		and is_equal_approx(cards_right,
			view_rect.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP) \
		and is_equal_approx(track_rect.position.x,
			view_rect.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_OFFSET) \
		and is_equal_approx(view_rect.size.x, sell_right - info_left) \
		and is_equal_approx(column_step, (view_rect.size.x
			- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP - card_size.x)
			/ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1)) \
		and is_equal_approx(sixth_item.position.y, first_item.position.y) \
		and is_equal_approx(sixth_item.position.x,
			grid_left + 5.0 * column_step) \
		and sixth_item.end.x <= view_rect.end.x \
			- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01
	var layout_ok: bool = panel_ok and view_ok and sell_ok and grid_ok and groups_ok
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		push_error("[ShopInventoryCapture] image vide")
		_finish(1)
		return
	# L'icône blanche du nœud `trash` (animation 128) doit rester invisible :
	# on balaie le bord gauche du cadre VENDRE, avant le texte SELL, avec la
	# transformation réelle de l'overlay (zone sûre Android comprise).
	var stage_control: Control = screen.get("_stage")
	var stage_scale_px := stage_control.scale if stage_control != null else Vector2.ONE
	var stage_pos_px := stage_control.position if stage_control != null else Vector2.ZERO
	var overlay_pos: Vector2 = overlay.position
	var overlay_scale: Vector2 = overlay.scale
	var frame_left_logical := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT + bottom
	var scan_left := int(stage_pos_px.x + (overlay_pos.x + frame_left_logical * overlay_scale.x) * stage_scale_px.x)
	var scan_right := int(stage_pos_px.x + (overlay_pos.x + (frame_left_logical + 40.0) * overlay_scale.x) * stage_scale_px.x)
	var scan_top := int(stage_pos_px.y + (overlay_pos.y + 400.0 * overlay_scale.y) * stage_scale_px.y)
	var scan_bottom := int(stage_pos_px.y + (overlay_pos.y + 460.0 * overlay_scale.y) * stage_scale_px.y)
	var icon_clear := true
	for y in range(maxi(0, scan_top), mini(image.get_height(), scan_bottom)):
		for x in range(maxi(0, scan_left), mini(image.get_width(), scan_right)):
			var color := image.get_pixel(x, y)
			if minf(color.r, minf(color.g, color.b)) > 0.7:
				icon_clear = false
				break
		if not icon_clear:
			break
	var output := ProjectSettings.globalize_path("res://" + OUTPUT)
	var mkdir_error := DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	if mkdir_error != OK:
		push_error("[ShopInventoryCapture] dossier impossible : %s" % output)
		_finish(1)
		return
	var save_error := image.save_png(output)
	if save_error != OK or total != MODULE_COUNT or visible_count != VISIBLE_COUNT \
			or scroll_row != max_scroll or not arrows_clear or not layout_ok \
			or not icon_clear:
		push_error("[ShopInventoryCapture] échec : total=%d visibles=%d page=%d/%d flèches=%s mise_en_page=%s icône=%s erreur=%s" % [
			total, visible_count, scroll_row, max_scroll, str(arrows_clear),
			str(layout_ok), str(icon_clear), error_string(save_error)])
		_finish(1)
		return
	print("CAPTURE_OK %s size=%s modules=%d visible=%d last_page=%d/%d columns=%d groupes=%s arrows_clear=%s layout=%s icone=%s" % [
		OUTPUT, str(image.get_size()), total, visible_count, scroll_row, max_scroll,
		columns, str(groups_ok), str(arrows_clear), str(layout_ok), str(icon_clear)])
	_finish(0)


func _finish(code: int) -> void:
	STAGE_LAYOUT.force_fill_width = false
	get_tree().quit(code)
