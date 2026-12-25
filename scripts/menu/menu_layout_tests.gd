extends "res://scripts/menu/menu_draw_helpers_tests.gd"


func _test_wide_screens() -> void:
	## Mobile 20:9 : tous les écrans hors partie étendent leur largeur logique
	## sans étirement, et leurs commandes restent dans le cadre.
	_start("écrans 20:9")
	STAGE_LAYOUT.force_fill_width = true
	var state := ShipState.create_default()
	var expected := Vector2(2400.0 / 2.25, 480.0)
	var extra := expected.x - App.STAGE_SIZE.x
	var gutter := extra * 0.5
	for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
			"trophies", "records", "details"]:
		var screen := _instantiate(route, state)
		if screen == null:
			_check("écran 20:9 construit : %s" % route, false)
			continue
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(2400, 1080)
		screen.call("_layout_stage")
		var stage: Control = screen.get("_stage")
		var logical: Vector2 = screen.get("_stage_logical_size")
		var overlay: Control = screen.get("overlay")
		_check("%s 20:9 : stage étendu sans étirement" % route,
			stage != null and is_equal_approx(logical.x, expected.x)
			and is_equal_approx(logical.y, 480.0)
			and stage.scale.is_equal_approx(Vector2.ONE * 2.25)
			and is_equal_approx(stage.size.x, expected.x),
			"%s / %s / %s" % [logical,
				stage.scale if stage != null else Vector2.ZERO,
				stage.size if stage != null else Vector2.ZERO])
		_check("%s 20:9 : overlay à la largeur logique" % route,
			overlay != null and is_equal_approx(overlay.size.x, expected.x)
			and overlay.scale.is_equal_approx(Vector2.ONE),
			"%s / %s" % [overlay.size if overlay != null else Vector2.ZERO,
				overlay.scale if overlay != null else Vector2.ZERO])
		var base_view: Control = screen.get("_base_view")
		if base_view != null:
			var base_stage: Vector2 = base_view.get("stage_size")
			_check("%s 20:9 : décor étendu" % route,
				base_stage.is_equal_approx(logical), str(base_stage))
		match route:
			"main_menu":
				var cont: Rect2 = overlay.call("_rect_for", "continue")
				var records: Rect2 = overlay.call("_rect_for", "records")
				_check("menu 20:9 : commandes regroupées sous le titre",
					cont.end.x < logical.x * 0.45 and cont.position.x >= 48.0
					and is_equal_approx(records.end.x, cont.end.x) and records.position.y > cont.end.y
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", records.get_center())) == "records",
					"%s / %s" % [cont, records])
			"winroom":
				var close: Rect2 = WinRoomOverlay.CLOSE_RECT
				_check("victoire 20:9 : croix au bord droit, textes sur le décor",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
						and is_equal_approx(float(overlay.get("text_x")), extra * 0.5),
					"%s / %s" % [close, overlay.get("text_x")])
			"settings":
				var cont: Rect2 = SettingsOverlay.CONT_RECT
				var lang: Rect2 = SettingsOverlay.LANG_RECT
				var base_lang: Rect2 = overlay.get("_base_lang_rect")
				_check("réglages 20:9 : Continuer à droite, rangée décalée",
					cont.end.x <= logical.x - 4.0 and cont.position.x > 820.0
					and is_equal_approx(lang.position.x, base_lang.position.x + gutter)
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", lang.get_center())) == "lang",
					"%s / %s" % [cont, lang])
			"shop":
				var close: Rect2 = ShopOverlay.CLOSE_RECT
				var view: Rect2 = ShopOverlay.SHOP_VIEW_RECT
				var trash: Rect2 = ShopOverlay.TRASH_RECT
				var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
				var base_view_rect: Rect2 = overlay.get("_base_shop_view_rect")
				var base_trash: Rect2 = overlay.get("_base_trash_rect")
				var item_rect: Rect2 = overlay.call("_item_rect", 0)
				var slot_rect: Rect2 = overlay.call("_inventory_slot_rect", 0)
				var shifts: Dictionary = base_view.get("node_shifts") if base_view != null else {}
				var hidden_names: PackedStringArray = base_view.get("hidden_names") \
					if base_view != null else PackedStringArray()
				var bottom := SHOP_GEOMETRY.bottom_offset(logical.x)
				var wide_inventory := SHOP_GEOMETRY.wide_inventory_rect(logical.x)
				var shop_offset_x := float(overlay.get("shop_offset").x)
				var panel_left := SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + bottom
				var sell_right := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
					+ SHOP_GEOMETRY.SELL_FRAME_WIDTH + bottom
				var card_size: Vector2 = overlay.get("card_size")
				var column_step := float(overlay.get("column_step"))
				var grid_left := float(overlay.get("grid_left"))
				var columns := int(overlay.get("columns"))
				var track: Rect2 = ShopOverlay.SCROLL_TRACK_RECT
				var cards_right := grid_left \
					+ float(columns - 1) * column_step + card_size.x
				var first_premium: Rect2 = overlay.call("_item_rect", 4)
				var sixth_premium: Rect2 = overlay.call("_item_rect", 9)
				var seventh_premium: Rect2 = overlay.call("_item_rect", 10)
				_check("boutique 20:9 : panneau cadré, grille et rangée centrées",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and inventory.is_equal_approx(wide_inventory)
					and is_equal_approx(inventory.position.x, SHOP_GEOMETRY.SAFE_MARGIN)
					and is_equal_approx(inventory.position.y, SHOP_GEOMETRY.SAFE_MARGIN)
					and inventory.end.x > SHOP_GEOMETRY.inventory_rect().end.x
					and inventory.end.y <= logical.y - SHOP_GEOMETRY.SAFE_MARGIN + 0.01
					and hidden_names.has("defaultAcceptor")
					and is_equal_approx(view.position.x, base_view_rect.position.x + shop_offset_x)
					and is_equal_approx(view.position.x, panel_left)
					and is_equal_approx(view.end.x, sell_right)
					and is_equal_approx(view.size.x, sell_right - panel_left)
					and is_equal_approx(view.position.x - inventory.end.x,
						close.position.x - view.end.x)
					and is_equal_approx(trash.position.x, base_trash.position.x + bottom)
					and is_equal_approx(float(shifts.get("trash", 0.0)),
						SHOP_GEOMETRY.SELL_SHIFT + bottom)
					and not shifts.has("defaultAcceptor")
					and is_equal_approx(float(shifts.get("anim:4", 0.0)), extra)
					and is_equal_approx(float(shifts.get("anim:131", 0.0)), extra)
					and is_equal_approx(float(shifts.get("anim:203", 0.0)), extra)
					and is_equal_approx(card_size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
					and is_equal_approx(card_size.y, SHOP_GEOMETRY.card_size().y)
					and is_equal_approx(grid_left, view.position.x)
					and columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
					and is_equal_approx(column_step, (view.size.x
						- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP - card_size.x)
						/ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1))
					and is_equal_approx(cards_right,
						view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP)
					and is_equal_approx(sixth_premium.position.y,
						first_premium.position.y)
					and is_equal_approx(sixth_premium.position.x,
						grid_left + 5.0 * column_step)
					and sixth_premium.end.x <= view.end.x
						- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01
					and seventh_premium.position.y > first_premium.position.y
					and is_equal_approx(track.position.x,
						view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_OFFSET)
					and is_equal_approx(item_rect.position.x, view.position.x)
					and is_equal_approx(item_rect.size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
					and int(overlay.call("_item_at", item_rect.get_center())) == 0
					and is_equal_approx(slot_rect.position.x, 26.0)
					and is_equal_approx(slot_rect.size.x, 54.0)
					and is_equal_approx(float(overlay.get("bottom_offset").x), bottom)
					and SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
						<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
					and is_equal_approx(panel_left - inventory.end.x, close.position.x - sell_right),
					"%s / %s / %s / %s / %s / %d col. / 6e %s / bas %.2f" % [close, view,
						trash, inventory, item_rect, columns, sixth_premium, bottom])
			"map":
				var cancel: Rect2 = MapOverlay.cancel_rect()
				var info: Rect2 = MapOverlay.info_rect()
				var nodes: Array = (overlay.get("model") as Dictionary).get("nodes", [])
				var node_hit := false
				if not nodes.is_empty():
					var node: Dictionary = nodes[0]
					var node_center := (Vector2(float(node["x"]), float(node["y"]))
						+ (overlay.get("view_offset") as Vector2)
						+ (overlay.get("center_offset") as Vector2))
					var hit: Dictionary = overlay.call("_node_at_point", node_center)
					node_hit = not hit.is_empty() \
						and int(hit.get("level", -1)) == int(node.get("level", -2))
				_check("carte 20:9 : Annuler à droite, Info centré",
					cancel.end.x <= logical.x - 4.0 and cancel.position.x > 820.0
					and is_equal_approx(info.get_center().x, logical.x * 0.5)
					and is_equal_approx((overlay.get("center_offset") as Vector2).x, gutter)
					and node_hit,
					"%s / %s" % [cancel, info])
			"craft":
				var back: Rect2 = CraftOverlay.back_rect()
				var preview: Vector2 = CraftOverlay.preview_position()
				var add: Rect2 = (CraftOverlay.add_rects() as Dictionary)["R"]
				var base_preview: Vector2 = overlay.get("_base_preview_position")
				var base_add: Rect2 = (overlay.get("_base_add_rects") as Dictionary)["R"]
				_check("atelier 20:9 : retour à droite, aperçu décalé",
					back.end.x <= logical.x - 4.0 and back.position.x > 820.0
					and is_equal_approx(preview.x, base_preview.x + gutter)
					and is_equal_approx(add.position.x, base_add.position.x + extra)
					and str(overlay.call("_hit_key", add.get_center())) == "add:R"
					and str(overlay.call("_hit_key", back.get_center())) == "back",
					"%s / %s / %s" % [back, preview, add])
			"trophies":
				var close: Rect2 = TrophyOverlay.CLOSE_RECT
				var right: Rect2 = TrophyOverlay.RIGHT_RECT
				var left: Rect2 = TrophyOverlay.LEFT_RECT
				var trophy_geometry := preload("res://scripts/menu/trophy_geometry.gd")
				var row_ok := true
				for entry in trophy_geometry.TROPHIES:
					var center: Vector2 = overlay.call("card_center", entry)
					if center.x - trophy_geometry.FRAME_HALF.x < 0.0 \
							or center.x + trophy_geometry.FRAME_HALF.x > logical.x:
						row_ok = false
				overlay.call("set_scroll", 218.0)
				row_ok = row_ok and is_equal_approx(float(overlay.get("scroll_x")), 0.0)
				var hidden: PackedStringArray = base_view.get("hidden_names") if base_view != null \
					else PackedStringArray()
				_check("trophées 20:9 : cinq cartes centrées, flèches masquées, croix ancrée",
					row_ok and hidden.has("scrollLeft") and hidden.has("scrollRight")
					and close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and right.end.x <= logical.x - 4.0 and right.position.x > 820.0
					and is_equal_approx(left.position.x, (overlay.get("_base_left_rect") as Rect2).position.x)
					and str(overlay.call("_key_at", close.get_center())) == "close"
					and str(overlay.call("_key_at", right.get_center())).is_empty()
					and str(overlay.call("_key_at", left.get_center())).is_empty(),
					"%s / %s / %s / %s" % [close, left, right, hidden])
			"records":
				var back: Rect2 = RecordsOverlay.BACK_RECT
				var close: Rect2 = RecordsOverlay.CLOSE_RECT
				var shifts: Dictionary = base_view.get("node_shifts") if base_view != null else {}
				var hidden_anims: PackedInt32Array = base_view.get("hidden_animations") \
					if base_view != null else PackedInt32Array()
				var records_geometry := preload("res://scripts/menu/records_geometry.gd")
				var recorder := DrawRecorder.new()
				var records_skin := preload("res://scripts/menu/records_skin.gd")
				records_skin.draw(recorder, state, "", logical)
				_check("records 20:9 : retour à gauche, croix décalée, boutons inertes masqués",
					back.position.x < 100.0 and back.end.x < 820.0
					and str(overlay.call("_key_at", back.get_center())) == "back"
					and is_equal_approx(float(shifts.get("close", 0.0)), extra)
					and is_equal_approx(close.position.x,
						records_geometry.close_rect().position.x + extra)
					and str(overlay.call("_key_at", close.get_center())) == "close"
					and hidden_anims.has(records_geometry.GPLAY_ANIMATION)
					and recorder.draws.is_empty(),
					"%s / %s / %s / %s" % [back, close, shifts, hidden_anims])
			"details":
				var icon: Rect2 = overlay.get("icon_rect")
				var back: Rect2 = overlay.get("back_rect")
				_check("détails 20:9 : icône à droite, libellé à gauche",
					icon.end.x <= logical.x - 4.0 and icon.position.x > 820.0
					and back.position.x < 100.0
					and str(overlay.call("_key_at", icon.get_center())) == "back"
					and str(overlay.call("_key_at", back.get_center())) == "back",
					"%s / %s" % [icon, back])
		_release(screen)
	_reset_wide_static_layouts()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_ultrawide_screens() -> void:
	## Mobile 21:9 (2520 x 1080) : même cadrage étendu sans étirement que 20:9,
	## largeur logique 1120, commandes ancrées aux bords réels du stage.
	_start("écrans 21:9")
	STAGE_LAYOUT.force_fill_width = true
	var state := ShipState.create_default()
	var expected := Vector2(2520.0 / 2.25, 480.0)
	var extra := expected.x - App.STAGE_SIZE.x
	var gutter := extra * 0.5
	for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
			"trophies", "records", "details"]:
		var screen := _instantiate(route, state)
		if screen == null:
			_check("écran 21:9 construit : %s" % route, false)
			continue
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(2520, 1080)
		screen.call("_layout_stage")
		var stage: Control = screen.get("_stage")
		var logical: Vector2 = screen.get("_stage_logical_size")
		var overlay: Control = screen.get("overlay")
		_check("%s 21:9 : stage étendu sans étirement" % route,
			stage != null and is_equal_approx(logical.x, expected.x)
			and is_equal_approx(logical.y, 480.0)
			and stage.scale.is_equal_approx(Vector2.ONE * 2.25)
			and is_equal_approx(stage.size.x, expected.x),
			"%s / %s / %s" % [logical,
				stage.scale if stage != null else Vector2.ZERO,
				stage.size if stage != null else Vector2.ZERO])
		_check("%s 21:9 : overlay à la largeur logique" % route,
			overlay != null and is_equal_approx(overlay.size.x, expected.x)
			and overlay.size.y <= 480.0 + 0.01
			and is_equal_approx(overlay.scale.x, overlay.scale.y),
			"%s / %s" % [overlay.size if overlay != null else Vector2.ZERO,
				overlay.scale if overlay != null else Vector2.ZERO])
		var base_view: Control = screen.get("_base_view")
		if base_view != null:
			var base_stage: Vector2 = base_view.get("stage_size")
			_check("%s 21:9 : décor étendu" % route,
				base_stage.is_equal_approx(logical), str(base_stage))
		if overlay == null:
			_release(screen)
			continue
		match route:
			"main_menu":
				var cont: Rect2 = overlay.call("_rect_for", "continue")
				var records: Rect2 = overlay.call("_rect_for", "records")
				_check("menu 21:9 : commandes regroupées sous le titre",
					cont.end.x < logical.x * 0.45 and cont.position.x >= 48.0
					and is_equal_approx(records.end.x, cont.end.x) and records.position.y > cont.end.y
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", records.get_center())) == "records",
					"%s / %s" % [cont, records])
			"settings":
				var cont: Rect2 = SettingsOverlay.CONT_RECT
				var export_rect: Rect2 = SettingsOverlay.EXPORT_RECT
				var import_rect: Rect2 = SettingsOverlay.IMPORT_RECT
				var base_export: Rect2 = overlay.get("_base_export_rect")
				var base_import: Rect2 = overlay.get("_base_import_rect")
				_check("réglages 21:9 : Continuer et échange de sauvegarde accessibles",
					cont.end.x <= logical.x - 4.0 and cont.position.x > 820.0
					and is_equal_approx(export_rect.position.x, base_export.position.x + gutter)
					and is_equal_approx(import_rect.position.x, base_import.position.x + gutter)
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", export_rect.get_center())) == "export"
					and str(overlay.call("_key_at", import_rect.get_center())) == "import",
					"%s / %s / %s" % [cont, export_rect, import_rect])
			"winroom":
				var close: Rect2 = WinRoomOverlay.CLOSE_RECT
				_check("victoire 21:9 : croix au bord droit, textes sur le décor",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
						and is_equal_approx(float(overlay.get("text_x")), extra * 0.5),
					"%s / %s" % [close, overlay.get("text_x")])
			"shop":
				var close: Rect2 = ShopOverlay.CLOSE_RECT
				_check("boutique 21:9 : fermer ancré au bord droit",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0,
					str(close))
			"trophies":
				var close: Rect2 = TrophyOverlay.CLOSE_RECT
				_check("trophées 21:9 : croix ancrée au bord droit",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and str(overlay.call("_key_at", close.get_center())) == "close",
					str(close))
			"records":
				var close: Rect2 = RecordsOverlay.CLOSE_RECT
				_check("records 21:9 : croix décalée et cliquable",
					is_equal_approx(close.position.x,
						preload("res://scripts/menu/records_geometry.gd").close_rect().position.x + extra)
					and str(overlay.call("_key_at", close.get_center())) == "close",
					str(close))
			"details":
				var icon: Rect2 = overlay.get("icon_rect")
				_check("détails 21:9 : icône au bord droit",
					icon.end.x <= logical.x - 4.0 and icon.position.x > 820.0
					and str(overlay.call("_key_at", icon.get_center())) == "back",
					str(icon))
		_release(screen)
	_reset_wide_static_layouts()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_android_safe_area_screens() -> void:
	## Repli Android : la scène de base (boutons, icônes, panneaux) doit suivre
	## exactement la transformation de l'overlay dans la zone sûre, sinon les
	## visuels restent sous l'encoche et ne correspondent plus aux clics.
	## Deux cadrages : 20:9 étendu (overlay à l'échelle 1) et 16:9 avec encoche
	## (overlay réduit et recentré dans la hauteur sûre).
	_start("écrans zone sûre Android")
	var state := ShipState.create_default()
	var configs := [
		{"label": "20:9", "viewport": Vector2(1600, 720),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(1600, 720),
				Vector2(1600, 720), Rect2i(60, 0, 1480, 720), true)},
		{"label": "16:9", "viewport": Vector2(1920, 1080),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(1920, 1080),
				Vector2(1920, 1080), Rect2i(80, 0, 1840, 1080), true)},
		{"label": "21:9", "viewport": Vector2(2520, 1080),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(2520, 1080),
				Vector2(2520, 1080), Rect2i(120, 0, 2280, 1080), true)},
	]
	for config_value in configs:
		var config: Dictionary = config_value
		var format_label := str(config["label"])
		var viewport: Vector2 = config["viewport"]
		var safe: Rect2 = config["safe"]
		for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
				"trophies", "records", "details"]:
			var screen := _instantiate(route, state)
			if screen == null:
				_check("écran zone sûre construit : %s" % route, false)
				continue
			screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
			screen.size = viewport
			screen.set("_forced_safe_local", safe)
			screen.call("_layout_stage")
			var stage: Control = screen.get("_stage")
			var logical: Vector2 = screen.get("_stage_logical_size")
			var overlay: Control = screen.get("overlay")
			var overlay_frame := Rect2(overlay.position,
				overlay.size * overlay.scale)
			var screen_frame := Rect2(
				stage.position + overlay.position * stage.scale,
				overlay.size * overlay.scale * stage.scale)
			var safe_ok: bool = safe.grow(0.5).encloses(screen_frame) \
				and overlay_frame.end.x <= logical.x + 0.01
			var safe_detail := ""
			if route == "shop":
				var base_early: Control = screen.get("_base_view")
				var hidden_early: PackedStringArray = base_early.get("hidden_names") \
					if base_early != null else PackedStringArray()
				var overlay_logical: Vector2 = screen.get("_overlay_logical_size")
				var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
				var wide := SHOP_GEOMETRY.is_wide_layout(overlay_logical.x)
				# Sur mobile, le HUD cadré remplace le panneau du décor dans les
				# deux formats : large en 20:9, compact en 16:9 ou grande encoche.
				var framed_margin := SHOP_GEOMETRY.SAFE_MARGIN \
					if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT.position.x
				var expected_inventory := SHOP_GEOMETRY.wide_inventory_rect(overlay_logical.x) \
					if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT
				safe_ok = safe_ok \
					and inventory.is_equal_approx(expected_inventory) \
					and inventory.position.x >= framed_margin - 0.01 \
					and inventory.position.y >= framed_margin - 0.01 \
					and inventory.end.x <= overlay_logical.x - framed_margin + 0.01 \
					and inventory.end.y <= overlay_logical.y - framed_margin + 0.01 \
					and hidden_early.has("defaultAcceptor")
				safe_detail = " / inventaire %s / large=%s" % [inventory, str(wide)]
			_check("%s %s zone sûre : overlay replié dans la zone sûre" % [route, format_label],
				safe_ok,
				"%s / %s / %s%s" % [safe, screen_frame, overlay_frame, safe_detail])
			if format_label == "16:9":
				var folded_frame := Rect2(
					stage.position + overlay.position * stage.scale,
					overlay.size * overlay.scale * stage.scale)
				var centered := safe.grow(0.5).encloses(folded_frame) \
					and absf((folded_frame.position.x - safe.position.x)
						- (safe.end.x - folded_frame.end.x)) <= 1.0 \
					and absf((folded_frame.position.y - safe.position.y)
						- (safe.end.y - folded_frame.end.y)) <= 1.0
				_check("16:9 encoche : overlay réduit et centré",
					overlay.scale.x < 0.999
						and is_equal_approx(overlay.scale.x, overlay.scale.y)
						and centered,
					"%s / %s / %s" % [overlay.scale, folded_frame, safe])
			var base_view: Control = screen.get("_base_view")
			if base_view != null:
				var base_frame := Rect2(base_view.position,
					(base_view.get("stage_size") as Vector2) * base_view.scale)
				_check("%s %s zone sûre : base et overlay même transformation" % [route, format_label],
					base_frame.is_equal_approx(overlay_frame)
						and base_view.position.is_equal_approx(overlay.position)
						and base_view.scale.is_equal_approx(overlay.scale),
					"%s / %s / %s / %s" % [base_frame, overlay_frame,
						base_view.position, base_view.scale])
				var backdrop: Control = screen.get("_background_view")
				_check("%s %s zone sûre : fond plein stage derrière la base" % [route, format_label],
					backdrop != null and backdrop.position.is_zero_approx()
						and backdrop.scale.is_equal_approx(Vector2.ONE)
						and (backdrop.get("stage_size") as Vector2).is_equal_approx(logical)
						and backdrop.get_index() < base_view.get_index(),
					"%s / %s / %s" % [backdrop.position if backdrop != null else Vector2.INF,
						backdrop.scale if backdrop != null else Vector2.INF,
						backdrop.get("stage_size") if backdrop != null else Vector2.ZERO])
				_check("%s %s zone sûre : fond seul et décalages de remplissage copiés" % [route, format_label],
					backdrop != null and bool(backdrop.get("background_only"))
						and backdrop.get("fill_shifts") == base_view.get("fill_shifts"),
					"%s / %s" % [backdrop.get("background_only") if backdrop != null else false,
						backdrop.get("fill_shifts") if backdrop != null else {}])
				if route == "map" and backdrop != null:
					screen.call("_on_grid_shift_changed", Vector2(0.25, 0.5))
					var base_shifts: Dictionary = base_view.get("fill_shifts")
					var backdrop_shifts: Dictionary = backdrop.get("fill_shifts")
					_check("carte %s zone sûre : grille du fond décalée comme la base" % format_label,
						base_shifts.has(MAP_GEOMETRY.GRID_NODE)
							and backdrop_shifts.has(MAP_GEOMETRY.GRID_NODE)
							and (base_shifts[MAP_GEOMETRY.GRID_NODE] as Vector2).is_equal_approx(
								backdrop_shifts[MAP_GEOMETRY.GRID_NODE]),
						"%s / %s" % [base_shifts, backdrop_shifts])
				if route == "main_menu":
					var cont: Rect2 = overlay.call("_rect_for", "continue")
					var origin := MAIN_MENU_GEOMETRY.continue_rect().get_center()
					origin.x += maxf(0, (overlay.get("stage_size") as Vector2).x - App.STAGE_SIZE.x) * 0.14
					var icon_stage := overlay.position + origin * overlay.scale
					var icon_screen := stage.position + icon_stage * stage.scale
					var click_stage := overlay.position + cont.get_center() * overlay.scale
					var click_screen := stage.position + click_stage * stage.scale
					_check("menu %s zone sûre : icône Continuer alignée sur le clic" % format_label,
						icon_screen.distance_to(click_screen) < 0.05
							and str(overlay.call("_key_at", cont.get_center())) == "continue",
						"%s / %s / %s" % [icon_screen, click_screen, cont])
			else:
				var backdrop: Control = screen.get("_backdrop")
				_check("%s %s zone sûre : décor de fond plein stage" % [route, format_label],
					backdrop != null
						and (backdrop.get("stage_size") as Vector2).is_equal_approx(logical),
					"%s / %s" % [logical,
						backdrop.get("stage_size") if backdrop != null else Vector2.ZERO])
			screen.set("_forced_safe_local", Rect2())
			screen.call("_layout_stage")
			var restored_base := base_view == null or (base_view.position.is_zero_approx()
				and base_view.scale.is_equal_approx(Vector2.ONE)
				and (base_view.get("stage_size") as Vector2).is_equal_approx(logical))
			_check("%s %s sans encoche : base et overlay restaurés" % [route, format_label],
				restored_base and overlay.position.is_zero_approx()
					and overlay.scale.is_equal_approx(Vector2.ONE)
					and overlay.size.is_equal_approx(logical)
					and screen.get("_background_view") == null,
				"%s / %s / %s / %s" % [overlay.position, overlay.scale, overlay.size,
					screen.get("_background_view")])
			_release(screen)
	# Glissement tactile réel dans la boutique avec encoche : le doigt part
	# d'une case du HUD cadré et se pose sur VENDRE, via le routage GUI d'un
	# SubViewport (coordonnées écran, hit-testing compris). En 20:9 le HUD est
	# large ; en 16:9 l'overlay est réduit et centré, donc le HUD est compact.
	for config_value in configs:
		var config: Dictionary = config_value
		var format_label := str(config["label"])
		var touch_result := _touch_drag_inventory_to_sell(
			config["viewport"], config["safe"])
		var touch_label := "boutique %s encoche : glissement tactile inventaire → VENDRE" % format_label
		if format_label == "16:9":
			touch_label += " (HUD compact)"
		_check(touch_label, bool(touch_result.get("ok", false)),
			str(touch_result.get("detail", "")))
	_reset_wide_static_layouts()
	_end()


