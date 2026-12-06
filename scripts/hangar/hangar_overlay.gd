class_name HangarOverlay
extends Control
## Couche interactive du hangar : grille, modules, glisser-déposer, sélection
## et informations. Le décor statique (planètes, vaisseau vide) reste rendu en
## dessous par le SceneView ; le HUD utilise maintenant les composants Retro UI
## (DesignSystem) pour une cohérence visuelle retro-gaming HD.

signal state_changed
signal selection_changed(module_id: String)
signal launch_requested
signal map_requested
signal shop_requested
signal settings_requested
signal craft_requested
signal modules_requested

const RETRO_UI := preload("res://scripts/ui/components/_init.gd")
const DESIGN := preload("res://scripts/ui/design_system.gd")

## `go` (757, 422) : le bouton HD est un cercle de 90 px centré sur `go` ; la
## zone cliquable couvre tout le cercle (l'ancien MButton faisait 78 px de
## haut, laissant deux bandes mortes sous l'icône).
const LAUNCH_RECT := Rect2(712, 377, 90, 90)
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
## Cible de revente : au-dessus des commandes et à droite de la fiche, sans
## recouvrir les boutons (l'ancienne zone mordait sur MODULES et RÉGLAGES).
const SELL_RECT := Rect2(456, 392, 94, 22)
## Button conteneurs : à l'intérieur du panneau de stock, sous les rangées.
const CONTAINER_RECT := Rect2(16, 318, 152, 24)
## Fiche de description HD, sans portrait : toute la largeur sous le panneau
## de stock jusqu'aux commandes.
const DESCRIPTION_RECT := Rect2(8, 386, 438, 92)
## Panneau de stock HD, à l'intérieur de la zone découpée `STORE_HUD_RECT`.
const STOCK_PANEL_RECT := Rect2(8, 20, 168, 343)
## Compteurs et cristaux HD, en haut au-dessus de la grille.
const TOP_FUEL_RECT := Rect2(288, 10, 66, 28)
const TOP_CAPACITY_RECT := Rect2(362, 10, 66, 28)
const TOP_MODULES_RECT := Rect2(436, 10, 84, 28)
## Niveau global, entre les modules et les cristaux : le joueur voit que le
## vaisseau possède sa propre progression, indépendante des modules.
const SHIP_LEVEL_RECT := Rect2(528, 10, 148, 28)
## Bouton « + » de la pastille : montée payante du vaisseau, sans dépendre du
## niveau des modules installés.
const SHIP_UPGRADE_RECT := Rect2(632, 10, 44, 28)
## Taille du libellé « AMÉLIORER » : 6 px pour tenir dans les 44 px du bouton.
const SHIP_UPGRADE_CAPTION_SIZE := 6
## Largeur et taille de la ligne basse de la fiche (statut/aide).
const DESCRIPTION_HINT_WIDTH := 410.0
const DESCRIPTION_HINT_SIZE := 9
const TOP_PLANET_RECT := Rect2(288, 44, 190, 20)
const CRYSTAL_RECT := Rect2(684, 10, 126, 28)
## Durée du rappel visuel sur l'atelier quand il vient d'être débloqué.
const LAB_FLASH_DURATION := 3.0

const GRID_ORIGIN := Vector2(278, 110)
const CELL := 50.0
const GRID_RECT := Rect2(253, 85, 450, 250)
const DRAG_THRESHOLD := 7.0
## L'Acceptor d'origine accepte 4 colonnes dans un rectangle de 200 px, mais
## le panneau visible du hangar s'arrête vers x=180 : la 4e colonne dessinait
## son module hors de l'HUD. On garde le pas de 50 px, on centre 3 colonnes à
## partir de x=40 et on réduit l'art du stock (voir STORE_ART_SCALE).
const STORE_COLUMNS := 3
## Zone visible du panneau d'inventaire (bordures comprises), pour les tests
## de débordement.
const STORE_HUD_RECT := Rect2(0, 18, 180, 347)
## Le plus grand sprite de module est un carré de 64 x 64 : on garde 32 px
## de marge autour de chaque centre du stock, même pour les canons générés.
## Les canons de haut niveau sont décalés par leur `midPoint` ; la couche de
## découpe ci-dessous arrête donc aussi tout art qui dépasserait encore.
const STORE_ART_HALF := 32.0
## Le stock dessine ses modules à 72 % au maximum : à taille pleine, un sprite
## de 64 px déborde de sa case de 50 px et vient toucher la bordure métallique
## du panneau. La réduction laisse 16 px de marge de chaque côté du panneau et
## un petit espace entre les rangées. Quand les rangées se resserrent, l'art
## rétrécit encore, jusqu'au plancher de lisibilité : au-delà d'une quarantaine
## de modules, l'inventaire peut rester serré. Le fantôme de glisser reste, lui,
## à taille pleine.
const STORE_ART_SCALE := 0.72
const STORE_ART_MAX_HALF := STORE_ART_HALF * STORE_ART_SCALE
const STORE_MIN_ART_SCALE := 0.25
## Espace minimal entre deux rangées une fois l'art réduit.
const STORE_ROW_GAP := 3.0
## Le stock est centré : 3 colonnes de 50 px à partir de x=40 laissent 16 px
## de chaque côté pour l'art réduit (16 à 164 sur un panneau de 180).
const STORE_GRID_LEFT := 40.0
## Première rangée et limite basse sans conteneur. Avec des conteneurs, la
## dernière rangée s'arrête au-dessus de leur bouton pour ne pas le couvrir.
## L'en-tête HD « STOCK » occupe le haut du panneau : la première rangée
## commence sous la ligne de séparation (48), art compris.
const STORE_TOP_Y := 72.0
const STORE_BOTTOM_Y := 328.0
const STORE_CONTAINER_GAP := 3.0

# --- Palette du HUD HD ------------------------------------------------------
const HUD_FILL := Color(0.035, 0.07, 0.105, 0.93)
const HUD_FILL_SOFT := Color(0.06, 0.11, 0.16, 0.9)
const HUD_FILL_RAISED := Color(0.09, 0.16, 0.22, 0.95)
const HUD_BORDER := Color(0.3, 0.68, 0.68, 0.38)
const HUD_BORDER_BRIGHT := Color(0.42, 0.92, 0.78, 0.85)
const HUD_TEXT := Color(0.905, 0.96, 1.0)
const HUD_MUTED := Color(0.55, 0.67, 0.74)
const HUD_ACCENT := Color(0.44, 0.94, 0.78)
const HUD_FUEL := Color(1.0, 0.77, 0.42)
const HUD_CAPACITY := Color(0.46, 0.78, 1.0)
const HUD_CREW := Color(0.49, 0.94, 0.72)
const HUD_GOLD := Color(1.0, 0.84, 0.48)
const HUD_DANGER := Color(1.0, 0.5, 0.4)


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
var _ship_upgrade_down := false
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
## Styles vectoriels réutilisés d'une frame à l'autre (fond, bordure, rayon).
var _styles: Dictionary = {}
var _control_buttons: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_mouse_entered)
	mouse_exited.connect(_mouse_exited)
	_build_store_layer()
	_build_retro_ui()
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


