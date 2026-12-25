extends RefCounted
## Dessin de la boutique : tout le `draw_*` du shop, en méthodes statiques.
##
## Ce module ne garde AUCUN état : chaque méthode reçoit en paramètre ce
## qu'elle doit dessiner et le `CanvasItem` sur lequel dessiner. Deux points
## qui ne se déduisent pas du motif général :
##
##   1. La boutique ne dessine PAS sur un `Control` mais sur des `ShopLayer`
##      (des `Control` créés dans `_build_layers()`), et le parent a
##      `clip_contents = true`. Le skin reçoit donc un `CanvasItem`, pas un
##      `Control` — `draw_rect`, `draw_string` et `draw_line` existent sur les
##      deux, donc les signatures restent identiques.
##   2. Les méthodes qui lisaient `self` (`_draw_inventory`, `_draw_trash`)
##      dessinaient sur l'overlay ; elles prennent maintenant le canvas en
##      premier paramètre, comme les autres.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK.

const GEOMETRY := preload("res://scripts/shop/shop_geometry.gd")
const FX := preload("res://scripts/ui/screen_fx.gd")
const GROUP_KEYS := {
	"WEAPONS": "UI_SHOP_GROUP_WEAPONS",
	"SERVICES": "UI_SHOP_GROUP_SERVICES",
	"PREMIUM": "UI_SHOP_GROUP_PREMIUM",
}


static func _t(key: String) -> String:
	return DataStore.get_text(key, "default")

# --- Texte -------------------------------------------------------------------

