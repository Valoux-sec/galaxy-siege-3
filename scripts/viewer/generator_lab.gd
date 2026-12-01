extends Control
## Atelier interactif de l'étape 2 : génère une texture par catégorie/type/seed
## et affiche une bande de six seeds pour comparer rapidement.
##
## Aucun rendu GPU spécifique : les images sont les mêmes Image CPU que celles
## du CLI --render-generators, donc la preview est strictement reproductible.

const TG := preload("res://scripts/generators/texture_generator.gd")
const OPS := preload("res://scripts/generators/image_ops.gd")

const CATEGORIES := [
	{"id": "gun", "label": "Armes"},
	{"id": "module", "label": "Modules"},
	{"id": "rocket", "label": "Roquettes"},
	{"id": "alien", "label": "Aliens"},
]
const GUN_TYPES := [
	{"base": 39, "label": "Laser"},
	{"base": 37, "label": "Rifle"},
	{"base": 41, "label": "Alien"},
	{"base": 163, "label": "Plasma"},
	{"base": 34, "label": "Lance-roquettes"},
	{"base": 45, "label": "Custom"},
]
const MODULE_TYPES := [
	{"base": 51, "label": "Cabine"},
	{"base": 52, "label": "Bouclier"},
	{"base": 138, "label": "Bouclier 2"},
	{"base": 54, "label": "Carburant"},
]
const ALIEN_TYPES := [
	{"size": 2, "label": "Petit (64)"},
	{"size": 3, "label": "Moyen (128)"},
	{"size": 4, "label": "Grand (128)"},
]
const STRIP_SEEDS := [7, 42, 99, 123, 777, 1337]
const STRIP_SIZE := 92