func _build_retro_ui() -> void:
	## Crée les composants Retro UI pour le HUD
	
	# Top Bar Panel (carburant, capacité, crew, vaisseau, planète, cristaux)
	var top_bar = RETRO_UI.create_panel("TOP BAR", 1)
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.size = Vector2(size.x, 44)
	add_child(top_bar)
	
	# Description Panel
	var desc_panel = RETRO_UI.create_panel("DESCRIPTION", 0)
	desc_panel.position = DESCRIPTION_RECT.position
	desc_panel.size = DESCRIPTION_RECT.size
	add_child(desc_panel)
	
	# Sell Panel
	var sell_panel = RETRO_UI.create_panel("SELL", 0)
	sell_panel.position = SELL_RECT.position
	sell_panel.size = SELL_RECT.size
	add_child(sell_panel)
	
	# Container Panel
	var container_panel = RETRO_UI.create_panel("CONTAINERS", 0)
	container_panel.position = CONTAINER_RECT.position
	container_panel.size = CONTAINER_RECT.size
	add_child(container_panel)
	
	# Stock Panel (dans le clip)
	var stock_panel = RETRO_UI.create_panel("STOCK", 1)
	stock_panel.size = STOCK_PANEL_RECT.size
	stock_panel.position = STOCK_PANEL_RECT.position
	_store_clip.add_child(stock_panel)
	
	# Launch Button (cercle) - utilise un Control personnalisé
	var launch_btn = Control.new()
	launch_btn.name = "LaunchButton"
	launch_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	launch_btn.focus_mode = Control.FOCUS_ALL
	launch_btn.custom_minimum_size = LAUNCH_RECT.size
	launch_btn.size = LAUNCH_RECT.size
	launch_btn.position = LAUNCH_RECT.position
	launch_btn.connect("gui_input", _on_launch_gui_input)
	add_child(launch_btn)
	
	# Control Buttons (Settings, Shop, Map, Modules, Lab)
	_create_control_buttons()
	
	# Ship Level Chip
	var ship_level_chip = Control.new()
	ship_level_chip.name = "ShipLevelChip"
	ship_level_chip.custom_minimum_size = SHIP_LEVEL_RECT.size
	ship_level_chip.size = SHIP_LEVEL_RECT.size
	ship_level_chip.position = SHIP_LEVEL_RECT.position
	ship_level_chip.connect("gui_input", _on_ship_level_gui_input)
	add_child(ship_level_chip)
	
	# Ship Upgrade Button
	var upgrade_btn = RETRO_UI.create_button("AMÉLIORER", 0, 1)  # PRIMARY, NORMAL
	upgrade_btn.custom_minimum_size = SHIP_UPGRADE_RECT.size
	upgrade_btn.size = SHIP_UPGRADE_RECT.size
	upgrade_btn.position = SHIP_UPGRADE_RECT.position
	upgrade_btn.pressed_signal.connect(_upgrade_ship)
	upgrade_btn.disabled = true
	add_child(upgrade_btn)


func _create_control_buttons() -> void:
	_control_buttons = []
	var buttons_data := [
		{"rect": SETTINGS_RECT, "key": "settings", "icon": "settings", "label": "RÉGLAGES", "signal": "settings_requested"},
		{"rect": SHOP_RECT, "key": "shop", "icon": "shop", "label": "BOUTIQUE", "signal": "shop_requested"},
		{"rect": MAP_RECT, "key": "map", "icon": "map", "label": "CARTE", "signal": "map_requested"},
		{"rect": MODULES_RECT, "key": "modules", "icon": "modules", "label": "MODULES", "signal": "modules_requested"},
	]
	
	for data in buttons_data:
		var btn := RETRO_UI.create_button(data.label, 3, 1)  # GHOST variant
		btn.custom_minimum_size = data.rect.size
		btn.size = data.rect.size
		btn.position = data.rect.position
		btn.pressed_signal.connect(get(data.signal).emit)
		add_child(btn)
		_control_buttons.append({"btn": btn, "key": data.key, "rect": data.rect})
	
	# Lab Button (conditionally visible)
	var lab_btn := RETRO_UI.create_button("ATELIER", 3, 1)
	lab_btn.custom_minimum_size = LAB_RECT.size
	lab_btn.size = LAB_RECT.size
	lab_btn.position = LAB_RECT.position
	lab_btn.pressed_signal.connect(_open_craft)
	lab_btn.visible = false
	add_child(lab_btn)
	_control_buttons.append({"btn": lab_btn, "key": "craft", "rect": LAB_RECT})


func _update_retro_ui() -> void:
	if state == null:
		return
	
	# Ship Upgrade Button
	var upgrade_btn := get_node_or_null("ShipUpgradeButton") as RetroButton
	if upgrade_btn != null:
		var preview := state.ship_upgrade_preview()
		var enabled := bool(preview.get("ok", false))
		upgrade_btn.disabled = not enabled
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			upgrade_btn.text = "MAX"
		else:
			upgrade_btn.text = "AMÉLIORER"
	
	# Lab Button visibility
	if _control_buttons != null and _control_buttons.size() >= 5:
		_control_buttons[4].btn.visible = lab_visible()
		if lab_visible():
			_control_buttons[4].btn.text = "ATELIER"


func _on_launch_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			Audio.play_sfx(2)
		elif get_rect().has_point(event.position):
			Audio.play_sfx(42)
			launch_requested.emit()


func _on_ship_level_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Audio.play_sfx(2)


func _upgrade_ship() -> void:
	if state == null:
		return
	var result := state.upgrade_ship()
	var ok := bool(result.get("ok", false))
	_status_error = not ok
	_status_timer = 3.5
	if ok:
		var cost := int(result.get("cost", 0))
		var paid := " (-%d cristaux)" % cost
		_status_message = "Vaisseau NIV. %d : %d modules renforcés%s" % [
			int(result.get("level", state.ship_level)), int(result.get("modules", 0)), paid]
		Audio.play_sfx(18)
		state_changed.emit()
	else:
		_status_message = str(result.get("reason", "Amélioration impossible."))
		if _status_message.to_lower().contains("cristaux insuffisants"):
			_status_message += " — renforce les modules installés"
	
	_update_retro_ui()
	queue_redraw()