static func text(canvas, position: Vector2, value: String, size: int,
		color: Color, width: float = -1.0,
		alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	canvas.draw_string(HangarAssets.font(), position, value, alignment, width, size,
		color)


static func _fit_text(value: String, size: int, width: float) -> String:
	## Tronque proprement un libellé qui dépasse la largeur disponible.
	var font := HangarAssets.font()
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
		return value
	var ellipsis := "..."
	var trimmed := value
	while trimmed.length() > 0:
		trimmed = trimmed.left(trimmed.length() - 1)
		if font.get_string_size(trimmed.strip_edges() + ellipsis,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width:
			return trimmed.strip_edges() + ellipsis
	return ellipsis


# --- Bandeau du haut --------------------------------------------------------

static func draw_header(canvas, crystals: int,
		offset: Vector2 = Vector2.ZERO, draw_title: bool = true) -> void:
	## En mobile large, le titre SHOP est dessiné dans le panneau d'inventaire
	## cadré (`draw_inventory`) : `draw_title` est alors faux.
	if draw_title:
		text(canvas, Vector2(12, 22), _t("UI_SHOP_TITLE"), 10, GEOMETRY.COLOR_TITLE, 120)
	var card := Rect2(Vector2(684, 7) + offset, Vector2(126, 32))
	canvas.draw_rect(card, GEOMETRY.COLOR_CARD)
	canvas.draw_rect(card, GEOMETRY.COLOR_BORDER, false, 1.0)
	canvas.draw_rect(Rect2(card.position, Vector2(2, 32)), GEOMETRY.COLOR_ACCENT)
	draw_gem(canvas, card.position + Vector2(16, 16), 5.0, GEOMETRY.COLOR_ACCENT)
	text(canvas, GEOMETRY.CRYSTAL_COUNTER_TEXT_POSITION + offset, str(crystals), 13,
		Color(1.0, 0.9, 0.62, 0.95), GEOMETRY.CRYSTAL_COUNTER_TEXT_WIDTH,
		HORIZONTAL_ALIGNMENT_RIGHT)


# --- Contrôles de défilement ------------------------------------------------

static func draw_scroll_controls(canvas, mouse_position: Vector2,
		scroll_row: int, max_row: int,
		previous_rect: Rect2 = Rect2(), next_rect: Rect2 = Rect2()) -> void:
	var prev := previous_rect if previous_rect.size.x > 0.0 else GEOMETRY.previous_rect()
	var next := next_rect if next_rect.size.x > 0.0 else GEOMETRY.next_rect()
	for control in [[prev, "<", scroll_row > 0],
			[next, ">", scroll_row < max_row]]:
		var rect: Rect2 = control[0]
		var enabled: bool = control[2]
		var hovered := rect.has_point(mouse_position)
		var fill := Color(0.05, 0.1, 0.13, 0.94)
		var edge := Color(0.3, 0.8, 0.72, 0.6 if enabled else 0.2)
		if hovered and enabled:
			fill = Color(0.08, 0.16, 0.19, 0.98)
			edge = Color(0.4, 0.95, 0.85, 0.95)
		canvas.draw_rect(rect, fill, true)
		canvas.draw_rect(rect, edge, false, 1.0)
		text(canvas, rect.position + Vector2(0, 13), str(control[1]), 9,
			Color(0.8, 0.95, 0.9, 0.95 if enabled else 0.3), rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)


static func scroll_track_hit_rect(track_rect: Rect2 = Rect2()) -> Rect2:
	var track := track_rect if track_rect.size.x > 0.0 else GEOMETRY.scroll_track_rect()
	return track.grow(6.0)


static func scroll_thumb_rect(scroll_offset: float, max_scroll_px: float,
		track_rect: Rect2 = Rect2(), view_rect: Rect2 = Rect2()) -> Rect2:
	var track := track_rect if track_rect.size.x > 0.0 else GEOMETRY.scroll_track_rect()
	var view := view_rect if view_rect.size.x > 0.0 else GEOMETRY.shop_view_rect()
	var height := maxf(28.0, track.size.y * view.size.y / 400.0)
	var ratio := clampf(scroll_offset / maxf(1.0, max_scroll_px), 0.0, 1.0)
	var y := track.position.y + ratio * (track.size.y - height)
	return Rect2(track.position.x, y, track.size.x, height)


static func draw_scroll_track(canvas, mouse_position: Vector2,
		scroll_offset: float, max_scroll_px: float,
		track_rect: Rect2 = Rect2(), view_rect: Rect2 = Rect2()) -> void:
	var track := track_rect if track_rect.size.x > 0.0 else GEOMETRY.scroll_track_rect()
	var view := view_rect if view_rect.size.x > 0.0 else GEOMETRY.shop_view_rect()
	canvas.draw_rect(track, Color(0.02, 0.05, 0.07, 0.8), true)
	var hot := scroll_track_hit_rect(track).has_point(mouse_position)
	var thumb := scroll_thumb_rect(scroll_offset, max_scroll_px, track, view)
	canvas.draw_rect(thumb, Color(0.16, 0.4, 0.44, 0.95 if hot else 0.8), true)
	canvas.draw_rect(thumb, Color(0.35, 0.85, 0.78, 0.9), false, 1.0)


# --- Grille des cartes ------------------------------------------------------

static func paint_shop(canvas, headers: Array, items: Array,
		view_rect: Rect2, card_size: Vector2, scroll: float, mouse_position: Vector2,
		selected_index: int, drag_active: bool, inventory_drag_id: String,
		visible_predicate: Callable, item_rect: Callable, has_more_below: bool,
		art_painter: Callable, columns: int, grid_left: float = -1.0,
		column_step: float = -1.0, success_index: int = -1,
		success_timer: float = 0.0, crystals: int = -1) -> void:
	## `visible_predicate(item) -> bool` et `item_rect(index) -> Rect2` restent
	## dans l'overlay : ils dépendent de la mise en page courante, pas du dessin.
	for value in headers:
		var header: Dictionary = value
		var y := float(header["y"]) - scroll
		if y < -GEOMETRY.GROUP_HEADER_HEIGHT or y > view_rect.size.y:
			continue
		paint_group_header(canvas, str(header["group"]), y, view_rect,
			columns, grid_left, column_step, card_size.x)
	for index in range(items.size()):
		var item: Dictionary = items[index]
		if not bool(visible_predicate.call(item)):
			continue
		var local: Vector2 = (item_rect.call(index) as Rect2).position - view_rect.position
		var hovered := view_rect.has_point(mouse_position) \
			and (item_rect.call(index) as Rect2).has_point(mouse_position) \
			and not drag_active and inventory_drag_id.is_empty()
		paint_card(canvas, item, Rect2(local, card_size), index == selected_index,
			hovered, view_rect, card_size, mouse_position, 1.0, art_painter,
			success_index, success_timer, crystals)
	# Un dégradé au bas de la fenêtre signale la suite : la rangée suivante est
	# volontairement coupée, comme dans une liste défilante, mais sans arête nette.
	# En bas de liste, il disparaît pour ne pas assombrir le dernier bouton.
	if has_more_below:
		for step in range(22):
			var alpha := 0.02 + 0.045 * step
			canvas.draw_rect(Rect2(0.0, view_rect.size.y - 44.0 + step * 2.0,
				view_rect.size.x - GEOMETRY.SHOP_WIDE_TRACK_STRIP, 2.0),
				Color(0.01, 0.025, 0.045, alpha), true)


static func paint_group_header(canvas, group: String, y: float,
		view_rect: Rect2, columns: int, grid_left: float = -1.0,
		column_step: float = -1.0, card_width: float = -1.0) -> void:
	var baseline := y + 15.0
	var base_card := GEOMETRY.card_size()
	var left := GEOMETRY.GRID_LEFT if grid_left < 0.0 else grid_left
	var step := GEOMETRY.COLUMN_STEP if column_step < 0.0 else column_step
	var width_card := base_card.x if card_width < 0.0 else card_width
	var center := left + float(columns - 1) * 0.5 * step \
		+ width_card / 2.0 - view_rect.position.x
	var width := 150.0
	var label := group
	if GROUP_KEYS.has(group):
		label = _t(str(GROUP_KEYS[group]))
	text(canvas, Vector2(center - width / 2.0, baseline), label, 13,
		Color(0.58, 0.88, 0.9, 0.95), width, HORIZONTAL_ALIGNMENT_CENTER)
	var label_width := HangarAssets.font().get_string_size(label,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var gap := label_width / 2.0 + 12.0
	var left_start := left - view_rect.position.x
	var right_end := left + float(columns - 1) * step + width_card \
		- view_rect.position.x
	canvas.draw_line(Vector2(left_start, baseline - 5.0),
		Vector2(center - gap, baseline - 5.0), Color(0.12, 0.3, 0.34, 0.75), 1.0)
	canvas.draw_line(Vector2(center + gap, baseline - 5.0),
		Vector2(right_end, baseline - 5.0), Color(0.12, 0.3, 0.34, 0.75), 1.0)


static func paint_card(canvas, item: Dictionary, rect: Rect2,
		selected: bool, hovered: bool, view_rect: Rect2, card_size: Vector2,
		mouse_position: Vector2, alpha: float, art_painter: Callable,
		success_index: int = -1, success_timer: float = 0.0,
		crystals: int = -1) -> void:
	var premium := bool(item.get("premium", false))
	var price := int(item.get("price", 0))
	## Sans solde transmis (-1), l'ancien rendu neutre est conservé pour les
	## appelants de test ; la boutique passe le solde réel en cristaux.
	var affordable := premium or crystals < 0 or crystals >= price
	var buy_rect := Rect2(rect.position + Vector2(0, GEOMETRY.BUY_TOP),
		Vector2(rect.size.x, GEOMETRY.BUY_HEIGHT))
	var buy_hovered := hovered and buy_rect.has_point(mouse_position - view_rect.position)

	canvas.draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size),
		Color(0, 0, 0, 0.3 * alpha), true)
	canvas.draw_rect(rect, Color(GEOMETRY.COLOR_CARD.r, GEOMETRY.COLOR_CARD.g,
		GEOMETRY.COLOR_CARD.b, GEOMETRY.COLOR_CARD.a * alpha), true)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, GEOMETRY.TILE_HEIGHT)),
		Color(GEOMETRY.COLOR_TILE.r, GEOMETRY.COLOR_TILE.g, GEOMETRY.COLOR_TILE.b,
			GEOMETRY.COLOR_TILE.a * alpha), true)
	canvas.draw_line(rect.position + Vector2(1, 1),
		rect.position + Vector2(rect.size.x - 1, 1), Color(1, 1, 1, 0.05 * alpha), 1.0)

	var index := int(item.get("index", -1))
	var art: ShipModule = item.get("art") as ShipModule
	if art_painter.is_valid():
		# Aperçu contenu dans la vignette (sous la pastille de niveau, au-dessus
		# du nom) : les canons et têtes de laser ne dépassent plus de la carte.
		var at := rect.position + Vector2(rect.size.x / 2.0, GEOMETRY.CARD_ART_CENTER_Y)
		var pulse := 0.0
		if art != null and index == success_index and success_timer > 0.0:
			var progress := clampf(1.0 - success_timer / 0.7, 0.0, 1.0)
			pulse = sin(PI * progress)
			var hue := HangarAssets.EQUIPMENT.color(art.type_id,art.level)
			canvas.draw_circle(at, 15.0+9.0*pulse, Color(hue,0.22*pulse))
		art_painter.call(canvas, art, at, GEOMETRY.CARD_ART_SCALE*(1.0+0.12*pulse), alpha)
	if premium:
		canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)),
			Color(0.85, 0.7, 0.35, 0.8 * alpha), true)

	# Nom du module : dégradé au bas de la vignette, pour ne pas trancher l'art.
	for step in range(4):
		canvas.draw_rect(Rect2(rect.position + Vector2(0, GEOMETRY.TILE_HEIGHT - 15.0 + step * 4.0),
			Vector2(rect.size.x, 4.0)),
			Color(0.015, 0.04, 0.06, (0.35 + 0.17 * step) * alpha), true)
	var name_text := str(item.get("shortName", "")).to_upper()
	var name_width := rect.size.x - 4.0
	var name_size := 7
	while name_size > 5 and HangarAssets.font().get_string_size(name_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > name_width:
		name_size -= 1
	text(canvas, rect.position + Vector2(2, GEOMETRY.TILE_HEIGHT - 4.0),
		name_text, name_size,
		Color(0.78, 0.9, 0.97, 0.95 * alpha), name_width,
		HORIZONTAL_ALIGNMENT_CENTER)

	# Niveau, en pastille localisée sur la vignette (largeur adaptée au libellé).
	var level_text := _t("UI_SHOP_LEVEL_SHORT") % int(item.get("level", 1))
	var level_width := maxf(21.0, HangarAssets.font().get_string_size(level_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 8.0)
	level_width = minf(level_width, rect.size.x - 6.0)
	var level_rect := Rect2(rect.position + Vector2(3, 3), Vector2(level_width, 11))
	canvas.draw_rect(level_rect, Color(0.02, 0.06, 0.09, 0.82 * alpha), true)
	canvas.draw_rect(level_rect, Color(0.18, 0.45, 0.45, 0.7 * alpha), false, 1.0)
	text(canvas, rect.position + Vector2(3, 12), level_text,
		8, Color(0.6, 0.92, 0.86, 0.95 * alpha), level_width,
		HORIZONTAL_ALIGNMENT_CENTER)

	# Prix, sur le bandeau du bas.
	var price_rect := Rect2(rect.position + Vector2(0, GEOMETRY.PRICE_TOP),
		Vector2(rect.size.x, GEOMETRY.PRICE_HEIGHT))
	canvas.draw_rect(price_rect, Color(0.02, 0.05, 0.08, 0.95 * alpha), true)
	canvas.draw_line(price_rect.position, price_rect.position + Vector2(rect.size.x, 0),
		Color(0.14, 0.3, 0.35, 0.8 * alpha), 1.0)
	if premium:
		text(canvas, price_rect.position + Vector2(0, 11), "$", 9,
			Color(GEOMETRY.COLOR_GOLD.r, GEOMETRY.COLOR_GOLD.g, GEOMETRY.COLOR_GOLD.b,
				alpha), rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		draw_gem(canvas, price_rect.position + Vector2(10, 7.5), 3.6,
			Color(0.45, 0.86, 1.0, alpha))
		text(canvas, price_rect.position + Vector2(16, 11), str(price), 9,
			Color(1.0, 0.87, 0.6, alpha), price_rect.size.x - 16.0)

	# Bouton d'achat.
	var fill := Color(0.06, 0.2, 0.16, 0.95 * alpha)
	var edge := Color(0.25, 0.83, 0.6, 0.9 * alpha)
	var label := _t("UI_SHOP_BUY")
	var label_color := Color(0.74, 1.0, 0.89, alpha)
	if premium:
		fill = Color(0.18, 0.15, 0.08, 0.95 * alpha)
		edge = Color(0.62, 0.51, 0.26, 0.9 * alpha)
		label = _t("UI_SHOP_GROUP_PREMIUM")
		label_color = Color(0.95, 0.83, 0.55, alpha)
	elif buy_hovered and affordable:
		fill = Color(0.08, 0.3, 0.23, 0.98 * alpha)
		edge = Color(0.36, 0.96, 0.73, alpha)
	elif not affordable:
		fill = Color(0.08, 0.11, 0.14, 0.92 * alpha)
		edge = Color(0.2, 0.27, 0.31, 0.9 * alpha)
		label_color = Color(0.44, 0.53, 0.6, alpha)
		if buy_hovered:
			fill = Color(0.12, 0.16, 0.2, 0.95 * alpha)
	canvas.draw_rect(buy_rect, fill, true)
	canvas.draw_rect(buy_rect, edge, false, 1.0)
	text(canvas, buy_rect.position + Vector2(0, 16), label, 8, label_color,
		buy_rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	var border := Color(GEOMETRY.COLOR_BORDER.r, GEOMETRY.COLOR_BORDER.g,
		GEOMETRY.COLOR_BORDER.b, GEOMETRY.COLOR_BORDER.a * alpha)
	if selected:
		border = Color(GEOMETRY.COLOR_ACCENT.r, GEOMETRY.COLOR_ACCENT.g,
			GEOMETRY.COLOR_ACCENT.b, alpha)
	elif hovered:
		border = Color(0.3, 0.62, 0.68, 0.95 * alpha)
	canvas.draw_rect(rect, border, false, 1.5 if selected else 1.0)

	if index == success_index and success_timer > 0.0:
		canvas.draw_rect(rect, Color(0.45, 1.0, 0.7, success_timer * 0.5), true)


static func draw_gem(canvas, center: Vector2, radius: float,
		color: Color) -> void:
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


# --- Calque de glissement ---------------------------------------------------

static func paint_overlay(canvas, drag_painter: Callable,
		toast_painter: Callable, focus_painter: Callable = Callable(),
		fx_painter: Callable = Callable(), confirm_painter: Callable = Callable()) -> void:
	drag_painter.call(canvas)
	if fx_painter.is_valid():
		fx_painter.call(canvas)
	toast_painter.call(canvas)
	if focus_painter.is_valid():
		focus_painter.call(canvas)
	if confirm_painter.is_valid():
		confirm_painter.call(canvas)


static func draw_confirm(canvas, stage: Vector2, title: String, text: String,
		focus_key: String, hover_key: String) -> void:
	## Dialogue de confirmation d'achat ou de vente, au-dessus de la grille.
	FX.draw_confirm(canvas, stage, title, text, focus_key, hover_key,
		GEOMETRY.COLOR_ACCENT)


static func paint_drag(canvas, mouse_position: Vector2,
		drag_active: bool, drag_index: int, items: Array, inventory_drag_id: String,
		card_painter: Callable, drop_valid: Callable, inventory_module: Callable,
		sell_preview: Callable, module_art_painter: Callable,
		card_size_override: Vector2 = Vector2.ZERO) -> void:
	var card_size := card_size_override if card_size_override.x > 0.0 \
		else GEOMETRY.card_size()
	if drag_active and drag_index >= 0 and drag_index < items.size():
		var item: Dictionary = items[drag_index]
		var rect := Rect2(mouse_position - card_size / 2.0, card_size)
		card_painter.call(canvas, item, rect, false, false, 0.95)
		var edge := GEOMETRY.COLOR_ACCENT if bool(drop_valid.call(drag_index)) \
			else GEOMETRY.COLOR_DANGER
		canvas.draw_rect(rect.grow(1.5), edge, false, 2.0)
		return
	if inventory_drag_id.is_empty():
		return
	var module := inventory_module.call(inventory_drag_id) as ShipModule
	if module == null:
		return
	module_art_painter.call(canvas, module, mouse_position, 0.72, 0.95)
	var preview: Dictionary = sell_preview.call(inventory_drag_id)
	var color := GEOMETRY.COLOR_ACCENT if bool(preview.get("ok", false)) \
		else GEOMETRY.COLOR_DANGER
	text(canvas, mouse_position + Vector2(-80, -40),
		_t("UI_SHOP_SELL") if bool(preview.get("ok", false)) else str(preview.get("reason", "")),
		9, color, 160, HORIZONTAL_ALIGNMENT_CENTER)


# --- Inventaire -------------------------------------------------------------

static func draw_inventory_panel(canvas, rect: Rect2) -> void:
	## Nouveau HUD d'inventaire mobile : rectangle cadré sur les quatre côtés,
	## équerres d'accent et ombre portée, dans le style des panneaux du jeu.
	var accent := GEOMETRY.COLOR_ACCENT
	canvas.draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size),
		Color(0, 0, 0, 0.45), true)
	canvas.draw_rect(rect, GEOMETRY.COLOR_CARD, true)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)),
		Color(accent.r, accent.g, accent.b, 0.7), true)
	canvas.draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)),
		Color(accent.r, accent.g, accent.b, 0.55), true)
	canvas.draw_line(rect.position + Vector2(1, 1),
		rect.position + Vector2(rect.size.x - 1, 1), Color(1, 1, 1, 0.06), 1.0)
	canvas.draw_rect(rect, Color(0.13, 0.25, 0.3, 0.95), false, 1.5)
	var bracket := 12.0
	var edge := Color(accent.r, accent.g, accent.b, 0.85)
	var top_left := rect.position
	var top_right := Vector2(rect.end.x, rect.position.y)
	var bottom_left := Vector2(rect.position.x, rect.end.y)
	var bottom_right := rect.end
	canvas.draw_line(top_left + Vector2(0, bracket), top_left, edge, 1.5)
	canvas.draw_line(top_left, top_left + Vector2(bracket, 0), edge, 1.5)
	canvas.draw_line(top_right - Vector2(bracket, 0), top_right, edge, 1.5)
	canvas.draw_line(top_right, top_right + Vector2(0, bracket), edge, 1.5)
	canvas.draw_line(bottom_left - Vector2(0, bracket), bottom_left, edge, 1.5)
	canvas.draw_line(bottom_left, bottom_left + Vector2(bracket, 0), edge, 1.5)
	canvas.draw_line(bottom_right - Vector2(bracket, 0), bottom_right, edge, 1.5)
	canvas.draw_line(bottom_right - Vector2(0, bracket), bottom_right, edge, 1.5)


