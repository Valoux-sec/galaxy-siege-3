class_name CraftOverlay
extends Control
## Atelier (route `craft`), d'après CraftRoom.as.
##
## Le décor (machine, bras, panneau du stock, DescriptionFrame, boutons) est
## rendu par le SceneView de l'étape 1 ; cette couche gère la répartition des
## cristaux R/G/B entre les ingénieurs, l'aperçu du module et la fabrication.
##
## Règles reprises de l'original :
## - un cristal alloué occupe un ingénieur : `R+G+B <= engineers` ;
## - il faut au moins un cristal de chaque couleur (NEED_RC/NEED_GC/NEED_BC) ;
## - module type 50, niveau `R+G+B-2`, dégâts `R+1`, portée `95+25G`, balles `B`,
##   PV `5+2(R+G+B)`, prix `4(R+G+B)` (voir ModuleCatalog._crafted_stats) ;
## - la fabrication consomme les cristaux et dépose le module dans le stock.

signal state_changed
signal back_requested

## Boutons de la scène `craft` (scenes.json) : rectangles des MButton.
const PLUS_G := Rect2(652, 113, 66, 52)
const PLUS_R := Rect2(652, 206, 66, 52)
const PLUS_B := Rect2(652, 299, 66, 52)
const MINUS_G := Rect2(266, 284, 66, 64)
const MINUS_R := Rect2(342, 284, 66, 64)
const MINUS_B := Rect2(417, 284, 66, 64)
const GO_RECT := Rect2(678, 415, 60, 52)
const CLOSE_RECT := Rect2(750, 415, 60, 52)

## `platform` est à (375, 235) ; `container` et `circle` à y -55/-56.
const MACHINE_CENTER := Vector2(375, 179)
## Le DescriptionFrame d'origine (179, 433) est encombré par le décor du stock
## et les cristaux de la machine ; le panneau du module est donc dessiné dans
## le quartier libre à droite, sous les boutons.
const PANEL_X := 470.0
const PANEL_Y := 408.0
const CRAFT_DURATION := 2.0

const RED := Color(1.0, 0.42, 0.38)
const GREEN := Color(0.46, 0.95, 0.55)
const BLUE := Color(0.48, 0.7, 1.0)

var state: ShipState = null
var catalog: ModuleCatalog = null
var red := 0
var green := 0
var blue := 0
var status := ""
var status_error := false
var mouse_position := Vector2.ZERO
var _hover_key := ""
var _touch_active := false
var _playing := false
var _play_time := 0.0
var _play_phase := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(true)
	queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	catalog = value.catalog if value != null else ModuleCatalog.new()
	red = 0
	green = 0
	blue = 0
	status = ""
	status_error = false
	_playing = false
	_play_time = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not _playing:
		return
	_play_time += delta
	_play_phase += delta
	queue_redraw()
	if _play_time >= CRAFT_DURATION:
		_finish_craft()


# --- Contrôles -------------------------------------------------------------

func _allocated_total() -> int:
	return red + green + blue


func _can_increase(count: int) -> bool:
	## CraftRoom.canIncrease : max(1,R)+max(1,G)+max(1,B) < engineers, donc
	## l'ajout reste refusé tant que le total dépasserait les ingénieurs.
	if count == 0:
		return true
	if state == null:
		return false
	return maxi(1, red) + maxi(1, green) + maxi(1, blue) < state.engineers


func _available(color: String) -> int:
	if state == null:
		return 0
	match color:
		"R":
			return state.crystals_r
		"G":
			return state.crystals_g
		_:
			return state.crystals_b


func _selected(color: String) -> int:
	match color:
		"R":
			return red
		"G":
			return green
		_:
			return blue


func _add(color: String) -> void:
	if _playing or state == null:
		return
	var current := _selected(color)
	if not _can_increase(current):
		status = "Plus d'ingénieur disponible (%d)" % state.engineers
		status_error = true
		Audio.play_sfx(15)
		queue_redraw()
		return
	if current >= _available(color):
		status = DataStore.get_text("NOCRYSTALS", "default")
		status_error = true
		Audio.play_sfx(15)
		queue_redraw()
		return
	match color:
		"R":
			red += 1
		"G":
			green += 1
		_:
			blue += 1
	status = ""
	Audio.play_sfx(2)
	queue_redraw()


