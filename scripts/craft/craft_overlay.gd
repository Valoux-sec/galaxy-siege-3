class_name CraftOverlay
extends Control

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")
## Couche interactive de l'atelier (`CraftRoom.as`).
##
## Répartition des cristaux R/G/B dans la limite des ingénieurs, aperçu du
## module type 50 et fabrication vers le stock. Les zones cliquables reprennent
## les boutons de la scène `craft` : les trois cristaux de la colonne droite
## (`addG/R/B`), les cristaux alloués sur la plateforme (`removeG/R/B`), puis OK
## et retour en bas à droite. Les `showCrystalsShop` (achat de cristaux) ne
## sont pas portés et répondent par un message.
##
## Règles de l'original :
## - CraftRoom.canIncrease : une couleur à zéro est toujours ajoutable (elle ne
##   change pas la somme `max(1,R) + max(1,G) + max(1,B)`), sinon
##   `max(1,R) + max(1,G) + max(1,B) < engineers` ;
## - addR/G/B refuse un cristal manquant (ShopItem.showNoEnoughtCrystals) ;
## - removeR/G/B ne descend jamais sous 1 ;
## - updateModule n'affiche l'aperçu que si R, G et B valent au moins 1.

signal state_changed
signal back_requested

## `addG/addR/addB` : les cristaux de la colonne droite (MButton anim
## 145/146/147), rect (-33, -26, 66, 52) autour de (685, 139/232/325).
const ADD_RECTS := {
	"G": Rect2(652, 113, 66, 52),
	"R": Rect2(652, 206, 66, 52),
	"B": Rect2(652, 299, 66, 52),
}
## `removeG/removeR/removeB` : les cristaux alloués sur la plateforme
## (299/375/450, 322), rect (-33, -38, 66, 64).
const REMOVE_RECTS := {
	"G": Rect2(266, 284, 66, 64),
	"R": Rect2(342, 284, 66, 64),
	"B": Rect2(417, 284, 66, 64),
}
## `go` et `closeCurrentScene` : (709, 441) et (781, 441), rect 60 x 52.
static var OK_RECT := UIGeometry.rect("craft", "OK_RECT")
static var BACK_RECT := UIGeometry.rect("craft", "BACK_RECT")
## `showCrystalsShop` (achat de cristaux intégré à la plateforme) :
## (621, 146/232/332), rect (-18, -24, 38, 44).
const SHOP_RECTS := {
	"G": Rect2(603, 122, 38, 44),
	"R": Rect2(603, 208, 38, 44),
	"B": Rect2(603, 308, 38, 44),
}
## `platform` (375, 235) + `container` (0, -55) : module d'aperçu.
static var PREVIEW_POSITION := UIGeometry.vector("craft", "PREVIEW_POSITION")
## La portée réelle peut monter à 420 px avec 40 ingénieurs : l'anneau dessiné
## est borné pour ne jamais sortir du stage. La valeur exacte reste dans la
## ligne « Portée » de la description.
const MAX_PREVIEW_RANGE := 150.0
## `platform` + `message` (0, -75) : messages NEED_*.
static var MESSAGE_POSITION := UIGeometry.vector("craft", "MESSAGE_POSITION")
## Décalé à droite du panneau de description (qui monte jusqu'à x=434) pour
## que le compteur et son alerte restent entièrement lisibles.
static var ENGINEERS_POSITION := UIGeometry.vector("craft", "ENGINEERS_POSITION")
## DescriptionFrame : panneau (179, 433) + (80, 1) et portrait (125, 431).
## `descFrame` (179, 433) : panneau (80, 1), portrait `image` (-135, -11),
## titre (24, -29), lignes `txt1..4` aux quatre coins du panneau et `txt5`
## sous elles pour la recharge du module fabriqué. Le panneau de 351 x 106
## descendait sous le stage (bas à 487) : l'ensemble est remonté de 20 px pour
## rester entièrement visible, sans toucher aux boutons de retrait (bas 348).
static var DESC_PANEL_POSITION := UIGeometry.vector("craft", "DESC_PANEL_POSITION")
static var DESC_PORTRAIT_POSITION := UIGeometry.vector("craft", "DESC_PORTRAIT_POSITION")
const DESC_PORTRAIT_SCALE := 1.0
const DESC_LINES := [Vector2(90, 402), Vector2(218, 402), Vector2(90, 417), Vector2(218, 417),
	Vector2(90, 432)]
