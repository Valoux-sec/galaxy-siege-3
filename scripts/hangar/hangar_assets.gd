class_name HangarAssets
extends RefCounted
## Chargement et composition des visuels du hangar.
##
## Les cellules, liens, cabines et boutons sont les textures FFDec d'origine.
## Les armes, réservoirs et boucliers passent par les générateurs de l'étape 2
## (mêmes seeds et mêmes paramètres que Module.updateView / Gun.updtaeView).

const TG := preload("res://scripts/generators/texture_generator.gd")
const FONT_PATH := "res://assets/fonts/172_Days.ttf"

static var _textures: Dictionary = {}
static var _generated: Dictionary = {}
static var _font: FontFile = null
static var _font_attempted := false


static func texture(animation_id: int, frame: int = 0) -> Texture2D:
	var key := "%d:%d" % [animation_id, frame]
	if _textures.has(key):
		return _textures[key] as Texture2D
	var data := DataStore.get_texture(animation_id)
	var sprite := _dict(data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		_textures[key] = null
		return null
	var index := clampi(frame, 0, int(sprite["frames"]) - 1) + 1
	var path := "%s/%s/%d.png" % [App.SPRITE_DIR, str(sprite["dir"]), index]
	var image_texture := App.load_texture(path)
	if image_texture == null:
		_textures[key] = null
		return null
	_textures[key] = image_texture
	return image_texture


static func font() -> Font:
	if not _font_attempted:
		_font_attempted = true
		var loaded := load(FONT_PATH)
		if loaded is FontFile:
			_font = loaded as FontFile
	if _font != null:
		return _font
	return ThemeDB.fallback_font


static func module_layers(module: ShipModule, time: float = 0.0) -> Array:
	if module == null:
		return []
	var generated_key := _generated_key(module)
	# Les grappins ont une animation (pinces ouvertes/fermées, drones) : leur
	# composition dépend de l'instant et ne peut pas être mise en cache.
	if module.type_id != 25 and _generated.has(generated_key):
		return (_generated[generated_key] as Array).duplicate()
	var layers: Array = []
	match module.type_id:
		0:
			_add(layers, texture(182, 0))
		1:
			_add(layers, texture(196, 0))
		2:
			_add(layers, texture(197, 0))
		3:
			_add(layers, texture(198, 0))
		5, 20, 40:
			var base_id := 54
			var seed := 54330
			if module.type_id == 20:
				base_id = 52
				seed = 33
			elif module.type_id == 40:
				base_id = 138
				seed = 33
			var result := TG.generate_module(base_id, seed, module.level)
			var image: Image = result.get("image", null)
			if image != null:
				_add(layers, _image_texture("%s:%d" % [generated_key, base_id], image))
		25:
			_add(layers, texture(44, 0))
			_add_grabber(layers, module, time)
		10, 15, 30, 35, 36, 50:
			_add(layers, texture(44, 0))
			_add_gun(layers, module, generated_key)
		55, 56, 57:
			_add(layers, texture(154, 0))
			var button_texture := 155
			if module.type_id == 56:
				button_texture = 158
			elif module.type_id == 57:
				button_texture = 160
			_add(layers, texture(button_texture, 0))
		_:
			_add(layers, texture(44, 0))
	# Module.updateView ajoute toujours la barre de PV, pleine dans le hangar.
	_add(layers, texture(84, 4), Vector2(-18, 0), 0.0, Vector2(1, 1.5))
	if module.type_id != 25:
		_generated[generated_key] = layers.duplicate()
	return layers


static func _add_gun(layers: Array, module: ShipModule, generated_key: String) -> void:
	var base_id := 37
	var seed := 53
	match module.type_id:
		15:
			base_id = 39
			seed = 7960
		30:
			base_id = 34
			seed = 0
		35:
			base_id = 41
			seed = 8099 + module.level * 7
		36:
			base_id = 163
			seed = 92173
		50:
			base_id = 45
			seed = int(module.stat("range", 0)) + int(module.stat("damage", 0)) * 107 \
				+ int(module.stat("bulletsCount", 0)) * 10009
		10:
			base_id = 37
			seed = 2221 if module.level == 2 else 53
	var result := TG.generate_gun(base_id, seed, module.level)
	var image: Image = result.get("image", null)
	if image == null:
		return
	# Le canon est dessiné vers la droite, comme le châssis dans le hangar.
	# En vol, la couche `weapon` suit l'angle de visée, pas cette rotation.
	_add(layers, _image_texture("%s:gun:%d" % [generated_key, base_id], image),
		Vector2.ZERO, 0.0, Vector2.ONE, true)
	if module.type_id == 30:
		var rocket_frame := (module.level - 1) * 2
		var rocket := texture(50, rocket_frame)
		if rocket != null:
			# La roquette est enfant du canon dans Gun.as : elle vise avec lui.
			_add(layers, rocket, Vector2.ZERO, 0.0, Vector2.ONE, true)


static func _add_grabber(layers: Array, module: ShipModule, time: float) -> void:
	# 6 images par seconde : assez pour voir les pinces s'ouvrir et se refermer.
	var frame := int(floor(time * 6.0))
	match module.level:
		1:
			_add(layers, texture(108, posmod(frame, 2)))
		2:
			_add(layers, texture(107, posmod(frame, 3)))
		3:
			_add(layers, texture(107, posmod(frame, 3)), Vector2(-6, 9))
			_add(layers, texture(107, posmod(frame, 3)), Vector2(6, -9))
		_:
			_add(layers, texture(132, 0))


static func _add(layers: Array, value: Texture2D, offset: Vector2 = Vector2.ZERO,
		rotation: float = 0.0, scale: Vector2 = Vector2.ONE,
		weapon: bool = false) -> void:
	if value == null:
		return
	layers.append({"texture": value, "offset": offset, "rotation": rotation,
		"scale": scale, "weapon": weapon})


static func _image_texture(key: String, image: Image) -> Texture2D:
	if image == null or image.is_empty():
		return null
	var cache_key := "img:" + key
	if _textures.has(cache_key):
		return _textures[cache_key] as Texture2D
	var value := ImageTexture.create_from_image(image)
	_textures[cache_key] = value
	return value


static func _generated_key(module: ShipModule) -> String:
	return "%d:%d:%d:%d:%d" % [
		module.type_id, module.level, int(module.stat("damage", 0)),
		int(module.stat("range", 0)), int(module.stat("bulletsCount", 0)),
	]


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