func _remove(color: String) -> void:
	if _playing:
		return
	match color:
		"R":
			if red > 1:
				red -= 1
		"G":
			if green > 1:
				green -= 1
		_:
			if blue > 1:
				blue -= 1
	Audio.play_sfx(2)
	status = ""
	queue_redraw()


func _craft_error() -> String:
	## CraftRoom.getErrorMessage : la première couleur manquante bloque.
	if red <= 0:
		return "NEED_RC"
	if green <= 0:
		return "NEED_GC"
	if blue <= 0:
		return "NEED_BC"
	return ""


func preview_module() -> ShipModule:
	if catalog == null:
		return null
	if red <= 0 or green <= 0 or blue <= 0:
		return null
	var level := _allocated_total() - 2
	if level < 1 or level > ProgressRules.CATALOG_MAX_LEVEL:
		return null
	return catalog.make_module(50, level, "store", Vector2i(-1, -1), 0,
		{"R": red, "G": green, "B": blue})


func request_craft() -> void:
	## CraftRoom.go : vérifie, puis lance la séquence de fabrication.
	if _playing or state == null:
		return
	var message := _craft_error()
	if not message.is_empty():
		status = DataStore.get_text(message, "default").replace("\n", " ")
		status_error = true
		Audio.play_sfx(15)
		queue_redraw()
		return
	if preview_module() == null:
		status = "Niveau maximal de l'atelier atteint (%d cristaux)" \
			% ProgressRules.CATALOG_MAX_LEVEL
		status_error = true
		Audio.play_sfx(15)
		queue_redraw()
		return
	_playing = true
	_play_time = 0.0
	_play_phase = 0.0
	status = ""
	status_error = false
	Audio.play_sfx(28)
	queue_redraw()


func _finish_craft() -> void:
	_playing = false
	if state == null:
		return
	var result := state.craft_module(red, green, blue)
	if bool(result.get("ok", false)):
		status = "Module fabriqué : niveau %d (stock)" % int(result.get("level", 0))
		status_error = false
		red = 0
		green = 0
		blue = 0
		Audio.play_sfx(18)
		state_changed.emit()
	else:
		status = str(result.get("reason", "Fabrication impossible"))
		status_error = true
		Audio.play_sfx(15)
	queue_redraw()


# --- Dessin ----------------------------------------------------------------

func _draw() -> void:
	_draw_crystal_stock()
	_draw_allocation()
	_draw_controls()
	_draw_machine()
	_draw_engineers()
	_draw_description()
	_draw_button_hint()


func _draw_crystal_stock() -> void:
	var font := HangarAssets.font()
	for entry in [["G", PLUS_G, GREEN], ["R", PLUS_R, RED], ["B", PLUS_B, BLUE]]:
		var key: String = entry[0]
		var rect: Rect2 = entry[1]
		var color: Color = entry[2]
		draw_string(font, Vector2(rect.position.x + 4, rect.position.y + 38),
			"x%d" % _available(key), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 11,
			color)
		if rect.has_point(mouse_position) and not _playing:
			draw_rect(rect, Color(1, 1, 1, 0.07), true)


func _draw_allocation() -> void:
	var font := HangarAssets.font()
	for entry in [["G", MINUS_G, 300.0, GREEN], ["R", MINUS_R, 375.0, RED], ["B", MINUS_B, 450.0, BLUE]]:
		var key: String = entry[0]
		var rect: Rect2 = entry[1]
		var label_x: float = entry[2]
		var color: Color = entry[3]
		var amount := _selected(key)
		draw_string(font, Vector2(label_x - 20, 352), "x%d" % amount,
			HORIZONTAL_ALIGNMENT_CENTER, 40, 12, color)
		draw_string(font, Vector2(rect.position.x + 4, rect.position.y + 22), key,
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8, 10, color)
		if rect.has_point(mouse_position) and not _playing:
			draw_rect(rect, Color(1, 1, 1, 0.07), true)