const DESC_TEXT_COLOR := Color(0.85, 0.93, 0.97, 0.94)

const ROW_ORDER := ["G", "R", "B"]
## `crystallsG/R/B` : cristaux restants, à gauche de chaque cristal d'ajout.
const REMAINING_Y := {"G": 161.0, "R": 254.0, "B": 347.0}
## `crystallsGa/Ra/Ba` : cristaux alloués, sur la plateforme.
const SLOT_X := {"G": 300.0, "R": 375.0, "B": 450.0}

var state: ShipState = null
var red := 0
var green := 0
var blue := 0
var mouse_position := Vector2.ZERO
var status_message := ""
var status_error := false

var _alert_timer := 0.0
## FlyText : messages éphémères au-dessus du bouton cliqué.
var _fly_texts: Array = []
var _down_key := ""
var _hover_key := ""
var _touch_active := false
var _preview: ShipModule = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(true)
	queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	clear_allocation()
	status_message = ""
	status_error = false
	_alert_timer = 0.0
	_fly_texts.clear()
	_down_key = ""
	_hover_key = ""
	queue_redraw()


func clear_allocation() -> void:
	## CraftRoom.reset() : la répartition repart de zéro à chaque entrée et
	## après chaque fabrication.
	red = 0
	green = 0
	blue = 0
	_refresh_preview()
	queue_redraw()


func _refresh_preview() -> void:
	## L'aperçu ne dépend que de la répartition : il est reconstruit quand elle
	## change, pas à chaque image.
	_preview = state.craft_preview(red, green, blue) if state != null else null


func total() -> int:
	return red + green + blue


func color_value(color: String) -> int:
	match color:
		"R":
			return red
		"G":
			return green
		"B":
			return blue
	return 0


func remaining(color: String) -> int:
	## Cristaux encore disponibles pour cette couleur (crystallsR/G/B).
	if state == null:
		return 0
	return maxi(0, _crystals(color) - color_value(color))


func can_increase(color: String) -> bool:
	if state == null:
		return false
	if color_value(color) == 0:
		return true
	return maxi(1, red) + maxi(1, green) + maxi(1, blue) < state.engineers


func can_decrease(color: String) -> bool:
	return color_value(color) > 1


func error_key() -> String:
	## CraftRoom.getErrorMessage, dans le même ordre.
	if red <= 0:
		return "NEED_RC"
	if green <= 0:
		return "NEED_GC"
	if blue <= 0:
		return "NEED_BC"
	return ""


func preview_module() -> ShipModule:
	return _preview


func add(color: String) -> bool:
	## CraftRoom.addR/addG/addB.
	if state == null:
		return false
	if not can_increase(color):
		_alert()
		return false
	if remaining(color) <= 0:
		_status(DataStore.get_text("NOCRYSTALS", "default"), true,
			(ADD_RECTS[color] as Rect2).get_center())
		Audio.play_sfx(15)
		return false
	_set_color(color, color_value(color) + 1)
	_refresh_preview()
	queue_redraw()
	return true


func remove(color: String) -> bool:
	## CraftRoom.removeR/removeG/removeB : jamais sous un cristal.
	if not can_decrease(color):
		return false
	_set_color(color, color_value(color) - 1)
	_refresh_preview()
	queue_redraw()
	return true