func set_state(value: ShipState, select_id: String = "") -> void:
	state = value
	selected_id = select_id if value != null and value.get_module(select_id) != null else ""
	drag_id = ""
	press_id = ""
	_flash_cells.clear()
	_flash_timer = 0.0
	_status_message = ""
	_status_timer = 0.0
	
	# Mettre à jour la visibilité du bouton Lab
	if _control_buttons != null and _control_buttons.size() >= 5:
		_control_buttons[4].btn.visible = lab_visible()
	
	_update_retro_ui()
	queue_redraw()


func set_selected(module_id: String) -> void:
	selected_id = module_id if state != null and state.get_module(module_id) != null else ""
	queue_redraw()


func selected_module() -> ShipModule:
	if state == null or selected_id.is_empty():
		return null
	return state.get_module(selected_id)


func sell_hint(module: ShipModule) -> String:
	## Le panneau de description annonce la revente comme le cadre `trash` de
	## l'original : le montant exact avant de glisser, ou la raison du refus.
	if module == null:
		return "Cliquez-glissez  -  Suppr. pour retirer"
	if state == null:
		return "Vente impossible"
	var quote := state.sell_preview(module.id)
	if not bool(quote.get("ok", false)):
		return str(quote.get("reason", "Vente impossible"))
	return "Glissez vers VENDRE (+%d)" % int(quote.get("refund", 0))


func status_hint(module: ShipModule) -> Dictionary:
	## Ligne basse de la fiche : un statut temporaire (vente confirmée,
	## conteneur, atelier) prime sur l'aide de vente, même sans sélection.
	## Une vente réussie vide la sélection : le message doit rester lisible.
	if not _status_message.is_empty():
		return {"text": _status_message, "error": _status_error, "status": true}
	if _hover_key == "ship_upgrade" and state != null:
		var preview := state.ship_upgrade_preview()
		if bool(preview.get("ok", false)):
			var cost := int(preview.get("cost", 0))
			return {"text": "Améliorer le vaisseau NIV. %d : %d cristaux — renforce les modules installés" % [
				int(preview["level"]), cost], "error": false, "status": true}
		var reason := str(preview.get("reason", "Amélioration impossible."))
		if reason.to_lower().contains("cristaux insuffisants"):
			reason += " — renforce les modules installés"
		return {"text": reason, "error": true, "status": true}
	if _hover_key == "ship_level" and state != null:
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			return {"text": "Vaisseau NIV. %d : niveau maximal, tous les modules installés sont renforcés" % state.ship_level,
				"error": false, "status": true}
		var next_cost := state.ship_upgrade_cost()
		return {"text": "Vaisseau NIV. %d : AMÉLIORER (+%d) renforce les modules installés, sans rétrograder les plus avancés" % [
			state.ship_level, next_cost], "error": false, "status": true}
	if module == null and state != null:
		## Sans sélection, la fiche explique l'action principale du hangar :
		## améliorer le vaisseau, qui renforce tous les modules installés.
		if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
			return {"text": "Vaisseau NIV. %d (maximal) : tous les modules installés sont renforcés" % state.ship_level,
				"error": false, "status": true}
		var cta_cost := state.ship_upgrade_cost()
		return {"text": "AMÉLIORER LE VAISSEAU EN HAUT (+%d) : renforce tous les modules installés" % cta_cost,
			"error": false, "status": true}
	return {"text": sell_hint(module), "error": false, "status": false}


func lab_visible() -> bool:
	## Hangar.labIsVisible : l'atelier s'ouvre à partir de quatre ingénieurs.
	return state != null and state.engineers > 3


func announce_lab_unlock() -> void:
	## Le bouton atelier vient d'apparaître dans le HUD : message explicite et
	## cadre animé sur `LAB_RECT` (`_draw_lab_flash`), pour qu'il ne passe pas
	## inaperçu au milieu de l'écran du hangar.
	_lab_flash_timer = LAB_FLASH_DURATION
	_status_error = false
	_status_message = "Ingénieur recruté (%d) : atelier débloqué" % (
		state.engineers if state != null else 0)
	_status_timer = 4.0
	queue_redraw()


func _process(delta: float) -> void:
	if time_frozen:
		return
	flame_clock += delta
	_update_retro_ui()
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _lab_flash_timer > 0.0:
		_lab_flash_timer = maxf(0.0, _lab_flash_timer - delta)
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer == 0.0:
			_status_message = ""
	queue_redraw()


func _draw() -> void:
	# Le HUD est dessiné après le vaisseau : la fiche et les commandes restent
	# lisibles même quand une flamme de réacteur descend sous la grille.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_cells()
	_draw_links()
	_draw_ship_modules()
	_draw_drag()
	_draw_range_circle()
	_draw_highlights()
	_draw_top_bar()
	_draw_controls()
	_draw_description()
	_draw_containers()
	_draw_lab_flash()
	_draw_flash()
	
	# Overlay CRT (scanlines + vignette) - Retro UI
	DESIGN.draw_crt_overlay(self, size)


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
	## Le panneau est peint dans la même couche découpée que le stock : il ne
	## peut pas déborder sur la grille, et les modules restent au-dessus de lui.
	_draw_stock_panel(canvas)
	_draw_store_modules(canvas)
	_draw_store_highlights(canvas)


func _draw_stock_panel(canvas: CanvasItem) -> void:
	## Panneau de stock HD : en-tête, compteur et séparation, peint sous les
	## modules dans la couche découpée. Le cadre pixelisé `defaultAcceptor` du
	## SWF est masqué par HangarScreen.
	canvas.draw_style_box(_panel_style(HUD_FILL, HUD_BORDER, 10), STOCK_PANEL_RECT)
	canvas.draw_line(Vector2(STOCK_PANEL_RECT.position.x + 10, 47),
		Vector2(STOCK_PANEL_RECT.end.x - 10, 47),
		Color(0.3, 0.68, 0.68, 0.28), 1.0, true)
	var font_asset := HangarAssets.font()
	canvas.draw_string(font_asset, Vector2(STOCK_PANEL_RECT.position.x + 10, 41),
		"STOCK", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HUD_ACCENT)
	var count := state.get_store_modules().size() if state != null else 0
	var badge := Rect2(STOCK_PANEL_RECT.end.x - 40, 26, 30, 16)
	canvas.draw_style_box(_panel_style(Color(0.44, 0.94, 0.78, 0.12),
		Color(0.44, 0.94, 0.78, 0.35), 8), badge)
	canvas.draw_string(font_asset, Vector2(badge.position.x, badge.position.y + 12),
		str(count), HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 9, HUD_ACCENT)
	if count == 0:
		canvas.draw_string(font_asset, Vector2(STOCK_PANEL_RECT.position.x, 210),
			"AUCUN MODULE", HORIZONTAL_ALIGNMENT_CENTER, STOCK_PANEL_RECT.size.x,
			9, Color(0.55, 0.67, 0.74, 0.8))


