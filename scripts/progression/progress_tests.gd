class_name ProgressTests

extends "res://scripts/progression/progress_core_tests.gd"

## Tests déterministes de l'étape 6.
##
## Lancer :
##   godot --headless --path . -- --verify-progress
##
## Les tests couvrent les 128 niveaux, les règles de déblocage, la carte
## déterministe, les récompenses, les prix, la revente, les ressources, les
## conteneurs et la sauvegarde/relecture du profil.

func run() -> Dictionary:
	## La suite ne vérifie pas l'audio : couper les lectures évite de laisser
	## des MP3 de fixtures actifs à la sortie du processus.
	var fx_before := Audio.fx_enabled
	var music_before := Audio.music_enabled
	Audio.fx_enabled = false
	Audio.music_enabled = false
	Audio.stop_all_sfx()
	Audio.stop_music(false)
	catalog = ModuleCatalog.new()
	if not catalog.loaded:
		_check("catalogue chargé", false, catalog.error)
		Audio.fx_enabled = fx_before
		Audio.music_enabled = music_before
		return _report()
	_test_initial_state()
	_test_availability_and_128_levels()
	_test_completed_and_idempotence()
	_test_map_model()
	_test_map_names()
	_test_level_rewards()

	_test_balance_overrides()
	_test_awards()
	_test_economy()
	_test_craft()
	_test_shop_layout()
	_test_shop_input()
	_test_shop_sell()
	_test_shop_scene_input()
	_test_resources_and_containers()
	_test_achievements()
	_test_unlock_rules()
	_test_save_roundtrip()
	_test_save_validation()
	_test_unreadable_saves()
	Audio.fx_enabled = fx_before
	Audio.music_enabled = music_before
	return _report()