func craft() -> Dictionary:
	## CraftRoom.go() : la fabrication range le module type 50 dans le stock.
	if state == null:
		return {"ok": false, "reason": "no_state"}
	var result := state.craft_module(red, green, blue)
	var reason := str(result.get("reason", ""))
	if not bool(result.get("ok", false)):
		if reason == "INGENERS":
			_alert()
		else:
			var text := DataStore.get_text(reason, "default")
			_status(text if not text.is_empty() else reason, true,
				OK_RECT.get_center())
			Audio.play_sfx(15)
		return result
	var title := DataStore.get_text("CRAFTED", "default")
	if title.is_empty():
		title = "CRAFTED"
	_status("%s · niveau %d → stock" % [title, int(result.get("level", 1))],
		false, OK_RECT.get_center())
	Audio.play_sfx(18)
	clear_allocation()
	state_changed.emit()
	return result


func _set_color(color: String, value: int) -> void:
	match color:
		"R":
			red = value
		"G":
			green = value
		"B":
			blue = value


func _crystals(color: String) -> int:
	if state == null:
		return 0
	match color:
		"R":
			return state.crystals_r
		"G":
			return state.crystals_g
		"B":
			return state.crystals_b
	return 0


func _alert() -> void:
	## `enginersAlert` : la limite d'ingénieurs est atteinte.
	_alert_timer = 0.7
	Audio.play_sfx(15)
	queue_redraw()


func _status(text: String, is_error: bool, position: Vector2) -> void:
	## FlyText.flyText : le message NEED_* reste sur une ligne, au-dessus du
	## bouton cliqué.
	status_message = text.replace("\n", " ")
	status_error = is_error
	_fly_texts.append({
		"text": status_message,
		"position": position,
		"timer": 0.9,
		"error": is_error,
	})
	if _fly_texts.size() > 4:
		_fly_texts.pop_front()
	queue_redraw()


func _process(delta: float) -> void:
	var active := false
	if _alert_timer > 0.0:
		_alert_timer = maxf(0.0, _alert_timer - delta)
		active = true
	var index := _fly_texts.size() - 1
	while index >= 0:
		var entry: Dictionary = _fly_texts[index]
		entry["timer"] = float(entry["timer"]) - delta
		if float(entry["timer"]) <= 0.0:
			_fly_texts.remove_at(index)
		else:
			active = true
		index -= 1
	if active:
		queue_redraw()


# --- Dessin ----------------------------------------------------------------

func _draw() -> void:
	if state == null:
		return
	_draw_preview()
	_draw_remaining_counts()
	_draw_allocation_counts()
	_draw_engineers()
	_draw_message()
	_draw_description()
	_draw_fly_texts()
	_draw_hover()


func preview_range_radius(range_value: float) -> float:
	## Rayon effectivement dessiné : les portées normales sont conservées, les
	## très grandes portées saturent au bord du stage.
	return clampf(range_value, 0.0, MAX_PREVIEW_RANGE)


func _draw_preview() -> void:
	var module := preview_module()
	if module == null:
		return
	var range_value := float(module.stat("range", 0))
	if range_value > 0.0:
		draw_arc(PREVIEW_POSITION, preview_range_radius(range_value), 0.0, TAU, 96,
			Color(0.24, 0.86, 0.68, 0.16), 1.0, true)
	# Module.getNew place le module à alpha 0.5 dans CraftRoom.updateModule.
	HangarAssets.draw_layers(self, PREVIEW_POSITION,
		HangarAssets.module_layers(module,
			state.ship_level if state != null else module.level), 1.0, 0.5)


func _draw_fly_texts() -> void:
	## `FlyText` : le texte monte et s'efface au-dessus du bouton cliqué.
	var font_asset := HangarAssets.font()
	for entry in _fly_texts:
		var timer := float(entry["timer"])
		var position: Vector2 = entry["position"]
		var color := Color(1.0, 0.55, 0.45, minf(1.0, timer * 1.6)) \
			if bool(entry.get("error", true)) \
			else Color(0.55, 0.98, 0.72, minf(1.0, timer * 1.6))
		var text := str(entry["text"])
		var baseline := position + Vector2(-100.0, -30.0 - (0.9 - timer) * 24.0)
		draw_string(font_asset, baseline + Vector2(1, 1), text,
			HORIZONTAL_ALIGNMENT_CENTER, 200.0, 9, Color(0, 0, 0, 0.7))
		draw_string(font_asset, baseline, text,
			HORIZONTAL_ALIGNMENT_CENTER, 200.0, 9, color)