var _category := "gun"
var _category_option: OptionButton
var _type_option: OptionButton
var _seed_spin: SpinBox
var _level_spin: SpinBox
var _palette_spin: SpinBox
var _preview: TextureRect
var _info: Label
var _status: Label
var _strip: HBoxContainer
var _palette_row: HBoxContainer
var _last_result: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_types()
	_generate()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("#0b0e14")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var title := Label.new()
	title.text = "Atelier des générateurs — étape 2"
	title.position = Vector2(24, 16)
	title.add_theme_font_size_override("font_size", 22)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Assemblage procédural AS3 · mêmes paramètres + même seed = même texture"
	subtitle.position = Vector2(24, 46)
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.modulate = Color("#8b97ab")
	add_child(subtitle)

	var controls := PanelContainer.new()
	controls.position = Vector2(24, 84)
	controls.size = Vector2(300, 330)
	controls.add_theme_stylebox_override("panel", _panel_style())
	add_child(controls)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	controls.add_child(vbox)

	var category_heading := _label("CATÉGORIE", 11, Color("#8b97ab"))
	vbox.add_child(category_heading)
	_category_option = OptionButton.new()
	_category_option.custom_minimum_size = Vector2(270, 30)
	for item in CATEGORIES:
		_category_option.add_item(str(item["label"]))
	_category_option.item_selected.connect(_on_category_selected)
	vbox.add_child(_category_option)

	vbox.add_child(_label("TYPE / BASE", 11, Color("#8b97ab")))
	_type_option = OptionButton.new()
	_type_option.custom_minimum_size = Vector2(270, 30)
	_type_option.item_selected.connect(_on_type_selected)
	vbox.add_child(_type_option)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	var seed_box := VBoxContainer.new()
	seed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_box.add_child(_label("SEED", 11, Color("#8b97ab")))
	_seed_spin = SpinBox.new()
	_seed_spin.min_value = 0
	_seed_spin.max_value = 2147483647
	_seed_spin.step = 1
	_seed_spin.value = 7
	_seed_spin.custom_minimum_size = Vector2(125, 30)
	_seed_spin.value_changed.connect(_on_parameter_changed)
	seed_box.add_child(_seed_spin)
	row.add_child(seed_box)

	var level_box := VBoxContainer.new()
	level_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_box.add_child(_label("NIVEAU", 11, Color("#8b97ab")))
	_level_spin = SpinBox.new()
	_level_spin.min_value = 0
	_level_spin.max_value = 15
	_level_spin.step = 1
	_level_spin.value = 1
	_level_spin.custom_minimum_size = Vector2(125, 30)
	_level_spin.value_changed.connect(_on_parameter_changed)
	level_box.add_child(_level_spin)
	row.add_child(level_box)

	_palette_row = HBoxContainer.new()
	_palette_row.add_theme_constant_override("separation", 8)
	vbox.add_child(_palette_row)
	_palette_row.add_child(_label("SEED PALETTE", 11, Color("#8b97ab")))
	_palette_spin = SpinBox.new()
	_palette_spin.min_value = 0
	_palette_spin.max_value = 2147483647
	_palette_spin.step = 1
	_palette_spin.value = 1339
	_palette_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette_spin.value_changed.connect(_on_parameter_changed)
	_palette_row.add_child(_palette_spin)

	var generate := Button.new()
	generate.text = "Générer"
	generate.custom_minimum_size = Vector2(270, 36)
	generate.pressed.connect(_generate)
	vbox.add_child(generate)

	var next_seed := Button.new()
	next_seed.text = "Seed suivante"
	next_seed.custom_minimum_size = Vector2(270, 30)
	next_seed.pressed.connect(_on_next_seed)
	vbox.add_child(next_seed)

	var preview_panel := Panel.new()
	preview_panel.position = Vector2(348, 84)
	preview_panel.size = Vector2(330, 330)
	preview_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(preview_panel)

	_preview = TextureRect.new()
	_preview.position = Vector2(10, 10)
	_preview.size = Vector2(310, 310)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_panel.add_child(_preview)

	_info = Label.new()
	_info.position = Vector2(704, 84)
	_info.size = Vector2(540, 300)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", 13)
	_info.add_theme_color_override("font_color", Color("#e5e9f0"))
	add_child(_info)

	_status = Label.new()
	_status.position = Vector2(704, 420)
	_status.size = Vector2(540, 40)
	_status.add_theme_font_size_override("font_size", 12)
	_status.modulate = Color("#8b97ab")
	add_child(_status)

	var strip_title := Label.new()
	strip_title.text = "COMPARAISON — 6 SEEDS"
	strip_title.position = Vector2(24, 460)
	strip_title.add_theme_font_size_override("font_size", 11)
	strip_title.modulate = Color("#8b97ab")
	add_child(strip_title)

	_strip = HBoxContainer.new()
	_strip.position = Vector2(24, 484)
	_strip.size = Vector2(1240, 196)
	_strip.add_theme_constant_override("separation", 10)
	add_child(_strip)

	var footer := Label.new()
	footer.text = "Les pièces sont les PNG FFDec des symboles Flash ; le GlowFilter et les frames internes des bases sont des limites documentées dans docs/STEP2.md."
	footer.position = Vector2(24, 694)
	footer.size = Vector2(1240, 20)
	footer.add_theme_font_size_override("font_size", 10)
	footer.modulate = Color("#657188")
	add_child(footer)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#161b26")
	style.border_color = Color("#2b3547")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	return style


func _on_category_selected(index: int) -> void:
	_category = str(CATEGORIES[index]["id"])
	_refresh_types()
	_generate()


func _on_type_selected(_index: int) -> void:
	_generate()


func _on_parameter_changed(_value: float) -> void:
	_generate()


func _on_next_seed() -> void:
	_seed_spin.value = fmod(_seed_spin.value + 1.0, _seed_spin.max_value)


func _refresh_types() -> void:
	if _type_option == null:
		return
	_type_option.clear()
	match _category:
		"gun":
			for item in GUN_TYPES:
				_type_option.add_item(str(item["label"]))
		"module":
			for item in MODULE_TYPES:
				_type_option.add_item(str(item["label"]))
		"rocket":
			_type_option.add_item("Roquette (64 × 32)")
		"alien":
			for item in ALIEN_TYPES:
				_type_option.add_item(str(item["label"]))
	_type_option.selected = 0
	_palette_row.visible = _category == "alien"
	_level_spin.editable = _category != "alien"
	_level_spin.modulate = Color.WHITE if _category != "alien" else Color("#5c667a")


