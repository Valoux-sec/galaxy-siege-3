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

const GEOMETRY := preload("res://scripts/craft/craft_geometry.gd")
const SKIN := preload("res://scripts/craft/craft_skin.gd")
const FX := preload("res://scripts/ui/screen_fx.gd")

## Les zones de la scène vivaient ici ; elles sont désormais dans
## `craft_geometry.gd`. Elles restent exposées sur la classe parce que les
## tests de structure et `hangar_interaction_tests.gd` les lisent par
## `CraftOverlay.X` (ADD_RECTS, REMOVE_RECTS, OK_RECT, ...).
static func add_rects() -> Dictionary:
	return ADD_RECTS
static func remove_rects() -> Dictionary:
	return REMOVE_RECTS
static func shop_rects() -> Dictionary:
	return SHOP_RECTS
static func max_preview_range() -> float:
	return MAX_PREVIEW_RANGE
static func ok_rect() -> Rect2:
	return OK_RECT
static func back_rect() -> Rect2:
	return BACK_RECT
static func preview_position() -> Vector2:
	return PREVIEW_POSITION
static func message_position() -> Vector2:
	return MESSAGE_POSITION
static func engineers_position() -> Vector2:
	return ENGINEERS_POSITION
static func desc_panel_position() -> Vector2:
	return DESC_PANEL_POSITION
static func desc_portrait_position() -> Vector2:
	return DESC_PORTRAIT_POSITION

## Mêmes valeurs, mais en static var pour que `sync_craft_layout` puisse les
## remplacer par les nœuds du layout. Les fonctions ci-dessus restent
## (les tests lisent `CraftOverlay.ok_rect()`), renvoyant désormais ces
## variables plutôt que la géométrie en dur.
static var ADD_RECTS := GEOMETRY.ADD_RECTS.duplicate()
static var REMOVE_RECTS := GEOMETRY.REMOVE_RECTS.duplicate()
static var SHOP_RECTS := GEOMETRY.SHOP_RECTS.duplicate()
static var MAX_PREVIEW_RANGE := GEOMETRY.MAX_PREVIEW_RANGE
static var OK_RECT := GEOMETRY.ok_rect()
static var BACK_RECT := GEOMETRY.back_rect()
static var PREVIEW_POSITION := GEOMETRY.preview_position()
static var MESSAGE_POSITION := GEOMETRY.message_position()
static var ENGINEERS_POSITION := GEOMETRY.engineers_position()
static var DESC_PANEL_POSITION := GEOMETRY.desc_panel_position()
static var DESC_PORTRAIT_POSITION := GEOMETRY.desc_portrait_position()

var _base_add_rects := GEOMETRY.ADD_RECTS.duplicate()
var _base_remove_rects := GEOMETRY.REMOVE_RECTS.duplicate()
var _base_shop_rects := GEOMETRY.SHOP_RECTS.duplicate()
var _base_ok_rect := GEOMETRY.ok_rect()
var _base_back_rect := GEOMETRY.back_rect()
var _base_preview_position := GEOMETRY.preview_position()
var _base_message_position := GEOMETRY.message_position()
var _base_engineers_position := GEOMETRY.engineers_position()
var _base_desc_panel_position := GEOMETRY.desc_panel_position()
var _base_desc_portrait_position := GEOMETRY.desc_portrait_position()
var stage_size := Vector2(App.STAGE_SIZE)
var layout_offset := Vector2.ZERO
var right_offset := Vector2.ZERO