func _draw_store_modules(canvas: CanvasItem) -> void:
	if state == null:
		return
	var store := _visible_store_modules()
	var art_scale := store_art_scale(store.size())
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		_draw_store_module(module, center, canvas, art_scale)


func _draw_store_module(module: ShipModule, center: Vector2, canvas: CanvasItem,
		art_scale: float) -> void:
	_draw_module(module, center, false, canvas, false, art_scale)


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
		canvas: CanvasItem, with_engine: bool = false, art_scale: float = 1.0) -> void:
	var layers := HangarAssets.module_layers(module)
	# Module.getNew tourne le module de -90° : l'art et les offsets des couches
	# suivent la même rotation qu'en vol (HangarAssets.layer_pose).
	if with_engine:
		_draw_engine(center, canvas)
	HangarAssets.draw_layers(canvas, center, layers, art_scale, 0.72 if ghost else 1.0)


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
	var frame_scale := store_frame_scale(store.size())
	for index in range(store.size()):
		var module: ShipModule = store[index]
		var center := _store_position(index, store.size())
		if module.id == selected_id:
			_draw_highlight(center, 0.92, canvas, frame_scale)
		elif module.id == hover_id:
			_draw_highlight(center, 0.42, canvas, frame_scale)


func _draw_highlight(center: Vector2, alpha: float, canvas: CanvasItem,
		frame_scale: float = 1.0) -> void:
	var texture := HangarAssets.texture(75, 0)
	if texture == null:
		canvas.draw_rect(Rect2(center - Vector2(27, 27) * frame_scale,
			Vector2(54, 54) * frame_scale),
			Color(0.36, 0.95, 0.68, alpha * 0.45), false, 2.0)
		return
	var size := texture.get_size()
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * frame_scale)
	canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
		Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_top_bar() -> void:
	## Compteurs HD : carburant, capacité, modules/port et cristaux. Les icônes
	## sont dessinées (pas les petits PNG du SWF) et les valeurs restent les
	## mêmes qu'avant : totals(), state.crystals et state.port_size.
	if state == null:
		return
	var totals := state.totals()
	_draw_resource_chip(TOP_FUEL_RECT, "fuel", str(int(totals["fuel"])), HUD_FUEL)
	_draw_resource_chip(TOP_CAPACITY_RECT, "capacity", str(int(totals["capacity"])),
		HUD_CAPACITY)
	_draw_resource_chip(TOP_MODULES_RECT, "crew",
		"%d/%d" % [int(totals["modules"]), state.port_size], HUD_CREW)
	_draw_ship_level_chip()
	_draw_planet_chip()
	_draw_crystal_chip()


func _draw_resource_chip(rect: Rect2, icon: String, value: String, accent: Color) -> void:
	_draw_panel(rect, HUD_FILL_SOFT, Color(accent.r, accent.g, accent.b, 0.28), 9)
	_draw_hud_icon(icon, rect.position + Vector2(15, rect.size.y / 2.0), 7.0, accent)
	_hud_text(Vector2(rect.position.x + 27, rect.position.y + 19), value, 13,
		HUD_TEXT, rect.size.x - 33)