static func draw_inventory(canvas, inventory_rect: Rect2,
		modules: Array, visible: Array, dragging: bool, drag_index: int,
		mouse_position: Vector2, selected_id: String, flash_id: String,
		flash_timer: float, hovered_module, drag_id: String,
		scroll_row: int, max_scroll_row: int,
		slot_rect: Callable, module_art_painter: Callable,
		offset: Vector2 = Vector2.ZERO,
		inventory_prev_rect: Rect2 = Rect2(),
		inventory_next_rect: Rect2 = Rect2(),
		hud: Dictionary = {}) -> void:
	if inventory_prev_rect.size.x <= 0.0:
		inventory_prev_rect = GEOMETRY.inventory_prev_rect()
	if inventory_next_rect.size.x <= 0.0:
		inventory_next_rect = GEOMETRY.inventory_next_rect()
	var valid := dragging and drag_index >= 0
	var edge := Color(0.34, 0.95, 0.67, 0.85) if valid \
		else Color(1.0, 0.43, 0.36, 0.9)
	var panel_rect: Rect2 = hud.get("panel_rect", Rect2())
	var framed := panel_rect.size.x > 0.0
	if framed:
		draw_inventory_panel(canvas, panel_rect)
	var drop_rect := panel_rect if framed else inventory_rect
	if dragging:
		var hovered := drop_rect.has_point(mouse_position)
		canvas.draw_rect(drop_rect, Color(0.28, 0.9, 0.58, 0.12 if valid else 0.09), true)
		canvas.draw_rect(drop_rect, edge, false, 2.0 if hovered else 1.0)
	var title_pos := Vector2(12, 36) + offset
	var count_pos := Vector2(96, 36) + offset
	var count_width := 68.0
	var line_start := Vector2(12, 42) + offset
	var line_end := Vector2(168, 42) + offset
	if framed:
		text(canvas, (hud.get("title_pos", Vector2.ZERO) as Vector2) + offset,
			_t("UI_SHOP_TITLE"), 10, GEOMETRY.COLOR_TITLE, panel_rect.size.x - 28.0)
		title_pos = (hud.get("header_pos", Vector2.ZERO) as Vector2) + offset
		count_pos = (hud.get("count_pos", Vector2.ZERO) as Vector2) + offset
		count_width = float(hud.get("count_width", 58.0))
		line_start = (hud.get("line_start", Vector2.ZERO) as Vector2) + offset
		line_end = (hud.get("line_end", Vector2.ZERO) as Vector2) + offset
	if dragging:
		text(canvas, title_pos, _t("UI_SHOP_DROP_HERE"), 9, edge, 180)
	else:
		text(canvas, title_pos, _t("UI_SHOP_INVENTORY"), 10,
			Color(0.64, 0.86, 0.82, 0.95), 120)
		text(canvas, count_pos, str(modules.size()), 10, GEOMETRY.COLOR_GOLD, count_width,
			HORIZONTAL_ALIGNMENT_RIGHT)
	canvas.draw_line(line_start, line_end,
		Color(0.16, 0.38, 0.4, 0.7), 1.0)

	for index in range(visible.size()):
		var module: ShipModule = visible[index]
		var rect: Rect2 = slot_rect.call(index)
		var slot_ratio := rect.size.x / GEOMETRY.INVENTORY_SLOT
		var selected := module.id == selected_id
		var hover := hovered_module != null \
			and (hovered_module as ShipModule).id == module.id
		canvas.draw_rect(rect, Color(0.03, 0.06, 0.09, 0.62), true)
		var slot_edge := Color(0.1, 0.2, 0.24, 0.9)
		if selected:
			slot_edge = GEOMETRY.COLOR_ACCENT
		elif hover:
			slot_edge = Color(0.3, 0.62, 0.68, 0.9)
		canvas.draw_rect(rect, slot_edge, false, 1.0)
		if dragging and drop_rect.has_point(mouse_position):
			canvas.draw_rect(rect.grow(-1.0), Color(0.32, 0.95, 0.6, 0.08), true)
		if module.id == drag_id:
			continue
		module_art_painter.call(canvas, module, rect.get_center(), 0.54 * slot_ratio)
		if module.id == flash_id and flash_timer > 0.0:
			canvas.draw_rect(rect.grow(1.0), Color(0.4, 1.0, 0.7, flash_timer), false, 2.0)
	if max_scroll_row > 0:
		draw_scroll_controls(canvas, mouse_position, scroll_row, max_scroll_row,
			inventory_prev_rect, inventory_next_rect)