func sync_craft_layout(layout: Node, hide_layout: bool = true) -> void:
	## Les zones viennent des nœuds du layout de la scène : l'éditeur les
	## montre et les déplace, le jeu lit leurs positions avant de dessiner.
	## Les boutons couleur sont un nœud par famille ("AddR", "RemoveR",
	## "ShopR") et par couleur (G, R, B). Sans nœuds (tests, captures), les
	## valeurs de la géométrie restent.
	_base_add_rects = GEOMETRY.ADD_RECTS.duplicate()
	_base_remove_rects = GEOMETRY.REMOVE_RECTS.duplicate()
	_base_shop_rects = GEOMETRY.SHOP_RECTS.duplicate()
	_base_ok_rect = GEOMETRY.ok_rect()
	_base_back_rect = GEOMETRY.back_rect()
	_base_preview_position = GEOMETRY.preview_position()
	_base_message_position = GEOMETRY.message_position()
	_base_engineers_position = GEOMETRY.engineers_position()
	_base_desc_panel_position = GEOMETRY.desc_panel_position()
	_base_desc_portrait_position = GEOMETRY.desc_portrait_position()
	if layout != null:
		var origin := Vector2.ZERO
		if layout is Control:
			origin = (layout as Control).position
		for value in layout.get_children():
			var control := value as Control
			if control == null:
				continue
			var rect := Rect2(control.position + origin, control.size)
			var name := String(control.name)
			match name:
				"OK": _base_ok_rect = rect
				"Back": _base_back_rect = rect
				"PreviewCenter": _base_preview_position = rect.get_center()
				"Message": _base_message_position = rect.get_center()
				"Engineers": _base_engineers_position = rect.get_center()
				"DescPanel": _base_desc_panel_position = rect.get_center()
				"DescPortrait": _base_desc_portrait_position = rect.get_center()
				"AddG": _base_add_rects["G"] = rect
				"AddR": _base_add_rects["R"] = rect
				"AddB": _base_add_rects["B"] = rect
				"RemoveG": _base_remove_rects["G"] = rect
				"RemoveR": _base_remove_rects["R"] = rect
				"RemoveB": _base_remove_rects["B"] = rect
				"ShopG": _base_shop_rects["G"] = rect
				"ShopR": _base_shop_rects["R"] = rect
				"ShopB": _base_shop_rects["B"] = rect
		if hide_layout:
			layout.visible = false
	_apply_layout()
	queue_redraw()


func apply_stage_layout(value: Vector2) -> void:
	## Largeur logique étendue (mobile 20:9) : plateforme, aperçu et
	## description suivent la gouttière ; colonne d'ajout et commandes
	## s'ancrent au bord droit.
	stage_size = Vector2(maxf(App.STAGE_SIZE.x, value.x), App.STAGE_SIZE.y)
	_apply_layout()
	queue_redraw()


func _apply_layout() -> void:
	var extra := maxf(0.0, stage_size.x - App.STAGE_SIZE.x)
	var gutter := extra * 0.5
	layout_offset = Vector2(gutter, 0.0)
	right_offset = Vector2(extra, 0.0)
	for color in GEOMETRY.ROW_ORDER:
		ADD_RECTS[color] = _shift_rect(_base_add_rects[color], extra)
		REMOVE_RECTS[color] = _shift_rect(_base_remove_rects[color], gutter)
		SHOP_RECTS[color] = _shift_rect(_base_shop_rects[color], extra)
	OK_RECT = _shift_rect(_base_ok_rect, extra)
	BACK_RECT = _shift_rect(_base_back_rect, extra)
	PREVIEW_POSITION = _base_preview_position + layout_offset
	MESSAGE_POSITION = _base_message_position + layout_offset
	ENGINEERS_POSITION = _base_engineers_position + layout_offset
	DESC_PANEL_POSITION = _base_desc_panel_position + layout_offset
	DESC_PORTRAIT_POSITION = _base_desc_portrait_position + layout_offset


static func _shift_rect(rect: Rect2, dx: float) -> Rect2:
	return Rect2(rect.position + Vector2(dx, 0.0), rect.size)


func _hover_rect(key: String) -> Rect2:
	if key == "yes" or key == "no":
		return (FX.confirm_button_rects(stage_size) as Dictionary)[key] as Rect2
	if key == "ok":
		return OK_RECT
	if key == "back":
		return BACK_RECT
	if key.begins_with(GEOMETRY.PREFIX_ADD):
		return ADD_RECTS.get(key.trim_prefix(GEOMETRY.PREFIX_ADD), Rect2())
	if key.begins_with(GEOMETRY.PREFIX_REMOVE):
		return REMOVE_RECTS.get(key.trim_prefix(GEOMETRY.PREFIX_REMOVE), Rect2())
	if key.begins_with(GEOMETRY.PREFIX_SHOP):
		return SHOP_RECTS.get(key.trim_prefix(GEOMETRY.PREFIX_SHOP), Rect2())
	return Rect2()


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
const NAV_STICK_DEADZONE := 0.55
const NAV_STICK_RELEASE := 0.30
const FOCUS_DEFAULT := "add:G"
const FOCUS_RETURN := "back"