func _draw_ship_level_chip() -> void:
	_draw_panel(SHIP_LEVEL_RECT, HUD_FILL_SOFT, Color(0.44, 0.94, 0.78, 0.3), 9)
	_draw_hud_icon("rocket", SHIP_LEVEL_RECT.position + Vector2(15, 14), 7.0,
		HUD_ACCENT)
	_hud_text(Vector2(SHIP_LEVEL_RECT.position.x + 28, SHIP_LEVEL_RECT.position.y + 11),
		"VAISSEAU", 7, HUD_MUTED, 82)
	_hud_text(Vector2(SHIP_LEVEL_RECT.position.x + 28, SHIP_LEVEL_RECT.position.y + 24),
		ship_level_text(), 13, HUD_ACCENT, 82)
	var preview := state.ship_upgrade_preview() if state != null else {}
	var enabled := bool(preview.get("ok", false))
	var hovered := _hover_key == "ship_upgrade"
	var accent := HUD_ACCENT if enabled else HUD_MUTED
	var border := HUD_BORDER
	if hovered:
		border = HUD_BORDER_BRIGHT
	elif enabled:
		border = Color(0.44, 0.94, 0.78, 0.55)
	_draw_panel(SHIP_UPGRADE_RECT, HUD_FILL_RAISED if hovered else HUD_FILL_SOFT,
		border, 7)
	if state != null and state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		_hud_text(Vector2(SHIP_UPGRADE_RECT.position.x,
			SHIP_UPGRADE_RECT.position.y + 18), "MAX", 9,
			HUD_MUTED, SHIP_UPGRADE_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		## Deux lignes : le verbe rend l'action explicite, le coût reste lisible.
		_hud_text(Vector2(SHIP_UPGRADE_RECT.position.x,
			SHIP_UPGRADE_RECT.position.y + 9), ship_upgrade_caption(),
			SHIP_UPGRADE_CAPTION_SIZE,
			accent, SHIP_UPGRADE_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_hud_text(Vector2(SHIP_UPGRADE_RECT.position.x,
			SHIP_UPGRADE_RECT.position.y + 22), ship_upgrade_label(), 9,
			accent, SHIP_UPGRADE_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func ship_upgrade_caption() -> String:
	## Libellé explicite du bouton : le coût seul ne disait pas l'action.
	if state == null or state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		return ""
	return "AMÉLIORER"


func ship_upgrade_label() -> String:
	## Le bouton porte l'information économique : coût du palier suivant,
	## MAX au dernier niveau.
	if state == null:
		return "+"
	if state.ship_level >= ShipState.MAX_SHIP_LEVEL:
		return "MAX"
	var cost := state.ship_upgrade_cost()
	return "+%d" % cost


func ship_level_text() -> String:
	return "NIV. %d" % maxi(1, state.ship_level if state != null else 1)


func module_badge_text(module: ShipModule) -> String:
	## Les modules fabriqués et à bouton sont hors de l'échelle standard : leur
	## niveau propre ne doit pas être confondu avec celui du vaisseau.
	if module == null:
		return ""
	if module.type_id == 50:
		return "FABRIQUÉ"
	if ShipState.SPECIAL_MODULE_TYPES.has(module.type_id):
		return "SPÉCIAL"
	return "NIV. %d" % module.level


func _draw_planet_chip() -> void:
	var planet_name := MapModel.generate_name(
		state.current_level.x * 17 + state.current_level.y * 1825 + 266226)
	if state.current_level.x > 0:
		planet_name += " (%d)" % state.current_level.x
	_draw_panel(TOP_PLANET_RECT, Color(0.035, 0.07, 0.105, 0.72),
		Color(0.3, 0.68, 0.68, 0.22), 8)
	_draw_hud_icon("planet", TOP_PLANET_RECT.position + Vector2(11, 10), 5.5,
		HUD_ACCENT)
	_hud_text(Vector2(TOP_PLANET_RECT.position.x + 25, TOP_PLANET_RECT.position.y + 14),
		_fit_text(planet_name, TOP_PLANET_RECT.size.x - 33, 10), 10, HUD_MUTED)


func _draw_crystal_chip() -> void:
	_draw_panel(CRYSTAL_RECT, HUD_FILL_SOFT, Color(1.0, 0.84, 0.48, 0.3), 9)
	_draw_hud_icon("crystal", CRYSTAL_RECT.position + Vector2(15, 14), 7.5, HUD_GOLD)
	_hud_text(Vector2(CRYSTAL_RECT.position.x + 28, CRYSTAL_RECT.position.y + 18),
		"CRISTAUX", 8, Color(1.0, 0.84, 0.48, 0.6), 62)
	_hud_text(Vector2(CRYSTAL_RECT.position.x + 28, CRYSTAL_RECT.position.y + 19),
		str(state.crystals), 13, HUD_GOLD, CRYSTAL_RECT.size.x - 36,
		HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_description() -> void:
	## Fiche HD sans portrait : titre, niveau, statistiques sur deux rangées et
	## rappel de revente. Le DescriptionFrame du SWF (et sa photo de pilote) est
	## masqué par HangarScreen.
	_draw_panel(DESCRIPTION_RECT, HUD_FILL, HUD_BORDER, 10)
	draw_line(Vector2(DESCRIPTION_RECT.position.x + 10, DESCRIPTION_RECT.position.y + 2),
		Vector2(DESCRIPTION_RECT.end.x - 10, DESCRIPTION_RECT.position.y + 2),
		Color(0.44, 0.94, 0.78, 0.35), 1.0, true)
	var module := selected_module()
	var quote := state.sell_preview(module.id) \
		if state != null and module != null else {}
	if module == null:
		_hud_text(Vector2(20, 406), "Aucun module sélectionné", 12,
			Color(0.72, 0.83, 0.88, 0.9))
		_draw_description_hint(null)
	else:
		var title := DataStore.get_text(module.name_key, "default")
		if title.is_empty():
			title = module.name_key
		var title_x := 20.0
		if module.premium:
			_draw_hud_icon("star", Vector2(26, 402), 6.0, HUD_GOLD)
			title_x = 38.0
		_hud_text(Vector2(title_x, 406), _fit_text(title, 338.0 - title_x, 12), 12,
			HUD_GOLD if module.premium else HUD_TEXT)
		var badge := Rect2(370, 390, 64, 16)
		var special := ShipState.SPECIAL_MODULE_TYPES.has(module.type_id)
		_draw_panel(badge, Color(1.0, 0.84, 0.48, 0.1) if special else Color(0.44, 0.94, 0.78, 0.1),
			Color(1.0, 0.84, 0.48, 0.4) if special else Color(0.44, 0.94, 0.78, 0.35), 8)
		_hud_text(Vector2(badge.position.x, badge.position.y + 12),
			module_badge_text(module), 8, HUD_GOLD if special else HUD_ACCENT, badge.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)
		draw_line(Vector2(20, 416), Vector2(434, 416),
			Color(0.3, 0.68, 0.68, 0.22), 1.0, true)
		var values: Array = []
		values.append(["PRIX", str(module.price)])
		values.append(["PV", module_hp_text(module)])
		if int(module.stat("damage", 0)) > 0:
			values.append(["DGT", str(int(module.stat("damage", 0)))])
		if int(module.stat("range", 0)) > 0:
			values.append(["PORT", str(int(module.stat("range", 0)))])
		if int(module.stat("capacity", 0)) > 0:
			values.append(["CAP", str(int(module.stat("capacity", 0)))])
		if int(module.stat("fuel", 0)) > 0:
			values.append(["CARB", str(int(module.stat("fuel", 0)))])
		if float(module.stat("delay", 0)) > 0:
			values.append(["RECH", "%.2f s" % (float(module.stat("delay")) / 60.0)])
		var font_asset := HangarAssets.font()
		for index in range(values.size()):
			var column := index % 4
			var row := index / 4
			var x := 20.0 + column * 106.0
			var baseline := 434.0 + row * 16.0
			var label_text := str(values[index][0])
			_hud_text(Vector2(x, baseline), label_text, 8,
				Color(0.55, 0.67, 0.74, 0.95))
			var label_width := font_asset.get_string_size(label_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			_hud_text(Vector2(x + label_width + 5.0, baseline), str(values[index][1]),
				11, HUD_TEXT)
	_draw_description_hint(module)
	_draw_sell_target(module, quote)


func module_hp_text(module: ShipModule) -> String:
	## Valeur affichée dans la fiche : PV courants et part due au vaisseau.
	## Le dessin et les tests partagent le même formateur.
	if module == null or state == null:
		return ""
	return ShipState.format_hp_text(int(module.stat("HP", 0)), state.ship_bonus_hp(module))


func _draw_description_hint(module: ShipModule) -> void:
	var hint := status_hint(module)
	var color := HUD_DANGER if bool(hint.get("error", false)) \
		else HUD_ACCENT if bool(hint.get("status", false)) \
		else Color(0.55, 0.67, 0.74, 0.9)
	_hud_text(Vector2(20, 464), _fit_text(str(hint.get("text", "")), DESCRIPTION_HINT_WIDTH,
		DESCRIPTION_HINT_SIZE), DESCRIPTION_HINT_SIZE, color)


func _draw_sell_target(module: ShipModule, quote: Dictionary) -> void:
	## Même cible qu'avant (glisser-déposer ou clic) : elle reste visible à
	## vide, annonce le montant exact et passe au vert pendant le survol du
	## glissement. Un module vital ou premium affiche BLOQUÉ.
	var can_sell := module != null and bool(quote.get("ok", false))
	var dropping := not drag_id.is_empty() and SELL_RECT.has_point(drag_position)
	var hovered := _hover_key == "sell"
	var fill := Color(0.09, 0.16, 0.2, 0.92)
	var border := Color(0.55, 0.67, 0.74, 0.35)
	var text_color := Color(0.62, 0.72, 0.76, 0.85)
	var label := "VENDRE"
	if can_sell:
		var active := dropping or hovered
		fill = Color(0.06, 0.26, 0.19, 0.96) if active else Color(0.05, 0.18, 0.15, 0.9)
		border = HUD_ACCENT if active else Color(0.44, 0.94, 0.78, 0.55)
		text_color = HUD_ACCENT
		label = ("LÂCHER  +%d" if dropping else "VENDRE  +%d") % int(quote.get("refund", 0))
	elif module != null:
		fill = Color(0.22, 0.08, 0.08, 0.9)
		border = Color(1.0, 0.5, 0.4, 0.6)
		text_color = HUD_DANGER
		label = "BLOQUÉ"
	if can_sell and hovered:
		_draw_panel(SELL_RECT.grow(2.0), Color(0.44, 0.94, 0.78, 0.1),
			Color(0, 0, 0, 0), 12)
	_draw_panel(SELL_RECT, fill, border, 11)
	_hud_text(Vector2(SELL_RECT.position.x, SELL_RECT.position.y + 15), label, 9,
		text_color, SELL_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_containers() -> void:
	if state == null or state.containers.is_empty():
		return
	var hovered := _hover_key == "containers"
	_draw_panel(CONTAINER_RECT, HUD_FILL_RAISED if hovered else HUD_FILL_SOFT,
		HUD_BORDER_BRIGHT if hovered else HUD_BORDER, 8)
	_draw_hud_icon("capacity", CONTAINER_RECT.position + Vector2(13, 12), 5.5,
		HUD_ACCENT)
	_hud_text(Vector2(CONTAINER_RECT.position.x + 24, CONTAINER_RECT.position.y + 16),
		"CONTENEURS x%d" % state.containers.size(), 8, HUD_TEXT,
		CONTAINER_RECT.size.x - 30)


func _draw_controls() -> void:
	## Commandes HD aux zones des MButton du SWF (lancement élargi au cercle,
	## vente et conteneurs déplacés). Le bouton atelier n'apparaît qu'avec
	## quatre ingénieurs (Hangar.labIsVisible).
	_draw_action_button(SETTINGS_RECT, "settings", "settings", "RÉGLAGES")
	_draw_action_button(SHOP_RECT, "shop", "shop", "BOUTIQUE")
	_draw_action_button(MAP_RECT, "map", "map", "CARTE")
	_draw_action_button(MODULES_RECT, "modules", "modules", "MODULES")
	if lab_visible():
		_draw_action_button(LAB_RECT, "craft", "craft", "ATELIER")
	_draw_launch_button()


func _draw_action_button(rect: Rect2, key: String, icon: String, label: String) -> void:
	var hovered := _hover_key == key
	if hovered:
		_draw_panel(rect.grow(2.0), Color(0.44, 0.94, 0.78, 0.09),
			Color(0, 0, 0, 0), 12)
	_draw_panel(rect, HUD_FILL_RAISED if hovered else HUD_FILL,
		HUD_BORDER_BRIGHT if hovered else HUD_BORDER, 10)
	_draw_hud_icon(icon, Vector2(rect.get_center().x, rect.position.y + 18), 8.5,
		HUD_ACCENT if hovered else Color(0.72, 0.87, 0.9))
	_hud_text(Vector2(rect.position.x, rect.position.y + 45), label, 8,
		HUD_TEXT if hovered else HUD_MUTED, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_launch_button() -> void:
	var center := LAUNCH_RECT.get_center()
	var radius := LAUNCH_RECT.size.x * 0.5
	var hovered := _hover_key == "launch"
	if hovered:
		draw_circle(center, radius + 2.5, Color(0.44, 0.94, 0.78, 0.12),
			true, -1.0, true)
	draw_circle(center, radius, Color(0.03, 0.09, 0.14, 0.98), true, -1.0, true)
	draw_arc(center, radius - 1.0, 0.0, TAU, 64,
		HUD_BORDER_BRIGHT if hovered else Color(0.32, 0.74, 0.76, 0.55), 1.5, true)
	draw_arc(center, radius - 6.0, -2.6, -0.5, 24, Color(0.44, 0.94, 0.78, 0.35),
		2.0, true)
	_draw_hud_icon("rocket", center + Vector2(0, -4), 12.0, Color(0.92, 1.0, 0.98))
	_hud_text(Vector2(LAUNCH_RECT.position.x, center.y + 28), "LANCER", 9,
		HUD_TEXT, LAUNCH_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_lab_flash() -> void:
	## Le bouton atelier apparaît dans le HUD dès quatre ingénieurs : un cadre
	## animé et le message de `announce_lab_unlock` évitent que le joueur le
	## découvre par hasard.
	if _lab_flash_timer <= 0.0 or not lab_visible():
		return
	var alpha := clampf(_lab_flash_timer / LAB_FLASH_DURATION, 0.0, 1.0)
	draw_rect(LAB_RECT, Color(0.36, 0.95, 0.72, 0.18 * alpha), true, -1.0, true)
	draw_rect(LAB_RECT.grow(2.0), Color(0.36, 0.95, 0.72, 0.45 + 0.45 * alpha),
		false, 2.0, true)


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
	if SHIP_LEVEL_RECT.has_point(position) and state != null:
		_ship_upgrade_down = true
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
		## Cible active seulement si la vente est réellement possible : un
		## module vital ou premium garde sa sélection et affiche déjà la raison.
		if _can_sell_selected():
			_sell_down = true
			press_id = ""
			drag_id = ""
			queue_redraw()
		return
	var module_id := _module_at(position)
	if module_id.is_empty():
		selected_id = ""
		_status_message = ""
		_status_timer = 0.0
		selection_changed.emit("")
		press_id = ""
		queue_redraw()
		return
	selected_id = module_id
	_status_message = ""
	_status_timer = 0.0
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
	elif SHIP_UPGRADE_RECT.has_point(position):
		key = "ship_upgrade"
	elif SHIP_LEVEL_RECT.has_point(position):
		key = "ship_level"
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
	elif SELL_RECT.has_point(position) and _can_sell_selected():
		key = "sell"
	if key != _hover_key:
		_hover_key = key
		if not key.is_empty():
			Audio.play_sfx(3)


# --- HUD HD : panneaux, textes et icônes vectoriels -------------------------

func _panel_style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	## StyleBoxFlat antialiasé, mis en cache : les panneaux restent nets à toute
	## taille de fenêtre, sans dépendre de l'agrandissement des PNG du SWF.
	var key := "%s|%s|%d" % [fill.to_html(), border.to_html(), radius]
	var cached: Variant = _styles.get(key)
	if cached is StyleBoxFlat:
		return cached as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.corner_detail = 8
	style.anti_aliasing = true
	_styles[key] = style
	return style


func _draw_panel(rect: Rect2, fill: Color, border: Color, radius: int) -> void:
	draw_style_box(_panel_style(fill, border, radius), rect)


func _hud_text(position: Vector2, text: String, size: int, color: Color,
		width: float = -1.0, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(HangarAssets.font(), position, text, alignment, width, size, color)


func _fit_text(text: String, max_width: float, size: int) -> String:
	## Tronque proprement une ligne qui déborderait de son panneau. La police
	## embarquée est ASCII : `...` évite un glyphe de secours pour l'ellipse.
	var font_asset := HangarAssets.font()
	if font_asset == null or max_width <= 0.0:
		return text
	if font_asset.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_width:
		return text
	var clipped := text
	while clipped.length() > 1:
		clipped = clipped.left(clipped.length() - 1)
		if font_asset.get_string_size(clipped + "...", HORIZONTAL_ALIGNMENT_LEFT,
				-1, size).x <= max_width:
			break
	return clipped + "..."


func _draw_hud_icon(kind: String, center: Vector2, radius: float, color: Color) -> void:
	match kind:
		"fuel":
			_icon_fuel(center, radius, color)
		"capacity":
			_icon_capacity(center, radius, color)
		"crew":
			_icon_crew(center, radius, color)
		"planet":
			_icon_planet(center, radius, color)
		"crystal":
			_icon_crystal(center, radius, color)
		"settings":
			_icon_gear(center, radius, color)
		"shop":
			_icon_shop(center, radius, color)
		"map":
			_icon_map(center, radius, color)
		"modules":
			_icon_modules(center, radius, color)
		"craft":
			_icon_flask(center, radius, color)
		"rocket":
			_icon_rocket(center, radius, color)
		"star":
			_icon_star(center, radius, color)


func _icon_fuel(center: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.38, -r * 0.4),
		center + Vector2(r * 0.62, r * 0.08),
		center + Vector2(r * 0.46, r * 0.56),
		center + Vector2(0.0, r * 0.78),
		center + Vector2(-r * 0.46, r * 0.56),
		center + Vector2(-r * 0.62, r * 0.08),
		center + Vector2(-r * 0.38, -r * 0.4),
	]), color)


func _icon_capacity(center: Vector2, r: float, color: Color) -> void:
	## Trois plaques empilées : la capacité de soute.
	for index in range(3):
		var width := r * (1.5 - index * 0.2)
		var height := r * 0.3
		var y := center.y - r * 0.55 + index * r * 0.5
		draw_rect(Rect2(center.x - width / 2.0, y - height / 2.0, width, height), color)
		draw_circle(Vector2(center.x - width / 2.0, y), height / 2.0, color,
			true, -1.0, true)
		draw_circle(Vector2(center.x + width / 2.0, y), height / 2.0, color,
			true, -1.0, true)


func _icon_crew(center: Vector2, r: float, color: Color) -> void:
	## Tête et épaules : l'équipage / les modules embarqués.
	draw_circle(center + Vector2(0.0, -r * 0.38), r * 0.3, color, true, -1.0, true)
	var width := r * 1.3
	var height := r * 0.55
	var y := center.y + r * 0.45
	draw_rect(Rect2(center.x - width / 2.0, y - height / 2.0, width, height), color)
	draw_circle(Vector2(center.x - width / 2.0, y), height / 2.0, color, true, -1.0, true)
	draw_circle(Vector2(center.x + width / 2.0, y), height / 2.0, color, true, -1.0, true)


func _icon_planet(center: Vector2, r: float, color: Color) -> void:
	draw_set_transform(center, -0.35, Vector2(1.55, 0.5))
	draw_arc(Vector2.ZERO, r * 0.95, 0.0, TAU, 32, color, r * 0.14, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(center, r * 0.55, color, true, -1.0, true)


func _icon_crystal(center: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.62, -r * 0.12),
		center + Vector2(0.0, r * 0.82),
		center + Vector2(-r * 0.62, -r * 0.12),
	]), color)
	draw_line(center + Vector2(0.0, -r), center + Vector2(0.0, r * 0.82),
		Color(1, 1, 1, 0.35), 1.0, true)
	draw_line(center + Vector2(-r * 0.62, -r * 0.12),
		center + Vector2(r * 0.62, -r * 0.12), Color(1, 1, 1, 0.22), 1.0, true)


func _icon_gear(center: Vector2, r: float, color: Color) -> void:
	draw_arc(center, r * 0.6, 0.0, TAU, 32, color, r * 0.28, true)
	for index in range(8):
		var angle := index * TAU / 8.0
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(center + direction * r * 0.72, center + direction * r,
			color, r * 0.26, true)


func _icon_shop(center: Vector2, r: float, color: Color) -> void:
	draw_arc(center + Vector2(0.0, -r * 0.32), r * 0.34, PI, TAU, 20, color,
		r * 0.13, true)
	var top := center + Vector2(0.0, -r * 0.22)
	draw_colored_polygon(PackedVector2Array([
		top + Vector2(-r * 0.55, 0.0),
		top + Vector2(r * 0.55, 0.0),
		center + Vector2(r * 0.44, r * 0.62),
		center + Vector2(-r * 0.44, r * 0.62),
	]), color)


func _icon_map(center: Vector2, r: float, color: Color) -> void:
	var pin := center + Vector2(0.0, -r * 0.16)
	draw_arc(pin, r * 0.48, 0.0, TAU, 24, color, r * 0.2, true)
	draw_colored_polygon(PackedVector2Array([
		pin + Vector2(-r * 0.3, r * 0.22),
		pin + Vector2(r * 0.3, r * 0.22),
		pin + Vector2(0.0, r * 0.78),
	]), color)


func _icon_modules(center: Vector2, r: float, color: Color) -> void:
	for dx in [-1.0, 1.0]:
		for dy in [-1.0, 1.0]:
			var corner := center + Vector2(dx * r * 0.52, dy * r * 0.52)
			var half := r * 0.34
			draw_rect(Rect2(corner - Vector2(half, half), Vector2(half * 2.0, half * 2.0)),
				color, false, r * 0.14, true)


func _icon_flask(center: Vector2, r: float, color: Color) -> void:
	draw_rect(Rect2(center.x - r * 0.16, center.y - r * 0.88, r * 0.32, r * 0.5), color)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.62, r * 0.7),
		center + Vector2(r * 0.62, r * 0.7),
		center + Vector2(0.0, -r * 0.4),
	]), color)