static func draw_inventory_hint(canvas, hovered_module,
		selected_id: String, drag_id: String, state,
		offset: Vector2 = Vector2.ZERO, hint_pos: Vector2 = Vector2(-1, -1),
		hint_width: float = 172.0) -> void:
	var text_value := ""
	var color := GEOMETRY.COLOR_MUTED
	if not drag_id.is_empty():
		text_value = _t("UI_SHOP_RELEASE_ON_SELL")
		color = GEOMETRY.COLOR_GOLD
	else:
		var module := hovered_module as ShipModule
		if module != null and module.location != "store":
			module = null
		if module == null and not selected_id.is_empty() and state != null:
			var selected_module: ShipModule = state.get_module(selected_id)
			if selected_module != null and selected_module.location == "store":
				module = selected_module
		if module != null:
			var title := DataStore.get_text(module.name_key, "default")
			if title.is_empty():
				title = module.name_key
			var suffix := "  ·  %s" % (_t("UI_SHOP_LEVEL_SHORT") % module.level)
			var fixed_width := HangarAssets.font().get_string_size(suffix,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var fitted_title := _fit_text(title, 8,
				maxf(24.0, hint_width - fixed_width - 2.0))
			text_value = "%s%s" % [fitted_title, suffix]
		elif state != null and state.get_store_modules().is_empty():
			text_value = _t("UI_SHOP_BUY_OR_DRAG")
		else:
			text_value = _t("UI_SHOP_DRAG_MODULE")
	text_value = _fit_text(text_value, 8, hint_width)
	var position := hint_pos if hint_pos.x >= 0.0 else Vector2(8, 346) + offset
	text(canvas, position, text_value, 8, color, hint_width)


# --- Description ------------------------------------------------------------

static func draw_description(canvas, item: Dictionary, module,
		values_painter: Callable, hint_painter: Callable,
		offset: Vector2 = Vector2.ZERO,
		art_painter: Callable = Callable()) -> void:
	## Nouveau panneau d'information du module, à la place de l'ancien HUD
	## portrait + description (`descFrame` masqué dans la scène de base).
	## `item` (carte de boutique) et `module` (module possédé) sont mutuellement
	## exclusifs : l'appelant passe celui qui concerne, l'autre à vide.
	var panel_rect := Rect2(GEOMETRY.MODULE_PANEL_RECT.position + offset,
		GEOMETRY.MODULE_PANEL_RECT.size)
	var art_rect := Rect2(GEOMETRY.MODULE_ART_RECT.position + offset,
		GEOMETRY.MODULE_ART_RECT.size)
	draw_module_panel_frame(canvas, panel_rect)
	if not item.is_empty():
		var item_level := _t("UI_SHOP_LEVEL_SHORT") % int(item.get("level", 1))
		var title := "%s%s  ·  %s" % [
			"★ " if bool(item.get("premium", false)) else "",
			str(item.get("shortName", "")), item_level]
		draw_module_panel_content(canvas, panel_rect, art_rect, title,
			values_painter.call(item), str(hint_painter.call(item)),
			item.get("art") as ShipModule, art_painter)
		return
	var owned := module as ShipModule
	if owned != null:
		var title := DataStore.get_text(owned.name_key, "default")
		if title.is_empty():
			title = owned.name_key
		var owned_level := _t("UI_SHOP_LEVEL_SHORT") % owned.level
		draw_module_panel_content(canvas, panel_rect, art_rect,
			"%s%s  ·  %s" % ["★ " if owned.premium else "", title, owned_level],
			values_painter.call(owned), str(hint_painter.call(owned)), owned,
			art_painter)
		return
	draw_module_panel_empty(canvas, panel_rect, art_rect)


static func module_content_rect(panel_rect: Rect2) -> Rect2:
	## Zone de texte à droite de la vignette d'art du module.
	return Rect2(panel_rect.position + Vector2(102.0, 0.0),
		Vector2(panel_rect.size.x - 112.0, panel_rect.size.y))


static func draw_module_panel_frame(canvas, rect: Rect2) -> void:
	## Cadre à coins vifs, cohérent avec les panneaux de la boutique.
	var accent := GEOMETRY.COLOR_ACCENT
	canvas.draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size),
		Color(0, 0, 0, 0.35), true)
	canvas.draw_rect(rect, Color(0.025, 0.055, 0.08, 0.97), true)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)),
		Color(accent.r, accent.g, accent.b, 0.7), true)
	canvas.draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)),
		Color(accent.r, accent.g, accent.b, 0.55), true)
	canvas.draw_line(rect.position + Vector2(1, 1),
		rect.position + Vector2(rect.size.x - 1, 1), Color(1, 1, 1, 0.06), 1.0)
	canvas.draw_rect(rect, Color(0.13, 0.25, 0.3, 0.95), false, 1.5)