var _down_key := ""
var _hover_key := ""
var _focus_key := FOCUS_DEFAULT
var _keyboard_nav := true
var _stick_axes := Vector2.ZERO
var _stick_direction := Vector2i.ZERO
var _touch_active := false
var _preview: ShipModule = null
## Confirmation avant fabrication et éclats de réussite : nuls au repos.
var _confirm_pending := false
var _confirm_press := ""
var _craft_fx_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	apply_stage_layout(Vector2(App.STAGE_SIZE))
	_normalize_focus()
	if not Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.connect(_on_language_changed)
	set_process(true)
	call_deferred("_grab_initial_focus")
	queue_redraw()


func _exit_tree() -> void:
	if _confirm_pending:
		Audio.set_modal(false)
	if Localizer.language_changed.is_connected(_on_language_changed):
		Localizer.language_changed.disconnect(_on_language_changed)


func _grab_initial_focus() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	_normalize_focus()
	if focus_mode != Control.FOCUS_NONE:
		grab_focus()
	queue_redraw()


func _on_language_changed(_language: String) -> void:
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func set_state(value: ShipState) -> void:
	state = value
	if _confirm_pending:
		Audio.set_modal(false)
	_confirm_pending = false
	_confirm_press = ""
	_craft_fx_timer = 0.0
	clear_allocation()
	status_message = ""
	status_error = false
	_alert_timer = 0.0
	_fly_texts.clear()
	_down_key = ""
	_hover_key = ""
	normalize_focus()
	queue_redraw()


func confirm_open() -> bool:
	return _confirm_pending


func confirm_yes_rect() -> Rect2:
	return (FX.confirm_button_rects(stage_size) as Dictionary)["yes"] as Rect2


func confirm_no_rect() -> Rect2:
	return (FX.confirm_button_rects(stage_size) as Dictionary)["no"] as Rect2


func confirm_title_text() -> String:
	if not _confirm_pending or _preview == null:
		return ""
	return DataStore.get_text("UI_CRAFT_CONFIRM_TITLE", "default")


func confirm_text_value() -> String:
	if not _confirm_pending or _preview == null:
		return ""
	return DataStore.get_text("UI_CRAFT_CONFIRM_TEXT", "default") % [
		_preview.level, red, green, blue]


func _request_craft() -> void:
	## Bouton OK : une répartition valide ouvre d'abord la confirmation ; une
	## répartition incomplète garde le message NEED_* immédiat.
	if state == null:
		return
	if _preview == null or not error_key().is_empty():
		craft()
		return
	_confirm_pending = true
	Audio.set_modal(true)
	_confirm_press = ""
	_down_key = ""
	_hover_key = ""
	_focus_key = "yes"
	_keyboard_nav = true
	Audio.play_sfx(2)
	queue_redraw()


func _accept_confirm() -> void:
	if _confirm_pending:
		Audio.set_modal(false)
	_confirm_pending = false
	_confirm_press = ""
	_down_key = ""
	_hover_key = ""
	_focus_key = "ok"
	craft()
	_normalize_focus()
	queue_redraw()


func _cancel_confirm() -> void:
	if _confirm_pending:
		Audio.set_modal(false)
	_confirm_pending = false
	_confirm_press = ""
	_down_key = ""
	_hover_key = ""
	_focus_key = "ok"
	_normalize_focus()
	queue_redraw()


func normalize_focus() -> void:
	## Clé de focus cohérente avec les commandes disponibles.
	_normalize_focus()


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
	_normalize_focus()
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
			if text.is_empty():
				text = DataStore.get_text("UI_HANGAR_ERR_MODULE_IMPOSSIBLE", "default")
			_status(text, true, OK_RECT.get_center())
			Audio.play_sfx(15)
		return result
	var title := DataStore.get_text("CRAFTED", "default")
	if title.is_empty():
		title = "CRAFTED"
	_status(DataStore.get_text("UI_CRAFT_SUCCESS", "default") % [title, int(result.get("level", 1))],
		false, OK_RECT.get_center())
	Audio.play_sfx(18)
	_confirm_pending = false
	_craft_fx_timer = GEOMETRY.CRAFT_FX_DURATION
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
	if _craft_fx_timer > 0.0:
		_craft_fx_timer = maxf(0.0, _craft_fx_timer - delta)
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
	## Tout le dessin est dans `craft_skin.gd` : on lui passe les valeurs
	## calculées ici (règles de l original), jamais du calcul implicite.
	var focus_visible := _keyboard_nav and has_focus()
	var confirm_title := confirm_title_text()
	var confirm_text := confirm_text_value()
	SKIN.draw(self, state, preview_module(), _remaining_values(),
		_allocated_values(), total(), _alert_timer, _error_text(), _fly_texts, _hover_key,
		layout_offset, right_offset, _hover_rect(_hover_key),
		_focus_key if focus_visible else "", _focus_rect(_focus_key), focus_visible,
		preview_comparison(), _confirm_pending,
		_focus_key if _confirm_pending else "",
		_hover_key if _confirm_pending else "", confirm_title, confirm_text,
		_craft_fx_timer, stage_size)