func _draw_controls() -> void:
	## Les MButton 145/146/147 (et leurs "-") sont des animations de la scène
	## d'origine : le rendu statique les laisse invisibles sur le fond bleu, on
	## redessine donc des pastilles cliquables aux mêmes positions.
	var font := HangarAssets.font()
	for entry in [[PLUS_G, GREEN, "+"], [PLUS_R, RED, "+"], [PLUS_B, BLUE, "+"],
			[MINUS_G, GREEN, "-"], [MINUS_R, RED, "-"], [MINUS_B, BLUE, "-"]]:
		var rect: Rect2 = entry[0]
		var color: Color = entry[1]
		var glyph: String = entry[2]
		var center := rect.get_center()
		var radius := 20.0
		var hovered := rect.has_point(mouse_position) and not _playing
		draw_circle(center, radius, Color(0.03, 0.07, 0.12, 0.82))
		draw_circle(center, radius, Color(color.r, color.g, color.b,
			0.95 if hovered else 0.6), false, 2.0, true)
		draw_string(font, center + Vector2(-radius, 8), glyph, HORIZONTAL_ALIGNMENT_CENTER,
			radius * 2.0, 16 if glyph == "+" else 18,
			Color(color.r, color.g, color.b, 1.0 if hovered else 0.9))


func _draw_machine() -> void:
	var font := HangarAssets.font()
	var message := _craft_error()
	if not message.is_empty() and not _playing:
		draw_string(font, Vector2(275, 158), DataStore.get_text(message, "default").replace("\n", " "),
			HORIZONTAL_ALIGNMENT_CENTER, 200, 10, Color(1.0, 0.78, 0.45, 0.9))
		return
	var module := preview_module()
	if module == null:
		return
	var range_value := float(module.stat("range", 0))
	if range_value > 0.0:
		var color := Color(0.42, 0.95, 0.82)
		draw_arc(MACHINE_CENTER, range_value, 0.0, TAU, 96, Color(0, 0, 0, 0.30), 4.0, true)
		draw_arc(MACHINE_CENTER, range_value, 0.0, TAU, 96,
			Color(color.r, color.g, color.b, 0.62), 2.0, true)
	var alpha := 0.55
	if _playing:
		# tnt/phase de CraftRoom.update : le module s'opacifie, tremble, puis
		# la machine clignote jusqu'à la fin de la fabrication.
		var progress := clampf(_play_time / CRAFT_DURATION, 0.0, 1.0)
		alpha = lerpf(0.55, 1.0, clampf(progress * 2.5, 0.0, 1.0))
		var pulse := absf(sin(_play_phase * 18.0))
		for side in [-1.0, 1.0]:
			var direction := Vector2(side, sin(_play_phase * 26.0) * 0.35).normalized()
			draw_line(MACHINE_CENTER, MACHINE_CENTER + direction * (range_value + 40.0),
				Color(1.0, 0.95, 0.7, 0.25 + pulse * 0.35), 2.0, true)
		draw_circle(MACHINE_CENTER, 34.0 + pulse * 12.0,
			Color(1.0, 0.92, 0.6, 0.10 + pulse * 0.18))
	var center := MACHINE_CENTER
	if _playing:
		var jitter := 2.0
		center += Vector2(randf() * 2.0 - 1.0, randf() * 2.0 - 1.0) * jitter
	_draw_module(module, center, alpha)
	if not _playing:
		draw_string(font, Vector2(275, 372),
			DataStore.get_text("CRAFTED", "default"), HORIZONTAL_ALIGNMENT_CENTER,
			200, 9, Color(0.8, 0.9, 0.86, 0.8))


func _draw_module(module: ShipModule, center: Vector2, alpha: float) -> void:
	var layers := HangarAssets.module_layers(module)
	var art_rotation := HangarAssets.MODULE_ART_ROTATION
	for value in layers:
		var layer: Dictionary = value
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		var offset: Vector2 = layer.get("offset", Vector2.ZERO)
		var size := texture.get_size()
		draw_set_transform(center + offset.rotated(art_rotation),
			float(layer.get("rotation", 0.0)) + art_rotation,
			layer.get("scale", Vector2.ONE))
		draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_engineers() -> void:
	var font := HangarAssets.font()
	var label := DataStore.get_text("INGENERS", "default").replace("\n", " ")
	# Colonne de droite, sous le bouton +B : la zone du DescriptionFrame est
	# occupée par le panneau du module et la ligne d'allocation.
	draw_string(font, Vector2(470, 370), label, HORIZONTAL_ALIGNMENT_LEFT, 230, 9,
		Color(0.72, 0.88, 0.82, 0.9))
	var used := _allocated_total()
	var total := state.engineers if state != null else 0
	var color := Color(0.92, 0.98, 0.9) if used <= total else Color(1.0, 0.5, 0.42)
	draw_string(font, Vector2(470, 387), "%d/%d" % [used, total],
		HORIZONTAL_ALIGNMENT_LEFT, 60, 13, color)