func _generate() -> void:
	var result := _generate_for(loadout())
	_last_result = result
	if result.is_empty() or not result.has("image"):
		_status.text = "Échec de génération."
		return
	var image: Image = result["image"]
	_preview.texture = ImageTexture.create_from_image(image)
	_info.text = _describe(result, image)
	_status.text = "Généré avec la seed %d · %d × %d · détail %s" % [
		int(_seed_spin.value), image.get_width(), image.get_height(),
		str(result.get("details", result.get("spikes", "—")))]
	_refresh_strip()


func loadout() -> Dictionary:
	var data := {"category": _category, "seed": int(_seed_spin.value),
		"level": int(_level_spin.value)}
	match _category:
		"gun":
			data["base"] = int(GUN_TYPES[maxi(0, _type_option.selected)]["base"])
		"module":
			data["base"] = int(MODULE_TYPES[maxi(0, _type_option.selected)]["base"])
		"rocket":
			data["base"] = 50
		"alien":
			data["size"] = int(ALIEN_TYPES[maxi(0, _type_option.selected)]["size"])
			data["paletteSeed"] = int(_palette_spin.value)
	return data


func _generate_for(data: Dictionary) -> Dictionary:
	var seed := int(data.get("seed", 0))
	match str(data.get("category", "")):
		"gun":
			return TG.generate_gun(int(data.get("base", 39)), seed, int(data.get("level", 1)))
		"module":
			return TG.generate_module(int(data.get("base", 51)), seed, int(data.get("level", 1)))
		"rocket":
			return TG.generate_rocket(int(data.get("level", 1)), seed, false)
		"alien":
			return TG.generate_alien(int(data.get("size", 2)), seed,
				int(data.get("paletteSeed", -1)))
	return {}


func _describe(result: Dictionary, image: Image) -> String:
	var bbox := OPS.alpha_bbox(image)
	var lines := [
		"GÉNÉRATEUR : %s" % _category.to_upper(),
		"",
		"Seed : %d" % int(_seed_spin.value),
		"Niveau : %d" % int(_level_spin.value),
		"Dimensions : %d × %d" % [image.get_width(), image.get_height()],
		"Alpha couvert : %.1f %%" % (OPS.coverage(image) * 100.0),
		"Boîte visible : %d, %d → %d × %d" % [bbox.position.x, bbox.position.y,
			bbox.size.x, bbox.size.y],
		"Couleurs visibles : %d" % OPS.unique_colors(image),
	]
	if result.has("details"):
		lines.append("Pièces de détail : %d" % int(result["details"]))
	if result.has("baseScale"):
		lines.append("Échelle du corps : %.3f" % float(result["baseScale"]))
	if result.has("shootPoint"):
		lines.append("Shoot point : %.2f px" % float(result["shootPoint"]))
	if result.has("midPoint"):
		lines.append("Mid point : %.2f px" % float(result["midPoint"]))
	if result.has("spikes"):
		lines.append("Spikes : %d · mâchoires : %d" % [int(result["spikes"]),
			int(result.get("jaws", 0))])
		lines.append("Attack point : %.2f px" % float(result.get("attackPoint", 0.0)))
	return "\n".join(lines)


func _refresh_strip() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	for strip_seed in STRIP_SEEDS:
		var data := loadout()
		data["seed"] = strip_seed
		var result := _generate_for(data)
		if result.is_empty() or not result.has("image"):
			continue
		var tile := PanelContainer.new()
		tile.custom_minimum_size = Vector2(STRIP_SIZE + 12, STRIP_SIZE + 34)
		tile.add_theme_stylebox_override("panel", _tile_style())
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		var image_control := TextureRect.new()
		image_control.custom_minimum_size = Vector2(STRIP_SIZE, STRIP_SIZE)
		image_control.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image_control.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image_control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image_control.texture = ImageTexture.create_from_image(result["image"])
		box.add_child(image_control)
		var seed_label := Label.new()
		seed_label.text = "seed %d" % strip_seed
		seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seed_label.add_theme_font_size_override("font_size", 10)
		seed_label.modulate = Color("#aab4c6")
		box.add_child(seed_label)
		tile.add_child(box)
		_strip.add_child(tile)


func _tile_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#161b26")
	style.border_color = Color("#2b3547")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(5)
	return style