func _draw_counter(text: String, position: Vector2, alignment: int, width: float,
		alpha: float = 0.95) -> void:
	## Champs `crystalls*` (bordure alpha 0,46/0,53) : texte clair et ombre.
	var font_asset := HangarAssets.font()
	draw_string(font_asset, position + Vector2(1, 1), text, alignment, width, 9,
		Color(0, 0, 0, 0.75 * alpha))
	draw_string(font_asset, position, text, alignment, width, 9,
		Color(1, 1, 1, alpha))


func _draw_remaining_counts() -> void:
	## `crystallsG/R/B` : `x(cristaux restants)`, à gauche du cristal d'ajout.
	for color in ROW_ORDER:
		var y: float = REMAINING_Y[color]
		_draw_counter("x%d" % remaining(color), Vector2(669, y + 4.0),
			HORIZONTAL_ALIGNMENT_LEFT, 48.0)


func _draw_allocation_counts() -> void:
	## `crystallsGa/Ra/Ba` : `x(cristaux alloués)`, sur la plateforme.
	for color in ROW_ORDER:
		var x: float = SLOT_X[color]
		_draw_counter("x%d" % color_value(color), Vector2(x - 24.0, 336.0),
			HORIZONTAL_ALIGNMENT_CENTER, 48.0)


func _draw_engineers() -> void:
	var label := DataStore.get_text("INGENERS", "default").replace("\n", " ")
	if label.is_empty():
		label = "Ingeners involved:"
	if _alert_timer > 0.0:
		_draw_counter("%s %d/%d" % [label, total(), state.engineers],
			Vector2(ENGINEERS_POSITION.x - 70.0, ENGINEERS_POSITION.y + 4.0),
			HORIZONTAL_ALIGNMENT_CENTER, 140.0, 0.98)
		draw_rect(Rect2(ENGINEERS_POSITION.x - 70.0, ENGINEERS_POSITION.y - 8.0,
			140.0, 16.0), Color(1.0, 0.42, 0.32, 0.22), true)
	else:
		_draw_counter("%s %d/%d" % [label, total(), state.engineers],
			Vector2(ENGINEERS_POSITION.x - 70.0, ENGINEERS_POSITION.y + 4.0),
			HORIZONTAL_ALIGNMENT_CENTER, 140.0, 0.56)


func _draw_message() -> void:
	var key := error_key()
	if key.is_empty():
		return
	var text := DataStore.get_text(key, "default")
	if text.is_empty():
		return
	var lines := text.split("\n")
	var font_asset := HangarAssets.font()
	var y := MESSAGE_POSITION.y - (lines.size() - 1) * 6.0
	for line in lines:
		draw_string(font_asset, Vector2(MESSAGE_POSITION.x - 80.0, y), line,
			HORIZONTAL_ALIGNMENT_CENTER, 160.0, 9, Color(1.0, 0.74, 0.46, 0.95))
		y += 12.0


func description_lines() -> Array:
	## Lignes de `Module.getDescText()` affichées par l'atelier. Le type 50 n'a
	## ni capacité ni carburant ; sa recharge de 90 frames vaut 1.50 s.
	var module := preview_module()
	if module == null:
		return []
	var lines: Array = [
		"Prix : %d" % module.price,
		"PV : %d" % int(module.stat("HP", 0)),
		"Dégâts : %d" % int(module.stat("damage", 0)),
		"Portée : %d" % int(module.stat("range", 0)),
	]
	var delay := int(module.stat("delay", 0))
	if delay > 0:
		lines.append("Recharge : %.2f s" % (float(delay) / 60.0))
	return lines