static func draw_module_art_slot(canvas, art_rect: Rect2, art: ShipModule,
		art_painter: Callable) -> void:
	canvas.draw_rect(art_rect.grow(1.0), Color(0, 0, 0, 0.35), true)
	canvas.draw_rect(art_rect, Color(0.045, 0.085, 0.12, 0.98), true)
	canvas.draw_rect(art_rect, Color(0.18, 0.42, 0.46, 0.9), false, 1.0)
	canvas.draw_line(art_rect.position + Vector2(1, 1),
		art_rect.position + Vector2(art_rect.size.x - 1, 1),
		Color(1, 1, 1, 0.05), 1.0)
	var bracket := 9.0
	var accent := GEOMETRY.COLOR_ACCENT
	var edge := Color(accent.r, accent.g, accent.b, 0.85)
	var top_left := art_rect.position
	var bottom_right := art_rect.end
	canvas.draw_line(top_left + Vector2(0, bracket), top_left, edge, 1.5)
	canvas.draw_line(top_left, top_left + Vector2(bracket, 0), edge, 1.5)
	canvas.draw_line(Vector2(bottom_right.x - bracket, top_left.y),
		Vector2(bottom_right.x, top_left.y), edge, 1.5)
	canvas.draw_line(Vector2(bottom_right.x, top_left.y),
		Vector2(bottom_right.x, top_left.y + bracket), edge, 1.5)
	canvas.draw_line(Vector2(top_left.x, bottom_right.y - bracket),
		Vector2(top_left.x, bottom_right.y), edge, 1.5)
	canvas.draw_line(Vector2(top_left.x, bottom_right.y),
		Vector2(top_left.x + bracket, bottom_right.y), edge, 1.5)
	canvas.draw_line(Vector2(bottom_right.x - bracket, bottom_right.y),
		bottom_right, edge, 1.5)
	canvas.draw_line(Vector2(bottom_right.x, bottom_right.y - bracket),
		bottom_right, edge, 1.5)
	if art != null and art_painter.is_valid():
		art_painter.call(canvas, art, art_rect.get_center(), 0.86, 1.0)
	else:
		draw_gem(canvas, art_rect.get_center(), 12.0, Color(0.25, 0.45, 0.5, 0.65))