func _icon_rocket(center: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.34, r * 0.12),
		center + Vector2(-r * 0.86, r * 0.78),
		center + Vector2(-r * 0.3, r * 0.6),
	]), color)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(r * 0.34, r * 0.12),
		center + Vector2(r * 0.86, r * 0.78),
		center + Vector2(r * 0.3, r * 0.6),
	]), color)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.2, r * 0.58),
		center + Vector2(r * 0.2, r * 0.58),
		center + Vector2(0.0, r * 1.05),
	]), Color(1.0, 0.72, 0.36, 0.95))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.42, -r * 0.12),
		center + Vector2(r * 0.34, r * 0.5),
		center + Vector2(-r * 0.34, r * 0.5),
		center + Vector2(-r * 0.42, -r * 0.12),
	]), color)
	draw_circle(center + Vector2(0.0, -r * 0.28), r * 0.17,
		Color(0.03, 0.1, 0.14, 0.95), true, -1.0, true)


func _icon_star(center: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(10):
		var angle := -PI / 2.0 + index * PI / 5.0
		var length := r if index % 2 == 0 else r * 0.45
		points.append(center + Vector2(cos(angle), sin(angle)) * length)
	draw_colored_polygon(points, color)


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
	if _ship_upgrade_down:
		var upgrade := SHIP_LEVEL_RECT.has_point(position)
		_ship_upgrade_down = false
		if upgrade:
			_upgrade_ship()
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
	if not drag_id.is_empty() and SELL_RECT.has_point(position):
		## Revente par glisser vers le panneau VENDRE, comme le cadre `trash`
		## de l'original. La description et le montant sont visibles pendant
		## tout le geste ; un module vital ou premium est refusé ici aussi.
		var quote := state.sell_preview(drag_id) if state != null else {}
		if bool(quote.get("ok", false)):
			var sell_id := drag_id
			drag_id = ""
			press_id = ""
			_sell_module(sell_id)
		else:
			selected_id = drag_id
			drag_id = ""
			press_id = ""
			_sell_down = false
			_status_message = str(quote.get("reason", "Vente impossible"))
			_status_error = true
			_status_timer = 2.5
			Audio.play_sfx(15)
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
	_ship_upgrade_down = false
	_sell_down = false
	_container_down = false
	queue_redraw()


func _can_sell_selected() -> bool:
	if state == null or selected_id.is_empty():
		return false
	return bool(state.sell_preview(selected_id).get("ok", false))


func _sell_selected() -> void:
	_sell_module(selected_id)


func _upgrade_ship() -> void:
	if state == null:
		return
	var result := state.upgrade_ship()
	var ok := bool(result.get("ok", false))
	_status_error = not ok
	_status_timer = 3.5
	if ok:
		var cost := int(result.get("cost", 0))
		var paid := " (-%d cristaux)" % cost
		_status_message = "Vaisseau NIV. %d : %d modules renforcés%s" % [
			int(result.get("level", state.ship_level)), int(result.get("modules", 0)), paid]
		Audio.play_sfx(18)
		state_changed.emit()
	else:
		_status_message = str(result.get("reason", "Amélioration impossible."))
		if _status_message.to_lower().contains("cristaux insuffisants"):
			_status_message += " — renforce les modules installés"
		Audio.play_sfx(15)
	queue_redraw()


func _sell_module(module_id: String) -> void:
	if state == null or module_id.is_empty():
		return
	var module := state.get_module(module_id)
	if module == null:
		return
	var result := state.sell_module(module_id)
	if bool(result.get("ok", false)):
		_status_message = "Vendu : +%d cristaux" % int(result.get("refund", 0))
		_status_error = false
		_status_timer = 2.5
		Audio.play_sfx(18)
		selected_id = ""
		drag_id = ""
		press_id = ""
		_sell_down = false
		selection_changed.emit("")
		state_changed.emit()
	else:
		## Le module reste en place : on le garde sélectionné pour que sa
		## description et le motif du refus restent lisibles.
		selected_id = module_id
		drag_id = ""
		press_id = ""
		_sell_down = false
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


func _store_bottom() -> float:
	if state != null and not state.containers.is_empty():
		return CONTAINER_RECT.position.y - STORE_ART_MAX_HALF - STORE_CONTAINER_GAP
	return STORE_BOTTOM_Y


func _store_spacing(count: int) -> float:
	var rows := maxi(1, int(ceil(float(count) / float(STORE_COLUMNS))))
	if rows <= 1:
		return 50.0
	return minf(50.0, (_store_bottom() - STORE_TOP_Y) / float(rows - 1))


func store_art_scale(count: int) -> float:
	## Échelle réelle du dessin : 72 % au plus, réduite pour garder un espace
	## entre les rangées quand le stock en contient beaucoup (24 modules et
	## plus). Utilisée par le dessin, les surlignages et les tests.
	var vertical := (_store_spacing(count) - STORE_ROW_GAP) / (STORE_ART_HALF * 2.0)
	return clampf(minf(STORE_ART_SCALE, vertical), STORE_MIN_ART_SCALE, STORE_ART_SCALE)


func store_frame_scale(count: int) -> float:
	## Cadre de sélection : un peu plus grand que l'art, mais jamais au point de
	## mordre la rangée voisine quand le stock est très dense.
	var by_gap := (_store_spacing(count) - 2.0) / 54.0
	return clampf(minf(1.0, minf(store_art_scale(count) + 0.2, by_gap)), 0.1, 1.0)


func _store_position(index: int, count: int) -> Vector2:
	# Acceptor.realignAll() pour `defaultAcceptor` : pas de 50 px, 3 colonnes
	# centrées dans le panneau. L'art réduit laisse 16 px de marge de chaque
	# côté ; les rangées se resserrent pour rester au-dessus du bouton des
	# conteneurs quand il est visible.
	var spacing_y := _store_spacing(count)
	var column := index % STORE_COLUMNS
	var row := index / STORE_COLUMNS
	return Vector2(STORE_HUD_RECT.position.x + STORE_GRID_LEFT + column * 50,
		STORE_TOP_Y + row * spacing_y)


func _mouse_entered() -> void:
	mouse_inside = true


func _mouse_exited() -> void:
	mouse_inside = false
	_hover_key = ""
	if drag_id.is_empty():
		queue_redraw()