func _draw_description() -> void:
	var module := preview_module()
	if module == null:
		return
	var panel := HangarAssets.texture(77)
	if panel != null:
		var panel_size := panel.get_size()
		draw_texture_rect(panel,
			Rect2(DESC_PANEL_POSITION - panel_size / 2.0, panel_size), false,
			Color(1, 1, 1, 0.95))
	var portrait := HangarAssets.texture(156)
	if portrait != null:
		var portrait_size := portrait.get_size()
		draw_set_transform(DESC_PORTRAIT_POSITION, 0.0,
			Vector2(DESC_PORTRAIT_SCALE, DESC_PORTRAIT_SCALE))
		draw_texture_rect(portrait, Rect2(-portrait_size / 2.0, portrait_size),
			false, Color(1, 1, 1, 0.95))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font_asset := HangarAssets.font()
	# Module.getTitle : `<nom> <LEVEL_D>` ; les lignes de getDescText occupent
	# les quatre coins du panneau puis la cinquième ligne, sous les autres.
	var title := DataStore.get_text(module.name_key, "default")
	if title.is_empty():
		title = module.name_key
	var level_text := DataStore.get_text("LEVEL_D", "default")
	if level_text.is_empty():
		level_text = "(level %)"
	draw_string(font_asset, Vector2(75, 388),
		"%s %s" % [title, level_text.replace("%", str(module.level))],
		HORIZONTAL_ALIGNMENT_CENTER, 256.0, 11, Color("#f2e6ff"))
	var lines := description_lines()
	for index in mini(lines.size(), DESC_LINES.size()):
		var position: Vector2 = DESC_LINES[index]
		draw_string(font_asset, position, str(lines[index]),
			HORIZONTAL_ALIGNMENT_LEFT, 120.0, 9, DESC_TEXT_COLOR)


func _draw_hover() -> void:
	var rect := Rect2()
	if _hover_key == "ok":
		rect = OK_RECT
	elif _hover_key == "back":
		rect = BACK_RECT
	elif _hover_key.begins_with("add:"):
		rect = ADD_RECTS[_hover_key.substr(4)]
	elif _hover_key.begins_with("remove:"):
		rect = REMOVE_RECTS[_hover_key.substr(7)]
	elif _hover_key.begins_with("shop:"):
		rect = SHOP_RECTS[_hover_key.substr(5)]
	if rect.size.x > 0.0:
		draw_rect(rect, Color(0.36, 0.95, 0.72, 0.4), false, 1.5)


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
			_begin_press(mouse.position)
		else:
			_end_press(mouse.position)
		accept_event()
	elif event is InputEventScreenTouch:
		_touch_active = true
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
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


func _begin_press(position: Vector2) -> void:
	grab_focus()
	mouse_position = position
	_down_key = _hit_key(position)
	_update_hover()
	queue_redraw()


func _end_press(position: Vector2) -> void:
	mouse_position = position
	var key := _hit_key(position)
	var down := _down_key
	_down_key = ""
	if not key.is_empty() and key == down:
		_activate(key)
	queue_redraw()


func _hit_key(position: Vector2) -> String:
	if OK_RECT.has_point(position):
		return "ok"
	if BACK_RECT.has_point(position):
		return "back"
	for color in ROW_ORDER:
		if (ADD_RECTS[color] as Rect2).has_point(position):
			return "add:" + str(color)
		if can_decrease(color) and (REMOVE_RECTS[color] as Rect2).has_point(position):
			return "remove:" + color
		if (SHOP_RECTS[color] as Rect2).has_point(position):
			return "shop:" + str(color)
	return ""


func _activate(key: String) -> void:
	match key:
		"ok":
			craft()
		"back":
			Audio.play_sfx(2)
			back_requested.emit()
		_:
			var parts := key.split(":")
			if parts.size() != 2:
				return
			if parts[0] == "add":
				add(parts[1])
			elif parts[0] == "remove":
				remove(parts[1])
			elif parts[0] == "shop":
				# ShopItem.showCrystalsShop : achat intégré, non porté.
				_status("Boutique de cristaux non disponible", true,
					(SHOP_RECTS[parts[1]] as Rect2).get_center())


func _update_hover() -> void:
	var key := _hit_key(mouse_position)
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		Audio.play_sfx(3)