func _draw_description() -> void:
	var font := HangarAssets.font()
	var module := preview_module()
	if not status.is_empty():
		var color := Color(1.0, 0.58, 0.48, 0.95) if status_error \
			else Color(0.54, 0.97, 0.72, 0.95)
		draw_string(font, Vector2(PANEL_X, PANEL_Y + 60), status,
			HORIZONTAL_ALIGNMENT_LEFT, 240, 9, color)
	if module == null:
		draw_string(font, Vector2(PANEL_X, PANEL_Y),
			"Répartissez au moins un cristal\nde chaque couleur",
			HORIZONTAL_ALIGNMENT_LEFT, 210, 10, Color(0.72, 0.86, 0.9, 0.9))
		return
	var title := DataStore.get_text(module.name_key, "default")
	if title.is_empty():
		title = module.name_key
	draw_string(font, Vector2(PANEL_X, PANEL_Y),
		"%s  ·  niveau %d" % [title, module.level],
		HORIZONTAL_ALIGNMENT_LEFT, 210, 12, Color("#86ffe0"))
	var values: Array = [
		["Prix", str(module.price)],
		["PV", str(int(module.stat("HP", 0)))],
		["Dégâts", str(int(module.stat("damage", 0)))],
		["Portée", str(int(module.stat("range", 0)))],
		["Balles", str(int(module.stat("bulletsCount", 0)))],
	]
	var index := 0
	for pair in values:
		var column := index % 3
		var row := index / 3
		draw_string(font, Vector2(PANEL_X + column * 72, PANEL_Y + 16 + row * 15),
			"%s : %s" % [pair[0], pair[1]], HORIZONTAL_ALIGNMENT_LEFT, 70, 9,
			Color(0.83, 0.92, 0.97, 0.95))
		index += 1
	draw_string(font, Vector2(PANEL_X, PANEL_Y + 16 + 2 * 15),
		"Un cristal par ingénieur",
		HORIZONTAL_ALIGNMENT_LEFT, 210, 8, Color(0.6, 0.76, 0.84, 0.85))


func _draw_button_hint() -> void:
	if GO_RECT.has_point(mouse_position) and not _playing:
		draw_rect(GO_RECT, Color(0.36, 0.95, 0.72, 0.16), true)
	if CLOSE_RECT.has_point(mouse_position):
		draw_rect(CLOSE_RECT, Color(1, 1, 1, 0.08), true)
	if _playing:
		draw_string(HangarAssets.font(), Vector2(275, 460), "Fabrication en cours…",
			HORIZONTAL_ALIGNMENT_CENTER, 200, 9, Color(1.0, 0.9, 0.6, 0.9))


# --- Entrée ----------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _touch_active:
			return
		mouse_position = (event as InputEventMouseMotion).position
		_update_hover()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		if _touch_active:
			return
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			mouse_position = mouse.position
			_click(mouse.position)
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			mouse_position = touch.position
			_click(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		mouse_position = (event as InputEventScreenDrag).position
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			Audio.play_sfx(2)
			back_requested.emit()
			accept_event()


func _update_hover() -> void:
	var key := ""
	for entry in [["go", GO_RECT], ["close", CLOSE_RECT], ["plusG", PLUS_G],
			["plusR", PLUS_R], ["plusB", PLUS_B], ["minusG", MINUS_G],
			["minusR", MINUS_R], ["minusB", MINUS_B]]:
		if (entry[1] as Rect2).has_point(mouse_position):
			key = str(entry[0])
			break
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)


func _click(position: Vector2) -> void:
	if CLOSE_RECT.has_point(position):
		Audio.play_sfx(2)
		back_requested.emit()
	elif GO_RECT.has_point(position):
		request_craft()
	elif PLUS_G.has_point(position):
		_add("G")
	elif PLUS_R.has_point(position):
		_add("R")
	elif PLUS_B.has_point(position):
		_add("B")
	elif MINUS_G.has_point(position):
		_remove("G")
	elif MINUS_R.has_point(position):
		_remove("R")
	elif MINUS_B.has_point(position):
		_remove("B")
	queue_redraw()