func preview_comparison() -> Dictionary:
	## Écart entre l'aperçu et le meilleur module de type 50 déjà possédé :
	## sert à colorer les deltas de la fiche de l'atelier.
	if state == null or _preview == null:
		return {}
	var owned: ShipModule = null
	for value in state.modules.values():
		var module := value as ShipModule
		if module == null or module.type_id != 50:
			continue
		if owned == null or module.level > owned.level:
			owned = module
	if owned == null:
		return {}
	var result := {}
	var hp_delta := int(_preview.stat("HP", 0)) - int(owned.stat("HP", 0))
	if hp_delta != 0:
		result["HP"] = hp_delta
	var damage_delta := int(_preview.stat("damage", 0)) - int(owned.stat("damage", 0))
	if damage_delta != 0:
		result["damage"] = damage_delta
	var range_delta := int(_preview.stat("range", 0)) - int(owned.stat("range", 0))
	if range_delta != 0:
		result["range"] = range_delta
	var delay_delta := float(_preview.stat("delay", 0.0)) - float(owned.stat("delay", 0.0))
	if absf(delay_delta) > 0.001:
		result["delay"] = delay_delta
	return result


func preview_range_radius(range_value: float) -> float:
	## Rayon effectivement dessiné : les portées normales sont conservées, les
	## très grandes portées saturent au bord du stage.
	return SKIN.preview_range_radius(range_value)


func description_lines() -> Array:
	## Lignes de la description, appelées par `menu_tests.gd`.
	return SKIN.description_lines(preview_module())


func _remaining_values() -> Dictionary:
	## Cristaux encore disponibles, par couleur.
	var out := {}
	for color in GEOMETRY.ROW_ORDER:
		out[color] = remaining(color)
	return out


func _allocated_values() -> Dictionary:
	## Cristaux alloués, par couleur.
	var out := {}
	for color in GEOMETRY.ROW_ORDER:
		out[color] = color_value(color)
	return out


func _error_text() -> String:
	## Message NEED_* de l original, vide quand la répartition est valable.
	var key := error_key()
	if key.is_empty():
		return ""
	return DataStore.get_text(key, "default")