func _test_shop_layout() -> void:
	_start("shop layout")
	var state := _state()
	state.crystals = 10000
	for type_id in [5, 10, 15, 20, 30]:
		for level in range(1, 11):
			if not ProgressRules.is_unlocked(state, type_id, level):
				state.unlocked_modules.append([type_id, level])
	var shop := ShopOverlay.new()
	shop.set_state(state)
	var header_canvas = LAYOUT_AUDIT.new("boutique")
	shop.draw_target = header_canvas
	shop._draw()
	shop.draw_target = null
	var counter_matches := 0
	for record in header_canvas.records:
		if str(record["text"]) != "10000":
			continue
		var rect: Rect2 = record["rect"]
		if rect.position.x >= 700.0 and rect.end.x <= 810.0 \
				and rect.position.y >= 10.0 and rect.end.y <= 36.0:
			counter_matches += 1
	_check("solde de cristaux dans le compteur en haut à droite",
		counter_matches == 1)
	_check("boutique défilable si nombreuses rangées", shop._max_scroll_row() > 0)
	_check("le dégradé signale la suite en haut de liste", shop._has_more_below())
	var first: Dictionary = shop.items[0]
	var first_position := shop._item_rect(0).get_center()
	var first_price := int(first["price"])
	var crystals_before := state.crystals
	var modules_before := state.modules.size()
	var store_before := state.get_store_modules().size()
	var owned_before := shop._inventory_modules().size()
	var inventory_is_store_only := owned_before == store_before and store_before < modules_before
	for value in shop._inventory_modules():
		var entry := value as ShipModule
		inventory_is_store_only = inventory_is_store_only \
			and entry != null and entry.location == "store"
	_check("cible de dépôt couvre le titre de l'inventaire",
		ShopOverlay.INVENTORY_RECT.has_point(Vector2(12, 22)))
	_check("inventaire aligné sur les modules du stock seulement",
		inventory_is_store_only)
	shop._begin_press(first_position)
	shop._end_press(first_position)
	_check("première carte sélectionnée", shop.selected_index == 0)
	_check("un clic sélectionne sans acheter",
		state.crystals == crystals_before and state.modules.size() == modules_before)
	shop._begin_press(first_position)
	shop._move_pointer(Vector2(650, 200), true)
	shop._end_press(Vector2(650, 200))
	_check("dépôt hors de l'inventaire sans achat",
		state.crystals == crystals_before and state.modules.size() == modules_before
		and shop.status.contains(DataStore.get_text("UI_SHOP_INVENTORY", "default").to_lower()))
	var inventory_target := ShopOverlay.INVENTORY_RECT.get_center()
	shop._begin_press(first_position)
	shop._move_pointer(inventory_target, true)
	_check("glissement de la carte actif", shop.drag_index == 0)
	shop._end_press(inventory_target)
	_check("achat par glissement : confirmation demandée",
		shop.confirm_open() and state.crystals == crystals_before
		and state.modules.size() == modules_before)
	_accept_shop(shop)
	_check("achat par glissement dans l'inventaire",
		state.crystals == crystals_before - first_price
		and state.modules.size() == modules_before + 1)
	_check("module ajouté à l'inventaire",
		state.get_store_modules().size() == store_before + 1)
	_check("inventaire du shop mis à jour",
		shop._inventory_modules().size() == owned_before + 1)
	var second_position := shop._item_rect(1).get_center()
	var crystals_after_drag := state.crystals
	var modules_after_drag := state.modules.size()
	shop._begin_press(second_position)
	shop._end_press(second_position)
	_check("un clic sélectionne la deuxième carte sans acheter",
		shop.selected_index == 1 and state.crystals == crystals_after_drag
		and state.modules.size() == modules_after_drag)
	shop._begin_press(second_position)
	shop._end_press(second_position)
	_check("un second clic ne remplace pas le glissement",
		shop.selected_index == 1 and state.crystals == crystals_after_drag
		and state.modules.size() == modules_after_drag)
	shop._scroll_by(999)
	_check("défilement borné", shop._scroll_row == shop._max_scroll_row())
	_check("le dégradé s'efface en bas de liste", not shop._has_more_below())
	var track_x := ShopOverlay.SCROLL_TRACK_RECT.position.x + 2.0
	var track_press := InputEventMouseButton.new()
	track_press.button_index = MOUSE_BUTTON_LEFT
	track_press.pressed = true
	track_press.position = Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.get_center().y)
	shop._gui_input(track_press)
	track_press.pressed = false
	shop._gui_input(track_press)
	_check("la piste de défilement ramène au milieu",
		shop._scroll_row > 0 and shop._scroll_row < shop._max_scroll_row())
	shop._begin_press(Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.position.y + 2.0))
	shop._move_pointer(Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.end.y - 2.0), true)
	shop._end_press(Vector2(track_x, ShopOverlay.SCROLL_TRACK_RECT.end.y - 2.0))
	_check("le pouce de défilement atteint le bas",
		shop._scroll_row == shop._max_scroll_row())
	_check("première carte masquée", not shop._item_visible(first))
	var last_index := shop.items.size() - 1
	var last: Dictionary = shop.items[last_index]
	var last_rect := shop._item_rect(last_index)
	_check("dernière carte visible dans la fenêtre", shop._item_visible(last) \
		and last_rect.end.y <= ShopOverlay.SHOP_VIEW_RECT.end.y)
	shop._begin_press(last_rect.get_center())
	shop._end_press(last_rect.get_center())
	_check("dernière carte sélectionnable", shop.selected_index == last_index)
	shop._begin_press(ShopOverlay.PREVIOUS_RECT.get_center())
	shop._end_press(ShopOverlay.PREVIOUS_RECT.get_center())
	_check("retour vers la rangée précédente", shop._scroll_row == shop._max_scroll_row() - 1)
	var premium_index := -1
	for index in range(shop.items.size()):
		if bool(shop.items[index]["premium"]):
			premium_index = index
			break
	if premium_index >= 0:
		var premium_store := state.get_store_modules().size()
		_check("dépôt premium signalé",
			shop._drop_hint(premium_index) == DataStore.get_text("UI_SHOP_PREMIUM_UNAVAILABLE_SHORT", "default"))
		shop._purchase_item(premium_index)
		_check("module premium refusé dans la boutique",
			state.get_store_modules().size() == premium_store)
		shop._scroll_by(999)
		var premium_button := shop._buy_rect(premium_index).get_center()
		shop._begin_press(premium_button)
		shop._end_press(premium_button)
		_check("bouton PREMIUM refusé",
			state.get_store_modules().size() == premium_store
			and shop.status == DataStore.get_text("UI_SHOP_PREMIUM_NO_IAP", "default"))
	for _index in range(30):
		state.add_module(10, 1, "store")
	var all_store := state.get_store_modules()
	shop.set_state(state)
	var visible := shop._inventory_visible_modules()
	var inventory_scroll := shop._inventory_max_scroll_row()
	var expected_start := inventory_scroll * ShopOverlay.INVENTORY_COLUMNS
	var expected_visible := mini(
		ShopOverlay.INVENTORY_COLUMNS * ShopOverlay.INVENTORY_VISIBLE_ROWS,
		all_store.size() - expected_start)
	_check("inventaire plafonné aux modules récents",
		expected_visible > 0 and visible.size() == expected_visible
		and visible[0].id == all_store[expected_start].id
		and visible[visible.size() - 1].id == all_store[all_store.size() - 1].id)
	_check("inventaire défilable au-delà de 24 modules", inventory_scroll > 0)
	var arrow_down := InputEventMouseButton.new()
	arrow_down.button_index = MOUSE_BUTTON_LEFT
	arrow_down.pressed = true
	arrow_down.position = ShopOverlay.INVENTORY_PREV_RECT.get_center()
	shop._gui_input(arrow_down)
	arrow_down.pressed = false
	shop._gui_input(arrow_down)
	_check("la flèche précédente défile l'inventaire",
		shop._inventory_scroll_row == inventory_scroll - 1)
	arrow_down.pressed = true
	arrow_down.position = ShopOverlay.INVENTORY_NEXT_RECT.get_center()
	shop._gui_input(arrow_down)
	arrow_down.pressed = false
	shop._gui_input(arrow_down)
	_check("la flèche suivante défile l'inventaire",
		shop._inventory_scroll_row == inventory_scroll)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = ShopOverlay.INVENTORY_RECT.get_center()
	shop._gui_input(wheel)
	_check("la molette défile l'inventaire", shop._inventory_scroll_row == inventory_scroll - 1)
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	shop._gui_input(wheel)
	_check("la molette revient à la page récente", shop._inventory_scroll_row == inventory_scroll)
	var all_inventory := shop._inventory_modules()
	shop._scroll_inventory_by(-inventory_scroll)
	var first_page := shop._inventory_visible_modules()
	_check("les anciens modules restent accessibles par défilement",
		first_page.size() == ShopOverlay.INVENTORY_COLUMNS * ShopOverlay.INVENTORY_VISIBLE_ROWS
		and first_page[0].id == all_inventory[0].id)
	var oldest_hit := shop._inventory_module_at(shop._inventory_slot_center(0))
	_check("le hit-test suit la page d'inventaire",
		oldest_hit != null and oldest_hit.id == all_inventory[0].id)
	var oldest_before := state.modules.size()
	var oldest_crystals := state.crystals
	shop._begin_press(shop._inventory_slot_center(0))
	shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
	shop._end_press(ShopOverlay.TRASH_RECT.get_center())
	_check("vente : confirmation demandée avant revente",
		shop.confirm_open() and state.modules.size() == oldest_before)
	_accept_shop(shop)
	_check("vente d'un ancien module après défilement",
		state.modules.size() == oldest_before - 1 and state.crystals > oldest_crystals)
	# Défilement aligné sur les rangées même quand le total n'est pas un
	# multiple de 4 : la dernière page montre le module le plus récent.
	var odd := _state()
	while odd.get_store_modules().size() < 35 \
			or odd.get_store_modules().size() % ShopOverlay.INVENTORY_COLUMNS == 0:
		odd.add_module(10, 1, "store")
	var odd_shop := ShopOverlay.new()
	odd_shop.set_state(odd)
	var odd_all := odd_shop._inventory_modules()
	var odd_max := odd_shop._inventory_max_scroll_row()
	odd_shop._scroll_inventory_by(-odd_max)
	var odd_first := odd_shop._inventory_visible_modules()
	odd_shop._scroll_inventory_by(1)
	var odd_next := odd_shop._inventory_visible_modules()
	odd_shop._scroll_inventory_by(odd_max)
	var odd_last := odd_shop._inventory_visible_modules()
	_check("défilement d'inventaire aligné sur les rangées",
		odd_all.size() % ShopOverlay.INVENTORY_COLUMNS != 0
		and odd_first[0].id == odd_all[0].id
		and odd_next[0].id == odd_all[ShopOverlay.INVENTORY_COLUMNS].id
		and odd_last[0].id == odd_all[odd_max * ShopOverlay.INVENTORY_COLUMNS].id
		and odd_last[odd_last.size() - 1].id == odd_all[odd_all.size() - 1].id)
	# Les flèches de défilement de l'inventaire sont réellement dessinées
	# quand la grille dépasse les 24 cases visibles.
	var probe := InventoryDrawProbe.new()
	SHOP_SKIN.draw_inventory(probe, ShopOverlay.INVENTORY_RECT, odd_all,
		odd_shop._inventory_visible_modules(), false, -1, Vector2.ZERO, "", "", 0.0,
		null, "", odd_shop._inventory_scroll_row, odd_shop._inventory_max_scroll_row(),
		odd_shop._inventory_slot_rect, func(_canvas, _module, _center, _scale): pass,
		Vector2.ZERO, ShopOverlay.INVENTORY_PREV_RECT, ShopOverlay.INVENTORY_NEXT_RECT)
	var arrow_prev := false
	var arrow_next := false
	for rect in probe.rects:
		if rect == ShopOverlay.INVENTORY_PREV_RECT:
			arrow_prev = true
		elif rect == ShopOverlay.INVENTORY_NEXT_RECT:
			arrow_next = true
	_check("flèches d'inventaire dessinées quand il défile", arrow_prev and arrow_next)
	odd_shop.free()
	# L'aide d'inventaire reste dans la largeur du panneau pour tous les
	# modules du stock, niveaux et langues, même avec un nom long.
	var hint_probe := InventoryDrawProbe.new()
	var previous_language := Localizer.language
	var hint_overflow := ""
	var hint_count := 0
	for language in ["default", "fr", "ru"]:
		Localizer._apply(language, false)
		for type_id in catalog.type_order:
			for level in [1, 10]:
				var hint_module := catalog.make_module(int(type_id), level, "store")
				if hint_module == null:
					continue
				hint_probe.strings.clear()
				SHOP_SKIN.draw_inventory_hint(hint_probe, hint_module, "", "", null)
				for entry in hint_probe.strings:
					hint_count += 1
					var hint_text := str(entry["text"])
					var hint_width := float(entry["width"])
					var hint_size := int(entry["size"])
					var measured := HangarAssets.font().get_string_size(hint_text,
						HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size).x
					if measured > hint_width + 0.01:
						hint_overflow = "%s/%d/%s : %.1f > %.1f" % [
							language, int(type_id), hint_text, measured, hint_width]
	Localizer._apply(previous_language, false)
	_check("aide d'inventaire bornée pour tous les modules et langues",
		hint_count > 0 and hint_overflow.is_empty(), hint_overflow)
	# Dernier groupe à trois rangées : le bas de liste doit montrer la dernière
	# carte entière, prix et bouton compris.
	var deep := _state()
	for pair in [[36, 2], [36, 4], [36, 6], [36, 7], [36, 8], [36, 9]]:
		if not ProgressRules.is_unlocked(deep, int(pair[0]), int(pair[1])):
			deep.unlocked_modules.append(pair)
	var deep_shop := ShopOverlay.new()
	deep_shop.set_state(deep)
	deep_shop._scroll_by(999)
	var deep_last: Dictionary = deep_shop.items[deep_shop.items.size() - 1]
	var deep_index := int(deep_last["index"])
	var deep_button := deep_shop._buy_rect(deep_index)
	_check("dernière rangée atteignable en bas de liste",
		deep_shop._item_visible(deep_last)
		and deep_button.end.y <= ShopOverlay.SHOP_VIEW_RECT.end.y)
	deep_shop.free()
	var advanced := _state()
	ProgressRules.unlock_module(advanced, 25, 4)
	var advanced_shop := ShopOverlay.new()
	advanced_shop.set_state(advanced)
	var advanced_found := false
	for item in advanced_shop.items:
		if int(item["type"]) == 25 and int(item["level"]) == 4:
			advanced_found = true
	_check("grappin niveau 4 en vente", advanced_found)
	advanced_shop.free()
	shop.free()
	var poor := _state()
	poor.crystals = 0
	var poor_shop := ShopOverlay.new()
	poor_shop.set_state(poor)
	var poor_store := poor.get_store_modules().size()
	var poor_position := poor_shop._item_rect(0).get_center()
	_check("dépôt sans cristaux signalé",
		poor_shop._drop_hint(0) == DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS_SHORT", "default"))
	poor_shop._begin_press(poor_position)
	poor_shop._move_pointer(ShopOverlay.INVENTORY_RECT.get_center(), true)
	poor_shop._end_press(ShopOverlay.INVENTORY_RECT.get_center())
	_check("glissement refusé sans cristaux",
		poor.get_store_modules().size() == poor_store)
	var poor_button := poor_shop._buy_rect(0).get_center()
	poor_shop._begin_press(poor_button)
	poor_shop._end_press(poor_button)
	_check("bouton ACHETER sans cristaux refusé",
		poor.get_store_modules().size() == poor_store
		and poor_shop.status == DataStore.get_text("UI_SHOP_NOT_ENOUGH_CRYSTALS", "default") \
			% int(poor_shop.items[0]["price"]))
	poor_shop.free()
	# Mobile 20:9 : l'inventaire devient un panneau cadré à 12 px des bords de
	# la zone sûre, avec des cases agrandies ; la grille boutique et la rangée
	# information + VENDRE sont centrées entre ce panneau et la croix.
	var mobile_width := 1066.6667
	var mobile_bottom := SHOP_GEOMETRY.bottom_offset(mobile_width)
	var mobile_shop := ShopOverlay.new()
	mobile_shop.apply_stage_layout(Vector2(mobile_width, 480.0))
	var mobile_inventory := ShopOverlay.INVENTORY_RECT
	var mobile_slot := mobile_shop._inventory_slot_rect(0)
	var mobile_step := mobile_shop._inventory_slot_rect(1).position.x - mobile_slot.position.x
	# Mobile 16:9 ou grande encoche (< 968 px logiques) : panneau cadré compact
	# au-dessus de la rangée basse, même grille 4 × 6 de cases de 40 px.
	var compact_shop := ShopOverlay.new()
	compact_shop.framed_inventory = true
	compact_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var compact_inventory := ShopOverlay.INVENTORY_RECT
	var compact_slot := compact_shop._inventory_slot_rect(0)
	var compact_ok: bool = compact_inventory.is_equal_approx(SHOP_GEOMETRY.INVENTORY_COMPACT_RECT) \
		and compact_inventory.position.x >= 8.0 \
		and compact_inventory.position.y >= 8.0 \
		and compact_inventory.end.x <= App.STAGE_SIZE.x - 8.0 + 0.01 \
		and compact_inventory.end.y <= SHOP_GEOMETRY.MODULE_PANEL_RECT.position.y - 8.0 \
		and is_equal_approx(compact_slot.size.x, 40.0) \
		and is_equal_approx(compact_slot.position.x, 20.0) \
		and is_equal_approx(compact_slot.position.y, 54.0) \
		and compact_shop.inventory_panel_rect.size.x > 0.0 \
		and is_zero_approx(compact_shop.bottom_offset.x) \
		and is_zero_approx(compact_shop.shop_offset.x) \
		and is_equal_approx(compact_shop.card_size.x, 62.0) \
		and is_equal_approx(compact_shop.column_step, 95.0) \
		and compact_shop.columns == SHOP_GEOMETRY.COLUMNS \
		and is_equal_approx(compact_shop.grid_left, 269.0) \
		and is_equal_approx(ShopOverlay.SHOP_VIEW_RECT.size.x, 512.0) \
		and compact_shop.inventory_hint_pos.x > compact_inventory.position.x
	compact_shop.apply_stage_layout(Vector2(900.0, 480.0))
	var compact_extra_ok: bool = compact_shop.bottom_offset.x > 0.0 \
		and is_equal_approx(compact_shop.shop_offset.x, 40.0) \
		and compact_shop.columns == SHOP_GEOMETRY.COLUMNS \
		and is_equal_approx(compact_shop.grid_left, 309.0) \
		and is_equal_approx(ShopOverlay.SHOP_VIEW_RECT.position.x, 256.0) \
		and ShopOverlay.SHOP_VIEW_RECT.end.x < ShopOverlay.CLOSE_RECT.position.x \
		and ShopOverlay.TRASH_RECT.end.x < ShopOverlay.CLOSE_RECT.position.x \
		and compact_inventory.end.y < SHOP_GEOMETRY.MODULE_PANEL_RECT.position.y
	compact_shop.framed_inventory = false
	compact_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	compact_shop.free()
	# Rétablit l'état statique mobile pour les contrôles ci-dessous.
	mobile_shop.apply_stage_layout(Vector2(mobile_width, 480.0))
	_check("inventaire mobile cadré et détaché des bords",
		is_equal_approx(mobile_inventory.position.x, SHOP_GEOMETRY.SAFE_MARGIN)
		and is_equal_approx(mobile_inventory.position.y, SHOP_GEOMETRY.SAFE_MARGIN)
		and mobile_inventory.end.x > SHOP_GEOMETRY.inventory_rect().end.x
		and mobile_inventory.end.y <= 480.0 - SHOP_GEOMETRY.SAFE_MARGIN + 0.01
		and is_equal_approx(mobile_slot.size.x, 54.0)
		and is_equal_approx(mobile_step, 58.0)
		and is_equal_approx(mobile_slot.position.x, 26.0)
		and is_equal_approx(mobile_slot.position.y, 62.0)
		and compact_ok and compact_extra_ok,
		"inventaire %s, case %s, pas %.1f, compact %s" % [mobile_inventory,
			mobile_slot, mobile_step, compact_inventory])
	var mobile_view := ShopOverlay.SHOP_VIEW_RECT
	var mobile_row_left := SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + mobile_bottom
	var mobile_row_right := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
		+ SHOP_GEOMETRY.SELL_FRAME_WIDTH + mobile_bottom
	var mobile_row_width := mobile_row_right - mobile_row_left
	var mobile_card := mobile_shop.card_size
	var mobile_track := ShopOverlay.SCROLL_TRACK_RECT
	var mobile_cards_right := mobile_shop.grid_left \
		+ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1) * mobile_shop.column_step \
		+ mobile_card.x
	# Interactions en 20:9 large : achat au bouton, glissement vers
	# l'inventaire, vente par glissement et piste de défilement.
	var mobile_state := _state()
	mobile_state.crystals = 10000
	mobile_shop.set_state(mobile_state)
	# Six colonnes en large : les 7 articles premium tiennent sur 6 + 1 ;
	# un retour en 820 regroupe à 5 colonnes, puis le large revient à 6.
	var mobile_first_premium := mobile_shop._item_rect(4)
	var mobile_sixth_premium := mobile_shop._item_rect(9)
	var mobile_seventh_premium := mobile_shop._item_rect(10)
	var mobile_columns_ok: bool = mobile_shop.items.size() >= 11 \
		and is_equal_approx(mobile_sixth_premium.position.y,
			mobile_first_premium.position.y) \
		and is_equal_approx(mobile_sixth_premium.position.x,
			mobile_shop.grid_left + 5.0 * mobile_shop.column_step) \
		and mobile_sixth_premium.end.x \
			<= mobile_view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01 \
		and mobile_seventh_premium.position.y > mobile_first_premium.position.y
	mobile_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	var mobile_switch_ok: bool = mobile_shop.columns == SHOP_GEOMETRY.COLUMNS \
		and mobile_shop._item_rect(9).position.y > mobile_shop._item_rect(4).position.y
	mobile_shop.apply_stage_layout(Vector2(mobile_width, 480.0))
	mobile_switch_ok = mobile_switch_ok \
		and mobile_shop.columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS \
		and is_equal_approx(mobile_shop._item_rect(9).position.y,
			mobile_shop._item_rect(4).position.y)
	var mobile_buy_point := mobile_shop._buy_rect(0).get_center()
	var mobile_modules_before := mobile_state.modules.size()
	var mobile_crystals_before := mobile_state.crystals
	var mobile_price := int(mobile_shop.items[0]["price"])
	mobile_shop._begin_press(mobile_buy_point)
	mobile_shop._end_press(mobile_buy_point)
	_accept_shop(mobile_shop)
	var mobile_buy_ok: bool = mobile_state.modules.size() == mobile_modules_before + 1 \
		and mobile_state.crystals == mobile_crystals_before - mobile_price \
		and is_equal_approx(mobile_shop._buy_rect(0).size.x, mobile_card.x)
	var mobile_drag_before := mobile_state.get_store_modules().size()
	var mobile_drag_start := mobile_shop._item_rect(0).get_center()
	var mobile_drag_target := ShopOverlay.INVENTORY_RECT.get_center()
	mobile_shop._begin_press(mobile_drag_start)
	mobile_shop._move_pointer(mobile_drag_target, true)
	mobile_shop._end_press(mobile_drag_target)
	_accept_shop(mobile_shop)
	var mobile_drag_ok: bool = mobile_state.get_store_modules().size() == mobile_drag_before + 1
	var mobile_sell_ok := false
	if not mobile_shop._inventory_visible_modules().is_empty():
		var mobile_total := mobile_state.modules.size()
		var mobile_slot_center := mobile_shop._inventory_slot_center(0)
		var mobile_trash_center := ShopOverlay.TRASH_RECT.get_center()
		mobile_shop._begin_press(mobile_slot_center)
		mobile_shop._move_pointer(mobile_trash_center, true)
		mobile_shop._end_press(mobile_trash_center)
		_accept_shop(mobile_shop)
		mobile_sell_ok = mobile_state.modules.size() == mobile_total - 1
	var mobile_track_point := Vector2(mobile_track.position.x + 2.0,
		mobile_track.get_center().y)
	var mobile_scroll_ok: bool = mobile_shop._scroll_track_hit_rect().has_point(mobile_track_point) \
		and mobile_shop._max_scroll_row() > 0 \
		and mobile_shop._scrollbar_press(mobile_track_point)
	mobile_shop._scroll_drag_active = false
	_check("boutique mobile centrée entre le panneau et la croix",
		is_equal_approx(mobile_view.position.x, mobile_row_left)
		and is_equal_approx(mobile_view.end.x, mobile_row_right)
		and is_equal_approx(mobile_view.size.x, mobile_row_width)
		and is_equal_approx(mobile_view.position.x - mobile_inventory.end.x,
			ShopOverlay.CLOSE_RECT.position.x - mobile_view.end.x)
		and is_equal_approx(mobile_shop.shop_offset.x,
			mobile_view.position.x - SHOP_GEOMETRY.shop_view_rect().position.x)
		and is_equal_approx(mobile_card.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
		and is_equal_approx(mobile_card.y, SHOP_GEOMETRY.card_size().y)
		and is_equal_approx(mobile_shop.grid_left, mobile_view.position.x)
		and mobile_shop.columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
		and is_equal_approx(mobile_shop.column_step,
			(mobile_row_width - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP
				- SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
				/ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1))
		and is_equal_approx(mobile_cards_right,
			mobile_view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP)
		and is_equal_approx(mobile_track.position.x,
			mobile_view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_OFFSET)
		and is_equal_approx(ShopOverlay.TRASH_RECT.position.x,
			SHOP_GEOMETRY.trash_rect().position.x + mobile_bottom)
		and is_equal_approx(mobile_shop.bottom_offset.x, mobile_bottom)
		and mobile_columns_ok and mobile_switch_ok
		and mobile_buy_ok and mobile_drag_ok and mobile_sell_ok and mobile_scroll_ok,
		"vue %s, cartes %s / pas %.2f / %d colonnes, 6e %s, VENDRE %s, bas %.2f, colonnes %s/%s, interactions %s/%s/%s/%s" % [
			mobile_view, mobile_card, mobile_shop.column_step, mobile_shop.columns,
			mobile_sixth_premium, ShopOverlay.TRASH_RECT, mobile_bottom,
			str(mobile_columns_ok), str(mobile_switch_ok), str(mobile_buy_ok),
			str(mobile_drag_ok), str(mobile_sell_ok), str(mobile_scroll_ok)])
	var notch_width := 986.6667
	var notch_panel := SHOP_GEOMETRY.wide_inventory_rect(notch_width)
	var notch_bottom := SHOP_GEOMETRY.bottom_offset(notch_width)
	_check("panneau d'information séparé du cadre VENDRE et de l'inventaire",
		SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
			<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + mobile_bottom
			> mobile_inventory.end.x
		and ShopOverlay.TRASH_RECT.position.x - mobile_bottom
			>= SHOP_GEOMETRY.trash_rect().position.x
		and SHOP_GEOMETRY.wide_inventory_slot(notch_width) < 54.0
		and SHOP_GEOMETRY.wide_inventory_slot(notch_width) >= SHOP_GEOMETRY.INVENTORY_SLOT
		and SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + notch_bottom > notch_panel.end.x,
		"panneau %s, cadre %.1f, VENDRE %s, encoche %s / %.2f" % [
			SHOP_GEOMETRY.MODULE_PANEL_RECT,
			SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT,
			ShopOverlay.TRASH_RECT, notch_panel, notch_bottom])
	mobile_shop.apply_stage_layout(Vector2(App.STAGE_SIZE))
	mobile_shop.free()
	_end()

func _test_shop_input() -> void:
	_start("shop input")
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		_check("arbre de scène disponible", false)
		_end()
		return
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	host.visible = false
	tree.root.add_child(host)
	var state := _state()
	state.crystals = 10000
	var shop := ShopOverlay.new()
	shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(shop)
	shop.set_state(state)
	var start := shop._item_rect(0).get_center()
	var target := ShopOverlay.INVENTORY_RECT.get_center()
	var before := state.get_store_modules().size()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	shop._gui_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = target
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	shop._gui_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = target
	shop._gui_input(release)
	_accept_shop(shop)
	_check("glissement souris via gui_input achète",
		state.get_store_modules().size() == before + 1)
	var after_mouse := state.get_store_modules().size()
	shop._begin_press(start)
	shop._move_pointer(target, true)
	_check("glissement actif avant sortie", shop.drag_index == 0)
	shop._notification(Control.NOTIFICATION_MOUSE_EXIT)
	_check("sortie de souris annule le glissement", shop.drag_index == -1
		and state.get_store_modules().size() == after_mouse)
	shop._begin_press(start)
	shop._move_pointer(target, true)
	shop._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("perte de focus annule le glissement", shop.drag_index == -1
		and state.get_store_modules().size() == after_mouse)
	var touch_state := _state()
	touch_state.crystals = 10000
	var touch_shop := ShopOverlay.new()
	touch_shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(touch_shop)
	touch_shop.set_state(touch_state)
	var touch_start := touch_shop._item_rect(0).get_center()
	var touch_before := touch_state.get_store_modules().size()
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = touch_start
	touch_shop._gui_input(down)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = target
	drag.relative = target - touch_start
	touch_shop._gui_input(drag)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = target
	touch_shop._gui_input(up)
	_accept_shop(touch_shop)
	_check("glissement tactile via gui_input achète",
		touch_state.get_store_modules().size() == touch_before + 1)
	var swipe_state := _state()
	swipe_state.crystals = 10000
	var swipe_shop := ShopOverlay.new()
	swipe_shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(swipe_shop)
	swipe_shop.set_state(swipe_state)
	var swipe_start := swipe_shop._item_rect(0).get_center()
	var swipe_before := swipe_state.get_store_modules().size()
	var swipe_down := InputEventScreenTouch.new()
	swipe_down.index = 0
	swipe_down.pressed = true
	swipe_down.position = swipe_start
	swipe_shop._gui_input(swipe_down)
	var swipe_drag := InputEventScreenDrag.new()
	swipe_drag.index = 0
	swipe_drag.position = swipe_start + Vector2(0, -70)
	swipe_drag.relative = Vector2(0, -70)
	swipe_shop._gui_input(swipe_drag)
	_check("glissement tactile vertical défile la boutique",
		swipe_shop._scroll_row > 0
		and swipe_state.get_store_modules().size() == swipe_before)
	var swipe_up := InputEventScreenTouch.new()
	swipe_up.index = 0
	swipe_up.pressed = false
	swipe_up.position = swipe_start + Vector2(0, -70)
	swipe_shop._gui_input(swipe_up)
	_check("le glissement tactile vertical n'achète pas",
		swipe_state.get_store_modules().size() == swipe_before)
	swipe_shop.free()
	_check("souris réactivée après le tactile", not touch_shop._touch_active)
	var touch_before_cancel := touch_state.get_store_modules().size()
	touch_shop._gui_input(down)
	touch_shop._gui_input(drag)
	touch_shop._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check("perte de focus annule aussi le tactile",
		not touch_shop._touch_active and touch_shop.drag_index == -1
		and touch_state.get_store_modules().size() == touch_before_cancel)
	var mouse_after_touch := InputEventMouseButton.new()
	mouse_after_touch.button_index = MOUSE_BUTTON_LEFT
	mouse_after_touch.pressed = true
	mouse_after_touch.position = touch_shop._item_rect(1).get_center()
	touch_shop._gui_input(mouse_after_touch)
	_check("souris utilisable après annulation tactile",
		touch_shop.selected_index == 1)
	mouse_after_touch.pressed = false
	touch_shop._gui_input(mouse_after_touch)
	# Confirmation : annulation, clavier, écart de statistiques et éclats.
	var confirm_state := _state()
	confirm_state.crystals = 10000
	var confirm_shop := ShopOverlay.new()
	confirm_shop.size = Vector2(App.STAGE_SIZE)
	host.add_child(confirm_shop)
	confirm_shop.set_state(confirm_state)
	var confirm_modules := confirm_state.modules.size()
	var confirm_crystals := confirm_state.crystals
	var confirm_point := confirm_shop._buy_rect(0).get_center()
	var confirm_price := int(confirm_shop.items[0]["price"])
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	_check("achat : confirmation ouverte avant débit",
		confirm_shop.confirm_open() and confirm_state.crystals == confirm_crystals
		and confirm_state.modules.size() == confirm_modules)
	_cancel_shop(confirm_shop)
	_check("achat : annulation sans débit",
		not confirm_shop.confirm_open() and confirm_state.crystals == confirm_crystals
		and confirm_state.modules.size() == confirm_modules)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_key(_shop_key(KEY_LEFT))
	_check("confirmation : la flèche bascule sur NON avec anneau visible",
		str(confirm_shop.get("_confirm_focus")) == "no"
		and bool(confirm_shop.get("_focus_visible")))
	confirm_shop._handle_key(_shop_key(KEY_ESCAPE))
	_check("confirmation : Échap annule", not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_key(_shop_key(KEY_ENTER))
	_check("confirmation : Entrée valide l'achat",
		not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules + 1
		and confirm_state.crystals == confirm_crystals - confirm_price)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_joypad_button(JOY_BUTTON_B)
	_check("confirmation : B annule à la manette",
		not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules + 1)
	confirm_shop._begin_press(confirm_point)
	confirm_shop._end_press(confirm_point)
	confirm_shop._handle_joypad_button(JOY_BUTTON_A)
	_check("confirmation : A valide à la manette",
		not confirm_shop.confirm_open()
		and confirm_state.modules.size() == confirm_modules + 2
		and confirm_state.crystals == confirm_crystals - confirm_price * 2)
	_check("achat : éclat de réussite actif",
		float(confirm_shop.get("_success_timer")) > 0.0)
	confirm_shop.call("_process", 0.1)
	_check("achat : éclat décroît avec le temps",
		float(confirm_shop.get("_success_timer")) < ShopOverlay.SUCCESS_FX_DURATION)
	# Fiche boutique : écart coloré face au meilleur module du même type possédé.
	var compare_state := _state()
	var compare_high: ShipModule = compare_state.add_module(10, 2, "store")
	var compare_shop := ShopOverlay.new()
	compare_shop.set_state(compare_state)
	var compare_index := -1
	for index in range(compare_shop.items.size()):
		var candidate: Dictionary = compare_shop.items[index]
		if int(candidate["type"]) == 10 and int(candidate["level"]) == 1 \
				and not bool(candidate.get("premium", false)):
			compare_index = index
			break
	var reload_delta := ""
	if compare_high != null and compare_index >= 0:
		for pair in compare_shop._shop_values(compare_shop.items[compare_index]):
			if str(pair[0]) == DataStore.get_text("UI_SHOP_STAT_RELOAD", "default") \
					and pair.size() > 2:
				reload_delta = str(pair[2])
	_check("fiche boutique : écart de recharge face au niveau possédé",
		compare_high != null and reload_delta.begins_with("("), reload_delta)
	var same_state := _state()
	compare_shop.set_state(same_state)
	var same_index := -1
	for index in range(compare_shop.items.size()):
		var same_candidate: Dictionary = compare_shop.items[index]
		if int(same_candidate["type"]) == 10 and int(same_candidate["level"]) == 1 \
				and not bool(same_candidate.get("premium", false)):
			same_index = index
			break
	var same_has_delta := false
	if same_index >= 0:
		for pair in compare_shop._shop_values(compare_shop.items[same_index]):
			if pair.size() > 2:
				same_has_delta = true
	_check("fiche boutique : aucun écart quand le niveau possédé est identique",
		same_index >= 0 and not same_has_delta)
	compare_shop.free()
	confirm_shop.free()
	tree.root.remove_child(host)
	host.free()
	_end()

func _test_shop_sell() -> void:
	_start("shop sell")
	var state := _state()
	state.crystals = 100
	var shop := ShopOverlay.new()
	shop.set_state(state)
	var visible := shop._inventory_visible_modules()
	if visible.is_empty():
		_check("module à vendre disponible", false)
		shop.free()
		_end()
		return
	var module: ShipModule = visible[0]
	var refund := ProgressRules.sell_price(module.price)
	var total_before := state.modules.size()
	var crystals_before := state.crystals
	var start := shop._inventory_slot_center(0)
	var target := ShopOverlay.TRASH_RECT.get_center()
	shop._begin_press(start)
	shop._end_press(start)
	_check("un clic dans l'inventaire ne vend pas",
		state.modules.size() == total_before and state.crystals == crystals_before)
	shop._begin_press(start)
	_check("module d'inventaire décrit pour la vente",
		shop._focus_inventory_module() == module)
	_check("revente annoncée dès la sélection",
		int(shop.trash_preview().get("refund", -1)) == refund)
	shop._end_press(start)
	shop._begin_press(start)
	shop._move_pointer(Vector2(300, 120), true)
	shop._end_press(Vector2(300, 120))
	_check("un dépôt hors de l'encart ne vend pas",
		state.modules.size() == total_before and state.crystals == crystals_before
		and shop.status == DataStore.get_text("UI_SHOP_DROP_IN_SELL", "default"))
	shop._begin_press(start)
	shop._move_pointer(target, true)
	_check("glissement d'un module possédé actif",
		shop._inventory_drag_id == module.id)
	shop._end_press(target)
	_check("vente : confirmation demandée avant débit",
		shop.confirm_open() and state.modules.size() == total_before)
	_cancel_shop(shop)
	_check("vente : annulation sans débit ni gain",
		not shop.confirm_open() and state.modules.size() == total_before
		and state.crystals == crystals_before)
	shop._begin_press(start)
	shop._move_pointer(target, true)
	shop._end_press(target)
	_accept_shop(shop)
	_check("vente par glissement dans l'encart",
		state.modules.size() == total_before - 1
		and state.crystals == crystals_before + refund)
	_check("statut de revente affiché",
		shop.status == DataStore.get_text("UI_SHOP_SOLD", "default") % refund)
	var vital: ShipModule = state.get_ship_modules()[0]
	var vital_preview := shop._sell_preview(vital.id)
	_check("module vital non vendable",
		not bool(vital_preview.get("ok", true))
		and str(vital_preview.get("code", "")) in ["no_cabin", "no_fuel", "no_capacity"])
	var localized_validation := DataStore.validation_reason({"code": "no_cabin"}) \
		== DataStore.get_text("UI_SHOP_ERR_NO_CABIN", "default") \
		and DataStore.validation_reason({"code": "no_fuel"}) \
		== DataStore.get_text("UI_SHOP_ERR_NO_FUEL", "default") \
		and DataStore.validation_reason({"code": "no_capacity"}) \
		== DataStore.get_text("UI_SHOP_ERR_NO_CAPACITY", "default") \
		and DataStore.validation_reason({"code": "inconnu"}) \
		== DataStore.get_text("UI_SHOP_ERR_INVALID_SHIP", "default")
	_check("validation vaisseau : raisons localisées par code", localized_validation)
	shop._inventory_selected_id = vital.id
	shop.selected_index = -1
	var vital_hint := shop._inventory_hint(vital)
	_check("module vital : pas d'invitation à vendre",
		vital_hint == str(vital_preview.get("reason", "")), vital_hint)
	_check("module équipé : aperçu de vente absent de la boutique",
		shop.trash_preview().is_empty())
	shop._inventory_selected_id = ""
	shop.free()
	var target_state := _state()
	target_state.crystals = 10000
	var target_shop := ShopOverlay.new()
	target_shop.set_state(target_state)
	var target_before := target_state.get_store_modules().size()
	var target_start := target_shop._item_rect(0).get_center()
	target_shop._begin_press(target_start)
	target_shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
	target_shop._end_press(ShopOverlay.TRASH_RECT.get_center())
	_check("une carte de boutique déposée sur VENDRE n'achète pas",
		target_state.get_store_modules().size() == target_before
		and target_shop.status == DataStore.get_text("UI_SHOP_DROP_IN_INVENTORY", "default"))
	target_shop.free()
	var click_state := _state()
	click_state.crystals = 10000
	var click_shop := ShopOverlay.new()
	click_shop.set_state(click_state)
	var click_modules := click_state.modules.size()
	var click_crystals := click_state.crystals
	var click_price := int(click_shop.items[0]["price"])
	var click_point := click_shop._buy_rect(0).get_center()
	click_shop._begin_press(click_point)
	click_shop._end_press(click_point)
	_check("bouton ACHETER : confirmation avant achat",
		click_shop.confirm_open() and click_state.modules.size() == click_modules)
	_accept_shop(click_shop)
	_check("bouton ACHETER : achat au relâchement",
		click_state.modules.size() == click_modules + 1
		and click_state.crystals == click_crystals - click_price)
	var click_modules_after := click_state.modules.size()
	click_shop._begin_press(click_shop._buy_rect(0).get_center())
	click_shop._move_pointer(Vector2(600, 200), true)
	click_shop._end_press(Vector2(600, 200))
	_check("un glissement depuis ACHETER n'achète pas",
		click_state.modules.size() == click_modules_after)
	click_shop.free()
	var premium_state := _state()
	var premium_shop := ShopOverlay.new()
	premium_shop.set_state(premium_state)
	var premium_item: Dictionary = {}
	for item in premium_shop.items:
		if bool(item["premium"]):
			premium_item = item
			break
	var premium_module: ShipModule = premium_state.add_module(
		int(premium_item.get("type", -1)), int(premium_item.get("level", 1)), "store")
	_check("module premium de test ajouté", premium_module != null)
	if premium_module != null:
		premium_shop.set_state(premium_state)
		var premium_visible := premium_shop._inventory_visible_modules()
		var premium_slot := -1
		for index in range(premium_visible.size()):
			if premium_visible[index].id == premium_module.id:
				premium_slot = index
				break
		var premium_before := premium_state.modules.size()
		if premium_slot >= 0:
			premium_shop._begin_press(premium_shop._inventory_slot_center(premium_slot))
			premium_shop._move_pointer(ShopOverlay.TRASH_RECT.get_center(), true)
			premium_shop._end_press(ShopOverlay.TRASH_RECT.get_center())
		_check("module premium non vendable",
			premium_state.modules.size() == premium_before
			and premium_shop.status == DataStore.get_text("UI_SHOP_ERR_PREMIUM", "default"))
	premium_shop.free()
	var equipped_state := _state()
	var equipped_shop := ShopOverlay.new()
	var equipped_module: ShipModule = null
	for cell in [Vector2i(3, 3), Vector2i(4, 1), Vector2i(3, 2), Vector2i(5, 2)]:
		equipped_module = equipped_state.add_module(10, 1, "ship", cell)
		if equipped_module != null:
			break
	_check("module équipé de test ajouté", equipped_module != null)
	if equipped_module != null:
		equipped_shop.set_state(equipped_state)
		var equipped_visible := equipped_shop._inventory_visible_modules()
		var equipped_slot := -1
		var equipped_store_only: bool = equipped_visible.size() \
			== equipped_state.get_store_modules().size()
		for index in range(equipped_visible.size()):
			var visible_module := equipped_visible[index] as ShipModule
			equipped_store_only = equipped_store_only \
				and visible_module != null and visible_module.location == "store"
			if visible_module != null and visible_module.id == equipped_module.id:
				equipped_slot = index
		var equipped_before := equipped_state.modules.size()
		_check("module équipé absent de l'inventaire de la boutique",
			equipped_slot == -1 and equipped_store_only
			and equipped_state.modules.size() == equipped_before
			and equipped_state.get_module(equipped_module.id) == equipped_module
			and equipped_state.sell_preview(equipped_module.id).get("ok", false))
	equipped_shop.free()
	var touch_state := _state()
	var touch_shop := ShopOverlay.new()
	touch_shop.set_state(touch_state)
	var touch_module: ShipModule = touch_shop._inventory_visible_modules()[0]
	var touch_before := touch_state.modules.size()
	var touch_start := touch_shop._inventory_slot_center(0)
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = touch_start
	touch_shop._gui_input(touch_down)
	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 0
	touch_drag.position = ShopOverlay.TRASH_RECT.get_center()
	touch_drag.relative = touch_drag.position - touch_start
	touch_shop._gui_input(touch_drag)
	_check("glissement tactile vers VENDRE actif",
		touch_shop._inventory_drag_id == touch_module.id)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = ShopOverlay.TRASH_RECT.get_center()
	touch_shop._gui_input(touch_up)
	_accept_shop(touch_shop)
	_check("vente tactile dans l'encart", touch_state.modules.size() == touch_before - 1)
	touch_shop.free()
	# Inventaire vide : seuls les modules du vaisseau existent, aucun n'est
	# affiché, l'aide invite à acheter et le dépôt d'une carte fonctionne.
	var empty_state := _state()
	for stored_value in empty_state.get_store_modules():
		empty_state.sell_module((stored_value as ShipModule).id)
	empty_state.crystals = 10000
	var empty_shop := ShopOverlay.new()
	empty_shop.set_state(empty_state)
	var empty_hint_probe := InventoryDrawProbe.new()
	SHOP_SKIN.draw_inventory_hint(empty_hint_probe, null, "", "", empty_state)
	var empty_hint_found := false
	for entry in empty_hint_probe.strings:
		if str((entry as Dictionary).get("text", "")) \
				== DataStore.get_text("UI_SHOP_BUY_OR_DRAG", "default"):
			empty_hint_found = true
	var ship_module: ShipModule = empty_state.get_ship_modules()[0]
	empty_shop._inventory_selected_id = ship_module.id
	_check("inventaire vide : aucun module du vaisseau affiché ni sélectionnable",
		empty_state.get_store_modules().is_empty()
		and empty_state.get_ship_modules().size() == 3
		and empty_shop._inventory_modules().is_empty()
		and empty_shop._inventory_visible_modules().is_empty()
		and empty_shop._inventory_max_scroll_row() == 0
		and empty_hint_found
		and empty_shop._focus_inventory_module() == null
		and empty_shop.trash_preview().is_empty())
	var empty_item_index := -1
	for index in range(empty_shop.items.size()):
		var candidate: Dictionary = empty_shop.items[index]
		if empty_shop._item_visible(candidate) \
				and not bool(candidate.get("premium", false)) \
				and empty_state.crystals >= int(candidate.get("price", 0)):
			empty_item_index = index
			break
	var empty_crystals := empty_state.crystals
	var empty_bought := false
	if empty_item_index >= 0:
		var empty_start := empty_shop._item_rect(empty_item_index).get_center()
		var empty_target := ShopOverlay.INVENTORY_RECT.get_center()
		empty_shop._begin_press(empty_start)
		empty_shop._move_pointer(empty_target, true)
		empty_shop._end_press(empty_target)
		_accept_shop(empty_shop)
		var empty_store := empty_state.get_store_modules()
		var empty_visible := empty_shop._inventory_visible_modules()
		empty_bought = empty_store.size() == 1 and empty_visible.size() == 1 \
			and empty_visible[0].id == (empty_store[0] as ShipModule).id \
			and empty_visible[0].location == "store" \
			and empty_state.crystals < empty_crystals
	_check("achat par glissement dans un inventaire vide", empty_bought)
	empty_shop.free()
	_end()

func _test_shop_scene_input() -> void:
	_start("shop scene input")
	UxState.reset_memory()
	var tree := Engine.get_main_loop() as SceneTree
	var packed := load("res://scenes/shop.tscn") as PackedScene
	if tree == null or packed == null:
		_check("scène boutique disponible", false)
		_end()
		return
	var host := Control.new()
	host.size = Vector2(App.STAGE_SIZE)
	var old_window_size := tree.root.size
	tree.root.size = Vector2i(App.STAGE_SIZE)
	var parent: Node = tree.current_scene if tree.current_scene != null \
		else (tree.root.get_child(0) if tree.root.get_child_count() > 0 else tree.root)
	parent.add_child(host)
	var screen := packed.instantiate() as Control
	host.add_child(screen)
	if screen.get("overlay") == null:
		## `_ready` peut être différé d'une frame hors d'une scène principale :
		## construire explicitement le décor et la couche interactive.
		screen.call("_build")
		screen.call("_layout_stage")
	parent.move_child(host, parent.get_child_count() - 1)
	var state := _state()
	state.crystals = 10000
	screen.call("setup", {"renderMode": true, "state": state})
	# Le glissement réel doit aussi mémoriser le module acheté comme vu.
	screen.set("_render_mode", false)
	screen.set("_save_path", "user://step10_shop_test.json")
	var overlay := screen.get("overlay") as ShopOverlay
	var stage := screen.get("_stage") as Control
	if overlay == null or stage == null:
		_check("overlay boutique disponible", false)
		parent.remove_child(host)
		host.free()
		tree.root.size = old_window_size
		_end()
		return
	_check("scène boutique à l'échelle 1", stage.scale.is_equal_approx(Vector2.ONE)
		and stage.position.is_equal_approx(Vector2.ZERO))
	# La scène écrase `Data/ui/shop.json` via `sync_shop_layout` : un nœud
	# déplacé à la main ne doit pas pouvoir désaligner les zones cliquables.
	var layout := screen.get_node_or_null("shopLayout")
	var expected_rects := {
		"CLOSE_RECT": SHOP_GEOMETRY.close_rect(),
		"SHOP_VIEW_RECT": SHOP_GEOMETRY.shop_view_rect(),
		"PREVIOUS_RECT": SHOP_GEOMETRY.previous_rect(),
		"NEXT_RECT": SHOP_GEOMETRY.next_rect(),
		"SCROLL_TRACK_RECT": SHOP_GEOMETRY.scroll_track_rect(),
		"INVENTORY_RECT": SHOP_GEOMETRY.inventory_rect(),
		"INVENTORY_PREV_RECT": SHOP_GEOMETRY.inventory_prev_rect(),
		"INVENTORY_NEXT_RECT": SHOP_GEOMETRY.inventory_next_rect(),
		"TRASH_RECT": SHOP_GEOMETRY.trash_rect(),
		"CARD_SIZE": Rect2(SHOP_GEOMETRY.card_size(), SHOP_GEOMETRY.card_size()),
	}
	var scene_mismatches: Array = []
	var matched_rects := 0
	if layout != null:
		for child in layout.get_children():
			var control := child as Control
			if control == null:
				continue
			var key := String(control.name)
			if not expected_rects.has(key):
				continue
			matched_rects += 1
			var actual := Rect2(control.position, control.size)
			if not actual.is_equal_approx(expected_rects[key]):
				scene_mismatches.append("%s=%s" % [key, actual])
	_check("rectangles de shopLayout alignés sur Data/ui/shop.json",
		layout != null and matched_rects == expected_rects.size()
		and scene_mismatches.is_empty(), ", ".join(scene_mismatches))
	var last_slot_rect := overlay._inventory_slot_rect(
		SHOP_GEOMETRY.INVENTORY_COLUMNS * SHOP_GEOMETRY.INVENTORY_VISIBLE_ROWS - 1)
	_check("flèches d'inventaire sous la dernière rangée dans la scène",
		overlay.INVENTORY_PREV_RECT.position.y >= last_slot_rect.end.y
		and overlay.INVENTORY_NEXT_RECT.position.y >= last_slot_rect.end.y
		and overlay.INVENTORY_PREV_RECT.end.y < SHOP_GEOMETRY.inventory_rect().end.y,
		"flèches %s / %s, dernière case %s" % [overlay.INVENTORY_PREV_RECT,
			overlay.INVENTORY_NEXT_RECT, last_slot_rect])
	var start := overlay._item_rect(0).get_center()
	var target := ShopOverlay.INVENTORY_RECT.get_center()
	var before := state.get_store_modules().size()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	tree.root.push_input(press, true)
	_check("pression transmise à la boutique", overlay.selected_index == 0)
	var motion := InputEventMouseMotion.new()
	motion.position = target
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	tree.root.push_input(motion, true)
	_check("glissement transmis à la boutique", overlay.drag_index == 0)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = target
	tree.root.push_input(release, true)
	_check("glissement réel : confirmation demandée",
		overlay.confirm_open() and state.get_store_modules().size() == before)
	var confirm_yes: Vector2 = overlay.confirm_yes_rect().get_center()
	var confirm_press := InputEventMouseButton.new()
	confirm_press.button_index = MOUSE_BUTTON_LEFT
	confirm_press.pressed = true
	confirm_press.position = confirm_yes
	tree.root.push_input(confirm_press, true)
	var confirm_release := InputEventMouseButton.new()
	confirm_release.button_index = MOUSE_BUTTON_LEFT
	confirm_release.pressed = false
	confirm_release.position = confirm_yes
	tree.root.push_input(confirm_release, true)
	_check("glissement réel dans ShopScreen achète",
		state.get_store_modules().size() == before + 1)
	var bought: ShipModule = state.get_store_modules()[state.get_store_modules().size() - 1]
	var inventory := overlay._inventory_modules()
	var bought_slot := inventory.find(bought)
	_check("module acheté visible dans l'inventaire de la scène",
		bought_slot >= 0 and UxState.is_shop_seen(bought.type_id, bought.level))
	if bought_slot >= 0:
		var crystals_after_buy := state.crystals
		var sell_start := overlay._inventory_slot_center(bought_slot)
		var sell_target := ShopOverlay.TRASH_RECT.get_center()
		var sell_press := InputEventMouseButton.new()
		sell_press.button_index = MOUSE_BUTTON_LEFT
		sell_press.pressed = true
		sell_press.position = sell_start
		tree.root.push_input(sell_press, true)
		var sell_motion := InputEventMouseMotion.new()
		sell_motion.position = sell_target
		sell_motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		tree.root.push_input(sell_motion, true)
		var sell_release := InputEventMouseButton.new()
		sell_release.button_index = MOUSE_BUTTON_LEFT
		sell_release.pressed = false
		sell_release.position = sell_target
		tree.root.push_input(sell_release, true)
		_check("vente réelle : confirmation demandée",
			overlay.confirm_open() and state.get_store_modules().size() == before + 1)
		var sell_confirm_yes: Vector2 = overlay.confirm_yes_rect().get_center()
		sell_press.position = sell_confirm_yes
		tree.root.push_input(sell_press, true)
		sell_release.position = sell_confirm_yes
		tree.root.push_input(sell_release, true)
		_check("glissement réel dans ShopScreen vend",
			state.get_store_modules().size() == before
			and state.crystals > crystals_after_buy)
	parent.remove_child(host)
	host.free()
	tree.root.size = old_window_size
	if FileAccess.file_exists("user://step10_shop_test.json"):
		DirAccess.remove_absolute(App.absolute_path("user://step10_shop_test.json"))
	_end()