static func draw_module_panel_content(canvas, panel_rect: Rect2,
		art_rect: Rect2, title: String, values: Array, hint: String,
		art: ShipModule, art_painter: Callable) -> void:
	draw_module_art_slot(canvas, art_rect, art, art_painter)
	var font := HangarAssets.font()
	var content := module_content_rect(panel_rect)
	var content_x := content.position.x
	var content_width := content.size.x
	var title_size := 12
	while title_size > 9 and font.get_string_size(title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > content_width:
		title_size -= 1
	text(canvas, Vector2(content_x, panel_rect.position.y + 24.0), title,
		title_size, Color(0.93, 0.87, 1.0, 0.98), content_width)
	canvas.draw_line(Vector2(content_x, panel_rect.position.y + 31.0),
		Vector2(content_x + content_width, panel_rect.position.y + 31.0),
		Color(0.16, 0.38, 0.4, 0.7), 1.0)
	var column_width := (content_width - 12.0) / 3.0
	var column_step := column_width + 6.0
	for index in range(values.size()):
		var column := index % 3
		var row := index / 3
		var pair: Array = values[index]
		var label_text := str(pair[0])
		var value_text := str(pair[1])
		var display_text := value_text
		var value_color := Color(0.92, 0.95, 0.97, 0.98)
		if pair.size() > 2 and not str(pair[2]).is_empty():
			display_text = "%s %s" % [value_text, str(pair[2])]
			value_color = pair[3] as Color
		var font_size := 10
		while font_size > 8 and not _stat_fits(font, label_text, display_text,
				font_size, column_width):
			font_size -= 1
		if not _stat_fits(font, label_text, display_text, font_size, column_width) \
				and display_text != value_text:
			## L'écart ne doit jamais provoquer de débordement : on garde la
			## valeur seule si la colonne est trop étroite dans cette langue.
			display_text = value_text
			value_color = Color(0.92, 0.95, 0.97, 0.98)
			font_size = 10
			while font_size > 8 and not _stat_fits(font, label_text, display_text,
					font_size, column_width):
				font_size -= 1
		var label_width := font.get_string_size(label_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var value_width := maxf(8.0, column_width - label_width - 3.0)
		var x := content_x + column * column_step
		var y := panel_rect.position.y + 48.0 + row * 17.0
		text(canvas, Vector2(x, y), label_text, font_size,
			Color(0.58, 0.72, 0.8, 0.92), column_width)
		text(canvas, Vector2(x + label_width + 3.0, y), display_text, font_size,
			value_color, value_width)
	draw_module_hint(canvas, hint, panel_rect)


static func _stat_fits(font, label_text: String, value_text: String,
		font_size: int, column_width: float) -> bool:
	if font.get_string_size(label_text + " " + value_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > column_width:
		return false
	var label_width: float = font.get_string_size(label_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return font.get_string_size(value_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x \
		<= maxf(8.0, column_width - label_width - 3.0) + 0.01


static func draw_module_hint(canvas, value: String, panel_rect: Rect2) -> void:
	## Aide du panneau (prix, revente ou raison de refus), sur une ligne.
	if value.is_empty():
		return
	var font := HangarAssets.font()
	var content := module_content_rect(panel_rect)
	var hint_size := 9
	while hint_size > 7 and font.get_string_size(value,
			HORIZONTAL_ALIGNMENT_LEFT, -1, hint_size).x > content.size.x:
		hint_size -= 1
	text(canvas, Vector2(content.position.x, panel_rect.position.y + 86.0),
		value, hint_size, GEOMETRY.COLOR_GOLD, content.size.x)


static func draw_module_panel_empty(canvas, panel_rect: Rect2,
		art_rect: Rect2) -> void:
	draw_module_art_slot(canvas, art_rect, null, Callable())
	var content := module_content_rect(panel_rect)
	text(canvas, Vector2(content.position.x, panel_rect.position.y + 44.0),
		_t("UI_SHOP_SELECT_MODULE"), 11, Color(0.58, 0.72, 0.8, 0.9),
		content.size.x)
	text(canvas, Vector2(content.position.x, panel_rect.position.y + 64.0),
		_t("UI_SHOP_BUY_OR_DRAG"), 9, GEOMETRY.COLOR_MUTED, content.size.x)


# --- Message de retour ------------------------------------------------------

static func paint_toast(canvas, status: String, status_error: bool,
		status_timer: float, offset: Vector2 = Vector2.ZERO) -> void:
	## Retour d'achat ou de refus, au-dessus de la grille : le joueur voit la
	## réponse sans quitter la carte qu'il vient de cliquer.
	if status_timer <= 0.0 or status.is_empty():
		return
	var fade := clampf(status_timer / 0.35, 0.0, 1.0)
	var rect := Rect2(Vector2(290, 350) + offset, Vector2(400, 26))
	var color := GEOMETRY.COLOR_DANGER if status_error else Color(0.4, 1.0, 0.7, 1.0)
	canvas.draw_rect(rect, Color(0.015, 0.04, 0.06, 0.92 * fade), true)
	canvas.draw_rect(rect, Color(color.r, color.g, color.b, 0.85 * fade), false, 1.0)
	canvas.draw_string(HangarAssets.font(), rect.position + Vector2(0, 17), status,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 9,
		Color(color.r, color.g, color.b, 0.98 * fade))


# --- VENDRE -----------------------------------------------------------------

static func draw_trash(canvas, trash_rect: Rect2, dragging: bool,
		preview: Dictionary, state) -> void:
	var font := HangarAssets.font()
	var focused := not preview.is_empty()
	var valid := bool(preview.get("ok", false))
	var edge := GEOMETRY.COLOR_ACCENT if valid else GEOMETRY.COLOR_DANGER
	var frame := trash_rect.grow_individual(14, 6, 14, 6)
	var tone := edge if focused or dragging else GEOMETRY.COLOR_GOLD
	canvas.draw_rect(frame, GEOMETRY.COLOR_CARD)
	canvas.draw_rect(frame, Color(tone, 0.54), false, 1.0)
	canvas.draw_rect(Rect2(frame.position, Vector2(3, frame.size.y)), tone)
	if dragging:
		canvas.draw_rect(trash_rect, Color(0.3, 0.95, 0.6, 0.12) if valid
			else Color(1.0, 0.4, 0.3, 0.1), true)
		canvas.draw_rect(trash_rect, edge, false, 2.0)
	elif focused:
		## Sélection au repos : un liseré discret annonce la cible sans imiter
		## l'état actif d'un glissement en cours.
		canvas.draw_rect(trash_rect, edge, false, 1.0)
	canvas.draw_string(font, trash_rect.position + Vector2(0, 20), _t("UI_SHOP_SELL"),
		HORIZONTAL_ALIGNMENT_CENTER, trash_rect.size.x, 12,
		Color(1.0, 0.86, 0.68, 0.96))
	if focused:
		if valid:
			canvas.draw_string(font, trash_rect.position + Vector2(0, 41),
				_t("UI_SHOP_REFUND") % int(preview.get("refund", 0)),
				HORIZONTAL_ALIGNMENT_CENTER, trash_rect.size.x, 10, edge)
			canvas.draw_string(font, trash_rect.position + Vector2(0, 55),
				_t("UI_SHOP_RELEASE_HERE") if dragging else _t("UI_SHOP_DRAG_TO_SELL"),
				HORIZONTAL_ALIGNMENT_CENTER, trash_rect.size.x, 8,
				Color(0.75, 0.85, 0.88, 0.8))
		else:
			## La raison détaillée est dans la description (plus large) : ici on
			## évite d'inviter à un geste qui sera refusé.
			canvas.draw_string(font, trash_rect.position + Vector2(0, 41),
				_t("UI_SHOP_CANNOT_SELL"), HORIZONTAL_ALIGNMENT_CENTER,
				trash_rect.size.x, 10, edge)
			canvas.draw_string(font, trash_rect.position + Vector2(0, 55),
				_t("UI_SHOP_SEE_DESC"), HORIZONTAL_ALIGNMENT_CENTER,
				trash_rect.size.x, 8, Color(0.75, 0.85, 0.88, 0.8))
	else:
		canvas.draw_string(font, trash_rect.position + Vector2(0, 39),
			_t("UI_SHOP_DRAG_MODULE_INV"), HORIZONTAL_ALIGNMENT_CENTER,
			trash_rect.size.x, 8, Color(0.62, 0.76, 0.8, 0.8))
		canvas.draw_string(font, trash_rect.position + Vector2(0, 53),
			_t("UI_SHOP_RESALE_HALF"), HORIZONTAL_ALIGNMENT_CENTER,
			trash_rect.size.x, 8, Color(0.52, 0.66, 0.7, 0.7))


# --- Focus clavier / manette -------------------------------------------------

static func draw_focus(canvas, rect: Rect2, style: String = "button") -> void:
	## Anneau de focus visible, distinct de la sélection au repos : un liseré
	## sombre puis un liseré doré, pour rester lisible sur tous les fonds.
	if rect.size.x <= 2.0 or rect.size.y <= 2.0:
		return
	var outer := rect.grow(2.0)
	var halo := Color(0.02, 0.05, 0.07, 0.92)
	var gold := Color(1.0, 0.88, 0.55, 0.98)
	canvas.draw_rect(outer.grow(1.5), halo, false, 4.0)
	canvas.draw_rect(outer, gold, false, 2.0)
	if style == "card":
		var corner := 6.0
		var white := Color(1.0, 0.97, 0.82, 0.95)
		var top_left := outer.position
		var top_right := Vector2(outer.end.x, outer.position.y)
		var bottom_left := Vector2(outer.position.x, outer.end.y)
		var bottom_right := outer.end
		canvas.draw_line(top_left + Vector2(0, corner), top_left, white, 2.0)
		canvas.draw_line(top_left, top_left + Vector2(corner, 0), white, 2.0)
		canvas.draw_line(top_right - Vector2(corner, 0), top_right, white, 2.0)
		canvas.draw_line(top_right, top_right + Vector2(0, corner), white, 2.0)
		canvas.draw_line(bottom_left - Vector2(0, corner), bottom_left, white, 2.0)
		canvas.draw_line(bottom_left, bottom_left + Vector2(corner, 0), white, 2.0)
		canvas.draw_line(bottom_right - Vector2(corner, 0), bottom_right, white, 2.0)
		canvas.draw_line(bottom_right - Vector2(0, corner), bottom_right, white, 2.0)
	elif style == "button":
		canvas.draw_rect(rect.grow(-1.0), Color(1.0, 1.0, 0.88, 0.85), false, 1.0)


# --- Art des modules --------------------------------------------------------

static func draw_module_art_on(canvas, module: ShipModule,
		center: Vector2, art_scale: float, alpha: float, state) -> void:
	if module == null:
		return
	var layers := HangarAssets.mounted_layers(module, state.ship_level if state != null else 1)
	HangarAssets.draw_thumbnail(canvas, center, layers, art_scale, 54.0 * art_scale, alpha)