# --- Entrée ----------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_touch_active = false
		_keyboard_nav = false
		mouse_position = (event as InputEventMouseMotion).position
		_update_hover()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton:
		_touch_active = false
		_keyboard_nav = false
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
		_keyboard_nav = false
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_press(touch.position)
		else:
			_end_press(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		_touch_active = true
		_keyboard_nav = false
		mouse_position = (event as InputEventScreenDrag).position
		queue_redraw()
		accept_event()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if _handle_key(key):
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
	match key.keycode:
		KEY_ESCAPE:
			_request_back()
		KEY_LEFT:
			_nav_direction(Vector2.LEFT)
		KEY_RIGHT:
			_nav_direction(Vector2.RIGHT)
		KEY_UP:
			_nav_direction(Vector2.UP)
		KEY_DOWN:
			_nav_direction(Vector2.DOWN)
		KEY_TAB:
			_nav_cycle(-1 if key.shift_pressed else 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm_focus()
		_:
			return false
	return true


func _handle_joypad_button(button_index: int) -> bool:
	match button_index:
		JOY_BUTTON_DPAD_LEFT:
			_nav_direction(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT:
			_nav_direction(Vector2.RIGHT)
		JOY_BUTTON_DPAD_UP:
			_nav_direction(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN:
			_nav_direction(Vector2.DOWN)
		JOY_BUTTON_A:
			_confirm_focus()
		JOY_BUTTON_B:
			_request_back()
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
	if direction != Vector2i.ZERO:
		_nav_direction(Vector2(direction))
	return true


func _consume_stick_direction() -> Vector2i:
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


func focus_key() -> String:
	## Sélection courante (clavier/manette/souris), exposée aux tests.
	return _focus_key


func focus_rect() -> Rect2:
	return _focus_rect(_focus_key)


func _focus_keys() -> Array:
	if _confirm_pending:
		return ["yes", "no"]
	var keys: Array = []
	for color in GEOMETRY.ROW_ORDER:
		keys.append(GEOMETRY.PREFIX_ADD + str(color))
	for color in GEOMETRY.ROW_ORDER:
		if can_decrease(color):
			keys.append(GEOMETRY.PREFIX_REMOVE + str(color))
	for color in GEOMETRY.ROW_ORDER:
		keys.append(GEOMETRY.PREFIX_SHOP + str(color))
	keys.append("ok")
	keys.append(FOCUS_RETURN)
	return keys


func _focus_rect(key: String) -> Rect2:
	return _hover_rect(key)


func _normalize_focus() -> void:
	var keys := _focus_keys()
	if keys.has(_focus_key):
		return
	if keys.has(FOCUS_DEFAULT):
		_focus_key = FOCUS_DEFAULT
	elif not keys.is_empty():
		_focus_key = str(keys[0])
	else:
		_focus_key = ""


func _nav_direction(direction: Vector2) -> void:
	_keyboard_nav = true
	var keys := _focus_keys()
	if keys.is_empty():
		return
	if not keys.has(_focus_key):
		_set_focus(str(keys[0]))
		return
	var origin := _focus_rect(_focus_key).get_center()
	var best_key := ""
	var best_score := INF
	for value in keys:
		var key := str(value)
		if key == _focus_key:
			continue
		var rect := _focus_rect(key)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var delta := rect.get_center() - origin
		var primary := delta.dot(direction)
		if primary <= 0.5:
			continue
		var perpendicular := absf(delta.x * direction.y - delta.y * direction.x)
		if primary < perpendicular * 0.35:
			continue
		var score := primary + perpendicular * 2.0
		if score < best_score:
			best_score = score
			best_key = key
	if not best_key.is_empty():
		_set_focus(best_key)
	else:
		queue_redraw()


func _nav_cycle(step: int) -> void:
	_keyboard_nav = true
	var keys := _focus_keys()
	if keys.is_empty():
		return
	var index := keys.find(_focus_key)
	if index < 0:
		index = 0
	else:
		index = posmod(index + step, keys.size())
	_set_focus(str(keys[index]))


func _set_focus(key: String, play_sound: bool = true) -> void:
	if key.is_empty():
		return
	_focus_key = key
	_hover_key = ""
	if play_sound:
		Audio.play_sfx(3)
	queue_redraw()


func _confirm_focus() -> void:
	_keyboard_nav = true
	_normalize_focus()
	if _focus_key.is_empty():
		return
	_activate(_focus_key)
	_normalize_focus()
	queue_redraw()


func _request_back() -> void:
	if _confirm_pending:
		_cancel_confirm()
		Audio.play_sfx(2)
		return
	if _down_key == FOCUS_RETURN:
		_down_key = ""
	Audio.play_sfx(2)
	back_requested.emit()


func _begin_press(position: Vector2) -> void:
	if is_inside_tree() and focus_mode != Control.FOCUS_NONE:
		grab_focus()
	_keyboard_nav = false
	mouse_position = position
	_down_key = _hit_key(position)
	if not _down_key.is_empty():
		_focus_key = _down_key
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
	if _confirm_pending:
		if confirm_yes_rect().has_point(position):
			return "yes"
		if confirm_no_rect().has_point(position):
			return "no"
		return ""
	if OK_RECT.has_point(position):
		return "ok"
	if BACK_RECT.has_point(position):
		return "back"
	for color in GEOMETRY.ROW_ORDER:
		if (ADD_RECTS[color] as Rect2).has_point(position):
			return "add:" + str(color)
		if can_decrease(color) and (REMOVE_RECTS[color] as Rect2).has_point(position):
			return "remove:" + color
		if (SHOP_RECTS[color] as Rect2).has_point(position):
			return "shop:" + str(color)
	return ""


func _activate(key: String) -> void:
	match key:
		"yes":
			_accept_confirm()
		"no":
			_cancel_confirm()
		"ok":
			_request_craft()
		"back":
			_request_back()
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
				_status(DataStore.get_text("UI_CRAFT_CRYSTAL_SHOP_UNAVAILABLE", "default"),
					true, (SHOP_RECTS[parts[1]] as Rect2).get_center())


func _update_hover() -> void:
	var key := _hit_key(mouse_position)
	if key == _hover_key:
		return
	_hover_key = key
	if not key.is_empty():
		_focus_key = key
		Audio.play_sfx(3)