func _test_secondary_screens() -> void:
	## Réglages, boutique, carte, détails et records : chacun doit se
	## construire et exposer sa couche interactive. Ces écrans n'étaient pas
	## couverts, ce qui a laissé l'écran trophées disparaître sans alerte.
	_start("écrans secondaires")
	var state := ShipState.create_default()
	for route in ["settings", "shop", "map", "details", "records"]:
		var screen := _instantiate(route, state)
		_check("écran construit : %s" % route, screen != null)
		if screen == null:
			continue
		_check("couche interactive : %s" % route, screen.get("overlay") != null)
		_release(screen)
	# La langue se change dans les réglages (et dans le tutoriel).
	var settings_screen := _instantiate("settings", state)
	if settings_screen != null:
		var settings_overlay = settings_screen.get("overlay")
		if settings_overlay != null:
			var previous_language := Localizer.language
			var lang_center := SettingsOverlay.LANG_RECT.get_center()
			settings_overlay.call("_begin_press", lang_center)
			settings_overlay.call("_end_press", lang_center)
			_check("réglages : le bouton langue change la langue",
				Localizer.language != previous_language,
				"%s -> %s" % [previous_language, Localizer.language])
			Localizer._apply(previous_language, false)
		_release(settings_screen)
	# La flèche de retour a bougé de la scène d'origine vers le dessin HD :
	# vérifier que la flèche et le libellé restent tous deux cliquables.
	var details := _instantiate("details", state)
	if details != null:
		var overlay = details.get("overlay")
		if overlay != null:
			var fired := {"value": false}
			overlay.back_requested.connect(func() -> void: fired["value"] = true)
			var icon_hit: bool = overlay.call("_key_at",
				(overlay.get("icon_rect") as Rect2).get_center()) == "back"
			var label_hit: bool = overlay.call("_key_at",
				(overlay.get("label_rect") as Rect2).get_center()) == "back"
			overlay.set("_pressed_key", "back")
			overlay.call("_end_press",
				(overlay.get("label_rect") as Rect2).get_center())
			_check("details : flèche retour cliquable",
				icon_hit and label_hit and bool(fired["value"]))
			# L'aperçu éditeur doit ignorer la souris APRÈS son _ready : on le
			# construit par le vrai cycle add_child -> _ready -> filtre.
			var tree := Engine.get_main_loop() as SceneTree
			var preview_ignores_mouse := false
			if tree != null:
				var preview_host := Control.new()
				tree.root.add_child(preview_host)
				var preview_layout = DETAILS_HUD_LAYOUT.new()
				preview_host.add_child(preview_layout)
				preview_layout.call("_ensure_preview")
				var preview = preview_layout.get("_preview")
				preview_ignores_mouse = preview != null \
					and preview.mouse_filter == Control.MOUSE_FILTER_IGNORE
				preview_host.free()
			_check("details : aperçu éditeur ignore la souris après _ready",
				preview_ignores_mouse)
			# Le layout est éditable : le libellé doit suivre la flèche quand on
			# la déplace, pas rester à la position du JSON.
			var layout := details.get_node_or_null("detailsLayout")
			var back_node := layout.get_node_or_null("BACK_RECT") if layout != null else null
			var icon_node := layout.get_node_or_null("ICON_RECT") if layout != null else null
			var label_follows := false
			var skin_follows := false
			var reset_ok := false
			if back_node is Control and icon_node is Control:
				var back_control := back_node as Control
				var icon_control := icon_node as Control
				var original_back_position := back_control.position
				var original_icon_position := icon_control.position
				back_control.position += Vector2(40, -20)
				icon_control.position += Vector2(18, 12)
				overlay.call("sync_details_layout", layout)
				var moved_back: Rect2 = overlay.get("back_rect")
				var moved_icon: Rect2 = overlay.get("icon_rect")
				var moved_label: Rect2 = overlay.get("label_rect")
				var back_moved := moved_back != DETAILS_GEOMETRY.back_rect()
				var icon_moved := moved_icon != DETAILS_GEOMETRY.icon_rect()
				label_follows = moved_label \
					== DETAILS_GEOMETRY.back_label_rect(moved_back) \
					and moved_label != DETAILS_GEOMETRY.back_label_rect()
				# Le vrai _draw doit dessiner avec les rectangles synchronisés,
				# pas avec ceux du JSON.
				var recorder := DrawRecorder.new()
				var saved_details: Dictionary = overlay.get("details")
				var saved_hover = overlay.get("_hover_key")
				var saved_target = overlay.get("draw_target")
				overlay.set("details", {})
				overlay.set("_hover_key", "back")
				overlay.set("draw_target", recorder)
				overlay.call("_draw")
				overlay.set("draw_target", saved_target)
				overlay.set("details", saved_details)
				overlay.set("_hover_key", saved_hover)
				var icon_draw: Dictionary = recorder.draws[0] \
					if not recorder.draws.is_empty() else {}
				var halo: Dictionary = recorder.circles[0] \
					if not recorder.circles.is_empty() else {}
				var label_draw: Dictionary = recorder.strings[0] \
					if not recorder.strings.is_empty() else {}
				var single_button := recorder.draws.size() == 1 \
					and recorder.circles.size() == 1 \
					and recorder.strings.size() == 1
				var expected_label := Vector2(
					moved_back.position.x + DETAILS_GEOMETRY.LABEL_MARGIN_X,
					moved_back.position.y + DETAILS_GEOMETRY.LABEL_MARGIN_Y)
				skin_follows = back_moved and icon_moved and label_follows \
					and single_button \
					and icon_draw.get("position", Vector2.ZERO) == moved_icon.get_center() \
					and halo.get("center", Vector2.ZERO) == moved_icon.get_center() \
					and label_draw.get("position", Vector2.ZERO) == expected_label
				back_control.position = original_back_position
				icon_control.position = original_icon_position
				overlay.call("sync_details_layout", layout)
				overlay.call("sync_details_layout", null)
				reset_ok = overlay.get("back_rect") == DETAILS_GEOMETRY.back_rect() \
					and overlay.get("icon_rect") == DETAILS_GEOMETRY.icon_rect() \
					and overlay.get("label_rect") == DETAILS_GEOMETRY.back_label_rect()
				overlay.call("sync_details_layout", layout)
			_check("details : libellé et dessin suivent la flèche",
				label_follows and skin_follows)
			_check("details : zones réinitialisées sans layout", reset_ok)
		_release(details)
	# Fiche de planète : la carte doit ouvrir les données de PlanetDetails.as
	# pour la planète demandée, et non un panneau local.
	var fiche_state := ShipState.create_default()
	var fiche := _instantiate("details", fiche_state, {"levelX": 9, "levelY": 2})
	_check("details : fiche construite", fiche != null)
	if fiche != null:
		var data: Dictionary = fiche.get("details")
		var seed_value := 9 * 17 + 2 * 1825 + 266226
		_check("details : nom généré",
			str(data.get("name", "")) == MapModel.generate_name(seed_value),
			str(data.get("name", "")))
		_check("details : danger = niveau", int(data.get("danger", -1)) == 9)
		_check("details : vidéo du seed",
			str(data.get("video", "")) == "mov_%x.avi" % (seed_value & 0xFFFFFFFF),
			str(data.get("video", "")))
		_check("details : planète générée", int(data.get("planetFrame", -1)) >= 0
			and int(data.get("planetFrame", -1)) <= 7, str(data.get("planetFrame", -1)))
		var map := MapModel.build(fiche_state)
		var map_frame := -1
		for value in map.get("nodes", []):
			var node: Dictionary = value
			if int(node.get("level", -1)) == 9 and int(node.get("yLevel", -1)) == 2:
				map_frame = int(node.get("planetFrame", -1))
				break
		_check("details : frame = carte",
			int(data.get("planetFrame", -1)) == map_frame,
			"%d / %d" % [int(data.get("planetFrame", -1)), map_frame])
		var enemies: Array = data.get("enemies", [])
		var present := 0
		for key in ["small", "middle", "big"]:
			if bool((data.get("presence", {}) as Dictionary).get(key, false)):
				present += 1
		_check("details : un type par alien présent", enemies.size() == present,
			"%d / %d" % [enemies.size(), present])
		for value in enemies:
			var row: Dictionary = value
			_check("details : PV et dégâts de %s" % str(row.get("labelKey", "?")),
				int(row.get("hp", 0)) >= 1 and int(row.get("damage", 0)) >= 1,
				"PV %d, dégâts %d" % [int(row.get("hp", 0)), int(row.get("damage", 0))])
		var bodies_ok := not enemies.is_empty()
		var body_sizes: Array = []
		for value in enemies:
			var row: Dictionary = value
			var appearance: Dictionary = row.get("appearance", {})
			var texture := appearance.get("texture", null) as Texture2D
			if texture == null or texture.get_width() <= 0:
				bodies_ok = false
			else:
				body_sizes.append(int(appearance.get("size", 0)))
		_check("details : corps d'aliens générés", bodies_ok,
			str(body_sizes))
		var pilots_value := int(data.get("pilots", -1))
		var engineers_value := int(data.get("engineers", -1))
		_check("details : équipage réel",
			pilots_value == 1 and engineers_value == 0,
			"%d / %d" % [pilots_value, engineers_value])
		var empty_crew := DrawRecorder.new()
		DETAILS_SKIN._draw_crew(empty_crew, HangarAssets.font(),
			{"pilots": 0, "engineers": 0})
		var one_crew := DrawRecorder.new()
		DETAILS_SKIN._draw_crew(one_crew, HangarAssets.font(),
			{"pilots": 1, "engineers": 0})
		_check("details : équipage à zéro masqué",
			empty_crew.draws.is_empty() and one_crew.draws.size() == 1
			and one_crew.strings.size() == 1)
		var fiche_overlay = fiche.get("overlay")
		_check("details : fiche transmise au dessin",
			fiche_overlay != null
			and str(fiche_overlay.get("details").get("name", "")) == str(data.get("name", "")))
		# PlanetDetails.onShow appelle bg.seed(SEED) : la nébuleuse doit suivre
		# la graine du niveau, et non un numéro d'image fixe. On vérifie la
		# texture réellement chargée, pas seulement un index recalculé : revenir
		# à `nebula_art(8)` dans `_make_nebula_texture` doit faire échouer.
		var backdrop = fiche.get("_backdrop")
		var expected_nebula := HangarAssets.nebula_index(seed_value)
		var got_seed := -1
		var got_nebula := -1
		var first_texture: Texture2D = null
		if backdrop != null:
			got_seed = int(backdrop.get("seed_value"))
			got_nebula = int(backdrop.call("current_nebula_index"))
			first_texture = backdrop.get("_nebula_texture") as Texture2D
		_check("details : nébuleuse liée à la graine",
			got_seed == seed_value and got_nebula == expected_nebula
			and first_texture != null,
			"%d / %d" % [got_seed, got_nebula])
		var same := _instantiate("details", fiche_state, {"levelX": 9, "levelY": 2})
		var same_backdrop = same.get("_backdrop") if same != null else null
		var same_texture: Texture2D = null
		var same_seed := -1
		var same_nebula := -1
		if same_backdrop != null:
			same_texture = same_backdrop.get("_nebula_texture") as Texture2D
			same_seed = int(same_backdrop.get("seed_value"))
			same_nebula = int(same_backdrop.call("current_nebula_index"))
		var same_bytes := first_texture != null and same_texture != null \
			and first_texture.get_image().get_data() == same_texture.get_image().get_data()
		_check("details : même graine, même nébuleuse",
			same_backdrop != null and same_seed == seed_value
			and same_nebula == got_nebula and same_bytes,
			"%d / %d" % [same_seed, same_nebula])
		_release(same)
		_release(fiche)
		var other := _instantiate("details", fiche_state, {"levelX": 0, "levelY": 0})
		var other_nebula := -1
		var other_seed := MapModel.level_seed(0, 0)
		var expected_other := HangarAssets.nebula_index(other_seed)
		var other_backdrop = other.get("_backdrop") if other != null else null
		var other_texture: Texture2D = null
		if other_backdrop != null:
			other_nebula = int(other_backdrop.call("current_nebula_index"))
			other_texture = other_backdrop.get("_nebula_texture") as Texture2D
		var other_bytes := first_texture != null and other_texture != null \
			and first_texture.get_image().get_data() != other_texture.get_image().get_data()
		_check("details : nébuleuse varie avec la graine",
			other_backdrop != null and expected_other != expected_nebula
			and other_nebula == expected_other and other_bytes,
			"%d / %d" % [expected_nebula, other_nebula])
		_release(other)
	# Niveau 30 : les trois tailles, la palette d'archive et toutes les paires
	# de bras du grand alien sont exercées.
	var full := _instantiate("details", fiche_state, {"levelX": 30, "levelY": 0})
	_check("details : fiche niveau 30 construite", full != null)
	if full != null:
		var full_data: Dictionary = full.get("details")
		var full_sizes: Array = []
		var full_archive := true
		var big_arms := 0
		for value in full_data.get("enemies", []):
			var row30: Dictionary = value
			var app30: Dictionary = row30.get("appearance", {})
			full_sizes.append(int(app30.get("size", 0)))
			if not bool(app30.get("archive", false)):
				full_archive = false
			if int(app30.get("size", 0)) == 4:
				big_arms = (app30.get("arms", []) as Array).size()
		_check("details : tailles 2/3/4 au niveau 30", full_sizes == [2, 3, 4],
			str(full_sizes))
		_check("details : archive et bras du grand", full_archive
			and big_arms >= 1 and big_arms <= 4, str(big_arms))
		var archive_textures := {}
		for value in full_data.get("enemies", []):
			var row30: Dictionary = value
			var app30: Dictionary = row30.get("appearance", {})
			archive_textures[str(row30.get("size", ""))] = app30.get("texture", null)
		var levels := LevelManager.new()
		var normal := EnemyLevelConfig.new()
		var normal_ready := normal.configure(levels.load_level(30), EnemyDatabase.new())
		var archive_ok := normal_ready
		for key in ["small", "middle", "big"]:
			var archive_tex := archive_textures.get(key, null) as Texture2D
			var normal_tex := normal.appearance_for(key).get("texture", null) \
				as Texture2D if normal_ready else null
			if archive_tex == null or normal_tex == null \
					or archive_tex.get_image().get_data() \
						== normal_tex.get_image().get_data():
				archive_ok = false
		_check("details : palette d'archive", archive_ok,
			str(archive_textures.keys()))
		# Dessine réellement les trois lignes dans un enregistreur : l'échelle
		# du corps suit la taille de l'apparence (small 2, middle 3, big 4),
		# l'emprise réelle (corps + chaîne complète des bras) tient dans la
		# ligne sans chevaucher la suivante, et chaque pièce des bras reproduit
		# la chaîne enemyHand_* de Data/objects.json avec les transformations
		# AS3 (orbite 20, reflet, pièces 42/40, frame de main, ordre de rendu).
		var scale_expected := {
			"small": 2, "middle": 3, "big": 4,
		}
		var body_scales := {2: 1.0, 3: 0.7, 4: 0.9}
		var scales_ok := true
		var scales_detail: Array = []
		var big_draws := 0
		var big_arms_drawn := false
		var big_arms_detail := ""
		var previous_bottom := -INF
		for index in range((full_data.get("enemies", []) as Array).size()):
			var row30: Dictionary = (full_data.get("enemies", []) as Array)[index]
			var app30: Dictionary = row30.get("appearance", {})
			var size_key := str(row30.get("size", ""))
			var app_size := int(app30.get("size", 0))
			var recorder := DrawRecorder.new()
			DETAILS_SKIN._draw_alien_body(recorder, row30,
				DETAILS_GEOMETRY.ROW_FIRST_Y
				+ float(index) * DETAILS_GEOMETRY.ROW_STEP)
			# Le corps est le seul dessin pour petit/moyen ; pour le grand, il
			# est dessiné en dernier, après les bras (ordre d'alien_B).
			var body_draw: Dictionary = recorder.draws[recorder.draws.size() - 1] \
				if not recorder.draws.is_empty() else {}
			var body_scale := 0.0
			if not body_draw.is_empty():
				body_scale = (body_draw.get("scale", Vector2.ZERO) as Vector2).x
			var texture30 := app30.get("texture", null) as Texture2D
			var base_scale := float(body_scales.get(app_size, -1.0))
			# Emprise réelle de chaque dessin (emprise opaque du corps, pièces
			# des bras tournées) : elle doit tenir dans la ligne, sans empiéter
			# sur la précédente ni sortir de la marge droite du panneau.
			var row_top := INF
			var row_bottom := -INF
			var row_left := INF
			var row_right := -INF
			for draw_value in recorder.draws:
				var bounds := _drawn_bounds(draw_value as Dictionary)
				if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
					continue
				row_top = minf(row_top, bounds.position.y)
				row_bottom = maxf(row_bottom, bounds.end.y)
				row_left = minf(row_left, bounds.position.x)
				row_right = maxf(row_right, bounds.end.x)
			var fits_row := row_top > previous_bottom \
				and row_bottom - row_top \
					<= DETAILS_GEOMETRY.ROW_BODY_MAX_HEIGHT + 0.05 \
				and row_left >= DETAILS_GEOMETRY.PANEL_RECT.position.x \
				and row_right <= DETAILS_GEOMETRY.PANEL_RECT.end.x \
					- DETAILS_GEOMETRY.ROW_BODY_RIGHT_MARGIN + 0.05
			previous_bottom = row_bottom
			if app_size != int(scale_expected.get(size_key, -1)) \
					or body_scale <= 0.0 \
					or body_scale > base_scale + 0.001 \
					or body_draw.get("texture", null) != texture30 or not fits_row:
				scales_ok = false
			scales_detail.append("%s:%d/%.2f" % [size_key, app_size, body_scale])
			if size_key == "big":
				big_draws = recorder.draws.size()
				big_arms_drawn = _details_big_arms_ok(app30, recorder, body_draw)
				big_arms_detail = _big_arms_reason
		_check("details : échelle des corps par ligne", scales_ok,
			str(scales_detail))
		_check("details : bras du grand dessinés", big_arms_drawn,
			"%d dessins%s" % [big_draws,
				"" if big_arms_detail.is_empty() else " (%s)" % big_arms_detail])
		_release(full)
	# Les deux boutons verts du classement Google Play (anim 3) et le lecteur
	# `waiter` sont inertes dans la reconstruction : ils doivent être masqués
	# au lieu de rester cliquables sans effet.
	var records := preload("res://scripts/menu/records_geometry.gd")
	var records_screen := _instantiate("records", state)
	var backdrop: SceneView = null
	if records_screen != null:
		var views := records_screen.find_children("*", "SceneView", true, false)
		if not views.is_empty():
			backdrop = views[0] as SceneView
	var hidden_anims := PackedInt32Array()
	var hidden_names := PackedStringArray()
	if backdrop != null:
		hidden_anims = backdrop.get("hidden_animations")
		hidden_names = backdrop.get("hidden_names")
	_check("records : boutons verts et lecteur inertes masqués",
		hidden_anims.has(records.GPLAY_ANIMATION) and hidden_names.has("waiter"),
		"%s / %s" % [hidden_anims, hidden_names])
	if records_screen != null:
		_release(records_screen)
	_end()
