extends Control
## UI du viewer de référence : sélection des 11 scènes, scène 820 x 480,
## état des données. Aucune logique de jeu.

const SceneViewScript := preload("res://scripts/viewer/scene_view.gd")
const STAGE_POSITION := Vector2(292, 68)
const SIDEBAR_WIDTH := 250.0

var _stage: Control
var _scene_label: Label
var _info_label: Label
var _error_label: Label
var _buttons: Dictionary = {}
var _button_group := ButtonGroup.new()
var _scene_order: Array = []
var _current_scene := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scene_order = DataStore.scene_names()
	_build_ui()
	if not _scene_order.is_empty():
		select_scene(str(_scene_order[0]))


func setup(params: Dictionary) -> void:
	if params.has("scene"):
		select_scene(str(params["scene"]))


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("#0b0e14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var title := Label.new()
	title.text = "Galaxy Siege: Reborn — viewer de référence"
	title.position = Vector2(16, 12)
	title.add_theme_font_size_override("font_size", 18)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Étape 1 · APK 1.1.0 · viewport 820 × 480"
	subtitle.position = Vector2(16, 38)
	subtitle.size = Vector2(250, 20)
	subtitle.add_theme_font_size_override("font_size", 11)
	subtitle.modulate = Color("#8b97ab")
	add_child(subtitle)

	var heading := Label.new()
	heading.text = "SCÈNES"
	heading.position = Vector2(16, 72)
	heading.add_theme_font_size_override("font_size", 11)
	heading.modulate = Color("#8b97ab")
	add_child(heading)

	var sidebar := VBoxContainer.new()
	sidebar.position = Vector2(16, 92)
	sidebar.size = Vector2(SIDEBAR_WIDTH, 360)
	sidebar.add_theme_constant_override("separation", 2)
	add_child(sidebar)

	for scene_name in _scene_order:
		var button := Button.new()
		button.text = "%s  ·  %d" % [
			str(scene_name), _count_nodes(DataStore.get_scene(str(scene_name)))]
		button.toggle_mode = true
		button.button_group = _button_group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(SIDEBAR_WIDTH, 28)
		button.pressed.connect(_on_scene_pressed.bind(str(scene_name)))
		sidebar.add_child(button)
		_buttons[str(scene_name)] = button

	_info_label = Label.new()
	_info_label.position = Vector2(16, 468)
	_info_label.size = Vector2(SIDEBAR_WIDTH, 200)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_label.add_theme_font_size_override("font_size", 11)
	_info_label.modulate = Color("#8b97ab")
	_info_label.text = _data_summary()
	add_child(_info_label)

	if not DataStore.errors.is_empty():
		_error_label = Label.new()
		_error_label.position = Vector2(16, 640)
		_error_label.size = Vector2(SIDEBAR_WIDTH, 70)
		_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_error_label.add_theme_font_size_override("font_size", 10)
		_error_label.modulate = Color("#ff9b9b")
		_error_label.text = "Erreurs de données :\n" + "\n".join(DataStore.errors)
		add_child(_error_label)

	var frame := ColorRect.new()
	frame.color = Color("#263042")
	frame.position = STAGE_POSITION - Vector2(2, 2)
	frame.size = Vector2(App.STAGE_SIZE) + Vector2(4, 4)
	add_child(frame)

	var container := SubViewportContainer.new()
	container.position = STAGE_POSITION
	container.size = Vector2(App.STAGE_SIZE)
	container.stretch = false
	add_child(container)

	var viewport := SubViewport.new()
	viewport.size = App.STAGE_SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)

	_stage = SceneViewScript.new()
	_stage.size = Vector2(App.STAGE_SIZE)
	viewport.add_child(_stage)

	_scene_label = Label.new()
	_scene_label.position = Vector2(STAGE_POSITION.x, 42)
	_scene_label.size = Vector2(App.STAGE_SIZE.x, 22)
	_scene_label.add_theme_font_size_override("font_size", 13)
	add_child(_scene_label)

	var footer := Label.new()
	footer.text = "Rendu statique : vaisseau, modules du port, tuiles et textes sont construits au runtime et ne sont pas dessinés. Flèches ←/→ pour changer de scène."
	footer.position = Vector2(STAGE_POSITION.x, 560)
	footer.size = Vector2(App.STAGE_SIZE.x, 36)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_font_size_override("font_size", 10)
	footer.modulate = Color("#8b97ab")
	add_child(footer)


func _data_summary() -> String:
	var counts := DataStore.counts
	return "JSON : %d/12\nScènes : %d · objets : %d\nTextures : %d (%d liées)\nSymboles : %d · sons : %d\nPolices : %d · modules : %d\nTextes : %d EN / %d FR / %d RU\n\nRNG AS3 : variantes A/B,\nnon validé sur appareil." % [
		int(counts.get("files", 0)),
		int(counts.get("scenes", 0)),
		int(counts.get("objects", 0)),
		int(counts.get("textures", 0)),
		int(counts.get("texturesWithSprite", 0)),
		int(counts.get("symbols", 0)),
		int(counts.get("sounds", 0)),
		int(counts.get("fonts", 0)),
		int(counts.get("modules", 0)),
		int(counts.get("textsDefault", 0)),
		int(counts.get("textsFr", 0)),
		int(counts.get("textsRu", 0)),
	]


func select_scene(scene_name: String) -> void:
	var scene := DataStore.get_scene(scene_name)
	if scene.is_empty():
		push_warning("[Viewer] scène absente : %s" % scene_name)
		return
	_current_scene = scene_name
	_stage.call("set_scene", scene_name)
	_scene_label.text = "%s — %d nœuds" % [scene_name, _count_nodes(scene)]
	if _buttons.has(scene_name):
		var button: Button = _buttons[scene_name]
		button.button_pressed = true


func _on_scene_pressed(scene_name: String) -> void:
	select_scene(scene_name)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_RIGHT:
			_cycle_scene(1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_LEFT:
			_cycle_scene(-1)
			get_viewport().set_input_as_handled()


func _cycle_scene(delta: int) -> void:
	if _scene_order.is_empty():
		return
	var index := _scene_order.find(_current_scene)
	index = posmod(index + delta, _scene_order.size())
	select_scene(str(_scene_order[index]))


func _count_nodes(node: Dictionary) -> int:
	var total := 1
	for child_value in node.get("children", []):
		total += _count_nodes(child_value if typeof(child_value) == TYPE_DICTIONARY else {})
	return total
